class_name MapQuestSpawner
extends Node2D
## One optional objective per arena (Zone Capture, Chest, or Elite Trigger).
## Adapted from MMC for MMC2D_v0.4 seamless Torus/Tube wrap-around maps.
## Decisions and all reward amounts originate on the host/SP.

enum Type { ZONE_CAPTURE, CHEST, ELITE_TRIGGER, OVERCLOCK_SHRINE }

const SCENES := [
	"res://scenes/weapons/zone_capture_poi.tscn",
	"res://scenes/weapons/chest_poi.tscn",
	"res://scenes/weapons/elite_trigger_poi.tscn",
	"res://scenes/weapons/overclock_shrine_poi.tscn",
]
const POI_CLEARANCE := 36.0
const ZONE_CLEARANCE := 48.0
const OVERCLOCK_DURATION_S: float = 12.0
const STREAK_WINDOW_S: float = 45.0
const STREAK_BONUS_PER_STEP: float = 0.25
const STREAK_MAX_BONUS: float = 1.0

var _player: Node2D
var _arena: Node
var _wall_top_y: float
var _wall_bottom_y: float
var _rng := RandomNumberGenerator.new()
var _active_poi: Node2D
var _active_type: int = -1
var _seq: int = 0
var _running: bool = true
var _broadcast_accum: float = 0.0
var _pending_swaps: Dictionary = {} # peer id -> ordered [{id, weapon, coins, xp}]
var _offer_seq: int = 0
var _local_offer: int = -1
var _last_coin_reward: int = 0
var _coin_reward_seq: int = 0
var _elite_scenes: Array[PackedScene] = []
var _pending_elites: Array[Dictionary] = []
var _elite_retry: float = 0.0
var _inventory_synced: bool = false
var _quest_streak: int = 0
var _streak_timer: float = 0.0
var _last_quest_type: int = -1
var _same_type_count: int = 0


static func streak_multiplier(streak: int) -> float:
	return 1.0 + minf(float(maxi(streak - 1, 0)) * STREAK_BONUS_PER_STEP, STREAK_MAX_BONUS)


static func pick_position(player_pos: Vector2, top: float, bottom: float, rng: RandomNumberGenerator) -> Vector2:
	var low := maxf(top + 40.0, player_pos.y - 900.0)
	var high := minf(bottom - 40.0, player_pos.y + 900.0)
	if low > high:
		low = (top + bottom) * 0.5
		high = low
	return Vector2(player_pos.x + rng.randf_range(-900.0, 900.0), rng.randf_range(low, high))


static func pick_type(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(0, 3)


static func pick_next_type(rng: RandomNumberGenerator, last_type: int, repeat_count: int) -> int:
	if last_type < 0 or last_type >= 4 or repeat_count <= 0:
		return rng.randi_range(0, 3)
	if repeat_count >= 2:
		var pick := rng.randi_range(0, 2)
		return pick if pick < last_type else pick + 1
	var total := 3.35
	var roll := rng.randf_range(0.0, total)
	var acc := 0.0
	for i in 4:
		acc += 0.35 if i == last_type else 1.0
		if roll <= acc:
			return i
	return (last_type + 1) % 4


func setup(player_node: Node2D, top: float, bottom: float) -> void:
	_player = player_node
	_wall_top_y = top
	_wall_bottom_y = bottom
	_arena = get_parent()
	# Keep MapQuestSpawner anchored at (0,0) so WrapWorldController shifts/wraps QuestPoi directly.
	add_to_group("wrap_map_container")
	add_to_group("map_quest_spawner")
	_rng.randomize()
	if EventBus:
		EventBus.quest_poi_completed.connect(_on_quest_poi_completed)
		EventBus.enemy_killed.connect(_on_enemy_killed)
		EventBus.weapon_swap_chosen.connect(_on_weapon_swap_chosen)
	if _arena and _arena.has_method("_get_enemy_scenes"):
		for scene: PackedScene in _arena._get_enemy_scenes().values():
			if scene == null:
				continue
			var candidate := scene.instantiate()
			# Pools also contain full bosses. Never instantiate a boss as a quest elite.
			var is_boss_scene := "boss" in scene.resource_path.get_file().to_lower()
			if candidate is EnemyBase and candidate.enemy_data != null \
					and not ("/bosses/" in candidate.enemy_data.resource_path) \
					and not is_boss_scene:
				_elite_scenes.append(scene)
			candidate.free()


func _exit_tree() -> void:
	if EventBus:
		if EventBus.enemy_killed.is_connected(_on_enemy_killed):
			EventBus.enemy_killed.disconnect(_on_enemy_killed)
		if EventBus.quest_poi_completed.is_connected(_on_quest_poi_completed):
			EventBus.quest_poi_completed.disconnect(_on_quest_poi_completed)
		if EventBus.weapon_swap_chosen.is_connected(_on_weapon_swap_chosen):
			EventBus.weapon_swap_chosen.disconnect(_on_weapon_swap_chosen)


func _should_simulate() -> bool:
	return CoopManager == null or CoopManager.should_simulate()


func _is_coop() -> bool:
	return CoopManager != null and CoopManager.is_coop()


func _get_wrap_data() -> WrapMapData:
	if is_instance_valid(_arena) and "_wrap_map_data" in _arena:
		return _arena._wrap_map_data as WrapMapData
	return null


func _process(delta: float) -> void:
	if not _running or not _should_simulate():
		return
	if is_instance_valid(_arena) and "_transitioning" in _arena and _arena._transitioning:
		stop()
		return
	if _streak_timer > 0.0:
		_streak_timer = maxf(0.0, _streak_timer - delta)
		if _streak_timer <= 0.0:
			_quest_streak = 0
	_settle_pending_swaps()
	if _is_coop() and not CoopManager.all_peers_arena_ready():
		return
	if _is_coop() and not _inventory_synced:
		_inventory_synced = true
		for p in _players():
			_broadcast_inventory(_peer_id(p))
	if not _pending_elites.is_empty():
		_elite_retry += delta
		if _elite_retry >= 0.5:
			_elite_retry = 0.0
			_flush_elites()
	if not is_instance_valid(_active_poi):
		spawn_next()
		return
	if _active_type == Type.ZONE_CAPTURE and _is_coop():
		_broadcast_accum += delta
		if _broadcast_accum >= 0.2:
			_broadcast_accum = 0.0
			if is_instance_valid(_arena) and _arena.has_method("_coop_broadcast_quest_progress"):
				_arena._coop_broadcast_quest_progress(_seq, _active_poi._progress)


func spawn_next(forced_type: int = -1, force_golden: bool = false) -> void:
	if not is_instance_valid(_player) and PlayerQueryCache:
		_player = PlayerQueryCache.get_player()
	if not _running or not _should_simulate() or is_instance_valid(_active_poi) or not is_instance_valid(_player):
		return
	var quest_type := forced_type if forced_type >= 0 and forced_type < SCENES.size() else pick_next_type(_rng, _last_quest_type, _same_type_count)
	if quest_type == _last_quest_type:
		_same_type_count += 1
	else:
		_last_quest_type = quest_type
		_same_type_count = 1
	var pos := _pick_clear_position(quest_type)
	if not pos.is_finite():
		return
	_seq += 1
	_replace_poi(quest_type, pos, _seq, false, force_golden)
	var is_golden: bool = is_instance_valid(_active_poi) and _active_poi.get("is_golden") == true
	if _is_coop() and is_instance_valid(_arena) and _arena.has_method("_coop_spawn_quest_poi"):
		_arena._coop_spawn_quest_poi(quest_type, pos, _seq, is_golden)


func _shortest_wrap_delta(target: Vector2, origin: Vector2, map_data: WrapMapData) -> Vector2:
	var d := target - origin
	var w := map_data.width
	var h := map_data.height
	if d.x > w * 0.5:
		d.x -= w
	elif d.x < -w * 0.5:
		d.x += w
	if map_data.wrap_y:
		if d.y > h * 0.5:
			d.y -= h
		elif d.y < -h * 0.5:
			d.y += h
	return d


func _wrap_into_player_window(pos: Vector2, player_pos: Vector2, map_data: WrapMapData) -> Vector2:
	var canonical := map_data.wrap_point(pos)
	var d := _shortest_wrap_delta(canonical, player_pos, map_data)
	return player_pos + d


func _pick_clear_position(quest_type: int) -> Vector2:
	var clearance := ZONE_CLEARANCE if quest_type == Type.ZONE_CAPTURE else POI_CLEARANCE
	var map_data := _get_wrap_data()
	var ppos := _player.global_position if is_instance_valid(_player) else Vector2.ZERO

	if map_data != null:
		var w := map_data.width
		var h := map_data.height
		var y_min := 0.0 if map_data.wrap_y else 96.0
		var y_max := h if map_data.wrap_y else (h - 96.0)
		var hidden_fallback := Vector2.INF
		var visible_fallback := Vector2.INF

		# Prefer reachable floor across the wrap-around map and outside current viewport
		# so the player crosses the arena (matching MMC playtest rule).
		for _attempt in 256:
			var cand := Vector2(_rng.randf_range(0.0, w), _rng.randf_range(y_min, y_max))
			if not map_data.is_point_walkable(cand, clearance):
				continue
			var rel := _shortest_wrap_delta(cand, ppos, map_data)
			var dist := rel.length()
			if dist < 240.0:
				continue
			var out_of_view := absf(rel.x) > 360.0 or absf(rel.y) > 220.0
			if out_of_view and dist >= 420.0:
				return _wrap_into_player_window(cand, ppos, map_data)
			if out_of_view and not hidden_fallback.is_finite():
				hidden_fallback = cand
			elif not visible_fallback.is_finite():
				visible_fallback = cand

		if hidden_fallback.is_finite():
			return _wrap_into_player_window(hidden_fallback, ppos, map_data)
		if visible_fallback.is_finite():
			return _wrap_into_player_window(visible_fallback, ppos, map_data)

		var safe := map_data.find_safe_spawn_position(ppos, 320.0, 200.0, clearance)
		if map_data.is_point_walkable(safe, clearance):
			return _wrap_into_player_window(safe, ppos, map_data)
		return _wrap_into_player_window(map_data.player_spawn, ppos, map_data)

	# Non-wrap arena fallback
	for _attempt in 64:
		var pos := pick_position(ppos, _wall_top_y, _wall_bottom_y, _rng)
		if pos.distance_to(ppos) < 180.0:
			continue
		if _position_clear_physics(pos, clearance):
			return pos
	return ppos + Vector2(220.0, 0.0)


func _position_clear_physics(pos: Vector2, clearance: float) -> bool:
	if not pos.is_finite():
		return false
	var world := get_world_2d()
	if world == null or world.direct_space_state == null:
		return true
	var params := PhysicsShapeQueryParameters2D.new()
	var shape := CircleShape2D.new()
	shape.radius = clearance
	params.shape = shape
	params.transform = Transform2D(0.0, pos)
	params.collision_mask = 1
	return world.direct_space_state.intersect_shape(params, 1).is_empty()


const _POI_SCENES: Array[PackedScene] = [
	preload("res://scenes/weapons/zone_capture_poi.tscn"),
	preload("res://scenes/weapons/chest_poi.tscn"),
	preload("res://scenes/weapons/elite_trigger_poi.tscn"),
	preload("res://scenes/weapons/overclock_shrine_poi.tscn"),
]


func _replace_poi(quest_type: int, pos: Vector2, seq: int, visual_only: bool, force_golden: bool = false) -> void:
	_clear_poi(visual_only)
	var scene: PackedScene = _POI_SCENES[quest_type] if (quest_type >= 0 and quest_type < _POI_SCENES.size()) else null
	if scene == null:
		return
	var poi := scene.instantiate() as Node2D
	poi.name = "QuestPoi_%d" % seq
	poi.visual_only = visual_only
	if quest_type == Type.ZONE_CAPTURE and (force_golden or (not visual_only and _rng.randf() < 0.08)):
		poi.set("is_golden", true)
	poi.position = to_local(pos)
	_active_poi = poi
	_active_type = quest_type
	_seq = seq
	_broadcast_accum = 0.0
	add_child(poi)
	if EventBus:
		EventBus.quest_poi_spawned.emit(poi, quest_type)


func receive_spawn(quest_type: int, pos: Vector2, seq: int, is_golden: bool = false) -> void:
	if _should_simulate() or seq <= _seq or quest_type < 0 or quest_type >= SCENES.size():
		return
	_replace_poi(quest_type, pos, seq, true, is_golden)


func receive_progress(seq: int, fraction: float) -> void:
	if not _should_simulate() and seq == _seq and is_instance_valid(_active_poi) and _active_type == Type.ZONE_CAPTURE:
		_active_poi.set_visual_progress(fraction)


func _clear_poi(emit_completed: bool = false) -> void:
	if not is_instance_valid(_active_poi):
		return
	var old := _active_poi
	_active_poi = null
	if emit_completed and EventBus:
		EventBus.quest_poi_completed.emit(old, _active_type)
	if old.get_parent() == self:
		remove_child(old)
	old.queue_free()


func stop() -> void:
	_running = false
	_pending_swaps.clear()
	_pending_elites.clear()
	_local_offer = -1
	_quest_streak = 0
	_streak_timer = 0.0
	_cancel_panel()
	_clear_poi(true)
	if _is_coop() and CoopManager.is_host() and _has_connected_peer():
		rpc("_rpc_stop")


@rpc("authority", "call_remote", "reliable")
func _rpc_stop() -> void:
	_running = false
	_pending_swaps.clear()
	_pending_elites.clear()
	_local_offer = -1
	_quest_streak = 0
	_streak_timer = 0.0
	_cancel_panel()
	_clear_poi(true)


func _streak_suffix() -> String:
	if _quest_streak < 2:
		return ""
	var pct := int(roundf((streak_multiplier(_quest_streak) - 1.0) * 100.0))
	if Loc:
		return Loc.t("QUEST_STREAK_SUFFIX") % [_quest_streak, pct]
	return " · STREAK x%d (+%d%%)" % [_quest_streak, pct]


func _emit_quest_toast(text: String, color: Color, duration: float = 2.6, sfx_key: String = "") -> void:
	if not sfx_key.is_empty() and SFX:
		SFX.play(sfx_key, -2.0)
	if EventBus:
		EventBus.hud_toast_requested.emit(text, color, duration)


func _on_quest_poi_completed(poi: Node, quest_type: int) -> void:
	if not _running or not _should_simulate() or poi != _active_poi or quest_type != _active_type:
		return
	var was_golden: bool = poi.get("is_golden") == true
	if _streak_timer > 0.0:
		_quest_streak += 1
	else:
		_quest_streak = 1
	_streak_timer = STREAK_WINDOW_S
	var s_suffix := _streak_suffix()
	match quest_type:
		Type.ZONE_CAPTURE:
			_record_progress(&"zone_completed")
		Type.CHEST:
			_record_progress(&"chest_opened")
	var pos := _active_poi.global_position
	_clear_poi()
	# Spawn successor before any reward modal can pause SP.
	spawn_next()
	match quest_type:
		Type.ZONE_CAPTURE:
			_grant_zone_reward()
			if was_golden:
				_grant_chest_reward(0.5)
				if is_instance_valid(_arena) and "_upgrade_manager" in _arena and _arena._upgrade_manager:
					_arena._upgrade_manager.legendary_inject_pending = true
				if _is_coop():
					for p in _players():
						var um: Variant = p.get("_coop_upgrades")
						if is_instance_valid(um) and "legendary_inject_pending" in um:
							um.legendary_inject_pending = true
				_emit_quest_toast((Loc.t("QUEST_TOAST_GOLD_ZONE") if Loc else "GOLD ZONE!") + s_suffix, Color("ffb84f"), 3.2, "levelup")
			else:
				_emit_quest_toast((Loc.t("QUEST_TOAST_ZONE") if Loc else "ZONE SECURED") + s_suffix, Color("58dfeb"), 2.4, "crystal_collection")
		Type.CHEST:
			var r := _grant_chest_reward()
			var txt := ((Loc.t("QUEST_TOAST_CHEST") % [int(r["coins"]), int(r["xp"])]) if Loc else ("+%d MC · +%d XP" % [int(r["coins"]), int(r["xp"])])) + s_suffix
			_emit_quest_toast(txt, Color("77df82"), 2.4, "crystal_collection")
		Type.ELITE_TRIGGER:
			var er := _grant_chest_reward(QuestRewardMath.ELITE_REWARD_MULT)
			var etxt := ((Loc.t("QUEST_TOAST_ELITE_SPAWN") % int(er["coins"])) if Loc else ("ELITE +%d MC" % int(er["coins"]))) + s_suffix
			_emit_quest_toast(etxt, Color("f2a544"), 2.8, "crystal_collection")
			_spawn_elite.call_deferred(pos)
		Type.OVERCLOCK_SHRINE:
			_record_progress(&"shrine_activated")
			for p in _players():
				if is_instance_valid(p) and p.has_method("apply_overclock_buff"):
					p.call("apply_overclock_buff", OVERCLOCK_DURATION_S, 1.30, 1.25, 1.25)
			_grant_chest_reward(0.5)
			var otxt := ((Loc.t("QUEST_TOAST_OVERCLOCK") % int(OVERCLOCK_DURATION_S)) if Loc else ("OVERCLOCK %ds" % int(OVERCLOCK_DURATION_S))) + s_suffix
			_emit_quest_toast(otxt, Color("e058ff"), 3.0, "levelup")


func _on_enemy_killed(enemy: Node, _position: Vector2) -> void:
	if not _running or not _should_simulate() or not is_instance_valid(enemy):
		return
	if not bool(enemy.get_meta("map_quest_elite", false)) or enemy.has_meta("map_quest_kill_counted"):
		return
	enemy.set_meta("map_quest_kill_counted", true)
	_record_progress(&"elite_killed")
	var bounty := _grant_chest_reward(0.5)
	var btxt := (Loc.t("QUEST_TOAST_ELITE_KILL") % [int(bounty["coins"]), int(bounty["xp"])]) if Loc else ("ELITE +%d MC · +%d XP" % [int(bounty["coins"]), int(bounty["xp"])])
	_emit_quest_toast(btxt, Color("ffb84f"), 2.8, "crystal_collection")


func _record_progress(kind: StringName) -> void:
	_rpc_record_progress(kind)
	if _is_coop() and _has_connected_peer():
		rpc("_rpc_record_progress", kind)


@rpc("authority", "call_remote", "reliable")
func _rpc_record_progress(kind: StringName) -> void:
	if EventBus:
		EventBus.map_quest_progressed.emit(kind)


func _time_mult() -> float:
	if _is_coop():
		return float(CoopManager.run_state_value("enemy_time_scale_mult", 1.0))
	return RunManager.enemy_time_scale_mult if RunManager else 1.0


func _players() -> Array[Node2D]:
	var players: Array[Node2D] = []
	if not _is_coop():
		if is_instance_valid(_player):
			players.append(_player)
	elif is_instance_valid(_arena):
		for peer_id: int in CoopManager.get_roster():
			var p := _arena.get_node_or_null("Room/Player_%d" % peer_id) as Node2D
			if p:
				players.append(p)
	return players


func _peer_id(p: Node) -> int:
	return int(str(p.name).trim_prefix("Player_")) if _is_coop() else 1


func _grant_chest_reward(bonus: float = 1.0) -> Dictionary:
	if not _should_simulate():
		return {"coins": 0, "xp": 0}
	var mult := _time_mult() * bonus * streak_multiplier(_quest_streak)
	var coins := QuestRewardMath.chest_coin_count(mult, _rng)
	var xp := QuestRewardMath.chest_xp_value(mult)
	for p in _players():
		_grant_currency(p, coins, xp)
	return {"coins": coins, "xp": xp}


func _grant_currency(p: Node, coins: int, xp: int) -> void:
	if not _should_simulate():
		return
	if _is_coop():
		if p.has_method("gain_xp"):
			p.gain_xp(xp)
		_coin_reward_seq += 1
		var pid := _peer_id(p)
		if pid == CoopManager.local_peer_id():
			if MetaProgression:
				MetaProgression.add_dropped_meat_coins(coins)
		elif _peer_connected(pid):
			rpc_id(pid, "_rpc_receive_coins", _coin_reward_seq, coins)
	else:
		if MetaProgression:
			MetaProgression.add_dropped_meat_coins(coins)
		if EventBus:
			EventBus.xp_gem_collected.emit(xp)


@rpc("authority", "call_remote", "reliable")
func _rpc_receive_coins(reward_id: int, coins: int) -> void:
	if reward_id <= _last_coin_reward or coins <= 0:
		return
	_last_coin_reward = reward_id
	if MetaProgression:
		MetaProgression.add_dropped_meat_coins(coins)


func _grant_zone_reward() -> void:
	if not _should_simulate():
		return
	_settle_pending_swaps()
	var unlocked_candidates := _reward_weapon_indices()
	if unlocked_candidates.is_empty():
		_grant_chest_reward()
		return
	for p in _players():
		var pid := _peer_id(p)
		if not _peer_connected(pid):
			continue
		var wm := p.get_node_or_null("WeaponManager") as WeaponManager
		if wm == null:
			continue
		var owned_ids: Array[StringName] = wm.get_weapon_ids()
		var player_candidates: Array[int] = []
		for idx: int in unlocked_candidates:
			var wd: WeaponData = ArenaBootstrap.ALL_WEAPON_DATA[idx]
			if wd != null and not (wd.weapon_id in owned_ids):
				player_candidates.append(idx)
		if player_candidates.is_empty():
			_grant_currency(p, QuestRewardMath.chest_coin_count(_time_mult(), _rng), QuestRewardMath.chest_xp_value(_time_mult()))
			continue
		var index: int = player_candidates[_rng.randi_range(0, player_candidates.size() - 1)]
		if wm.locked:
			_grant_currency(p, QuestRewardMath.chest_coin_count(_time_mult(), _rng), QuestRewardMath.chest_xp_value(_time_mult()))
		elif wm.get_weapon_count() < WeaponManager.MAX_WEAPONS:
			_apply_weapon(pid, index, -1)
		elif _player_dead(p):
			_grant_currency(p, QuestRewardMath.chest_coin_count(_time_mult(), _rng), QuestRewardMath.chest_xp_value(_time_mult()))
		else:
			_offer_seq += 1
			var queue: Array = _pending_swaps.get(pid, [])
			queue.append({
				"id": _offer_seq,
				"weapon": index,
				"coins": QuestRewardMath.chest_coin_count(_time_mult(), _rng),
				"xp": QuestRewardMath.chest_xp_value(_time_mult()),
			})
			_pending_swaps[pid] = queue
			if queue.size() == 1:
				_send_offer(pid)


## Indices into ArenaBootstrap.ALL_WEAPON_DATA (identical on every peer, RPC-safe).
## Only weapons unlocked on the host/local profile are offered.
func _reward_weapon_indices() -> Array[int]:
	var out: Array[int] = []
	for i in ArenaBootstrap.ALL_WEAPON_DATA.size():
		var data: WeaponData = ArenaBootstrap.ALL_WEAPON_DATA[i]
		if data == null:
			continue
		var id: StringName = data.weapon_id
		if MetaProgression == null or MetaProgression.has_weapon_unlocked(id):
			var scene_path := "res://scenes/weapons/%s.tscn" % id
			if ResourceLoader.exists(scene_path):
				out.append(i)
	return out


func _send_offer(pid: int) -> void:
	_settle_pending_swaps()
	if not _running or not _pending_swaps.has(pid):
		return
	_broadcast_inventory(pid)
	var offer: Dictionary = _pending_swaps[pid][0]
	if not _is_coop() or pid == CoopManager.local_peer_id():
		_rpc_offer_weapon(offer.id, offer.weapon)
	elif _peer_connected(pid):
		rpc_id(pid, "_rpc_offer_weapon", offer.id, offer.weapon)


@rpc("authority", "call_remote", "reliable")
func _rpc_offer_weapon(offer_id: int, weapon_index: int) -> void:
	_local_offer = offer_id
	if EventBus and weapon_index >= 0 and weapon_index < ArenaBootstrap.ALL_WEAPON_DATA.size():
		EventBus.weapon_swap_offered.emit(ArenaBootstrap.ALL_WEAPON_DATA[weapon_index])


func _has_connected_peer() -> bool:
	return multiplayer != null and multiplayer.has_multiplayer_peer() and multiplayer.multiplayer_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


func _on_weapon_swap_chosen(replace_index: int) -> void:
	if _local_offer < 0:
		return
	var offer_id := _local_offer
	_local_offer = -1
	if _should_simulate():
		_resolve_swap(CoopManager.local_peer_id() if _is_coop() else 1, offer_id, replace_index)
	elif _has_connected_peer():
		rpc_id(1, "_rpc_choose_weapon", offer_id, replace_index)


@rpc("any_peer", "call_remote", "reliable")
func _rpc_choose_weapon(offer_id: int, replace_index: int) -> void:
	if CoopManager and CoopManager.is_host():
		_resolve_swap(multiplayer.get_remote_sender_id(), offer_id, replace_index)


func _resolve_swap(pid: int, offer_id: int, replace_index: int) -> void:
	if not _should_simulate() or not _running:
		return
	_settle_pending_swaps()
	var queue: Array = _pending_swaps.get(pid, [])
	if queue.is_empty() or int(queue[0].id) != offer_id:
		return
	var p := _player_for_peer(pid)
	if not is_instance_valid(p):
		queue.pop_front()
		if queue.is_empty():
			_pending_swaps.erase(pid)
		else:
			_pending_swaps[pid] = queue
		return
	var wm := p.get_node_or_null("WeaponManager") as WeaponManager
	# Slot 0 is the fixed starter weapon: reject malformed/Slot-0 attempts without consuming the offer.
	if replace_index < -1 or replace_index == 0:
		return
	var offer: Dictionary = queue.pop_front()
	# Missing WeaponManager or stale slot index (>= weapon count) falls back to currency so the swap queue never jams.
	if wm == null or replace_index < 0 or replace_index >= wm.get_weapon_count():
		_grant_currency(p, int(offer.coins), int(offer.xp))
	else:
		_apply_weapon(pid, int(offer.weapon), replace_index)
	if queue.is_empty():
		_pending_swaps.erase(pid)
	else:
		_pending_swaps[pid] = queue
		_send_offer.call_deferred(pid)


func _settle_pending_swaps() -> void:
	if not _running or not _should_simulate():
		return
	for pid: int in _pending_swaps.keys():
		if not _peer_connected(pid):
			_pending_swaps.erase(pid)
			continue
		var p := _player_for_peer(pid)
		if not is_instance_valid(p) or p.is_queued_for_deletion():
			_pending_swaps.erase(pid)
			_cancel_peer_offer(pid)
			continue
		if not _player_dead(p):
			continue
		var offers: Array = _pending_swaps[pid]
		_pending_swaps.erase(pid)
		_cancel_peer_offer(pid)
		for offer: Dictionary in offers:
			_grant_currency(p, int(offer.coins), int(offer.xp))


func _peer_connected(pid: int) -> bool:
	if not _is_coop():
		return pid == 1
	return pid == CoopManager.local_peer_id() or (_has_connected_peer() and CoopManager.get_roster().has(pid) and multiplayer.get_peers().has(pid))


func _player_dead(p: Node) -> bool:
	var health := p.get_node_or_null("HealthComponent")
	return health != null and bool(health.get("is_dead"))


func _cancel_peer_offer(pid: int) -> void:
	if not _is_coop() or pid == CoopManager.local_peer_id():
		_rpc_cancel_offer()
	elif _peer_connected(pid) and _has_connected_peer():
		rpc_id(pid, "_rpc_cancel_offer")


@rpc("authority", "call_remote", "reliable")
func _rpc_cancel_offer() -> void:
	_local_offer = -1
	_cancel_panel()


func _player_for_peer(pid: int) -> Node2D:
	if not _is_coop():
		return _player
	if not is_instance_valid(_arena):
		return null
	return _arena.get_node_or_null("Room/Player_%d" % pid) as Node2D


func _apply_weapon(pid: int, weapon_index: int, replace_index: int) -> void:
	_rpc_apply_weapon(pid, weapon_index, replace_index)
	if _is_coop():
		_broadcast_inventory(pid)


@rpc("authority", "call_remote", "reliable")
func _rpc_apply_weapon(pid: int, weapon_index: int, replace_index: int) -> void:
	if weapon_index < 0 or weapon_index >= ArenaBootstrap.ALL_WEAPON_DATA.size():
		return
	var p := _player_for_peer(pid)
	if p == null:
		return
	var wm := p.get_node_or_null("WeaponManager") as WeaponManager
	if wm == null:
		return
	var data: WeaponData = ArenaBootstrap.ALL_WEAPON_DATA[weapon_index]
	if data == null:
		return
	var scene := load("res://scenes/weapons/%s.tscn" % data.weapon_id) as PackedScene
	if scene == null:
		return
	if replace_index >= 0:
		wm.remove_weapon(replace_index)
	wm.add_weapon(scene.instantiate())


func _broadcast_inventory(pid: int) -> void:
	if not _is_coop() or not _has_connected_peer():
		return
	var p := _player_for_peer(pid)
	if not is_instance_valid(p):
		return
	var wm := p.get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		rpc("_rpc_inventory", pid, wm.get_weapon_ids())


@rpc("authority", "call_remote", "reliable")
func _rpc_inventory(pid: int, weapon_ids: Array) -> void:
	var p := _player_for_peer(pid)
	if not is_instance_valid(p):
		return
	var wm := p.get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		wm.restore_weapon_ids(weapon_ids)


func _cancel_panel() -> void:
	if is_instance_valid(_arena):
		var panel := _arena.get_node_or_null("UI/WeaponSwapPanel")
		if panel and panel.has_method("cancel_all"):
			panel.cancel_all()


func _spawn_elite(pos: Vector2) -> Node:
	if not _running or not _should_simulate() or _elite_scenes.is_empty():
		return null
	var scene := _elite_scenes[_rng.randi_range(0, _elite_scenes.size() - 1)]
	_pending_elites.append({"scene": scene, "position": pos})
	return _flush_elites()


func _flush_elites() -> Node:
	if _pending_elites.is_empty() or not _running or not _should_simulate():
		return null
	var request: Dictionary = _pending_elites[0]
	var scene: PackedScene = request.scene
	var desired: Vector2 = request.position + Vector2(120.0, 0.0)
	var spawn_pos := desired
	var map_data := _get_wrap_data()
	if map_data != null:
		var safe := map_data.find_safe_spawn_position(request.position, 80.0, 80.0, 26.0)
		var ppos := _player.global_position if is_instance_valid(_player) else desired
		spawn_pos = _wrap_into_player_window(safe, ppos, map_data)
	_pending_elites.pop_front()
	if is_instance_valid(_arena) and _arena.has_method("_spawn_quest_elite"):
		return _arena._spawn_quest_elite(scene.resource_path, spawn_pos)
	return null

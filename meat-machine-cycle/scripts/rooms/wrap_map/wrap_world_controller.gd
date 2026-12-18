## WrapWorldController — Seamless camera-centered Torus/Tube wrap-around coordinator.
##
## Strategy (zero visual seam, zero broken Euclidean AI/weapons/beams):
## 1) The static map & colliders are tiled identically across [-W, 2W) x [-H, 2H) (Torus)
##    or [-W, 2W) x [0, H) (Tube).
## 2) Whenever the local player crosses outside [0, W) (or [0, H) in Torus), we atomically
##    shift the player AND all dynamic scene entities by the exact integer multiple +-W / +-H.
##    Because the surrounding tiles are pixel-identical, the transition has 0.00 px visual jump!
## 3) Offscreen enemies/pickups/destructibles farther than W/2 (or H/2) from the player are
##    wrapped modulo (W, H) back into [-W/2, +W/2) around the player so pursuit stays circular.
class_name WrapWorldController
extends Node

signal world_shifted(shift: Vector2)

var map_data: WrapMapData = null
var room: Node2D = null
var player: CharacterBody2D = null
var renderer: WrapMapRenderer = null

var _destructibles: Array[Node2D] = []
var _wrap_tick: int = 0
var _wrapped_parents: Dictionary = {}


func setup(p_room: Node2D, p_player: CharacterBody2D, p_data: WrapMapData, p_renderer: WrapMapRenderer) -> void:
	room = p_room
	player = p_player
	map_data = p_data
	renderer = p_renderer
	WrapMapData.active_map_data = map_data
	process_physics_priority = -50

	if map_data:
		var spawn_players: Array[Node2D] = []
		var seen_ids: Dictionary = {}
		if is_instance_valid(room):
			for child in room.get_children():
				if is_instance_valid(child) and child is Node2D and child.is_in_group("player"):
					var cid := child.get_instance_id()
					if not seen_ids.has(cid):
						seen_ids[cid] = true
						spawn_players.append(child as Node2D)
		if is_instance_valid(player):
			var pid := player.get_instance_id()
			if not seen_ids.has(pid):
				seen_ids[pid] = true
				spawn_players.append(player)
		spawn_players.sort_custom(_compare_spawn_players)
		for slot_idx in spawn_players.size():
			var sp := spawn_players[slot_idx]
			if slot_idx == 0:
				sp.global_position = map_data.player_spawn
			else:
				sp.global_position = _find_coop_spawn_slot(slot_idx, map_data)

		if is_instance_valid(player):
			_configure_camera(player)
			if is_instance_valid(renderer):
				renderer.update_active_colliders(player.global_position)

	_spawn_destructibles()


static func _compare_spawn_players(a: Node2D, b: Node2D) -> bool:
	var ka := _player_sort_key(a)
	var kb := _player_sort_key(b)
	if ka != kb:
		return ka < kb
	return String(a.name) < String(b.name)


static func _player_sort_key(n: Node2D) -> int:
	var nname := String(n.name)
	if nname.begins_with("Player_"):
		var suffix := nname.substr(7)
		if suffix.is_valid_int():
			return int(suffix)
	return 0


static func _find_coop_spawn_slot(slot_idx: int, data: WrapMapData) -> Vector2:
	var origin := data.player_spawn
	var step := 48.0 * float(slot_idx)
	var y_pad := minf(72.0, data.height * 0.45)
	var cardinal: Array[Vector2] = [
		Vector2(step, 0.0),
		Vector2(-step, 0.0),
		Vector2(0.0, step),
		Vector2(0.0, -step),
		Vector2(step, step),
		Vector2(-step, step),
		Vector2(step, -step),
		Vector2(-step, -step),
	]
	for off in cardinal:
		var cand := origin + off
		if not data.wrap_y:
			cand.y = clampf(cand.y, y_pad, data.height - y_pad)
		if data.is_point_walkable(cand, 22.0):
			return cand
	for radius: float in [64.0, 96.0, 128.0, 160.0]:
		for i in 16:
			var ang := (float(i) / 16.0) * TAU
			var cand := origin + Vector2(cos(ang), sin(ang)) * radius
			if not data.wrap_y:
				cand.y = clampf(cand.y, y_pad, data.height - y_pad)
			if data.is_point_walkable(cand, 22.0):
				return cand
	return origin


func _exit_tree() -> void:
	if WrapMapData.active_map_data == map_data:
		WrapMapData.active_map_data = null


func _configure_camera(p: CharacterBody2D) -> void:
	var cam := p.get_node_or_null("Camera2D") as Camera2D
	if not cam or not map_data:
		return
	cam.limit_left = -1000000
	cam.limit_right = 1000000
	if map_data.wrap_y:
		cam.limit_top = -1000000
		cam.limit_bottom = 1000000
	else:
		cam.limit_top = 0
		cam.limit_bottom = int(map_data.height)
	if ScreenShakeSystem:
		ScreenShakeSystem.register_camera(cam)


func _spawn_destructibles() -> void:
	if not map_data or not is_instance_valid(room):
		return
	for slot_idx in map_data.destructible_slots.size():
		var slot: Dictionary = map_data.destructible_slots[slot_idx]
		var tex_path: String = str(slot.get("tex", ""))
		var tex := _load_tex(tex_path)
		if not tex:
			continue
		var kind: String = str(slot.get("kind", "water"))
		var drop_type := DestructibleDecoration.DropType.HEALTH if kind == "water" else DestructibleDecoration.DropType.XP_GEM
		var target_sz := float(slot.get("size", 58.0))
		var tsize := tex.get_size()
		var norm_scale := target_sz / maxf(1.0, maxf(tsize.x, tsize.y))
		var pos := Vector2(float(slot.get("x", 0.0)), float(slot.get("y", 0.0)))

		var dest := DestructibleDecoration.new()
		dest.name = "Destructible_%d" % slot_idx
		dest.network_synced = true
		dest.position = pos
		dest.z_index = clampi(int(pos.y * 0.25), -4095, 4095)
		dest.setup(tex, norm_scale, drop_type, Callable())
		if CoopManager and CoopManager.is_coop():
			dest.set_multiplayer_authority(1)
		room.add_child(dest)
		_destructibles.append(dest)


func _load_tex(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var r := ResourceLoader.load(res_path)
		if r is Texture2D:
			return r as Texture2D
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _resolve_wrap_anchor() -> Node2D:
	if EnemyBase.is_live_player(player):
		return player
	var live := EnemyBase.get_live_players()
	if not live.is_empty():
		return live[0]
	return player if is_instance_valid(player) else null


func _physics_process(_delta: float) -> void:
	if not map_data or not is_instance_valid(room):
		return
	var tree := get_tree()
	if tree == null:
		return
	if not is_instance_valid(player):
		var p_node: Variant = PlayerQueryCache.get_player() if PlayerQueryCache else null
		if is_instance_valid(p_node) and p_node is CharacterBody2D:
			player = p_node as CharacterBody2D
			_configure_camera(player)
		else:
			var players := tree.get_nodes_in_group("player")
			if players.size() > 0 and is_instance_valid(players[0]) and players[0] is CharacterBody2D:
				player = players[0] as CharacterBody2D
				_configure_camera(player)
			else:
				return

	var w := map_data.width
	var h := map_data.height
	if w <= 0.0 or h <= 0.0:
		return
	var wrap_y := map_data.wrap_y
	var anchor := _resolve_wrap_anchor()
	if not is_instance_valid(anchor):
		return
	var ppos := anchor.global_position
	if not is_finite(ppos.x) or not is_finite(ppos.y):
		return

	# On Co-op Clients, Host owns all replicated entity coordinates (via MultiplayerSynchronizer).
	# Update local active colliders and wrap local destructibles around local player (or spectated camera when downed) — never shift Host-owned entities!
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		if not EnemyBase.is_live_player(player):
			var vp := get_viewport()
			var cam := vp.get_camera_2d() if vp else null
			if is_instance_valid(cam):
				var cc := cam.get_screen_center_position()
				if is_finite(cc.x) and is_finite(cc.y):
					ppos = cc
		if is_instance_valid(renderer):
			renderer.update_active_colliders(ppos)
		_wrap_destructibles_around(ppos, w, h, wrap_y)
		return

	# 1) Atomic World-Shift when active living anchor crosses canonical [0, W) x [0, H) seam (always 60 Hz)
	var shift_x := 0.0
	var shift_y := 0.0
	if ppos.x < 0.0:
		shift_x = w * ceilf(-ppos.x / w)
	elif ppos.x >= w:
		shift_x = -w * floorf(ppos.x / w)

	if wrap_y:
		if ppos.y < 0.0:
			shift_y = h * ceilf(-ppos.y / h)
		elif ppos.y >= h:
			shift_y = -h * floorf(ppos.y / h)

	var shifted := (shift_x != 0.0 or shift_y != 0.0)
	if shifted:
		_apply_world_shift(Vector2(shift_x, shift_y))
		ppos = anchor.global_position
		if not is_finite(ppos.x) or not is_finite(ppos.y):
			return

	if is_instance_valid(renderer):
		renderer.update_active_colliders(ppos)

	# 2) Offscreen relative entity wrapping so enemies & pickups stay within [-W/2, +W/2) of active living anchor.
	# Staggered cadence: QuestPOIs (at most 1 node) every tick; enemies @ 30 Hz (2-tick max);
	# pickups (single deduplicated "pickup" group) + destructibles @ 15 Hz (4-tick max) or on shift.
	var tick := _wrap_tick
	_wrap_tick = tick + 1
	var half_w := w * 0.5
	var half_h := h * 0.5
	var px := ppos.x
	var py := ppos.y

	if shifted or (tick & 1) == 0:
		var wrapped_any_enemy := false
		var has_boss := tree.get_node_count_in_group(&"boss") > 0
		if not has_boss and EnemyQueryCache:
			var positions := EnemyQueryCache.get_enemy_positions()
			var enemies_2d := EnemyQueryCache._cache_2d
			var count := mini(positions.size(), enemies_2d.size())
			for i in count:
				var ep := positions[i]
				var ex := ep.x
				var ey := ep.y
				var adj_x := 0.0
				var rx := ex - px
				if rx > half_w or rx < -half_w:
					if not is_finite(ex) or ex > 1e8:
						continue
					adj_x = -w * floorf((rx + half_w) / w)
				var adj_y := 0.0
				if wrap_y:
					var ry := ey - py
					if ry > half_h or ry < -half_h:
						if not is_finite(ey) or ey > 1e8:
							continue
						adj_y = -h * floorf((ry + half_h) / h)
				if adj_x != 0.0 or adj_y != 0.0:
					var en := enemies_2d[i]
					if is_instance_valid(en):
						var cur := en.global_position
						if is_finite(cur.x) and is_finite(cur.y):
							en.global_position = Vector2(cur.x + adj_x, cur.y + adj_y)
							wrapped_any_enemy = true
		else:
			if has_boss:
				_wrapped_parents.clear()
			var enemies: Array = EnemyQueryCache.get_enemy_nodes_2d() if EnemyQueryCache else tree.get_nodes_in_group(&"enemy")
			for e in enemies:
				if not is_instance_valid(e):
					continue
				var en := e as Node2D
				if en == null:
					continue
				# Composite bosses (DieAgoBoss, DerFitnessinstruktorBoss) must wrap atomically
				# as a parent coordinator rather than splitting child limbs across the seam.
				var target_node: Node2D = en
				if has_boss:
					var parent := en.get_parent()
					if parent is Node2D and parent.is_in_group(&"boss") and not parent.is_in_group(&"wrap_map_container"):
						var pid := parent.get_instance_id()
						if _wrapped_parents.has(pid):
							continue
						_wrapped_parents[pid] = true
						target_node = parent as Node2D
				var ep := target_node.global_position
				var ex := ep.x
				var ey := ep.y
				if not is_finite(ex) or not is_finite(ey):
					continue
				var adj_x := 0.0
				var rx := ex - px
				if rx > half_w or rx < -half_w:
					adj_x = -w * floorf((rx + half_w) / w)
				var adj_y := 0.0
				if wrap_y:
					var ry := ey - py
					if ry > half_h or ry < -half_h:
						adj_y = -h * floorf((ry + half_h) / h)
				if adj_x != 0.0 or adj_y != 0.0:
					target_node.global_position = Vector2(ex + adj_x, ey + adj_y)
					wrapped_any_enemy = true
		if wrapped_any_enemy and EnemyQueryCache:
			EnemyQueryCache.mark_positions_dirty()

	# Keep allies and turrets wrapped within the local player's half-map window
	if shifted or (tick & 3) == 2:
		for grp in [&"ally", &"tacker_turret"]:
			if tree.get_node_count_in_group(grp) == 0:
				continue
			for a in tree.get_nodes_in_group(grp):
				if not is_instance_valid(a) or not (a is Node2D):
					continue
				var a2 := a as Node2D
				var ap := a2.global_position
				if not is_finite(ap.x) or not is_finite(ap.y):
					continue
				var adj_x := 0.0
				var rx := ap.x - px
				if rx > half_w or rx < -half_w:
					adj_x = -w * floorf((rx + half_w) / w)
				var adj_y := 0.0
				if wrap_y:
					var ry := ap.y - py
					if ry > half_h or ry < -half_h:
						adj_y = -h * floorf((ry + half_h) / h)
				if adj_x != 0.0 or adj_y != 0.0:
					a2.global_position = Vector2(ap.x + adj_x, ap.y + adj_y)

	# Active QuestPOIs (typically 0-1 node): keep 60 Hz so single-tick queries stay exact.
	if tree.get_node_count_in_group(&"quest_poi") > 0:
		for n in tree.get_nodes_in_group(&"quest_poi"):
			if not is_instance_valid(n) or not (n is Node2D):
				continue
			var n2 := n as Node2D
			var np := n2.global_position
			if not is_finite(np.x) or not is_finite(np.y):
				continue
			var adj_x := 0.0
			var rx := np.x - px
			if rx > half_w or rx < -half_w:
				adj_x = -w * floorf((rx + half_w) / w)
			var adj_y := 0.0
			if wrap_y:
				var ry := np.y - py
				if ry > half_h or ry < -half_h:
					adj_y = -h * floorf((ry + half_h) / h)
			if adj_x != 0.0 or adj_y != 0.0:
				n2.global_position = Vector2(np.x + adj_x, np.y + adj_y)

	# All pickups (XPGem, MeatcoinPickup, HealthPickup, MagnetPickup, RedactedFile) share group "pickup".
	if shifted or (tick & 3) == 1:
		if tree.get_node_count_in_group(&"pickup") > 0:
			for n in tree.get_nodes_in_group(&"pickup"):
				if not is_instance_valid(n) or not (n is Node2D):
					continue
				var n2 := n as Node2D
				var np := n2.global_position
				if not is_finite(np.x) or not is_finite(np.y):
					continue
				var adj_x := 0.0
				var rx := np.x - px
				if rx > half_w or rx < -half_w:
					adj_x = -w * floorf((rx + half_w) / w)
				var adj_y := 0.0
				if wrap_y:
					var ry := np.y - py
					if ry > half_h or ry < -half_h:
						adj_y = -h * floorf((ry + half_h) / h)
				if adj_x != 0.0 or adj_y != 0.0:
					n2.global_position = Vector2(np.x + adj_x, np.y + adj_y)

		_wrap_destructibles_around(Vector2(px, py), w, h, wrap_y)


func _wrap_destructibles_around(center: Vector2, w: float, h: float, wrap_y: bool) -> void:
	var half_w := w * 0.5
	var half_h := h * 0.5
	var px := center.x
	var py := center.y
	var idx := _destructibles.size() - 1
	while idx >= 0:
		var dest: Variant = _destructibles[idx]
		if not is_instance_valid(dest):
			_destructibles.remove_at(idx)
		else:
			var d2 := dest as Node2D
			var dp := d2.global_position
			if is_finite(dp.x) and is_finite(dp.y):
				var adj_x := 0.0
				var rx := dp.x - px
				if rx > half_w or rx < -half_w:
					adj_x = -w * floorf((rx + half_w) / w)
				var adj_y := 0.0
				if wrap_y:
					var ry := dp.y - py
					if ry > half_h or ry < -half_h:
						adj_y = -h * floorf((ry + half_h) / h)
				if adj_x != 0.0 or adj_y != 0.0:
					d2.global_position = Vector2(dp.x + adj_x, dp.y + adj_y)
		idx -= 1


func _wrap_delta_into_window(rel: Vector2, w: float, h: float, half_w: float, half_h: float) -> Vector2:
	var adj := Vector2.ZERO
	if not is_finite(rel.x) or not is_finite(rel.y) or w <= 0.0 or h <= 0.0:
		return adj
	if rel.x > half_w or rel.x < -half_w:
		adj.x = -w * floorf((rel.x + half_w) / w)
	if map_data and map_data.wrap_y:
		if rel.y > half_h or rel.y < -half_h:
			adj.y = -h * floorf((rel.y + half_h) / h)
	return adj


func _apply_world_shift(shift: Vector2) -> void:
	if not is_finite(shift.x) or not is_finite(shift.y):
		return
	var tree := get_tree()
	# Shift all dynamic Node2D children of room (leaving static WrapMapRenderer anchored at 0,0)
	var shifted_ids: Dictionary = {}
	for child in room.get_children():
		if not is_instance_valid(child) or not (child is Node2D):
			continue
		if child == renderer or child.is_in_group("wrap_map_renderer") or child.is_in_group("arena_floor") or child.is_in_group("wrap_map_container"):
			continue
		if child is RoomManager:
			continue
		(child as Node2D).global_position += shift
		shifted_ids[child.get_instance_id()] = true

	# Also shift any dynamic scene-root projectiles/VFX/enemies that might be parented outside $Room
	if tree != null:
		var scene := tree.current_scene
		if is_instance_valid(scene):
			for child in scene.get_children():
				if child == room or not is_instance_valid(child) or not (child is Node2D):
					continue
				if child.is_in_group("wrap_map_renderer") or child.is_in_group("arena_floor") or child.is_in_group("wrap_map_container"):
					continue
				var cid := child.get_instance_id()
				if not shifted_ids.has(cid):
					(child as Node2D).global_position += shift
					shifted_ids[cid] = true

		# Shift active QuestPOIs directly (their parent MapQuestSpawner stays anchored at 0,0)
		for poi in tree.get_nodes_in_group("quest_poi"):
			if not is_instance_valid(poi) or not (poi is Node2D):
				continue
			var pid := poi.get_instance_id()
			if not shifted_ids.has(pid):
				(poi as Node2D).global_position += shift
				shifted_ids[pid] = true

	# Keep camera locked instantaneously without smoothing lag
	if is_instance_valid(player):
		var cam := player.get_node_or_null("Camera2D") as Camera2D
		if cam:
			cam.reset_smoothing()

	# Notify overlays, top_level trails, and delayed telegraphs about the atomic world shift.
	if tree != null:
		tree.call_group(&"wrap_shift_listener", &"on_wrap_world_shift", shift)
	world_shifted.emit(shift)

	EnemyBase.clear_frame_caches()
	if EnemyQueryCache:
		EnemyQueryCache.mark_positions_dirty()
	if DecorationQueryCache:
		DecorationQueryCache.invalidate()

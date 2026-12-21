extends Node
## Automated end-to-end verification suite for MMC2D_v0.4 MapQuests:
## - QuestRewardMath, ZoneCaptureMath, EliteScaling
## - Walkable wrap-around spawn validation across all 9 biomes
## - Chest, Zone Capture (normal + golden), Elite Trigger & scaled Elite kill lifecycle
## - WeaponSwapPanel Slot-0 starter protection, Slot-1 swap, and Decline (Coins+XP)
## - WrapWorldController atomic World-Shift & wrap-window preservation on QuestPoi
## - MetaProgression lifetime counters & unlocks (Dr. Fleisch 50, Robert 50, Albune 100)

const ALL_BIOMES: Array[String] = [
	"01_buero", "02_server", "03_ceo", "04_kantine", "05_recycling",
	"06_fleshtek", "07_fleshtek_outpost", "08_gym", "09_cloud",
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("[MAP_QUEST_TEST FAIL] " + msg)


func _ready() -> void:
	call_deferred("_run_all")


func _run_all() -> void:
	await get_tree().process_frame
	if MetaProgression:
		MetaProgression.runs_completed = 1

	_test_pure_math()
	_test_all_9_biomes_spawn_safety()
	await _test_live_arena_quests()
	_test_meta_progression_unlocks()

	print("[MAP_QUEST_TEST] passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_pure_math() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for _i in 20:
		var c := QuestRewardMath.chest_coin_count(1.0, rng)
		_assert(c >= 8 and c <= 12, "chest_coin_count in [8, 12], got %d" % c)
	_assert(QuestRewardMath.chest_xp_value(1.0) == 20, "chest_xp_value(1.0) == 20")
	_assert(QuestRewardMath.elite_xp_value(1.0) == 50, "elite_xp_value(1.0) == 50")
	_assert(QuestRewardMath.elite_xp_value(2.0) == 100, "elite_xp_value(2.0) == 100")

	var p := ZoneCaptureMath.advance(0.0, 13.5, true)
	_assert(is_equal_approx(p, 1.0), "ZoneCapture fills in 13.5s, got %.3f" % p)
	var half_decay := ZoneCaptureMath.advance(1.0, 13.5, false)
	_assert(is_equal_approx(half_decay, 0.5), "ZoneCapture decays at 0.5x when empty, got %.3f" % half_decay)
	_assert(is_equal_approx(ZoneCaptureMath.advance(0.0, 5.0, false), 0.0), "ZoneCapture clamps >= 0")

	_assert(is_equal_approx(EliteScaling.scaled_max_hp(100.0), 600.0), "Elite HP 6x")
	_assert(is_equal_approx(EliteScaling.scaled_contact_damage(10.0), 20.0), "Elite DMG 2x")
	_assert(is_equal_approx(EliteScaling.VISUAL_SCALE, 1.5), "Elite scale 1.5x")

	_assert(Loc.t("QUEST_TAG_ZONE") != "QUEST_TAG_ZONE", "Loc QUEST_TAG_ZONE present")
	_assert(Loc.t("QUEST_TAG_GOLD_ZONE") != "QUEST_TAG_GOLD_ZONE", "Loc QUEST_TAG_GOLD_ZONE present")
	_assert(Loc.t("QUEST_TAG_CHEST") != "QUEST_TAG_CHEST", "Loc QUEST_TAG_CHEST present")
	_assert(Loc.t("QUEST_TAG_SHRINE") != "QUEST_TAG_SHRINE", "Loc QUEST_TAG_SHRINE present")
	_assert(Loc.t("SWAP_TITLE") != "SWAP_TITLE", "Loc SWAP_TITLE present")


func _test_all_9_biomes_spawn_safety() -> void:
	for biome_id in ALL_BIOMES:
		var data := WrapMapData.load_for_biome(biome_id)
		_assert(data != null, "%s: WrapMapData loaded" % biome_id)
		if data == null:
			continue
		# Use a lightweight dummy script exposing _wrap_map_data
		var mock_script := GDScript.new()
		mock_script.source_code = "extends Node2D\nvar _wrap_map_data: WrapMapData = null\n"
		mock_script.reload()
		var mock_arena := Node2D.new()
		mock_arena.set_script(mock_script)
		mock_arena.set("_wrap_map_data", data)
		var p_node := Node2D.new()
		p_node.position = data.player_spawn
		mock_arena.add_child(p_node)
		var sp := MapQuestSpawner.new()
		mock_arena.add_child(sp)
		add_child(mock_arena)
		sp.setup(p_node, 0.0, data.height)
		sp._running = false

		for qtype in [MapQuestSpawner.Type.ZONE_CAPTURE, MapQuestSpawner.Type.CHEST, MapQuestSpawner.Type.ELITE_TRIGGER, MapQuestSpawner.Type.OVERCLOCK_SHRINE]:
			var clearance := MapQuestSpawner.ZONE_CLEARANCE if qtype == MapQuestSpawner.Type.ZONE_CAPTURE else MapQuestSpawner.POI_CLEARANCE
			var pos := sp._pick_clear_position(qtype)
			var canonical := data.wrap_point(pos)
			_assert(pos.is_finite(), "%s type=%d picked finite position" % [biome_id, qtype])
			_assert(data.is_point_walkable(canonical, clearance), "%s type=%d pos %s walkable (r=%.0f)" % [biome_id, qtype, str(canonical), clearance])
			if not data.wrap_y:
				_assert(canonical.y >= 80.0 and canonical.y <= data.height - 80.0, "%s tube y inside walls: %.1f" % [biome_id, canonical.y])

		mock_arena.queue_free()


func _test_live_arena_quests() -> void:
	var klaus_res := load("res://resources/characters/klaus_data.tres")
	if GameManager and klaus_res:
		GameManager.selected_character = klaus_res
	if RunManager:
		RunManager._run_active = false
		RunManager.arena_index = 0
		RunManager.selected_biome_index = 0
		RunManager.is_arena_transition = false

	var arena_scene := load("res://scenes/arenas/arena_main.tscn") as PackedScene
	_assert(arena_scene != null, "arena_main.tscn loaded")
	if arena_scene == null:
		return
	var arena := arena_scene.instantiate()
	add_child(arena)
	await get_tree().process_frame
	await get_tree().process_frame
	await get_tree().physics_frame

	var spawner := arena.get_node_or_null("MapQuestSpawner") as MapQuestSpawner
	var indicator := arena.get_node_or_null("UI/QuestIndicator") as QuestIndicator
	var swap_panel := arena.get_node_or_null("UI/WeaponSwapPanel") as WeaponSwapPanel
	var player := arena.get_node_or_null("Room/Player") as CharacterBody2D
	var wrap_ctrl := arena.get_node_or_null("Room/WrapWorldController") as WrapWorldController
	for child in arena.get_children():
		if "xp_to_next_level" in child:
			child.xp_to_next_level = 999999

	_assert(spawner != null, "MapQuestSpawner instantiated in Biom 1")
	_assert(indicator != null, "QuestIndicator instantiated in UI")
	_assert(swap_panel != null, "WeaponSwapPanel instantiated in UI")
	_assert(player != null, "Player exists in Biom 1")
	_assert(wrap_ctrl != null, "WrapWorldController active in Biom 1")
	if spawner == null or player == null or swap_panel == null:
		arena.queue_free()
		return

	# Let spawner auto-spawn initial POI
	await get_tree().process_frame
	_assert(is_instance_valid(spawner._active_poi), "Initial QuestPoi auto-spawned")
	_assert(indicator._active_poi == spawner._active_poi, "QuestIndicator tracks active QuestPoi")

	# 1) Test WrapWorldController atomic shift + wrap window with QuestPoi
	if wrap_ctrl and wrap_ctrl.map_data and is_instance_valid(spawner._active_poi):
		var poi_before := spawner._active_poi as Node2D
		poi_before.global_position = player.global_position + Vector2(320.0, 140.0)
		var delta_before := poi_before.global_position - player.global_position
		player.global_position = Vector2(-24.0, 500.0)
		poi_before.global_position = player.global_position + delta_before
		wrap_ctrl._physics_process(0.016)
		_assert(player.global_position.x > 3000.0, "WrapWorldController shifted player across X seam")
		var delta_after := poi_before.global_position - player.global_position
		_assert(delta_after.distance_to(delta_before) < 0.05, "QuestPoi preserved exact relative delta across seam shift (err=%.3f)" % delta_after.distance_to(delta_before))
		# Far POI (> W/2) wraps into [-W/2, +W/2) window around player
		poi_before.global_position = player.global_position + Vector2(wrap_ctrl.map_data.width * 0.75, 0.0)
		wrap_ctrl._physics_process(0.016)
		_assert(absf(poi_before.global_position.x - player.global_position.x) <= wrap_ctrl.map_data.width * 0.5 + 1.0, "Far QuestPoi wrapped into shortest Torus window")

	# 2) Test CHEST completion -> Coins + XP + meta counter + successor spawned
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.CHEST)
	var chest := spawner._active_poi as ChestPoi
	_assert(chest != null, "ChestPoi spawned")
	var coins_before := MetaProgression.meat_coins
	var chests_before := MetaProgression.map_quest_chests_opened
	var xp_gained := [0]
	var xp_cb := func(amount: int) -> void: xp_gained[0] += amount
	EventBus.xp_gem_collected.connect(xp_cb)
	chest._complete()
	EventBus.xp_gem_collected.disconnect(xp_cb)
	_assert(MetaProgression.meat_coins > coins_before, "Chest granted MeatCoins (%d -> %d)" % [coins_before, MetaProgression.meat_coins])
	_assert(xp_gained[0] >= 20, "Chest granted XP (%d)" % xp_gained[0])
	_assert(MetaProgression.map_quest_chests_opened == chests_before + 1, "Chest incremented map_quest_chests_opened")
	_assert(is_instance_valid(spawner._active_poi) and spawner._active_poi != chest, "Successor QuestPoi spawned immediately after Chest")

	# 3) Test ZONE_CAPTURE (first weapon -> fills Slot 1; second golden zone -> opens WeaponSwapPanel + legendary_inject_pending)
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	_assert(wm != null, "WeaponManager exists on player")
	if wm:
		# Ensure player starts with exactly 1 weapon (Slot 0 starter)
		while wm.get_weapon_count() > 1:
			wm.remove_weapon(wm.get_weapon_count() - 1)
		var starter_ids := wm.get_weapon_ids()
		_assert(starter_ids.size() == 1, "Player starts with 1 starter weapon")

		# With no other unlocked weapons, Zone Capture must NOT grant a locked or duplicate weapon (grants Coins+XP instead)
		var saved_unlocked_weapons: Array[StringName] = MetaProgression.unlocked_weapon_ids.duplicate()
		var saved_unlocked_chars: Array[StringName] = MetaProgression.unlocked_characters.duplicate()
		var saved_zones := MetaProgression.map_quest_zones_completed
		var saved_chests := MetaProgression.map_quest_chests_opened
		var saved_elites := MetaProgression.map_quest_elites_killed
		MetaProgression.map_quest_zones_completed = 0
		MetaProgression.map_quest_chests_opened = 0
		MetaProgression.map_quest_elites_killed = 0
		MetaProgression.unlocked_weapon_ids.assign([])
		MetaProgression.unlocked_characters.assign([&"klaus"])
		var coins_pre_locked_zone := MetaProgression.meat_coins
		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, false)
		var zone0 := spawner._active_poi as ZoneCapturePoi
		zone0._complete()
		_assert(wm.get_weapon_count() == 1, "Zone Capture with 0 extra unlocked weapons does not grant locked/duplicate weapon")
		_assert(MetaProgression.meat_coins > coins_pre_locked_zone, "Zone Capture with 0 extra unlocked weapons grants Coins fallback")

		# Unlock 3 weapons in Unlock-Shop so Zone Captures can award & swap distinct unlocked weapons
		MetaProgression.unlocked_weapon_ids.assign([&"buro_tacker", &"staplerpistole", &"locher_shotgun"])

		# Regression test: ZoneCapturePoi must NEVER stall in (1.0 - 1e-5, 1.0) at high FPS / tiny deltas!
		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, false)
		var zone_eps := spawner._active_poi as ZoneCapturePoi
		_assert(zone_eps != null, "ZoneCapturePoi spawned for CMP_EPSILON completion regression test")
		if zone_eps != null:
			# 1) Unoccupied zone at 0.999995 decays instead of falsely completing
			player.global_position = zone_eps.global_position + Vector2(500.0, 0.0)
			zone_eps.set_visual_progress(0.999995)
			zone_eps._process(0.016)
			_assert(not zone_eps._triggered and zone_eps._progress < 0.999995, "Unoccupied ZoneCapturePoi decays from 0.999995 without false completion")

			# 2) Occupied zone stuck right inside CMP_EPSILON (0.999995) completes on FIRST frame!
			player.global_position = zone_eps.global_position
			zone_eps.set_visual_progress(0.999995)
			var zones_pre_eps := MetaProgression.map_quest_zones_completed
			zone_eps._process(0.004)
			_assert(zone_eps._triggered, "Occupied ZoneCapturePoi at 0.999995 completes immediately (no CMP_EPSILON lockup)")
			_assert(MetaProgression.map_quest_zones_completed == zones_pre_eps + 1, "CMP_EPSILON completion triggered MapQuestSpawner reward & counter")
			_assert(is_instance_valid(spawner._active_poi) and spawner._active_poi != zone_eps, "Successor spawned after CMP_EPSILON ZoneCapturePoi completion")

		# 3) Tiny freeze_frame delta (0.0001s) still advances progress strictly monotonically & 1000-FPS full fill completes cleanly
		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, false)
		var zone_hf := spawner._active_poi as ZoneCapturePoi
		if zone_hf != null:
			player.global_position = zone_hf.global_position
			zone_hf._process(0.0001)
			_assert(zone_hf._progress > 0.0, "Tiny freeze_frame delta (0.0001s) still advances ZoneCapturePoi progress")
			# Simulate 1000 FPS (dt = 0.001s) from start to full completion
			var steps := 0
			while not zone_hf._triggered and steps < 14000:
				zone_hf._process(0.001)
				steps += 1
			_assert(zone_hf._triggered and steps <= 13600, "ZoneCapturePoi fills and completes on first stay at 1000 FPS (steps=%d)" % steps)

		# Restore clean single-starter state (zone_hf filled a 2nd completion while 2 weapons were equipped)
		spawner._pending_swaps.clear()
		spawner._local_offer = -1
		swap_panel.cancel_all()
		get_tree().paused = false
		while wm.get_weapon_count() > 1:
			wm.remove_weapon(wm.get_weapon_count() - 1)

		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, false)
		var zone1 := spawner._active_poi as ZoneCapturePoi
		_assert(zone1 != null, "ZoneCapturePoi spawned")
		var zones_before := MetaProgression.map_quest_zones_completed
		zone1._complete()
		_assert(wm.get_weapon_count() == 2, "First Zone Capture filled Slot 1 directly (count=%d)" % wm.get_weapon_count())
		_assert(MetaProgression.map_quest_zones_completed == zones_before + 1, "Zone Capture incremented map_quest_zones_completed")
		_assert(not swap_panel.visible, "WeaponSwapPanel stays closed when Slot 1 was free")

		# Second Zone Capture (GOLDEN!) with full 2-weapon inventory -> WeaponSwapPanel opens + legendary_inject_pending
		var slot0_before := wm.get_weapon_ids()[0]
		var slot1_before := wm.get_weapon_ids()[1]
		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, true)
		var golden_zone := spawner._active_poi as ZoneCapturePoi
		_assert(golden_zone != null and golden_zone.is_golden, "Golden ZoneCapturePoi spawned")
		var coins_pre_gold := MetaProgression.meat_coins
		golden_zone._complete()
		await get_tree().process_frame
		_assert(swap_panel.visible, "WeaponSwapPanel opened when both weapon slots are full")
		_assert(get_tree().paused, "WeaponSwapPanel pauses tree in Singleplayer")
		_assert(swap_panel._buttons.size() == 2, "WeaponSwapPanel offers ONLY Slot 1 replace + Decline (got %d buttons)" % swap_panel._buttons.size())
		_assert(arena._upgrade_manager != null and arena._upgrade_manager.legendary_inject_pending, "Golden Zone set legendary_inject_pending = true")
		_assert(MetaProgression.meat_coins > coins_pre_gold, "Golden Zone granted bonus coins")

		# Verify Slot 0 protection on backend resolver
		var pending_offer_id: int = int(spawner._pending_swaps[1][0].id)
		spawner._resolve_swap(1, pending_offer_id, 0)
		_assert(spawner._pending_swaps.has(1), "Slot 0 swap attempt rejected by MapQuestSpawner")
		_assert(wm.get_weapon_ids()[0] == slot0_before, "Slot 0 starter weapon untouched")

		# Accept swap on Slot 1 through panel
		swap_panel._input_delay = 0.0
		swap_panel._on_choice(1)
		await get_tree().process_frame
		_assert(not swap_panel.visible, "WeaponSwapPanel closed after choice")
		_assert(not get_tree().paused, "Game unpaused after WeaponSwapPanel choice")
		_assert(wm.get_weapon_count() == 2, "Still 2 weapons after Slot 1 swap")
		_assert(wm.get_weapon_ids()[0] == slot0_before, "Slot 0 starter preserved after Slot 1 swap")

		# Third Zone Capture -> test Decline (-1) grants Coins + XP and keeps weapons
		spawner._clear_poi()
		spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, false)
		var zone3 := spawner._active_poi as ZoneCapturePoi
		var coins_pre_decline := MetaProgression.meat_coins
		var weapons_pre_decline := wm.get_weapon_ids()
		zone3._complete()
		await get_tree().process_frame
		_assert(swap_panel.visible, "WeaponSwapPanel opened for decline test")
		swap_panel._input_delay = 0.0
		swap_panel._on_choice(-1)
		await get_tree().process_frame
		_assert(MetaProgression.meat_coins > coins_pre_decline, "Declining swap granted MeatCoins")
		_assert(wm.get_weapon_ids() == weapons_pre_decline, "Declining swap preserved equipped weapons (slot1_before=%s)" % str(slot1_before))
		MetaProgression.unlocked_weapon_ids.assign(saved_unlocked_weapons)
		MetaProgression.unlocked_characters.assign(saved_unlocked_chars)
		MetaProgression.map_quest_zones_completed = saved_zones
		MetaProgression.map_quest_chests_opened = saved_chests
		MetaProgression.map_quest_elites_killed = saved_elites

	# 4) Test ELITE_TRIGGER -> immediate 2.5x reward + scaled non-boss Elite + kill increments counter once
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.ELITE_TRIGGER)
	var trig := spawner._active_poi as EliteTriggerPoi
	_assert(trig != null, "EliteTriggerPoi spawned")
	var coins_pre_elite := MetaProgression.meat_coins
	var elites_before := MetaProgression.map_quest_elites_killed
	var enemies_before := get_tree().get_nodes_in_group("enemy").size()
	trig._complete()
	await get_tree().process_frame
	await get_tree().process_frame
	_assert(MetaProgression.meat_coins - coins_pre_elite >= 20, "Elite trigger granted 2.5x coins (+%d)" % (MetaProgression.meat_coins - coins_pre_elite))
	var spawned_elite: EnemyBase = null
	for e in get_tree().get_nodes_in_group("enemy"):
		if is_instance_valid(e) and bool(e.get_meta("map_quest_elite", false)):
			spawned_elite = e as EnemyBase
			break
	_assert(spawned_elite != null, "Quest Elite spawned (enemies %d -> %d)" % [enemies_before, get_tree().get_nodes_in_group("enemy").size()])
	if spawned_elite:
		_assert(spawned_elite.scale.x >= 1.48, "Quest Elite visual scale >= 1.5x (got %.2f)" % spawned_elite.scale.x)
		_assert(not ("boss" in spawned_elite.scene_file_path.get_file().to_lower()), "Quest Elite is not a boss")
		if wrap_ctrl and wrap_ctrl.map_data:
			var ec := wrap_ctrl.map_data.wrap_point(spawned_elite.global_position)
			_assert(wrap_ctrl.map_data.is_point_walkable(ec, 16.0), "Quest Elite spawned on walkable wrap-map floor")
		# Simulate elite kill (twice to test idempotency + bounty payout)
		var coins_pre_bounty := MetaProgression.meat_coins
		EventBus.enemy_killed.emit(spawned_elite, spawned_elite.global_position)
		var coins_after_first := MetaProgression.meat_coins
		EventBus.enemy_killed.emit(spawned_elite, spawned_elite.global_position)
		_assert(MetaProgression.map_quest_elites_killed == elites_before + 1, "Elite kill counted exactly once in MetaProgression")
		_assert(coins_after_first > coins_pre_bounty and MetaProgression.meat_coins == coins_after_first,
			"Elite kill bounty granted coins exactly once (%d -> %d -> %d)" % [coins_pre_bounty, coins_after_first, MetaProgression.meat_coins])

	# 5) Test OVERCLOCK_SHRINE -> applies temp buffs + toast + HUD badge + clean restore
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.OVERCLOCK_SHRINE)
	var shrine := spawner._active_poi as OverclockShrinePoi
	_assert(shrine != null, "OverclockShrinePoi spawned")
	var toasts_seen := [0]
	var toast_cb := func(_t: String, _c: Color, _d: float) -> void: toasts_seen[0] += 1
	EventBus.hud_toast_requested.connect(toast_cb)
	if shrine != null:
		shrine._complete()
		await get_tree().process_frame
		_assert(toasts_seen[0] >= 1, "OverclockShrinePoi emitted HUD toast")
		var cc := player as CharacterController
		if cc and cc.stats:
			_assert(is_equal_approx(cc.stats.temp_attack_speed_mult, 1.30), "Overclock raised temp_attack_speed_mult to 1.30")
			_assert(is_equal_approx(cc.stats.temp_move_speed_mult, 1.25), "Overclock raised temp_move_speed_mult to 1.25")
			_assert(is_equal_approx(cc.stats.temp_xp_mult, 1.25), "Overclock raised temp_xp_mult to 1.25")
			cc._clear_overclock(true)
			_assert(is_equal_approx(cc.stats.temp_attack_speed_mult, 1.0) and is_equal_approx(cc.stats.temp_xp_mult, 1.0),
				"Overclock buff cleared cleanly to 1.0x")
	EventBus.hud_toast_requested.disconnect(toast_cb)

	# 6) Test QuestIndicator Golden Zone label, capture %, and distance formatting
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.ZONE_CAPTURE, true)
	var gz := spawner._active_poi as ZoneCapturePoi
	if gz != null and indicator != null:
		gz.set_visual_progress(0.5)
		var tag_dist := indicator._format_poi_tag(true, player, player.global_position + Vector2(240.0, 0.0))
		_assert(tag_dist.contains(Loc.t("QUEST_TAG_GOLD_ZONE")) and tag_dist.contains("50%") and tag_dist.contains("m"),
			"QuestIndicator formats golden zone + progress + distance (got '%s')" % tag_dist)

	# 7) Test Quest Streak momentum (1.0 -> 1.25 -> 1.50 -> 1.75 -> 2.0 cap + expiry/stop reset)
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(0), 1.0), "Quest streak mult 0 = 1.0x")
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(1), 1.0), "Quest streak mult 1 = 1.0x")
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(2), 1.25), "Quest streak mult 2 = 1.25x")
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(3), 1.50), "Quest streak mult 3 = 1.50x")
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(5), 2.0), "Quest streak mult 5 = 2.0x")
	_assert(is_equal_approx(MapQuestSpawner.streak_multiplier(9), 2.0), "Quest streak mult caps at 2.0x")
	spawner._quest_streak = 0
	spawner._streak_timer = 0.0
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.CHEST)
	var c1 := spawner._active_poi as ChestPoi
	if c1 != null:
		c1._complete()
		await get_tree().process_frame
		_assert(spawner._quest_streak == 1 and spawner._streak_timer > 0.0, "First quest starts streak at 1 with active timer")
	spawner._clear_poi()
	spawner.spawn_next(MapQuestSpawner.Type.CHEST)
	var c2 := spawner._active_poi as ChestPoi
	var streak_toasts: Array[String] = []
	var st_cb := func(t: String, _c: Color, _d: float) -> void: streak_toasts.append(t)
	EventBus.hud_toast_requested.connect(st_cb)
	if c2 != null:
		c2._complete()
		await get_tree().process_frame
		_assert(spawner._quest_streak == 2, "Second quest inside window bumps streak to 2")
		_assert(streak_toasts.size() >= 1 and streak_toasts[0].contains("x2") and streak_toasts[0].contains("+25%"),
			"Second quest toast announces streak bonus (got '%s')" % (streak_toasts[0] if streak_toasts.size() > 0 else ""))
	EventBus.hud_toast_requested.disconnect(st_cb)
	spawner._process(MapQuestSpawner.STREAK_WINDOW_S + 1.0)
	_assert(spawner._quest_streak == 0 and spawner._streak_timer == 0.0, "Quest streak expires cleanly after window")

	spawner._quest_streak = 3
	spawner._streak_timer = 20.0
	spawner.stop()
	_assert(spawner._quest_streak == 0 and spawner._streak_timer == 0.0, "stop() resets quest streak state")
	_assert(spawner.is_in_group("map_quest_spawner"), "MapQuestSpawner joins map_quest_spawner group")

	var hud := get_tree().get_first_node_in_group("mmc_hud") as MMCHud
	if hud != null:
		spawner._quest_streak = 3
		spawner._streak_timer = 28.0
		hud._streak_poll_accum = 1.0
		hud._update_quest_streak_badge(0.01)
		_assert(hud._streak_panel != null and hud._streak_panel.visible and hud._streak_label.text.contains("x3"),
			"QuestStreakBadge shows active streak x3")
		spawner._quest_streak = 0
		spawner._streak_timer = 0.0
		hud._streak_poll_accum = 1.0
		hud._update_quest_streak_badge(0.01)
		_assert(not hud._streak_panel.visible, "QuestStreakBadge hides after streak reset")
		hud.set_hp(20.0, 100.0)
		_assert(hud._hp_bar_fill != null and hud._hp_bar_fill.bg_color == MMCHud.C_DANGER, "HP bar fill turns danger red below 30%")
		hud.set_hp(80.0, 100.0)
		_assert(hud._hp_bar_fill != null and hud._hp_bar_fill.bg_color == hud._hp_fill_ok_color, "HP bar fill restores healthy color >= 30%")
		var ceo_scr: Script = load("res://scripts/enemies/ceo_mech.gd")
		var dummy_boss := CharacterBody2D.new()
		dummy_boss.set_script(ceo_scr)
		hud._on_boss_spawned(dummy_boss, 1000.0, "CEO-MECH")
		_assert(hud._boss_phase_thresholds == [0.5, 0.2] and hud._boss_total_phases == 3,
			"BossBar resolves CEO-MECH exact phase thresholds [0.5, 0.2]")
		hud._on_boss_hp_changed(450.0, 1000.0)
		_assert(hud._boss_phase == 2, "BossBar advances live phase indicator to 2 at 45% HP")
		hud._on_boss_hp_changed(150.0, 1000.0)
		_assert(hud._boss_phase == 3, "BossBar advances live phase indicator to 3 at 15% HP")
		hud._hide_boss_panel()
		_assert(hud._boss_phase_thresholds.is_empty(), "_hide_boss_panel clears phase thresholds")
		dummy_boss.free()

		# 8) IMP-R16: QuestIndicator avoids RightCluster (PowerupsPanel) & EquippedWeaponsStrip+DashBadge
		if indicator != null:
			var vp_sz := indicator.get_viewport_rect().size
			var rc := hud.get_node_or_null("Root/RightCluster") as Control
			if is_instance_valid(rc) and rc.visible:
				var rc_rect := rc.get_global_rect()
				var probe := Vector2(rc_rect.position.x + rc_rect.size.x * 0.5, rc_rect.position.y + 12.0)
				var shifted := indicator._avoid_hud_corners(probe, vp_sz)
				_assert(shifted.x < rc_rect.position.x,
					"QuestIndicator shifts left of RightCluster (probe=%s -> shifted=%s, rc.x=%.1f)" % [probe, shifted, rc_rect.position.x])
			var strip_probe := Vector2(200.0, vp_sz.y - 220.0)
			var strip_shifted := indicator._avoid_hud_corners(strip_probe, vp_sz)
			_assert(strip_shifted.y <= vp_sz.y - 260.0,
				"QuestIndicator avoids bottom-left EquippedWeaponsStrip+DashBadge (y=%.1f <= %.1f)" % [strip_shifted.y, vp_sz.y - 260.0])

	# 9) IMP-R16: Anti-repeat quest weighting (hard cap after 2 consecutive identical types)
	var test_rng := RandomNumberGenerator.new()
	test_rng.seed = 1337
	var bad_repeat := 0
	for lt in 4:
		for _j in 50:
			if MapQuestSpawner.pick_next_type(test_rng, lt, 2) == lt:
				bad_repeat += 1
	_assert(bad_repeat == 0, "pick_next_type never produces 3 identical quests in a row (bad=%d)" % bad_repeat)
	var damped_hits := 0
	for _k in 400:
		if MapQuestSpawner.pick_next_type(test_rng, 2, 1) == 2:
			damped_hits += 1
	_assert(damped_hits < 90, "pick_next_type damps immediate quest repeats (%d/400 < 90)" % damped_hits)

	# 10) IMP-R16: OverclockAura shows on apply_overclock_buff and hides on _clear_overclock
	var oc_player := player as CharacterController
	if oc_player != null:
		oc_player.apply_overclock_buff(6.0, 1.30, 1.25, 1.25)
		var aura := oc_player.get_node_or_null("OverclockAura") as Node2D
		_assert(aura != null and aura.visible, "OverclockAura node created and visible while overclocked")
		oc_player._clear_overclock(true)
		_assert(aura != null and not aura.visible, "OverclockAura hidden when overclock expires")

	arena.queue_free()
	await get_tree().process_frame


func _test_meta_progression_unlocks() -> void:
	if MetaProgression == null:
		return
	MetaProgression.reset_progression()
	_assert(not MetaProgression.has_character_unlocked(&"dr_fleisch"), "dr_fleisch starts locked")
	_assert(not MetaProgression.has_character_unlocked(&"robert"), "robert starts locked")
	_assert(not MetaProgression.has_character_unlocked(&"albune"), "albune starts locked")

	MetaProgression.map_quest_elites_killed = 49
	MetaProgression.map_quest_zones_completed = 49
	MetaProgression.map_quest_chests_opened = 99
	MetaProgression.check_unlocks()
	_assert(not MetaProgression.has_character_unlocked(&"dr_fleisch"), "dr_fleisch stays locked at 49 elites")
	_assert(not MetaProgression.has_character_unlocked(&"robert"), "robert stays locked at 49 zones")
	_assert(not MetaProgression.has_character_unlocked(&"albune"), "albune stays locked at 99 chests")

	EventBus.map_quest_progressed.emit(&"elite_killed")
	EventBus.map_quest_progressed.emit(&"zone_completed")
	EventBus.map_quest_progressed.emit(&"chest_opened")
	_assert(MetaProgression.has_character_unlocked(&"dr_fleisch"), "dr_fleisch unlocks at 50 elites")
	_assert(MetaProgression.has_character_unlocked(&"robert"), "robert unlocks at 50 zones")
	_assert(MetaProgression.has_character_unlocked(&"albune"), "albune unlocks at 100 chests")

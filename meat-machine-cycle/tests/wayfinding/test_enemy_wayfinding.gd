## Automated verification suite for MMC2D_v0.4 Enemy & Boss Wayfinding (WrapFlowField).
## Verifies:
##  1. 32 px grid classification & 100% single-component reachability across all 9 biomes.
##  2. Cloud void_chasm blocking for both normal enemies and bosses.
##  3. Biom 1 interior corner-trap routing, wall-LOS vs low-prop-LOS, wrap-seam routing, and margin escape.
##  4. Real physics simulation in arena_main.tscn:
##     - Cubicle Drones & Spam Bots escaping the exact Biom 1 corner behind plant P23 & walls W03/W07.
##     - Low-prop obstacle detour around Biom 1 cubicle desk island.
##     - Boss (Abteilungsleiter) routing out of an interior room around solid walls.
extends Node

const BIOME_IDS := [
	"01_buero",
	"02_server",
	"03_ceo",
	"04_kantine",
	"05_recycling",
	"06_fleshtek",
	"07_fleshtek_outpost",
	"08_gym",
	"09_cloud",
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, label: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] %s" % label)
		print("FAIL: %s" % label)


func _ready() -> void:
	await get_tree().process_frame
	_test_all_biomes_grid_and_reachability()
	_test_flow_field_steering_and_los()
	_test_wrap_seam_and_escape()
	await _test_live_physics_biom1_corner_and_props()

	Engine.time_scale = 1.0
	print("=== ENEMY WAYFINDING SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_all_biomes_grid_and_reachability() -> void:
	for biome_id: String in BIOME_IDS:
		var data := WrapMapData.load_for_biome(biome_id)
		_assert(data != null, "%s WrapMapData loads" % biome_id)
		if data == null:
			continue

		var ff := WrapFlowField.new()
		ff.setup(null, data)
		ff.rebuild_for_world_pos(data.player_spawn)

		var expected_w := int(roundf(data.width / WrapFlowField.CELL_SIZE))
		var expected_h := int(roundf(data.height / WrapFlowField.CELL_SIZE))
		_assert(ff.grid_w == expected_w and ff.grid_h == expected_h,
			"%s flow grid %dx%d matches map" % [biome_id, expected_w, expected_h])

		var free_total := 0
		var free_reach := 0
		var boss_total := 0
		var boss_reach := 0
		var wall_count := 0
		var prop_count := 0
		for i in ff._cell_type.size():
			var ct: int = ff._cell_type[i]
			if ct == WrapFlowField.CELL_WALL:
				wall_count += 1
			elif ct == WrapFlowField.CELL_PROP:
				prop_count += 1
				boss_total += 1
				if ff._dist_boss[i] < WrapFlowField.INF_DIST:
					boss_reach += 1
			else:
				free_total += 1
				boss_total += 1
				if ff._dist_normal[i] < WrapFlowField.INF_DIST:
					free_reach += 1
				if ff._dist_boss[i] < WrapFlowField.INF_DIST:
					boss_reach += 1

		_assert(wall_count > 0, "%s has wall cells (%d)" % [biome_id, wall_count])
		_assert(prop_count > 0, "%s has low-prop cells (%d)" % [biome_id, prop_count])
		_assert(free_reach == free_total and free_total > 1000,
			"%s normal reachability 100%% (%d/%d)" % [biome_id, free_reach, free_total])
		_assert(boss_reach == boss_total and boss_total > 1000,
			"%s boss reachability 100%% (%d/%d)" % [biome_id, boss_reach, boss_total])

		if biome_id == "09_cloud":
			var chasm_checked := 0
			for i in data.low_prop_rects.size():
				if i < data.low_prop_kinds.size() and data.low_prop_kinds[i] == "void_chasm":
					var center := data.low_prop_rects[i].get_center()
					_assert(not ff.is_pos_clear(center, false), "09_cloud void_chasm blocked for normal enemies")
					_assert(not ff.is_pos_clear(center, true), "09_cloud void_chasm blocked for bosses")
					chasm_checked += 1
					break
			_assert(chasm_checked > 0, "09_cloud void_chasm test point found")

		ff.free()


func _test_flow_field_steering_and_los() -> void:
	var data := WrapMapData.load_for_biome("01_buero")
	var ff := WrapFlowField.new()
	ff.setup(null, data)

	var klaus := Vector2(1536.0, 1460.0)
	var corner_enemy := Vector2(1180.0, 1210.0) # Inside upper-left office room behind P23 & W03/W07
	ff.rebuild_for_world_pos(klaus)

	# 1. Wall LOS vs Low-Prop LOS
	_assert(not ff.has_wall_los(corner_enemy, klaus), "Wall W03/W07 blocks wall LOS from corner room to corridor")
	_assert(ff.has_wall_los(Vector2(1480.0, 1536.0), Vector2(1620.0, 1536.0)), "Open corridor has clear wall LOS")
	# Across potted plant P23 (x=1228..1260, y=1238..1279) inside same room -> wall LOS stays TRUE so ranged fires over props!
	_assert(ff.has_wall_los(Vector2(1190.0, 1255.0), Vector2(1280.0, 1255.0)), "Low prop plant does NOT block ranged wall LOS")

	# 2. Corner trap initial direction must steer OUT of the corner (west or north), NOT southeast into the wall!
	var d0 := ff.sample_direction(corner_enemy, klaus, false)
	_assert(d0.length() > 0.9, "Corner sample_direction returns normalized vector")
	_assert(d0.x < -0.15 or d0.y < -0.15,
		"Corner enemy steers OUT of corner (west/north) instead of southeast into wall (dir=%s)" % str(d0))

	# 3. Kinematic step-rollout from corner trap MUST reach Klaus without entering any wall or prop
	var pos := corner_enemy
	var wall_hits := 0
	var reached := false
	for step in 160:
		var dir := ff.sample_direction(pos, klaus, false)
		pos = data.wrap_point(pos + dir * 16.0)
		for r: Rect2 in data.wall_rects:
			if r.has_point(pos):
				wall_hits += 1
		if data.shortest_delta(pos, klaus).length() < 48.0:
			reached = true
			break
	_assert(reached, "Flow-field rollout escapes Biom 1 corner room and reaches Klaus (end=%s)" % str(pos))
	_assert(wall_hits == 0, "Flow-field rollout never enters solid walls (hits=%d)" % wall_hits)

	# 4. Single low-prop obstacle detour around cubicle desk island P15..P19 (x=840..1080, y=901..1063)
	var desk_target := Vector2(960.0, 840.0)
	var desk_enemy := Vector2(960.0, 1130.0)
	ff.rebuild_for_world_pos(desk_target)
	var d_desk := ff.sample_direction(desk_enemy, desk_target, false)
	_assert(absf(d_desk.x) > 0.25,
		"Enemy behind Biom 1 desk island detours horizontally instead of walking straight into desk (dir=%s)" % str(d_desk))

	var dpos := desk_enemy
	var desk_reached := false
	var prop_hits := 0
	for step in 100:
		var dir := ff.sample_direction(dpos, desk_target, false)
		dpos = data.wrap_point(dpos + dir * 14.0)
		for r: Rect2 in data.low_prop_rects:
			if r.has_point(dpos):
				prop_hits += 1
		if data.shortest_delta(dpos, desk_target).length() < 48.0:
			desk_reached = true
			break
	_assert(desk_reached, "Flow-field rollout smoothly detours around cubicle desk island")
	_assert(prop_hits == 0, "Flow-field detour never cuts through low props (hits=%d)" % prop_hits)

	# 5. Separation clearance check
	var plant_center := Vector2(1244.0, 1258.0) # P23
	var wall_center := Vector2(1320.0, 1100.0)  # W07
	_assert(not ff.is_pos_clear(plant_center, false), "Plant P23 blocked for normal enemies")
	_assert(ff.is_pos_clear(plant_center, true), "Plant P23 passable for bosses")
	_assert(not ff.is_pos_clear(wall_center, false), "Wall W07 blocked for normal enemies")
	_assert(not ff.is_pos_clear(wall_center, true), "Wall W07 blocked for bosses")
	_assert(ff.is_pos_clear(klaus, false), "Open corridor clear for normal enemies")

	ff.free()


func _test_wrap_seam_and_escape() -> void:
	var data := WrapMapData.load_for_biome("01_buero")
	var ff := WrapFlowField.new()
	ff.setup(null, data)

	# 1. Seam-wrap shortest path: player near x=60, enemy near x=3000 -> must steer EAST (+X across seam)
	var p_seam := Vector2(64.0, 1536.0)
	var e_seam := Vector2(2990.0, 1536.0)
	ff.rebuild_for_world_pos(p_seam)
	var d_seam := ff.sample_direction(e_seam, p_seam, false)
	_assert(d_seam.x > 0.7, "Enemy near X=2990 wraps EAST across seam toward player at X=64 (dir=%s)" % str(d_seam))

	# 2. Escape from margin cell: enemy stuck right beside plant P23 / wall margin receives valid escape vector
	var klaus := Vector2(1536.0, 1460.0)
	ff.rebuild_for_world_pos(klaus)
	var stuck_margin := Vector2(1250.0, 1265.0) # Inside P23/margin cell
	_assert(not ff.is_pos_clear(stuck_margin, false), "Test point is inside blocked margin cell")
	var d_esc := ff.sample_direction(stuck_margin, klaus, false)
	_assert(d_esc.length() > 0.9, "Margin escape returns normalized vector")
	_assert(d_esc.x < 0.0 or d_esc.y < 0.0,
		"Margin escape pulls enemy OUT of plant/wall corner (dir=%s)" % str(d_esc))

	ff.free()


func _test_live_physics_biom1_corner_and_props() -> void:
	var arena_scene: PackedScene = load("res://scenes/arenas/arena_main.tscn")
	_assert(arena_scene != null, "arena_main.tscn loads")
	if arena_scene == null:
		return

	var arena := arena_scene.instantiate()
	get_tree().root.add_child(arena)
	for _i in 6:
		await get_tree().physics_frame

	_assert(is_instance_valid(WrapFlowField.active), "WrapFlowField.active auto-initialized in arena_main")

	var player: Node2D = arena.get_node_or_null("Player") as Node2D
	if player == null:
		var players := get_tree().get_nodes_in_group("player")
		if not players.is_empty():
			player = players[0] as Node2D
	_assert(is_instance_valid(player), "Player node exists in arena_main")
	if not is_instance_valid(player):
		arena.queue_free()
		return

	# Pause WaveSpawner and neutralize player weapons & HP so only pure enemy movement runs!
	var wave_spawner := arena.get_node_or_null("WaveSpawner")
	if wave_spawner:
		wave_spawner.set_process(false)
		wave_spawner.set_physics_process(false)
	var weapon_mgr := player.get_node_or_null("WeaponManager")
	if weapon_mgr:
		weapon_mgr.set_process(false)
		weapon_mgr.set_physics_process(false)
		for child in weapon_mgr.get_children():
			child.set_process(false)
			child.set_physics_process(false)
	var phc := player.get_node_or_null("HealthComponent")
	if phc:
		phc.set("max_hp", 99999.0)
		phc.set("current_hp", 99999.0)
	player.set_physics_process(false)

	# Clear any pre-spawned enemies
	for e in get_tree().get_nodes_in_group("enemies"):
		if is_instance_valid(e):
			e.queue_free()
	await get_tree().physics_frame

	# Accelerate physics cleanly for fast deterministic live simulation
	Engine.time_scale = 5.0
	Engine.max_physics_steps_per_frame = 20

	# --- LIVE TEST A: Exact Matthias Screenshot Corner Trap (Cubicle Drones + Spam Bots) ---
	var klaus_pos := Vector2(1520.0, 1450.0)
	player.global_position = klaus_pos
	WrapFlowField.active.rebuild_for_world_pos(klaus_pos)

	var drone_scene: PackedScene = load("res://scenes/enemies/01_office/cubicle_drone.tscn")
	var spam_scene: PackedScene = load("res://scenes/enemies/01_office/spam_bot.tscn")
	_assert(drone_scene != null and spam_scene != null, "cubicle_drone.tscn and spam_bot.tscn load")

	var drones: Array[EnemyBase] = []
	var spams: Array[EnemyBase] = []
	var drone_spawns: Array[Vector2] = [Vector2(1170.0, 1210.0), Vector2(1120.0, 1225.0)]
	var spam_spawns: Array[Vector2] = [Vector2(1160.0, 1155.0), Vector2(1105.0, 1190.0)]

	for pos: Vector2 in drone_spawns:
		var d := drone_scene.instantiate() as EnemyBase
		d.global_position = pos
		arena.add_child(d)
		d.target = player
		drones.append(d)

	for pos: Vector2 in spam_spawns:
		var s := spam_scene.instantiate() as EnemyBase
		s.global_position = pos
		arena.add_child(s)
		s.target = player
		spams.append(s)

	await get_tree().physics_frame
	for s: EnemyBase in spams:
		_assert(not s.has_line_of_sight_to_player(), "SpamBot starts behind solid wall with NO wall LOS")

	# Step live physics until all escape the interior corner room (max ~10s game-time = ~2s real-time at 5x)
	var max_ticks := 640
	var escaped_drones := 0
	var escaped_spams := 0
	for _tick in max_ticks:
		await get_tree().physics_frame
		escaped_drones = 0
		for d: EnemyBase in drones:
			if is_instance_valid(d) and (d.global_position.x > 1350.0 or d.global_position.y > 1350.0):
				escaped_drones += 1
		escaped_spams = 0
		for s: EnemyBase in spams:
			if is_instance_valid(s) and s.has_line_of_sight_to_player() and (s.global_position.x > 1344.0 or s.global_position.y > 1344.0):
				escaped_spams += 1
		if escaped_drones == drones.size() and escaped_spams == spams.size():
			break

	_assert(escaped_drones == drones.size(),
		"ALL Cubicle Drones escaped Biom 1 corner room around plant/wall (%d/%d; pos0=%s pos1=%s)" % [
			escaped_drones, drones.size(),
			str(drones[0].global_position.round()) if is_instance_valid(drones[0]) else "freed",
			str(drones[1].global_position.round()) if is_instance_valid(drones[1]) else "freed",
		])
	_assert(escaped_spams == spams.size(),
		"ALL Spam Bots exited corner room to acquire clear wall LOS instead of shooting into wall (%d/%d; pos0=%s pos1=%s)" % [
			escaped_spams, spams.size(),
			str(spams[0].global_position.round()) if is_instance_valid(spams[0]) else "freed",
			str(spams[1].global_position.round()) if is_instance_valid(spams[1]) else "freed",
		])

	# Clean up Test A enemies
	for d: EnemyBase in drones:
		if is_instance_valid(d):
			d.queue_free()
	for s: EnemyBase in spams:
		if is_instance_valid(s):
			s.queue_free()
	await get_tree().physics_frame

	# --- LIVE TEST B: Single Low-Prop Detour around Biom 1 Cubicle Desks (P15..P19) ---
	var prop_klaus := Vector2(960.0, 825.0)
	player.global_position = prop_klaus
	WrapFlowField.active.rebuild_for_world_pos(prop_klaus)

	var desk_drone := drone_scene.instantiate() as EnemyBase
	desk_drone.global_position = Vector2(960.0, 1135.0)
	arena.add_child(desk_drone)
	desk_drone.target = player

	var desk_closed := false
	for _tick in 480:
		await get_tree().physics_frame
		if is_instance_valid(desk_drone) and desk_drone.global_position.distance_to(prop_klaus) < 120.0:
			desk_closed = true
			break
	_assert(desk_closed,
		"Cubicle Drone detoured cleanly around cubicle desk props in live physics (final_pos=%s, dist=%.1f)" % [
			str(desk_drone.global_position.round()), desk_drone.global_position.distance_to(prop_klaus)
		])
	if is_instance_valid(desk_drone):
		desk_drone.queue_free()
	await get_tree().physics_frame

	# --- LIVE TEST C: Boss (Abteilungsleiter) routing out of interior room around solid walls ---
	player.global_position = klaus_pos
	WrapFlowField.active.rebuild_for_world_pos(klaus_pos)
	var boss_scene: PackedScene = load("res://scenes/enemies/01_office/abteilungsleiter_boss.tscn")
	_assert(boss_scene != null, "abteilungsleiter_boss.tscn loads")
	if boss_scene:
		var boss := boss_scene.instantiate() as EnemyBase
		boss.global_position = Vector2(1140.0, 1160.0)
		arena.add_child(boss)
		boss.target = player
		var boss_escaped := false
		for _tick in 560:
			await get_tree().physics_frame
			if is_instance_valid(boss) and (boss.global_position.x > 1350.0 or boss.global_position.y > 1350.0):
				boss_escaped = true
				break
		_assert(boss_escaped,
			"Abteilungsleiter Boss routed around Biom 1 walls out of room into corridor (final_pos=%s)" % str(boss.global_position.round()))
		if is_instance_valid(boss):
			boss.queue_free()

	Engine.time_scale = 1.0
	arena.queue_free()
	await get_tree().process_frame

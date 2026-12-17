## Automated verification test for MMC2D seamless wrap-around maps:
## - Data loading, topology (7 Torus 3072x3072 + 2 Tube 3072x1152), spawn walkability
## - Live World-Shift across wrap seams (preserving exact player<->enemy relative delta)
## - Projectile collision: walls ("map_wall") block BOTH player & enemy projectiles;
##   low props ("low_prop") let BOTH fly over cleanly
## - Kantine wrapped slippery puddle query
extends Node

const EXPECTED: Array[Dictionary] = [
	{"id": "01_buero",            "topo": "torus", "w": 3072, "h": 3072},
	{"id": "02_server",           "topo": "tube",  "w": 3072, "h": 1152},
	{"id": "03_ceo",              "topo": "torus", "w": 3072, "h": 3072},
	{"id": "04_kantine",          "topo": "tube",  "w": 3072, "h": 1152},
	{"id": "05_recycling",        "topo": "torus", "w": 3072, "h": 3072},
	{"id": "06_fleshtek",         "topo": "torus", "w": 3072, "h": 3072},
	{"id": "07_fleshtek_outpost", "topo": "torus", "w": 3072, "h": 3072},
	{"id": "08_gym",              "topo": "torus", "w": 3072, "h": 3072},
	{"id": "09_cloud",            "topo": "torus", "w": 3072, "h": 3072},
]

var _passed: int = 0
var _failed: int = 0


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		push_error("[FAIL] " + msg)
		print("[FAIL] " + msg)


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	await get_tree().process_frame
	_test_all_biome_data()
	_test_crt_overlay_quads()
	await _test_world_shift_and_wrap()
	await _test_projectile_wall_vs_low_prop()
	print("[WRAP_TEST] passed=%d failed=%d" % [_passed, _failed])
	get_tree().quit(0 if (_failed == 0 and _passed >= 70) else 1)


func _test_crt_overlay_quads() -> void:
	# Verify all CRT monitor overlays across biomes carry valid convex 4-point quads matching their bounds
	var crt_biomes := ["01_buero", "02_server", "03_ceo", "07_fleshtek_outpost"]
	var total_quads := 0
	for bid in crt_biomes:
		var data := WrapMapData.load_for_biome(bid)
		_assert(data != null, "quad test load %s" % bid)
		if data == null:
			continue
		for item in data.animated_props:
			var kind := str(item.get("kind", ""))
			if kind in ["crt_terminal_hybrid", "crt_smoke_glitch", "crt_flicker"]:
				var raw_q = item.get("quad")
				var has_quad: bool = (raw_q is Array and raw_q.size() == 4)
				_assert(has_quad, "%s %s has 4-point quad" % [bid, kind])
				if has_quad:
					total_quads += 1
					var q_arr := raw_q as Array
					var tl := Vector2(float(q_arr[0][0]), float(q_arr[0][1]))
					var tr := Vector2(float(q_arr[1][0]), float(q_arr[1][1]))
					var br := Vector2(float(q_arr[2][0]), float(q_arr[2][1]))
					var bl := Vector2(float(q_arr[3][0]), float(q_arr[3][1]))
					# Positive signed area (clockwise in Y-down screen space) confirms valid non-degenerate winding
					var area2 := (tr - tl).cross(br - tl) + (br - tl).cross(bl - tl)
					_assert(area2 > 12.0, "%s %s quad area2=%.1f > 12" % [bid, kind, area2])
	_assert(total_quads == 27, "all 27 CRT monitor overlays have calibrated quads (got %d)" % total_quads)

	# Verify WrapMapAnimator._get_quad handles both explicit quads and legacy rect-only items cleanly
	var anim := WrapMapAnimator.new()
	var explicit := {"quad": [[10, 20], [30, 25], [30, 40], [10, 35]]}
	var q_exp := anim._get_quad(explicit, 0.0, 0.0, 10.0, 10.0)
	_assert(q_exp.size() == 4 and q_exp[0] == Vector2(10, 20) and q_exp[2] == Vector2(30, 40), "animator reads explicit quad")
	var q_fb := anim._get_quad({}, 5.0, 6.0, 20.0, 10.0)
	_assert(q_fb.size() == 4 and q_fb[0] == Vector2(5, 6) and q_fb[2] == Vector2(25, 16), "animator falls back to rect quad")
	anim.free()


func _test_all_biome_data() -> void:
	for exp in EXPECTED:
		var bid: String = exp["id"]
		var data := WrapMapData.load_for_biome(bid)
		_assert(data != null, "load %s" % bid)
		if data == null:
			continue
		_assert(data.topology == exp["topo"], "%s topology=%s" % [bid, data.topology])
		_assert(int(data.width) == exp["w"] and int(data.height) == exp["h"], "%s size=%dx%d" % [bid, int(data.width), int(data.height)])
		_assert(data.wall_rects.size() > 0, "%s has wall_rects (%d)" % [bid, data.wall_rects.size()])
		_assert(data.low_prop_rects.size() > 0, "%s has low_prop_rects (%d)" % [bid, data.low_prop_rects.size()])
		_assert(data.animated_props.size() > 0, "%s has animated_props (%d)" % [bid, data.animated_props.size()])
		_assert(data.is_point_walkable(data.player_spawn, 20.0), "%s player_spawn walkable" % bid)
		var safe_ok := true
		for _i in 20:
			var sp := data.find_safe_spawn_position(data.player_spawn, 360.0, 220.0, 24.0)
			if not data.is_point_walkable(sp, 16.0):
				safe_ok = false
				break
		_assert(safe_ok, "%s 20x safe spawn walkable" % bid)

		if bid == "02_server":
			_assert(data.texture_filter_mode == "linear", "02_server uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 14, "02_server has >=14 self-opening airlocks across 5 rooms (got %d)" % data.sliding_doors.size())
			var all_airlocks := true
			for sd in data.sliding_doors:
				if str(sd.get("style", "")) != "airlock":
					all_airlocks = false
					break
			_assert(all_airlocks, "02_server sliding_doors all use style=airlock")
			_assert(data.destructible_slots.size() >= 4, "02_server has >=4 Hybrid-A destructible slots")

		if bid == "03_ceo":
			_assert(data.texture_filter_mode == "linear", "03_ceo uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 16, "03_ceo has >=16 brass_glass sliding doors across 4 suites (got %d)" % data.sliding_doors.size())
			_assert(data.swaying_plants.size() >= 12, "03_ceo has >=12 swaying marble planters (got %d)" % data.swaying_plants.size())
			_assert(data.destructible_slots.size() >= 4, "03_ceo has >=4 Hybrid-A destructible slots")

		if bid == "04_kantine":
			_assert(data.texture_filter_mode == "linear", "04_kantine uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 8, "04_kantine has >=8 kitchen_steel sliding doors across 5 rooms (got %d)" % data.sliding_doors.size())
			_assert(data.swaying_plants.size() >= 6, "04_kantine has >=6 swaying wooden planters (got %d)" % data.swaying_plants.size())
			_assert(data.destructible_slots.size() >= 4, "04_kantine has >=4 Hybrid-A destructible slots")
			_assert(data.slippery_rects.size() > 0, "kantine has slippery_rects")
			var r0 := data.slippery_rects[0]
			var c := r0.get_center()
			_assert(data.is_slippery(c), "kantine puddle center slippery")
			_assert(data.is_slippery(c + Vector2(data.width, 0.0)), "kantine wrapped puddle slippery")

		if bid == "05_recycling":
			_assert(data.texture_filter_mode == "linear", "05_recycling uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 12, "05_recycling has >=12 rust_gate sliding doors across 5 zones (got %d)" % data.sliding_doors.size())
			_assert(data.destructible_slots.size() >= 4, "05_recycling has >=4 Hybrid-A destructible slots")

		if bid == "06_fleshtek":
			_assert(data.texture_filter_mode == "linear", "06_fleshtek uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 16, "06_fleshtek has >=16 lab_glass sliding doors across 5 rooms (got %d)" % data.sliding_doors.size())
			var all_lab_glass := true
			for sd in data.sliding_doors:
				if str(sd.get("style", "")) != "lab_glass":
					all_lab_glass = false
					break
			_assert(all_lab_glass, "06_fleshtek sliding_doors all use style=lab_glass")
			_assert(data.destructible_slots.size() >= 4, "06_fleshtek has >=4 Hybrid-A destructible slots")

		if bid == "07_fleshtek_outpost":
			_assert(data.texture_filter_mode == "linear", "07_fleshtek_outpost uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 12, "07_fleshtek_outpost has >=12 bio_bulkhead sliding doors across 5 bunker zones (got %d)" % data.sliding_doors.size())
			var all_bulkhead := true
			for sd in data.sliding_doors:
				if str(sd.get("style", "")) != "bio_bulkhead":
					all_bulkhead = false
					break
			_assert(all_bulkhead, "07_fleshtek_outpost sliding_doors all use style=bio_bulkhead")
			_assert(data.destructible_slots.size() >= 4, "07_fleshtek_outpost has >=4 Hybrid-A destructible slots")

		if bid == "08_gym":
			_assert(data.texture_filter_mode == "linear", "08_gym uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 12, "08_gym has >=12 gym_glass sliding doors across 4 studios (got %d)" % data.sliding_doors.size())
			var all_gym_glass := true
			for sd in data.sliding_doors:
				if str(sd.get("style", "")) != "gym_glass":
					all_gym_glass = false
					break
			_assert(all_gym_glass, "08_gym sliding_doors all use style=gym_glass")
			_assert(data.swaying_plants.size() >= 4, "08_gym has >=4 swaying slate planters (got %d)" % data.swaying_plants.size())
			_assert(data.destructible_slots.size() >= 4, "08_gym has >=4 Hybrid-A destructible slots")

		if bid == "09_cloud":
			_assert(data.texture_filter_mode == "linear", "09_cloud uses linear texture_filter for Hybrid-A HD ink")
			_assert(data.sliding_doors.size() >= 12, "09_cloud has >=12 cloud_gate sliding doors across 4 pavilions (got %d)" % data.sliding_doors.size())
			var all_cloud_gate := true
			for sd in data.sliding_doors:
				if str(sd.get("style", "")) != "cloud_gate":
					all_cloud_gate = false
					break
			_assert(all_cloud_gate, "09_cloud sliding_doors all use style=cloud_gate")
			_assert(data.destructible_slots.size() >= 4, "09_cloud has >=4 Hybrid-A destructible slots")


func _test_world_shift_and_wrap() -> void:
	var data := WrapMapData.load_for_biome("01_buero")
	var room := Node2D.new()
	add_child(room)

	var renderer := WrapMapRenderer.new()
	room.add_child(renderer)
	renderer.setup_from_data(data)
	_assert(renderer._tile_sprites.size() == 9, "torus renderer built 9 tile sprites (got %d)" % renderer._tile_sprites.size())
	_assert(renderer._animators.size() == 9, "torus renderer built 9 animators (got %d)" % renderer._animators.size())
	_assert(get_tree().get_nodes_in_group("map_wall").size() >= 9, "torus renderer built >=9 map_wall bodies")

	var player := CharacterBody2D.new()
	player.add_to_group("player")
	room.add_child(player)

	var enemy := CharacterBody2D.new()
	enemy.add_to_group("enemy")
	room.add_child(enemy)

	var ctrl := WrapWorldController.new()
	room.add_child(ctrl)
	ctrl.setup(room, player, data, renderer)

	# Simulate crossing East seam (x = 3072) with enemy 90px ahead
	player.global_position = Vector2(3084.0, 1536.0)
	enemy.global_position = Vector2(3174.0, 1536.0)
	var rel_before := enemy.global_position - player.global_position

	await get_tree().physics_frame
	await get_tree().physics_frame

	var rel_after := enemy.global_position - player.global_position
	_assert(player.global_position.x >= 0.0 and player.global_position.x < data.width, "player wrapped X into [0, W): %s" % player.global_position)
	_assert(rel_before.distance_to(rel_after) < 0.01, "enemy relative delta preserved across seam: before=%s after=%s" % [rel_before, rel_after])

	# Simulate offscreen enemy wrapping when > W/2 away
	enemy.global_position = player.global_position + Vector2(2100.0, 0.0)
	await get_tree().physics_frame
	await get_tree().physics_frame
	var dist_x := absf(enemy.global_position.x - player.global_position.x)
	_assert(dist_x <= data.width * 0.5 + 1.0, "offscreen enemy wrapped within W/2: dist_x=%.1f" % dist_x)

	# Verify 01_buero Hybrid-A proximity sliding doors & swaying plants
	_assert(data.sliding_doors.size() >= 12, "01_buero has >=12 proximity sliding doors (got %d)" % data.sliding_doors.size())
	_assert(data.swaying_plants.size() >= 10, "01_buero has >=10 swaying plants (got %d)" % data.swaying_plants.size())
	_assert(data.texture_filter_mode == "linear", "01_buero uses linear texture_filter for Hybrid-A HD ink")

	if data.sliding_doors.size() > 0:
		var d0: Dictionary = data.sliding_doors[0]
		var door_c := Vector2(float(d0["x"]) + float(d0["w"]) * 0.5, float(d0["y"]) + float(d0["h"]) * 0.5)
		# Move player & enemy far away -> door must close/stay closed
		player.global_position = Vector2(1536.0, 1536.0)
		enemy.global_position = Vector2(1536.0, 1536.0)
		for _f in 12:
			renderer._process(0.05)
		_assert(renderer.get_door_open_amount(0) < 0.05, "door[0] closed when player far away (%.2f)" % renderer.get_door_open_amount(0))
		# Approach door -> must slide open smoothly to ~1.0
		player.global_position = door_c + Vector2(0.0, 80.0)
		for _f in 10:
			renderer._process(0.05)
		_assert(renderer.get_door_open_amount(0) > 0.85, "door[0] opens on proximity (%.2f)" % renderer.get_door_open_amount(0))
		# Move far away again -> must slide shut cleanly
		player.global_position = Vector2(1536.0, 1536.0)
		for _f in 14:
			renderer._process(0.05)
		_assert(renderer.get_door_open_amount(0) < 0.05, "door[0] closes after player leaves (%.2f)" % renderer.get_door_open_amount(0))

	room.queue_free()
	await get_tree().process_frame


func _test_projectile_wall_vs_low_prop() -> void:
	var arena := Node2D.new()
	add_child(arena)

	# 1) Create a map_wall body and a low_prop body
	var wall := StaticBody2D.new()
	wall.collision_layer = 1
	wall.collision_mask = 0
	wall.add_to_group("map_wall")
	var wcol := CollisionShape2D.new()
	var wshape := RectangleShape2D.new()
	wshape.size = Vector2(64.0, 200.0)
	wcol.shape = wshape
	wall.add_child(wcol)
	wall.position = Vector2(200.0, 0.0)
	arena.add_child(wall)

	var prop := StaticBody2D.new()
	prop.collision_layer = 1
	prop.collision_mask = 0
	prop.add_to_group("low_prop")
	prop.add_to_group("decoration")
	var pcol := CollisionShape2D.new()
	var pshape := RectangleShape2D.new()
	pshape.size = Vector2(64.0, 200.0)
	pcol.shape = pshape
	prop.add_child(pcol)
	prop.position = Vector2(200.0, 400.0)
	arena.add_child(prop)

	# Helper to make a basic Projectile node
	var make_proj := func(is_player: bool, pos: Vector2) -> Projectile:
		var p := Projectile.new()
		p.is_player_projectile = is_player
		p.position = pos
		var c := CollisionShape2D.new()
		var s := CircleShape2D.new()
		s.radius = 8.0
		c.shape = s
		p.add_child(c)
		arena.add_child(p)
		p.launch(Vector2.RIGHT, 10.0, 600.0)
		return p

	var p_wall: Projectile = make_proj.call(true, Vector2(100.0, 0.0))
	var e_wall: Projectile = make_proj.call(false, Vector2(100.0, 20.0))
	var p_prop: Projectile = make_proj.call(true, Vector2(100.0, 400.0))
	var e_prop: Projectile = make_proj.call(false, Vector2(100.0, 420.0))

	# Wait ~0.45s so projectiles travel ~270px (past x=200 wall/prop to x~370)
	for _f in 30:
		await get_tree().physics_frame

	_assert(not is_instance_valid(p_wall) or p_wall._hit, "player projectile blocked by map_wall")
	_assert(not is_instance_valid(e_wall) or e_wall._hit, "enemy projectile blocked by map_wall")
	_assert(is_instance_valid(p_prop) and not p_prop._hit and p_prop.position.x > 250.0, "player projectile flies OVER low_prop")
	_assert(is_instance_valid(e_prop) and not e_prop._hit and e_prop.position.x > 250.0, "enemy projectile flies OVER low_prop")

	arena.queue_free()
	await get_tree().process_frame

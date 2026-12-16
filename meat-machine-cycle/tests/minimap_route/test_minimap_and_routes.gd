## Automated verification suite for MMC2D_v0.4 Minimap, TAB Full-Map Overlay & Q-Route Chevrons.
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
	_test_inputs_and_loc()
	_test_wrap_map_data_extensions()
	_test_router_all_biomes()
	_test_router_wall_avoidance_and_seam_wrap()
	await _test_route_guide_and_colors()
	await _test_minimap_all_biomes_and_modes()
	await _test_live_arenas_integration()

	print("=== MINIMAP & ROUTES SUMMARY: %d passed, %d failed ===" % [_passed, _failed])
	get_tree().quit(0 if _failed == 0 else 1)


func _test_inputs_and_loc() -> void:
	_assert(InputMap.has_action(&"show_route"), "InputMap has show_route action")
	_assert(InputMap.has_action(&"toggle_map"), "InputMap has toggle_map action")
	_assert(InputMap.action_get_events(&"show_route").size() >= 2, "show_route has keyboard + joypad bindings")
	_assert(InputMap.action_get_events(&"toggle_map").size() >= 2, "toggle_map has keyboard + joypad bindings")

	var orig_lang := SettingsManager.get_language() if SettingsManager else "de"
	for lang in ["de", "en", "fr", "it", "es"]:
		Loc.set_language(lang)
		for key in ["HUD_MAP", "HUD_MAP_HINT", "HUD_MAP_YOU", "HUD_MAP_QUEST", "HUD_MAP_ENEMY"]:
			var val := Loc.t(key)
			_assert(not val.is_empty() and val != key, "Loc %s present for %s" % [key, lang])
	Loc.set_language(orig_lang)


func _test_wrap_map_data_extensions() -> void:
	var buero := WrapMapData.load_for_biome("01_buero")
	_assert(buero != null, "01_buero loads")
	_assert(buero.wall_kinds.size() == buero.wall_rects.size(), "01_buero wall_kinds matches wall_rects")
	_assert(buero.low_prop_kinds.size() == buero.low_prop_rects.size(), "01_buero low_prop_kinds matches low_prop_rects")
	_assert(buero.wall_kinds.has("glass"), "01_buero preserves glass wall kind")

	var d_wrap := buero.shortest_delta(Vector2(100.0, 100.0), Vector2(2972.0, 2972.0))
	_assert(is_equal_approx(d_wrap.x, -200.0), "Torus shortest_delta wraps X across 0/W seam")
	_assert(is_equal_approx(d_wrap.y, -200.0), "Torus shortest_delta wraps Y across 0/H seam")

	var cloud := WrapMapData.load_for_biome("09_cloud")
	_assert(cloud != null and cloud.low_prop_kinds.has("void_chasm"), "09_cloud preserves void_chasm kind")

	var kantine := WrapMapData.load_for_biome("04_kantine")
	_assert(kantine != null and not kantine.wrap_y, "04_kantine is tube topology")
	var d_tube := kantine.shortest_delta(Vector2(100.0, 200.0), Vector2(2972.0, 950.0))
	_assert(is_equal_approx(d_tube.x, -200.0), "Tube shortest_delta wraps X across seam")
	_assert(is_equal_approx(d_tube.y, 750.0), "Tube shortest_delta does NOT wrap Y")


func _test_router_all_biomes() -> void:
	for id in BIOME_IDS:
		var data := WrapMapData.load_for_biome(id)
		_assert(data != null, "%s WrapMapData loaded" % id)
		var router := WrapMapRouter.new(data)
		var expected_h := 64 if data.wrap_y else 24
		_assert(router.grid_w == 64 and router.grid_h == expected_h, "%s router grid is 64x%d" % [id, expected_h])

		# Pick a walkable distant destination across the biome
		var target := _find_distant_walkable(data, data.player_spawn, 900.0)
		var pts := router.find_path(data.player_spawn, target)
		_assert(not pts.is_empty(), "%s router finds non-empty path to distant target" % id)
		var end_delta := data.shortest_delta(pts[pts.size() - 1], target)
		_assert(end_delta.length() < 4.0, "%s path terminates accurately at target" % id)

		# Verify every segment stays clear of solid walls (allowing small endpoint tolerance)
		var prev := data.player_spawn
		var all_segments_clear := true
		for i in pts.size():
			var next := pts[i]
			var margin := 10.0 if i == pts.size() - 1 else 14.0
			if not router.is_segment_walkable(prev, next, margin):
				all_segments_clear = false
				break
			prev = next
		_assert(all_segments_clear, "%s routed path stays walkable around obstacles" % id)


func _test_router_wall_avoidance_and_seam_wrap() -> void:
	# 1) Synthetic Torus map with a wall separating start & goal -> must route around wall, not through it
	var data := WrapMapData.new()
	data.biome_id = "test_wall"
	data.topology = "torus"
	data.wrap_x = true
	data.wrap_y = true
	data.width = 3072.0
	data.height = 3072.0
	data.wall_rects.append(Rect2(1500.0, 1200.0, 72.0, 672.0))
	data.wall_kinds.append("solid")

	var router := WrapMapRouter.new(data)
	var from := Vector2(1260.0, 1536.0)
	var to := Vector2(1812.0, 1536.0)
	_assert(not router.is_segment_walkable(from, to), "Direct line crosses synthetic blocking wall")
	var pts := router.find_path(from, to)
	_assert(pts.size() >= 2, "Router detours around blocking wall with >= 2 waypoints")
	var prev := from
	var clear := true
	for p in pts:
		if not router.is_segment_walkable(prev, p, 14.0):
			clear = false
			break
		prev = p
	_assert(clear, "Detour path around synthetic wall has zero wall intersections")

	# 2) Heading guide points vertically toward doorway/edge rather than straight +X into the wall
	var dummy := Node2D.new()
	add_child(dummy)
	dummy.global_position = to
	var heading := router.heading_for(from, dummy, to)
	_assert(absf(heading.y) > 0.35, "Path-guided heading deflects around wall instead of pointing straight into it")
	dummy.queue_free()

	# 3) Seam-wrap shortest route: from x=120 to x=2952 must go LEFT across x=0 seam (length ~240, not ~2832!)
	var open_data := WrapMapData.new()
	open_data.topology = "torus"
	open_data.wrap_x = true
	open_data.wrap_y = true
	open_data.width = 3072.0
	open_data.height = 3072.0
	var open_router := WrapMapRouter.new(open_data)
	var wrap_pts := open_router.find_path(Vector2(120.0, 1536.0), Vector2(2952.0, 1536.0))
	_assert(wrap_pts.size() == 1, "Unobstructed seam-wrap uses direct 1-segment path")
	_assert(wrap_pts[0].x < 0.0, "Seam-wrap path unwraps leftward across x=0 seam (x=%.1f)" % wrap_pts[0].x)
	_assert(is_equal_approx(Vector2(120.0, 1536.0).distance_to(wrap_pts[0]), 240.0), "Seam-wrap distance is 240 px")


func _test_route_guide_and_colors() -> void:
	var data := WrapMapData.load_for_biome("01_buero")
	var router := WrapMapRouter.new(data)

	var p := Node2D.new()
	p.add_to_group("player")
	add_child(p)
	p.global_position = data.player_spawn

	var boss := Node2D.new()
	boss.add_to_group("boss")
	add_child(boss)
	boss.global_position = _find_distant_walkable(data, data.player_spawn, 700.0)

	var poi := ZoneCapturePoi.new()
	poi.is_golden = false
	add_child(poi)
	poi.global_position = _find_distant_walkable(data, data.player_spawn + Vector2(300.0, -300.0), 600.0)

	var guide := RouteGuide2D.new()
	add_child(guide)
	guide.setup(p, data, router)
	EventBus.quest_poi_spawned.emit(poi, QuestPoi.Type.ZONE_CAPTURE)

	var toggle_events: Array[bool] = []
	guide.toggled.connect(func(enabled: bool) -> void: toggle_events.append(enabled))

	_assert(not guide.is_enabled() and not guide.is_showing(), "RouteGuide2D starts toggled off until Q is pressed")

	# 1) First Q press toggles ON
	var q_press := InputEventKey.new()
	q_press.keycode = KEY_Q
	q_press.physical_keycode = KEY_Q
	q_press.pressed = true
	q_press.echo = false
	guide._unhandled_input(q_press)
	_assert(guide.is_enabled() and guide.is_showing(), "First Q press toggles RouteGuide2D ON")
	_assert(toggle_events.size() == 1 and toggle_events[0] == true, "toggled(true) emitted on activation")
	_assert(guide.routes.size() == 2, "RouteGuide2D builds both Boss + Quest routes")
	_assert(guide.routes[0]["color"] == RouteGuide2D.COLOR_BOSS, "First route is Boss orange")
	_assert(guide.routes[1]["color"] == RouteGuide2D.COLOR_ZONE, "Normal Zone quest route is Cyan")

	# 2) Persistent toggle: stays active well beyond the old 6 s timer
	guide._process(12.0)
	_assert(guide.is_enabled() and guide.is_showing() and guide.routes.size() == 2, "RouteGuide2D stays ON after 12.0 s (no auto-expiry)")
	_assert(is_equal_approx(guide._current_alpha(), 1.0), "RouteGuide2D remains at full alpha while toggled ON")

	# 3) Holding Q (key echo) must NOT flip the toggle
	var q_echo := InputEventKey.new()
	q_echo.keycode = KEY_Q
	q_echo.physical_keycode = KEY_Q
	q_echo.pressed = true
	q_echo.echo = true
	guide._unhandled_input(q_echo)
	_assert(guide.is_enabled() and guide.is_showing(), "Key-echo Q event does not flip toggle")

	# 4) Golden Zone -> Gold route color, Chest & Elite Trigger -> Green (live updates while toggled ON)
	poi.is_golden = true
	guide._rebuild_routes(true)
	_assert(guide.routes[1]["color"] == RouteGuide2D.COLOR_GOLD, "Golden Zone quest route is Gold")
	EventBus.quest_poi_spawned.emit(poi, QuestPoi.Type.CHEST)
	_assert(guide.routes[1]["color"] == RouteGuide2D.COLOR_QUEST, "Chest quest route updates live to Green while toggled ON")
	EventBus.quest_poi_spawned.emit(poi, QuestPoi.Type.ELITE_TRIGGER)
	_assert(guide.routes[1]["color"] == RouteGuide2D.COLOR_QUEST, "Elite Trigger quest route updates live to Green while toggled ON")

	# 5) Paused tree ignores Q toggle
	get_tree().paused = true
	guide._unhandled_input(q_press)
	_assert(guide.is_enabled(), "Q press while paused does not alter toggle state")
	get_tree().paused = false

	# 6) Second Q press toggles OFF cleanly
	guide._unhandled_input(q_press)
	_assert(not guide.is_enabled() and not guide.is_showing() and guide.routes.is_empty(), "Second Q press toggles RouteGuide2D OFF and clears routes")
	_assert(toggle_events.size() == 2 and toggle_events[1] == false, "toggled(false) emitted on deactivation")
	_assert(is_equal_approx(guide._current_alpha(), 0.0), "Alpha is 0.0 when toggled OFF")

	# 7) Spawning a new POI while toggled OFF stays hidden
	EventBus.quest_poi_spawned.emit(poi, QuestPoi.Type.ZONE_CAPTURE)
	_assert(not guide.is_enabled() and not guide.is_showing() and guide.routes.is_empty(), "POI spawn while toggled OFF keeps routes hidden")

	# 8) toggle_routes() programmatic toggle works cleanly
	guide.toggle_routes()
	_assert(guide.is_enabled() and guide.is_showing(), "toggle_routes() turns guide ON")
	guide.toggle_routes()
	_assert(not guide.is_enabled() and not guide.is_showing(), "toggle_routes() turns guide OFF")

	EventBus.quest_poi_completed.emit(poi, QuestPoi.Type.ZONE_CAPTURE)
	guide.queue_free()
	poi.queue_free()
	boss.queue_free()
	p.queue_free()
	await get_tree().process_frame


func _test_minimap_all_biomes_and_modes() -> void:
	for id in BIOME_IDS:
		var data := WrapMapData.load_for_biome(id)
		var tex := WrapMinimap._build_map_texture(data)
		_assert(tex != null, "%s minimap texture generated" % id)
		var exp_h := 384 if data.wrap_y else 144
		_assert(tex.get_width() == 384 and tex.get_height() == exp_h, "%s minimap texture is 384x%d" % [id, exp_h])

	# Test toggle_map + pause auto-close + RightCluster shift
	var data := WrapMapData.load_for_biome("09_cloud")
	var router := WrapMapRouter.new(data)
	var p := Node2D.new()
	add_child(p)
	p.global_position = data.player_spawn
	var guide := RouteGuide2D.new()
	add_child(guide)
	guide.setup(p, data, router)

	var hud := (load("res://hud/MMCHud.tscn") as PackedScene).instantiate()
	add_child(hud)
	var minimap := WrapMinimap.new()
	add_child(minimap)
	await get_tree().process_frame
	minimap.setup(p, data, guide, hud)
	await get_tree().process_frame

	var rc := hud.get_node_or_null("Root/RightCluster") as Control
	_assert(rc != null and rc.offset_top >= WrapMinimap.RIGHT_CLUSTER_SHIFTED_TOP, "RightCluster shifted below HUD minimap")
	var mm_rect := minimap.get_hud_rect()
	_assert(mm_rect.end.y < rc.offset_top, "Zero vertical overlap between HUD minimap (%.0f) and RightCluster (%.0f)" % [mm_rect.end.y, rc.offset_top])

	# Minimap [Q] toggle indicator tracks RouteGuide2D state live
	_assert(minimap._hud_q_lbl.text == "[Q]", "HUD minimap shows inactive [Q] badge initially")
	guide.toggle_routes()
	_assert(minimap._hud_q_lbl.text == "[Q ●]", "HUD minimap highlights [Q ●] badge when toggled ON")
	guide.toggle_routes()
	_assert(minimap._hud_q_lbl.text == "[Q]", "HUD minimap restores [Q] badge when toggled OFF")

	_assert(not minimap.is_full_open(), "TAB full map starts closed")
	minimap.set_full_open(true)
	_assert(minimap.is_full_open(), "TAB full map opens cleanly")
	_assert(minimap._full_layer.visible and not minimap._hud_frame.visible, "Full map shows layer 12 and hides HUD frame")

	# Pausing auto-closes the full map overlay so Pause/Upgrade modals are never covered
	get_tree().paused = true
	minimap._process(0.05)
	_assert(not minimap.is_full_open(), "Pausing auto-closes TAB full map")
	get_tree().paused = false

	# Regression: POI marker colors & tags match Chest (green/TRUHE), Elite (green/ELITE), Zone (cyan/gold)
	var z_norm := ZoneCapturePoi.new()
	z_norm.is_golden = false
	var z_gold := ZoneCapturePoi.new()
	z_gold.is_golden = true
	var chest := ChestPoi.new()
	var elite := EliteTriggerPoi.new()
	_assert(minimap._poi_color(z_norm) == WrapMinimap.COL_ZONE, "Normal Zone minimap marker is Cyan")
	_assert(minimap._poi_color(z_gold) == WrapMinimap.COL_GOLD, "Golden Zone minimap marker is Gold")
	_assert(minimap._poi_color(chest) == WrapMinimap.COL_QUEST, "Chest minimap marker is Green")
	_assert(minimap._poi_color(elite) == WrapMinimap.COL_QUEST, "EliteTrigger minimap marker is Green")
	_assert(minimap._poi_tag_text(z_norm) == Loc.t("QUEST_TAG_ZONE"), "Zone minimap tag matches QUEST_TAG_ZONE")
	_assert(minimap._poi_tag_text(chest) == Loc.t("QUEST_TAG_CHEST"), "Chest minimap tag matches QUEST_TAG_CHEST")
	_assert(minimap._poi_tag_text(elite) == Loc.t("ROOM_ELITE"), "EliteTrigger minimap tag matches ROOM_ELITE")
	z_norm.free()
	z_gold.free()
	chest.free()
	elite.free()

	minimap.queue_free()
	hud.queue_free()
	guide.queue_free()
	p.queue_free()
	await get_tree().process_frame


func _test_live_arenas_integration() -> void:
	for scene_path in [
		"res://scenes/arenas/arena_main.tscn",
		"res://scenes/arenas/main_kantine.tscn",
		"res://scenes/arenas/main_cloud.tscn",
	]:
		var arena := (load(scene_path) as PackedScene).instantiate()
		add_child(arena)
		await get_tree().process_frame
		await get_tree().process_frame

		var guide := arena.get_node_or_null("RouteGuide2D") as RouteGuide2D
		var minimap := arena.get_node_or_null("UI/WrapMinimap") as WrapMinimap
		var qi := arena.get_node_or_null("UI/QuestIndicator") as QuestIndicator
		_assert(guide != null, "%s spawns RouteGuide2D" % scene_path.get_file())
		_assert(minimap != null and minimap.get_map_texture() != null, "%s spawns WrapMinimap with texture" % scene_path.get_file())
		_assert(qi != null and qi._router != null and qi._minimap == minimap, "%s wires router & minimap into QuestIndicator" % scene_path.get_file())

		arena.queue_free()
		await get_tree().process_frame
		await get_tree().process_frame


func _find_distant_walkable(data: WrapMapData, origin: Vector2, min_dist: float) -> Vector2:
	var dists: Array[float] = [min_dist, min_dist + 350.0, 550.0]
	for step in range(0, 32):
		var ang := float(step) * (TAU / 32.0)
		for dist: float in dists:
			var cand: Vector2 = origin + Vector2(cos(ang), sin(ang)) * dist
			if not data.wrap_y:
				cand.y = clampf(cand.y, 120.0, data.height - 120.0)
			if data.is_point_walkable(cand, 28.0):
				return data.wrap_point(cand)
	return data.player_spawn

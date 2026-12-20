## RouteGuide2D — Q-toggled glowing floor chevrons guiding along walkable wrap-map paths
## toward the nearest Boss (orange) and active MapQuest (cyan/gold/green).
## Adapted from MMC's route_guide.gd + route_chevron.gdshader for 2D top-down arenas.
class_name RouteGuide2D
extends Node2D

signal toggled(enabled: bool)

const FADE_IN_SECONDS: float = 0.16
const REBUILD_INTERVAL: float = 0.15
const CHEVRON_EVERY: float = 112.0
const SPEED: float = 176.0
const START_CLEARANCE: float = 66.0
const END_CLEARANCE: float = 46.0

const COLOR_BOSS := Color("f2a544")
const COLOR_ZONE := Color("58dfeb")
const COLOR_GOLD := Color("ffb84f")
const COLOR_QUEST := Color("77df82")
const COLOR_INK := Color(0.014, 0.022, 0.036)

## Exposed to WrapMinimap (HUD + TAB full map) while toggled on.
## Entries: { "color": Color, "points": PackedVector2Array, "kind": String }
var routes: Array[Dictionary] = []

var _player: Node2D = null
var _map_data: WrapMapData = null
var _router: WrapMapRouter = null
var _active_poi: Node2D = null
var _active_poi_type: int = -1
var _enabled: bool = false
var _elapsed: float = 0.0
var _phase_px: float = 0.0
var _rebuild_acc: float = 0.0
var _redraw_acc: float = 0.0
var _last_player_pos: Vector2 = Vector2.INF
var _seg_lens: PackedFloat32Array = PackedFloat32Array()
var _tri_pts: PackedVector2Array = PackedVector2Array()
var _tri_cols: PackedColorArray = PackedColorArray()
var _tri_idx: PackedInt32Array = PackedInt32Array()
var _tri_vc: int = 0
var _tri_ic: int = 0
var _tri_vcap: int = 0
var _tri_icap: int = 0

const REDRAW_INTERVAL: float = 1.0 / 30.0


func _init() -> void:
	pass


func _ready() -> void:
	add_to_group("wrap_map_container")
	add_to_group("route_guide")
	z_as_relative = false
	z_index = -1 # Above floor (-4096), zones (-4092), and pixel shadows (-4091); below actors (0) & wall tops (+5)
	if EventBus:
		EventBus.quest_poi_spawned.connect(_on_poi_spawned)
		EventBus.quest_poi_completed.connect(_on_poi_completed)
	_adopt_existing_poi()


func _exit_tree() -> void:
	if EventBus:
		if EventBus.quest_poi_spawned.is_connected(_on_poi_spawned):
			EventBus.quest_poi_spawned.disconnect(_on_poi_spawned)
		if EventBus.quest_poi_completed.is_connected(_on_poi_completed):
			EventBus.quest_poi_completed.disconnect(_on_poi_completed)


func setup(p_player: Node2D, p_map_data: WrapMapData, p_router: WrapMapRouter) -> void:
	_player = p_player
	_map_data = p_map_data
	_router = p_router
	_adopt_existing_poi()


func is_enabled() -> bool:
	return _enabled


func is_showing() -> bool:
	return _enabled and not routes.is_empty()


func toggle_routes() -> void:
	if _enabled:
		clear_routes()
	else:
		show_routes()


func show_routes() -> void:
	var was_enabled := _enabled
	_enabled = true
	if not was_enabled:
		_elapsed = 0.0
	_rebuild_acc = 0.0
	_redraw_acc = 0.0
	_rebuild_routes(true)
	queue_redraw()
	if not was_enabled:
		toggled.emit(true)


func clear_routes() -> void:
	var was_enabled := _enabled
	_enabled = false
	_elapsed = 0.0
	_redraw_acc = 0.0
	routes.clear()
	queue_redraw()
	if was_enabled:
		toggled.emit(false)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or (OptionsMenu and OptionsMenu.visible) or (GameManager and GameManager.has_blocking_modal()):
		return
	if event.is_action_pressed(&"show_route", false):
		toggle_routes()
		get_viewport().set_input_as_handled()


func _on_poi_spawned(poi: Node, type: int) -> void:
	if is_instance_valid(poi) and poi is Node2D:
		_active_poi = poi as Node2D
		_active_poi_type = type
		if _enabled:
			_rebuild_routes(true)
			queue_redraw()


func _on_poi_completed(poi: Node, _type: int) -> void:
	if poi == _active_poi:
		_active_poi = null
		_active_poi_type = -1
		if _enabled:
			_rebuild_routes(true)
			queue_redraw()


func _adopt_existing_poi() -> void:
	if is_instance_valid(_active_poi):
		return
	var pois := get_tree().get_nodes_in_group("quest_poi")
	for p in pois:
		if is_instance_valid(p) and p is Node2D and not p.is_queued_for_deletion():
			_active_poi = p as Node2D
			if "quest_type" in p:
				_active_poi_type = int(p.get("quest_type"))
			elif p is ChestPoi:
				_active_poi_type = QuestPoi.Type.CHEST
			elif p is EliteTriggerPoi:
				_active_poi_type = QuestPoi.Type.ELITE_TRIGGER
			else:
				_active_poi_type = QuestPoi.Type.ZONE_CAPTURE
			break


func _followed_player() -> Node2D:
	if is_instance_valid(_player):
		return _player
	if PlayerQueryCache:
		var lp := PlayerQueryCache.get_local_player()
		if is_instance_valid(lp):
			_player = lp
			return _player
	var tree := get_tree()
	if not tree:
		return null
	var players := tree.get_nodes_in_group("player")
	if not players.is_empty():
		var p0: Variant = players[0]
		if is_instance_valid(p0) and p0 is Node2D:
			_player = p0 as Node2D
			return _player
	return null


func _process(delta: float) -> void:
	if not _enabled:
		return
	_elapsed += delta

	var reduced := SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	if not reduced:
		_phase_px = fposmod(_phase_px + SPEED * delta, CHEVRON_EVERY)

	var p := _followed_player()
	var jumped := false
	if is_instance_valid(p):
		if _last_player_pos.is_finite() and _last_player_pos.distance_squared_to(p.global_position) > 256.0 * 256.0:
			jumped = true
		_last_player_pos = p.global_position

	var rebuilt := false
	_rebuild_acc += delta
	if jumped or _rebuild_acc >= REBUILD_INTERVAL:
		_rebuild_acc = 0.0
		_rebuild_routes(jumped)
		rebuilt = true

	_redraw_acc += delta
	if rebuilt or _redraw_acc >= REDRAW_INTERVAL:
		_redraw_acc = 0.0
		queue_redraw()


func _rebuild_routes(force_fresh: bool = false) -> void:
	routes.clear()
	var player := _followed_player()
	if not is_instance_valid(player) or _map_data == null or _router == null:
		return
	var from := player.global_position
	if not is_finite(from.x) or not is_finite(from.y):
		return

	if force_fresh:
		_router.invalidate_cache()

	# 1) Nearest living Boss -> Orange
	var boss := _nearest_boss(from)
	if is_instance_valid(boss):
		var b_pts := _build_polyline(from, boss, boss.global_position)
		if b_pts.size() >= 2:
			routes.append({
				"color": COLOR_BOSS,
				"points": b_pts,
				"kind": "boss",
			})

	# 2) Active MapQuest POI -> Cyan / Gold (Zone) or Green (Chest & Elite Trigger)
	_adopt_existing_poi()
	if is_instance_valid(_active_poi) and not _active_poi.is_queued_for_deletion():
		var q_pts := _build_polyline(from, _active_poi, _active_poi.global_position)
		if q_pts.size() >= 2:
			routes.append({
				"color": _quest_color(),
				"points": q_pts,
				"kind": "quest",
			})


func _build_polyline(from: Vector2, target: Node2D, to_pos: Vector2) -> PackedVector2Array:
	var waypoints := _router.cached_path(from, target, to_pos)
	if waypoints.is_empty():
		return PackedVector2Array()
	var poly := PackedVector2Array()
	poly.append(from)
	for wp in waypoints:
		if poly[poly.size() - 1].distance_squared_to(wp) > 4.0:
			poly.append(wp)
	return poly


func _nearest_boss(from: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d2 := INF
	for node in get_tree().get_nodes_in_group("boss"):
		if not is_instance_valid(node) or not (node is Node2D) or node.is_queued_for_deletion():
			continue
		var b := node as Node2D
		var d2 := _map_data.shortest_delta(from, b.global_position).length_squared()
		if d2 < best_d2:
			best_d2 = d2
			best = b
	return best


func _quest_color() -> Color:
	if _active_poi_type == QuestPoi.Type.ZONE_CAPTURE:
		if is_instance_valid(_active_poi) and _active_poi.get("is_golden") == true:
			return COLOR_GOLD
		return COLOR_ZONE
	if _active_poi_type == QuestPoi.Type.OVERCLOCK_SHRINE:
		return Color("e058ff")
	return COLOR_QUEST


func _current_alpha() -> float:
	if not _enabled:
		return 0.0
	return clampf(_elapsed / FADE_IN_SECONDS, 0.0, 1.0)


func _draw() -> void:
	if routes.is_empty() or not _enabled:
		return
	var alpha := _current_alpha()
	if alpha <= 0.005:
		return
	var has_cull := false
	var view_rect := Rect2()
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_2d()
		if cam != null:
			var vp_size := vp.get_visible_rect().size
			var half_w := (vp_size.x * 0.5) / maxf(0.1, cam.zoom.x) + 80.0
			var half_h := (vp_size.y * 0.5) / maxf(0.1, cam.zoom.y) + 80.0
			var c := cam.get_screen_center_position()
			view_rect = Rect2(c.x - half_w, c.y - half_h, half_w * 2.0, half_h * 2.0)
			has_cull = true

	_tri_vc = 0
	_tri_ic = 0
	for idx in routes.size():
		var route: Dictionary = routes[idx]
		var pts: PackedVector2Array = route["points"]
		var col: Color = route["color"]
		var stagger := (0.5 * CHEVRON_EVERY) if (idx % 2 == 1) else 0.0
		_draw_route_chevrons(pts, col, alpha, stagger, has_cull, view_rect)

	if _tri_ic > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_tri_idx.slice(0, _tri_ic),
			_tri_pts.slice(0, _tri_vc),
			_tri_cols.slice(0, _tri_vc)
		)


func _draw_route_chevrons(pts: PackedVector2Array, color: Color, alpha: float, stagger: float, has_cull: bool, view_rect: Rect2) -> void:
	var seg_count := pts.size() - 1
	if seg_count < 1:
		return
	if _seg_lens.size() < seg_count:
		_seg_lens.resize(seg_count)
	var total_len := 0.0
	for i in range(seg_count):
		var l := pts[i].distance_to(pts[i + 1])
		_seg_lens[i] = l
		total_len += l
	if total_len <= START_CLEARANCE + END_CLEARANCE + 8.0:
		return

	var usable_end := total_len - END_CLEARANCE
	var first_offset := fposmod(_phase_px + stagger, CHEVRON_EVERY)
	var dist := first_offset
	while dist < START_CLEARANCE:
		dist += CHEVRON_EVERY

	var main_col := color.lightened(0.12)
	var core_col := color.lightened(0.55)
	var seg_i := 0
	var seg_start_d := 0.0
	while dist < usable_end:
		while seg_i < seg_count - 1 and seg_start_d + _seg_lens[seg_i] < dist:
			seg_start_d += _seg_lens[seg_i]
			seg_i += 1
		var seg_l := _seg_lens[seg_i]
		if seg_l > 0.01:
			var local_t := clampf((dist - seg_start_d) / seg_l, 0.0, 1.0)
			var pos := pts[seg_i].lerp(pts[seg_i + 1], local_t)
			if not has_cull or view_rect.has_point(pos):
				var dir := (pts[seg_i + 1] - pts[seg_i]) / seg_l
				var edge_fade := clampf((dist - START_CLEARANCE) / 52.0, 0.0, 1.0)
				edge_fade = minf(edge_fade, clampf((usable_end - dist) / 52.0, 0.0, 1.0))
				_draw_chevron(pos, dir, color, main_col, core_col, alpha * (0.35 + 0.65 * edge_fade))
		dist += CHEVRON_EVERY


func _ensure_tri_cap(add_v: int, add_i: int) -> void:
	if _tri_vc + add_v > _tri_vcap:
		_tri_vcap = maxi(_tri_vcap * 2, maxi(192, _tri_vc + add_v))
		_tri_pts.resize(_tri_vcap)
		_tri_cols.resize(_tri_vcap)
	if _tri_ic + add_i > _tri_icap:
		_tri_icap = maxi(_tri_icap * 2, maxi(384, _tri_ic + add_i))
		_tri_idx.resize(_tri_icap)


func _draw_chevron(center: Vector2, dir: Vector2, color: Color, main_col: Color, core_col: Color, alpha: float) -> void:
	var perp := Vector2(-dir.y, dir.x)
	_ensure_tri_cap(24, 48)
	_push_chevron_layer(center, dir, perp, 1.24, 2.5, Color(color.r, color.g, color.b, alpha * 0.24))
	_push_chevron_layer(center, dir, perp, 1.16, 1.2, Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, alpha * 0.92))
	_push_chevron_layer(center, dir, perp, 1.0, 0.0, Color(main_col.r, main_col.g, main_col.b, alpha * 0.96))
	_push_chevron_layer(center + dir * 2.0, dir, perp, 0.54, 0.0, Color(core_col.r, core_col.g, core_col.b, alpha * 0.68))


func _push_chevron_layer(center: Vector2, dir: Vector2, perp: Vector2, scale_k: float, pad: float, col: Color) -> void:
	var tip := 21.0 * scale_k + pad
	var wing_x := -10.0 * scale_k - pad * 0.4
	var wing_y := 22.0 * scale_k + pad
	var back_x := -21.0 * scale_k - pad
	var back_y := 14.5 * scale_k + pad * 0.5
	var notch := 4.5 * scale_k - pad * 0.6
	var v0 := _tri_vc
	_tri_pts[v0] = center + dir * tip
	_tri_pts[v0 + 1] = center + dir * wing_x + perp * wing_y
	_tri_pts[v0 + 2] = center + dir * back_x + perp * back_y
	_tri_pts[v0 + 3] = center + dir * notch
	_tri_pts[v0 + 4] = center + dir * back_x - perp * back_y
	_tri_pts[v0 + 5] = center + dir * wing_x - perp * wing_y
	_tri_cols[v0] = col
	_tri_cols[v0 + 1] = col
	_tri_cols[v0 + 2] = col
	_tri_cols[v0 + 3] = col
	_tri_cols[v0 + 4] = col
	_tri_cols[v0 + 5] = col
	_tri_vc = v0 + 6
	var i0 := _tri_ic
	# Convex upper wing (0,1,2,3) -> (0,1,3) & (1,2,3); lower wing (0,3,4,5) -> (0,3,5) & (3,4,5)
	_tri_idx[i0] = v0
	_tri_idx[i0 + 1] = v0 + 1
	_tri_idx[i0 + 2] = v0 + 3
	_tri_idx[i0 + 3] = v0 + 1
	_tri_idx[i0 + 4] = v0 + 2
	_tri_idx[i0 + 5] = v0 + 3
	_tri_idx[i0 + 6] = v0
	_tri_idx[i0 + 7] = v0 + 3
	_tri_idx[i0 + 8] = v0 + 5
	_tri_idx[i0 + 9] = v0 + 3
	_tri_idx[i0 + 10] = v0 + 4
	_tri_idx[i0 + 11] = v0 + 5
	_tri_ic = i0 + 12


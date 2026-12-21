class_name QuestIndicator
extends Control
## Directional edge pointer + on-screen bobbing pointer for the active MapQuest POI.
## Adapted from MMC for MMC2D_v0.4 (wrap-aware, boss-arrow avoidance, HUD-corner safe).

const ARROW_SIZE: float = 38.0
const EDGE_MARGIN: float = 56.0
const PULSE_SPEED: float = 4.0
const BOB_LIFT: float = 40.0
const BOB_SWING: float = 16.0
const BOB_HZ: float = 1.0
const TAG_SIZE: int = 20

const COLORS := [Color("58dfeb"), Color("77df82"), Color("f2a544"), Color("e058ff")]
const COLOR_GOLD := Color("ffb84f")
const COLOR_INK := Color(0.03, 0.05, 0.08)
const COLOR_TRACK := Color(0.06, 0.09, 0.14)
const LABELS := ["QUEST_TAG_ZONE", "QUEST_TAG_CHEST", "ROOM_ELITE", "QUEST_TAG_SHRINE"]
const TAG_FONT := preload("res://assets/fonts/barlowcondensed_extrabold.woff2")
const PIXELS_PER_METER: float = 48.0

var _active_poi: Node2D = null
var _active_type: int = -1
var _pulse_t: float = 0.0
var _bob_t: float = 0.0
var _redraw_acc: float = 0.0
var _router: WrapMapRouter = null
var _minimap: WrapMinimap = null
var _scratch_tri: PackedVector2Array = PackedVector2Array()

const _REDRAW_INTERVAL: float = 1.0 / 30.0


func _init() -> void:
	_scratch_tri.resize(3)


func setup_navigation(p_router: WrapMapRouter, p_minimap: WrapMinimap = null) -> void:
	_router = p_router
	_minimap = p_minimap


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if EventBus:
		EventBus.quest_poi_spawned.connect(_on_poi_spawned)
		EventBus.quest_poi_completed.connect(_on_poi_completed)


func _exit_tree() -> void:
	if EventBus:
		if EventBus.quest_poi_spawned.is_connected(_on_poi_spawned):
			EventBus.quest_poi_spawned.disconnect(_on_poi_spawned)
		if EventBus.quest_poi_completed.is_connected(_on_poi_completed):
			EventBus.quest_poi_completed.disconnect(_on_poi_completed)


func _on_poi_spawned(poi: Node, type: int) -> void:
	if is_instance_valid(poi) and poi is Node2D and type >= 0 and type < LABELS.size():
		_active_poi = poi as Node2D
		_active_type = type
		_redraw_acc = 0.0
		queue_redraw()


func _on_poi_completed(poi: Node, _type: int) -> void:
	if poi == _active_poi:
		_active_poi = null
		_active_type = -1
		_redraw_acc = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	if not is_instance_valid(_active_poi) or _active_poi.is_queued_for_deletion():
		if _active_type != -1:
			_active_poi = null
			_active_type = -1
			queue_redraw()
		return
	_pulse_t = fmod(_pulse_t + delta * PULSE_SPEED, TAU)
	_bob_t = fmod(_bob_t + delta, 1.0 / maxf(BOB_HZ, 0.001))
	_redraw_acc += delta
	if _redraw_acc >= _REDRAW_INTERVAL:
		_redraw_acc = 0.0
		queue_redraw()


## Height of the bobbing arrowhead above an on-screen target after t seconds.
static func bob_lift(t: float) -> float:
	return BOB_LIFT + BOB_SWING * (0.5 + 0.5 * sin(TAU * BOB_HZ * t))


func _followed_player() -> Node2D:
	if PlayerQueryCache:
		var lp := PlayerQueryCache.get_local_player()
		if is_instance_valid(lp):
			return lp
	var tree := get_tree()
	if not tree:
		return null
	var players := tree.get_nodes_in_group("player")
	if players.size() > 0:
		var p0: Variant = players[0]
		if is_instance_valid(p0) and p0 is Node2D:
			return p0 as Node2D
	return null


func _player_in_zone() -> bool:
	if _active_type != QuestPoi.Type.ZONE_CAPTURE or not is_instance_valid(_active_poi):
		return false
	var player := _followed_player()
	if not is_instance_valid(player):
		return false
	var r := float(_active_poi.get("radius"))
	return player.global_position.distance_squared_to(_active_poi.global_position) <= r * r


func _format_poi_tag(include_distance: bool, player: Node2D, poi_pos: Vector2) -> String:
	var label_key := str(LABELS[_active_type])
	if _active_type == QuestPoi.Type.ZONE_CAPTURE and is_instance_valid(_active_poi) and _active_poi.get("is_golden") == true:
		label_key = "QUEST_TAG_GOLD_ZONE"
	var txt := Loc.t(label_key) if Loc else label_key
	if _active_type == QuestPoi.Type.ZONE_CAPTURE and is_instance_valid(_active_poi) and "_progress" in _active_poi:
		var prog := clampf(float(_active_poi.get("_progress")), 0.0, 1.0)
		if prog > 0.01:
			txt += " %d%%" % int(roundf(prog * 100.0))
	if include_distance and is_instance_valid(player):
		var delta_v := poi_pos - player.global_position
		if WrapMapData.active_map_data != null:
			delta_v = WrapMapData.active_map_data.shortest_delta(player.global_position, poi_pos)
		var meters := maxi(1, int(roundf(delta_v.length() / PIXELS_PER_METER)))
		txt += " · %dm" % meters
	return txt


func _world_to_screen(world_pos: Vector2, camera: Camera2D, viewport_size: Vector2) -> Vector2:
	var cam_center := camera.get_screen_center_position()
	var offset := world_pos - cam_center
	return viewport_size * 0.5 + Vector2(offset.x * camera.zoom.x, offset.y * camera.zoom.y)


func _clamp_to_edge(screen_pos: Vector2, viewport_size: Vector2) -> Vector2:
	var center := viewport_size * 0.5
	var dir := screen_pos - center
	if dir.length_squared() < 0.001:
		return center
	var half := (center - Vector2.ONE * EDGE_MARGIN).max(Vector2.ONE)
	var tx := half.x / absf(dir.x) if absf(dir.x) > 0.001 else INF
	var ty := half.y / absf(dir.y) if absf(dir.y) > 0.001 else INF
	return center + dir * minf(tx, ty)


func _avoid_hud_corners(edge_pos: Vector2, viewport_size: Vector2) -> Vector2:
	# Keep edge indicator clear of top-right StatsRow, WrapMinimap, and bottom-left portrait/HP bars.
	var p := edge_pos
	var mm: WrapMinimap = _minimap
	if not is_instance_valid(mm):
		var tree := get_tree()
		var mms := tree.get_nodes_in_group("wrap_minimap") if tree else []
		if not mms.is_empty():
			var m0: Variant = mms[0]
			if is_instance_valid(m0) and m0 is WrapMinimap:
				mm = m0 as WrapMinimap
				_minimap = mm
	if is_instance_valid(mm):
		var mm_rect := mm.get_hud_rect().grow(22.0)
		if mm_rect.has_point(p):
			if p.x >= viewport_size.x - EDGE_MARGIN - 24.0:
				p.y = maxf(p.y, mm_rect.end.y + 12.0)
			else:
				p.x = minf(p.x, mm_rect.position.x - 12.0)
	if p.x < 475.0 and p.y > viewport_size.y - 258.0:
		p.y = minf(p.y, viewport_size.y - 268.0)
	var hud_node := get_tree().get_first_node_in_group("mmc_hud") if get_tree() else null
	if hud_node != null:
		var sr: Control = hud_node.get_node_or_null("Root/StatsRow") as Control
		if is_instance_valid(sr) and sr.visible:
			var sr_rect := sr.get_global_rect().grow(18.0)
			if sr_rect.has_point(p):
				if p.x >= viewport_size.x - EDGE_MARGIN - 24.0:
					p.y = maxf(p.y, sr_rect.end.y + 14.0)
				else:
					p.x = minf(p.x, sr_rect.position.x - 18.0)
		var rc: Control = hud_node.get_node_or_null("Root/RightCluster") as Control
		if is_instance_valid(rc) and rc.visible:
			var rc_rect := rc.get_global_rect().grow(18.0)
			if rc_rect.has_point(p):
				p.x = minf(p.x, rc_rect.position.x - 16.0)
		if "boss_panel" in hud_node:
			var bp: Control = hud_node.get("boss_panel") as Control
			if is_instance_valid(bp) and bp.visible:
				var bp_rect := bp.get_global_rect().grow(24.0)
				if bp_rect.has_point(p):
					p.y = bp_rect.end.y + 18.0
		var badge_top := viewport_size.y
		for bname in ["_overclock_panel", "_streak_panel"]:
			if bname in hud_node:
				var badge: Control = hud_node.get(bname) as Control
				if is_instance_valid(badge) and badge.visible:
					var br := badge.get_global_rect()
					if p.x >= br.position.x - 40.0 and p.x <= br.end.x + 40.0:
						badge_top = minf(badge_top, br.position.y)
		if badge_top < viewport_size.y and p.y > badge_top - 24.0:
			p.y = badge_top - 24.0
	return p


func _draw() -> void:
	if not is_instance_valid(_active_poi) or _active_type < 0:
		return
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	var poi_pos := _active_poi.global_position
	if not is_finite(poi_pos.x) or not is_finite(poi_pos.y):
		return

	var viewport_size := get_viewport_rect().size
	var screen := _world_to_screen(poi_pos, camera, viewport_size)
	if not is_finite(screen.x) or not is_finite(screen.y):
		return
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var alpha := 0.92 if reduced_motion else (0.80 + 0.20 * absf(sin(_pulse_t)))
	var color: Color = COLORS[_active_type]
	if _active_type == QuestPoi.Type.ZONE_CAPTURE and _active_poi.get("is_golden") == true:
		color = COLOR_GOLD
	var player := _followed_player()

	var on_screen := Rect2(Vector2.ONE * 24.0, viewport_size - Vector2.ONE * 48.0).has_point(screen)
	if on_screen:
		if _player_in_zone():
			return
		var lift := BOB_LIFT if reduced_motion else bob_lift(_bob_t)
		var tip := screen - Vector2(0.0, lift)
		_draw_pointer(tip, PI * 0.5, color, alpha)
		_draw_tag(_format_poi_tag(false, player, poi_pos), tip - Vector2(0.0, 62.0), color, alpha)
		return

	var center := viewport_size * 0.5
	var aim_screen := screen
	if _router != null and is_instance_valid(player):
		var heading := _router.heading_for(player.global_position, _active_poi, poi_pos)
		if heading.length_squared() > 0.001:
			aim_screen = center + heading * 1000.0

	var edge_pos := _avoid_hud_corners(_clamp_to_edge(aim_screen, viewport_size), viewport_size)
	if get_tree().get_node_count_in_group("boss") > 0:
		for boss in get_tree().get_nodes_in_group("boss"):
			if not is_instance_valid(boss) or not (boss is Node2D):
				continue
			var boss_screen := _world_to_screen((boss as Node2D).global_position, camera, viewport_size)
			if Rect2(Vector2.ONE * 24.0, viewport_size - Vector2.ONE * 48.0).has_point(boss_screen):
				continue
			var boss_edge := _clamp_to_edge(boss_screen, viewport_size)
			var gap := (edge_pos - boss_edge).abs()
			if gap.x < 140.0 and gap.y < 60.0:
				edge_pos = edge_pos.move_toward(center, minf(150.0, edge_pos.distance_to(center) * 0.42))
				break

	var angle := (aim_screen - center).angle()
	var label_angle := (edge_pos - center).angle()
	_draw_pointer(edge_pos, angle, color, alpha)
	var tag_center := edge_pos + Vector2(-ARROW_SIZE * 2.4, 0.0).rotated(label_angle)
	tag_center.x = clampf(tag_center.x, 78.0, viewport_size.x - 78.0)
	tag_center.y = clampf(tag_center.y, 28.0, viewport_size.y - 28.0)
	_draw_tag(_format_poi_tag(true, player, poi_pos), tag_center, color, alpha)


func _draw_pointer(tip: Vector2, angle: float, color: Color, alpha: float) -> void:
	var direction := Vector2.from_angle(angle)
	var side := direction.orthogonal()
	var tail := tip - direction * 38.0
	var outline := Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, alpha)
	var ink := Color(color.r, color.g, color.b, alpha)
	draw_line(tail, tip - direction * 8.0, outline, 8.0, true)
	draw_line(tail, tip - direction * 8.0, ink, 3.5, true)
	_scratch_tri[0] = tip + direction * 2.0
	_scratch_tri[1] = tip - direction * 20.0 + side * 11.0
	_scratch_tri[2] = tip - direction * 20.0 - side * 11.0
	draw_colored_polygon(_scratch_tri, outline)
	_scratch_tri[0] = tip
	_scratch_tri[1] = tip - direction * 16.0 + side * 7.0
	_scratch_tri[2] = tip - direction * 16.0 - side * 7.0
	draw_colored_polygon(_scratch_tri, ink)


func _draw_tag(text: String, center: Vector2, color: Color, alpha: float) -> void:
	var text_size := TAG_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, TAG_SIZE)
	var rect := Rect2(center - text_size * 0.5 - Vector2(10.0, 5.0), text_size + Vector2(20.0, 10.0)).abs()
	draw_rect(rect, Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, alpha))
	draw_rect(rect.grow(-2.0), Color(COLOR_TRACK.r, COLOR_TRACK.g, COLOR_TRACK.b, alpha * 0.94))
	draw_rect(rect.grow(-1.0), Color(color.r, color.g, color.b, alpha * 0.55), false, 1.5)
	var baseline := rect.position.y + (rect.size.y - text_size.y) * 0.5 + TAG_FONT.get_ascent(TAG_SIZE)
	draw_string(
		TAG_FONT,
		Vector2(rect.position.x + (rect.size.x - text_size.x) * 0.5, baseline),
		text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		TAG_SIZE,
		Color(color.r, color.g, color.b, alpha)
	)

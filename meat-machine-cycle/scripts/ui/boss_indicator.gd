## BossIndicator — Auffälliger Richtungsindikator für off-screen Bosse.
## Deutlich größer, zweifarbig und mit "BOSS"-Label — unverwechselbar gegenüber
## dem regulären EnemyDangerIndicator.
extends Control

const ARROW_SIZE: float = 38.0
const EDGE_MARGIN: float = 56.0
const PULSE_SPEED: float = 4.0
const COLOR_OUTER := Color("#F5BE4F")  # gold
const COLOR_INNER := Color("#FF2222")  # hazard red
const PIXEL_FONT := preload("res://assets/fonts/iceland_regular.ttf")

const REDRAW_INTERVAL: float = 1.0 / 30.0

const GROUP_SYNC_INTERVAL: float = 0.25

var _bosses: Array[Node2D] = []
var _pulse_t: float = 0.0
var _redraw_accum: float = 0.0
var _group_sync_accum: float = 0.0
var _router: WrapMapRouter = null
var _minimap: WrapMinimap = null
var _tri_pts: PackedVector2Array = PackedVector2Array()
var _tri_cols: PackedColorArray = PackedColorArray()
var _tri_idx: PackedInt32Array = PackedInt32Array()


func _init() -> void:
	# 4 layered triangles (glow, shadow, outer, inner) = 12 verts / 12 indices in ONE draw call.
	_tri_pts.resize(12)
	_tri_cols.resize(12)
	_tri_idx.resize(12)
	for i in 12:
		_tri_idx[i] = i


func setup_navigation(p_router: WrapMapRouter, p_minimap: WrapMinimap = null) -> void:
	_router = p_router
	_minimap = p_minimap


func _ready() -> void:
	add_to_group("boss_indicator")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if EventBus:
		EventBus.boss_spawned.connect(_on_boss_spawned)
		EventBus.boss_died.connect(_on_boss_died)
	_sync_boss_group()


## STAB-101: EventBus (Autoload) ueberlebt dieses szenengebundene HUD-Element — Connections
## beim Szenenwechsel trennen.
func _exit_tree() -> void:
	if EventBus:
		if EventBus.boss_spawned.is_connected(_on_boss_spawned):
			EventBus.boss_spawned.disconnect(_on_boss_spawned)
		if EventBus.boss_died.is_connected(_on_boss_died):
			EventBus.boss_died.disconnect(_on_boss_died)


func _sync_boss_group() -> void:
	var tree := get_tree()
	if tree == null or tree.get_node_count_in_group(&"boss") == 0:
		return
	for b in tree.get_nodes_in_group(&"boss"):
		if is_instance_valid(b) and b is Node2D and not _bosses.has(b):
			_bosses.append(b as Node2D)


func _on_boss_spawned(boss: Node, _max_hp: float, _boss_name: String) -> void:
	if is_instance_valid(boss) and boss is Node2D and not _bosses.has(boss):
		_bosses.append(boss as Node2D)
		_redraw_accum = REDRAW_INTERVAL


## boss_died trägt keine Boss-Referenz — der is_instance_valid Sweep entfernt den toten Boss,
## alle übrigen behalten ihren Pfeil; _sync_boss_group fängt ggf. nachrückende Fragmente auf.
func _on_boss_died() -> void:
	_sync_boss_group()
	queue_redraw()


func _process(delta: float) -> void:
	## Bug #39: Pfeil IMMER zeigen, solange ein Boss lebt — die Sichtbarkeit NICHT mehr allein
	## an der "boss"-Gruppe festmachen.
	var had_bosses := not _bosses.is_empty()
	for i: int in range(_bosses.size() - 1, -1, -1):
		if not is_instance_valid(_bosses[i]):
			_bosses.remove_at(i)
	_group_sync_accum += delta
	if _group_sync_accum >= GROUP_SYNC_INTERVAL:
		_group_sync_accum = 0.0
		var tree := get_tree()
		if tree != null and tree.get_node_count_in_group(&"boss") > 0:
			_sync_boss_group()
	if _bosses.is_empty():
		if had_bosses:
			queue_redraw()  ## letzten Pfeil einmalig löschen
		return
	if not (SettingsManager != null and SettingsManager.get_reduced_motion()):
		_pulse_t = fmod(_pulse_t + delta * PULSE_SPEED, TAU)
	_redraw_accum += delta
	if _redraw_accum >= REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	if _bosses.is_empty():
		return
	var camera := get_viewport().get_camera_2d()
	if not camera:
		return
	var viewport_size := get_viewport_rect().size
	var zoom: Vector2 = camera.zoom
	var cam_pos := camera.get_screen_center_position()
	var center := viewport_size * 0.5
	var screen_box := Rect2(Vector2.ONE * 24.0, viewport_size - Vector2.ONE * 48.0)
	var player: Node2D = PlayerQueryCache.get_local_player() if PlayerQueryCache else null
	var boss_label := Loc.t("ROOM_BOSS")
	# Pulse zwischen 0.55 und 1.0 — aggressiver als der ruhige Enemy-Indicator (ADR-3: statisch bei Reduced Motion)
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var alpha := 0.90 if reduced_motion else (0.55 + 0.45 * absf(sin(_pulse_t)))

	for boss in _bosses:
		if not is_instance_valid(boss):
			continue
		var boss_pos := boss.global_position
		if not is_finite(boss_pos.x) or not is_finite(boss_pos.y):
			continue
		var offset := boss_pos - cam_pos
		var screen_pos := center + Vector2(offset.x * zoom.x, offset.y * zoom.y)
		var aim_pos := screen_pos
		if _router != null and is_instance_valid(player) and not screen_box.has_point(screen_pos):
			var heading := _router.heading_for(player.global_position, boss, boss_pos)
			if heading.length_squared() > 0.001:
				aim_pos = center + heading * 1000.0

		var edge_pos := _avoid_minimap(_clamp_to_edge(aim_pos, viewport_size), viewport_size)
		var angle := (aim_pos - center).angle()
		_draw_boss_arrow(edge_pos, angle, alpha)
		_draw_boss_label(edge_pos, angle, alpha, boss_label)


func _avoid_minimap(edge_pos: Vector2, viewport_size: Vector2) -> Vector2:
	var p := edge_pos
	if not is_instance_valid(_minimap):
		var tree := get_tree()
		if tree != null:
			var mms := tree.get_nodes_in_group("wrap_minimap")
			if not mms.is_empty() and is_instance_valid(mms[0]) and mms[0] is WrapMinimap:
				_minimap = mms[0] as WrapMinimap
	if is_instance_valid(_minimap):
		var mm_rect := _minimap.get_hud_rect().grow(24.0)
		if mm_rect.has_point(p):
			if p.x >= viewport_size.x - EDGE_MARGIN - 24.0:
				p.y = maxf(p.y, mm_rect.end.y + 14.0)
			else:
				p.x = minf(p.x, mm_rect.position.x - 14.0)
	if p.x < 475.0 and p.y > viewport_size.y - 258.0:
		p.y = minf(p.y, viewport_size.y - 268.0)
	var tree_h := get_tree()
	if tree_h != null:
		var hud_node := tree_h.get_first_node_in_group("mmc_hud")
		if hud_node != null:
			var sr := hud_node.get_node_or_null("Root/StatsRow") as Control
			if is_instance_valid(sr) and sr.visible:
				var sr_rect := sr.get_global_rect().grow(18.0)
				if sr_rect.has_point(p):
					if p.x >= viewport_size.x - EDGE_MARGIN - 24.0:
						p.y = maxf(p.y, sr_rect.end.y + 14.0)
					else:
						p.x = minf(p.x, sr_rect.position.x - 18.0)
			var rc := hud_node.get_node_or_null("Root/RightCluster") as Control
			if is_instance_valid(rc) and rc.visible:
				var rc_rect := rc.get_global_rect().grow(18.0)
				if rc_rect.has_point(p):
					p.x = minf(p.x, rc_rect.position.x - 16.0)
			if "boss_panel" in hud_node:
				var bp := hud_node.get("boss_panel") as Control
				if is_instance_valid(bp) and bp.visible:
					var bp_rect := bp.get_global_rect().grow(20.0)
					if bp_rect.has_point(p):
						p.y = bp_rect.end.y + 18.0
	return p


func _clamp_to_edge(screen_pos: Vector2, viewport_size: Vector2) -> Vector2:
	var center := viewport_size * 0.5
	var dir := screen_pos - center
	if dir.length_squared() < 0.001:
		return center
	dir = dir.normalized()
	var half_w := viewport_size.x * 0.5 - EDGE_MARGIN
	var half_h := viewport_size.y * 0.5 - EDGE_MARGIN
	var t_x := half_w / absf(dir.x) if absf(dir.x) > 0.001 else INF
	var t_y := half_h / absf(dir.y) if absf(dir.y) > 0.001 else INF
	return center + dir * minf(t_x, t_y)


func _set_arrow_tri(base: int, pos: Vector2, fwd: Vector2, right: Vector2, scale_s: float, col: Color) -> void:
	_tri_pts[base] = pos + fwd * scale_s
	_tri_pts[base + 1] = pos - fwd * (scale_s * 0.55) + right * (scale_s * 0.52)
	_tri_pts[base + 2] = pos - fwd * (scale_s * 0.55) - right * (scale_s * 0.52)
	_tri_cols[base] = col
	_tri_cols[base + 1] = col
	_tri_cols[base + 2] = col


func _draw_boss_arrow(pos: Vector2, angle: float, alpha: float) -> void:
	var s := ARROW_SIZE
	var ca := cos(angle)
	var sa := sin(angle)
	var fwd := Vector2(ca, sa)
	var right := Vector2(-sa, ca)

	_set_arrow_tri(0, pos, fwd, right, s * 1.7, Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, 0.28 * alpha))
	_set_arrow_tri(3, pos, fwd, right, s * 1.25, Color(0.0, 0.0, 0.0, 0.72 * alpha))
	_set_arrow_tri(6, pos, fwd, right, s, Color(COLOR_INNER.r, COLOR_INNER.g, COLOR_INNER.b, alpha))
	_set_arrow_tri(9, pos, fwd, right, s * 0.42, Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, 0.65 * alpha))

	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri_idx, _tri_pts, _tri_cols)


func _draw_boss_label(pos: Vector2, angle: float, alpha: float, text: String) -> void:
	# "BOSS"-Text hinter dem Pfeil (entgegen der Pfeilrichtung, bleibt sichtbar auf Bildschirm)
	var label_offset := Vector2(-ARROW_SIZE * 2.0, 0.0).rotated(angle)
	var text_pos := pos + label_offset + Vector2(-14.0, 6.0)

	draw_string(
		PIXEL_FONT, text_pos + Vector2(1.0, 2.0), text,
		HORIZONTAL_ALIGNMENT_CENTER, -1, 17,
		Color(0.0, 0.0, 0.0, 0.9 * alpha)
	)
	draw_string(
		PIXEL_FONT, text_pos, text,
		HORIZONTAL_ALIGNMENT_CENTER, -1, 17,
		Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, alpha)
	)

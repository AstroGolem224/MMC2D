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

var _bosses: Array[Node2D] = []
var _pulse_t: float = 0.0
var _router: WrapMapRouter = null
var _minimap: WrapMinimap = null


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
	for b in get_tree().get_nodes_in_group("boss"):
		if b is Node2D:
			_bosses.append(b as Node2D)


## STAB-101: EventBus (Autoload) ueberlebt dieses szenengebundene HUD-Element — Connections
## beim Szenenwechsel trennen.
func _exit_tree() -> void:
	if EventBus:
		if EventBus.boss_spawned.is_connected(_on_boss_spawned):
			EventBus.boss_spawned.disconnect(_on_boss_spawned)
		if EventBus.boss_died.is_connected(_on_boss_died):
			EventBus.boss_died.disconnect(_on_boss_died)


func _on_boss_spawned(boss: Node, _max_hp: float, _boss_name: String) -> void:
	if boss is Node2D:
		_bosses.append(boss as Node2D)


## boss_died trägt keine Boss-Referenz — der Per-Frame is_instance_valid Sweep
## entfernt den toten Boss, alle übrigen behalten ihren Pfeil.
func _on_boss_died() -> void:
	queue_redraw()


func _process(delta: float) -> void:
	## Bug #39: Pfeil IMMER zeigen, solange ein Boss lebt — die Sichtbarkeit NICHT mehr allein
	## an der "boss"-Gruppe festmachen. Ein Boss, der boss_spawned emittiert, aber (wie der
	## CEO-Mech bisher) nicht in der Gruppe ist, wurde sonst jeden Frame wieder aus _bosses
	## gelöscht → kein Pfeil. Jetzt: tote Einträge raus, lebende aus Gruppe UND boss_spawned-
	## Tracking behalten/zeichnen.
	var had_bosses := not _bosses.is_empty()
	## Invalide (tote/gefreete) Einträge entfernen.
	for i: int in range(_bosses.size() - 1, -1, -1):
		if not is_instance_valid(_bosses[i]):
			_bosses.remove_at(i)
	## Safety-Net: Bosse aus der "boss"-Gruppe übernehmen (O(1)-Count-Gate gegen Idle-Last).
	if get_tree().get_node_count_in_group("boss") > 0:
		for b in get_tree().get_nodes_in_group("boss"):
			if b is Node2D and not _bosses.has(b):
				_bosses.append(b as Node2D)
	if _bosses.is_empty():
		if had_bosses:
			queue_redraw()  ## letzten Pfeil einmalig löschen
		return
	_pulse_t += delta * PULSE_SPEED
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
	var player: Node2D = null
	if PlayerQueryCache:
		player = PlayerQueryCache.get_player()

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
		# Pulse zwischen 0.55 und 1.0 — aggressiver als der ruhige Enemy-Indicator
		var alpha := 0.55 + 0.45 * absf(sin(_pulse_t))
		_draw_boss_arrow(edge_pos, angle, alpha)
		_draw_boss_label(edge_pos, angle, alpha)


func _avoid_minimap(edge_pos: Vector2, viewport_size: Vector2) -> Vector2:
	var p := edge_pos
	var mm: WrapMinimap = _minimap
	if not is_instance_valid(mm):
		var mms := get_tree().get_nodes_in_group("wrap_minimap")
		if not mms.is_empty() and mms[0] is WrapMinimap:
			mm = mms[0] as WrapMinimap
	if is_instance_valid(mm):
		var mm_rect := mm.get_hud_rect().grow(24.0)
		if mm_rect.has_point(p):
			if p.x >= viewport_size.x - EDGE_MARGIN - 24.0:
				p.y = maxf(p.y, mm_rect.end.y + 14.0)
			else:
				p.x = minf(p.x, mm_rect.position.x - 14.0)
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


func _draw_boss_arrow(pos: Vector2, angle: float, alpha: float) -> void:
	var s := ARROW_SIZE

	# Äußerer Gold-Glow (weich, groß)
	var sg := s * 1.7
	var pts_glow := PackedVector2Array([
		Vector2(sg, 0.0).rotated(angle) + pos,
		Vector2(-sg * 0.55, sg * 0.52).rotated(angle) + pos,
		Vector2(-sg * 0.55, -sg * 0.52).rotated(angle) + pos,
	])
	draw_colored_polygon(pts_glow, Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, 0.28 * alpha))

	# Schwarzer Schatten
	var so := s * 1.25
	var pts_shadow := PackedVector2Array([
		Vector2(so, 0.0).rotated(angle) + pos,
		Vector2(-so * 0.55, so * 0.52).rotated(angle) + pos,
		Vector2(-so * 0.55, -so * 0.52).rotated(angle) + pos,
	])
	draw_colored_polygon(pts_shadow, Color(0.0, 0.0, 0.0, 0.72 * alpha))

	# Haupt-Pfeil (hazard red)
	var pts := PackedVector2Array([
		Vector2(s, 0.0).rotated(angle) + pos,
		Vector2(-s * 0.55, s * 0.52).rotated(angle) + pos,
		Vector2(-s * 0.55, -s * 0.52).rotated(angle) + pos,
	])
	draw_colored_polygon(pts, Color(COLOR_INNER.r, COLOR_INNER.g, COLOR_INNER.b, alpha))

	# Inneres Gold-Dreieck als zweite Ebene
	var si := s * 0.42
	var pts_inner := PackedVector2Array([
		Vector2(si, 0.0).rotated(angle) + pos,
		Vector2(-si * 0.55, si * 0.52).rotated(angle) + pos,
		Vector2(-si * 0.55, -si * 0.52).rotated(angle) + pos,
	])
	draw_colored_polygon(pts_inner, Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, 0.65 * alpha))


func _draw_boss_label(pos: Vector2, angle: float, alpha: float) -> void:
	# "BOSS"-Text hinter dem Pfeil (entgegen der Pfeilrichtung, bleibt sichtbar auf Bildschirm)
	var label_offset := Vector2(-ARROW_SIZE * 2.0, 0.0).rotated(angle)
	var text_pos := pos + label_offset + Vector2(-14.0, 6.0)

	# Schatten
	draw_string(
		PIXEL_FONT, text_pos + Vector2(1.0, 2.0), Loc.t("ROOM_BOSS"),
		HORIZONTAL_ALIGNMENT_CENTER, -1, 17,
		Color(0.0, 0.0, 0.0, 0.9 * alpha)
	)
	# Text in Gold
	draw_string(
		PIXEL_FONT, text_pos, Loc.t("ROOM_BOSS"),
		HORIZONTAL_ALIGNMENT_CENTER, -1, 17,
		Color(COLOR_OUTER.r, COLOR_OUTER.g, COLOR_OUTER.b, alpha)
	)

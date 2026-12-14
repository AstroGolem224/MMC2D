## RunMapController — Branching Run-Map Overlay.
## Wird von main.gd dynamisch per add_child() hinzugefuegt.
class_name RunMapController
extends CanvasLayer

signal node_selected(node_id: int)

const _FONT_RES := preload("res://assets/fonts/iceland_regular.ttf")

func _get_room_labels() -> Dictionary:
	if Loc:
		return {
			0: Loc.t("ROOM_COMBAT"),
			1: Loc.t("ROOM_ELITE"),
			2: Loc.t("ROOM_SHOP"),
			3: Loc.t("ROOM_EVENT"),
			4: Loc.t("ROOM_REST"),
			5: Loc.t("ROOM_BOSS"),
		6: Loc.t("ROOM_SECRET"),
		}
	return {0: "KAMPF", 1: "ELITE", 2: "SHOP", 3: "EVENT", 4: "RUHE", 5: "BOSS", 6: "GEHEIM"}

const ROOM_COLORS: Dictionary = {
	0: Color(0.85, 0.35, 0.35),
	1: Color(1.0, 0.55, 0.15),
	2: Color(0.2, 0.85, 0.45),
	3: Color(0.55, 0.35, 0.9),
	4: Color(0.15, 0.75, 0.85),
	5: Color(0.9, 0.78, 0.1),
	6: Color(0.95, 0.85, 0.1),
}

const NODE_W: float = 130.0
const NODE_H: float = 64.0
const STAGE_GAP: float = 180.0
const SLOT_GAP: float = 100.0

var _font: FontFile = null
var _map: RunMapData = null
var _map_drawer: Control = null
var _title_label: Label = null
var _sub_label: Label = null
var _hint_label: Label = null


func _ready() -> void:
	layer = 120
	_font = _FONT_RES
	_map = RunManager.run_map if RunManager else null
	if not _map:
		queue_free()
		return
	_build_ui()
	if Loc:
		Loc.language_changed.connect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	if _title_label:
		_title_label.text = Loc.t("MAP_TITLE")
	if _sub_label:
		_sub_label.text = Loc.t("MAP_SUBTITLE")
	if _hint_label:
		_hint_label.text = Loc.t("MAP_HINT")


func _build_ui() -> void:
	var root := Control.new()
	root.anchor_right = 1.0
	root.anchor_bottom = 1.0
	add_child(root)

	var bg := ColorRect.new()
	bg.color = Color(0.0, 0.0, 0.04, 0.9)
	bg.anchor_right = 1.0
	bg.anchor_bottom = 1.0
	root.add_child(bg)

	_title_label = Label.new()
	_title_label.text = Loc.t("MAP_TITLE") if Loc else "EINSATZ-PLAN"
	_title_label.add_theme_font_override("font", _font)
	_title_label.add_theme_font_size_override("font_size", 52)
	_title_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.95))
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_label.offset_top = 32
	_title_label.offset_bottom = 100
	root.add_child(_title_label)

	_sub_label = Label.new()
	_sub_label.text = Loc.t("MAP_SUBTITLE") if Loc else "Waehle deinen naechsten Einsatzort"
	_sub_label.add_theme_font_override("font", _font)
	_sub_label.add_theme_font_size_override("font_size", 20)
	_sub_label.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5))
	_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_sub_label.offset_top = 98
	_sub_label.offset_bottom = 134
	root.add_child(_sub_label)

	_map_drawer = _build_map_control()
	_map_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_map_drawer.offset_top = 140
	_map_drawer.offset_bottom = -80
	root.add_child(_map_drawer)

	_hint_label = Label.new()
	_hint_label.text = Loc.t("MAP_HINT") if Loc else "Klicke auf einen erreichbaren Raum"
	_hint_label.add_theme_font_override("font", _font)
	_hint_label.add_theme_font_size_override("font_size", 17)
	_hint_label.add_theme_color_override("font_color", Color(0.3, 0.3, 0.38))
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_hint_label.offset_top = -60
	_hint_label.offset_bottom = -18
	root.add_child(_hint_label)


func _build_map_control() -> Control:
	var ctrl := _MapControl.new()
	ctrl.setup(_map, _font, _get_room_labels(), ROOM_COLORS, NODE_W, NODE_H, STAGE_GAP, SLOT_GAP)
	ctrl.node_clicked.connect(_on_node_clicked)
	return ctrl


func _on_node_clicked(node_id: int) -> void:
	var reachable := _map.get_reachable_next()
	if node_id not in reachable:
		return
	node_selected.emit(node_id)
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("ui_accept"):
		_try_select_hovered()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton or event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


func _try_select_hovered() -> void:
	if _map_drawer and _map_drawer is _MapControl:
		var mc := _map_drawer as _MapControl
		if mc._hovering >= 0:
			_on_node_clicked(mc._hovering)


class _MapControl extends Control:
	signal node_clicked(node_id: int)

	var _map: RunMapData = null
	var _font: FontFile = null
	var _labels: Dictionary = {}
	var _colors: Dictionary = {}
	var _nw: float = 130.0
	var _nh: float = 64.0
	var _sg: float = 180.0
	var _slg: float = 100.0
	var _rects: Dictionary = {}
	var _hovering: int = -1

	func setup(map: RunMapData, font: FontFile, labels: Dictionary, colors: Dictionary,
			nw: float, nh: float, sg: float, slg: float) -> void:
		_map = map
		_font = font
		_labels = labels
		_colors = colors
		_nw = nw
		_nh = nh
		_sg = sg
		_slg = slg
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _notification(what: int) -> void:
		if what == NOTIFICATION_RESIZED or what == NOTIFICATION_READY:
			_compute_rects()
			queue_redraw()

	func _compute_rects() -> void:
		if not _map or size == Vector2.ZERO:
			return
		_rects.clear()
		var by_stage: Dictionary = {}
		for nid: int in _map.nodes:
			var n: RunMapData.MapNode = _map.nodes[nid]
			if not by_stage.has(n.stage):
				by_stage[n.stage] = []
			by_stage[n.stage].append(n)
		var total_stages: int = _map.stage_count
		var total_w: float = (total_stages - 1) * _sg + _nw
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		var start_x: float = cx - total_w * 0.5
		for si: int in by_stage:
			var snodes: Array = by_stage[si]
			var sx: float = start_x + si * _sg
			var cnt: int = snodes.size()
			var total_h: float = (cnt - 1) * _slg + _nh
			var start_y: float = cy - total_h * 0.5
			for i in cnt:
				var n: RunMapData.MapNode = snodes[i]
				_rects[n.id] = Rect2(sx, start_y + i * _slg, _nw, _nh)

	func _draw() -> void:
		if not _map:
			return
		var reachable := _map.get_reachable_next()
		var cur := _map.current_node_id
		# Edges
		for nid: int in _map.nodes:
			var n: RunMapData.MapNode = _map.nodes[nid]
			if not _rects.has(nid):
				continue
			var fc: Vector2 = (_rects[nid] as Rect2).get_center()
			for nxt: int in n.next_ids:
				if not _rects.has(nxt):
					continue
				var tc: Vector2 = (_rects[nxt] as Rect2).get_center()
				var ec := Color(0.25, 0.25, 0.32)
				if nxt in reachable:
					ec = Color(0.45, 0.45, 0.6)
				elif n.completed:
					ec = Color(0.3, 0.3, 0.38, 0.5)
				draw_line(fc, tc, ec, 2.0)
		# Nodes
		for nid: int in _map.nodes:
			if not _rects.has(nid):
				continue
			var n: RunMapData.MapNode = _map.nodes[nid]
			var rect: Rect2 = _rects[nid]
			var rc: Color = _colors.get(n.room_type, Color.WHITE)
			var is_cur := nid == cur
			var is_reach := nid in reachable
			var is_hov := nid == _hovering
			var bg_color := Color(0.06, 0.06, 0.1)
			if is_cur:
				bg_color = Color(rc.r * 0.18, rc.g * 0.18, rc.b * 0.18)
			elif n.completed:
				bg_color = Color(0.04, 0.04, 0.07)
			elif is_reach and is_hov:
				bg_color = Color(rc.r * 0.22, rc.g * 0.22, rc.b * 0.22)
			elif is_reach:
				bg_color = Color(rc.r * 0.14, rc.g * 0.14, rc.b * 0.14)
			draw_rect(rect, bg_color)
			var bc := Color(0.18, 0.18, 0.24)
			var bw := 1.5
			if is_cur:
				bc = rc
				bw = 2.5
			elif is_reach:
				bc = Color(rc.r * 0.8, rc.g * 0.8, rc.b * 0.8)
				bw = 2.0
			elif n.completed:
				bc = Color(0.22, 0.22, 0.28, 0.5)
			draw_rect(rect, bc, false, bw)
			var lbl: String = _labels.get(n.room_type, "?")
			var fc := Color(0.4, 0.4, 0.45)
			var fs := 19
			if is_cur:
				fc = rc
				fs = 20
			elif is_reach:
				fc = Color(rc.r * 0.9, rc.g * 0.9, rc.b * 0.9)
			elif n.completed:
				fc = Color(0.3, 0.3, 0.35, 0.5)
				fs = 17
			if _font:
				var ts := _font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
				var tp := Vector2(
					rect.position.x + (rect.size.x - ts.x) * 0.5,
					rect.position.y + (rect.size.y + ts.y) * 0.5 - 4.0
				)
				draw_string(_font, tp, lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, fc)
			if is_cur:
				draw_circle(Vector2(rect.get_center().x, rect.position.y - 10.0), 4.0, rc)

	func _input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			var old := _hovering
			_hovering = _hit(event.position)
			if _hovering != old:
				queue_redraw()
				mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _hovering >= 0 else Control.CURSOR_ARROW
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				var hit := _hit(mb.position)
				if hit >= 0:
					node_clicked.emit(hit)

	func _hit(pos: Vector2) -> int:
		for nid: int in _rects:
			if (_rects[nid] as Rect2).has_point(pos):
				return nid
		return -1

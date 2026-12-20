## WrapMinimap — Player-centered HUD minimap (top-right, below StatsRow) + TAB full-level overlay.
## Adapted from MMC's campaign_minimap.gd for 2D seamless Torus/Tube wrap maps.
class_name WrapMinimap
extends Control

const MAP_INTERVAL: float = 1.0 / 20.0 # 20 Hz HUD redraw cadence (smooth radar, lower draw-cmd churn)
const TEX_WORLD_PER_PX: float = 8.0    # 3072 -> 384 px, 1152 -> 144 px
const HUD_WORLD_SPAN: float = 1920.0   # Visible world width around player in HUD minimap

# HUD panel placement in 2404x1315 canvas_items layout (below StatsRow, above RightCluster)
const HUD_PANEL_WIDTH: float = 314.0
const HUD_PANEL_HEIGHT: float = 318.0
const HUD_RIGHT_MARGIN: float = 22.0
const HUD_TOP_OFFSET: float = 132.0
const RIGHT_CLUSTER_SHIFTED_TOP: float = 492.0
const RIGHT_CLUSTER_SHIFTED_BOTTOM: float = 1140.0

# Tactical palette matching MMC + MMC2D cyber HUD
const COL_BG := Color(0.024, 0.036, 0.058, 0.94)
const COL_VOID := Color("070b12")
const COL_FLOOR := Color("2b3c47")
const COL_GRID := Color("344956")
const COL_SLIP := Color("2d5446")
const COL_LOW_FILL := Color("1a2630")
const COL_LOW_EDGE := Color("4b6476")
const COL_CHASM_EDGE := Color("947542")
const COL_GLASS_FILL := Color("142834")
const COL_GLASS_EDGE := Color("52c8da")
const COL_WALL_FILL := Color("0d141c")
const COL_WALL_EDGE := Color("91abbd")
const COL_BORDER := Color(0.152, 0.898, 1.0, 0.68)
const COL_FULL_DIM := Color(0.010, 0.016, 0.028, 0.955)

const COL_INK := Color(0.015, 0.024, 0.04)
const COL_PLAYER := Color("ffb84f")
const COL_BOSS := Color("f2a544")
const COL_ENEMY := Color("ff3b5c")
const COL_ELITE := Color("ff7b3b")
const COL_ZONE := Color("58dfeb")
const COL_GOLD := Color("ffb84f")
const COL_QUEST := Color("77df82")
const COL_TEXT := Color(0.916, 0.965, 1.0)
const COL_TEXT_DIM := Color(0.62, 0.72, 0.82)

const FONT_HEADER := preload("res://assets/fonts/orbitron_bold.woff2")
const FONT_MONO := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const FONT_TAG := preload("res://assets/fonts/barlowcondensed_extrabold.woff2")

var _player: Node2D = null
var _map_data: WrapMapData = null
var _route_guide: RouteGuide2D = null
var _hud: Node = null
var _map_tex: ImageTexture = null
var _dot_tex: ImageTexture = null

var _hud_frame: PanelContainer = null
var _hud_title_lbl: Label = null
var _hud_q_lbl: Label = null
var _hud_canvas: _MinimapCanvas = null

var _full_layer: CanvasLayer = null
var _full_overlay: _FullMapOverlay = null
var _full_canvas: _FullMapCanvas = null
var _full_open: bool = false
var _redraw_acc: float = 0.0
var _pulse_t: float = 0.0
var _scratch_enemy_pts: PackedVector2Array = PackedVector2Array()
var _scratch_elite_pts: PackedVector2Array = PackedVector2Array()
var _scratch_route_pts: PackedVector2Array = PackedVector2Array()
var _dot_pts: PackedVector2Array = PackedVector2Array()
var _dot_uvs: PackedVector2Array = PackedVector2Array()
var _dot_cols: PackedColorArray = PackedColorArray()
var _dot_idx: PackedInt32Array = PackedInt32Array()
var _dot_vc: int = 0
var _dot_ic: int = 0
var _dot_vcap: int = 0
var _dot_icap: int = 0


func _get_dot_texture() -> ImageTexture:
	if _dot_tex != null:
		return _dot_tex
	const S := 16
	var img := Image.create(S, S, false, Image.FORMAT_RGBA8)
	var c := (float(S) - 1.0) * 0.5
	var r := c - 0.6
	for y in S:
		var dy := float(y) - c
		for x in S:
			var dx := float(x) - c
			var d := sqrt(dx * dx + dy * dy)
			var a := clampf(r + 0.6 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(1.0, 1.0, 1.0, a))
	_dot_tex = ImageTexture.create_from_image(img)
	return _dot_tex


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 5
	add_to_group("wrap_minimap")
	_build_ui()
	if EventBus:
		EventBus.upgrade_choice_offered.connect(_on_modal_opened)
		EventBus.weapon_choice_offered.connect(_on_modal_opened)
	if Loc and Loc.has_signal(&"language_changed"):
		Loc.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	if is_instance_valid(_route_guide) and _route_guide.toggled.is_connected(_on_route_toggled):
		_route_guide.toggled.disconnect(_on_route_toggled)
	if EventBus:
		if EventBus.upgrade_choice_offered.is_connected(_on_modal_opened):
			EventBus.upgrade_choice_offered.disconnect(_on_modal_opened)
		if EventBus.weapon_choice_offered.is_connected(_on_modal_opened):
			EventBus.weapon_choice_offered.disconnect(_on_modal_opened)
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func setup(p_player: Node2D, p_map_data: WrapMapData, p_route_guide: RouteGuide2D, p_hud: Node = null) -> void:
	if is_instance_valid(_route_guide) and _route_guide.toggled.is_connected(_on_route_toggled):
		_route_guide.toggled.disconnect(_on_route_toggled)
	_player = p_player
	_map_data = p_map_data
	_route_guide = p_route_guide
	if is_instance_valid(_route_guide) and not _route_guide.toggled.is_connected(_on_route_toggled):
		_route_guide.toggled.connect(_on_route_toggled)
	_hud = p_hud
	if _map_data != null:
		_map_tex = _build_map_texture(_map_data)
	_reposition_hud_right_cluster()
	_layout_full_canvas()
	_refresh_labels()
	_refresh_q_indicator()
	if is_instance_valid(_hud_canvas):
		_hud_canvas.queue_redraw()


func is_full_open() -> bool:
	return _full_open


func set_full_open(open: bool) -> void:
	if _full_open == open:
		return
	_full_open = open
	if is_instance_valid(_full_layer):
		_full_layer.visible = _full_open
	if is_instance_valid(_full_overlay):
		_full_overlay.visible = _full_open
	if is_instance_valid(_hud_frame):
		_hud_frame.visible = not _full_open
	if _full_open:
		_layout_full_canvas()
		if is_instance_valid(_full_overlay):
			_full_overlay.queue_redraw()
		if is_instance_valid(_full_canvas):
			_full_canvas.queue_redraw()
	elif is_instance_valid(_hud_canvas):
		_hud_canvas.queue_redraw()


func get_hud_rect() -> Rect2:
	if is_instance_valid(_hud_frame) and _hud_frame.visible:
		var r := _hud_frame.get_global_rect()
		if r.size.x > 10.0 and r.size.y > 10.0:
			return r
	var vp := get_viewport_rect().size
	return Rect2(
		vp.x - HUD_RIGHT_MARGIN - HUD_PANEL_WIDTH,
		HUD_TOP_OFFSET,
		HUD_PANEL_WIDTH,
		HUD_PANEL_HEIGHT
	)


func get_map_texture() -> ImageTexture:
	return _map_tex


func _on_modal_opened(_choices: Array = []) -> void:
	if _full_open:
		set_full_open(false)


func _on_language_changed(_lang: String = "") -> void:
	_refresh_labels()
	if _full_open and is_instance_valid(_full_overlay):
		_full_overlay.queue_redraw()


func _refresh_labels() -> void:
	if is_instance_valid(_hud_title_lbl):
		_hud_title_lbl.text = "◢ %s" % Loc.t("HUD_MAP")


func _on_route_toggled(_enabled: bool) -> void:
	_refresh_q_indicator()
	if _full_open:
		if is_instance_valid(_full_overlay):
			_full_overlay.queue_redraw()
		if is_instance_valid(_full_canvas):
			_full_canvas.queue_redraw()
	elif is_instance_valid(_hud_canvas):
		_hud_canvas.queue_redraw()


func _refresh_q_indicator() -> void:
	if not is_instance_valid(_hud_q_lbl):
		return
	var active := is_instance_valid(_route_guide) and _route_guide.is_enabled()
	_hud_q_lbl.text = "[Q ●]" if active else "[Q]"
	_hud_q_lbl.add_theme_color_override("font_color", COL_ZONE if active else COL_TEXT_DIM)


func _input(event: InputEvent) -> void:
	if not _full_open or get_tree().paused or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		set_full_open(false)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused or (OptionsMenu and OptionsMenu.visible) or (GameManager and GameManager.has_blocking_modal()):
		return
	if event.is_action_pressed(&"toggle_map"):
		set_full_open(not _full_open)
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if get_tree().paused or (OptionsMenu and OptionsMenu.visible):
		if _full_open:
			set_full_open(false)
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		_pulse_t = 0.0
	else:
		_pulse_t += delta * 4.5
	_redraw_acc += delta
	if _redraw_acc < MAP_INTERVAL:
		return
	_redraw_acc = 0.0
	if _full_open:
		_layout_full_canvas()
		if is_instance_valid(_full_overlay):
			_full_overlay.queue_redraw()
		if is_instance_valid(_full_canvas):
			_full_canvas.queue_redraw()
	elif is_instance_valid(_hud_canvas):
		_hud_canvas.queue_redraw()


func _reposition_hud_right_cluster() -> void:
	if not is_instance_valid(_hud):
		var huds := get_tree().get_nodes_in_group("mmc_hud")
		if not huds.is_empty():
			_hud = huds[0]
	if not is_instance_valid(_hud):
		return
	var right_cluster := _hud.get_node_or_null("Root/RightCluster") as Control
	if right_cluster:
		right_cluster.offset_left = -(HUD_RIGHT_MARGIN + HUD_PANEL_WIDTH)
		right_cluster.offset_right = -HUD_RIGHT_MARGIN
		right_cluster.offset_top = RIGHT_CLUSTER_SHIFTED_TOP
		right_cluster.offset_bottom = maxf(right_cluster.offset_bottom, RIGHT_CLUSTER_SHIFTED_BOTTOM)


func _build_ui() -> void:
	# 1) Top-right HUD Minimap Frame
	_hud_frame = PanelContainer.new()
	_hud_frame.name = "HudMinimapFrame"
	_hud_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_frame.anchor_left = 1.0
	_hud_frame.anchor_right = 1.0
	_hud_frame.anchor_top = 0.0
	_hud_frame.anchor_bottom = 0.0
	_hud_frame.offset_left = -(HUD_RIGHT_MARGIN + HUD_PANEL_WIDTH)
	_hud_frame.offset_right = -HUD_RIGHT_MARGIN
	_hud_frame.offset_top = HUD_TOP_OFFSET
	_hud_frame.offset_bottom = HUD_TOP_OFFSET + HUD_PANEL_HEIGHT

	var style := StyleBoxFlat.new()
	style.bg_color = COL_BG
	style.border_color = COL_BORDER
	style.set_border_width_all(2)
	style.set_corner_radius_all(3)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 8.0
	_hud_frame.add_theme_stylebox_override("panel", style)
	add_child(_hud_frame)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 5)
	_hud_frame.add_child(vbox)

	var hdr := HBoxContainer.new()
	hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr.add_theme_constant_override("separation", 4)
	vbox.add_child(hdr)

	_hud_title_lbl = Label.new()
	_hud_title_lbl.text = "◢ %s" % Loc.t("HUD_MAP")
	_hud_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_title_lbl.add_theme_font_override("font", FONT_HEADER)
	_hud_title_lbl.add_theme_font_size_override("font_size", 14)
	_hud_title_lbl.add_theme_color_override("font_color", Color(0.152, 0.898, 1.0))
	hdr.add_child(_hud_title_lbl)

	var tab_lbl := Label.new()
	tab_lbl.text = "[TAB] ·"
	tab_lbl.add_theme_font_override("font", FONT_MONO)
	tab_lbl.add_theme_font_size_override("font_size", 12)
	tab_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	hdr.add_child(tab_lbl)

	_hud_q_lbl = Label.new()
	_hud_q_lbl.text = "[Q]"
	_hud_q_lbl.add_theme_font_override("font", FONT_MONO)
	_hud_q_lbl.add_theme_font_size_override("font_size", 12)
	_hud_q_lbl.add_theme_color_override("font_color", COL_TEXT_DIM)
	hdr.add_child(_hud_q_lbl)

	var map_border := PanelContainer.new()
	map_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	map_border.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_border.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var inner_style := StyleBoxFlat.new()
	inner_style.bg_color = COL_VOID
	inner_style.border_color = Color(0.32, 0.50, 0.62, 0.55)
	inner_style.set_border_width_all(1)
	map_border.add_theme_stylebox_override("panel", inner_style)
	vbox.add_child(map_border)

	_hud_canvas = _MinimapCanvas.new(self)
	_hud_canvas.name = "HudMinimapCanvas"
	_hud_canvas.clip_contents = true
	_hud_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hud_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	map_border.add_child(_hud_canvas)

	# 2) TAB Full-Level Overlay (on its own CanvasLayer 12 so it sits cleanly above MMCHud layer 10)
	_full_layer = CanvasLayer.new()
	_full_layer.name = "FullMapLayer"
	_full_layer.layer = 12
	_full_layer.visible = false
	add_child(_full_layer)

	_full_overlay = _FullMapOverlay.new(self)
	_full_overlay.name = "FullMapOverlay"
	_full_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_full_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_overlay.visible = false
	_full_layer.add_child(_full_overlay)

	_full_canvas = _FullMapCanvas.new(self)
	_full_canvas.name = "FullMapCanvas"
	_full_canvas.clip_contents = true
	_full_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full_overlay.add_child(_full_canvas)


func _compute_full_map_rect() -> Rect2:
	var vp := get_viewport_rect().size
	if vp.x <= 1.0 or vp.y <= 1.0:
		vp = Vector2(2404.0, 1315.0)
	var w := _map_data.width if _map_data != null else 3072.0
	var h := _map_data.height if _map_data != null else 3072.0
	var avail := Vector2(vp.x * 0.78, vp.y * 0.72)
	var scale_k := minf(avail.x / maxf(1.0, w), avail.y / maxf(1.0, h))
	var map_sz := Vector2(w * scale_k, h * scale_k)
	var pos := (vp - map_sz) * 0.5 + Vector2(0.0, 8.0)
	return Rect2(pos, map_sz)


func _layout_full_canvas() -> void:
	if not is_instance_valid(_full_canvas):
		return
	var r := _compute_full_map_rect()
	_full_canvas.position = r.position
	_full_canvas.size = r.size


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


## Pre-renders a crisp static minimap texture once per biome using C++ fill_rect operations.
static func _build_map_texture(data: WrapMapData) -> ImageTexture:
	var iw := maxi(32, int(roundf(data.width / TEX_WORLD_PER_PX)))
	var ih := maxi(32, int(roundf(data.height / TEX_WORLD_PER_PX)))
	var sx := float(iw) / maxf(1.0, data.width)
	var sy := float(ih) / maxf(1.0, data.height)

	var img := Image.create(iw, ih, false, Image.FORMAT_RGBA8)
	img.fill(COL_FLOOR)

	# Subtle 256 px world grid lines for immediate movement feedback
	var grid_px := maxi(8, int(roundf(256.0 * sx)))
	for gx in range(0, iw, grid_px):
		img.fill_rect(Rect2i(gx, 0, 1, ih), COL_GRID)
	for gy in range(0, ih, grid_px):
		img.fill_rect(Rect2i(0, gy, iw, 1), COL_GRID)

	# Slippery spills (Kantine)
	for r in data.slippery_rects:
		_fill_rect_clamped(img, _to_img_rect(r, sx, sy), COL_SLIP)

	# Low props & Cloud void chasms
	for i in data.low_prop_rects.size():
		var r := data.low_prop_rects[i]
		var kind := data.low_prop_kinds[i] if i < data.low_prop_kinds.size() else "prop"
		var ir := _to_img_rect(r, sx, sy)
		if kind == "void_chasm":
			_fill_outlined_rect(img, ir, COL_VOID, COL_CHASM_EDGE, 1)
		else:
			_fill_outlined_rect(img, ir, COL_LOW_FILL, COL_LOW_EDGE, 1)

	# Solid & glass walls on top so corridors & doorways read sharply
	for i in data.wall_rects.size():
		var r := data.wall_rects[i]
		var kind := data.wall_kinds[i] if i < data.wall_kinds.size() else "solid"
		var ir := _to_img_rect(r, sx, sy)
		if kind == "glass":
			_fill_outlined_rect(img, ir, COL_GLASS_FILL, COL_GLASS_EDGE, 1)
		else:
			_fill_outlined_rect(img, ir, COL_WALL_FILL, COL_WALL_EDGE, 2)

	return ImageTexture.create_from_image(img)


static func _to_img_rect(r: Rect2, sx: float, sy: float) -> Rect2i:
	var x0 := int(floorf(r.position.x * sx))
	var y0 := int(floorf(r.position.y * sy))
	var x1 := int(ceilf(r.end.x * sx))
	var y1 := int(ceilf(r.end.y * sy))
	return Rect2i(x0, y0, maxi(1, x1 - x0), maxi(1, y1 - y0))


static func _fill_rect_clamped(img: Image, r: Rect2i, col: Color) -> void:
	var bounds := Rect2i(0, 0, img.get_width(), img.get_height())
	var clipped := r.intersection(bounds)
	if clipped.size.x > 0 and clipped.size.y > 0:
		img.fill_rect(clipped, col)


static func _fill_outlined_rect(img: Image, r: Rect2i, fill_col: Color, edge_col: Color, border_px: int) -> void:
	_fill_rect_clamped(img, r, edge_col)
	if r.size.x > border_px * 2 and r.size.y > border_px * 2:
		var inner := Rect2i(
			r.position.x + border_px,
			r.position.y + border_px,
			r.size.x - border_px * 2,
			r.size.y - border_px * 2
		)
		_fill_rect_clamped(img, inner, fill_col)


## Shared map-layer renderer used by both the HUD minimap and the TAB full-level canvas.
func _draw_map_contents(canvas: Control, is_full: bool) -> void:
	var sz := canvas.size
	if sz.x <= 1.0 or sz.y <= 1.0:
		return
	canvas.draw_rect(Rect2(Vector2.ZERO, sz), COL_VOID)
	if _map_data == null or _map_tex == null:
		return

	var player := _followed_player()
	var raw_ppos := player.global_position if is_instance_valid(player) else _map_data.player_spawn
	var w := _map_data.width
	var h := _map_data.height
	var hw := w * 0.5
	var hh := h * 0.5
	var wrap_y := _map_data.wrap_y
	var scale_k: float
	var view_center_world: Vector2

	if is_full:
		scale_k = minf(sz.x / maxf(1.0, w), sz.y / maxf(1.0, h))
		if wrap_y:
			view_center_world = raw_ppos
		else:
			view_center_world = Vector2(raw_ppos.x, h * 0.5)
	else:
		scale_k = minf(sz.x, sz.y) / HUD_WORLD_SPAN
		view_center_world = raw_ppos

	var center := sz * 0.5
	var wrapped_view := _map_data.wrap_point(view_center_world)
	var tile_sz := Vector2(w * scale_k, h * scale_k)
	var canvas_rect := Rect2(Vector2.ZERO, sz)

	# 1) Periodic map tiles (3x3 for Torus, 3x1 for Tube) — skip off-canvas tiles
	var ty_min := -1 if wrap_y else 0
	var ty_max := 2 if wrap_y else 1
	for ty in range(ty_min, ty_max):
		for tx in range(-1, 2):
			var origin_world := Vector2(float(tx) * w, float(ty) * h)
			var rect_pos := center + (origin_world - wrapped_view) * scale_k
			var tile_rect := Rect2(rect_pos, tile_sz)
			if tile_rect.intersects(canvas_rect):
				canvas.draw_texture_rect(_map_tex, tile_rect, false)

	# 2) Active Q-routes (drawn in periodic offsets so wrapping routes never clip awkwardly)
	if is_instance_valid(_route_guide) and not _route_guide.routes.is_empty():
		var line_ink := 6.5 if is_full else 4.8
		var line_col := 3.4 if is_full else 2.4
		for route in _route_guide.routes:
			var pts: PackedVector2Array = route["points"]
			var pcount := pts.size()
			if pcount < 2:
				continue
			var rcol: Color = route["color"]
			if _scratch_route_pts.size() != pcount:
				_scratch_route_pts.resize(pcount)
			for ty in range(ty_min, ty_max):
				for tx in range(-1, 2):
					var shift := Vector2(float(tx) * w, float(ty) * h)
					var any_near := false
					for i in pcount:
						var rel := (pts[i] - view_center_world) + shift
						var up := center + rel * scale_k
						_scratch_route_pts[i] = up
						if up.x >= -24.0 and up.x <= sz.x + 24.0 and up.y >= -24.0 and up.y <= sz.y + 24.0:
							any_near = true
					if any_near:
						canvas.draw_polyline(_scratch_route_pts, COL_INK, line_ink, true)
						canvas.draw_polyline(_scratch_route_pts, rcol, line_col, true)

	# 3) Enemies — batched via single shared circle texture (2 draw calls instead of 180+ draw_circle calls!)
	var tree := get_tree()
	var has_bosses := tree.get_node_count_in_group(&"boss") > 0
	var bosses: Array = tree.get_nodes_in_group(&"boss") if has_bosses else []

	var enemy_r := 4.0 if is_full else 2.7
	var elite_r := 6.0 if is_full else 4.2
	var enemies: Array = EnemyQueryCache.get_enemy_nodes_2d() if EnemyQueryCache else tree.get_nodes_in_group(&"enemy")

	_scratch_enemy_pts.clear()
	_scratch_elite_pts.clear()
	var vcx := view_center_world.x
	var vcy := view_center_world.y
	var cx := center.x
	var cy := center.y
	var max_x := sz.x + 12.0
	var max_y := sz.y + 12.0

	for e in enemies:
		if not is_instance_valid(e) or not (e is Node2D) or e.is_queued_for_deletion():
			continue
		if has_bosses and e.is_in_group(&"boss"):
			continue
		var en := e as Node2D
		var ep := en.global_position
		var dx := ep.x - vcx
		if dx > hw:
			dx -= w
			if dx > hw or dx < -hw:
				dx = fposmod(ep.x - vcx + hw, w) - hw
		elif dx < -hw:
			dx += w
			if dx > hw or dx < -hw:
				dx = fposmod(ep.x - vcx + hw, w) - hw
		var dy := ep.y - vcy
		if wrap_y:
			if dy > hh:
				dy -= h
				if dy > hh or dy < -hh:
					dy = fposmod(ep.y - vcy + hh, h) - hh
			elif dy < -hh:
				dy += h
				if dy > hh or dy < -hh:
					dy = fposmod(ep.y - vcy + hh, h) - hh
		var px := cx + dx * scale_k
		var py := cy + dy * scale_k
		if px < -12.0 or px > max_x or py < -12.0 or py > max_y:
			continue
		if en.get_meta("map_quest_elite", false):
			_scratch_elite_pts.append(Vector2(px, py))
		else:
			_scratch_enemy_pts.append(Vector2(px, py))

	var dot_tex := _get_dot_texture()
	_dot_vc = 0
	_dot_ic = 0

	if not _scratch_enemy_pts.is_empty():
		var r_out := enemy_r + 1.0
		var r_in := enemy_r
		_ensure_dot_cap(_scratch_enemy_pts.size() * 8, _scratch_enemy_pts.size() * 12)
		# Pass 1: all ink outlines in one batch
		for pt in _scratch_enemy_pts:
			_push_dot(pt, r_out, COL_INK)
		# Pass 2: all red enemy cores in one batch
		for pt in _scratch_enemy_pts:
			_push_dot(pt, r_in, COL_ENEMY)

	if not _scratch_elite_pts.is_empty():
		var er_out := elite_r + 1.8
		var er_in := elite_r
		var er_core := elite_r * 0.45
		_ensure_dot_cap(_scratch_elite_pts.size() * 12, _scratch_elite_pts.size() * 18)
		for pt in _scratch_elite_pts:
			_push_dot(pt, er_out, COL_INK)
		for pt in _scratch_elite_pts:
			_push_dot(pt, er_in, COL_ELITE)
		for pt in _scratch_elite_pts:
			_push_dot(pt, er_core, COL_GOLD)

	# 4) Active MapQuest POIs
	var pulse := 0.5 + 0.5 * sin(_pulse_t)
	if tree.get_node_count_in_group(&"quest_poi") > 0:
		for poi in tree.get_nodes_in_group(&"quest_poi"):
			if not is_instance_valid(poi) or not (poi is Node2D) or poi.is_queued_for_deletion():
				continue
			var p2 := poi as Node2D
			var pt := _world_to_canvas(p2.global_position, view_center_world, center, scale_k)
			var qcol := _poi_color(p2)
			var ring_r := (14.0 if is_full else 9.5) + pulse * (4.0 if is_full else 2.5)
			var dot_r := 7.0 if is_full else 4.8
			canvas.draw_arc(pt, ring_r, 0.0, TAU, 20, Color(qcol.r, qcol.g, qcol.b, 0.65), 2.0, true)
			_ensure_dot_cap(8, 12)
			_push_dot(pt, dot_r + 2.2, COL_INK)
			_push_dot(pt, dot_r, qcol)
			if is_full:
				_draw_mini_tag(canvas, _poi_tag_text(p2), pt - Vector2(0.0, 22.0), qcol)

	# 5) Bosses
	for b in bosses:
		if not is_instance_valid(b) or not (b is Node2D) or b.is_queued_for_deletion():
			continue
		var b2 := b as Node2D
		var pt := _world_to_canvas(b2.global_position, view_center_world, center, scale_k)
		var b_r := 8.5 if is_full else 5.8
		canvas.draw_arc(pt, b_r + 4.5 + pulse * 2.5, 0.0, TAU, 20, Color(COL_BOSS.r, COL_BOSS.g, COL_BOSS.b, 0.72), 2.2, true)
		_ensure_dot_cap(12, 18)
		_push_dot(pt, b_r + 2.4, COL_INK)
		_push_dot(pt, b_r, COL_BOSS)
		_push_dot(pt, b_r * 0.42, Color(1.0, 0.94, 0.78))
		if is_full:
			_draw_mini_tag(canvas, Loc.t("ROOM_BOSS"), pt - Vector2(0.0, 24.0), COL_BOSS)

	# Flush all enemy, elite, POI, and boss dots in ONE single textured draw call!
	if _dot_ic > 0:
		RenderingServer.canvas_item_add_triangle_array(
			canvas.get_canvas_item(),
			_dot_idx.slice(0, _dot_ic),
			_dot_pts.slice(0, _dot_vc),
			_dot_cols.slice(0, _dot_vc),
			_dot_uvs.slice(0, _dot_vc),
			PackedInt32Array(),
			PackedFloat32Array(),
			dot_tex.get_rid()
		)

	# 6) Player crosshair mark (always centered in HUD & Torus full map; X-centered in Tube full map)
	var player_pt := _world_to_canvas(raw_ppos, view_center_world, center, scale_k)
	_draw_player_crosshair(canvas, player_pt, is_full)


func _ensure_dot_cap(add_v: int, add_i: int) -> void:
	if _dot_vc + add_v > _dot_vcap:
		_dot_vcap = maxi(_dot_vcap * 2, maxi(256, _dot_vc + add_v))
		_dot_pts.resize(_dot_vcap)
		_dot_uvs.resize(_dot_vcap)
		_dot_cols.resize(_dot_vcap)
	if _dot_ic + add_i > _dot_icap:
		_dot_icap = maxi(_dot_icap * 2, maxi(384, _dot_ic + add_i))
		_dot_idx.resize(_dot_icap)


func _push_dot(pt: Vector2, r: float, col: Color) -> void:
	var v0 := _dot_vc
	var x0 := pt.x - r
	var y0 := pt.y - r
	var x1 := pt.x + r
	var y1 := pt.y + r
	_dot_pts[v0] = Vector2(x0, y0)
	_dot_pts[v0 + 1] = Vector2(x1, y0)
	_dot_pts[v0 + 2] = Vector2(x1, y1)
	_dot_pts[v0 + 3] = Vector2(x0, y1)
	_dot_uvs[v0] = Vector2(0.0, 0.0)
	_dot_uvs[v0 + 1] = Vector2(1.0, 0.0)
	_dot_uvs[v0 + 2] = Vector2(1.0, 1.0)
	_dot_uvs[v0 + 3] = Vector2(0.0, 1.0)
	_dot_cols[v0] = col
	_dot_cols[v0 + 1] = col
	_dot_cols[v0 + 2] = col
	_dot_cols[v0 + 3] = col
	_dot_vc = v0 + 4
	var i0 := _dot_ic
	_dot_idx[i0] = v0
	_dot_idx[i0 + 1] = v0 + 1
	_dot_idx[i0 + 2] = v0 + 2
	_dot_idx[i0 + 3] = v0
	_dot_idx[i0 + 4] = v0 + 2
	_dot_idx[i0 + 5] = v0 + 3
	_dot_ic = i0 + 6


func _world_to_canvas(world_pos: Vector2, view_center_world: Vector2, canvas_center: Vector2, scale_k: float) -> Vector2:
	var delta := _map_data.shortest_delta(view_center_world, world_pos)
	return canvas_center + delta * scale_k


func _poi_type(poi: Node2D) -> int:
	if "quest_type" in poi:
		return int(poi.get("quest_type"))
	if poi is ChestPoi:
		return QuestPoi.Type.CHEST
	if poi is EliteTriggerPoi:
		return QuestPoi.Type.ELITE_TRIGGER
	if poi is OverclockShrinePoi:
		return QuestPoi.Type.OVERCLOCK_SHRINE
	return QuestPoi.Type.ZONE_CAPTURE


func _poi_color(poi: Node2D) -> Color:
	var t := _poi_type(poi)
	if t == QuestPoi.Type.ZONE_CAPTURE:
		if poi.get("is_golden") == true:
			return COL_GOLD
		return COL_ZONE
	if t == QuestPoi.Type.OVERCLOCK_SHRINE:
		return Color("e058ff")
	return COL_QUEST


func _poi_tag_text(poi: Node2D) -> String:
	var t := _poi_type(poi)
	match t:
		QuestPoi.Type.ZONE_CAPTURE:
			return Loc.t("QUEST_TAG_ZONE")
		QuestPoi.Type.CHEST:
			return Loc.t("QUEST_TAG_CHEST")
		QuestPoi.Type.ELITE_TRIGGER:
			return Loc.t("ROOM_ELITE")
		QuestPoi.Type.OVERCLOCK_SHRINE:
			return Loc.t("QUEST_TAG_SHRINE")
	return Loc.t("HUD_MAP_QUEST")


func _draw_player_crosshair(canvas: Control, pt: Vector2, is_full: bool) -> void:
	var dot_r := 5.5 if is_full else 4.0
	var tick_in := 8.0 if is_full else 5.5
	var tick_len := 7.0 if is_full else 5.0
	var w_ink := 4.4 if is_full else 3.6
	var w_fg := 2.2 if is_full else 1.8
	var h_ink := w_ink * 0.5
	var h_fg := w_fg * 0.5
	var x := pt.x
	var y := pt.y

	# All 8 axis-aligned rects batch into ONE draw call (replaces 8 draw_line calls).
	canvas.draw_rect(Rect2(x + tick_in, y - h_ink, tick_len, w_ink), COL_INK)
	canvas.draw_rect(Rect2(x - tick_in - tick_len, y - h_ink, tick_len, w_ink), COL_INK)
	canvas.draw_rect(Rect2(x - h_ink, y + tick_in, w_ink, tick_len), COL_INK)
	canvas.draw_rect(Rect2(x - h_ink, y - tick_in - tick_len, w_ink, tick_len), COL_INK)
	canvas.draw_rect(Rect2(x + tick_in, y - h_fg, tick_len, w_fg), COL_PLAYER)
	canvas.draw_rect(Rect2(x - tick_in - tick_len, y - h_fg, tick_len, w_fg), COL_PLAYER)
	canvas.draw_rect(Rect2(x - h_fg, y + tick_in, w_fg, tick_len), COL_PLAYER)
	canvas.draw_rect(Rect2(x - h_fg, y - tick_in - tick_len, w_fg, tick_len), COL_PLAYER)

	# All 3 layered dots batch into ONE textured draw call using shared AA circle texture.
	var dot_tex := _get_dot_texture()
	var r0 := dot_r + 2.0
	var r2 := dot_r * 0.42
	canvas.draw_texture_rect(dot_tex, Rect2(x - r0, y - r0, r0 * 2.0, r0 * 2.0), false, COL_INK)
	canvas.draw_texture_rect(dot_tex, Rect2(x - dot_r, y - dot_r, dot_r * 2.0, dot_r * 2.0), false, COL_PLAYER)
	canvas.draw_texture_rect(dot_tex, Rect2(x - r2, y - r2, r2 * 2.0, r2 * 2.0), false, Color(1.0, 0.97, 0.85))


func _draw_mini_tag(canvas: Control, text: String, center: Vector2, color: Color) -> void:
	var sz := FONT_TAG.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	var rect := Rect2(center - sz * 0.5 - Vector2(7.0, 3.0), sz + Vector2(14.0, 6.0))
	canvas.draw_rect(rect, Color(COL_INK.r, COL_INK.g, COL_INK.b, 0.96))
	canvas.draw_rect(rect, Color(color.r, color.g, color.b, 0.82), false, 1.5)
	var baseline := rect.position.y + (rect.size.y - sz.y) * 0.5 + FONT_TAG.get_ascent(16)
	canvas.draw_string(FONT_TAG, Vector2(rect.position.x + 7.0, baseline), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)


func _draw_full_chrome(overlay: Control) -> void:
	var vp := overlay.size
	overlay.draw_rect(Rect2(Vector2.ZERO, vp), COL_FULL_DIM)
	var mr := _compute_full_map_rect()

	# Crisp outer panel frame around the 1-period map
	var frame := mr.grow(8.0)
	overlay.draw_rect(frame, COL_BG)
	overlay.draw_rect(frame, COL_BORDER, false, 2.5)

	# Title pill above the full map
	var biome_label := _map_data.display_name.to_upper() if _map_data != null else ""
	var title := "%s  //  %s" % [Loc.t("HUD_MAP"), biome_label] if not biome_label.is_empty() else Loc.t("HUD_MAP")
	var t_size := FONT_HEADER.get_string_size(title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24)
	var header_rect := Rect2(
		(vp.x - t_size.x) * 0.5 - 22.0,
		frame.position.y - t_size.y - 24.0,
		t_size.x + 44.0,
		t_size.y + 14.0
	)
	overlay.draw_rect(header_rect, Color(0.014, 0.022, 0.036, 0.96))
	overlay.draw_rect(header_rect, Color(0.152, 0.898, 1.0, 0.55), false, 1.5)
	var tx := (vp.x - t_size.x) * 0.5
	var ty := header_rect.position.y + (header_rect.size.y - t_size.y) * 0.5 + FONT_HEADER.get_ascent(24)
	overlay.draw_string(FONT_HEADER, Vector2(tx, ty), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, Color(0.152, 0.898, 1.0))

	# Compact legend + control hint inside a high-contrast dark footer plate
	var items := [
		{"col": COL_PLAYER, "label": Loc.t("HUD_MAP_YOU")},
		{"col": COL_ZONE, "label": Loc.t("HUD_MAP_QUEST")},
		{"col": COL_BOSS, "label": Loc.t("ROOM_BOSS")},
		{"col": COL_ENEMY, "label": Loc.t("HUD_MAP_ENEMY")},
	]
	var total_w := 0.0
	for item in items:
		var lw := FONT_MONO.get_string_size(item["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		total_w += 18.0 + lw + 28.0
	total_w -= 28.0
	var hint := Loc.t("HUD_MAP_HINT")
	var h_size := FONT_MONO.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17)
	var plate_w := maxf(total_w, h_size.x) + 56.0
	var footer_rect := Rect2((vp.x - plate_w) * 0.5, frame.end.y + 12.0, plate_w, 76.0)
	overlay.draw_rect(footer_rect, Color(0.014, 0.022, 0.036, 0.96))
	overlay.draw_rect(footer_rect, Color(0.152, 0.898, 1.0, 0.42), false, 1.5)

	var legend_y := footer_rect.position.y + 30.0
	var lx := (vp.x - total_w) * 0.5
	for item in items:
		var col: Color = item["col"]
		var lbl: String = item["label"]
		overlay.draw_circle(Vector2(lx + 6.0, legend_y - 5.0), 7.0, COL_INK)
		overlay.draw_circle(Vector2(lx + 6.0, legend_y - 5.0), 5.0, col)
		overlay.draw_string(FONT_MONO, Vector2(lx + 18.0, legend_y), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, COL_TEXT)
		lx += 18.0 + FONT_MONO.get_string_size(lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 28.0

	var hx := (vp.x - h_size.x) * 0.5
	var hy := footer_rect.position.y + 60.0
	overlay.draw_string(FONT_MONO, Vector2(hx, hy), hint, HORIZONTAL_ALIGNMENT_LEFT, -1, 17, COL_TEXT_DIM)


class _MinimapCanvas extends Control:
	var _owner_map: WrapMinimap
	func _init(owner_map: WrapMinimap) -> void:
		_owner_map = owner_map
	func _draw() -> void:
		if is_instance_valid(_owner_map):
			_owner_map._draw_map_contents(self, false)


class _FullMapOverlay extends Control:
	var _owner_map: WrapMinimap
	func _init(owner_map: WrapMinimap) -> void:
		_owner_map = owner_map
	func _draw() -> void:
		if is_instance_valid(_owner_map):
			_owner_map._draw_full_chrome(self)


class _FullMapCanvas extends Control:
	var _owner_map: WrapMinimap
	func _init(owner_map: WrapMinimap) -> void:
		_owner_map = owner_map
	func _draw() -> void:
		if is_instance_valid(_owner_map):
			_owner_map._draw_map_contents(self, true)

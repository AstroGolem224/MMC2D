class_name BiomeSelectController
extends Control
## Biome-Auswahl — Carousel + Beschreibungs-Panel (wie Character Select v2).

## Fonts & Shader an das Cyber-Terminal-Design angeglichen (wie MMCOptions).
## SWARM-UX-13: Rollen-Fonts aus assets/fonts (Display=Orbitron, Mono=JetBrains).
const ORBITRON        := preload("res://assets/fonts/orbitron_bold.woff2")
const RAJDHANI        := preload("res://assets/fonts/jetbrainsmono_regular.woff2")  # Ex-Rajdhani → Mono-Rolle
const MONO            := preload("res://assets/fonts/jetbrainsmono_regular.woff2")  ## ELEG-11: JETBRAINS alias removed — MONO is the single canonical name
const CRT_SHADER      := preload("res://assets/shaders/crt_overlay.gdshader")
const SCANLINE_SHADER := preload("res://assets/shaders/card_scanlines.gdshader")
const BTN_MAGENTA      := preload("res://assets/ui/btn_main_cyan.png")
const BTN_MAGENTA_GLOW := preload("res://assets/ui/btn_main_cyan_glow.png")
const _BIOME_BG_SHEET  := preload("res://assets/ui/biome_select_loop_3x3.png")

const _IMG_BUERO      := preload("res://assets/ui/levels/01_das_buero_endless_arena.png")
const _IMG_SERVER     := preload("res://assets/ui/levels/02_serverraum_schlauch.png")
const _IMG_CEO        := preload("res://assets/ui/levels/03_ceo_penthouse_endless_arena.png")
const _IMG_RECYCLING  := preload("res://assets/ui/levels/04_recycling_endless_arena.png")
const _IMG_KANTINE    := preload("res://assets/ui/levels/05_kantine_schlauch.png")
const _IMG_FLESHTEK         := preload("res://assets/ui/levels/06_fleshtek_lab2_endless_arena.png")
const _IMG_FLESHTEK_OUTPOST := preload("res://assets/ui/levels/07_fleshtek_lab1_endless_arena.png")
const _IMG_GYM              := preload("res://assets/ui/levels/08_gym_endless_arena.png")
const _IMG_CLOUD            := preload("res://assets/ui/levels/09_cloud_endless_arena.png")

const BIOME_DATA: Array[Dictionary] = [
	{
		"name_key":     "BIOME_1_NAME",
		"subtitle_key": "BIOME_1_SUBTITLE",
		"desc_key":     "BIOME_1_DESC",
		"number":       "01",
		"difficulty":   1,
		"duration":     "5 min",
		"enemy_count":  11,
		"accent":  Color(0.25, 0.55, 1.0),
		"bg":      Color(0.07, 0.09, 0.16),
		"scene":   "res://scenes/arenas/arena_main.tscn",
		"image":   _IMG_BUERO,
	},
	{
		"name_key":     "BIOME_2_NAME",
		"subtitle_key": "BIOME_2_SUBTITLE",
		"desc_key":     "BIOME_2_DESC",
		"number":       "02",
		"difficulty":   2,
		"duration":     "4 min",
		"enemy_count":  11,
		"accent":  Color(0.1, 0.9, 0.45),
		"bg":      Color(0.06, 0.13, 0.09),
		"scene":   "res://scenes/arenas/main_server_room.tscn",
		"image":   _IMG_SERVER,
	},
	{
		"name_key":     "BIOME_3_NAME",
		"subtitle_key": "BIOME_3_SUBTITLE",
		"desc_key":     "BIOME_3_DESC",
		"number":       "03",
		"difficulty":   3,
		"duration":     "9 min",
		"enemy_count":  26,
		"accent":  Color(1.0, 0.78, 0.1),
		"bg":      Color(0.14, 0.10, 0.04),
		"scene":   "res://scenes/arenas/main_ceo_arena.tscn",
		"image":   _IMG_CEO,
	},
	{
		"name_key":     "BIOME_5_NAME",
		"subtitle_key": "BIOME_5_SUBTITLE",
		"desc_key":     "BIOME_5_DESC",
		"number":       "04",
		"difficulty":   4,
		"duration":     "5 min",
		"enemy_count":  23,
		"accent":  Color(0.65, 0.88, 0.25),
		"bg":      Color(0.08, 0.12, 0.05),
		"scene":   "res://scenes/arenas/main_kantine.tscn",
		"image":   _IMG_KANTINE,
	},
	{
		"name_key":     "BIOME_4_NAME",
		"subtitle_key": "BIOME_4_SUBTITLE",
		"desc_key":     "BIOME_4_DESC",
		"number":       "05",
		"difficulty":   3,
		"duration":     "5 min",
		"enemy_count":  6,
		"accent":  Color(0.1, 0.9, 0.45),
		"bg":      Color(0.06, 0.13, 0.09),
		"scene":   "res://scenes/arenas/main_recycling.tscn",
		"image":   _IMG_RECYCLING,
	},
	{
		"name_key":     "BIOME_10_NAME",
		"subtitle_key": "BIOME_10_SUBTITLE",
		"desc_key":     "BIOME_10_DESC",
		"number":       "06",
		"difficulty":   3,
		"duration":     "5 min",
		"enemy_count":  6,
		"accent":  Color(0.82, 0.40, 0.10),
		"bg":      Color(0.12, 0.08, 0.04),
		"scene":   "res://scenes/arenas/main_fleshtek.tscn",
		"image":   _IMG_FLESHTEK_OUTPOST,
	},
	{
		"name_key":     "BIOME_6_NAME",
		"subtitle_key": "BIOME_6_SUBTITLE",
		"desc_key":     "BIOME_6_DESC",
		"number":       "07",
		"difficulty":   4,
		"duration":     "7 min",
		"enemy_count":  8,
		"accent":  Color(0.1, 0.9, 0.45),
		"bg":      Color(0.04, 0.10, 0.06),
		"scene":   "res://scenes/arenas/main_fleshtek_outpost.tscn",
		"image":   _IMG_FLESHTEK,
	},
	{
		"name_key":     "BIOME_8_NAME",
		"subtitle_key": "BIOME_8_SUBTITLE",
		"desc_key":     "BIOME_8_DESC",
		"number":       "08",
		"difficulty":   4,
		"duration":     "6 min",
		"enemy_count":  20,
		"accent":  Color(1.0, 0.55, 0.1),
		"bg":      Color(0.10, 0.07, 0.03),
		"scene":   "res://scenes/arenas/main_gym.tscn",
		"image":   _IMG_GYM,
	},
	{
		"name_key":     "BIOME_9_NAME",
		"subtitle_key": "BIOME_9_SUBTITLE",
		"desc_key":     "BIOME_9_DESC",
		"number":       "09",
		"difficulty":   5,
		"duration":     "5 min",
		"enemy_count":  4,
		"accent":  Color(0.0, 0.85, 1.0),
		"bg":      Color(0.02, 0.04, 0.10),
		"scene":   "res://scenes/arenas/main_cloud.tscn",
		"image":   _IMG_CLOUD,
	},
]

## Cyber-Terminal-Palette — zentral definiert in scripts/ui/cyber_theme.gd
const BG_VOID          := CyberTheme.BG_VOID
const BG_SURFACE       := CyberTheme.BG_SURFACE
const ACCENT_CYAN      := CyberTheme.ACCENT_CYAN
const ACCENT_CYAN_L    := CyberTheme.ACCENT_CYAN_L
const ACCENT_MAGENTA   := CyberTheme.ACCENT_MAGENTA
const ACCENT_MAGENTA_L := CyberTheme.ACCENT_MAGENTA_L
const ACCENT_GREEN     := CyberTheme.ACCENT_GREEN
const ACCENT_RED       := CyberTheme.ACCENT_RED
const TEXT_INK         := CyberTheme.TEXT_INK
const TEXT_DIM         := CyberTheme.TEXT_DIM
const TEXT_FAINT       := CyberTheme.TEXT_FAINT

var _ui_root: Control = null
var _idx: int = 0

# Carousel slot refs (3 slots: prev / active / next)
var _slot_cards:     Array = []
var _slot_num_lbls:  Array = []
var _slot_name_lbls: Array = []
var _slot_img_rects: Array = []

# Description panel refs
var _lbl_name:     Label = null
var _lbl_subtitle: Label = null
var _lbl_desc:     Label = null
var _lbl_duration: Label = null
var _lbl_enemies:  Label = null
var _diff_bars:    Array = []
var _lbl_lock:     Label = null
var _start_btn:    Button = null


func _is_biome_locked(index: int) -> bool:
	if not MetaProgression:
		return index > 0
	return index > MetaProgression.max_unlocked_biome


func _ready() -> void:
	anchor_right  = 1.0
	anchor_bottom = 1.0
	# Default to the most recently unlocked biome
	if MetaProgression:
		_idx = clampi(MetaProgression.max_unlocked_biome, 0, BIOME_DATA.size() - 1)
	_build_ui()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_left") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_A):
		_nav(-1)
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_D):
		_nav(1)
	elif event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
	elif event.is_action_pressed("ui_accept"):
		_on_start_pressed()


func _nav(dir: int) -> void:
	_idx = (_idx + dir + BIOME_DATA.size()) % BIOME_DATA.size()
	_refresh()


# ── Build ──────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	var _lb := ColorRect.new()
	_lb.color = Color.BLACK
	_lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_lb)
	var _arc := AspectRatioContainer.new()
	_arc.ratio = 16.0 / 9.0
	_arc.stretch_mode = AspectRatioContainer.STRETCH_HEIGHT_CONTROLS_WIDTH
	_arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_arc)
	_ui_root = Control.new()
	_arc.add_child(_ui_root)

	var bg := SheetAnimBackground.new()
	bg.sheet = _BIOME_BG_SHEET
	bg.hframes = 3
	bg.vframes = 3
	bg.total_frames = 8          # Ping-Pong-Loop (5 Keyframes vor+zurueck)
	bg.loop_fps = 4.0
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ui_root.add_child(bg)
	var bg_dim := ColorRect.new()
	bg_dim.color = Color(0.0, 0.0, 0.0, 0.35)
	bg_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(bg_dim)

	var title_header := preload("res://scenes/ui/CyberTitleHeader.tscn").instantiate()
	title_header.anchor_left   = 0.0; title_header.anchor_top    = 0.0
	title_header.anchor_right  = 1.0; title_header.anchor_bottom = 0.0
	title_header.offset_left   = 0;   title_header.offset_right  = 0
	title_header.offset_top    = 4;   title_header.offset_bottom = 94
	var _th_lbl := title_header.get_node_or_null("TitleLabel") as Label
	if _th_lbl:
		_th_lbl.text = Loc.t("BIOME_SELECT_TITLE").to_upper()
	_ui_root.add_child(title_header)

	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 12)
	split.anchor_left = 0.0; split.anchor_top    = 0.0
	split.anchor_right = 1.0; split.anchor_bottom = 1.0
	split.offset_left = 24; split.offset_right = -103
	split.offset_top = 100; split.offset_bottom = -84
	_ui_root.add_child(split)

	_build_left_panel(split)
	_build_right_panel(split)

	# Footer: back (links) + start (rechts)
	var footer := HBoxContainer.new()
	footer.anchor_left = 0.0; footer.anchor_top    = 1.0
	footer.anchor_right = 1.0; footer.anchor_bottom = 1.0
	footer.offset_left = 24; footer.offset_right = -24
	footer.offset_top = -80; footer.offset_bottom = -8
	_ui_root.add_child(footer)

	var back_btn := Button.new()
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_btn.custom_minimum_size = Vector2(260, 64)
	back_btn.text = Loc.t("BIOME_SELECT_BACK")
	back_btn.add_theme_font_override("font", ORBITRON)
	back_btn.add_theme_font_size_override("font_size", 22)
	var bsb_n := StyleBoxTexture.new()
	bsb_n.texture = BTN_MAGENTA
	bsb_n.content_margin_left = 47.0; bsb_n.content_margin_right  = 47.0
	bsb_n.content_margin_top  =  7.0; bsb_n.content_margin_bottom =  7.0
	back_btn.add_theme_stylebox_override("normal", bsb_n)
	var bsb_h := StyleBoxTexture.new()
	bsb_h.texture = BTN_MAGENTA_GLOW
	bsb_h.content_margin_left = 47.0; bsb_h.content_margin_right  = 47.0
	bsb_h.content_margin_top  =  7.0; bsb_h.content_margin_bottom =  7.0
	bsb_h.expand_margin_top    = -10.0
	bsb_h.expand_margin_bottom =  10.0
	back_btn.add_theme_stylebox_override("hover",   bsb_h)
	back_btn.add_theme_stylebox_override("pressed", bsb_h)
	back_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	back_btn.add_theme_color_override("font_color",         ACCENT_MAGENTA)
	back_btn.add_theme_color_override("font_hover_color",   Color.WHITE)
	back_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	back_btn.pressed.connect(_on_back_pressed)
	footer.add_child(back_btn)

	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)

	_start_btn = Button.new()
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_start_btn.custom_minimum_size = Vector2(260, 64)
	_start_btn.text = Loc.t("BIOME_SELECT_START")
	_start_btn.add_theme_font_override("font", ORBITRON)
	_start_btn.add_theme_font_size_override("font_size", 20)
	var fsb_n := StyleBoxTexture.new()
	fsb_n.texture = BTN_MAGENTA
	fsb_n.content_margin_left = 47.0; fsb_n.content_margin_right  = 47.0
	fsb_n.content_margin_top  =  7.0; fsb_n.content_margin_bottom =  7.0
	_start_btn.add_theme_stylebox_override("normal", fsb_n)
	var fsb_h := StyleBoxTexture.new()
	fsb_h.texture = BTN_MAGENTA_GLOW
	fsb_h.content_margin_left = 47.0; fsb_h.content_margin_right  = 47.0
	fsb_h.content_margin_top  =  7.0; fsb_h.content_margin_bottom =  7.0
	fsb_h.expand_margin_top    = -10.0
	fsb_h.expand_margin_bottom =  10.0
	_start_btn.add_theme_stylebox_override("hover",   fsb_h)
	_start_btn.add_theme_stylebox_override("pressed", fsb_h)
	var fsb_d := StyleBoxFlat.new()
	fsb_d.bg_color = Color(0.02, 0.03, 0.04, 0.7)
	fsb_d.border_color = TEXT_FAINT
	fsb_d.set_border_width_all(1)
	fsb_d.content_margin_left = 47; fsb_d.content_margin_right  = 47
	fsb_d.content_margin_top  =  7; fsb_d.content_margin_bottom =  7
	_start_btn.add_theme_stylebox_override("disabled", fsb_d)
	_start_btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_start_btn.add_theme_color_override("font_color",          ACCENT_MAGENTA)
	_start_btn.add_theme_color_override("font_hover_color",    Color.WHITE)
	_start_btn.add_theme_color_override("font_pressed_color",  Color.WHITE)
	_start_btn.add_theme_color_override("font_disabled_color", TEXT_FAINT)
	_start_btn.pressed.connect(_on_start_pressed)
	footer.add_child(_start_btn)

	# CRT overlay deaktiviert — globaler MMCFxOverlay-Autoload rendert jetzt EINEN
	# CRT-Pass über alle Screens. Stacken war Ursache für "grauen Schleier".
	var crt_mat := ShaderMaterial.new()
	crt_mat.shader = CRT_SHADER
	crt_mat.set_shader_parameter("scanline_opacity", 0.14)
	crt_mat.set_shader_parameter("grain_opacity", 0.025)
	crt_mat.set_shader_parameter("time_scale", 1.0)
	var crt := ColorRect.new()
	crt.visible = false
	crt.material = crt_mat
	crt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt.color = Color(1, 1, 1, 1)
	_ui_root.add_child(crt)


func _build_left_panel(split: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	split.add_child(left)

	var carousel_ctrl := Control.new()
	carousel_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel_ctrl.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	carousel_ctrl.clip_contents = false
	left.add_child(carousel_ctrl)

	# Karten einzeln anker-positioniert (Viewport 2404px, carousel 1577px).
	# Anker-Zentren: Links=0.422, Mitte=0.630, Rechts=0.866
	var card_wrap := Control.new()
	card_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carousel_ctrl.add_child(card_wrap)

	const SLOT_ANCHOR_X: Array = [0.346, 0.614, 0.879]
	const SLOT_HALF_W:   Array = [124,   250,   124]

	for i in 3:
		var is_active := i == 1
		var slot := _make_slot(is_active)

		var slot_ctrl := Control.new()
		slot_ctrl.anchor_left   = SLOT_ANCHOR_X[i]
		slot_ctrl.anchor_right  = SLOT_ANCHOR_X[i]
		slot_ctrl.anchor_top    = 0.0
		slot_ctrl.anchor_bottom = 1.0
		slot_ctrl.offset_left   = -SLOT_HALF_W[i]
		slot_ctrl.offset_right  =  SLOT_HALF_W[i]
		slot_ctrl.mouse_filter  = Control.MOUSE_FILTER_IGNORE
		card_wrap.add_child(slot_ctrl)

		var center := CenterContainer.new()
		center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		slot_ctrl.add_child(center)
		center.add_child(slot["card"])

		_slot_cards.append(slot["card"])
		_slot_num_lbls.append(slot["num_lbl"])
		_slot_name_lbls.append(slot["name_lbl"])
		_slot_img_rects.append(slot["img_rect"])

	var prev_btn := _nav_btn("<")
	prev_btn.anchor_top    = 0.5; prev_btn.anchor_bottom = 0.5
	prev_btn.anchor_left   = 0.0; prev_btn.anchor_right  = 0.0
	prev_btn.offset_top    = -28; prev_btn.offset_bottom  = 28
	prev_btn.offset_left   =  4;  prev_btn.offset_right   = 60
	prev_btn.pressed.connect(func() -> void: _nav(-1))
	carousel_ctrl.add_child(prev_btn)

	var next_btn := _nav_btn(">")
	next_btn.anchor_top    = 0.5; next_btn.anchor_bottom = 0.5
	next_btn.anchor_left   = 1.0; next_btn.anchor_right  = 1.0
	next_btn.offset_top    = -28; next_btn.offset_bottom  = 28
	next_btn.offset_left   = -60; next_btn.offset_right   = -4
	next_btn.pressed.connect(func() -> void: _nav(1))
	carousel_ctrl.add_child(next_btn)

	var shadow := Control.new()
	shadow.anchor_left   = 0.0; shadow.anchor_right  = 1.0
	shadow.anchor_top    = 0.55; shadow.anchor_bottom = 1.0
	shadow.mouse_filter  = Control.MOUSE_FILTER_IGNORE
	carousel_ctrl.add_child(shadow)
	shadow.draw.connect(func() -> void:
		var w := shadow.size.x; var h := shadow.size.y
		var steps := 24
		for i in steps:
			var t := float(i) / float(steps - 1)
			shadow.draw_rect(
				Rect2(0.0, float(i) / float(steps) * h, w, h / float(steps) + 1.0),
				Color(0.0, 0.0, 0.02, t * 0.50))
	)
	shadow.resized.connect(shadow.queue_redraw)

	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.custom_minimum_size = Vector2(0, 56)
	left.add_child(hint_row)

	var hint := _lbl(Loc.t("BIOME_SELECT_HINT"), 14, TEXT_DIM, MONO)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	hint_row.add_child(hint)


func _build_right_panel(split: HBoxContainer) -> void:
	var right_wrapper := Control.new()
	right_wrapper.custom_minimum_size = Vector2(670, 0)
	right_wrapper.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right_wrapper.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	split.add_child(right_wrapper)

	var right: Container = ChamferPanel.new()
	right.anchor_left   = 0.0; right.anchor_right  = 1.0
	right.anchor_top    = 0.0; right.anchor_bottom = 1.0
	right.offset_top    = 42;  right.offset_bottom = 0
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.set("bg_color",     Color(0.0, 0.0, 0.0, 0.0))
	right.set("border_color", Color(0.0, 0.0, 0.0, 0.0))
	right.set("border_width", 0.0)
	right.set("chamfer",      12.0)
	right.set("content_margin_left",   22); right.set("content_margin_right",  22)
	right.set("content_margin_top",    20); right.set("content_margin_bottom", 18)
	right_wrapper.add_child(right)

	var rvbox := VBoxContainer.new()
	rvbox.add_theme_constant_override("separation", 6)
	rvbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rvbox)

	_lbl_name = _lbl("", 22, ACCENT_MAGENTA, ORBITRON)
	rvbox.add_child(_lbl_name)
	rvbox.add_child(_sep())
	rvbox.add_child(_sp(3))

	_lbl_subtitle = _lbl("", 12, TEXT_DIM, MONO)
	rvbox.add_child(_lbl_subtitle)
	rvbox.add_child(_sp(6))

	_lbl_desc = _lbl("", 13, TEXT_INK, RAJDHANI)
	_lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvbox.add_child(_lbl_desc)

	rvbox.add_child(_sp(6))
	rvbox.add_child(_sep())
	rvbox.add_child(_sp(4))

	_lbl_duration = _add_stat_row(rvbox, Loc.t("BIOME_STAT_DURATION"))
	_lbl_enemies  = _add_stat_row(rvbox, Loc.t("BIOME_STAT_ENEMIES"))

	rvbox.add_child(_sp(6))

	var diff_label := _lbl(Loc.t("BIOME_DIFFICULTY"), 11, TEXT_DIM, MONO)
	rvbox.add_child(diff_label)
	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 4)
	for _d in 4:
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(0, 4)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.color = Color(0.08, 0.10, 0.12)
		diff_row.add_child(bar)
		_diff_bars.append(bar)
	rvbox.add_child(diff_row)

	rvbox.add_child(_sp(6))
	rvbox.add_child(_sep())
	rvbox.add_child(_sp(4))

	_lbl_lock = _lbl("", 12, ACCENT_RED, MONO)
	_lbl_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rvbox.add_child(_lbl_lock)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rvbox.add_child(flex)


# ── Refresh ────────────────────────────────────────────────────────────────────

func _refresh() -> void:
	var n := BIOME_DATA.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]

	for i in 3:
		var data: Dictionary = BIOME_DATA[indices[i]]
		var is_active  := i == 1
		var locked     := _is_biome_locked(indices[i])
		var accent: Color = data["accent"]

		var card_node: Object = _slot_cards[i]
		card_node.call("queue_redraw")
		var has_img: bool = data.get("image") != null

		var img_rect: TextureRect = _slot_img_rects[i]
		img_rect.texture = data.get("image")
		img_rect.visible = has_img

		_slot_cards[i].modulate = Color.WHITE if is_active else Color(1, 1, 1, 0.55)

		## Biome-Accent bleibt als kleiner Farb-Pop für die Nummer (pro Biom einzigartig).
		var num_lbl: Label = _slot_num_lbls[i]
		num_lbl.text = data["number"]
		num_lbl.add_theme_color_override("font_color", accent if not locked else Color(0.22, 0.314, 0.353))

		var name_lbl: Label = _slot_name_lbls[i]
		if locked:
			name_lbl.text = Loc.t("BIOME_LOCKED")
			name_lbl.add_theme_color_override("font_color", ACCENT_RED if is_active else Color(ACCENT_RED.r, ACCENT_RED.g, ACCENT_RED.b, 0.5))
		else:
			name_lbl.text = Loc.t(data["name_key"]).to_upper()
			name_lbl.add_theme_color_override("font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)

	# Update description panel
	var d: Dictionary = BIOME_DATA[_idx]
	var locked_cur := _is_biome_locked(_idx)
	var accent_cur: Color = d["accent"]

	_lbl_name.text  = Loc.t(d["name_key"]).to_upper()
	## Header bleibt magenta (Theme-konsistent); Biome-Accent taucht nur in
	## Nummer-Label + Difficulty-Bars auf.
	_lbl_name.add_theme_color_override("font_color", ACCENT_MAGENTA)
	_lbl_subtitle.text = Loc.t(d["subtitle_key"])
	_lbl_desc.text     = Loc.t(d["desc_key"])

	_lbl_duration.text = d["duration"]
	_lbl_enemies.text  = str(d["enemy_count"])

	for i in _diff_bars.size():
		var bar: ColorRect = _diff_bars[i]
		bar.color = accent_cur if i < d["difficulty"] else Color(0.08, 0.10, 0.12)

	if locked_cur:
		_lbl_lock.text = "// " + Loc.t("BIOME_LOCKED") + "  —  " + Loc.t("BIOME_UNLOCK_HINT")
	else:
		_lbl_lock.text = ""
	_start_btn.disabled = locked_cur


# ── Helpers ────────────────────────────────────────────────────────────────────

func _make_slot(is_active: bool) -> Dictionary:
	var card_w := 500 if is_active else 248
	var card_h := 367 if is_active else 305

	var card: Container = ChamferPanel.new()
	card.set("bg_color",     Color(0.0, 0.0, 0.0, 0.0))
	card.set("border_color", Color(0.0, 0.0, 0.0, 0.0))
	card.set("border_width", 0.0)
	card.set("chamfer",      0.0)
	card.clip_contents = true
	card.set("content_margin_left",  4); card.set("content_margin_right",  4)
	card.set("content_margin_top",   4); card.set("content_margin_bottom", 4)
	card.custom_minimum_size = Vector2(card_w, card_h)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.modulate = Color.WHITE if is_active else Color(1, 1, 1, 0.55)
	card.z_index = 2 if is_active else 0

	# Vertical stack: num_lbl | img_area | name_lbl
	var card_vbox := VBoxContainer.new()
	card_vbox.add_theme_constant_override("separation", 0)
	card.add_child(card_vbox)

	# Level number — above the image
	var num_lbl := Label.new()
	num_lbl.add_theme_font_override("font", ORBITRON)
	num_lbl.add_theme_font_size_override("font_size", 34 if is_active else 20)
	num_lbl.add_theme_color_override("font_color", ACCENT_MAGENTA)
	num_lbl.add_theme_constant_override("outline_size", 0)
	num_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	num_lbl.add_theme_constant_override("line_spacing", 2)
	card_vbox.add_child(num_lbl)

	# Image area — expands to fill remaining space
	var img_area := Control.new()
	img_area.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	img_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_area.clip_contents = true
	card_vbox.add_child(img_area)

	var img_rect := TextureRect.new()
	img_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var scan_mat := ShaderMaterial.new()
	scan_mat.shader = SCANLINE_SHADER
	scan_mat.set_shader_parameter("strength", 0.18)
	img_rect.material = scan_mat
	img_area.add_child(img_rect)

	# Level name — below the image
	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", ORBITRON)
	name_lbl.add_theme_font_size_override("font_size", 13 if is_active else 10)
	name_lbl.add_theme_color_override("font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)
	name_lbl.add_theme_constant_override("outline_size", 0)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_constant_override("line_spacing", 2)
	card_vbox.add_child(name_lbl)

	return {"card": card, "num_lbl": num_lbl, "name_lbl": name_lbl, "img_rect": img_rect}


func _add_stat_row(parent: VBoxContainer, label_text: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label_text, 13, TEXT_DIM, MONO)
	key.custom_minimum_size = Vector2(90, 0)
	row.add_child(key)
	var val := _lbl("--", 13, ACCENT_CYAN, MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _sep() -> HSeparator:
	var s := HSeparator.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(ACCENT_CYAN.r, ACCENT_CYAN.g, ACCENT_CYAN.b, 0.22)
	sb.content_margin_top = 1.0; sb.content_margin_bottom = 0.0
	s.add_theme_stylebox_override("separator", sb)
	return s


func _empty_sb(h_margin: int, v_margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.content_margin_left   = h_margin; sb.content_margin_right  = h_margin
	sb.content_margin_top    = v_margin; sb.content_margin_bottom = v_margin
	return sb


func _nav_btn(text: String) -> Button:
	var b := Button.new()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text
	b.flat = true
	b.add_theme_font_override("font", ORBITRON)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color",       TEXT_DIM)
	b.add_theme_color_override("font_hover_color", ACCENT_CYAN)
	var sb := _empty_sb(12, 4)
	b.add_theme_stylebox_override("normal",  sb)
	b.add_theme_stylebox_override("focus",   sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("hover",   sb)
	return b


# ── Actions ────────────────────────────────────────────────────────────────────

func _on_back_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager and GameManager.game_mode == "random":
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")


func _on_start_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if _is_biome_locked(_idx):
		_flash_locked_label()
		return
	if RunManager:
		RunManager.force_reset_run()
		RunManager.selected_biome_index = _idx
		## SWARM-ARCH-05: character_id von der UI-Ebene injizieren (bricht
		## den Autoload-Zyklus GameManager <-> RunManager).
		if GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		else:
			push_warning("Cannot start run: No character selected")
		RunManager.arena_index = _idx
		RunManager.selected_biome_scene = BIOME_DATA[_idx]["scene"]
	# LOAD-401: schwerer Biome→Arena-Wechsel threaded mit Loading-Overlay.
	# RunManager-Setup oben muss VOR dem Wechsel passieren (bleibt erhalten).
	if GameManager:
		GameManager.transition_to_scene(BIOME_DATA[_idx]["scene"])
	else:
		get_tree().change_scene_to_file(BIOME_DATA[_idx]["scene"])


func _flash_locked_label() -> void:
	if not _lbl_lock or not is_instance_valid(_lbl_lock):
		return
	var flash := Color(1.0, 0.2, 0.2, 1.0)
	var tw := create_tween()
	tw.tween_property(_lbl_lock, "position:x", _lbl_lock.position.x - 6.0, 0.04)
	tw.tween_property(_lbl_lock, "position:x", _lbl_lock.position.x + 6.0, 0.04)
	tw.tween_property(_lbl_lock, "position:x", _lbl_lock.position.x, 0.04)
	tw.parallel().tween_property(_lbl_lock, "modulate", Color(flash.r, flash.g, flash.b, 1.5), 0.06)
	tw.tween_property(_lbl_lock, "modulate", Color.WHITE, 0.3)

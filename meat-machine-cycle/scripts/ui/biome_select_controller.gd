class_name BiomeSelectController
extends Control
## Biome- / Etagen-Auswahl — MEAT-CORP-Lastenaufzug im Pixelart-Terminal-Stil (MMC2D v0.4).
## Links: 3 pixelgerahmte Etagen-Monitore im Aufzugsschacht (NEAREST auf assets/ui/levels/*.png).
## Rechts: Einsatz-Briefing-Terminal (Charakter, Biom-Info, Dauer, Gegner-Typen, 5-Stufen-Gefahr).

const _BG_TEX := preload("res://assets/ui/pixel_menu/biome_select_bg_pixel.png")

const _IMG_BUERO              := preload("res://assets/ui/levels/01_das_buero_endless_arena.png")
const _IMG_SERVER             := preload("res://assets/ui/levels/02_serverraum_schlauch.png")
const _IMG_CEO                := preload("res://assets/ui/levels/03_ceo_penthouse_endless_arena.png")
const _IMG_RECYCLING          := preload("res://assets/ui/levels/04_recycling_endless_arena.png")
const _IMG_KANTINE            := preload("res://assets/ui/levels/05_kantine_schlauch.png")
const _IMG_FLESHTEK           := preload("res://assets/ui/levels/06_fleshtek_lab2_endless_arena.png")
const _IMG_FLESHTEK_OUTPOST   := preload("res://assets/ui/levels/07_fleshtek_lab1_endless_arena.png")
const _IMG_GYM                := preload("res://assets/ui/levels/08_gym_endless_arena.png")
const _IMG_CLOUD              := preload("res://assets/ui/levels/09_cloud_endless_arena.png")

const BIOME_DATA: Array[Dictionary] = [
	{
		"name_key":     "BIOME_1_NAME",
		"subtitle_key": "BIOME_1_SUBTITLE",
		"desc_key":     "BIOME_1_DESC",
		"number":       "01",
		"difficulty":   1,
		"duration":     "5 min",
		"enemy_count":  11,
		"accent":       Color(0.25, 0.72, 1.0),
		"scene":        "res://scenes/arenas/arena_main.tscn",
		"image":        _IMG_BUERO,
	},
	{
		"name_key":     "BIOME_2_NAME",
		"subtitle_key": "BIOME_2_SUBTITLE",
		"desc_key":     "BIOME_2_DESC",
		"number":       "02",
		"difficulty":   2,
		"duration":     "4 min",
		"enemy_count":  11,
		"accent":       Color(0.23, 0.88, 0.49),
		"scene":        "res://scenes/arenas/main_server_room.tscn",
		"image":        _IMG_SERVER,
	},
	{
		"name_key":     "BIOME_3_NAME",
		"subtitle_key": "BIOME_3_SUBTITLE",
		"desc_key":     "BIOME_3_DESC",
		"number":       "03",
		"difficulty":   3,
		"duration":     "9 min",
		"enemy_count":  26,
		"accent":       Color(1.0, 0.72, 0.25),
		"scene":        "res://scenes/arenas/main_ceo_arena.tscn",
		"image":        _IMG_CEO,
	},
	{
		"name_key":     "BIOME_5_NAME",
		"subtitle_key": "BIOME_5_SUBTITLE",
		"desc_key":     "BIOME_5_DESC",
		"number":       "04",
		"difficulty":   4,
		"duration":     "5 min",
		"enemy_count":  23,
		"accent":       Color(0.68, 0.90, 0.26),
		"scene":        "res://scenes/arenas/main_kantine.tscn",
		"image":        _IMG_KANTINE,
	},
	{
		"name_key":     "BIOME_4_NAME",
		"subtitle_key": "BIOME_4_SUBTITLE",
		"desc_key":     "BIOME_4_DESC",
		"number":       "05",
		"difficulty":   3,
		"duration":     "5 min",
		"enemy_count":  6,
		"accent":       Color(0.23, 0.88, 0.49),
		"scene":        "res://scenes/arenas/main_recycling.tscn",
		"image":        _IMG_RECYCLING,
	},
	{
		"name_key":     "BIOME_10_NAME",
		"subtitle_key": "BIOME_10_SUBTITLE",
		"desc_key":     "BIOME_10_DESC",
		"number":       "06",
		"difficulty":   3,
		"duration":     "5 min",
		"enemy_count":  6,
		"accent":       Color(0.95, 0.52, 0.18),
		"scene":        "res://scenes/arenas/main_fleshtek.tscn",
		"image":        _IMG_FLESHTEK_OUTPOST,
	},
	{
		"name_key":     "BIOME_6_NAME",
		"subtitle_key": "BIOME_6_SUBTITLE",
		"desc_key":     "BIOME_6_DESC",
		"number":       "07",
		"difficulty":   4,
		"duration":     "7 min",
		"enemy_count":  8,
		"accent":       Color(0.23, 0.88, 0.49),
		"scene":        "res://scenes/arenas/main_fleshtek_outpost.tscn",
		"image":        _IMG_FLESHTEK,
	},
	{
		"name_key":     "BIOME_8_NAME",
		"subtitle_key": "BIOME_8_SUBTITLE",
		"desc_key":     "BIOME_8_DESC",
		"number":       "08",
		"difficulty":   4,
		"duration":     "6 min",
		"enemy_count":  20,
		"accent":       Color(1.0, 0.55, 0.10),
		"scene":        "res://scenes/arenas/main_gym.tscn",
		"image":        _IMG_GYM,
	},
	{
		"name_key":     "BIOME_9_NAME",
		"subtitle_key": "BIOME_9_SUBTITLE",
		"desc_key":     "BIOME_9_DESC",
		"number":       "09",
		"difficulty":   5,
		"duration":     "5 min",
		"enemy_count":  4,
		"accent":       Color(0.153, 0.898, 1.0),
		"scene":        "res://scenes/arenas/main_cloud.tscn",
		"image":        _IMG_CLOUD,
	},
]

var _ui_root: Control = null
var _idx: int = 0

# Carousel slot refs (3 slots: prev / active / next)
var _slot_cards:     Array = []
var _slot_num_lbls:  Array = []
var _slot_name_lbls: Array = []
var _slot_img_rects: Array = []
var _slot_lock_tags: Array = []
var _pip_buttons:    Array = []

# Briefing panel refs
var _lbl_counter:  Label = null
var _lbl_name:     Label = null
var _lbl_subtitle: Label = null
var _lbl_desc:     Label = null
var _lbl_duration: Label = null
var _lbl_enemies:  Label = null
var _lbl_layout:   Label = null
var _lbl_status:   Label = null
var _lbl_diff_tag: Label = null
var _diff_bars:    Array = []
var _lock_box:     PanelContainer = null
var _lbl_lock:     Label = null
var _start_btn:    Button = null
var _leaving:      bool = false


func _is_biome_locked(index: int) -> bool:
	if not MetaProgression:
		return index > 0
	return index > MetaProgression.max_unlocked_biome


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor_right = 1.0
	anchor_bottom = 1.0
	if MetaProgression:
		_idx = clampi(MetaProgression.max_unlocked_biome, 0, BIOME_DATA.size() - 1)
	_build_ui()
	_refresh()


func _exit_tree() -> void:
	if _lock_flash_tween and _lock_flash_tween.is_valid():
		_lock_flash_tween.kill()
	_lock_flash_tween = null
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed("ui_left") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_A):
		_nav(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_D):
		_nav(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_SPACE):
		_on_start_pressed()
		get_viewport().set_input_as_handled()


func _nav(dir: int) -> void:
	_idx = (_idx + dir + BIOME_DATA.size()) % BIOME_DATA.size()
	if SFX:
		SFX.play("menu_select", -14.0)
	_refresh()


# ── Build UI ───────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	var lb := ColorRect.new()
	lb.color = Color.BLACK
	lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lb)

	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(arc)

	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arc.add_child(_ui_root)

	# 1) MEAT-CORP-Lastenaufzugschacht Pixelart Backdrop
	var bg := TextureRect.new()
	bg.name = "BiomeBackdrop"
	bg.texture = _BG_TEX
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(bg)

	# 2) Top-Banner ueber dem Aufzugsschacht
	var top_bar := PanelContainer.new()
	top_bar.name = "TopBanner"
	top_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_bar.anchor_left = 0.025
	top_bar.anchor_top = 0.022
	top_bar.anchor_right = 0.595
	top_bar.anchor_bottom = 0.095
	top_bar.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 22.0, 16.0, 6.0))
	_ui_root.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_row)

	var title_txt := Loc.t("BIOME_SELECT_TITLE").to_upper() if Loc else "BIOM AUSWÄHLEN"
	var title_lbl := _lbl("// %s //" % title_txt, 20, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(title_lbl)

	_lbl_counter = _lbl((Loc.t("BIOME_FLOOR_COUNTER") if Loc else "ETAGE %02d / %02d") % [1, BIOME_DATA.size()], 14, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	_lbl_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(_lbl_counter)

	# 3) Linker Aufzugsschacht: 3 pixelgerahmte Etagen-Monitore
	_build_shaft_carousel()

	# 4) Rechte Stahl-Bulkhead-Wand: Einsatz-Briefing-Terminal
	_build_right_briefing()

	# 5) Footer: ZURUECK links, START rechts
	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.anchor_left = 0.025
	footer.anchor_top = 0.895
	footer.anchor_right = 0.975
	footer.anchor_bottom = 0.968
	_ui_root.add_child(footer)

	var back_btn := Button.new()
	back_btn.name = "BackButton"
	back_btn.focus_mode = Control.FOCUS_NONE
	back_btn.text = Loc.t("BIOME_SELECT_BACK") if Loc else "ZURÜCK"
	back_btn.custom_minimum_size = Vector2(240, 56)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PixelMenuStyle.apply_pixel_button(back_btn, &"cyan", 18, 56.0)
	back_btn.pressed.connect(_on_back_pressed)
	footer.add_child(back_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_start_btn = Button.new()
	_start_btn.name = "StartButton"
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.text = Loc.t("BIOME_SELECT_START") if Loc else "START"
	_start_btn.custom_minimum_size = Vector2(280, 58)
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PixelMenuStyle.apply_pixel_button(_start_btn, &"amber", 20, 58.0)
	_start_btn.pressed.connect(_on_start_pressed)
	footer.add_child(_start_btn)


func _build_shaft_carousel() -> void:
	const SLOT_ANCHOR_X: Array = [0.130, 0.312, 0.494]
	const SLOT_HALF_W: Array = [128.0, 266.0, 128.0]
	const SLOT_HALF_H: Array = [142.0, 218.0, 142.0]

	_slot_cards.clear()
	_slot_num_lbls.clear()
	_slot_name_lbls.clear()
	_slot_img_rects.clear()
	_slot_lock_tags.clear()

	# Zuerst die 2 Seiten-Karten (z_index niedriger), dann die aktive Mitte obenauf
	var build_order := [0, 2, 1]
	_slot_cards.resize(3)
	_slot_num_lbls.resize(3)
	_slot_name_lbls.resize(3)
	_slot_img_rects.resize(3)
	_slot_lock_tags.resize(3)

	for i: int in build_order:
		var is_active := (i == 1)
		var slot := _make_slot(is_active, i)
		var card: PanelContainer = slot["card"]
		card.anchor_left = float(SLOT_ANCHOR_X[i])
		card.anchor_right = float(SLOT_ANCHOR_X[i])
		card.anchor_top = 0.485
		card.anchor_bottom = 0.485
		card.offset_left = -float(SLOT_HALF_W[i])
		card.offset_right = float(SLOT_HALF_W[i])
		card.offset_top = -float(SLOT_HALF_H[i])
		card.offset_bottom = float(SLOT_HALF_H[i])
		_ui_root.add_child(card)

		_slot_cards[i] = card
		_slot_num_lbls[i] = slot["num_lbl"]
		_slot_name_lbls[i] = slot["name_lbl"]
		_slot_img_rects[i] = slot["img_rect"]
		_slot_lock_tags[i] = slot["lock_tag"]

	# Pfeil-Buttons links/rechts
	var prev_btn := _make_arrow_btn("<")
	prev_btn.anchor_left = 0.022; prev_btn.anchor_right = 0.022
	prev_btn.anchor_top = 0.485; prev_btn.anchor_bottom = 0.485
	prev_btn.offset_left = 0; prev_btn.offset_right = 54
	prev_btn.offset_top = -34; prev_btn.offset_bottom = 34
	prev_btn.pressed.connect(func() -> void: _nav(-1))
	_ui_root.add_child(prev_btn)

	var next_btn := _make_arrow_btn(">")
	next_btn.anchor_left = 0.595; next_btn.anchor_right = 0.595
	next_btn.anchor_top = 0.485; next_btn.anchor_bottom = 0.485
	next_btn.offset_left = -54; next_btn.offset_right = 0
	next_btn.offset_top = -34; next_btn.offset_bottom = 34
	next_btn.pressed.connect(func() -> void: _nav(1))
	_ui_root.add_child(next_btn)

	# Untere Leiste: 9 anklickbare Etagen-Pips + Hinweis
	var bottom_shaft := VBoxContainer.new()
	bottom_shaft.anchor_left = 0.03
	bottom_shaft.anchor_right = 0.59
	bottom_shaft.anchor_top = 0.785
	bottom_shaft.anchor_bottom = 0.875
	bottom_shaft.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_shaft.add_theme_constant_override("separation", 8)
	_ui_root.add_child(bottom_shaft)

	var pip_row := HBoxContainer.new()
	pip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_row.add_theme_constant_override("separation", 8)
	bottom_shaft.add_child(pip_row)

	_pip_buttons.clear()
	for bi: int in range(BIOME_DATA.size()):
		var pip := Button.new()
		pip.focus_mode = Control.FOCUS_NONE
		pip.text = str(BIOME_DATA[bi]["number"])
		pip.custom_minimum_size = Vector2(36, 26)
		pip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		pip.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		pip.add_theme_font_size_override("font_size", 11)
		var target_i := bi
		pip.pressed.connect(func() -> void:
			_idx = target_i
			if SFX: SFX.play("menu_select", -14.0)
			_refresh()
		)
		pip_row.add_child(pip)
		_pip_buttons.append(pip)

	var hint_lbl := _lbl(
		"[A / D] ETAGE WÄHLEN   ·   [SPACE / ENTER] START   ·   [ESC] ZURÜCK",
		13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_PIXEL
	)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom_shaft.add_child(hint_lbl)


func _make_slot(is_active: bool, slot_idx: int) -> Dictionary:
	var card := PanelContainer.new()
	card.name = "BiomeCard_%d" % slot_idx
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if is_active:
		card.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(14.0, 12.0))
	else:
		card.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(10.0, 8.0))
		card.modulate = Color(0.88, 0.92, 0.98, 0.88)
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var nav_dir := -1 if slot_idx == 0 else 1
		card.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
				_nav(nav_dir)
		)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var top_strip := HBoxContainer.new()
	top_strip.add_theme_constant_override("separation", 6)
	vbox.add_child(top_strip)

	var num_lbl := _lbl("01", 28 if is_active else 16, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	top_strip.add_child(num_lbl)

	var name_lbl := _lbl("", 16 if is_active else 11, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_PIXEL_BOLD)
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	top_strip.add_child(name_lbl)

	# Pixelart-Level-Monitor-Fenster
	var img_frame := PanelContainer.new()
	img_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.02, 0.03, 0.05, 1.0)
	fsb.border_color = PixelMenuStyle.COL_AMBER_BRIGHT if is_active else Color(0.153, 0.898, 1.0, 0.42)
	fsb.set_border_width_all(2 if is_active else 1)
	fsb.content_margin_left = 2; fsb.content_margin_right = 2
	fsb.content_margin_top = 2; fsb.content_margin_bottom = 2
	img_frame.add_theme_stylebox_override("panel", fsb)
	vbox.add_child(img_frame)

	var img_holder := Control.new()
	img_holder.clip_contents = true
	img_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	img_frame.add_child(img_holder)

	var img_rect := TextureRect.new()
	img_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	img_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	img_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	img_holder.add_child(img_rect)

	var lock_tag := PanelContainer.new()
	lock_tag.visible = false
	lock_tag.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	lock_tag.offset_left = -95; lock_tag.offset_right = 95
	lock_tag.offset_top = -20; lock_tag.offset_bottom = 20
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.14, 0.02, 0.04, 0.92)
	lsb.border_color = PixelMenuStyle.COL_DANGER
	lsb.set_border_width_all(2)
	lock_tag.add_theme_stylebox_override("panel", lsb)
	var ll := _lbl(Loc.t("BIOME_LOCKED") if Loc else "GESPERRT", 14 if is_active else 11, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ll.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lock_tag.add_child(ll)
	img_holder.add_child(lock_tag)

	return {
		"card": card,
		"num_lbl": num_lbl,
		"name_lbl": name_lbl,
		"img_rect": img_rect,
		"lock_tag": lock_tag,
	}


func _build_right_briefing() -> void:
	var right := PanelContainer.new()
	right.name = "BriefingPanel"
	right.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	right.anchor_left = 0.620
	right.anchor_top = 0.022
	right.anchor_right = 0.975
	right.anchor_bottom = 0.882
	right.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(24.0, 20.0))
	_ui_root.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 12)
	right.add_child(rv)

	rv.add_child(PixelMenuStyle.make_hazard_bar(9.0))

	# Header + gewaehlter Mitarbeiter-Chip
	var hdr_row := HBoxContainer.new()
	rv.add_child(hdr_row)
	var hdr := _lbl(Loc.t("BIOME_BRIEFING_HDR") if Loc else "// ETAGEN-BRIEFING //", 13, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_row.add_child(hdr)

	var char_name := "KLAUS"
	var char_weapon := "TOASTER ARM"
	var char_portrait: Texture2D = null
	if GameManager and GameManager.selected_character != null:
		char_name = GameManager.selected_character.character_name.to_upper()
		char_weapon = GameManager.selected_character.starting_weapon_id.replace("_", " ").to_upper()
		char_portrait = GameManager.selected_character.portrait_texture
		if char_portrait == null and not GameManager.selected_character.card_sprite_path.is_empty() and ResourceLoader.exists(GameManager.selected_character.card_sprite_path):
			char_portrait = load(GameManager.selected_character.card_sprite_path) as Texture2D
	var char_chip := _lbl("ID: %s" % char_name, 13, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	hdr_row.add_child(char_chip)

	_lbl_name = _lbl("", 28, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	_lbl_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_name)

	_lbl_subtitle = _lbl("", 14, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL)
	_lbl_subtitle.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_subtitle)

	# Beschreibungs-Monitor
	var desc_box := PanelContainer.new()
	desc_box.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(14.0, 12.0))
	rv.add_child(desc_box)

	_lbl_desc = _lbl("", 15, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	_lbl_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_box.add_child(_lbl_desc)

	rv.add_child(PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.34)))

	# Symmetrisches 2x2 Taktik-Grid (Dauer, Gegner, Layout, Freigabe)
	var stat_grid := GridContainer.new()
	stat_grid.columns = 2
	stat_grid.add_theme_constant_override("h_separation", 10)
	stat_grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(stat_grid)

	_lbl_duration = _add_stat_card(stat_grid, Loc.t("BIOME_STAT_DURATION") if Loc else "DAUER")
	_lbl_enemies  = _add_stat_card(stat_grid, Loc.t("BIOME_STAT_ENEMIES") if Loc else "GEGNER")
	_lbl_layout   = _add_stat_card(stat_grid, Loc.t("BIOME_STAT_TYPE") if Loc else "SEKTOR-TYP")
	_lbl_status   = _add_stat_card(stat_grid, Loc.t("BIOME_STAT_ACCESS") if Loc else "ZUGANG")

	# 5-Segment Gefahrenstufe mit Klassifizierung
	var diff_hdr := HBoxContainer.new()
	rv.add_child(diff_hdr)
	var diff_lbl := _lbl(Loc.t("BIOME_DIFFICULTY") if Loc else "SCHWIERIGKEIT", 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_PIXEL_BOLD)
	diff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	diff_hdr.add_child(diff_lbl)
	_lbl_diff_tag = _lbl((Loc.t("BIOME_DIFF_TAG_FMT") if Loc else "STUFE %d/5 · %s") % [1, Loc.t("BIOME_DIFF_1") if Loc else "ROUTINE"], 13, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	diff_hdr.add_child(_lbl_diff_tag)

	var diff_row := HBoxContainer.new()
	diff_row.add_theme_constant_override("separation", 6)
	_diff_bars.clear()
	for _d: int in range(5):
		var bar := ColorRect.new()
		bar.custom_minimum_size = Vector2(0, 16)
		bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar.color = Color(0.10, 0.14, 0.20, 0.9)
		diff_row.add_child(bar)
		_diff_bars.append(bar)
	rv.add_child(diff_row)

	rv.add_child(PixelMenuStyle.make_pixel_divider(Color(1.0, 0.549, 0.0, 0.36)))

	# Schicht-Protokoll (Taktische Etagen-Regeln)
	var proto_box := PanelContainer.new()
	proto_box.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(14.0, 12.0))
	rv.add_child(proto_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 6)
	proto_box.add_child(pv)
	pv.add_child(_lbl(Loc.t("BIOME_SHIFT_PROTOCOL") if Loc else "// SCHICHT-PROTOKOLL //", 13, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD))
	for proto_key: String in ["BIOME_PROTO_1", "BIOME_PROTO_2", "BIOME_PROTO_3"]:
		var pl := _lbl(Loc.t(proto_key) if Loc else proto_key, 13, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
		pl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pv.add_child(pl)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(flex)

	# Aktiver Mitarbeiter-Ausweis
	var emp_box := PanelContainer.new()
	var esb := StyleBoxFlat.new()
	esb.bg_color = Color(0.042, 0.072, 0.115, 0.92)
	esb.border_color = Color(0.153, 0.898, 1.0, 0.45)
	esb.border_width_left = 3
	esb.border_width_top = 1
	esb.border_width_right = 1
	esb.border_width_bottom = 1
	esb.content_margin_left = 12.0; esb.content_margin_right = 14.0
	esb.content_margin_top = 10.0; esb.content_margin_bottom = 10.0
	emp_box.add_theme_stylebox_override("panel", esb)
	rv.add_child(emp_box)

	var emp_row := HBoxContainer.new()
	emp_row.add_theme_constant_override("separation", 12)
	emp_box.add_child(emp_row)

	if char_portrait != null:
		var p_frame := PanelContainer.new()
		p_frame.custom_minimum_size = Vector2(54, 54)
		p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pfb := StyleBoxFlat.new()
		pfb.bg_color = Color(0.025, 0.04, 0.07, 1.0)
		pfb.border_color = PixelMenuStyle.COL_CYAN
		pfb.set_border_width_all(2)
		pfb.content_margin_left = 2; pfb.content_margin_right = 2
		pfb.content_margin_top = 2; pfb.content_margin_bottom = 2
		p_frame.add_theme_stylebox_override("panel", pfb)
		emp_row.add_child(p_frame)

		var ptr := TextureRect.new()
		ptr.texture = char_portrait
		ptr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		p_frame.add_child(ptr)

	var emp_col := VBoxContainer.new()
	emp_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	emp_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	emp_col.add_theme_constant_override("separation", 3)
	emp_row.add_child(emp_col)
	emp_col.add_child(_lbl(Loc.t("BIOME_ASSIGNED_EMP") if Loc else "// EINGETEILTER MITARBEITER //", 11, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL))
	emp_col.add_child(_lbl("%s  ·  %s" % [char_name, char_weapon], 14, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD))

	# Sperr-Hinweis-Banner (nur bei gesperrtem Biom sichtbar)
	_lock_box = PanelContainer.new()
	_lock_box.visible = false
	var lsb := StyleBoxFlat.new()
	lsb.bg_color = Color(0.14, 0.025, 0.045, 0.92)
	lsb.border_color = PixelMenuStyle.COL_DANGER
	lsb.set_border_width_all(2)
	lsb.content_margin_left = 14.0; lsb.content_margin_right = 14.0
	lsb.content_margin_top = 10.0; lsb.content_margin_bottom = 10.0
	_lock_box.add_theme_stylebox_override("panel", lsb)
	rv.add_child(_lock_box)

	_lbl_lock = _lbl("", 13, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	_lbl_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lock_box.add_child(_lbl_lock)


# ── Refresh ────────────────────────────────────────────────────────────────────

func _refresh() -> void:
	var n := BIOME_DATA.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]

	if _lbl_counter:
		_lbl_counter.text = (Loc.t("BIOME_FLOOR_COUNTER") if Loc else "ETAGE %02d / %02d") % [_idx + 1, n]

	for i: int in range(3):
		var b_idx: int = indices[i]
		var data: Dictionary = BIOME_DATA[b_idx]
		var is_active := (i == 1)
		var locked := _is_biome_locked(b_idx)
		var accent: Color = data["accent"]

		var img_rect: TextureRect = _slot_img_rects[i]
		img_rect.texture = data.get("image")
		if locked:
			img_rect.modulate = Color(0.32, 0.34, 0.40)
		elif is_active:
			img_rect.modulate = Color.WHITE
		else:
			img_rect.modulate = Color(0.86, 0.90, 0.96)

		var lock_tag: Control = _slot_lock_tags[i]
		lock_tag.visible = locked

		var num_lbl: Label = _slot_num_lbls[i]
		num_lbl.text = str(data["number"])
		num_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_DANGER if locked else accent)

		var name_lbl: Label = _slot_name_lbls[i]
		if locked:
			name_lbl.text = Loc.t("BIOME_LOCKED") if Loc else "GESPERRT"
			name_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_DANGER)
		else:
			name_lbl.text = (Loc.t(str(data["name_key"])) if Loc else str(data["name_key"])).to_upper()
			name_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_PAPER if is_active else PixelMenuStyle.COL_STEEL)

	# Etagen-Pip-Leiste aktualisieren
	for pi: int in range(_pip_buttons.size()):
		var pip: Button = _pip_buttons[pi]
		var is_cur := (pi == _idx)
		var is_lk := _is_biome_locked(pi)
		var ps := StyleBoxFlat.new()
		ps.bg_color = PixelMenuStyle.COL_AMBER if is_cur else (Color(0.055, 0.085, 0.13, 0.92) if not is_lk else Color(0.06, 0.05, 0.07, 0.78))
		ps.border_color = Color.WHITE if is_cur else (Color(0.153, 0.898, 1.0, 0.5) if not is_lk else Color(1.0, 0.168, 0.352, 0.35))
		ps.set_border_width_all(2 if is_cur else 1)
		pip.add_theme_stylebox_override("normal", ps)
		pip.add_theme_stylebox_override("hover", ps)
		pip.add_theme_stylebox_override("pressed", ps)
		pip.add_theme_stylebox_override("focus", ps)
		pip.add_theme_color_override("font_color", Color(0.04, 0.06, 0.09) if is_cur else (PixelMenuStyle.COL_CYAN if not is_lk else PixelMenuStyle.COL_DANGER_SOFT))

	# Briefing-Panel aktualisieren
	var d: Dictionary = BIOME_DATA[_idx]
	var locked_cur := _is_biome_locked(_idx)
	var accent_cur: Color = d["accent"]

	_lbl_name.text     = (Loc.t(str(d["name_key"])) if Loc else str(d["name_key"])).to_upper()
	_lbl_subtitle.text = Loc.t(str(d["subtitle_key"])) if Loc else ""
	_lbl_desc.text     = Loc.t(str(d["desc_key"])) if Loc else ""
	_lbl_duration.text = str(d["duration"])
	_lbl_enemies.text  = str(d["enemy_count"])

	if _lbl_layout:
		var is_tube: bool = (_idx == 1 or _idx == 3)
		_lbl_layout.text = (Loc.t("BIOME_LAYOUT_CORRIDOR") if is_tube else Loc.t("BIOME_LAYOUT_WRAP")) if Loc else ("KORRIDOR" if is_tube else "WRAP-ARENA")
		_lbl_layout.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT if is_tube else PixelMenuStyle.COL_CYAN)
	if _lbl_status:
		_lbl_status.text = (Loc.t("BIOME_STATUS_LOCKED") if locked_cur else Loc.t("BIOME_STATUS_UNLOCKED")) if Loc else ("GESPERRT" if locked_cur else "FREIGEGEBEN")
		_lbl_status.add_theme_color_override("font_color", PixelMenuStyle.COL_DANGER if locked_cur else PixelMenuStyle.COL_GREEN)

	var diff: int = int(d["difficulty"])
	var diff_keys := ["BIOME_DIFF_1", "BIOME_DIFF_2", "BIOME_DIFF_3", "BIOME_DIFF_4", "BIOME_DIFF_5"]
	var diff_col := PixelMenuStyle.COL_DANGER if diff >= 5 else (PixelMenuStyle.COL_AMBER_BRIGHT if diff >= 3 else accent_cur)
	if _lbl_diff_tag:
		var dk: String = diff_keys[clampi(diff - 1, 0, diff_keys.size() - 1)]
		var dn: String = Loc.t(dk) if Loc else dk
		_lbl_diff_tag.text = (Loc.t("BIOME_DIFF_TAG_FMT") if Loc else "STUFE %d/5 · %s") % [diff, dn]
		_lbl_diff_tag.add_theme_color_override("font_color", diff_col)
	for i: int in range(_diff_bars.size()):
		var bar: ColorRect = _diff_bars[i]
		if i < diff:
			bar.color = diff_col
		else:
			bar.color = Color(0.10, 0.14, 0.20, 0.85)

	if _lock_box:
		_lock_box.visible = locked_cur
	if locked_cur:
		_lbl_lock.text = "// %s  —  %s" % [
			Loc.t("BIOME_LOCKED") if Loc else "GESPERRT",
			Loc.t("BIOME_UNLOCK_HINT") if Loc else "Vorherige Etage abschließen",
		]
	else:
		_lbl_lock.text = ""
	if _start_btn:
		_start_btn.disabled = locked_cur


# ── Helpers ────────────────────────────────────────────────────────────────────

func _add_stat_card(grid: GridContainer, label_text: String) -> Label:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.082, 0.125, 0.88)
	sb.border_color = Color(0.153, 0.898, 1.0, 0.28)
	sb.set_border_width_all(1)
	sb.content_margin_left = 12; sb.content_margin_right = 12
	sb.content_margin_top = 8; sb.content_margin_bottom = 8
	cell.add_theme_stylebox_override("panel", sb)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	cell.add_child(vbox)

	vbox.add_child(_lbl(label_text.to_upper(), 11, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL))
	var val := _lbl("--", 18, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	vbox.add_child(val)

	grid.add_child(cell)
	return val


func _make_arrow_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.05, 0.072, 0.112, 0.90)
	sb_n.border_color = Color(1.0, 0.549, 0.0, 0.65)
	sb_n.set_border_width_all(2)
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.16, 0.095, 0.025, 0.96)
	sb_h.border_color = PixelMenuStyle.COL_AMBER_BRIGHT
	b.add_theme_stylebox_override("normal", sb_n)
	b.add_theme_stylebox_override("hover", sb_h)
	b.add_theme_stylebox_override("pressed", sb_h)
	b.add_theme_stylebox_override("focus", sb_h)
	return b


func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


# ── Actions ────────────────────────────────────────────────────────────────────

func _on_back_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager and GameManager.game_mode == "random":
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	else:
		get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")


func _on_start_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	if SFX: SFX.play("menu_select", -5.0)
	if _is_biome_locked(_idx):
		_flash_locked_label()
		return
	_leaving = true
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
	if GameManager:
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
		GameManager.transition_to_scene(BIOME_DATA[_idx]["scene"])
	else:
		get_tree().change_scene_to_file(BIOME_DATA[_idx]["scene"])


var _lock_flash_tween: Tween = null
var _lbl_lock_base_x: float = NAN


func _flash_locked_label() -> void:
	if not _lbl_lock or not is_instance_valid(_lbl_lock):
		return
	if _lock_flash_tween and _lock_flash_tween.is_valid():
		_lock_flash_tween.kill()
		if not is_nan(_lbl_lock_base_x):
			_lbl_lock.position.x = _lbl_lock_base_x
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	_lbl_lock_base_x = _lbl_lock.position.x
	var base_x := _lbl_lock_base_x
	_lock_flash_tween = create_tween()
	_lock_flash_tween.tween_property(_lbl_lock, "position:x", base_x - 6.0, 0.04)
	_lock_flash_tween.tween_property(_lbl_lock, "position:x", base_x + 6.0, 0.04)
	_lock_flash_tween.tween_property(_lbl_lock, "position:x", base_x, 0.04)

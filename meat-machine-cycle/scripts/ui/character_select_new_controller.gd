## Character Select — MEAT-CORP-Pixelart-Personal-Schleuse (MMC2D v0.4).
## 3 beleuchtete Stahl-Podeste links (animierte Walk-Sprites in NEAREST) +
## Pixelart-Mitarbeiterakte rechts (Stats, Passiv, Starter-Waffe, Flavor, Debug-Panel).
## Navigation: A/D oder Pfeiltasten, Klick auf Seiten-Podeste/Pips, Space/Enter = Weiter, ESC = Zurueck.
extends Control

const _BG_TEX := preload("res://assets/ui/pixel_menu/char_select_bg_pixel.png")

## R2-LOAD-01 (LOAD-405): Session-Cache fuer Spritesheets + opake Content-BBoxes.
static var SPRITESHEETS: Dictionary = {}
static var _portrait_textures: Dictionary = {}
static var _content_bbox: Dictionary = {}

var _weapon_by_id: Dictionary = {}

var CHARACTERS: Array:
	get: return ArenaBootstrap.ALL_CHARACTER_DATA

const ANIM_FPS          := 8.0
const CAROUSEL_ACTIVE_H := 248.0
const CAROUSEL_SIDE_H   := 166.0
const _BBOX_ALPHA_MIN   := 0.30
const _BBOX_SCAN_STEP   := 2

const ALL_WEAPON_IDS: Array[String] = [
	"staubsauger", "toaster_arm", "mikrowelle", "biohazard_spitter",
	"spreadsheet", "meeting_protokoll", "dauer_praesentation", "buro_tacker",
	"kabel_peitsche", "powerpoint", "aktenkoffer", "der_locher",
	"redacted_file", "der_wischmopp", "ping", "kettensaegen_regenschirm",
	"schluesselband_des_ruins", "compliance_megaphon", "improvisiertes_taschenmesser",
	"pager_bombe", "co2_feuerloescher", "kaffeekanne_flammenwerfer",
	"staplerpistole", "locher_shotgun", "usb_granate", "gas9", "papier_shuriken",
	"fallakte", "grease_gun", "mainframe_stab", "ausbildungsleiter",
	"automatische_heftmaschine",
]

const WEAPON_ICON_MAP: Dictionary = {
	"toaster_arm":                  "res://assets/ui/weapon_icons_extracted/weapon_icons1_01.png",
	"der_locher":                   "res://assets/ui/weapon_icons_extracted/weapon_icons1_02.png",
	"gas9":                         "res://assets/ui/weapon_icons_extracted/weapon_icons1_03.png",
	"kettensaegen_regenschirm":     "res://assets/ui/weapon_icons_extracted/weapon_icons1_04.png",
	"improvisiertes_taschenmesser": "res://assets/ui/weapon_icons_extracted/weapon_icons1_05.png",
	"der_wischmopp":                "res://assets/ui/weapon_icons_extracted/weapon_icons1_06.png",
	"aktenkoffer":                  "res://assets/ui/weapon_icons_extracted/weapon_icons1_07.png",
	"kabel_peitsche":               "res://assets/ui/weapon_icons_extracted/weapon_icons1_08.png",
	"schluesselband_des_ruins":     "res://assets/ui/weapon_icons_extracted/weapon_icons1_13.png",
	"mikrowelle":                   "res://assets/ui/weapon_icons_extracted/weapon_icons1_14.png",
	"kaffeekanne_flammenwerfer":    "res://assets/ui/weapon_icons_extracted/weapon_icons1_15.png",
	"co2_feuerloescher":            "res://assets/ui/weapon_icons_extracted/weapon_icons1_16.png",
	"compliance_megaphon":          "res://assets/ui/weapon_icons_extracted/weapon_icons1_17.png",
	"dauer_praesentation":          "res://assets/ui/weapon_icons_extracted/weapon_icons1_18.png",
	"buro_tacker":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_01.png",
	"staplerpistole":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_02.png",
	"staubsauger":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_03.png",
	"biohazard_spitter":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_04.png",
	"grease_gun":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_06.png",
	"locher_shotgun":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_07.png",
	"fallakte":                     "res://assets/ui/weapon_icons_extracted/weapon_icons2_08.png",
	"papier_shuriken":              "res://assets/ui/weapon_icons_extracted/weapon_icons2_09.png",
	"pager_bombe":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_11.png",
	"usb_granate":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_12.png",
	"powerpoint":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_14.png",
	"spreadsheet":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_16.png",
	"meeting_protokoll":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_17.png",
	"mainframe_stab":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_20.png",
	"ping":                         "res://assets/ui/weapon_icons_extracted/weapon_icons2_22.png",
	"redacted_file":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_23.png",
	"ausbildungsleiter":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_25.png",
	"automatische_heftmaschine":    "res://assets/ui/weapon_icons_extracted/weapon_icon_automatische_heftmaschine.png",
}

var _idx: int = 0
var _ui_root: Control = null

# Debug refs
var _dbg_toggle_btn: Button = null
var _dbg_panel: PanelContainer = null
var _dbg_char_dd: OptionButton = null
var _dbg_biome_dd: OptionButton = null
var _dbg_weapon_dds: Array = []
var _dbg_powerup_rows: Array = []

# Carousel refs (3 Slots: prev / active / next)
var _portraits:    Array = []
var _name_lbls:    Array = []
var _lock_lbls:    Array = []
var _name_badges:  Array = []
var _anim_atlases: Array = []
var _pip_buttons:  Array = []

# Animation state
var _anim_timer: float = 0.0
var _anim_frame: int   = 0

# Rechtes Dossier-Panel — Charakter
var _lbl_counter:      Label = null
var _lbl_name:         Label = null
var _lbl_bio:          Label = null
var _lbl_passive_name: Label = null
var _lbl_passive_desc: Label = null
var _lbl_hp:           Label = null
var _lbl_spd:          Label = null
var _lbl_atk:          Label = null
var _lbl_crit:         Label = null
var _lbl_armor:        Label = null
var _lbl_dodge:        Label = null
var _flavor_box:       PanelContainer = null
var _lbl_flavor:       Label = null
var _status_box:       PanelContainer = null
var _lbl_status_bar:   Label = null
var _lock_box:         PanelContainer = null
var _lbl_lock:         Label = null
var _start_btn:        Button = null

# Rechtes Dossier-Panel — Waffe
var _wpn_icon:       TextureRect = null
var _lbl_wpn_name:   Label = null
var _lbl_wpn_proj:   Label = null
var _lbl_wpn_rate:   Label = null
var _lbl_wpn_dmg:    Label = null
var _lbl_wpn_status: Label = null
var _leaving:        bool = false


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	if SPRITESHEETS.is_empty():
		for data: CharacterData in CHARACTERS:
			if not data:
				continue
			if data.spritesheet_path != "":
				var tex: Texture2D = load(data.spritesheet_path)
				if tex:
					SPRITESHEETS[data.character_id] = tex
			if data.card_sprite_path != "":
				var tex: Texture2D = load(data.card_sprite_path)
				if tex:
					_portrait_textures[data.character_id] = tex

	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w

	# Falls schon ein Charakter gewaehlt war, diesen direkt fokussieren
	if GameManager and GameManager.selected_character != null:
		for i: int in range(CHARACTERS.size()):
			if CHARACTERS[i].character_id == GameManager.selected_character.character_id:
				_idx = i
				break

	_build_ui()
	_refresh()

	if _content_bbox.is_empty():
		_compute_all_bboxes_deferred.call_deferred()


func _exit_tree() -> void:
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _compute_all_bboxes_deferred() -> void:
	for data: CharacterData in CHARACTERS:
		if not data:
			continue
		var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
		if sheet:
			_content_bbox[data.character_id] = _compute_content_bbox(sheet, data)
	if is_inside_tree():
		_refresh()


func _process(delta: float) -> void:
	if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
		return
	_anim_timer += delta
	if _anim_timer >= 1.0 / ANIM_FPS:
		_anim_timer = 0.0
		_anim_frame += 1
		_update_anim_frames()


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible):
		return
	if _dbg_panel and _dbg_panel.visible:
		if event.is_action_pressed("ui_cancel"):
			_dbg_panel.visible = false
			get_viewport().set_input_as_handled()
		return
	var key_event := event as InputEventKey
	if event.is_action_pressed("ui_left") or (key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_A):
		_nav(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_right") or (key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_D):
		_nav(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_cancel"):
		_go_back()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_accept") or (key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_SPACE):
		_on_start()
		get_viewport().set_input_as_handled()


func _nav(dir: int) -> void:
	if CHARACTERS.is_empty():
		return
	_idx = (_idx + dir + CHARACTERS.size()) % CHARACTERS.size()
	_anim_frame = 0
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

	# 1) Hi-Bit Pixelart HR-Inspection-Bay Hintergrund (3 leere Stahl-Podeste links, Stahlwand rechts)
	var bg := TextureRect.new()
	bg.name = "CharSelectBackdrop"
	bg.texture = _BG_TEX
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(bg)

	# 2) Top-Banner links ueber der Buehne
	var top_bar := PanelContainer.new()
	top_bar.name = "TopBanner"
	top_bar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	top_bar.anchor_left = 0.025
	top_bar.anchor_top = 0.022
	top_bar.anchor_right = 0.595
	top_bar.anchor_bottom = 0.095
	top_bar.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(false, 22.0, 16.0, 6.0))
	_ui_root.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 12)
	top_bar.add_child(top_row)

	var title_lbl := _lbl(
		"// %s //" % (Loc.t("CHAR_SELECT_TITLE").to_upper() if Loc and Loc.t("CHAR_SELECT_TITLE") != "CHAR_SELECT_TITLE" else "MITARBEITER-AUSWAHL"),
		20, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD
	)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(title_lbl)

	_lbl_counter = _lbl("01 / 13", 15, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	_lbl_counter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_row.add_child(_lbl_counter)

	if OS.is_debug_build():
		_build_dbg_button(top_row)

	# 3) Linke Buehne: 3 animierte Charakter-Podeste exakt auf die 3 Stahl-Podeste im Backdrop ausgerichtet
	_build_stage_carousel()

	# 4) Rechte Stahlwand: Pixelart-Mitarbeiter-Dossier
	_build_right_dossier()

	# 5) Footer: ZURUECK links, WEITER / START rechts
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
	back_btn.text = Loc.t("CHAR_SELECT_BACK") if Loc else "ZURÜCK"
	back_btn.custom_minimum_size = Vector2(240, 56)
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PixelMenuStyle.apply_pixel_button(back_btn, &"cyan", 18, 56.0)
	back_btn.pressed.connect(_go_back)
	footer.add_child(back_btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)

	_start_btn = Button.new()
	_start_btn.name = "StartButton"
	_start_btn.focus_mode = Control.FOCUS_NONE
	_start_btn.text = Loc.t("CHAR_SELECT_START") if Loc else "WEITER"
	_start_btn.custom_minimum_size = Vector2(280, 58)
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	PixelMenuStyle.apply_pixel_button(_start_btn, &"amber", 20, 58.0)
	_start_btn.pressed.connect(_on_start)
	footer.add_child(_start_btn)

	if OS.is_debug_build():
		_build_debug_panel()


func _build_stage_carousel() -> void:
	# Exakte Ausrichtung auf die 3 Stahl-Podeste in char_select_bg_pixel.png
	const PODEST_X: Array = [0.130, 0.308, 0.486]
	const PODEST_BOTTOM_Y: Array = [0.692, 0.742, 0.692]
	const PODEST_HALF_W: Array = [110.0, 165.0, 110.0]

	_portraits.clear()
	_name_lbls.clear()
	_lock_lbls.clear()
	_name_badges.clear()
	_anim_atlases.clear()

	for i: int in range(3):
		var is_active: bool = (i == 1)
		var slot_root := VBoxContainer.new()
		slot_root.name = "StageSlot_%d" % i
		slot_root.alignment = BoxContainer.ALIGNMENT_END
		slot_root.add_theme_constant_override("separation", 8)
		slot_root.anchor_left = float(PODEST_X[i])
		slot_root.anchor_right = float(PODEST_X[i])
		slot_root.anchor_top = 0.18 if is_active else 0.26
		slot_root.anchor_bottom = float(PODEST_BOTTOM_Y[i])
		slot_root.offset_left = -float(PODEST_HALF_W[i])
		slot_root.offset_right = float(PODEST_HALF_W[i])
		slot_root.mouse_filter = Control.MOUSE_FILTER_STOP
		slot_root.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if not is_active else Control.CURSOR_ARROW
		if not is_active:
			var nav_dir := -1 if i == 0 else 1
			slot_root.gui_input.connect(func(ev: InputEvent) -> void:
				if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
					_nav(nav_dir)
			)
		_ui_root.add_child(slot_root)

		var portrait := TextureRect.new()
		portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		portrait.custom_minimum_size = Vector2(170, CAROUSEL_ACTIVE_H) if is_active else Vector2(115, CAROUSEL_SIDE_H)
		portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		portrait.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_root.add_child(portrait)

		# Kompaktes Pixel-Namensschild direkt unter den Fuessen auf dem Podest
		var badge := PanelContainer.new()
		badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		badge.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.04, 0.065, 0.105, 0.94) if is_active else Color(0.03, 0.05, 0.085, 0.86)
		sb.border_color = PixelMenuStyle.COL_AMBER_BRIGHT if is_active else Color(0.153, 0.898, 1.0, 0.42)
		sb.set_border_width_all(2 if is_active else 1)
		sb.content_margin_left = 14.0 if is_active else 10.0
		sb.content_margin_right = 14.0 if is_active else 10.0
		sb.content_margin_top = 5.0
		sb.content_margin_bottom = 5.0
		badge.add_theme_stylebox_override("panel", sb)
		slot_root.add_child(badge)

		var bv := VBoxContainer.new()
		bv.add_theme_constant_override("separation", 2)
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge.add_child(bv)

		var name_lbl := _lbl("", 17 if is_active else 12, PixelMenuStyle.COL_AMBER_BRIGHT if is_active else PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL_BOLD)
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(name_lbl)

		var lock_lbl := _lbl("", 11, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL)
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.visible = false
		lock_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.add_child(lock_lbl)

		_portraits.append(portrait)
		_name_lbls.append(name_lbl)
		_lock_lbls.append(lock_lbl)
		_name_badges.append(badge)
		_anim_atlases.append(null)

	# Links / Rechts Pixel-Pfeil-Buttons auf Podest-Augenhoehe
	var prev_btn := _make_arrow_btn("<")
	prev_btn.anchor_left = 0.022; prev_btn.anchor_right = 0.022
	prev_btn.anchor_top = 0.56; prev_btn.anchor_bottom = 0.56
	prev_btn.offset_left = 0; prev_btn.offset_right = 54
	prev_btn.offset_top = -34; prev_btn.offset_bottom = 34
	prev_btn.pressed.connect(func() -> void: _nav(-1))
	_ui_root.add_child(prev_btn)

	var next_btn := _make_arrow_btn(">")
	next_btn.anchor_left = 0.595; next_btn.anchor_right = 0.595
	next_btn.anchor_top = 0.56; next_btn.anchor_bottom = 0.56
	next_btn.offset_left = -54; next_btn.offset_right = 0
	next_btn.offset_top = -34; next_btn.offset_bottom = 34
	next_btn.pressed.connect(func() -> void: _nav(1))
	_ui_root.add_child(next_btn)

	# Untere Podest-Leiste: anklickbare Charakter-Pips + Tastatur-Hint
	var bottom_stage := VBoxContainer.new()
	bottom_stage.anchor_left = 0.03
	bottom_stage.anchor_right = 0.59
	bottom_stage.anchor_top = 0.805
	bottom_stage.anchor_bottom = 0.885
	bottom_stage.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom_stage.add_theme_constant_override("separation", 8)
	_ui_root.add_child(bottom_stage)

	var pip_row := HBoxContainer.new()
	pip_row.alignment = BoxContainer.ALIGNMENT_CENTER
	pip_row.add_theme_constant_override("separation", 6)
	bottom_stage.add_child(pip_row)

	_pip_buttons.clear()
	for ci: int in range(CHARACTERS.size()):
		var pip := Button.new()
		pip.focus_mode = Control.FOCUS_NONE
		pip.custom_minimum_size = Vector2(24, 10)
		pip.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var target_i := ci
		pip.pressed.connect(func() -> void:
			_idx = target_i
			_anim_frame = 0
			if SFX: SFX.play("menu_select", -14.0)
			_refresh()
		)
		pip_row.add_child(pip)
		_pip_buttons.append(pip)

	var hint_lbl := _lbl(
		"[A / D] WÄHLEN   ·   [SPACE / ENTER] WEITER   ·   [ESC] ZURÜCK",
		13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_PIXEL
	)
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bottom_stage.add_child(hint_lbl)


func _build_right_dossier() -> void:
	var right := PanelContainer.new()
	right.name = "DossierPanel"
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

	var tag_row := HBoxContainer.new()
	rv.add_child(tag_row)
	var tag_lbl := _lbl(Loc.t("CHAR_FILE_TAG") if Loc else "// MITARBEITER-AKTE //", 13, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_row.add_child(tag_lbl)
	var status_lbl := _lbl(Loc.t("CHAR_HR_CLEARANCE") if Loc else "HR-FREIGABE", 12, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_PIXEL)
	tag_row.add_child(status_lbl)

	_lbl_name = _lbl("", 30, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	rv.add_child(_lbl_name)

	_lbl_bio = _lbl("", 15, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	_lbl_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_bio)

	# Passiv-Box
	var passive_box := PanelContainer.new()
	passive_box.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(14.0, 12.0))
	rv.add_child(passive_box)
	var pv := VBoxContainer.new()
	pv.add_theme_constant_override("separation", 5)
	passive_box.add_child(pv)
	_lbl_passive_name = _lbl("", 14, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	pv.add_child(_lbl_passive_name)
	_lbl_passive_desc = _lbl("", 14, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	_lbl_passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pv.add_child(_lbl_passive_desc)

	# Symmetrisches 2x3 Charakter-Stats-Grid (6 Werte)
	var stats_hdr := _lbl(Loc.t("CHAR_BASE_PARAMS") if Loc else "// BASIS-PARAMETER //", 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_PIXEL_BOLD)
	rv.add_child(stats_hdr)

	var stats_grid := GridContainer.new()
	stats_grid.columns = 2
	stats_grid.add_theme_constant_override("h_separation", 10)
	stats_grid.add_theme_constant_override("v_separation", 8)
	rv.add_child(stats_grid)

	_lbl_hp    = _add_stat_cell(stats_grid, "stat_hp",       "HP")
	_lbl_spd   = _add_stat_cell(stats_grid, "stat_atkspeed", "SPEED")
	_lbl_atk   = _add_stat_cell(stats_grid, "stat_dmg",      "DMG")
	_lbl_crit  = _add_stat_cell(stats_grid, "stat_crit",     "CRIT")
	_lbl_armor = _add_stat_cell(stats_grid, "stat_armor",    "ARMOR")
	_lbl_dodge = _add_stat_cell(stats_grid, "stat_dodge",    "DODGE")

	rv.add_child(PixelMenuStyle.make_pixel_divider(Color(1.0, 0.549, 0.0, 0.44)))

	# Starter-Waffe-Box
	var wpn_hdr := _lbl(Loc.t("CHAR_STD_WEAPON") if Loc else "// STANDARD-WAFFE //", 13, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	rv.add_child(wpn_hdr)

	var wpn_panel := PanelContainer.new()
	wpn_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	wpn_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(14.0, 12.0))
	rv.add_child(wpn_panel)

	var wpn_row := HBoxContainer.new()
	wpn_row.add_theme_constant_override("separation", 14)
	wpn_panel.add_child(wpn_row)

	var icon_box := PanelContainer.new()
	icon_box.custom_minimum_size = Vector2(86, 86)
	icon_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var isb := StyleBoxFlat.new()
	isb.bg_color = Color(0.03, 0.05, 0.085, 0.96)
	isb.border_color = PixelMenuStyle.COL_AMBER
	isb.set_border_width_all(2)
	isb.content_margin_left = 4; isb.content_margin_right = 4
	isb.content_margin_top = 4; isb.content_margin_bottom = 4
	icon_box.add_theme_stylebox_override("panel", isb)
	wpn_row.add_child(icon_box)

	_wpn_icon = TextureRect.new()
	_wpn_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_wpn_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_wpn_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_box.add_child(_wpn_icon)

	var wpn_vbox := VBoxContainer.new()
	wpn_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wpn_vbox.add_theme_constant_override("separation", 4)
	wpn_row.add_child(wpn_vbox)

	_lbl_wpn_name = _lbl("", 17, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	wpn_vbox.add_child(_lbl_wpn_name)
	_lbl_wpn_proj   = _add_weapon_stat_row(wpn_vbox, Loc.t("CHAR_WPN_TYPE") if Loc else "TYP")
	_lbl_wpn_rate   = _add_weapon_stat_row(wpn_vbox, Loc.t("CHAR_WPN_RATE") if Loc else "FEUERRATE")
	_lbl_wpn_dmg    = _add_weapon_stat_row(wpn_vbox, Loc.t("CHAR_WPN_DMG") if Loc else "SCHADEN")
	_lbl_wpn_status = _add_weapon_stat_row(wpn_vbox, Loc.t("CHAR_WPN_STATUS") if Loc else "STATUS")

	# Eingerahmtes Mitarbeiter-Zitat
	_flavor_box = PanelContainer.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.045, 0.068, 0.105, 0.84)
	fsb.border_color = PixelMenuStyle.COL_AMBER
	fsb.border_width_left = 3
	fsb.border_width_top = 1
	fsb.border_width_right = 1
	fsb.border_width_bottom = 1
	fsb.content_margin_left = 14.0; fsb.content_margin_right = 14.0
	fsb.content_margin_top = 10.0; fsb.content_margin_bottom = 10.0
	_flavor_box.add_theme_stylebox_override("panel", fsb)
	rv.add_child(_flavor_box)

	var fv := VBoxContainer.new()
	fv.add_theme_constant_override("separation", 4)
	_flavor_box.add_child(fv)
	fv.add_child(_lbl(Loc.t("CHAR_STAFF_NOTE") if Loc else "// PERSONALNOTIZ //", 11, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL))
	_lbl_flavor = _lbl("", 14, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	_lbl_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fv.add_child(_lbl_flavor)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(flex)

	# Einsatz-Freigabe-Banner (gruen bei freigeschaltet)
	_status_box = PanelContainer.new()
	var ssb := StyleBoxFlat.new()
	ssb.bg_color = Color(0.028, 0.095, 0.062, 0.90)
	ssb.border_color = PixelMenuStyle.COL_GREEN
	ssb.set_border_width_all(2)
	ssb.content_margin_left = 14.0; ssb.content_margin_right = 14.0
	ssb.content_margin_top = 10.0; ssb.content_margin_bottom = 10.0
	_status_box.add_theme_stylebox_override("panel", ssb)
	rv.add_child(_status_box)

	_lbl_status_bar = _lbl(Loc.t("CHAR_STATUS_READY") if Loc else "● HR-FREIGABE ERTEILT — BEREIT FÜR SCHICHTBEGINN", 13, PixelMenuStyle.COL_GREEN, PixelMenuStyle.FONT_PIXEL_BOLD)
	_lbl_status_bar.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_box.add_child(_lbl_status_bar)

	# Sperr-Banner (nur sichtbar wenn Charakter gesperrt)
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


func _build_dbg_button(parent: HBoxContainer) -> void:
	_dbg_toggle_btn = Button.new()
	_dbg_toggle_btn.text = "[DBG]"
	_dbg_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dbg_toggle_btn.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_dbg_toggle_btn.add_theme_font_size_override("font_size", 12)
	_dbg_toggle_btn.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	_dbg_toggle_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.14, 0.08, 0.02, 0.9)
	sb.border_color = PixelMenuStyle.COL_AMBER
	sb.set_border_width_all(1)
	sb.content_margin_left = 8; sb.content_margin_right = 8
	sb.content_margin_top = 4; sb.content_margin_bottom = 4
	_dbg_toggle_btn.add_theme_stylebox_override("normal", sb)
	_dbg_toggle_btn.add_theme_stylebox_override("hover", sb)
	_dbg_toggle_btn.add_theme_stylebox_override("pressed", sb)
	_dbg_toggle_btn.add_theme_stylebox_override("focus", sb)
	parent.add_child(_dbg_toggle_btn)


# ── Refresh ────────────────────────────────────────────────────────────────────

func _refresh() -> void:
	if CHARACTERS.is_empty():
		return
	var n := CHARACTERS.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]

	if _lbl_counter:
		_lbl_counter.text = "%02d / %02d" % [_idx + 1, n]

	for i: int in range(3):
		var data: CharacterData = CHARACTERS[indices[i]]
		var is_active := (i == 1)
		var unlocked := _is_unlocked(data)

		var atlas := _make_atlas(data, 0)
		_anim_atlases[i] = atlas
		_portraits[i].texture = atlas
		_portraits[i].modulate = (Color.WHITE if unlocked else Color(0.24, 0.36, 0.48, 0.92)) if is_active else (Color(0.80, 0.86, 0.94, 0.88) if unlocked else Color(0.22, 0.34, 0.46, 0.82))

		var bb: Rect2i = _content_bbox.get(data.character_id, Rect2i())
		var aspect := 0.7
		if bb.size.y > 0:
			aspect = float(bb.size.x) / float(bb.size.y)
		elif atlas:
			var ts := atlas.get_size()
			if ts.y > 0.0:
				aspect = ts.x / ts.y
		aspect = clampf(aspect, 0.38, 1.15)
		var th: float = CAROUSEL_ACTIVE_H if is_active else CAROUSEL_SIDE_H
		_portraits[i].custom_minimum_size = Vector2(th * aspect, th)

		if unlocked:
			_name_lbls[i].text = data.character_name.to_upper()
			_name_lbls[i].add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT if is_active else PixelMenuStyle.COL_PAPER)
			_lock_lbls[i].visible = false
		else:
			_name_lbls[i].text = Loc.t("CHAR_SELECT_LOCKED") if Loc else "GESPERRT"
			_name_lbls[i].add_theme_color_override("font_color", PixelMenuStyle.COL_DANGER)
			var progress := _get_unlock_progress(data.character_id)
			_lock_lbls[i].text = progress
			_lock_lbls[i].visible = not progress.is_empty()

	# Pip-Leiste aktualisieren
	for pi: int in range(_pip_buttons.size()):
		var pip: Button = _pip_buttons[pi]
		var is_cur := (pi == _idx)
		var is_un := _is_unlocked(CHARACTERS[pi])
		var ps := StyleBoxFlat.new()
		ps.bg_color = PixelMenuStyle.COL_AMBER_BRIGHT if is_cur else (Color(0.153, 0.898, 1.0, 0.45) if is_un else Color(0.18, 0.22, 0.28, 0.75))
		ps.border_color = Color.WHITE if is_cur else Color(0.05, 0.08, 0.12, 0.9)
		ps.set_border_width_all(1)
		pip.add_theme_stylebox_override("normal", ps)
		pip.add_theme_stylebox_override("hover", ps)
		pip.add_theme_stylebox_override("pressed", ps)
		pip.add_theme_stylebox_override("focus", ps)

	var d: CharacterData = CHARACTERS[_idx]
	_lbl_name.text  = d.character_name.to_upper()
	_lbl_bio.text   = d.description
	_lbl_hp.text    = str(d.max_health)
	_lbl_spd.text   = str(d.movement_speed)
	_lbl_atk.text   = str(d.base_damage)
	_lbl_crit.text  = "%.0f%%" % (d.crit_chance * 100.0)
	_lbl_armor.text = str(int(d.armor))
	if _lbl_dodge:
		_lbl_dodge.text = "%.0f%%" % (d.dodge_chance * 100.0)

	var pid := d.passive_ability_id
	var ploc := "PASSIVE_" + pid.to_upper()
	var pdesc := Loc.t(ploc) if Loc else ""
	_lbl_passive_name.text = "// " + pid.replace("_", " ").to_upper()
	_lbl_passive_desc.text = pdesc if pdesc != ploc else ""

	var wdata: WeaponData = _weapon_by_id.get(d.starting_weapon_id, null)
	if wdata:
		_lbl_wpn_name.text   = wdata.weapon_name.to_upper()
		_lbl_wpn_proj.text   = wdata.attack_type_label()
		_lbl_wpn_rate.text   = "%.1f/s" % wdata.fire_rate
		_lbl_wpn_dmg.text    = str(int(wdata.damage))
		_lbl_wpn_status.text = _status_label(wdata)
		var icon: Texture2D = wdata.icon
		if not icon:
			var icon_path: String = WEAPON_ICON_MAP.get(d.starting_weapon_id, "")
			if icon_path != "" and ResourceLoader.exists(icon_path):
				icon = load(icon_path) as Texture2D
		_wpn_icon.texture = icon
	else:
		_lbl_wpn_name.text   = d.starting_weapon_id.to_upper()
		_lbl_wpn_proj.text   = "—"
		_lbl_wpn_rate.text   = "—"
		_lbl_wpn_dmg.text    = "—"
		_lbl_wpn_status.text = "—"
		_wpn_icon.texture    = null

	if _lbl_flavor:
		var fk := "FLAVOR_" + d.character_id.to_upper()
		var ft := Loc.t(fk) if Loc else ""
		var has_flavor := (ft != fk and not ft.is_empty())
		_lbl_flavor.text = ft if has_flavor else ""
		if _flavor_box:
			_flavor_box.visible = has_flavor

	var cur_unlocked := _is_unlocked(d)
	if _status_box:
		_status_box.visible = cur_unlocked
	if _lock_box:
		_lock_box.visible = not cur_unlocked
	if not cur_unlocked:
		var progress := _get_unlock_progress(d.character_id)
		var req := d.unlock_requirement
		var locked_prefix := Loc.t("CHAR_SELECT_LOCKED") if Loc else "// GESPERRT"
		_lbl_lock.text = locked_prefix + " — " + req + ("  " + progress if progress != "" else "")
	else:
		_lbl_lock.text = ""
	if _start_btn:
		_start_btn.disabled = not cur_unlocked


func _update_anim_frames() -> void:
	if CHARACTERS.is_empty():
		return
	var n := CHARACTERS.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]
	for i: int in range(3):
		var atlas := _anim_atlases[i] as AtlasTexture
		if not atlas:
			continue
		var data: CharacterData = CHARACTERS[indices[i]]
		var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
		if not sheet or data.sprite_hframes <= 0 or data.sprite_vframes <= 0:
			continue
		atlas.region = _frame_region(data, _anim_frame)


# ── Helpers ────────────────────────────────────────────────────────────────────

func _add_stat_cell(grid: GridContainer, icon_id: String, lbl_text: String) -> Label:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.082, 0.125, 0.88)
	sb.border_color = Color(0.153, 0.898, 1.0, 0.26)
	sb.set_border_width_all(1)
	sb.content_margin_left = 10.0; sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0; sb.content_margin_bottom = 6.0
	cell.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	cell.add_child(hbox)

	var icon_path := "res://assets/ui/stat_icons/%s.png" % icon_id
	if ResourceLoader.exists(icon_path):
		var tex := load(icon_path) as Texture2D
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tr.custom_minimum_size = Vector2(18, 18)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hbox.add_child(tr)

	var kl := _lbl(lbl_text, 12, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL)
	kl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(kl)

	var vl := _lbl("--", 14, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(vl)

	grid.add_child(cell)
	return vl


func _add_weapon_stat_row(parent: VBoxContainer, label: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label, 12, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL)
	key.custom_minimum_size = Vector2(96, 0)
	row.add_child(key)
	var val := _lbl("--", 13, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _make_arrow_btn(txt: String) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	b.add_theme_font_size_override("font_size", 26)
	b.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.045, 0.072, 0.112, 0.88)
	sb_n.border_color = Color(0.153, 0.898, 1.0, 0.55)
	sb_n.set_border_width_all(2)
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(0.085, 0.165, 0.245, 0.96)
	sb_h.border_color = PixelMenuStyle.COL_CYAN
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


func _status_label(w: WeaponData) -> String:
	if not w or not w.status_effect:
		return "—"
	var key := ""
	var fallback := "—"
	match w.status_effect.status_type:
		StatusEffectData.StatusType.BURNING:     key = "STATUS_BURNING";     fallback = "Brand"
		StatusEffectData.StatusType.TOXIC:       key = "STATUS_TOXIC";       fallback = "Giftig"
		StatusEffectData.StatusType.FROZEN:      key = "STATUS_FROZEN";      fallback = "Gefroren"
		StatusEffectData.StatusType.OVERCLOCKED: key = "STATUS_OVERCLOCKED"; fallback = "Übertaktet"
		StatusEffectData.StatusType.CORRUPTED:   key = "STATUS_CORRUPTED";   fallback = "Korrupt"
		StatusEffectData.StatusType.SLOWED:      key = "STATUS_SLOWED";      fallback = "Verlangsamt"
		StatusEffectData.StatusType.WEAKENED:    key = "STATUS_WEAKENED";    fallback = "Geschwächt"
		StatusEffectData.StatusType.SILENCED:    key = "STATUS_SILENCED";    fallback = "Stumm"
		StatusEffectData.StatusType.MARKED:      key = "STATUS_MARKED";      fallback = "Markiert"
		StatusEffectData.StatusType.BLEED:       key = "STATUS_BLEED";       fallback = "Blutend"
		StatusEffectData.StatusType.CONFUSED:    key = "STATUS_CONFUSED";    fallback = "Verwirrt"
	if not key.is_empty() and Loc:
		var translated := Loc.t(key)
		if translated != key:
			return translated
	return fallback


func _make_atlas(data: CharacterData, frame: int) -> Texture2D:
	var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
	if sheet:
		var atlas := AtlasTexture.new()
		atlas.atlas  = sheet
		atlas.region = _frame_region(data, frame)
		return atlas
	return _portrait_textures.get(data.character_id, null) as Texture2D


func _frame_region(data: CharacterData, frame: int) -> Rect2:
	var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
	if not sheet or data.sprite_hframes <= 0 or data.sprite_vframes <= 0:
		return Rect2()
	var fw := float(sheet.get_width())  / float(data.sprite_hframes)
	var fh := float(sheet.get_height()) / float(data.sprite_vframes)
	var col: int
	var row: int
	if data.sprite_total_frames == 0 and data.sprite_has_idle_col and data.sprite_hframes > 1:
		col = 1 + (frame % (data.sprite_hframes - 1))
		row = 0
	else:
		var total := data.sprite_total_frames if data.sprite_total_frames > 0 else data.sprite_hframes
		var f := frame % maxi(1, total)
		col = f % data.sprite_hframes
		@warning_ignore("integer_division")
		row = f / data.sprite_hframes
	var bb: Rect2i = _content_bbox.get(data.character_id, Rect2i(0, 0, int(fw), int(fh)))
	return Rect2(col * fw + bb.position.x, row * fh + bb.position.y, bb.size.x, bb.size.y)


func _compute_content_bbox(sheet: Texture2D, data: CharacterData) -> Rect2i:
	if not sheet or data.sprite_hframes <= 0 or data.sprite_vframes <= 0:
		return Rect2i()
	var img := sheet.get_image()
	if not img:
		return Rect2i(0, 0, sheet.get_width(), sheet.get_height())
	@warning_ignore("integer_division")
	var fw := sheet.get_width()  / data.sprite_hframes
	@warning_ignore("integer_division")
	var fh := sheet.get_height() / data.sprite_vframes
	var total := data.sprite_total_frames if data.sprite_total_frames > 0 else data.sprite_hframes
	var minx := fw; var miny := fh; var maxx := 0; var maxy := 0
	var found := false
	for f in total:
		var col := f % data.sprite_hframes
		@warning_ignore("integer_division")
		var row := f / data.sprite_hframes
		var ox := col * fw; var oy := row * fh
		var y := 0
		while y < fh:
			var x := 0
			while x < fw:
				if img.get_pixel(ox + x, oy + y).a >= _BBOX_ALPHA_MIN:
					found = true
					if x < minx: minx = x
					if x > maxx: maxx = x
					if y < miny: miny = y
					if y > maxy: maxy = y
				x += _BBOX_SCAN_STEP
			y += _BBOX_SCAN_STEP
	if not found:
		return Rect2i(0, 0, fw, fh)
	minx = maxi(0, minx - _BBOX_SCAN_STEP); miny = maxi(0, miny - _BBOX_SCAN_STEP)
	maxx = mini(fw - 1, maxx + _BBOX_SCAN_STEP); maxy = mini(fh - 1, maxy + _BBOX_SCAN_STEP)
	return Rect2i(minx, miny, maxx - minx + 1, maxy - miny + 1)


func _is_unlocked(data: CharacterData) -> bool:
	if data.is_unlocked:
		return true
	if MetaProgression:
		return MetaProgression.has_character_unlocked(data.character_id)
	return false


func _get_unlock_progress(char_id: StringName) -> String:
	if not MetaProgression:
		return ""
	var mp := MetaProgression
	match char_id:
		&"unit_404":   return "[%d/3]" % mini(mp.total_bosses_killed, 3)
		&"dr_fleisch": return "[%d/50]" % mini(mp.map_quest_elites_killed, 50)
		&"robert":     return "[%d/50]" % mini(mp.map_quest_zones_completed, 50)
		&"albune":     return "[%d/100]" % mini(mp.map_quest_chests_opened, 100)
		&"ingrid":     return "[%d/50]" % mini(mp.ally_kills_lifetime, 50)
		&"kosta":      return "[%d/5]" % mini(mp.runs_completed, 5)
		&"sabine":     return "[%d/5]" % mini(mp.total_bosses_killed, 5)
		&"jurgen":     return "[%d/15]" % mini(mp.event_rooms_completed, 15)
		&"null":       return "[%d/9]" % mini(mp.count_null_unlock_wins(), 9)
	return ""


func _on_start() -> void:
	if _leaving or not is_inside_tree() or CHARACTERS.is_empty():
		return
	var data: CharacterData = CHARACTERS[_idx]
	if not _is_unlocked(data):
		if SFX: SFX.play("menu_select", -12.0)
		return
	_leaving = true
	if SFX: SFX.play("menu_confirm", -6.0)
	if GameManager:
		GameManager.selected_character = data
	if GameManager and GameManager.game_mode == "endless":
		if RunManager:
			RunManager.force_reset_run()
			RunManager.start_run(StringName(data.character_id))
			RunManager.arena_index = 0
			RunManager.selected_biome_index = 0
			RunManager.selected_biome_scene = "res://scenes/arenas/main.tscn"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
		GameManager.transition_to_scene("res://scenes/arenas/main.tscn")
		return
	get_tree().change_scene_to_file("res://scenes/ui/biome_select.tscn")


func _go_back() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


# ── Debug Panel (Editor/Debug-Builds only) ─────────────────────────────────────

func _build_debug_panel() -> void:
	_dbg_panel = PanelContainer.new()
	_dbg_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dbg_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(18.0, 14.0))
	_dbg_panel.anchor_left   = 0.025; _dbg_panel.anchor_top    = 0.11
	_dbg_panel.anchor_right  = 0.025; _dbg_panel.anchor_bottom = 0.88
	_dbg_panel.offset_left   = 0;     _dbg_panel.offset_right  = 360
	_dbg_panel.visible = false
	_ui_root.add_child(_dbg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_dbg_panel.add_child(vbox)

	vbox.add_child(_lbl("// DEBUG OVERRIDE", 13, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD))
	vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(1.0, 0.549, 0.0, 0.45)))

	vbox.add_child(_lbl("CHARACTER", 11, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL))
	_dbg_char_dd = OptionButton.new()
	_dbg_char_dd.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_dbg_char_dd.add_theme_font_size_override("font_size", 12)
	_dbg_char_dd.add_item("[current]", 0)
	for i: int in CHARACTERS.size():
		_dbg_char_dd.add_item(CHARACTERS[i].character_id, i + 1)
	vbox.add_child(_dbg_char_dd)

	vbox.add_child(_lbl("BIOM / ARENA", 11, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL))
	_dbg_biome_dd = OptionButton.new()
	_dbg_biome_dd.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_dbg_biome_dd.add_theme_font_size_override("font_size", 12)
	_dbg_biome_dd.add_item("[current / normal flow]", 0)
	if RunManager:
		for i: int in RunManager.ARENA_NAMES.size():
			_dbg_biome_dd.add_item("%d — %s" % [i + 1, RunManager.ARENA_NAMES[i]], i + 1)
	vbox.add_child(_dbg_biome_dd)

	vbox.add_child(_lbl("WAFFEN (max 3)", 11, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL))
	_dbg_weapon_dds.clear()
	for slot_i in 3:
		var dd := OptionButton.new()
		dd.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
		dd.add_theme_font_size_override("font_size", 11)
		dd.add_item("[slot %d — leer]" % (slot_i + 1), 0)
		for wi: int in ALL_WEAPON_IDS.size():
			dd.add_item(ALL_WEAPON_IDS[wi], wi + 1)
		_dbg_weapon_dds.append(dd)
		vbox.add_child(dd)

	vbox.add_child(_lbl("POWERUPS", 11, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_PIXEL))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 140)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(scroll)

	var pw_vbox := VBoxContainer.new()
	pw_vbox.add_theme_constant_override("separation", 2)
	scroll.add_child(pw_vbox)

	_dbg_powerup_rows.clear()
	for ug: Dictionary in UpgradeManager.get_all_upgrade_ids():
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		var cb := CheckBox.new()
		cb.text = str(ug.get("name", ""))
		cb.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
		cb.add_theme_font_size_override("font_size", 11)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cb)
		var sp := SpinBox.new()
		sp.min_value = 1; sp.max_value = 10; sp.step = 1; sp.value = 1
		sp.custom_minimum_size = Vector2(56, 0)
		sp.visible = false
		cb.toggled.connect(func(pressed: bool) -> void: sp.visible = pressed)
		row.add_child(sp)
		pw_vbox.add_child(row)
		_dbg_powerup_rows.append({"check": cb, "spin": sp, "id": str(ug.get("id", ""))})

	var apply_btn := Button.new()
	apply_btn.text = "> START (DEBUG)"
	PixelMenuStyle.apply_pixel_button(apply_btn, &"amber", 14, 44.0)
	apply_btn.pressed.connect(_on_debug_start)
	vbox.add_child(apply_btn)

	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 8)
	vbox.add_child(meta_row)

	var unlock_btn := Button.new()
	unlock_btn.text = "UNLOCK ALL"
	unlock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelMenuStyle.apply_pixel_button(unlock_btn, &"green", 12, 40.0)
	unlock_btn.pressed.connect(func() -> void:
		if MetaProgression:
			MetaProgression.unlock_all()
			_refresh()
	)
	meta_row.add_child(unlock_btn)

	var reset_btn := Button.new()
	reset_btn.text = "RESET SAVE"
	reset_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelMenuStyle.apply_pixel_button(reset_btn, &"danger", 12, 40.0)
	reset_btn.pressed.connect(func() -> void:
		if MetaProgression:
			MetaProgression.reset_progression()
			_refresh()
	)
	meta_row.add_child(reset_btn)

	if _dbg_toggle_btn:
		_dbg_toggle_btn.pressed.connect(func() -> void: _dbg_panel.visible = not _dbg_panel.visible)


func _on_debug_start() -> void:
	if _leaving or not is_inside_tree() or not RunManager:
		return
	var char_idx: int = _dbg_char_dd.selected if _dbg_char_dd else 0
	if char_idx > 0 and char_idx - 1 < CHARACTERS.size():
		var override_char: CharacterData = CHARACTERS[char_idx - 1]
		if GameManager:
			GameManager.selected_character = override_char
		RunManager.debug_override_character = str(override_char.character_id)
	else:
		RunManager.debug_override_character = ""
		if GameManager and CHARACTERS.size() > _idx:
			GameManager.selected_character = CHARACTERS[_idx]

	RunManager.debug_weapon_slots.clear()
	for dd: OptionButton in _dbg_weapon_dds:
		var sel: int = dd.selected
		if sel > 0 and sel - 1 < ALL_WEAPON_IDS.size():
			RunManager.debug_weapon_slots.append(ALL_WEAPON_IDS[sel - 1])

	RunManager.debug_powerups.clear()
	for row: Dictionary in _dbg_powerup_rows:
		var cb := row.check as CheckBox
		if cb and cb.button_pressed:
			var sp := row.spin as SpinBox
			RunManager.debug_powerups.append({
				"id": str(row.id),
				"count": int(sp.value) if sp else 1
			})

	var biome_sel: int = _dbg_biome_dd.selected if _dbg_biome_dd else 0
	var arena_idx: int = 0
	var target_scene: String
	if biome_sel > 0:
		arena_idx = biome_sel - 1
		if arena_idx >= RunManager.ARENA_SEQUENCE.size():
			return
		target_scene = RunManager.ARENA_SEQUENCE[arena_idx]
	elif GameManager and GameManager.game_mode == "endless":
		target_scene = "res://scenes/arenas/main.tscn"
	else:
		if RunManager.ARENA_SEQUENCE.is_empty():
			return
		target_scene = RunManager.ARENA_SEQUENCE[0]

	_leaving = true
	RunManager.force_reset_run()
	## SWARM-ARCH-05: character_id von der UI-Ebene injizieren.
	if GameManager and GameManager.selected_character:
		RunManager.start_run(StringName(GameManager.selected_character.character_id))
	else:
		push_warning("Cannot start run: No character selected")
	RunManager.arena_index = arena_idx
	RunManager.selected_biome_index = arena_idx
	RunManager.selected_biome_scene = target_scene
	if GameManager:
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
		GameManager.transition_to_scene(target_scene)
	else:
		get_tree().change_scene_to_file(target_scene)

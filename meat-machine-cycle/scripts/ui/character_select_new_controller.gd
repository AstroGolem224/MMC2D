## Character Select v2 — Carousel + Stat-Panel (UI Design Guide 2.4)
## Preview-Screen. Alter Screen: scenes/ui/character_select.tscn (unveraendert).
## Navigation: <- -> Buttons oder Pfeiltasten. ESC = zurueck.
extends Control

## Fonts & Shader an das Cyber-Terminal-Design angeglichen (wie MMCOptions).
const ORBITRON   := preload("res://hud/fonts/Orbitron-Bold.ttf")
const RAJDHANI   := preload("res://hud/fonts/Rajdhani-SemiBold.ttf")
const MONO       := preload("res://hud/fonts/ShareTechMono-Regular.ttf")
## Alias für bestehende Call-Sites (kein JetBrains mehr im Screen, Mono = ShareTechMono).
const JETBRAINS  := preload("res://hud/fonts/ShareTechMono-Regular.ttf")
const CRT_SHADER          := preload("res://assets/shaders/crt_overlay.gdshader")
const GROUND_SHADOW_SHADER := preload("res://assets/shaders/carousel_ground_shadow.gdshader")
const BTN_MAGENTA      := preload("res://assets/ui/btn_main_cyan.png")
const BTN_MAGENTA_GLOW := preload("res://assets/ui/btn_main_cyan_glow.png")
const _CHAR_BG_SHEET   := preload("res://assets/ui/char_select_loop_3x3.png")

## R2-LOAD-01 (LOAD-405): Session-Cache. Spritesheet-Loads + BBox-Scans sind teuer
## (VRAM→RAM-Download via get_image() + verschachtelte get_pixel()-Schleife über
## alle Frames). Statisch gehalten, damit sie nur EINMAL pro Sitzung laufen, nicht
## bei jedem Öffnen des Screens. Texturen überleben Szenenwechsel — für Wiederöffnen
## ohnehin sinnvoll, kein Hitch ab dem zweiten Öffnen.
static var SPRITESHEETS: Dictionary = {}
static var _portrait_textures: Dictionary = {}
## Pro Charakter die opake Bounding-Box (frame-lokal) des Walk-Sheets — fürs
## größennormalisierte Rendering im Carousel (alle Sprites gleich hoch, getrimmt).
## Statisch + deferred befüllt (siehe _ready / _compute_all_bboxes_deferred).
static var _content_bbox: Dictionary = {}
var _weapon_by_id: Dictionary = {}

var CHARACTERS: Array:
	get: return ArenaBootstrap.ALL_CHARACTER_DATA


## Cyber-Terminal-Palette — zentral definiert in scripts/ui/cyber_theme.gd
const BG_VOID        := CyberTheme.BG_VOID
const BG_SURFACE     := CyberTheme.BG_SURFACE
const ACCENT_CYAN    := CyberTheme.ACCENT_CYAN
const ACCENT_CYAN_L  := CyberTheme.ACCENT_CYAN_L
const ACCENT_MAGENTA := CyberTheme.ACCENT_MAGENTA
const ACCENT_MAGENTA_L := CyberTheme.ACCENT_MAGENTA_L
const ACCENT_GOLD    := CyberTheme.ACCENT_GOLD
const ACCENT_GREEN   := CyberTheme.ACCENT_GREEN
const ACCENT_RED     := CyberTheme.ACCENT_RED
const TEXT_INK       := CyberTheme.TEXT_INK
const TEXT_DIM       := CyberTheme.TEXT_DIM
const TEXT_FAINT     := CyberTheme.TEXT_FAINT

const ANIM_FPS    := 8.0
const ACCENT_AMBER := CyberTheme.ACCENT_AMBER

## Einheitliche Darstellungshöhe der Carousel-Sprites (in px, bezogen auf die
## opake Bounding-Box). Aktive Karte größer, Seitenkarten kleiner. Bewusst
## kompakt gehalten — die Sprites müssen nicht das ganze Kartenframe füllen.
const CAROUSEL_ACTIVE_H := 265.0
const CAROUSEL_SIDE_H   := 180.0
## Alpha-Schwelle + Scan-Schrittweite für die Bounding-Box-Ermittlung.
const _BBOX_ALPHA_MIN := 0.30
const _BBOX_SCAN_STEP := 2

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
	"toaster_arm":               "res://assets/ui/weapon_icons_extracted/weapon_icons1_01.png",
	"der_locher":                "res://assets/ui/weapon_icons_extracted/weapon_icons1_02.png",
	"gas9":                      "res://assets/ui/weapon_icons_extracted/weapon_icons1_03.png",
	"kettensaegen_regenschirm":  "res://assets/ui/weapon_icons_extracted/weapon_icons1_04.png",
	"improvisiertes_taschenmesser": "res://assets/ui/weapon_icons_extracted/weapon_icons1_05.png",
	"der_wischmopp":             "res://assets/ui/weapon_icons_extracted/weapon_icons1_06.png",
	"aktenkoffer":               "res://assets/ui/weapon_icons_extracted/weapon_icons1_07.png",
	"kabel_peitsche":            "res://assets/ui/weapon_icons_extracted/weapon_icons1_08.png",
	"schluesselband_des_ruins":  "res://assets/ui/weapon_icons_extracted/weapon_icons1_13.png",
	"mikrowelle":                "res://assets/ui/weapon_icons_extracted/weapon_icons1_14.png",
	"kaffeekanne_flammenwerfer": "res://assets/ui/weapon_icons_extracted/weapon_icons1_15.png",
	"co2_feuerloescher":         "res://assets/ui/weapon_icons_extracted/weapon_icons1_16.png",
	"compliance_megaphon":       "res://assets/ui/weapon_icons_extracted/weapon_icons1_17.png",
	"dauer_praesentation":       "res://assets/ui/weapon_icons_extracted/weapon_icons1_18.png",
	"buro_tacker":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_01.png",
	"staplerpistole":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_02.png",
	"staubsauger":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_03.png",
	"biohazard_spitter":         "res://assets/ui/weapon_icons_extracted/weapon_icons2_04.png",
	"grease_gun":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_06.png",
	"locher_shotgun":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_07.png",
	"fallakte":                  "res://assets/ui/weapon_icons_extracted/weapon_icons2_08.png",
	"papier_shuriken":           "res://assets/ui/weapon_icons_extracted/weapon_icons2_09.png",
	"pager_bombe":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_11.png",
	"usb_granate":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_12.png",
	"powerpoint":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_14.png",
	"spreadsheet":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_16.png",
	"meeting_protokoll":         "res://assets/ui/weapon_icons_extracted/weapon_icons2_17.png",
	"mainframe_stab":            "res://assets/ui/weapon_icons_extracted/weapon_icons2_20.png",
	"ping":                      "res://assets/ui/weapon_icons_extracted/weapon_icons2_22.png",
	"redacted_file":             "res://assets/ui/weapon_icons_extracted/weapon_icons2_23.png",
	"ausbildungsleiter":         "res://assets/ui/weapon_icons_extracted/weapon_icons2_25.png",
	"automatische_heftmaschine": "res://assets/ui/weapon_icons_extracted/weapon_icon_automatische_heftmaschine.png",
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
var _card_bgs:     Array = []
var _anim_atlases: Array = []

# Animation state
var _anim_timer: float = 0.0
var _anim_frame: int   = 0

# Rechtes Panel — Charakter
var _lbl_name:         Label = null
var _lbl_bio:          Label = null
var _lbl_passive_name: Label = null
var _lbl_passive_desc: Label = null
var _lbl_hp:           Label = null
var _lbl_spd:          Label = null
var _lbl_atk:          Label = null
var _lbl_crit:         Label = null
var _lbl_armor:        Label = null
var _lbl_flavor:       Label = null
var _lbl_lock:         Label = null
var _start_btn:        Button = null

# Rechtes Panel — Waffe
var _wpn_icon:       TextureRect = null
var _lbl_wpn_name:   Label = null
var _lbl_wpn_proj:   Label = null
var _lbl_wpn_rate:   Label = null
var _lbl_wpn_dmg:    Label = null
var _lbl_wpn_status: Label = null


func _ready() -> void:
	# R2-LOAD-01: Spritesheet-/Card-Texturen nur einmal pro Sitzung in den
	# statischen Cache laden. Loads sind vergleichsweise günstig (Ressourcen sind
	# i.d.R. ohnehin gecached); der teure Teil ist der BBox-Scan, der unten
	# deferred läuft, damit das erste Öffnen nicht hart blockiert.
	if SPRITESHEETS.is_empty():
		for data: CharacterData in CHARACTERS:
			if not data:
				push_warning("CharacterSelect: null CharacterData in CHARACTERS array")
				continue
			if data.spritesheet_path != "":
				var tex: Texture2D = load(data.spritesheet_path)
				if tex:
					SPRITESHEETS[data.character_id] = tex
				else:
					push_warning("CharacterSelect: spritesheet missing: %s" % data.spritesheet_path)
			if data.card_sprite_path != "":
				var tex: Texture2D = load(data.card_sprite_path)
				if tex:
					_portrait_textures[data.character_id] = tex
				else:
					push_warning("CharacterSelect: card sprite missing: %s" % data.card_sprite_path)

	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w

	# UI zuerst aufbauen + anzeigen. Solange die präzise BBox fehlt, greift in
	# _refresh()/_frame_region() der Full-Frame-Fallback (Rect2i()) — Crop ist dann
	# noch grob, verfeinert sich nach dem deferred Scan via _refresh().
	_build_ui()
	_refresh()

	# R2-LOAD-01: teuren BBox-Scan EINMAL pro Sitzung NACH dem ersten Frame
	# nachziehen, damit der Screen sofort erscheint (kein mehrere-100ms-Hitch).
	# Guard über _content_bbox.is_empty() statt eines separaten Flags: falls die
	# Instanz vor dem deferred Scan zerstört wird (sofortiges Wegnavigieren),
	# bleibt _content_bbox leer und das nächste Öffnen stößt den Scan erneut an.
	if _content_bbox.is_empty():
		_compute_all_bboxes_deferred.call_deferred()


## Nachgezogener Einmal-Scan aller Content-Bounding-Boxen (R2-LOAD-01).
## Läuft deferred, also nach dem ersten sichtbaren Frame. Danach ein _refresh(),
## damit sich der Carousel-Crop von Full-Frame auf die präzise BBox verfeinert.
func _compute_all_bboxes_deferred() -> void:
	for data: CharacterData in CHARACTERS:
		if not data:
			continue
		var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
		if sheet:
			_content_bbox[data.character_id] = _compute_content_bbox(sheet, data)
	# Instanz kann zwischen call_deferred und Ausführung weg sein (Szenenwechsel).
	if is_inside_tree():
		_refresh()


func _process(delta: float) -> void:
	_anim_timer += delta
	if _anim_timer >= 1.0 / ANIM_FPS:
		_anim_timer = 0.0
		_anim_frame += 1
		_update_anim_frames()


func _unhandled_input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if event.is_action_pressed("ui_left") or (key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_A):
		_nav(-1)
	elif event.is_action_pressed("ui_right") or (key_event and key_event.pressed and not key_event.echo and key_event.keycode == KEY_D):
		_nav(1)
	elif event.is_action_pressed("ui_cancel"):
		_go_back()
	elif event.is_action_pressed("ui_accept"):
		_on_start()


func _nav(dir: int) -> void:
	_idx = (_idx + dir + CHARACTERS.size()) % CHARACTERS.size()
	_anim_frame = 0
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
	bg.sheet = _CHAR_BG_SHEET
	bg.hframes = 3
	bg.vframes = 3
	bg.total_frames = 9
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

	# DBG-Button (oben links) — nur im Debug-Build, sonst totes Fokus-Ziel im Release
	if OS.is_debug_build():
		_build_dbg_button()

	# Titelzeile — CyberTitleHeader-Szene
	var title_header := preload("res://scenes/ui/CyberTitleHeader.tscn").instantiate()
	title_header.anchor_left   = 0.0; title_header.anchor_top    = 0.0
	title_header.anchor_right  = 1.0; title_header.anchor_bottom = 0.0
	title_header.offset_left   = 0;   title_header.offset_right  = 0
	title_header.offset_top    = 4;   title_header.offset_bottom = 94
	_ui_root.add_child(title_header)

	# Haupt-Split: Carousel links, Info-Panel rechts
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	split.anchor_left   = 0.0; split.anchor_top    = 0.0
	split.anchor_right  = 1.0; split.anchor_bottom = 1.0
	split.offset_left   = 24;  split.offset_right  = -106
	split.offset_top    = 100; split.offset_bottom = -84
	_ui_root.add_child(split)

	_build_left_panel(split)
	_build_right_panel(split)

	# Footer: Zurück links, Start rechts
	var footer := HBoxContainer.new()
	footer.anchor_left   = 0.0; footer.anchor_top    = 1.0
	footer.anchor_right  = 1.0; footer.anchor_bottom = 1.0
	footer.offset_left   = 24;  footer.offset_right  = -24
	footer.offset_top    = -110; footer.offset_bottom = -38
	_ui_root.add_child(footer)

	_build_back_btn(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	_build_start_btn(footer)

	# CRT overlay (deaktiviert)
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

	if OS.is_debug_build():
		_build_debug_panel()


func _build_dbg_button() -> void:
	_dbg_toggle_btn = Button.new()
	_dbg_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dbg_toggle_btn.text = "[DBG]"
	_dbg_toggle_btn.flat = true
	_dbg_toggle_btn.add_theme_font_override("font", JETBRAINS)
	_dbg_toggle_btn.add_theme_font_size_override("font_size", 14)
	_dbg_toggle_btn.add_theme_color_override("font_color",       ACCENT_AMBER)
	_dbg_toggle_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var tb_sb := _empty_sb(8, 6)
	_dbg_toggle_btn.add_theme_stylebox_override("normal",  tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("hover",   tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("focus",   tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("pressed", tb_sb)
	_dbg_toggle_btn.anchor_left   = 0.0; _dbg_toggle_btn.anchor_top    = 0.0
	_dbg_toggle_btn.anchor_right  = 0.0; _dbg_toggle_btn.anchor_bottom = 0.0
	_dbg_toggle_btn.offset_left   = 8;   _dbg_toggle_btn.offset_top    = 8
	_dbg_toggle_btn.offset_right  = 80;  _dbg_toggle_btn.offset_bottom = 40
	_ui_root.add_child(_dbg_toggle_btn)


func _build_back_btn(footer: HBoxContainer) -> void:
	var back_btn := Button.new()
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_btn.custom_minimum_size = Vector2(260, 64)
	back_btn.text = Loc.t("CHAR_SELECT_BACK")
	back_btn.add_theme_font_override("font", ORBITRON)
	back_btn.add_theme_font_size_override("font_size", 26)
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
	back_btn.add_theme_stylebox_override("focus",   StyleBoxEmpty.new())
	back_btn.add_theme_color_override("font_color",         ACCENT_MAGENTA)
	back_btn.add_theme_color_override("font_hover_color",   Color.WHITE)
	back_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	back_btn.pressed.connect(_go_back)
	footer.add_child(back_btn)


func _build_start_btn(footer: HBoxContainer) -> void:
	_start_btn = Button.new()
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_start_btn.custom_minimum_size = Vector2(260, 64)
	_start_btn.text = Loc.t("CHAR_SELECT_START")
	_start_btn.add_theme_font_override("font", ORBITRON)
	_start_btn.add_theme_font_size_override("font_size", 26)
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
	_start_btn.add_theme_stylebox_override("focus",    StyleBoxEmpty.new())
	_start_btn.add_theme_color_override("font_color",          ACCENT_MAGENTA)
	_start_btn.add_theme_color_override("font_hover_color",    Color.WHITE)
	_start_btn.add_theme_color_override("font_pressed_color",  Color.WHITE)
	_start_btn.add_theme_color_override("font_disabled_color", TEXT_FAINT)
	_start_btn.pressed.connect(_on_start)
	footer.add_child(_start_btn)


func _build_left_panel(split: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 0)
	split.add_child(left)

	# Control-Wrapper: ermöglicht Overlay der Nav-Buttons auf den Seiten
	var carousel_ctrl := Control.new()
	carousel_ctrl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel_ctrl.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	carousel_ctrl.clip_contents = false
	left.add_child(carousel_ctrl)

	# CarouselGroundShadow — breite weiche Ellipse unter allen drei Karten
	var gsm := ShaderMaterial.new()
	gsm.shader = GROUND_SHADOW_SHADER
	gsm.resource_local_to_scene = true
	gsm.set_shader_parameter("shadow_color",      Color(0.04, 0.00, 0.08, 0.55))
	gsm.set_shader_parameter("cyan_tint",         Color(0.00, 0.75, 0.90, 0.08))
	gsm.set_shader_parameter("softness",          0.55)
	gsm.set_shader_parameter("horizontal_scale",  2.8)
	gsm.set_shader_parameter("vertical_scale",    0.85)
	gsm.set_shader_parameter("intensity",         0.60)
	var ground_shadow := ColorRect.new()
	ground_shadow.name         = "CarouselGroundShadow"
	ground_shadow.color        = Color(0, 0, 0, 0)
	ground_shadow.material     = gsm
	ground_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ground_shadow.z_index      = -1
	ground_shadow.anchor_left   = 0.0;  ground_shadow.anchor_right  = 1.0
	ground_shadow.anchor_top    = 0.68; ground_shadow.anchor_bottom = 0.88
	carousel_ctrl.add_child(ground_shadow)

	# SelectedCharacterShadow — schmaler, leicht magenta, unter der aktiven Karte
	var ssm := ShaderMaterial.new()
	ssm.shader = GROUND_SHADOW_SHADER
	ssm.resource_local_to_scene = true
	ssm.set_shader_parameter("shadow_color",      Color(0.12, 0.00, 0.10, 0.45))
	ssm.set_shader_parameter("cyan_tint",         Color(1.00, 0.10, 0.80, 0.06))
	ssm.set_shader_parameter("softness",          0.50)
	ssm.set_shader_parameter("horizontal_scale",  2.2)
	ssm.set_shader_parameter("vertical_scale",    0.75)
	ssm.set_shader_parameter("intensity",         0.50)
	var sel_shadow := ColorRect.new()
	sel_shadow.name         = "SelectedCharacterShadow"
	sel_shadow.color        = Color(0, 0, 0, 0)
	sel_shadow.material     = ssm
	sel_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sel_shadow.z_index      = -1
	sel_shadow.anchor_left   = 0.28; sel_shadow.anchor_right  = 0.74
	sel_shadow.anchor_top    = 0.73; sel_shadow.anchor_bottom = 0.83
	carousel_ctrl.add_child(sel_shadow)

	# Karten einzeln anker-positioniert, damit sie in die Hintergrundframes passen.
	# Anker-Zentren (rel. carousel_ctrl-Breite) basieren auf Viewport 2404px:
	#   Albune=0.254, Klaus=0.512, Roxy=0.738
	var card_wrap := Control.new()
	card_wrap.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	card_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carousel_ctrl.add_child(card_wrap)

	const SLOT_ANCHOR_X: Array   = [0.254, 0.500, 0.733]
	const SLOT_HALF_W:   Array   = [92,    142,   92]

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
		center.add_child(slot.card)

		_portraits.append(slot.portrait)
		_name_lbls.append(slot.name_lbl)
		_lock_lbls.append(slot.lock_lbl)
		_card_bgs.append(slot.card)
		_anim_atlases.append(null)

	# Nav-Buttons als Overlay auf linker/rechter Seite des Karussells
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

	# Gradient-Schatten am unteren Rand des Karussells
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
				Color(0.0, 0.0, 0.02, t * 0.45))
	)
	shadow.resized.connect(shadow.queue_redraw)

	# Subtile Breathing-Animation auf dem Blob-Shadow (intensity 0.55 ↔ 0.65, 2.2 s, Sine)
	var breathe := ground_shadow.create_tween()
	breathe.set_loops()
	breathe.tween_property(ground_shadow, "material:shader_parameter/intensity", 0.65, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(ground_shadow, "material:shader_parameter/intensity", 0.55, 1.1) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	# Hint-Zeile unter dem Karussell
	var hint_row := HBoxContainer.new()
	hint_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hint_row.custom_minimum_size = Vector2(0, 56)
	left.add_child(hint_row)

	var hint := _lbl(Loc.t("CHAR_SELECT_HINT"), 17, TEXT_DIM, JETBRAINS)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	hint_row.add_child(hint)


func _build_right_panel(split: HBoxContainer) -> void:
	var right: Container = ChamferPanel.new()
	right.custom_minimum_size = Vector2(740, 0)
	right.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.bg_color     = Color(0.0, 0.0, 0.0, 0.0)
	right.border_color = Color(0.0, 0.0, 0.0, 0.0)
	right.border_width = 0.0
	right.chamfer      = 12.0
	right.content_margin_left   = 22; right.content_margin_right  = 22
	right.content_margin_top    = 28; right.content_margin_bottom = 18
	split.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rv.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(rv)

	# ── 8.1 Header: Name + Dots ──
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 4)
	rv.add_child(header_row)

	_lbl_name = _lbl("", 28, ACCENT_MAGENTA, ORBITRON)
	_lbl_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header_row.add_child(_lbl_name)

	var dots := _lbl("...........", 15, Color(ACCENT_CYAN.r, ACCENT_CYAN.g, ACCENT_CYAN.b, 0.4), MONO)
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	dots.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(dots)

	rv.add_child(_sp(3))

	# ── 8.2 Bio + Passiv ──
	_lbl_bio = _lbl("", 17, TEXT_INK, RAJDHANI)
	_lbl_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_bio)

	rv.add_child(_sp(5))

	_lbl_passive_name = _lbl("", 15, ACCENT_CYAN_L, MONO)
	rv.add_child(_lbl_passive_name)

	_lbl_passive_desc = _lbl("", 15, TEXT_DIM, RAJDHANI)
	_lbl_passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_passive_desc)

	rv.add_child(_sp(6))
	rv.add_child(_sep())
	rv.add_child(_sp(5))

	# ── 8.3 Stats ──
	_lbl_hp    = _add_stat_row(rv, "HP")
	_lbl_spd   = _add_stat_row(rv, "SPEED")
	_lbl_atk   = _add_stat_row(rv, "DMG")
	_lbl_crit  = _add_stat_row(rv, "CRIT CHANCE")
	_lbl_armor = _add_stat_row(rv, "ARMOR")

	rv.add_child(_sp(5))
	rv.add_child(_sep())
	rv.add_child(_sp(41))

	# ── 8.4 Waffen-Section ──
	var wpn_header := HBoxContainer.new()
	wpn_header.add_theme_constant_override("separation", 8)
	rv.add_child(wpn_header)

	var wpn_title := _lbl("STANDARD-WAFFE", 17, ACCENT_MAGENTA, ORBITRON)
	wpn_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wpn_header.add_child(wpn_title)

	var wpn_line := ColorRect.new()
	wpn_line.color = Color(ACCENT_MAGENTA.r, ACCENT_MAGENTA.g, ACCENT_MAGENTA.b, 0.45)
	wpn_line.custom_minimum_size = Vector2(0, 1)
	wpn_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wpn_line.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	wpn_header.add_child(wpn_line)

	rv.add_child(_sp(7))

	var wpn_row := HBoxContainer.new()
	wpn_row.add_theme_constant_override("separation", 12)
	rv.add_child(wpn_row)

	_wpn_icon = TextureRect.new()
	_wpn_icon.custom_minimum_size = Vector2(64, 64)
	_wpn_icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_wpn_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wpn_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wpn_row.add_child(_wpn_icon)

	var wpn_vbox := VBoxContainer.new()
	wpn_vbox.add_theme_constant_override("separation", 2)
	wpn_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wpn_row.add_child(wpn_vbox)

	_lbl_wpn_name = _lbl("", 18, ACCENT_MAGENTA, ORBITRON)
	_lbl_wpn_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wpn_vbox.add_child(_lbl_wpn_name)

	wpn_vbox.add_child(_sp(3))

	_lbl_wpn_proj   = _add_weapon_stat_row(wpn_vbox, "PROJEKTIL")
	_lbl_wpn_rate   = _add_weapon_stat_row(wpn_vbox, "FEUERRATE")
	_lbl_wpn_dmg    = _add_weapon_stat_row(wpn_vbox, "SCHADEN")
	_lbl_wpn_status = _add_weapon_stat_row(wpn_vbox, "STATUS")

	rv.add_child(_sp(7))
	rv.add_child(_sep_color(ACCENT_MAGENTA, 0.4))
	rv.add_child(_sp(5))

	# ── 8.5 Flavor-Text ──
	_lbl_flavor = _lbl("", 15, TEXT_DIM, RAJDHANI)
	_lbl_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_flavor)

	rv.add_child(_sp(4))

	_lbl_lock = _lbl("", 16, ACCENT_RED, MONO)
	_lbl_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_lock)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(flex)


# ── Refresh ────────────────────────────────────────────────────────────────────

func _refresh() -> void:
	var n := CHARACTERS.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]

	for i in 3:
		var data: CharacterData = CHARACTERS[indices[i]]
		var is_active  := i == 1
		var unlocked   := _is_unlocked(data)

		var atlas := _make_atlas(data, 0)
		_anim_atlases[i] = atlas
		_portraits[i].texture  = atlas
		_portraits[i].modulate = Color.WHITE if unlocked else Color(0.3, 0.3, 0.35)

		# Größennormalisierung: alle Sprites auf eine einheitliche Höhe bringen
		# (Box-Aspect == Content-Aspect -> KEEP_ASPECT füllt exakt -> gleiche Höhe).
		var bb: Rect2i = _content_bbox.get(data.character_id, Rect2i())
		var aspect := 0.7
		if bb.size.y > 0:
			aspect = float(bb.size.x) / float(bb.size.y)
		elif atlas:
			var ts := atlas.get_size()
			if ts.y > 0.0:
				aspect = ts.x / ts.y
		aspect = clampf(aspect, 0.35, 1.15)
		var th: float = CAROUSEL_ACTIVE_H if is_active else CAROUSEL_SIDE_H
		_portraits[i].custom_minimum_size = Vector2(th * aspect, th)

		if unlocked:
			_name_lbls[i].text = data.character_name.to_upper()
			_name_lbls[i].add_theme_color_override(
				"font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)
			_lock_lbls[i].visible = false
		else:
			_name_lbls[i].text = Loc.t("CHAR_SELECT_LOCKED")
			_name_lbls[i].add_theme_color_override("font_color", ACCENT_RED)
			var progress := _get_unlock_progress(data.character_id)
			if progress != "":
				_lock_lbls[i].text    = progress
				_lock_lbls[i].visible = true
			else:
				_lock_lbls[i].visible = false

		var panel: Object = _card_bgs[i]
		panel.call("queue_redraw")

	var d: CharacterData = CHARACTERS[_idx]

	# Charakter-Stats
	_lbl_name.text  = d.character_name.to_upper()
	_lbl_bio.text   = d.description
	_lbl_hp.text    = str(d.max_health)
	_lbl_spd.text   = str(d.movement_speed)
	_lbl_atk.text   = str(d.base_damage)
	_lbl_crit.text  = "%.0f%%" % (d.crit_chance * 100.0)
	_lbl_armor.text = str(int(d.armor))

	# Passiv
	var pid     := d.passive_ability_id
	var ploc    := "PASSIVE_" + pid.to_upper()
	var pdesc   := Loc.t(ploc)
	_lbl_passive_name.text = "// " + pid.replace("_", " ").to_upper()
	_lbl_passive_desc.text = pdesc if pdesc != ploc else ""

	# Waffe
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

	# Flavor-Text
	if _lbl_flavor:
		_lbl_flavor.text = Loc.t("FLAVOR_" + d.character_id.to_upper())

	# Lock-Status
	var cur_unlocked := _is_unlocked(d)
	if not cur_unlocked:
		var progress := _get_unlock_progress(d.character_id)
		var req := d.unlock_requirement
		_lbl_lock.text = "// locked  --  " + req + ("  " + progress if progress != "" else "")
	else:
		_lbl_lock.text = ""
	_start_btn.disabled = not cur_unlocked


func _update_anim_frames() -> void:
	var n := CHARACTERS.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]
	for i in 3:
		var atlas := _anim_atlases[i] as AtlasTexture
		if not atlas:
			continue
		var data: CharacterData = CHARACTERS[indices[i]]
		var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
		if not sheet:
			continue
		if data.sprite_hframes <= 0 or data.sprite_vframes <= 0:
			continue
		atlas.region = _frame_region(data, _anim_frame)


# ── Helpers ────────────────────────────────────────────────────────────────────

class CarouselSlot:
	var card:     Container
	var portrait: TextureRect
	var name_lbl: Label
	var lock_lbl: Label


func _make_slot(is_active: bool) -> CarouselSlot:
	var slot := CarouselSlot.new()
	var card: Container = ChamferPanel.new()
	card.bg_color     = Color(0.0, 0.0, 0.0, 0.0)
	card.border_color = Color(0.0, 0.0, 0.0, 0.0)
	card.border_width = 0.0
	card.chamfer      = 10.0
	card.content_margin_left   = 12; card.content_margin_right  = 12
	card.content_margin_top    = 12; card.content_margin_bottom = 10
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.modulate = Color.WHITE if is_active else Color(1, 1, 1, 0.55)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(260, 360) if is_active else Vector2(160, 215)
	portrait.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(portrait)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", ORBITRON)
	name_lbl.add_theme_font_size_override("font_size", 18 if is_active else 15)
	name_lbl.add_theme_color_override("font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	var lock_lbl := Label.new()
	lock_lbl.add_theme_font_override("font", MONO)
	lock_lbl.add_theme_font_size_override("font_size", 14 if is_active else 13)
	lock_lbl.add_theme_color_override("font_color", ACCENT_RED)
	lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_lbl.visible = false
	vbox.add_child(lock_lbl)

	slot.card = card; slot.portrait = portrait
	slot.name_lbl = name_lbl; slot.lock_lbl = lock_lbl
	return slot


func _add_stat_row(parent: VBoxContainer, label: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label, 16, TEXT_DIM, MONO)
	key.custom_minimum_size = Vector2(96, 0)
	row.add_child(key)
	var val := _lbl("--", 16, ACCENT_CYAN, MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _add_weapon_stat_row(parent: VBoxContainer, label: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label, 15, TEXT_DIM, MONO)
	key.custom_minimum_size = Vector2(86, 0)
	row.add_child(key)
	var val := _lbl("--", 15, ACCENT_CYAN, MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _status_label(w: WeaponData) -> String:
	if not w or not w.status_effect:
		return "—"
	match w.status_effect.status_type:
		StatusEffectData.StatusType.BURNING:     return "Brand"
		StatusEffectData.StatusType.TOXIC:       return "Giftig"
		StatusEffectData.StatusType.FROZEN:      return "Gefroren"
		StatusEffectData.StatusType.OVERCLOCKED: return "Übertaktet"
		StatusEffectData.StatusType.CORRUPTED:   return "Korrupt"
		StatusEffectData.StatusType.SLOWED:      return "Verlangsamt"
		StatusEffectData.StatusType.WEAKENED:    return "Geschwächt"
		StatusEffectData.StatusType.SILENCED:    return "Stumm"
		StatusEffectData.StatusType.MARKED:      return "Markiert"
		StatusEffectData.StatusType.BLEED:       return "Blutend"
		StatusEffectData.StatusType.CONFUSED:    return "Verwirrt"
	return "—"


func _make_atlas(data: CharacterData, frame: int) -> Texture2D:
	var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
	if sheet:
		var atlas := AtlasTexture.new()
		atlas.atlas  = sheet
		atlas.region = _frame_region(data, frame)
		return atlas
	return _portrait_textures.get(data.character_id, null) as Texture2D


## Region eines Frames, getrimmt auf die opake Bounding-Box des Charakters
## (frame-lokal, stabil über alle Frames -> kein Größen-/Positions-Jitter).
func _frame_region(data: CharacterData, frame: int) -> Rect2:
	var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
	var fw := float(sheet.get_width())  / float(data.sprite_hframes)
	var fh := float(sheet.get_height()) / float(data.sprite_vframes)
	var total := data.sprite_total_frames if data.sprite_total_frames > 0 else data.sprite_hframes
	var f := frame % total
	var col := f % data.sprite_hframes
	@warning_ignore("integer_division")
	var row := f / data.sprite_hframes
	var bb: Rect2i = _content_bbox.get(data.character_id, Rect2i(0, 0, int(fw), int(fh)))
	return Rect2(col * fw + bb.position.x, row * fh + bb.position.y, bb.size.x, bb.size.y)


## Union der opaken Bounding-Boxen aller Frames in frame-lokalen Koordinaten.
## Einmalig beim Laden — schneidet transparenten Rand weg, damit alle Charaktere
## auf eine einheitliche Höhe normalisiert werden können.
func _compute_content_bbox(sheet: Texture2D, data: CharacterData) -> Rect2i:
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
	# 1 Scan-Schritt Sicherheitsrand, auf das Frame geklemmt.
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
		&"unit_404":
			return "[%d/3]" % mini(mp.total_bosses_killed, 3)
		&"dr_fleisch":
			return "[%d/50]" % mini(mp.map_quest_elites_killed, 50)
		&"robert":
			return "[%d/50]" % mini(mp.map_quest_zones_completed, 50)
		&"albune":
			return "[%d/100]" % mini(mp.map_quest_chests_opened, 100)
		&"ingrid":
			return "[%d/50]" % mini(mp.ally_kills_lifetime, 50)
		&"kosta":
			return "[%d/5]" % mini(mp.runs_completed, 5)
		&"sabine":
			return "[%d/5]" % mini(mp.total_bosses_killed, 5)
		&"jurgen":
			return "[%d/15]" % mini(mp.event_rooms_completed, 15)
		&"null":
			return "[%d/9]" % mini(mp.characters_won_with.size(), 9)
	return ""


func _on_start() -> void:
	var data: CharacterData = CHARACTERS[_idx]
	if not _is_unlocked(data):
		return
	if GameManager:
		GameManager.selected_character = data
	if GameManager and GameManager.game_mode == "endless":
		# LOAD-401: Endless-Start lädt direkt eine schwere Arena → threaded.
		GameManager.transition_to_scene("res://scenes/arenas/main.tscn")
		return
	# Biome-Select ist ein leichtes UI-Menü → synchron.
	get_tree().change_scene_to_file("res://scenes/ui/biome_select.tscn")


func _go_back() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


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
	return _sep_color(ACCENT_CYAN, 0.28)


func _sep_color(color: Color, alpha: float = 1.0) -> HSeparator:
	var s := HSeparator.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color.r, color.g, color.b, alpha)
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 0.0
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
	b.add_theme_font_size_override("font_size", 28)
	b.add_theme_color_override("font_color",       TEXT_DIM)
	b.add_theme_color_override("font_hover_color", ACCENT_CYAN)
	var sb := _empty_sb(12, 4)
	b.add_theme_stylebox_override("normal",  sb)
	b.add_theme_stylebox_override("focus",   sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("hover",   sb)
	return b


# ── Debug Panel (Editor/Debug-Builds only) ─────────────────────────────────────

func _build_debug_panel() -> void:
	var panel_bg := StyleBoxFlat.new()
	panel_bg.bg_color = Color(0.05, 0.06, 0.08, 0.96)
	panel_bg.border_color = ACCENT_AMBER
	panel_bg.set_border_width_all(1)
	panel_bg.set_corner_radius_all(4)
	panel_bg.content_margin_left   = 14; panel_bg.content_margin_right  = 14
	panel_bg.content_margin_top    = 12; panel_bg.content_margin_bottom = 12

	_dbg_panel = PanelContainer.new()
	_dbg_panel.add_theme_stylebox_override("panel", panel_bg)
	_dbg_panel.anchor_left   = 0.0; _dbg_panel.anchor_top    = 1.0
	_dbg_panel.anchor_right  = 0.0; _dbg_panel.anchor_bottom = 1.0
	_dbg_panel.offset_left   = 8;   _dbg_panel.offset_top    = -560
	_dbg_panel.offset_right  = 340; _dbg_panel.offset_bottom = -40
	_dbg_panel.visible = false
	_ui_root.add_child(_dbg_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_dbg_panel.add_child(vbox)

	var hdr := Label.new()
	hdr.text = "// DEBUG OVERRIDE"
	hdr.add_theme_font_override("font", JETBRAINS)
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.add_theme_color_override("font_color", ACCENT_AMBER)
	vbox.add_child(hdr)

	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color(ACCENT_AMBER.r, ACCENT_AMBER.g, ACCENT_AMBER.b, 0.3))
	vbox.add_child(sep)

	var char_lbl := Label.new()
	char_lbl.text = "CHARACTER"
	char_lbl.add_theme_font_override("font", JETBRAINS)
	char_lbl.add_theme_font_size_override("font_size", 10)
	char_lbl.add_theme_color_override("font_color", TEXT_DIM)
	vbox.add_child(char_lbl)

	_dbg_char_dd = OptionButton.new()
	_dbg_char_dd.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dbg_char_dd.add_theme_font_override("font", JETBRAINS)
	_dbg_char_dd.add_theme_font_size_override("font_size", 12)
	_dbg_char_dd.add_item("[current]", 0)
	for i: int in CHARACTERS.size():
		_dbg_char_dd.add_item(CHARACTERS[i].character_id, i + 1)
	vbox.add_child(_dbg_char_dd)

	var sep2 := HSeparator.new()
	sep2.add_theme_color_override("color", Color(ACCENT_AMBER.r, ACCENT_AMBER.g, ACCENT_AMBER.b, 0.3))
	vbox.add_child(sep2)

	var biome_lbl := Label.new()
	biome_lbl.text = "BIOM / ARENA"
	biome_lbl.add_theme_font_override("font", JETBRAINS)
	biome_lbl.add_theme_font_size_override("font_size", 10)
	biome_lbl.add_theme_color_override("font_color", TEXT_DIM)
	vbox.add_child(biome_lbl)

	_dbg_biome_dd = OptionButton.new()
	_dbg_biome_dd.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dbg_biome_dd.add_theme_font_override("font", JETBRAINS)
	_dbg_biome_dd.add_theme_font_size_override("font_size", 12)
	_dbg_biome_dd.add_item("[current / normal flow]", 0)
	if RunManager:
		for i: int in RunManager.ARENA_NAMES.size():
			_dbg_biome_dd.add_item("%d — %s" % [i + 1, RunManager.ARENA_NAMES[i]], i + 1)
	vbox.add_child(_dbg_biome_dd)

	var sep2b := HSeparator.new()
	sep2b.add_theme_color_override("color", Color(ACCENT_AMBER.r, ACCENT_AMBER.g, ACCENT_AMBER.b, 0.3))
	vbox.add_child(sep2b)

	var wpn_lbl := Label.new()
	wpn_lbl.text = "WAFFEN (max 3, leer = Starter)"
	wpn_lbl.add_theme_font_override("font", JETBRAINS)
	wpn_lbl.add_theme_font_size_override("font_size", 10)
	wpn_lbl.add_theme_color_override("font_color", TEXT_DIM)
	vbox.add_child(wpn_lbl)

	_dbg_weapon_dds.clear()
	for slot_i in 3:
		var dd := OptionButton.new()
		dd.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		dd.add_theme_font_override("font", JETBRAINS)
		dd.add_theme_font_size_override("font_size", 11)
		dd.add_item("[slot %d — leer]" % (slot_i + 1), 0)
		for wi: int in ALL_WEAPON_IDS.size():
			dd.add_item(ALL_WEAPON_IDS[wi], wi + 1)
		_dbg_weapon_dds.append(dd)
		vbox.add_child(dd)

	var sep3 := HSeparator.new()
	sep3.add_theme_color_override("color", Color(ACCENT_AMBER.r, ACCENT_AMBER.g, ACCENT_AMBER.b, 0.3))
	vbox.add_child(sep3)

	var pw_lbl := Label.new()
	pw_lbl.text = "POWERUPS (auswählen + Anzahl)"
	pw_lbl.add_theme_font_override("font", JETBRAINS)
	pw_lbl.add_theme_font_size_override("font_size", 10)
	pw_lbl.add_theme_color_override("font_color", TEXT_DIM)
	vbox.add_child(pw_lbl)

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
		cb.add_theme_font_override("font", JETBRAINS)
		cb.add_theme_font_size_override("font_size", 10)
		cb.add_theme_color_override("font_color", TEXT_DIM)
		cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(cb)
		var sp := SpinBox.new()
		sp.min_value = 1; sp.max_value = 10; sp.step = 1; sp.value = 1
		sp.custom_minimum_size = Vector2(56, 0)
		sp.visible = false
		sp.add_theme_font_override("font", JETBRAINS)
		sp.add_theme_font_size_override("font_size", 10)
		cb.toggled.connect(func(pressed: bool) -> void: sp.visible = pressed)
		row.add_child(sp)
		pw_vbox.add_child(row)
		_dbg_powerup_rows.append({"check": cb, "spin": sp, "id": str(ug.get("id", ""))})

	var apply_btn := Button.new()
	apply_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	apply_btn.text = "> START (DEBUG)"
	apply_btn.add_theme_font_override("font", JETBRAINS)
	apply_btn.add_theme_font_size_override("font_size", 13)
	apply_btn.add_theme_color_override("font_color", ACCENT_AMBER)
	apply_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var ab_sb := StyleBoxFlat.new()
	ab_sb.bg_color = Color(0.12, 0.07, 0.01, 0.9)
	ab_sb.border_color = ACCENT_AMBER
	ab_sb.set_border_width_all(1)
	ab_sb.set_corner_radius_all(3)
	ab_sb.content_margin_left = 10; ab_sb.content_margin_right  = 10
	ab_sb.content_margin_top  = 8;  ab_sb.content_margin_bottom = 8
	apply_btn.add_theme_stylebox_override("normal", ab_sb)
	apply_btn.pressed.connect(_on_debug_start)
	vbox.add_child(apply_btn)

	# ── RESET / UNLOCK ALL ──
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 8)
	vbox.add_child(meta_row)

	var unlock_btn := Button.new()
	unlock_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	unlock_btn.text = "UNLOCK ALL"
	unlock_btn.add_theme_font_override("font", JETBRAINS)
	unlock_btn.add_theme_font_size_override("font_size", 12)
	unlock_btn.add_theme_color_override("font_color", Color(0.2, 1.0, 0.3))
	var ub_sb := ab_sb.duplicate() as StyleBoxFlat
	ub_sb.border_color = Color(0.2, 1.0, 0.3)
	unlock_btn.add_theme_stylebox_override("normal", ub_sb)
	unlock_btn.pressed.connect(func() -> void:
		if MetaProgression:
			MetaProgression.unlock_all()
			_refresh()
	)
	meta_row.add_child(unlock_btn)

	var reset_btn := Button.new()
	reset_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	reset_btn.text = "RESET SAVE"
	reset_btn.add_theme_font_override("font", JETBRAINS)
	reset_btn.add_theme_font_size_override("font_size", 12)
	reset_btn.add_theme_color_override("font_color", Color(1.0, 0.2, 0.2))
	var rb_sb := ab_sb.duplicate() as StyleBoxFlat
	rb_sb.border_color = Color(1.0, 0.2, 0.2)
	reset_btn.add_theme_stylebox_override("normal", rb_sb)
	reset_btn.pressed.connect(func() -> void:
		if MetaProgression:
			MetaProgression.reset_progression()
			_refresh()
	)
	meta_row.add_child(reset_btn)

	# Toggle-Button (bereits in _build_dbg_button() erstellt) verbinden
	if _dbg_toggle_btn:
		_dbg_toggle_btn.pressed.connect(
			func() -> void: _dbg_panel.visible = not _dbg_panel.visible)


func _on_debug_start() -> void:
	if not RunManager:
		return

	# Character
	var char_idx: int = _dbg_char_dd.selected
	if char_idx > 0:
		var override_char: CharacterData = CHARACTERS[char_idx - 1]
		if GameManager:
			GameManager.selected_character = override_char
		RunManager.debug_override_character = str(override_char.character_id)
	else:
		RunManager.debug_override_character = ""
		if GameManager and CHARACTERS.size() > _idx:
			GameManager.selected_character = CHARACTERS[_idx]

	# Weapons
	RunManager.debug_weapon_slots.clear()
	for dd: OptionButton in _dbg_weapon_dds:
		var sel: int = dd.selected
		if sel > 0:
			RunManager.debug_weapon_slots.append(ALL_WEAPON_IDS[sel - 1])

	# Powerups
	RunManager.debug_powerups.clear()
	for row: Dictionary in _dbg_powerup_rows:
		var cb := row.check as CheckBox
		if cb and cb.button_pressed:
			var sp := row.spin as SpinBox
			RunManager.debug_powerups.append({
				"id": str(row.id),
				"count": int(sp.value) if sp else 1
			})

	# Determine target arena
	var biome_sel: int = _dbg_biome_dd.selected if _dbg_biome_dd else 0
	var arena_idx: int = 0
	var target_scene: String
	if biome_sel > 0:
		arena_idx = biome_sel - 1
		if arena_idx >= RunManager.ARENA_SEQUENCE.size():
			push_warning("[DebugStart] Arena index %d out of range" % arena_idx)
			return
		target_scene = RunManager.ARENA_SEQUENCE[arena_idx]
	elif GameManager and GameManager.game_mode == "endless":
		target_scene = "res://scenes/arenas/main.tscn"
	else:
		if RunManager.ARENA_SEQUENCE.is_empty():
			push_warning("[DebugStart] ARENA_SEQUENCE is empty")
			return
		target_scene = RunManager.ARENA_SEQUENCE[0]

	# start_run() calls _reset_state() which resets arena_index — set arena state after
	RunManager.force_reset_run()
	## SWARM-ARCH-05: character_id von der UI-Ebene injizieren (bricht
	## den Autoload-Zyklus GameManager <-> RunManager).
	if GameManager and GameManager.selected_character:
		RunManager.start_run(StringName(GameManager.selected_character.character_id))
	else:
		push_warning("Cannot start run: No character selected")
	RunManager.arena_index = arena_idx
	RunManager.selected_biome_index = arena_idx
	RunManager.selected_biome_scene = target_scene
	# LOAD-401: Debug-Start lädt eine schwere Arena → threaded.
	if GameManager:
		GameManager.transition_to_scene(target_scene)
	else:
		get_tree().change_scene_to_file(target_scene)

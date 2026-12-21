# ═══════════════════════════════════════════════════════════════════
# MMC OPTIONS MENU — Pixelart-Terminal-Redesign (MMC2D v0.4)
# ═══════════════════════════════════════════════════════════════════
# Attach to MMCOptions.tscn root. Emits:
#   signal settings_changed(settings: Dictionary)
#   signal closed()
#
# Visuals nutzen PixelMenuStyle (9-Slice-Terminals, Hazard-Strips,
# Silkscreen/JetBrainsMono, TEXTURE_FILTER_NEAREST) sowie die
# angepassten CyberSlider / CyberToggle / CyberDropdown-Controls.
# ═══════════════════════════════════════════════════════════════════
extends CanvasLayer
class_name MMCOptions

signal settings_changed(settings: Dictionary)
signal closed()

## Kanonische PixelMenuStyle-Palette (kein Legacy-Magenta)
const C_PRIMARY    := PixelMenuStyle.COL_AMBER_BRIGHT
const C_PRIMARY_D  := PixelMenuStyle.COL_AMBER
const C_SECONDARY  := PixelMenuStyle.COL_CYAN
const C_SEC_LINE   := Color(0.153, 0.898, 1.0, 0.42)
const C_INK        := PixelMenuStyle.COL_PAPER
const C_INK_DIM    := PixelMenuStyle.COL_STEEL
const C_INK_FAINT  := PixelMenuStyle.COL_STEEL_DIM
const C_OK         := PixelMenuStyle.COL_GREEN
const C_WARN       := PixelMenuStyle.COL_AMBER_BRIGHT
const C_DANGER     := PixelMenuStyle.COL_DANGER

const TABS := [
	{"id": "audio",         "label_key": "OPT_TAB_AUDIO"},
	{"id": "video",         "label_key": "OPT_TAB_VIDEO"},
	{"id": "controls",      "label_key": "OPT_TAB_CONTROLS"},
	{"id": "gameplay",      "label_key": "OPT_TAB_GAMEPLAY"},
	{"id": "accessibility", "label_key": "OPT_TAB_ACCESS"},
	{"id": "bugreport",     "label_key": "OPT_TAB_BUGREPORT"},
]

const CyberSliderScene := preload("res://ui/cyber/CyberSlider.gd")
const CyberToggleScene := preload("res://ui/cyber/CyberToggle.gd")
const CyberDropdownScript := preload("res://ui/cyber/CyberDropdown.gd")
const FONT_PIXEL_BOLD := PixelMenuStyle.FONT_PIXEL_BOLD
const FONT_PIXEL      := PixelMenuStyle.FONT_PIXEL
const FONT_MONO       := PixelMenuStyle.FONT_MONO
const FONT_ORBITRON   := PixelMenuStyle.FONT_PIXEL_BOLD
const FONT_RAJDHANI   := PixelMenuStyle.FONT_MONO

@onready var nav: VBoxContainer        = %Nav
@onready var title: Label              = %Title
@onready var subheader: Label          = %Subheader
@onready var rows: VBoxContainer       = %Rows
@onready var close_btn: Button         = %CloseBtn
@onready var root_ctrl: Control        = $Root
@onready var center_label: Label       = %Center

var settings: Dictionary = {
	"master_vol": 100, "music_vol": 70, "sfx_vol": 80,
	"global_music": false, "global_music_track": 0,
	"resolution_index": 0, "vsync": true, "max_fps": 60, "postprocess": true, "hdr_2d": true, "scanlines": true,
	"quality_preset": 2,
	"key_up": "W", "key_down": "S", "key_left": "A", "key_right": "D",
	"key_fire": "LMB", "key_special": "RMB", "key_dash": "SPACE",
	"key_interact": "E", "key_pause": "ESC",
	"key_music_prev": "8", "key_music_next": "9",
	"gamepad_deadzone": 0.2, "gamepad_rumble": true,
	"difficulty": "manager", "manual_fire": false, "show_damage_numbers": true,
	"show_asset_names_on_hover": false,
	"gore_mode": "splatter", "language": "de",
	"colorblind": "off", "screen_shake": true, "vfx_alpha": 1.0,
	"reduced_motion": false,
}

var current_tab: String = "audio"
var listening_key: String = ""
var _listening_btn: Button = null
var _is_closing: bool = false
var _fade_tween: Tween = null
var _toast_tween: Tween = null
var _nav_buttons: Array[Button] = []
var _rec_dot: _RecDot = null
var _dependent_toggles: Dictionary = {}  # master_key -> Array[{row, tg, readout, key}]
var _audio_track_dropdown: OptionButton = null
var _audio_track_desc: Label = null

## Mapping MMCOptions-Key-IDs → InputMap-Actions (Keybind-Persistenz via SettingsManager).
const _KEY_TO_ACTION: Dictionary = {
	"up":         &"move_up",
	"down":       &"move_down",
	"left":       &"move_left",
	"right":      &"move_right",
	"fire":       &"primary_fire",
	"special":    &"secondary_fire",
	"dash":       &"dash",
	"interact":   &"interact",
	"pause":      &"pause",
	"music_prev": &"music_prev",
	"music_next": &"music_next",
}

const _DEFAULT_KEY_LABELS: Dictionary = {
	"up": "W", "down": "S", "left": "A", "right": "D",
	"fire": "LMB", "special": "RMB", "dash": "SPACE",
	"interact": "E", "pause": "ESC", "music_prev": "8", "music_next": "9",
}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_apply_pixelart_chrome()
	_build_nav()
	_pull_from_settings_manager()
	set_tab("audio")
	settings_changed.connect(_on_internal_settings_changed)
	if Loc and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	if MusicManager and MusicManager.has_signal(&"track_changed") and not MusicManager.track_changed.is_connected(_on_music_track_changed):
		MusicManager.track_changed.connect(_on_music_track_changed)
	if not visibility_changed.is_connected(_sync_rec_dot_process):
		visibility_changed.connect(_sync_rec_dot_process)
	var tree := get_tree()
	if tree and tree.has_signal(&"scene_changed") and not tree.scene_changed.is_connected(_on_scene_changed):
		tree.scene_changed.connect(_on_scene_changed)
	_setup_rec_dot()
	_refresh_static_labels()
	hide()
	root_ctrl.modulate.a = 0.0
	_sync_rec_dot_process()


func _exit_tree() -> void:
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
		_fade_tween = null
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
		_toast_tween = null
	if visibility_changed.is_connected(_sync_rec_dot_process):
		visibility_changed.disconnect(_sync_rec_dot_process)
	var tree := get_tree()
	if tree and tree.has_signal(&"scene_changed") and tree.scene_changed.is_connected(_on_scene_changed):
		tree.scene_changed.disconnect(_on_scene_changed)
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if MusicManager and MusicManager.has_signal(&"track_changed") and MusicManager.track_changed.is_connected(_on_music_track_changed):
		MusicManager.track_changed.disconnect(_on_music_track_changed)
	var uploader := get_node_or_null("/root/BugUploader")
	if uploader != null and uploader.has_signal("upload_finished") and uploader.upload_finished.is_connected(_on_bug_upload_finished):
		uploader.upload_finished.disconnect(_on_bug_upload_finished)


func _apply_pixelart_chrome() -> void:
	if root_ctrl:
		root_ctrl.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var title_bar_panel := get_node_or_null("Root/Wrapper/WrapperContent/TitleBarPanel") as PanelContainer
	if title_bar_panel:
		title_bar_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		title_bar_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 28.0, 22.0, 8.0))

	if center_label:
		center_label.add_theme_font_override("font", FONT_PIXEL_BOLD)
		center_label.add_theme_font_size_override("font_size", 22)
		center_label.add_theme_color_override("font_color", C_PRIMARY)

	var brand_lbl := get_node_or_null("Root/Wrapper/WrapperContent/TitleBarPanel/TitleBar/Brand") as Label
	if brand_lbl:
		brand_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
		brand_lbl.add_theme_font_size_override("font_size", 15)
		brand_lbl.add_theme_color_override("font_color", C_SECONDARY)

	var sidebar := get_node_or_null("Root/Wrapper/WrapperContent/Shell/Sidebar") as PanelContainer
	if sidebar:
		sidebar.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sidebar.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(22.0, 20.0))
		var sb_vb := sidebar.get_node_or_null("VB") as VBoxContainer
		if sb_vb and sb_vb.get_node_or_null("HazardStrip") == null:
			var hz := PixelMenuStyle.make_hazard_bar(10.0)
			sb_vb.add_child(hz)
			sb_vb.move_child(hz, 0)
		var dept := sidebar.get_node_or_null("VB/Operator/Dept") as Label
		if dept:
			dept.add_theme_font_override("font", FONT_PIXEL_BOLD)
			dept.add_theme_font_size_override("font_size", 15)
			dept.add_theme_color_override("font_color", C_PRIMARY)

	var content_panel := get_node_or_null("Root/Wrapper/WrapperContent/Shell/Panel") as PanelContainer
	if content_panel:
		content_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		content_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(30.0, 22.0))
		var p_vb := content_panel.get_node_or_null("PanelVBox") as VBoxContainer
		if p_vb and p_vb.get_node_or_null("HazardStrip") == null:
			var hz2 := PixelMenuStyle.make_hazard_bar(10.0)
			p_vb.add_child(hz2)
			p_vb.move_child(hz2, 0)

	if title:
		title.add_theme_font_override("font", FONT_PIXEL_BOLD)
		title.add_theme_font_size_override("font_size", 24)
		title.add_theme_color_override("font_color", C_PRIMARY)

	if subheader:
		subheader.add_theme_font_override("font", FONT_MONO)
		subheader.add_theme_font_size_override("font_size", 14)
		subheader.add_theme_color_override("font_color", C_INK_FAINT)

	if close_btn:
		PixelMenuStyle.apply_pixel_button(close_btn, &"danger", 16, 54.0)

	var footer_bar := get_node_or_null("Root/Wrapper/WrapperContent/FooterBar") as PanelContainer
	if footer_bar:
		var fsb := StyleBoxFlat.new()
		fsb.bg_color = Color(0.024, 0.036, 0.056, 0.94)
		fsb.border_color = Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.58)
		fsb.border_width_top = 2
		fsb.content_margin_left = 16.0
		fsb.content_margin_right = 16.0
		fsb.content_margin_top = 4.0
		fsb.content_margin_bottom = 4.0
		footer_bar.add_theme_stylebox_override("panel", fsb)


## [REC]-Dot mit dezentem Puls, kleiner 7-px Pixel-Punkt.
func _setup_rec_dot() -> void:
	var rec_lbl: Label = get_node_or_null("Root/Wrapper/WrapperContent/TitleBarPanel/TitleBar/Rec") as Label
	if not rec_lbl:
		return
	var parent: Node = rec_lbl.get_parent()
	if not parent:
		return
	var dot := _RecDot.new()
	dot.custom_minimum_size = Vector2(8, 8)
	dot.size = Vector2(8, 8)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	parent.add_child(dot)
	parent.move_child(dot, rec_lbl.get_index())
	_rec_dot = dot


func _sync_rec_dot_process() -> void:
	if is_instance_valid(_rec_dot):
		_rec_dot.set_process(visible)


func _on_scene_changed() -> void:
	if visible or _is_closing:
		close_immediate(false)


class _RecDot extends Control:
	const DOT_COLOR := Color(1.0, 0.168, 0.352, 1.0)
	var _t: float = 0.0
	func _ready() -> void:
		set_process(false)
	func _process(delta: float) -> void:
		if not is_visible_in_tree():
			set_process(false)
			return
		if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
			return
		_t = fmod(_t + delta, TAU / 1.8)
		queue_redraw()
	func _draw() -> void:
		var pulse: float = 0.55 + 0.45 * abs(sin(_t * 1.8))
		var col := Color(DOT_COLOR.r, DOT_COLOR.g, DOT_COLOR.b, pulse * 0.92)
		draw_rect(Rect2(1.0, 1.0, size.x - 2.0, size.y - 2.0), col)


func _refresh_static_labels() -> void:
	close_btn.text = Loc.t("OPT_CLOSE")
	center_label.text = Loc.t("OPT_SYS_CONFIG_TITLE")


func _on_language_changed(_lang: String) -> void:
	_refresh_static_labels()
	for b in _nav_buttons:
		_style_nav_button(b)
	set_tab(current_tab)


func _cancel_keybind_listening() -> void:
	if listening_key != "" and is_instance_valid(_listening_btn):
		_listening_btn.text = str(settings.get("key_" + listening_key, "?"))
		_listening_btn.add_theme_color_override("font_color", C_SECONDARY)
	listening_key = ""
	_listening_btn = null


func _switch_tab_relative(step: int) -> void:
	var cur_i := 0
	for i in TABS.size():
		if TABS[i].id == current_tab:
			cur_i = i
			break
	var next_i := (cur_i + step + TABS.size()) % TABS.size()
	if SFX:
		SFX.play("menu_select", -14.0)
	set_tab(TABS[next_i].id)
	if next_i >= 0 and next_i < _nav_buttons.size() and is_instance_valid(_nav_buttons[next_i]):
		_nav_buttons[next_i].grab_focus.call_deferred()


func _input(event: InputEvent) -> void:
	if not visible or _is_closing:
		return
	if listening_key != "":
		if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
			var ke := event as InputEventKey
			var kc: int = ke.physical_keycode if ke.physical_keycode != KEY_NONE else ke.keycode
			if kc == KEY_ESCAPE or ke.keycode == KEY_ESCAPE:
				_cancel_keybind_listening()
				get_viewport().set_input_as_handled()
				return
			var key_label: String = OS.get_keycode_string(kc).to_upper() if kc > 0 else ""
			if kc <= 0 or key_label.is_empty():
				get_viewport().set_input_as_handled()
				return
			settings["key_" + listening_key] = key_label
			if SettingsManager and _KEY_TO_ACTION.has(listening_key):
				SettingsManager.set_key_binding(_KEY_TO_ACTION[listening_key], kc)
			listening_key = ""
			_listening_btn = null
			_emit_changed()
			_rebuild_rows()
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_cancel"):
			_cancel_keybind_listening()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
			get_viewport().set_input_as_handled()
			return
	## ESC/B oder Gamepad-Start (&"pause") schliesst das Options-Menue (oder gibt erst Textfeld-Fokus frei),
	## damit &"pause" niemals durchfaellt und die Arena hinter dem offenen Options-Menue entpausiert.
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed(&"pause"):
		var focus_owner := get_viewport().gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			focus_owner.release_focus()
			get_viewport().set_input_as_handled()
			return
		close()
		get_viewport().set_input_as_handled()
		return
	## Gamepad LB / RB schalten Sidebar-Tabs um.
	if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab_relative(-1)
			get_viewport().set_input_as_handled()
			return
		if jb == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab_relative(1)
			get_viewport().set_input_as_handled()
			return
	## Q / E schalten Sidebar-Tabs um, solange kein Textfeld fokussiert ist.
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var focus_owner := get_viewport().gui_get_focus_owner()
		if not (focus_owner is LineEdit or focus_owner is TextEdit):
			var kc := (event as InputEventKey).keycode
			if kc == KEY_Q or kc == KEY_E:
				_switch_tab_relative(1 if kc == KEY_E else -1)
				get_viewport().set_input_as_handled()


## ── SettingsManager-Bridge ──────────────────────────────────────────
func _pull_from_settings_manager() -> void:
	if not SettingsManager:
		return
	settings["master_vol"] = int(round(SettingsManager.get_master_vol() * 100.0))
	settings["music_vol"]  = int(round(SettingsManager.get_music_vol() * 100.0))
	settings["sfx_vol"]    = int(round(SettingsManager.get_sfx_vol() * 100.0))
	settings["resolution_index"] = SettingsManager.get_resolution_index()
	settings["vsync"]            = SettingsManager.get_vsync()
	settings["max_fps"]          = SettingsManager.get_max_fps()
	settings["scanlines"]        = SettingsManager.get_scanlines_enabled()
	settings["hdr_2d"]           = SettingsManager.get_hdr_2d_enabled()
	settings["postprocess"]      = SettingsManager.get_postprocess_enabled()
	settings["quality_preset"]   = SettingsManager.get_quality_preset()
	settings["vfx_alpha"]        = SettingsManager.get_vfx_alpha()
	settings["gamepad_deadzone"] = SettingsManager.get_gamepad_deadzone()
	settings["gamepad_rumble"]   = SettingsManager.get_gamepad_rumble()
	settings["difficulty"]          = _difficulty_int_to_str(SettingsManager.get_difficulty())
	settings["manual_fire"]         = SettingsManager.get_manual_fire()
	settings["show_damage_numbers"] = SettingsManager.get_show_damage_numbers()
	settings["show_asset_names_on_hover"] = SettingsManager.get_show_asset_names_on_hover()
	settings["gore_mode"]           = _gore_int_to_str(SettingsManager.get_gore_mode())
	settings["language"]            = SettingsManager.get_language()
	settings["screen_shake"]       = SettingsManager.get_screen_shake()
	settings["reduced_motion"]     = SettingsManager.get_reduced_motion()
	settings["colorblind"]         = _cb_int_to_str(SettingsManager.get_colorblind_mode())
	settings["global_music"]       = SettingsManager.get_global_music_enabled()
	settings["global_music_track"] = SettingsManager.get_global_music_track_index()
	for short_key in _KEY_TO_ACTION:
		var action: StringName = _KEY_TO_ACTION[short_key]
		var kc: int = SettingsManager.get_action_keycode(action)
		if kc > 0:
			settings["key_" + short_key] = OS.get_keycode_string(kc).to_upper()
		else:
			settings["key_" + short_key] = _DEFAULT_KEY_LABELS.get(short_key, "?")


func _on_internal_settings_changed(s: Dictionary) -> void:
	if not SettingsManager:
		return
	SettingsManager.set_master_vol(float(s.get("master_vol", 100)) / 100.0)
	SettingsManager.set_music_vol(float(s.get("music_vol", 100)) / 100.0)
	SettingsManager.set_sfx_vol(float(s.get("sfx_vol", 100)) / 100.0)
	SettingsManager.set_resolution(int(s.get("resolution_index", 0)))
	SettingsManager.set_vsync(bool(s.get("vsync", true)))
	SettingsManager.set_max_fps(int(s.get("max_fps", 60)))
	SettingsManager.set_scanlines_enabled(bool(s.get("scanlines", true)))
	SettingsManager.set_hdr_2d_enabled(bool(s.get("hdr_2d", true)))
	SettingsManager.set_postprocess_enabled(bool(s.get("postprocess", true)))
	SettingsManager.set_vfx_alpha(float(s.get("vfx_alpha", 1.0)))
	SettingsManager.set_gamepad_deadzone(float(s.get("gamepad_deadzone", 0.2)))
	SettingsManager.set_gamepad_rumble(bool(s.get("gamepad_rumble", true)))
	SettingsManager.set_difficulty(_difficulty_str_to_int(str(s.get("difficulty", "manager"))))
	SettingsManager.set_manual_fire(bool(s.get("manual_fire", false)))
	SettingsManager.set_show_damage_numbers(bool(s.get("show_damage_numbers", true)))
	SettingsManager.set_show_asset_names_on_hover(bool(s.get("show_asset_names_on_hover", false)))
	SettingsManager.set_gore_mode(_gore_str_to_int(str(s.get("gore_mode", "splatter"))))
	SettingsManager.set_language(str(s.get("language", "de")))
	SettingsManager.set_screen_shake(bool(s.get("screen_shake", true)))
	SettingsManager.set_reduced_motion(bool(s.get("reduced_motion", false)))
	SettingsManager.set_colorblind_mode(_cb_str_to_int(str(s.get("colorblind", "off"))))
	var prev_global: bool = SettingsManager.get_global_music_enabled()
	var next_global: bool = bool(s.get("global_music", false))
	SettingsManager.set_global_music_enabled(next_global)
	SettingsManager.set_global_music_track_index(int(s.get("global_music_track", 0)))
	if current_tab == "audio" and prev_global != next_global:
		_refresh_audio_track_row()
	# RENDER-306: Hat ein Einzelschalter das Preset auf CUSTOM gekippt, das
	# Quality-Dropdown im Video-Tab nachziehen (sonst zeigt es ein veraltetes Preset).
	var live_preset: int = SettingsManager.get_quality_preset()
	if current_tab == "video" and live_preset != int(settings.get("quality_preset", -1)):
		settings["quality_preset"] = live_preset
		call_deferred("_rebuild_rows")


func _difficulty_int_to_str(i: int) -> String:
	match i:
		0: return "intern"
		1: return "analyst"
		2: return "manager"
		3: return "exec"
	return "manager"


func _difficulty_str_to_int(s: String) -> int:
	match s:
		"intern":  return 0
		"analyst": return 1
		"manager": return 2
		"exec":    return 3
	return 1


func _cb_int_to_str(i: int) -> String:
	match i:
		0: return "off"
		1: return "deut"
		2: return "prot"
		3: return "trit"
	return "off"


func _cb_str_to_int(s: String) -> int:
	match s:
		"off":  return 0
		"deut": return 1
		"prot": return 2
		"trit": return 3
	return 0


func _gore_int_to_str(i: int) -> String:
	match i:
		0: return "splatter"
		1: return "classic"
		2: return "off"
	return "splatter"


func _gore_str_to_int(s: String) -> int:
	match s:
		"splatter": return 0
		"classic":  return 1
		"off":      return 2
	return 0

# ════════════════════════════════════════════════════════════════════
# PUBLIC API
# ════════════════════════════════════════════════════════════════════
func open() -> void:
	if Engine.has_singleton("BugReporter") or get_node_or_null("/root/BugReporter") != null:
		BugReporter.capture_pre_open_screenshot()
	_is_closing = false
	_cancel_keybind_listening()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_pull_from_settings_manager()
	set_tab(current_tab)
	show()
	if SettingsManager and SettingsManager.get_reduced_motion():
		root_ctrl.modulate.a = 1.0
	else:
		_fade_tween = create_tween()
		root_ctrl.modulate.a = 0.0
		_fade_tween.tween_property(root_ctrl, "modulate:a", 1.0, 0.12)
	for b in _nav_buttons:
		if is_instance_valid(b) and b.get_meta("active", false):
			b.grab_focus.call_deferred()
			break

func close() -> void:
	if _is_closing or not visible:
		return
	_is_closing = true
	_cancel_keybind_listening()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	if SettingsManager and SettingsManager.get_reduced_motion():
		_is_closing = false
		root_ctrl.modulate.a = 0.0
		hide()
		call_deferred("_emit_closed_if_hidden")
		return
	_fade_tween = create_tween()
	_fade_tween.tween_property(root_ctrl, "modulate:a", 0.0, 0.1)
	_fade_tween.tween_callback(func():
		_is_closing = false
		hide()
		closed.emit()
	)

func _emit_closed_if_hidden() -> void:
	if not visible:
		closed.emit()


## Sofortiges Schliessen ohne Fade-Tween (z.B. bei Szenenwechsel, Tod/Sieg, Koop-Transition):
## bricht laufende Keybind-Erfassung und Fade-Tweens ab und stoppt den _RecDot-Prozess.
func close_immediate(emit_closed: bool = false) -> void:
	var was_open := visible or _is_closing
	_is_closing = false
	_cancel_keybind_listening()
	if _fade_tween and _fade_tween.is_valid():
		_fade_tween.kill()
	_fade_tween = null
	if root_ctrl and is_instance_valid(root_ctrl):
		root_ctrl.modulate.a = 0.0
	hide()
	_sync_rec_dot_process()
	if emit_closed and was_open:
		closed.emit()

func set_tab(id: String) -> void:
	_cancel_keybind_listening()
	current_tab = id
	for c in nav.get_children():
		if c is Button:
			c.set_meta("active", c.get_meta("tab_id", "") == id)
			_style_nav_button(c)
	var tab_label: String = ""
	for t in TABS:
		if t.id == id:
			tab_label = Loc.t(t.label_key)
			break
	title.text = "%s %s" % [Loc.t("OPT_SYS_PARAMS_HEADER"), tab_label]
	subheader.text = _subheader_for(id)
	_rebuild_rows()

func get_settings() -> Dictionary:
	return settings.duplicate(true)

func load_settings(dict: Dictionary) -> void:
	for k in dict:
		settings[k] = dict[k]
	_rebuild_rows()

# ════════════════════════════════════════════════════════════════════
# NAV — Sidebar Tabs im PixelMenuStyle
# ════════════════════════════════════════════════════════════════════
func _build_nav() -> void:
	_nav_buttons.clear()
	for t in TABS:
		var b := Button.new()
		b.flat = false
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.set_meta("tab_id", t.id)
		b.set_meta("label_key", t.label_key)
		b.set_meta("active", false)
		b.add_theme_font_override("font", FONT_PIXEL_BOLD)
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(0, 48)
		b.pressed.connect(func():
			if SFX:
				SFX.play("menu_select", -14.0)
			set_tab(t.id)
		)
		nav.add_child(b)
		_nav_buttons.append(b)
		_style_nav_button(b)


## Sidebar-Button: aktiv = Amber-Akzent + ">" Marker; inaktiv = dunkles Inset mit Cyan-Hover.
func _style_nav_button(b: Button) -> void:
	var lbl: String = Loc.t(str(b.get_meta("label_key", "")))
	var is_active: bool = b.get_meta("active", false)
	b.add_theme_font_override("font", FONT_PIXEL_BOLD)
	b.add_theme_font_size_override("font_size", 16)

	if is_active:
		b.text = "> " + lbl
		b.add_theme_color_override("font_color", C_PRIMARY)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
		b.add_theme_color_override("font_focus_color", Color.WHITE)

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.14, 0.08, 0.02, 0.90)
		sb.border_color = C_PRIMARY_D
		sb.border_width_left = 4
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.content_margin_left = 14.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.add_theme_stylebox_override("pressed", sb)
		b.add_theme_stylebox_override("focus", sb)
	else:
		b.text = "  " + lbl
		b.add_theme_color_override("font_color", C_INK_DIM)
		b.add_theme_color_override("font_hover_color", C_SECONDARY)
		b.add_theme_color_override("font_focus_color", C_SECONDARY)

		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.020, 0.032, 0.052, 0.72)
		sb.border_color = Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.18)
		sb.border_width_left = 2
		sb.border_width_top = 1
		sb.border_width_right = 1
		sb.border_width_bottom = 1
		sb.content_margin_left = 14.0
		sb.content_margin_right = 12.0
		sb.content_margin_top = 8.0
		sb.content_margin_bottom = 8.0
		var sb_hover: StyleBoxFlat = sb.duplicate()
		sb_hover.bg_color = Color(0.036, 0.064, 0.102, 0.92)
		sb_hover.border_color = C_SECONDARY
		sb_hover.border_width_left = 3
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb_hover)
		b.add_theme_stylebox_override("pressed", sb_hover)
		b.add_theme_stylebox_override("focus", sb_hover)


func _subheader_for(id: String) -> String:
	match id:
		"audio":         return Loc.t("OPT_SUBHDR_AUDIO")
		"video":         return Loc.t("OPT_SUBHDR_VIDEO")
		"controls":      return Loc.t("OPT_SUBHDR_CONTROLS")
		"gameplay":      return Loc.t("OPT_SUBHDR_GAMEPLAY")
		"accessibility": return Loc.t("OPT_SUBHDR_ACCESS")
		"bugreport":     return Loc.t("OPT_SUBHDR_BUGREPORT")
	return ""

# ════════════════════════════════════════════════════════════════════
# ROW BUILDING
# ════════════════════════════════════════════════════════════════════
func _collect_focusable_controls(node: Node, out: Array[Control]) -> void:
	if node is Control:
		var ctrl := node as Control
		var is_disabled := bool(ctrl.get("disabled")) if "disabled" in ctrl else false
		if ctrl.visible and not is_disabled and ctrl.focus_mode != Control.FOCUS_NONE:
			out.append(ctrl)
	for c in node.get_children():
		_collect_focusable_controls(c, out)


func _active_nav_button() -> Button:
	for b in _nav_buttons:
		if is_instance_valid(b) and str(b.get_meta("tab_id", "")) == current_tab:
			return b
	return _nav_buttons[0] if not _nav_buttons.is_empty() and is_instance_valid(_nav_buttons[0]) else null


func _rebuild_rows() -> void:
	var had_row_focus := false
	var prev_row_idx := -1
	var prev_ctrl_idx := 0
	var vp := get_viewport()
	if visible and vp != null:
		var focus_owner := vp.gui_get_focus_owner()
		if is_instance_valid(focus_owner) and rows.is_ancestor_of(focus_owner):
			had_row_focus = true
			var old_rows := rows.get_children()
			for ri in old_rows.size():
				var rnode: Node = old_rows[ri]
				if rnode == focus_owner or rnode.is_ancestor_of(focus_owner):
					prev_row_idx = ri
					var ctrls: Array[Control] = []
					_collect_focusable_controls(rnode, ctrls)
					var ci := ctrls.find(focus_owner)
					if ci >= 0:
						prev_ctrl_idx = ci
					break
	_dependent_toggles.clear()
	_audio_track_dropdown = null
	_audio_track_desc = null
	for c in rows.get_children():
		rows.remove_child(c)
		c.queue_free()
	match current_tab:
		"audio":         _build_audio()
		"video":         _build_video()
		"controls":      _build_controls()
		"gameplay":      _build_gameplay()
		"accessibility": _build_accessibility()
		"bugreport":     _build_bugreport()
	if had_row_focus:
		var new_rows := rows.get_children()
		var target_ctrl: Control = null
		if prev_row_idx >= 0 and prev_row_idx < new_rows.size():
			var ctrls: Array[Control] = []
			_collect_focusable_controls(new_rows[prev_row_idx], ctrls)
			if not ctrls.is_empty():
				target_ctrl = ctrls[clampi(prev_ctrl_idx, 0, ctrls.size() - 1)]
		if target_ctrl == null:
			var all_ctrls: Array[Control] = []
			_collect_focusable_controls(rows, all_ctrls)
			if not all_ctrls.is_empty():
				target_ctrl = all_ctrls[0]
		if target_ctrl != null:
			target_ctrl.grab_focus.call_deferred()
		else:
			var nav_btn := _active_nav_button()
			if nav_btn != null:
				nav_btn.grab_focus.call_deferred()


func _build_audio() -> void:
	_slider_row(Loc.t("OPT_MASTER_VOL"), Loc.t("OPT_DESC_MASTER_VOL"), "master_vol", 0, 100, 1, "%")
	_slider_row(Loc.t("OPT_MUSIC_VOL"), Loc.t("OPT_DESC_MUSIC_VOL"), "music_vol", 0, 100, 1, "%")
	_slider_row(Loc.t("OPT_SFX_VOL"), Loc.t("OPT_DESC_SFX_VOL"), "sfx_vol", 0, 100, 1, "%")
	_toggle_row(Loc.t("OPT_GLOBAL_MUSIC_ROW"), Loc.t("OPT_DESC_GLOBAL_MUSIC"), "global_music")
	_music_track_row()


## Track-Zeile im Audio-Tab:
## - Bei Globalmusik AN: Auswahl der 19 Global-Tracks (zeigt laufenden Global-Track, falls aktiv).
## - Bei Globalmusik AUS: zeigt immer den aktuell laufenden Track (Biom, Boss, Menü oder "—")
##   und erlaubt im Biom/Bosskampf direktes Umschalten zwischen den Biom-Tracks.
func _music_track_row() -> void:
	var is_global := bool(settings.get("global_music", false))
	var desc_key := "OPT_DESC_TRACK" if is_global else "OPT_DESC_TRACK_CURRENT"
	var parts = _row_shell(Loc.t("OPT_TRACK_ROW"), Loc.t(desc_key))
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""
	var row: HBoxContainer = parts[2]
	row.set_meta("setting_key", "music_track")
	if row.get_parent() != null:
		row.get_parent().set_meta("setting_key", "music_track")

	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.set_meta("setting_key", "music_track")
	val_col.add_child(ob)
	CyberDropdownScript.apply(ob)

	_audio_track_dropdown = ob
	_audio_track_desc = row.find_child("DescLabel", true, false) as Label
	_refresh_audio_track_row()

	ob.item_selected.connect(func(i: int):
		var meta: Variant = ob.get_item_metadata(i)
		if not (meta is Dictionary):
			return
		var mode := str(meta.get("mode", ""))
		var idx := int(meta.get("index", -1))
		if mode == "global" and idx >= 0:
			settings["global_music_track"] = idx
			_emit_changed()
			if MusicManager and bool(settings.get("global_music", false)) \
					and MusicManager._current_state == MusicManager.MusicState.ARENA \
					and MusicManager.get_current_track_index() != idx:
				MusicManager.set_global_override(true, idx)
		elif mode == "biome" and idx >= 0:
			if MusicManager:
				MusicManager.play_specific_track(idx)
	)


func _refresh_audio_track_row() -> void:
	if not is_instance_valid(_audio_track_dropdown):
		return
	var ob := _audio_track_dropdown
	var is_global := bool(settings.get("global_music", false))
	if is_instance_valid(_audio_track_desc):
		_audio_track_desc.text = Loc.t("OPT_DESC_TRACK" if is_global else "OPT_DESC_TRACK_CURRENT")

	ob.clear()
	if is_global:
		var global_names: Array[String] = []
		if MusicManager:
			global_names = MusicManager.get_global_track_display_names()
		var selected_idx := clampi(int(settings.get("global_music_track", 0)), 0, maxi(0, global_names.size() - 1))
		if MusicManager and MusicManager._global_music_override:
			var live_idx := MusicManager.get_current_track_index()
			if live_idx >= 0 and live_idx < global_names.size():
				selected_idx = live_idx
		for i in global_names.size():
			ob.add_item(global_names[i], i)
			ob.set_item_metadata(i, {"mode": "global", "index": i})
		if global_names.is_empty():
			ob.add_item("—", 0)
			ob.set_item_metadata(0, {"mode": "current", "index": -1})
			ob.select(0)
		else:
			ob.select(selected_idx)
		return

	var cur_name := MusicManager.get_current_track_name() if MusicManager else ""
	var biome_names: Array[String] = []
	if MusicManager:
		biome_names = MusicManager.get_track_names()
	var cur_idx := MusicManager.get_current_track_index() if MusicManager else -1
	var in_arena := MusicManager != null and MusicManager._current_state == MusicManager.MusicState.ARENA
	var in_boss := MusicManager != null and MusicManager._current_state == MusicManager.MusicState.BOSS

	if in_arena and not biome_names.is_empty() and cur_idx >= 0 and cur_idx < biome_names.size() \
			and (cur_name.is_empty() or biome_names[cur_idx] == cur_name):
		for i in biome_names.size():
			ob.add_item(biome_names[i], i)
			ob.set_item_metadata(i, {"mode": "biome", "index": i})
		ob.select(cur_idx)
		return

	var display_label := cur_name if not cur_name.is_empty() else "—"
	ob.add_item(display_label, 0)
	ob.set_item_metadata(0, {"mode": "current", "index": -1})
	if in_boss and not biome_names.is_empty():
		for i in biome_names.size():
			var item_id := i + 1
			ob.add_item(biome_names[i], item_id)
			ob.set_item_metadata(item_id, {"mode": "biome", "index": i})
	ob.select(0)


func _on_music_track_changed(_track_name: String) -> void:
	if current_tab == "audio" and is_instance_valid(_audio_track_dropdown):
		_refresh_audio_track_row()


func _build_video() -> void:
	_quality_preset_row()
	_dropdown_row(Loc.t("OPT_RESOLUTION_ROW"), Loc.t("OPT_DESC_RESOLUTION"), "resolution_index", [
		{"value": 0, "label": "1280 × 720 · HD"},
		{"value": 1, "label": "1600 × 900 · HD+"},
		{"value": 2, "label": "1920 × 1080 · FHD"},
		{"value": 3, "label": "2560 × 1440 · QHD"},
		{"value": 4, "label": "2560 × 1080 · UW-FHD"},
		{"value": 5, "label": "3440 × 1440 · UW-QHD"},
		{"value": SettingsManager.RESOLUTIONS.size(), "label": "◆ " + Loc.t("OPT_FULLSCREEN").to_upper()},
	])
	_toggle_row(Loc.t("OPT_VSYNC_ROW"), Loc.t("OPT_DESC_VSYNC"), "vsync")
	_dropdown_row(Loc.t("OPT_MAX_FPS_ROW"), Loc.t("OPT_DESC_MAX_FPS"), "max_fps", [
		{"value": 30,  "label": "30 FPS"},
		{"value": 60,  "label": "60 FPS"},
		{"value": 120, "label": "120 FPS"},
		{"value": 144, "label": "144 FPS"},
		{"value": 0,   "label": Loc.t("OPT_MAX_FPS_UNLIMITED")},
	])
	_toggle_row(Loc.t("OPT_POSTPROCESS_ROW"), Loc.t("OPT_DESC_POSTPROCESS"), "postprocess")
	_toggle_row(Loc.t("OPT_HDR_2D_ROW"), Loc.t("OPT_DESC_HDR_2D"), "hdr_2d", "postprocess")
	_toggle_row(Loc.t("OPT_SCANLINES_ROW"), Loc.t("OPT_DESC_SCANLINES"), "scanlines", "postprocess")
	# LOWEND-05: Minimum 0.0 (statt 0.3), damit der "VFX aus"-Bereich (<=0.05) erreichbar wird
	# und das Spawn-Gating (SettingsManager.vfx_disabled) auf Low-End-Hardware echte Last spart.
	_slider_row(Loc.t("OPT_VFX_ALPHA_ROW"), Loc.t("OPT_DESC_VFX_ALPHA"), "vfx_alpha", 0.0, 1.0, 0.05, "")


## RENDER-306: Quality-Preset-Dropdown. Anders als die generischen _dropdown_row:
## das Preset wird DIREKT auf den SettingsManager angewandt (Bundle), danach
## re-pullen wir + bauen die Zeilen neu, damit die Einzel-Toggles (HDR/Postprocess/
## FPS) den neuen Bundle-Zustand widerspiegeln. CUSTOM erscheint nur als Anzeige,
## wenn der User einen Einzelschalter abweichend gesetzt hat — es ist nicht wählbar.
func _quality_preset_row() -> void:
	var parts = _row_shell(Loc.t("OPT_QUALITY_ROW"), Loc.t("OPT_DESC_QUALITY"))
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	var cur: int = int(settings.get("quality_preset", 2))
	var opts := [
		{"value": 0, "label": Loc.t("OPT_QUALITY_LOW")},
		{"value": 1, "label": Loc.t("OPT_QUALITY_MEDIUM")},
		{"value": 2, "label": Loc.t("OPT_QUALITY_HIGH")},
	]
	# CUSTOM nur anzeigen, wenn aktiv (sonst nicht in der Liste wählbar).
	if cur == 3:
		opts.append({"value": 3, "label": Loc.t("OPT_QUALITY_CUSTOM")})

	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idx := 0
	for i in opts.size():
		ob.add_item(opts[i].label, i)
		ob.set_item_metadata(i, opts[i].value)
		if opts[i].value == cur:
			idx = i
	ob.select(idx)
	# CUSTOM ist read-only — nicht aus der Liste wählbar.
	if cur == 3:
		ob.set_item_disabled(opts.size() - 1, true)
	val_col.add_child(ob)
	CyberDropdownScript.apply(ob)
	ob.item_selected.connect(func(i):
		var level: int = ob.get_item_metadata(i)
		if level == 3:
			return  # CUSTOM nicht anwendbar
		if SettingsManager:
			SettingsManager.set_quality_preset(level)
		_pull_from_settings_manager()
		_rebuild_rows()
	)


func _build_controls() -> void:
	var binds := [
		["up",         Loc.t("KEY_MOVE_UP"),        Loc.t("OPT_DESC_KEY_UP")],
		["down",       Loc.t("KEY_MOVE_DOWN"),      Loc.t("OPT_DESC_KEY_DOWN")],
		["left",       Loc.t("KEY_MOVE_LEFT"),      Loc.t("OPT_DESC_KEY_LEFT")],
		["right",      Loc.t("KEY_MOVE_RIGHT"),     Loc.t("OPT_DESC_KEY_RIGHT")],
		["fire",       Loc.t("KEY_PRIMARY_FIRE"),   Loc.t("OPT_DESC_KEY_FIRE")],
		["special",    Loc.t("KEY_SECONDARY_FIRE"), Loc.t("OPT_DESC_KEY_SPECIAL")],
		["dash",       Loc.t("KEY_DASH"),           Loc.t("OPT_DESC_KEY_DASH")],
		["interact",   Loc.t("KEY_INTERACT"),       Loc.t("OPT_DESC_KEY_INTERACT")],
		["pause",      Loc.t("KEY_PAUSE_LABEL"),    Loc.t("OPT_DESC_KEY_PAUSE")],
		["music_prev", Loc.t("KEY_MUSIC_PREV"),     Loc.t("OPT_DESC_MUSIC_PREV")],
		["music_next", Loc.t("KEY_MUSIC_NEXT"),     Loc.t("OPT_DESC_MUSIC_NEXT")],
	]
	for b in binds:
		_keybind_row(b[1], b[2], b[0])
	_slider_row(Loc.t("OPT_DEADZONE_ROW"), Loc.t("OPT_DESC_DEADZONE"), "gamepad_deadzone", 0.05, 0.5, 0.01, "")
	_toggle_row(Loc.t("OPT_GAMEPAD_RUMBLE_ROW"), Loc.t("OPT_DESC_RUMBLE"), "gamepad_rumble")
	_reset_bindings_row()


func _reset_bindings_row() -> void:
	var parts = _row_shell(Loc.t("OPT_RESET_BINDINGS"), "")
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_col.add_child(spacer)

	var btn := Button.new()
	btn.name = "ResetBindingsBtn"
	btn.text = Loc.t("OPT_RESET_BINDINGS")
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	PixelMenuStyle.apply_pixel_button(btn, &"danger", 14, 38.0)
	btn.custom_minimum_size = Vector2(180, 38)
	btn.pressed.connect(func():
		_cancel_keybind_listening()
		if SettingsManager:
			SettingsManager.reset_key_bindings()
		_pull_from_settings_manager()
		if SFX:
			SFX.play("menu_select", -8.0)
		_rebuild_rows()
	)
	val_col.add_child(btn)


func _build_gameplay() -> void:
	_segmented_row(Loc.t("OPT_DIFFICULTY_ROW"), Loc.t("OPT_DESC_DIFFICULTY"), "difficulty", [
		{"value": "intern",  "label": Loc.t("DIFF_EASY")},
		{"value": "analyst", "label": Loc.t("DIFF_NORMAL")},
		{"value": "manager", "label": Loc.t("DIFF_HARD")},
		{"value": "exec",    "label": Loc.t("DIFF_INSANE")},
	])
	_toggle_row(Loc.t("OPT_MANUAL_FIRE_ROW"), Loc.t("OPT_DESC_MANUAL_FIRE"), "manual_fire")
	_toggle_row(Loc.t("OPT_DMG_NUMBERS_ROW"), Loc.t("OPT_DESC_DMG_NUMBERS"), "show_damage_numbers")
	_toggle_row(Loc.t("OPT_ASSET_NAMES_ROW"), Loc.t("OPT_DESC_ASSET_NAMES"), "show_asset_names_on_hover")
	_segmented_row(Loc.t("OPT_GORE_ROW"), Loc.t("OPT_DESC_GORE"), "gore_mode", [
		{"value": "splatter",  "label": Loc.t("OPT_GORE_SPLATTER")},
		{"value": "classic",   "label": Loc.t("OPT_GORE_CLASSIC")},
		{"value": "off",       "label": Loc.t("OPT_GORE_OFF")},
	])
	_language_cycler_row()


func _build_accessibility() -> void:
	_toggle_row(Loc.t("OPT_SCREEN_SHAKE_ROW"), Loc.t("OPT_DESC_SCREEN_SHAKE"), "screen_shake")
	_toggle_row(Loc.t("OPT_REDUCED_MOTION_ROW"), Loc.t("OPT_DESC_REDUCED_MOTION"), "reduced_motion")
	_segmented_row(Loc.t("OPT_COLORBLIND_ROW"), Loc.t("OPT_DESC_COLORBLIND"), "colorblind", [
		{"value": "off",  "label": Loc.t("CB_OFF")},
		{"value": "deut", "label": Loc.t("CB_DEUTER")},
		{"value": "prot", "label": Loc.t("CB_PROTAN")},
		{"value": "trit", "label": Loc.t("CB_TRITAN")},
	])

# ── Row factories ─────────────────────────────────────────────────
## Kompakte Pixel-Terminal-Zeile: Setting-Label links, Control mittig, Readout rechts.
## Optionales `indent_px > 0` rückt Unter-Optionen mit einer vertikalen Führungslinie ein,
## behält aber dieselbe Gesamtbreite (360 px) der Label-Spalte bei, damit alle Controls bündig bleiben.
func _row_shell(name_txt: String, desc_txt: String, indent_px: int = 0) -> Array:
	var outer := VBoxContainer.new()
	outer.add_theme_constant_override("separation", 0)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size = Vector2(0, 62)

	var lbl_col := VBoxContainer.new()
	lbl_col.add_theme_constant_override("separation", 3)
	lbl_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var nm := Label.new()
	nm.text = name_txt.to_upper()
	nm.add_theme_font_override("font", FONT_PIXEL_BOLD)
	nm.add_theme_color_override("font_color", C_INK)
	nm.add_theme_font_size_override("font_size", 16)
	lbl_col.add_child(nm)
	if desc_txt != "":
		var dc := Label.new()
		dc.name = "DescLabel"
		dc.text = desc_txt
		dc.add_theme_font_override("font", FONT_MONO)
		dc.add_theme_color_override("font_color", C_INK_FAINT)
		dc.add_theme_font_size_override("font_size", 13)
		dc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_col.add_child(dc)
	if indent_px > 0:
		var indent_box := MarginContainer.new()
		indent_box.custom_minimum_size = Vector2(360, 0)
		indent_box.add_theme_constant_override("margin_left", indent_px)
		indent_box.add_theme_constant_override("margin_top", 8)
		indent_box.add_theme_constant_override("margin_bottom", 8)
		indent_box.add_theme_constant_override("margin_right", 0)
		var sub_hb := HBoxContainer.new()
		sub_hb.add_theme_constant_override("separation", 10)
		var guide := ColorRect.new()
		guide.custom_minimum_size = Vector2(2, 0)
		guide.size_flags_vertical = Control.SIZE_EXPAND_FILL
		guide.color = Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.42)
		sub_hb.add_child(guide)
		lbl_col.custom_minimum_size = Vector2(maxi(120, 360 - indent_px - 12), 0)
		lbl_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_hb.add_child(lbl_col)
		indent_box.add_child(sub_hb)
		row.add_child(indent_box)
	else:
		lbl_col.custom_minimum_size = Vector2(360, 0)
		row.add_child(lbl_col)

	var val_col := HBoxContainer.new()
	val_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	val_col.add_theme_constant_override("separation", 10)
	row.add_child(val_col)

	var readout := Label.new()
	readout.custom_minimum_size = Vector2(72, 0)
	readout.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	readout.add_theme_color_override("font_color", C_SECONDARY)
	readout.add_theme_font_size_override("font_size", 18)
	readout.add_theme_font_override("font", FONT_PIXEL_BOLD)
	row.add_child(readout)

	outer.add_child(row)

	var rule := PixelMenuStyle.make_pixel_divider(Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.14))
	outer.add_child(rule)

	rows.add_child(outer)
	return [val_col, readout, row]


func _slider_row(n: String, d: String, key: String, mn: float, mx: float, st: float, unit: String) -> void:
	var parts = _row_shell(n, d)
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]

	var sl = CyberSliderScene.new()
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(0, 24)
	val_col.add_child(sl)
	sl.setup(mn, mx, st, settings[key])

	var fmt := func(v):
		if st < 1.0:
			return "%.2f%s" % [v, unit]
		return "%d%s" % [int(v), unit]
	readout.text = fmt.call(settings[key])
	sl.value_changed.connect(func(v: float):
		settings[key] = v
		readout.text = fmt.call(v)
		_emit_changed()
	)


func _toggle_row(n: String, d: String, key: String, parent_key: String = "") -> void:
	var is_child := not parent_key.is_empty()
	var parts = _row_shell(n, d, 14 if is_child else 0)
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	var row: HBoxContainer = parts[2]
	row.set_meta("setting_key", key)
	if row.get_parent() != null:
		row.get_parent().set_meta("setting_key", key)

	## Spacer stellt den Toggle bündig rechts ans Readout.
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_col.add_child(spacer)

	var tg = CyberToggleScene.new()
	tg.set_meta("setting_key", key)
	tg.set_on(bool(settings[key]))
	val_col.add_child(tg)

	readout.text = "ON" if settings[key] else "OFF"
	readout.add_theme_color_override("font_color", C_OK if settings[key] else C_INK_FAINT)
	tg.toggled.connect(func(on: bool):
		settings[key] = on
		readout.text = "ON" if on else "OFF"
		readout.add_theme_color_override("font_color", C_OK if on else C_INK_FAINT)
		_sync_dependent_toggles(key)
		_emit_changed()
	)

	if is_child:
		var entry := {"row": row, "tg": tg, "readout": readout, "key": key}
		if not _dependent_toggles.has(parent_key):
			_dependent_toggles[parent_key] = []
		(_dependent_toggles[parent_key] as Array).append(entry)
		_apply_dependent_row_state(entry, bool(settings.get(parent_key, true)))


## Synchronisiert alle Unter-Toggles (z. B. hdr_2d & scanlines), die von einem Master-Toggle abhängen.
func _sync_dependent_toggles(master_key: String) -> void:
	if not _dependent_toggles.has(master_key):
		return
	var master_on := bool(settings.get(master_key, true))
	for entry in _dependent_toggles[master_key]:
		_apply_dependent_row_state(entry, master_on)


## Deaktiviert & dimmt abhängige Unter-Optionen optisch, ohne deren gespeicherten Wert in `settings` zu überschreiben.
func _apply_dependent_row_state(entry: Dictionary, master_on: bool) -> void:
	var row: HBoxContainer = entry.get("row")
	var tg: BaseButton = entry.get("tg")
	var readout: Label = entry.get("readout")
	var child_key: String = str(entry.get("key", ""))
	if not is_instance_valid(row) or not is_instance_valid(tg) or not is_instance_valid(readout):
		return
	if master_on:
		var cur_val := bool(settings.get(child_key, false))
		tg.disabled = false
		tg.focus_mode = Control.FOCUS_ALL
		tg.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tg.call("set_on", cur_val)
		readout.text = "ON" if cur_val else "OFF"
		readout.add_theme_color_override("font_color", C_OK if cur_val else C_INK_FAINT)
		row.modulate.a = 1.0
	else:
		tg.disabled = true
		tg.focus_mode = Control.FOCUS_NONE
		tg.mouse_default_cursor_shape = Control.CURSOR_ARROW
		tg.call("set_on", false)
		readout.text = "OFF"
		readout.add_theme_color_override("font_color", C_INK_FAINT)
		row.modulate.a = 0.42
	tg.queue_redraw()


func _dropdown_row(n: String, d: String, key: String, opts: Array) -> void:
	var parts = _row_shell(n, d)
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var idx := 0
	for i in opts.size():
		ob.add_item(opts[i].label, i)
		ob.set_item_metadata(i, opts[i].value)
		if opts[i].value == settings[key]:
			idx = i
	ob.select(idx)
	val_col.add_child(ob)
	CyberDropdownScript.apply(ob)
	ob.item_selected.connect(func(i):
		settings[key] = ob.get_item_metadata(i)
		_emit_changed()
	)


func _language_cycler_row() -> void:
	const LANG_VALUES : Array[String] = ["de",      "en",      "fr",       "it",       "es"     ]
	const LANG_CODES  : Array[String] = ["DE",      "EN",      "FR",       "IT",       "ES"     ]
	const LANG_NAMES  : Array[String] = ["DEUTSCH", "ENGLISH", "FRANÇAIS", "ITALIANO", "ESPAÑOL"]

	var parts := _row_shell(Loc.t("OPT_LANGUAGE"), Loc.t("OPT_DESC_LANGUAGE"))
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	var cur_lang: String = str(settings.get("language", "de"))
	var cur_idx: int = max(0, LANG_VALUES.find(cur_lang))

	# Mutable state captured by closures
	var state := [cur_idx]

	# Outer border wrapper
	var outer := PanelContainer.new()
	outer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var outer_sb := StyleBoxFlat.new()
	outer_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	outer_sb.border_color = Color(C_SEC_LINE.r, C_SEC_LINE.g, C_SEC_LINE.b, 0.55)
	outer_sb.set_border_width_all(1)
	outer_sb.set_corner_radius_all(0)
	outer_sb.content_margin_left = 0.0
	outer_sb.content_margin_right = 0.0
	outer_sb.content_margin_top = 0.0
	outer_sb.content_margin_bottom = 0.0
	outer.add_theme_stylebox_override("panel", outer_sb)
	val_col.add_child(outer)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	outer.add_child(hbox)

	# ◄◄ button
	var btn_prev := _make_lang_cycler_btn("◄◄")
	hbox.add_child(btn_prev)

	# Center panel
	var center := PanelContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var center_sb := StyleBoxFlat.new()
	center_sb.bg_color = Color(0.012, 0.027, 0.047, 0.88)
	center_sb.border_color = Color(C_SEC_LINE.r, C_SEC_LINE.g, C_SEC_LINE.b, 0.3)
	center_sb.border_width_left = 1
	center_sb.border_width_right = 1
	center_sb.border_width_top = 0
	center_sb.border_width_bottom = 0
	center_sb.set_corner_radius_all(0)
	center_sb.content_margin_left = 8.0
	center_sb.content_margin_right = 8.0
	center_sb.content_margin_top = 5.0
	center_sb.content_margin_bottom = 5.0
	center.add_theme_stylebox_override("panel", center_sb)
	hbox.add_child(center)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(vbox)

	var code_lbl := Label.new()
	code_lbl.add_theme_font_override("font", FONT_PIXEL_BOLD)
	code_lbl.add_theme_font_size_override("font_size", 18)
	code_lbl.add_theme_color_override("font_color", C_PRIMARY)
	code_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	code_lbl.text = LANG_CODES[cur_idx]
	vbox.add_child(code_lbl)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", FONT_MONO)
	name_lbl.add_theme_font_size_override("font_size", 18)
	name_lbl.add_theme_color_override("font_color", C_INK)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.text = LANG_NAMES[cur_idx]
	vbox.add_child(name_lbl)

	# 5 position dots
	var dots_row := HBoxContainer.new()
	dots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	dots_row.add_theme_constant_override("separation", 6)
	var dots: Array[ColorRect] = []
	for i in LANG_VALUES.size():
		var dot := ColorRect.new()
		dot.custom_minimum_size = Vector2(7.0, 7.0)
		dot.color = C_PRIMARY if i == cur_idx else Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.22)
		dots.append(dot)
		dots_row.add_child(dot)
	vbox.add_child(dots_row)

	# ▶▶ button
	var btn_next := _make_lang_cycler_btn("▶▶")
	hbox.add_child(btn_next)

	# Update closure — mutates labels, dots, and settings
	var do_update := func() -> void:
		code_lbl.text = LANG_CODES[state[0]]
		name_lbl.text = LANG_NAMES[state[0]]
		for i in dots.size():
			dots[i].color = C_PRIMARY if i == state[0] else Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.22)
		settings["language"] = LANG_VALUES[state[0]]
		_emit_changed()

	btn_prev.pressed.connect(func() -> void:
		state[0] = (state[0] - 1 + LANG_VALUES.size()) % LANG_VALUES.size()
		do_update.call()
	)
	btn_next.pressed.connect(func() -> void:
		state[0] = (state[0] + 1) % LANG_VALUES.size()
		do_update.call()
	)


func _make_lang_cycler_btn(txt: String) -> Button:
	var b := Button.new()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = txt
	b.add_theme_font_override("font", FONT_MONO)
	b.add_theme_font_size_override("font_size", 22)
	b.custom_minimum_size = Vector2(64.0, 0.0)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.06)
	n.set_corner_radius_all(0)
	n.set_border_width_all(0)
	n.content_margin_left = 0.0
	n.content_margin_right = 0.0
	n.content_margin_top = 6.0
	n.content_margin_bottom = 6.0
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(C_SECONDARY.r, C_SECONDARY.g, C_SECONDARY.b, 0.2)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_stylebox_override("pressed", h)
	var f := h.duplicate() as StyleBoxFlat
	f.border_color = C_SECONDARY
	f.set_border_width_all(2)
	b.add_theme_stylebox_override("focus", f)
	b.add_theme_color_override("font_color", C_SECONDARY)
	b.add_theme_color_override("font_hover_color", Color.WHITE)
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	return b


func _segmented_row(n: String, d: String, key: String, opts: Array) -> void:
	var parts = _row_shell(n, d)
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	val_col.add_theme_constant_override("separation", 2)
	var group: Array[Button] = []
	for opt in opts:
		var b := Button.new()
		b.text = opt.label
		b.toggle_mode = true
		b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		b.button_pressed = (opt.value == settings[key])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		b.set_meta("value", opt.value)
		b.add_theme_font_size_override("font_size", 15)
		b.add_theme_font_override("font", FONT_PIXEL_BOLD)
		_style_segment_button(b)
		val_col.add_child(b)
		group.append(b)
	for b in group:
		b.pressed.connect(func():
			settings[key] = b.get_meta("value")
			for bb in group:
				bb.button_pressed = (bb == b)
				_style_segment_button(bb)
			_emit_changed()
		)


## Segment-Button im PixelMenuStyle: aktiv = Amber-Rahmen + warmes Dunkel-Amber.
func _style_segment_button(b: Button) -> void:
	var active: bool = b.button_pressed
	var sb := StyleBoxFlat.new()
	sb.set_border_width_all(2 if active else 1)
	sb.content_margin_left = 10.0
	sb.content_margin_right = 10.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	if active:
		sb.bg_color = Color(0.16, 0.09, 0.02, 0.94)
		sb.border_color = C_PRIMARY
		b.add_theme_color_override("font_color", C_PRIMARY)
		b.add_theme_color_override("font_hover_color", Color.WHITE)
	else:
		sb.bg_color = Color(0.022, 0.036, 0.060, 0.92)
		sb.border_color = C_SEC_LINE
		b.add_theme_color_override("font_color", C_INK_DIM)
		b.add_theme_color_override("font_hover_color", C_SECONDARY)
	b.add_theme_stylebox_override("normal", sb)
	b.add_theme_stylebox_override("pressed", sb)
	var sb_hover: StyleBoxFlat = sb.duplicate()
	sb_hover.border_color = C_SECONDARY if not active else C_PRIMARY
	b.add_theme_stylebox_override("hover", sb_hover)
	b.add_theme_stylebox_override("focus", sb_hover)


func _keybind_row(n: String, d: String, key_id: String) -> void:
	var parts = _row_shell(n, d)
	var val_col: HBoxContainer = parts[0]
	(parts[1] as Label).text = ""

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_col.add_child(spacer)

	var btn := Button.new()
	btn.text = str(settings.get("key_" + key_id, "?"))
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.custom_minimum_size = Vector2(124, 38)
	btn.add_theme_color_override("font_color", C_SECONDARY)
	btn.add_theme_color_override("font_hover_color", C_PRIMARY)
	btn.add_theme_font_size_override("font_size", 16)
	btn.add_theme_font_override("font", FONT_PIXEL_BOLD)

	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.042, 0.072, 0.96)
	sb.border_color = C_SEC_LINE
	sb.set_border_width_all(2)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 12.0
	sb.content_margin_top = 6.0
	sb.content_margin_bottom = 6.0
	btn.add_theme_stylebox_override("normal", sb)
	var sb_h: StyleBoxFlat = sb.duplicate()
	sb_h.bg_color = Color(0.14, 0.08, 0.02, 0.92)
	sb_h.border_color = C_PRIMARY
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)

	val_col.add_child(btn)
	btn.pressed.connect(func():
		if listening_key == key_id:
			_cancel_keybind_listening()
		else:
			_cancel_keybind_listening()
			listening_key = key_id
			_listening_btn = btn
			btn.text = "[ ... ]"
			btn.add_theme_color_override("font_color", C_PRIMARY)
	)


# ════════════════════════════════════════════════════════════════════
func _emit_changed() -> void:
	settings_changed.emit(settings.duplicate(true))


# ════════════════════════════════════════════════════════════════════
# BUG-REPORT TAB
# ════════════════════════════════════════════════════════════════════

var _bug_desc_edit: TextEdit = null
var _bug_tester_name_edit: LineEdit = null
var _bug_severity_value: String = "Bug"
var _bug_attach_screenshot: bool = true
var _bug_submit_btn: Button = null
var _bug_toast: Label = null
var _bug_open_file_btn: Button = null
var _bug_open_folder_btn: Button = null
var _bug_list_container: VBoxContainer = null
var _bug_db_container: VBoxContainer = null
var _bug_db_toast: Label = null
var _bug_delete_armed: Dictionary = {}  # bug_id → bool (2-Klick-Confirm-State)


func _build_bugreport() -> void:
	_bug_desc_edit = null
	_bug_tester_name_edit = null
	_bug_submit_btn = null
	_bug_toast = null
	_bug_open_file_btn = null
	_bug_open_folder_btn = null
	_bug_list_container = null
	_bug_db_container = null
	_bug_db_toast = null
	_bug_delete_armed.clear()
	_bug_severity_dropdown_row()
	_bug_tester_name_row()
	_bug_description_row()
	_bug_screenshot_row()
	_bug_submit_row()
	_bug_open_buttons_row()
	_bug_path_hint_row()
	_bug_list_section()
	_bug_db_section()
	_refresh_bug_buttons_state()


func _bug_severity_dropdown_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_SEVERITY"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.add_item(Loc.t("OPT_BUG_SEV_CRASH"))
	ob.add_item(Loc.t("OPT_BUG_SEV_BUG"))
	ob.add_item(Loc.t("OPT_BUG_SEV_GLITCH"))
	ob.add_item(Loc.t("OPT_BUG_SEV_SUGGESTION"))
	ob.selected = 1
	_bug_severity_value = "Bug"
	CyberDropdownScript.apply(ob)
	ob.item_selected.connect(func(idx: int):
		_bug_severity_value = ["Crash", "Bug", "Glitch", "Suggestion"][idx]
	)
	val_col.add_child(ob)


func _bug_tester_name_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_TESTER_NAME"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	_bug_tester_name_edit = LineEdit.new()
	_bug_tester_name_edit.placeholder_text = Loc.t("OPT_BUG_TESTER_NAME")
	_bug_tester_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	PixelMenuStyle.style_pixel_line_edit(_bug_tester_name_edit, 16)
	val_col.add_child(_bug_tester_name_edit)


func _bug_description_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_DESC"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	_bug_desc_edit = TextEdit.new()
	_bug_desc_edit.placeholder_text = Loc.t("OPT_BUG_DESC_PLACEHOLDER")
	_bug_desc_edit.custom_minimum_size = Vector2(0, 124)
	_bug_desc_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bug_desc_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	PixelMenuStyle.style_pixel_text_edit(_bug_desc_edit, 16)
	_bug_desc_edit.text_changed.connect(_refresh_bug_buttons_state)
	val_col.add_child(_bug_desc_edit)


func _bug_screenshot_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_SCREENSHOT"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_col.add_child(spacer)
	var tg = CyberToggleScene.new()
	tg.set_on(_bug_attach_screenshot)
	readout.text = "ON" if _bug_attach_screenshot else "OFF"
	readout.add_theme_color_override("font_color", C_OK if _bug_attach_screenshot else C_INK_FAINT)
	tg.toggled.connect(func(v: bool):
		_bug_attach_screenshot = v
		readout.text = "ON" if v else "OFF"
		readout.add_theme_color_override("font_color", C_OK if v else C_INK_FAINT)
	)
	val_col.add_child(tg)


func _bug_submit_row() -> void:
	var parts = _row_shell(Loc.t("OPT_BUG_SUBMIT"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	_bug_submit_btn = Button.new()
	_bug_submit_btn.text = Loc.t("OPT_BUG_SUBMIT")
	_bug_submit_btn.custom_minimum_size = Vector2(260, 48)
	PixelMenuStyle.apply_pixel_button(_bug_submit_btn, &"amber", 15, 48.0)
	_bug_submit_btn.disabled = true
	_bug_submit_btn.pressed.connect(_on_bug_submit_pressed)
	val_col.add_child(_bug_submit_btn)
	_bug_toast = Label.new()
	_bug_toast.text = ""
	_bug_toast.add_theme_font_override("font", FONT_MONO)
	_bug_toast.add_theme_font_size_override("font_size", 15)
	val_col.add_child(_bug_toast)


func _bug_open_buttons_row() -> void:
	var parts = _row_shell("", "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	_bug_open_file_btn = Button.new()
	_bug_open_file_btn.text = Loc.t("OPT_BUG_OPEN_FILE")
	_bug_open_file_btn.custom_minimum_size = Vector2(230, 46)
	PixelMenuStyle.apply_pixel_button(_bug_open_file_btn, &"cyan", 14, 46.0)
	_bug_open_file_btn.pressed.connect(_on_bug_open_file_pressed)
	val_col.add_child(_bug_open_file_btn)
	_bug_open_folder_btn = Button.new()
	_bug_open_folder_btn.text = Loc.t("OPT_BUG_OPEN_FOLDER")
	_bug_open_folder_btn.custom_minimum_size = Vector2(230, 46)
	PixelMenuStyle.apply_pixel_button(_bug_open_folder_btn, &"cyan", 14, 46.0)
	_bug_open_folder_btn.pressed.connect(_on_bug_open_folder_pressed)
	val_col.add_child(_bug_open_folder_btn)


func _bug_path_hint_row() -> void:
	var parts = _row_shell("", "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""
	var hint := Label.new()
	hint.text = "→ %s" % BugReporter._path_for_reports()
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", C_INK_FAINT)
	val_col.add_child(hint)


func _refresh_bug_buttons_state() -> void:
	if _bug_submit_btn != null and _bug_desc_edit != null:
		_bug_submit_btn.disabled = _bug_desc_edit.text.strip_edges() == ""
	var file_exists := FileAccess.file_exists(BugReporter._path_for_reports())
	if _bug_open_file_btn != null:
		_bug_open_file_btn.disabled = not file_exists
	if _bug_open_folder_btn != null:
		_bug_open_folder_btn.disabled = not file_exists


func _on_bug_submit_pressed() -> void:
	if _bug_desc_edit == null:
		return
	var desc := _bug_desc_edit.text.strip_edges()
	if desc == "":
		return
	var tester := _bug_tester_name_edit.text.strip_edges() if _bug_tester_name_edit != null else ""
	var r: Dictionary = BugReporter.submit_report(desc, _bug_severity_value, _bug_attach_screenshot, tester)
	if r.get("ok", false):
		# Upload-Status abwarten (async), Toast initial auf "sende…".
		var uploader = get_node_or_null("/root/BugUploader")
		if uploader != null and uploader.is_enabled():
			_bug_toast.text = Loc.t("OPT_BUG_SENDING")
			_bug_toast.add_theme_color_override("font_color", Color(0.85, 0.85, 0.3))
			if not uploader.upload_finished.is_connected(_on_bug_upload_finished):
				uploader.upload_finished.connect(_on_bug_upload_finished, CONNECT_ONE_SHOT)
		else:
			_bug_toast.text = Loc.t("OPT_BUG_SAVED") % r["bug_id"]
			_bug_toast.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4))
		_bug_desc_edit.text = ""
		_refresh_bug_buttons_state()
		_refresh_bug_list()
	else:
		_bug_toast.text = Loc.t("OPT_BUG_ERROR")
		_bug_toast.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
	_bug_toast.modulate.a = 1.0


## Upload-Resultat von BugUploader → Toast aktualisieren + ausfaden.
func _on_bug_upload_finished(ok: bool) -> void:
	if not is_instance_valid(_bug_toast):
		return
	if is_instance_valid(_toast_tween):
		_toast_tween.kill()
		_toast_tween = null
	if ok:
		_bug_toast.text = Loc.t("OPT_BUG_SENT")
		_bug_toast.add_theme_color_override("font_color", Color(0.2, 0.95, 0.4))
	else:
		_bug_toast.text = Loc.t("OPT_BUG_QUEUED")
		_bug_toast.add_theme_color_override("font_color", Color(0.95, 0.7, 0.2))
	_bug_toast.modulate.a = 1.0
	var reduced_motion: bool = SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	var tween := create_tween()
	_toast_tween = tween
	tween.tween_interval(4.0)
	if not reduced_motion:
		tween.tween_property(_bug_toast, "modulate:a", 0.0, 0.6)
	tween.tween_callback(func():
		if _toast_tween == tween:
			_toast_tween = null
		if is_instance_valid(_bug_toast):
			_bug_toast.text = ""
			_bug_toast.modulate.a = 1.0
	)


func _on_bug_open_file_pressed() -> void:
	var abs_path := ProjectSettings.globalize_path(BugReporter._path_for_reports())
	_open_with_fallback(abs_path, "file")


func _on_bug_open_folder_pressed() -> void:
	var abs_dir := ProjectSettings.globalize_path(BugReporter._path_for_reports().get_base_dir())
	# Trailing-Slash für robustes Verhalten mit xdg-open / dolphin
	if not abs_dir.ends_with("/"):
		abs_dir += "/"
	_open_with_fallback(abs_dir, "folder")


## Robuster Open-Helper: shell_open → xdg-open → dolphin/nautilus, mit Logging.
## OS.shell_open ist auf Wayland/KDE für Directories manchmal unzuverlässig.
func _open_with_fallback(abs_path: String, kind: String) -> void:
	print("[BugReport] open ", kind, ": ", abs_path)
	var err := OS.shell_open(abs_path)
	if err == OK:
		return
	push_warning("[BugReport] shell_open returned %d, trying xdg-open" % err)
	if OS.has_feature("linux"):
		var pid := OS.create_process("xdg-open", [abs_path])
		if pid > 0:
			return
		push_warning("[BugReport] xdg-open failed, trying dolphin")
		pid = OS.create_process("dolphin", [abs_path])
		if pid > 0:
			return
		push_warning("[BugReport] dolphin failed, trying nautilus")
		OS.create_process("nautilus", [abs_path])


func _bug_list_section() -> void:
	# Header-Zeile (nutzt row_shell für konsistentes Styling)
	var parts = _row_shell(Loc.t("OPT_BUG_LIST_HEADER"), "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""

	_bug_list_container = VBoxContainer.new()
	_bug_list_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bug_list_container.add_theme_constant_override("separation", 4)
	val_col.add_child(_bug_list_container)
	_refresh_bug_list()


func _refresh_bug_list() -> void:
	if _bug_list_container == null:
		return
	for c in _bug_list_container.get_children():
		c.queue_free()
	_bug_delete_armed.clear()

	var bugs: Array = BugReporter.list_bugs()
	if bugs.size() == 0:
		var lbl := Label.new()
		lbl.text = Loc.t("OPT_BUG_LIST_EMPTY")
		lbl.add_theme_color_override("font_color", C_INK_FAINT)
		lbl.add_theme_font_size_override("font_size", 16)
		_bug_list_container.add_child(lbl)
		return

	for b in bugs:
		_bug_list_container.add_child(_make_bug_list_row(b))


func _make_bug_list_row(bug: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var id_lbl := Label.new()
	id_lbl.text = "#%d" % int(bug["id"])
	id_lbl.custom_minimum_size = Vector2(50, 0)
	id_lbl.add_theme_color_override("font_color", C_SECONDARY)
	id_lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(id_lbl)

	var bug_id_for_status := int(bug["id"])
	var current_status: String = String(bug.get("status", "open"))
	var status_btn := Button.new()
	status_btn.custom_minimum_size = Vector2(100, 0)
	status_btn.add_theme_font_size_override("font_size", 14)
	_apply_status_btn_style(status_btn, current_status)
	status_btn.pressed.connect(func(): _on_bug_status_toggle(bug_id_for_status))
	row.add_child(status_btn)

	var sev_lbl := Label.new()
	sev_lbl.text = String(bug["severity"]).to_upper()
	sev_lbl.custom_minimum_size = Vector2(80, 0)
	sev_lbl.add_theme_color_override("font_color", _severity_color(String(bug["severity"])))
	sev_lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(sev_lbl)

	var ts_lbl := Label.new()
	ts_lbl.text = String(bug["timestamp"]).replace("T", " ")
	ts_lbl.custom_minimum_size = Vector2(160, 0)
	ts_lbl.add_theme_color_override("font_color", C_INK_FAINT)
	ts_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(ts_lbl)

	var desc_text := String(bug["desc"])
	if desc_text.length() > 60:
		desc_text = desc_text.substr(0, 57) + "..."
	var desc_lbl := Label.new()
	desc_lbl.text = desc_text
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_color_override("font_color", C_INK)
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.clip_text = true
	row.add_child(desc_lbl)

	var bug_id := int(bug["id"])
	var del_btn := Button.new()
	del_btn.text = Loc.t("OPT_BUG_DELETE")
	del_btn.custom_minimum_size = Vector2(200, 0)
	del_btn.add_theme_font_size_override("font_size", 14)
	del_btn.pressed.connect(func(): _on_bug_delete_pressed(bug_id, del_btn))
	row.add_child(del_btn)

	return row


## Editor/Dev-only DB-Sektion. Nur gebaut wenn BugFetcher existiert + enabled.
## Node-Referenz statt bare Global (Autoload-Order-Robustheit, vgl. bug_reporter Fix).
func _bug_db_section() -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null or not fetcher.is_enabled():
		return

	var parts = _row_shell(Loc.t("OPT_BUG_LIST_HEADER") + " (DB)", "")
	var val_col: HBoxContainer = parts[0]
	var readout: Label = parts[1]
	readout.text = ""

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 6)
	val_col.add_child(col)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	col.add_child(btn_row)

	var pull_btn := Button.new()
	pull_btn.text = Loc.t("OPT_BUG_DB_PULL")
	pull_btn.add_theme_font_size_override("font_size", 16)
	pull_btn.pressed.connect(_on_bug_pull_pressed)
	btn_row.add_child(pull_btn)

	_bug_db_toast = Label.new()
	_bug_db_toast.text = ""
	_bug_db_toast.add_theme_font_size_override("font_size", 16)
	btn_row.add_child(_bug_db_toast)

	_bug_db_container = VBoxContainer.new()
	_bug_db_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bug_db_container.add_theme_constant_override("separation", 4)
	col.add_child(_bug_db_container)


func _on_bug_pull_pressed() -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null or not fetcher.is_enabled():
		return
	if is_instance_valid(_bug_db_toast):
		_bug_db_toast.text = Loc.t("OPT_BUG_DB_PULLING")
	var bugs: Array = await fetcher.fetch_bugs()
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_render_db_list(bugs)
	var added: int = fetcher.sync_to_markdown(bugs)
	_refresh_bug_list()
	if is_instance_valid(_bug_db_toast):
		_bug_db_toast.text = Loc.t("OPT_BUG_DB_PULLED") % added


func _render_db_list(bugs: Array) -> void:
	if not is_instance_valid(_bug_db_container):
		return
	for c in _bug_db_container.get_children():
		c.queue_free()
	if bugs.is_empty():
		var lbl := Label.new()
		lbl.text = Loc.t("OPT_BUG_DB_EMPTY")
		lbl.add_theme_color_override("font_color", C_INK_FAINT)
		lbl.add_theme_font_size_override("font_size", 16)
		_bug_db_container.add_child(lbl)
		return
	for b in bugs:
		if b is Dictionary:
			_bug_db_container.add_child(_make_db_row(b))


func _make_db_row(bug: Dictionary) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var id_str := str(bug.get("id", ""))
	var status: String = String(bug.get("status", "open"))
	var status_btn := Button.new()
	status_btn.custom_minimum_size = Vector2(100, 0)
	status_btn.add_theme_font_size_override("font_size", 14)
	_apply_status_btn_style(status_btn, status)
	status_btn.pressed.connect(func(): _on_db_status_toggle(id_str, status))
	row.add_child(status_btn)

	var sev := String(bug.get("severity", "?"))
	var sev_lbl := Label.new()
	sev_lbl.text = sev.to_upper()
	sev_lbl.custom_minimum_size = Vector2(80, 0)
	sev_lbl.add_theme_color_override("font_color", _severity_color(sev))
	sev_lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(sev_lbl)

	var tester_lbl := Label.new()
	tester_lbl.text = String(bug.get("tester_name", "")) if bug.get("tester_name") else "(anonym)"
	tester_lbl.custom_minimum_size = Vector2(120, 0)
	tester_lbl.add_theme_color_override("font_color", C_SECONDARY)
	tester_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(tester_lbl)

	var desc_text := String(bug.get("description", ""))
	if desc_text.length() > 50:
		desc_text = desc_text.substr(0, 47) + "..."
	var desc_lbl := Label.new()
	desc_lbl.text = desc_text
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_color_override("font_color", C_INK)
	desc_lbl.add_theme_font_size_override("font_size", 16)
	desc_lbl.clip_text = true
	row.add_child(desc_lbl)

	var ts_lbl := Label.new()
	ts_lbl.text = String(bug.get("created_at", "")).replace("T", " ").substr(0, 19)
	ts_lbl.custom_minimum_size = Vector2(160, 0)
	ts_lbl.add_theme_color_override("font_color", C_INK_FAINT)
	ts_lbl.add_theme_font_size_override("font_size", 14)
	row.add_child(ts_lbl)

	return row


func _on_db_status_toggle(id: String, current: String) -> void:
	var fetcher = get_node_or_null("/root/BugFetcher")
	if fetcher == null or not fetcher.is_enabled():
		return
	var new_status := "fixed" if current == "open" else "open"
	var ok: bool = await fetcher.set_status(id, new_status)
	if not is_instance_valid(self) or not is_inside_tree() or not visible or current_tab != "bugreport":
		return
	if ok:
		_on_bug_pull_pressed()


func _severity_color(sev: String) -> Color:
	match sev:
		"Crash":      return Color(1.0, 0.3, 0.3)
		"Bug":        return Color(1.0, 0.6, 0.3)
		"Glitch":     return Color(0.9, 0.9, 0.4)
		"Suggestion": return Color(0.4, 0.8, 1.0)
	return C_INK


func _apply_status_btn_style(btn: Button, status: String) -> void:
	if status == "fixed":
		btn.text = Loc.t("OPT_BUG_STATUS_FIXED")
		btn.add_theme_color_override("font_color", Color(0.3, 0.95, 0.4))
		btn.add_theme_color_override("font_hover_color", Color(0.5, 1.0, 0.55))
	else:
		btn.text = Loc.t("OPT_BUG_STATUS_OPEN")
		btn.add_theme_color_override("font_color", Color(1.0, 0.6, 0.3))
		btn.add_theme_color_override("font_hover_color", Color(1.0, 0.75, 0.5))


func _on_bug_status_toggle(bug_id: int) -> void:
	# Aktuellen Status holen, flippen
	var bugs: Array = BugReporter.list_bugs()
	var current := "open"
	for b in bugs:
		if int(b["id"]) == bug_id:
			current = String(b.get("status", "open"))
			break
	var new_status := "fixed" if current == "open" else "open"
	if BugReporter.set_bug_status(bug_id, new_status):
		_refresh_bug_list()


func _on_bug_delete_pressed(bug_id: int, btn: Button) -> void:
	if not _bug_delete_armed.get(bug_id, false):
		_bug_delete_armed[bug_id] = true
		btn.text = Loc.t("OPT_BUG_DELETE_CONFIRM")
		btn.add_theme_color_override("font_color", Color(1, 0.3, 0.3))
		# Auto-disarm nach 3s
		var tween := create_tween()
		tween.tween_interval(3.0)
		tween.tween_callback(func():
			if is_instance_valid(btn) and _bug_delete_armed.get(bug_id, false):
				_bug_delete_armed[bug_id] = false
				btn.text = Loc.t("OPT_BUG_DELETE")
				btn.remove_theme_color_override("font_color")
		)
		return
	# 2. Klick → wirklich löschen
	if BugReporter.delete_bug(bug_id):
		_refresh_bug_list()
		_refresh_bug_buttons_state()

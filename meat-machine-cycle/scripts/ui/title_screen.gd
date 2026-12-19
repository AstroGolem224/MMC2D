## Title Screen — Background-Video + "press any key".
extends Control

const _MENU_TRACK := preload("res://assets/music/menus/clawmachinegames_mmc_ost_track_0_mmc_title_track.ogg")

@onready var bg_video:      VideoStreamPlayer = $BgClip/BgVideo
@onready var press_any_key: Label             = $PressAnyKey

var _accepting_input: bool = false
var _blink_timer:     float = 0.0
var _ui_root:         Control = null


func _ready() -> void:
	# PERF-202: Reines Menü → FPS hart auf 60 cappen + low_processor_usage_mode.
	# Verhindert ungekapptes Rendern der iGPU (Hitze/Coil-Whine) im Idle.
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	# RENDER-302: Reines Menü → Postprocess-Stack (CRT + Glow) aus.
	# Spart den BackBuffer-Pass + die Glow-Mip-Pyramide auf der iGPU.
	# Beim Verlassen (_exit_tree) wieder an, sofern das User-Setting es erlaubt.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	bg_video.finished.connect(func() -> void:
		if is_instance_valid(bg_video) and bg_video.is_inside_tree():
			bg_video.play()
	)

	if MusicManager:
		MusicManager.menu_track = _MENU_TRACK
		MusicManager.play_menu()

	# Veraltetes hartkodiertes Scene-VersionLabel ("v0.1.0") ausblenden
	var legacy_ver := get_node_or_null("VersionLabel") as Control
	if legacy_ver:
		legacy_ver.visible = false

	var version_str: String = ProjectSettings.get_setting("application/config/version", "dev")
	var ver_lbl := Label.new()
	ver_lbl.name = "PixelVersionLabel"
	ver_lbl.set("layout_mode", 1)
	ver_lbl.anchor_left = 0.0; ver_lbl.anchor_top    = 1.0
	ver_lbl.anchor_right = 0.0; ver_lbl.anchor_bottom = 1.0
	ver_lbl.offset_left = 18.0; ver_lbl.offset_top    = -34.0
	ver_lbl.offset_right = 260.0; ver_lbl.offset_bottom = -10.0
	ver_lbl.text = "MEATCORP OS // v" + version_str
	ver_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	ver_lbl.add_theme_font_size_override("font_size", 14)
	ver_lbl.add_theme_color_override("font_color", Color(PixelMenuStyle.COL_STEEL_DIM.r, PixelMenuStyle.COL_STEEL_DIM.g, PixelMenuStyle.COL_STEEL_DIM.b, 0.78))
	add_child(ver_lbl)

	press_any_key.text = Loc.t("TITLE_PRESS_ANY") if Loc else "[ TASTE DRUECKEN ]"
	if Loc and Loc.has_signal(&"language_changed") and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	press_any_key.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	press_any_key.offset_left = -280.0
	press_any_key.offset_right = 280.0
	press_any_key.offset_top = 86.0
	press_any_key.offset_bottom = 142.0
	press_any_key.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	press_any_key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	press_any_key.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	press_any_key.add_theme_font_size_override("font_size", 22)
	press_any_key.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	press_any_key.add_theme_constant_override("outline_size", 3)
	press_any_key.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.96))
	press_any_key.add_theme_stylebox_override("normal", PixelMenuStyle.make_badge_panel(true, 26.0, 26.0, 10.0))
	press_any_key.modulate = Color.WHITE
	_setup_16_9_wrapper()
	# LOAD4-03: Theora-Decoder-Start erst NACH dem ersten gerenderten Frame
	# (autoplay=false in title_screen.tscn). Am Ende von _ready(), damit der
	# await nicht Letterbox-Aufbau/Musik/Input um einen Frame verzoegert.
	await get_tree().process_frame
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_accepting_input = true
	if is_instance_valid(bg_video):
		bg_video.play()


func _on_language_changed(_lang: String) -> void:
	if is_instance_valid(press_any_key) and Loc:
		press_any_key.text = Loc.t("TITLE_PRESS_ANY")


func _setup_16_9_wrapper() -> void:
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
	arc.add_child(_ui_root)
	for child: Node in get_children().duplicate():
		if child != lb and child != arc:
			child.reparent(_ui_root, false)
	move_child(lb, 0)


func _process(delta: float) -> void:
	if not _accepting_input:
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		press_any_key.modulate.a = 1.0
		return
	_blink_timer = fmod(_blink_timer + delta, 1.4)
	press_any_key.modulate.a = 1.0 if _blink_timer < 0.9 else 0.0


func _input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = true
	elif event is InputEventMouseButton and event.pressed:
		pressed = true
	elif event is InputEventJoypadButton and event.pressed:
		pressed = true
	if not pressed:
		return
	if _accepting_input:
		var vp := get_viewport()
		if vp:
			vp.set_input_as_handled()
		_go_to_menu()


func _go_to_menu() -> void:
	if not _accepting_input or not is_inside_tree():
		return
	_accepting_input = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _exit_tree() -> void:
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	# PERF-202: User-FPS-Limit beim Verlassen des Menüs wiederherstellen.
	# Folge-Menüs cappen in ihrem _ready erneut; Gameplay läuft wieder am Limit.
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# RENDER-302: Menü-Mode aufheben. set_menu_mode(false) komponiert mit dem
	# User-Setting — Postprocess wird nur an, wenn der User es nicht global aus hat.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)

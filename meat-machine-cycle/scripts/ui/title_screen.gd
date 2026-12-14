## Title Screen — Background-Video + "press any key".
extends Control

const _MENU_TRACK := preload("res://assets/music/menus/clawmachinegames_mmc_ost_track_0_mmc_title_track.mp3")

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
	bg_video.finished.connect(func(): bg_video.play())

	if MusicManager:
		MusicManager.menu_track = _MENU_TRACK
		MusicManager.play_menu()

	var version_str: String = ProjectSettings.get_setting("application/config/version", "dev")
	var ver_lbl := Label.new()
	ver_lbl.set("layout_mode", 1)
	ver_lbl.anchor_left = 0.0; ver_lbl.anchor_top    = 1.0
	ver_lbl.anchor_right = 0.0; ver_lbl.anchor_bottom = 1.0
	ver_lbl.offset_left = 10.0; ver_lbl.offset_top    = -28.0
	ver_lbl.offset_right = 200.0; ver_lbl.offset_bottom = -8.0
	ver_lbl.text = "v" + version_str
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5, 0.6))
	add_child(ver_lbl)

	press_any_key.text = Loc.t("TITLE_PRESS_ANY") if Loc else "[ TASTE DRUECKEN ]"
	press_any_key.modulate.a = 1.0
	_accepting_input = true
	_setup_16_9_wrapper()
	# LOAD4-03: Theora-Decoder-Start erst NACH dem ersten gerenderten Frame
	# (autoplay=false in title_screen.tscn). Am Ende von _ready(), damit der
	# await nicht Letterbox-Aufbau/Musik/Input um einen Frame verzoegert.
	await get_tree().process_frame
	if is_instance_valid(bg_video):
		bg_video.play()


func _setup_16_9_wrapper() -> void:
	var lb := ColorRect.new()
	lb.color = Color.BLACK
	lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lb)
	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_HEIGHT_CONTROLS_WIDTH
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
	_blink_timer += delta
	press_any_key.modulate.a = 1.0 if fmod(_blink_timer, 1.4) < 0.9 else 0.0


func _input(event: InputEvent) -> void:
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
		_go_to_menu()


func _go_to_menu() -> void:
	_accepting_input = false
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _exit_tree() -> void:
	# PERF-202: User-FPS-Limit beim Verlassen des Menüs wiederherstellen.
	# Folge-Menüs cappen in ihrem _ready erneut; Gameplay läuft wieder am Limit.
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# RENDER-302: Menü-Mode aufheben. set_menu_mode(false) komponiert mit dem
	# User-Setting — Postprocess wird nur an, wenn der User es nicht global aus hat.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)

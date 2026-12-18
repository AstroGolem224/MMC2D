## Koop-Bestaetigungs-Szene (M0): beweist den host-getriggerten synchronen Load.
## Bewusst RunManager-FREI — im einheitlichen PixelMenuStyle (MMC2D v0.4).
extends Control

const _BG_SERVER := preload("res://assets/ui/pixel_menu/biome_results/biome_result_02_server.png")

@onready var _panel: PanelContainer = $Panel
@onready var _title: Label = $Panel/VBox/Title
@onready var _info: Label = $Panel/VBox/InfoLabel
@onready var _back_btn: Button = $Panel/VBox/BackButton


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_back_btn.pressed.connect(_on_back)
	if Loc and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	_apply_pixelart_styling()
	_refresh_texts()
	_back_btn.grab_focus.call_deferred()


func _exit_tree() -> void:
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_lang: String) -> void:
	_refresh_texts()


func _refresh_texts() -> void:
	_title.text = Loc.t("COOP_CONNECTED_TITLE") if Loc else "KOOP VERBUNDEN"
	_back_btn.text = Loc.t("COOP_BTN_BACK") if Loc else "ZURÜCK"
	if CoopManager.is_host():
		var fmt := Loc.t("COOP_CONNECTED_PLAYERS") if Loc else "Spieler: %d"
		_info.text = fmt % CoopManager.player_count()
	else:
		_info.text = Loc.t("COOP_CONNECTED_HOST") if Loc else "Verbunden mit Host"


func _apply_pixelart_styling() -> void:
	var bg_tex := TextureRect.new()
	bg_tex.name = "CoopBackdrop"
	bg_tex.texture = _BG_SERVER
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)
	move_child(bg_tex, 0)

	var dimmer := ColorRect.new()
	dimmer.color = Color(0.014, 0.022, 0.038, 0.76)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dimmer)
	move_child(dimmer, 1)

	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.offset_left = -310.0; _panel.offset_right = 310.0
	_panel.offset_top = -175.0; _panel.offset_bottom = 175.0
	_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(30.0, 24.0))

	var vbox := _panel.get_node("VBox") as VBoxContainer
	var hz := PixelMenuStyle.make_hazard_bar(12.0)
	vbox.add_child(hz)
	vbox.move_child(hz, 0)

	_title.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_title.add_theme_font_size_override("font_size", 24)
	_title.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN_BRIGHT)

	_info.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_info.add_theme_font_size_override("font_size", 18)
	_info.add_theme_color_override("font_color", PixelMenuStyle.COL_PAPER)

	PixelMenuStyle.apply_pixel_button(_back_btn, &"danger", 16, 54.0)


func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_back()


var _leaving: bool = false


func _on_back() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -6.0)
	CoopManager.leave()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")

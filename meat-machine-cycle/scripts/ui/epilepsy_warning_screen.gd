## Statischer Splash vor dem Titel: Fotosensibilitaets-/Epilepsie-Hinweis (kein Video, kein Blinken).
## Im einheitlichen PixelMenuStyle-Terminal-Rahmen (MMC2D v0.4) — streng statisch!
extends Control

@onready var _panel_margin: MarginContainer = $Center/Panel
@onready var _title_lbl: Label = $Center/Panel/VBox/TitleLabel
@onready var _body_lbl: Label = $Center/Panel/VBox/BodyLabel
@onready var _continue_lbl: Label = $Center/Panel/VBox/ContinueLabel

var _accepting_input: bool = false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_apply_pixelart_styling()
	_apply_loc()
	if Loc and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	_accepting_input = true


func _exit_tree() -> void:
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _apply_pixelart_styling() -> void:
	var bg := get_node_or_null("Background") as ColorRect
	if bg:
		bg.color = PixelMenuStyle.COL_VOID

	# VBox in PixelMenuStyle Terminal-Panel rahmen (Pfade $Center/Panel/VBox/... bleiben erhalten?
	# Nein: @onready Referenzen sind bereits gebunden — PanelContainer um VBox legen!)
	var vbox := _panel_margin.get_node_or_null("VBox") as VBoxContainer
	if vbox:
		var frame := PanelContainer.new()
		frame.name = "WarningTerminalPanel"
		frame.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		frame.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(42.0, 32.0))
		_panel_margin.add_child(frame)
		vbox.reparent(frame, false)
		vbox.custom_minimum_size = Vector2(820.0, 0.0)
		vbox.add_theme_constant_override("separation", 20)

		var hz := PixelMenuStyle.make_hazard_bar(12.0)
		vbox.add_child(hz)
		vbox.move_child(hz, 0)

		var tag := Label.new()
		tag.name = "SafetyTag"
		tag.text = Loc.t("EPILEPSY_TAG") if Loc else "// MEAT CORP · SICHERHEITSHINWEIS //"
		tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		tag.add_theme_font_size_override("font_size", 14)
		tag.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
		vbox.add_child(tag)
		vbox.move_child(tag, 1)

		var div1 := PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.42))
		vbox.add_child(div1)
		vbox.move_child(div1, _title_lbl.get_index() + 1)

		var div2 := PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.28))
		vbox.add_child(div2)
		vbox.move_child(div2, _continue_lbl.get_index())

	_title_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_title_lbl.add_theme_font_size_override("font_size", 24)
	_title_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)

	_body_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_body_lbl.add_theme_font_size_override("font_size", 19)
	_body_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_PAPER)

	_continue_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_continue_lbl.add_theme_font_size_override("font_size", 18)
	_continue_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN_BRIGHT)


func _on_language_changed(_new_lang: String) -> void:
	_apply_loc()


func _apply_loc() -> void:
	if Loc:
		var tag := find_child("SafetyTag", true, false) as Label
		if is_instance_valid(tag):
			tag.text = Loc.t("EPILEPSY_TAG")
		_title_lbl.text = Loc.t("EPILEPSY_TITLE")
		_body_lbl.text = Loc.t("EPILEPSY_BODY")
		_continue_lbl.text = Loc.t("EPILEPSY_CONTINUE")


func _input(event: InputEvent) -> void:
	if not _accepting_input or not is_inside_tree() or (OptionsMenu and OptionsMenu.visible):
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
	_accepting_input = false
	var vp := get_viewport()
	if vp:
		vp.set_input_as_handled()
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")

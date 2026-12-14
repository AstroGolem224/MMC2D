## Statischer Splash vor dem Titel: Fotosensibilitäts-/Epilepsie-Hinweis (kein Video, kein Blinken).
extends Control

@onready var _title_lbl: Label = $Center/Panel/VBox/TitleLabel
@onready var _body_lbl: Label = $Center/Panel/VBox/BodyLabel
@onready var _continue_lbl: Label = $Center/Panel/VBox/ContinueLabel

var _accepting_input: bool = false


func _ready() -> void:
	_apply_loc()
	if Loc and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	_accepting_input = true


func _exit_tree() -> void:
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _on_language_changed(_new_lang: String) -> void:
	_apply_loc()


func _apply_loc() -> void:
	if Loc:
		_title_lbl.text = Loc.t("EPILEPSY_TITLE")
		_body_lbl.text = Loc.t("EPILEPSY_BODY")
		_continue_lbl.text = Loc.t("EPILEPSY_CONTINUE")


func _input(event: InputEvent) -> void:
	var pressed := false
	if event is InputEventKey and event.pressed and not event.echo:
		pressed = true
	elif event is InputEventMouseButton and event.pressed:
		pressed = true
	elif event is InputEventJoypadButton and event.pressed:
		pressed = true
	if not pressed or not _accepting_input:
		return
	_accepting_input = false
	get_tree().change_scene_to_file("res://scenes/ui/title_screen.tscn")

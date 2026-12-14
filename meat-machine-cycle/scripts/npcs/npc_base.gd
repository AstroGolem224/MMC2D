## NpcBase — Basisklasse fuer Safe-Zone NPCs.
## Area2D-basiert; zeichnet Sprite via _draw(), zeigt Prompt bei Spieler-Naehe.
## Subklassen ueberschreiben _create_visual() und _on_interacted().

class_name NpcBase
extends Area2D

signal interacted()

const INTERACT_RADIUS: float = 90.0
const JETBRAINS_FONT := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

var _player_in_range: bool = false
var _prompt_label: Label = null
var _name_label: Label = null

@export var npc_display_name: String = "NPC"


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2  # PlayerBody (layer 2)

	var shape := CircleShape2D.new()
	shape.radius = INTERACT_RADIUS
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)

	_create_visual()
	_build_labels()

	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _create_visual() -> void:
	pass  # Subklassen zeichnen ihren Sprite


func _build_labels() -> void:
	_name_label = Label.new()
	_name_label.text = npc_display_name
	_name_label.add_theme_font_override("font", JETBRAINS_FONT)
	_name_label.add_theme_font_size_override("font_size", 13)
	_name_label.add_theme_color_override("font_color", Color(0.051, 0.910, 0.961, 1.0))
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_name_label.position = Vector2(-60, -52)
	_name_label.custom_minimum_size = Vector2(120, 0)
	add_child(_name_label)

	_prompt_label = Label.new()
	_prompt_label.text = "[E] Interagieren"
	_prompt_label.add_theme_font_override("font", JETBRAINS_FONT)
	_prompt_label.add_theme_font_size_override("font_size", 11)
	_prompt_label.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85, 0.9))
	_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_label.position = Vector2(-60, -36)
	_prompt_label.custom_minimum_size = Vector2(120, 0)
	_prompt_label.visible = false
	add_child(_prompt_label)


func _unhandled_input(event: InputEvent) -> void:
	if _player_in_range and event.is_action_pressed(&"interact"):
		_on_interacted()


func _on_interacted() -> void:
	interacted.emit()


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = true
		if _prompt_label:
			_prompt_label.visible = true


func _on_body_exited(body: Node2D) -> void:
	if body.is_in_group("player"):
		_player_in_range = false
		if _prompt_label:
			_prompt_label.visible = false

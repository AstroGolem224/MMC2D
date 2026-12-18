## kantine_suppenterrine.gd
## Geworfene Suppenterrine. Fliegt zur Zielposition, spawnt Pfuetze beim Aufprall.
## Vorher-sehbarer Parabelwurf (lineare Bewegung zur letzten Spielerposition).

class_name KantineSuppenterrine
extends Node2D

const PFUETZE_SCENE := preload("res://scenes/enemies/04_cafeteria/kantine_pfuetze.tscn")
const SPEED: float = 230.0

@export var target_position: Vector2 = Vector2.ZERO
@export var is_rage: bool = false


func _ready() -> void:
	add_to_group(&"wrap_shift_listener")


func on_wrap_world_shift(shift: Vector2) -> void:
	target_position += shift


func _process(delta: float) -> void:
	var to_target := target_position - global_position
	if to_target.length() <= SPEED * delta:
		global_position = target_position
		_land()
	else:
		global_position += to_target.normalized() * SPEED * delta


func _draw() -> void:
	draw_circle(Vector2.ZERO, 7.0, Color(0.55, 0.88, 0.2, 1.0))
	draw_arc(Vector2.ZERO, 7.0, 0.0, TAU, 12, Color(0.2, 0.5, 0.1, 1.0), 1.5)


func _land() -> void:
	var parent := get_parent()
	if CoopManager.should_simulate() and is_instance_valid(parent):
		var pfuetze := PFUETZE_SCENE.instantiate() as KantinePfuetze
		pfuetze.global_position = global_position
		pfuetze.pfuetze_radius = 80.0
		pfuetze.duration = 6.0
		pfuetze.slow_fraction = 0.40
		pfuetze.dot_per_second = 5.0
		if is_rage:
			pfuetze.dot_per_second = 9.0
			pfuetze.tint = Color(0.7, 0.35, 0.05, 0.45)
		SceneHelper.add_child_deferred_safe(parent, pfuetze)
	queue_free()

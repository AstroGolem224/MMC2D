## Health Pickup — seltener Drop von Gegnern, heilt den Spieler.
## Pillenflasche-Sprite, magnetisch einsaugbar wie XP-Kristalle.

class_name HealthPickup
extends Area2D

const _TEX := preload("res://assets/pickups/heal_pickup.png")

@export var heal_amount: float = 20.0

const DROP_CHANCE: float = 0.04
const TARGET_SIZE: float = 24.0
const MAGNET_SPEED: float = 400.0
const COLLECT_DISTANCE: float = 20.0

var _being_magnetized: bool = false
var _being_collected: bool = false
var _target: Node2D = null


func _ready() -> void:
	collision_layer = 1 << 7  # Layer 8: Pickup layer (shared with all pickups for magnet detection)
	collision_mask = 2
	add_to_group("pickup")
	add_to_group("health_pickup")

	_create_visual()
	_create_collision()

	body_entered.connect(_on_body_entered)

	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2.ONE, 0.25).from(Vector2(0.2, 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)

	position += Vector2(randf_range(-20, 20), randf_range(-20, 20))
	set_physics_process(false)


func _physics_process(delta: float) -> void:
	if _being_collected or not _being_magnetized:
		set_physics_process(false)
		return
	if not is_instance_valid(_target):
		_target = null
		_being_magnetized = false
		set_physics_process(false)
		return
	var diff := _target.global_position - global_position
	if not is_finite(diff.x) or not is_finite(diff.y):
		return
	var dist := diff.length()
	if dist <= COLLECT_DISTANCE:
		_collect()
		return
	var speed := MAGNET_SPEED * (1.0 + 100.0 / maxf(dist, 10.0))
	var step := minf(dist, maxf(0.0, speed * delta))
	global_position += (diff / dist) * step
	if dist - step <= COLLECT_DISTANCE:
		_collect()


func start_magnetize(player: Node2D) -> void:
	if _being_collected or not is_instance_valid(player):
		return
	if _being_magnetized and is_instance_valid(_target):
		return
	_being_magnetized = true
	_target = player
	set_physics_process(true)


func _create_visual() -> void:
	var spr := Sprite2D.new()
	spr.texture = _TEX
	var tex_size := _TEX.get_size()
	var sc := TARGET_SIZE / maxf(tex_size.x, tex_size.y)
	spr.scale = Vector2(sc, sc)
	add_child(spr)


func _create_collision() -> void:
	var shape := CircleShape2D.new()
	shape.radius = TARGET_SIZE * 0.6
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player"):
		_target = body
		_collect()


func _collect() -> void:
	if _being_collected:
		return
	_being_collected = true
	var healer: Node2D = _target
	if not healer or not is_instance_valid(healer):
		healer = PlayerQueryCache.get_player()
	if healer and healer.has_method("heal"):
		healer.heal(heal_amount)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.1)
	tween.tween_callback(queue_free)
	set_deferred("monitoring", false)


## Statische Methode: Würfelt ob ein Health-Pickup droppen soll.
## luck skaliert die Drop-Chance: DROP_CHANCE * (1 + luck * 0.03).
static func try_drop(parent: Node, pos: Vector2, luck: float = 0.0) -> void:
	var chance := DROP_CHANCE * (1.0 + luck * 0.03)
	if randf() > chance:
		return
	var pickup := HealthPickup.new()
	pickup.global_position = pos
	parent.call_deferred("add_child", pickup)

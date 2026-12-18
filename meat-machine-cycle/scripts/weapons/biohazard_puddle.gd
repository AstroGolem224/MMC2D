class_name BiohazardPuddle
extends Area2D
## Spawned on enemy kill by Biohazard Spitter upgrade.
## Player walks through it to heal +HEAL_AMOUNT HP.

const HEAL_AMOUNT: float = 1.0
const LIFETIME: float = 1.5

var _consumed: bool = false
var _elapsed: float = 0.0
var _glow: Sprite2D = null


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 2  # Player CharacterBody2D layer
	monitoring = true
	body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_elapsed += delta
	var t: float = _elapsed / LIFETIME
	if is_instance_valid(_glow):
		# Playtest 2026-06-12: 30% transparenter (0.65 -> 0.455)
		_glow.modulate.a = 0.455 * (1.0 - t)
		if not (SettingsManager and SettingsManager.get_reduced_motion()):
			_glow.rotation += delta * 1.2
	if _elapsed >= LIFETIME:
		queue_free()


func setup(radius: float) -> void:
	for child in get_children():
		if child is CollisionShape2D:
			var col := child as CollisionShape2D
			if col.shape is CircleShape2D:
				# SWARM-BUG-69: Shape vor Mutation duplizieren — SubResources werden
				# zwischen allen Instanzen derselben Scene geteilt (vgl. projectile.gd).
				col.shape = col.shape.duplicate()
				(col.shape as CircleShape2D).radius = radius
	_glow = get_node_or_null("Glow") as Sprite2D
	if _glow:
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _on_body_entered(body: Node2D) -> void:
	if _consumed:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player"):
		return
	_consumed = true
	if body.has_method("heal"):
		# SWARM-BUG-51: heal() emittiert player_healed bereits selbst
		# (CharacterController, skaliert mit healing_multiplier) — kein eigener Emit.
		body.heal(HEAL_AMOUNT)
	if is_instance_valid(_glow):
		var tw := create_tween()
		tw.tween_property(_glow, "modulate:a", 0.0, 0.15)
		tw.tween_callback(queue_free)
	else:
		queue_free()

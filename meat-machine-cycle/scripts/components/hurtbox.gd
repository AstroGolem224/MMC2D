class_name Hurtbox
extends Area2D
## Hurtbox: Empfängt Schaden von Hitboxes und leitet per Signal weiter.
##
## Abhängigkeiten: Hitbox ruft receive_hit; CharacterController verbindet hit_received.
## Verwendung: Als Child des Charakters; is_player bestimmt Layer (4 vs 5).
## Invariante: Bei invincible=true wird receive_hit ignoriert, kein Signal.

signal hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node)

@export var is_player: bool = true

var invincible: bool = false
var last_is_crit: bool = false


func _ready() -> void:
	# mask=0: Hurtbox sucht keine Kollisionen, wird von Hitbox (mask auf uns) getroffen
	monitoring = false
	if is_player:
		collision_layer = 1 << 3  # Layer 4: Player Hurtbox
		collision_mask = 0
	else:
		collision_layer = 1 << 4  # Layer 5: Enemy Hurtbox
		collision_mask = 0


func receive_hit(damage: float, knockback_force: float, direction: Vector2, source: Node, is_crit: bool = false) -> void:
	if invincible:
		return
	last_is_crit = is_crit
	hit_received.emit(damage, knockback_force, direction, source)

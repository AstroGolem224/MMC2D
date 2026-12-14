## gy_yoga_weirdo.gd
class_name GyYogaWeirdo
extends EnemyBase

const MOVE_SPEED: float = 76.3
const DODGE_COOLDOWN: float = 4.0
const DODGE_DIST: float = 130.0
var _dodge_timer: float = 0.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_dodge_timer += delta
	if _dodge_timer >= DODGE_COOLDOWN:
		_dodge_timer = 0.0
		var angle := randf() * TAU
		global_position += Vector2(cos(angle), sin(angle)) * DODGE_DIST
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity
	move_and_slide()

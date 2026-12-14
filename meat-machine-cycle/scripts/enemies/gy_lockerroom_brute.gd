## gy_lockerroom_brute.gd
class_name GyLockerroomBrute
extends EnemyBase

const MOVE_SPEED: float = 47.6

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * MOVE_SPEED * move_speed_multiplier + knockback_velocity
	move_and_slide()

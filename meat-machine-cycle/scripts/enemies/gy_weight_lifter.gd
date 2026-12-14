## gy_weight_lifter.gd
class_name GyWeightLifter
extends EnemyBase

const MOVE_SPEED: float = 27.3

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity
	move_and_slide()

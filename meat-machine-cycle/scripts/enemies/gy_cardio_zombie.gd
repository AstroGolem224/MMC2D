## gy_cardio_zombie.gd
class_name GyCardioZombie
extends EnemyBase

const MOVE_SPEED: float = 39.2

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity
	move_and_slide()

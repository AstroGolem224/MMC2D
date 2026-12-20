## gy_treadmill_victim.gd
class_name GyTreadmillVictim
extends EnemyBase

const MOVE_SPEED: float = 133.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var player := _get_target()
	if not player:
		return
	move_with_fast_path(get_navigation_direction_to_player() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)

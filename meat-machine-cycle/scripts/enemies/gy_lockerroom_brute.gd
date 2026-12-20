## gy_lockerroom_brute.gd
class_name GyLockerroomBrute
extends EnemyBase

const MOVE_SPEED: float = 47.6

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var player := _get_target()
	if not player:
		return
	var base_spd := enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else MOVE_SPEED
	move_with_fast_path(get_navigation_direction_to_player() * base_spd * move_speed_multiplier + knockback_velocity, delta, false)

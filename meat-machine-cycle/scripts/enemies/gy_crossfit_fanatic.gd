## gy_crossfit_fanatic.gd
class_name GyCrossfitFanatic
extends EnemyBase

const BASE_SPEED: float = 91.7
const BURST_SPEED: float = 168.0
const BURST_DURATION: float = 0.5
const BURST_COOLDOWN: float = 3.0
var _burst_timer: float = 0.0
var _burst_active: float = 0.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_burst_timer += delta
	if _burst_active > 0.0:
		_burst_active -= delta
	if _burst_timer >= BURST_COOLDOWN:
		_burst_timer = 0.0
		_burst_active = BURST_DURATION
	var player := _get_target()
	if not player:
		return
	var base_spd := enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else BASE_SPEED
	var spd := base_spd * (BURST_SPEED / BASE_SPEED) if _burst_active > 0.0 else base_spd
	move_with_fast_path(get_navigation_direction_to_player() * spd * move_speed_multiplier + knockback_velocity, delta, false)

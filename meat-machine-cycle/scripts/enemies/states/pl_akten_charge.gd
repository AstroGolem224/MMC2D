## pl_akten_charge.gd
## Direction-locked chase. Lockt Richtung beim Enter, kein Re-Homing.
## Exit nach Attack wenn im Range — keinen Idle-Exit (gibt nie auf).

extends State

var _enemy: EnemyBase
var _locked_dir: Vector2 = Vector2.ZERO
var _attack_range: float = 40.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy:
		_locked_dir = _enemy.get_navigation_direction_to_player()
		if _enemy.enemy_data:
			_attack_range = _enemy.enemy_data.attack_range


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	if _locked_dir == Vector2.ZERO or _enemy.is_on_wall():
		_locked_dir = _enemy.get_navigation_direction_to_player()
		if _locked_dir == Vector2.ZERO:
			return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq <= _attack_range * _attack_range and _enemy.has_line_of_sight_to_player():
		var sm := get_parent()
		if sm and sm.has_node("Attack"):
			finished.emit("Attack", {})
			return
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 110.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	_enemy.velocity = _locked_dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()

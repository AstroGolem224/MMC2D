extends State
## Gegner verfolgt den Spieler.

var _enemy: EnemyBase
var _attack_range: float = 40.0
var _lose_range: float = 400.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy and _enemy.enemy_data:
		_attack_range = _enemy.enemy_data.attack_range
		_lose_range = _enemy.enemy_data.attack_range * 3.0


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq > _lose_range * _lose_range:
		finished.emit("Idle", {})
		return
	if dist_sq <= _attack_range * _attack_range and _enemy.has_line_of_sight_to_player():
		var sm := get_parent()
		if sm and sm.has_node("Attack"):
			finished.emit("Attack", {})
			return
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 80.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier * _enemy.decoration_speed_multiplier
	_enemy.velocity = dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()

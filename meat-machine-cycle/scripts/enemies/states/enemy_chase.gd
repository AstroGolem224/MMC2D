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


var _wall_slide_sign: float = 0.0
var _wall_slide_timer: float = 0.0


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq > _lose_range * _lose_range:
		finished.emit("Idle", {})
		return
	if dist_sq <= _attack_range * _attack_range:
		var sm := get_parent()
		if sm and sm.has_node("Attack"):
			finished.emit("Attack", {})
			return
	var dir := _enemy.get_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 80.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier * _enemy.decoration_speed_multiplier

	if _wall_slide_timer > 0.0:
		_wall_slide_timer -= delta

	# Smooth doorway routing: if pushing head-on into a wall, steer along the wall tangent
	if _enemy.is_on_wall() and _enemy.get_slide_collision_count() > 0:
		var n := _enemy.get_slide_collision(0).get_normal()
		if dir.dot(n) < -0.45:
			var t1 := Vector2(-n.y, n.x)
			if _wall_slide_timer <= 0.0 or _wall_slide_sign == 0.0:
				var proj := dir.dot(t1)
				if absf(proj) > 0.12:
					_wall_slide_sign = 1.0 if proj > 0.0 else -1.0
				else:
					_wall_slide_sign = 1.0 if ((_enemy.get_instance_id() & 1) == 0) else -1.0
				_wall_slide_timer = 0.45
			var tangent := t1 * _wall_slide_sign
			dir = (dir * 0.35 + tangent * 0.95).normalized()

	_enemy.velocity = dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()

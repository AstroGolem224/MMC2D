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
	if _enemy.is_target_stealthed():
		finished.emit("Idle", {})
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq > _lose_range * _lose_range:
		finished.emit("Idle", {})
		return
	if _enemy.can_attack and dist_sq <= _attack_range * _attack_range and _enemy.has_line_of_sight_to_player():
		var sm := get_parent()
		if sm and sm.has_node("Attack"):
			finished.emit("Attack", {})
			return
	# Offscreen non-boss trash LOD: step move_and_slide at staggered 30 Hz (2x step velocity)
	# when no knockback is active — identical average speed and collision accuracy, half the Physics2D work.
	var offscreen_lod := (not _enemy.is_on_screen_cached()) and _enemy.knockback_velocity.length_squared() <= 1.0 and not _enemy.is_in_group(&"boss")
	if offscreen_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 80.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier * _enemy.decoration_speed_multiplier
	var base_vel := dir * speed + _enemy.knockback_velocity
	if offscreen_lod:
		_enemy.velocity = base_vel * 2.0
		_enemy.move_and_slide()
		_enemy.velocity = base_vel
	else:
		_enemy.velocity = base_vel
		_enemy.move_and_slide()

extends State
## Gegner verfolgt den Spieler.

var _enemy: EnemyBase
var _attack_range: float = 40.0
var _attack_range_sq: float = 1600.0
var _lose_range: float = 400.0
var _lose_range_sq: float = 160000.0
var _base_speed: float = 80.0
var _has_attack_state: bool = false
var _is_boss: bool = false


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy:
		_is_boss = _enemy.is_in_group(&"boss")
		if _enemy.enemy_data:
			_attack_range = _enemy.enemy_data.attack_range
			_lose_range = _enemy.enemy_data.attack_range * 3.0
			_base_speed = _enemy.enemy_data.move_speed
		else:
			_base_speed = 80.0
	_attack_range_sq = _attack_range * _attack_range
	_lose_range_sq = _lose_range * _lose_range
	var sm := get_parent()
	_has_attack_state = sm != null and sm.has_node("Attack")


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var kb := _enemy.knockback_velocity
	var dense_lod := (not _is_boss) and kb == Vector2.ZERO and (not _enemy.is_on_screen_cached() or (EnemyQueryCache != null and EnemyQueryCache._cache_2d.size() >= 120))
	if dense_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return
	if _enemy.is_target_stealthed():
		finished.emit("Idle", {})
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq > _lose_range_sq:
		finished.emit("Idle", {})
		return
	if _has_attack_state and _enemy.can_attack and dist_sq <= _attack_range_sq \
			and (((int(Engine.get_physics_frames()) + _enemy.get_instance_id()) & 3) == 0) \
			and _enemy.has_line_of_sight_to_player():
		finished.emit("Attack", {})
		return
	# Offscreen / dense-swarm non-boss trash LOD: step at staggered 30 Hz (2x velocity/dt)
	# when no knockback is active — identical average speed and collision accuracy, half the Physics2D work.
	var dir := _enemy.get_navigation_direction_to_player(dist_sq)
	var speed: float = _base_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier * _enemy.decoration_speed_multiplier
	var base_vel := dir * speed + kb
	if dense_lod:
		_enemy.move_with_fast_path(base_vel * 2.0, delta, _is_boss)
		_enemy.velocity = base_vel
	else:
		_enemy.move_with_fast_path(base_vel, delta, _is_boss)

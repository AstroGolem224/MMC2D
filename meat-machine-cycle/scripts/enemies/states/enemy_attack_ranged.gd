extends State
## Ranged-Angriff: Feuert Projektile (Spam Bot).
## burst_count + burst_interval lesen aus EnemyData (Default 1 / 0.12s).

var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _burst_count: int = 0
var _burst_timer: float = 0.0
var _retreat_speed: float = 100.0
var _is_boss: bool = false


func _get_burst_size() -> int:
	if _enemy and _enemy.enemy_data and _enemy.enemy_data.burst_count > 0:
		return _enemy.enemy_data.burst_count
	return 1


func _get_burst_interval() -> float:
	if _enemy and _enemy.enemy_data and _enemy.enemy_data.burst_interval > 0.0:
		return _enemy.enemy_data.burst_interval
	return 0.12


func _get_projectile_speed() -> float:
	if _enemy and _enemy.enemy_data and _enemy.enemy_data.projectile_speed > 0.0:
		return _enemy.enemy_data.projectile_speed
	return 175.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_is_boss = _enemy.is_in_group(&"boss") if _enemy else false
	_attack_timer = 0.0
	_burst_count = 0


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	if _enemy.is_target_stealthed():
		_burst_count = 0
		finished.emit("Idle", {})
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	var attack_range: float = _enemy.enemy_data.attack_range if _enemy.enemy_data else 200.0

	if ((int(Engine.get_physics_frames()) + _enemy.get_instance_id()) % 6) == 0:
		if not _enemy.has_line_of_sight_to_player():
			finished.emit("Chase", {})
			return
	if dist_sq > (attack_range * 2.0) * (attack_range * 2.0):
		finished.emit("Chase", {})
		return

	# Halte Abstand: Retreat bei < 100px
	if dist_sq < 10000.0:
		var away := -_enemy.get_direction_to_player()
		_enemy.move_with_fast_path(away * _retreat_speed + _enemy.knockback_velocity, delta, _is_boss)
	elif _enemy.knockback_velocity != Vector2.ZERO:
		_enemy.move_with_fast_path(_enemy.knockback_velocity, delta, _is_boss)
	else:
		_enemy.velocity = Vector2.ZERO

	if not _enemy.can_attack:
		_burst_count = 0
		return

	# Burst-Mechanik
	if _burst_count > 0:
		_burst_timer -= delta
		if _burst_timer <= 0.0:
			_fire_projectile()
			_burst_count -= 1
			_burst_timer = _get_burst_interval()
		return

	_attack_timer -= delta
	if _attack_timer <= 0.0 and dist_sq <= attack_range * attack_range:
		_burst_count = _get_burst_size()
		_burst_timer = 0.0
		var cooldown: float = _enemy.enemy_data.attack_cooldown if _enemy.enemy_data else 1.5
		_attack_timer = cooldown


# Projektile als Kind von current_scene – nicht vom Gegner – damit sie nach Tod des Gegners weiterfliegen
func _fire_projectile() -> void:
	if not is_instance_valid(_enemy) or not is_instance_valid(_enemy.target) or not _enemy.can_attack or _enemy.is_target_stealthed():
		return
	var proj_scene: PackedScene
	if _enemy.enemy_data and _enemy.enemy_data.projectile_scene:
		proj_scene = _enemy.enemy_data.projectile_scene
	else:
		proj_scene = preload("res://scenes/weapons/enemy_projectile.tscn")
	if not proj_scene:
		return
	# R3-PERF-01: Gegner-Projektile poolen; Fallback auf instantiate bei Nicht-Projectile-Scene.
	var proj: Node2D = Projectile.acquire(proj_scene)
	if proj == null:
		proj = proj_scene.instantiate()
	if not EnemyBase.spawn_into_scene(_enemy.get_tree(), proj):
		return
	proj.global_position = _enemy.global_position
	var dir := _enemy.get_direction_to_player()
	var dmg: float = (_enemy.enemy_data.damage_on_contact if _enemy.enemy_data else 10.0) * _enemy.outgoing_damage_multiplier
	if proj.has_method("launch"):
		proj.launch(dir, dmg, _get_projectile_speed())

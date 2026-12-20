## enemy_idle.gd
## Gegner bewegt sich immer Richtung Spieler — langsam im Idle, schnell im Chase.
## Wechsel zu Chase ab Detection-Range (nahe genug für volle Aggro).

extends State

@export var detection_range: float = 200.0
const IDLE_SPEED_FACTOR: float = 0.5

var _enemy: EnemyBase
var _detect_range_sq: float = 40000.0
var _idle_speed: float = 40.0
var _is_boss: bool = false


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy:
		_is_boss = _enemy.is_in_group(&"boss")
		if _enemy.enemy_data:
			detection_range = maxf(_enemy.enemy_data.attack_range * 1.5, 150.0)
			_idle_speed = _enemy.enemy_data.move_speed * IDLE_SPEED_FACTOR
		else:
			_idle_speed = 80.0 * IDLE_SPEED_FACTOR
	_detect_range_sq = detection_range * detection_range


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var kb := _enemy.knockback_velocity
	var dense_lod := (not _is_boss) and kb == Vector2.ZERO and (not _enemy.is_on_screen_cached() or (EnemyQueryCache != null and EnemyQueryCache._cache_2d.size() >= 120))
	if dense_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return
	if _enemy.is_target_stealthed():
		if kb != Vector2.ZERO:
			_enemy.move_with_fast_path(kb, delta, _is_boss)
		else:
			_enemy.velocity = Vector2.ZERO
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq < _detect_range_sq:
		finished.emit("Chase", {})
		return
	var dir := _enemy.get_navigation_direction_to_player(dist_sq)
	var speed: float = _idle_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	var base_vel := dir * speed + kb
	if dense_lod:
		_enemy.move_with_fast_path(base_vel * 2.0, delta, _is_boss)
		_enemy.velocity = base_vel
	else:
		_enemy.move_with_fast_path(base_vel, delta, _is_boss)

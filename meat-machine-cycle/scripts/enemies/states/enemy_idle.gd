## enemy_idle.gd
## Gegner bewegt sich immer Richtung Spieler — langsam im Idle, schnell im Chase.
## Wechsel zu Chase ab Detection-Range (nahe genug für volle Aggro).

extends State

@export var detection_range: float = 200.0
const IDLE_SPEED_FACTOR: float = 0.5

var _enemy: EnemyBase


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy and _enemy.enemy_data:
		detection_range = maxf(_enemy.enemy_data.attack_range * 1.5, 150.0)


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	if _enemy.is_target_stealthed():
		_enemy.velocity = _enemy.knockback_velocity
		_enemy.move_and_slide()
		return
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 80.0) * IDLE_SPEED_FACTOR * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	_enemy.velocity = dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()
	if _enemy.get_distance_squared_to_player() < detection_range * detection_range:
		finished.emit("Chase", {})

extends State
## Boss Melee-Angriff: Schwerer Schlag + Stomp-Pause für Reaktionsfenster.

var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _attack_cooldown: float = 1.2
var _stomp_pause: float = 0.0  # Kurze Pause nach Angriff — Spieler kann ausweichen


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy and _enemy.enemy_data:
		_attack_cooldown = _enemy.enemy_data.attack_cooldown
	_attack_timer = 0.0
	_stomp_pause = 0.0
	_try_attack()


func physics_update(delta: float) -> void:
	if not _enemy:
		return

	# Nach Angriff kurz stehen bleiben (Reaktionsfenster)
	if _stomp_pause > 0.0:
		_stomp_pause -= delta
		_enemy.velocity = _enemy.knockback_velocity
		_enemy.move_and_slide()
		return

	_attack_timer -= delta
	var dist_sq := _enemy.get_distance_squared_to_player()
	var attack_range: float = _enemy.enemy_data.attack_range if _enemy.enemy_data else 60.0

	if dist_sq > (attack_range * 2.0) * (attack_range * 2.0) or not _enemy.has_line_of_sight_to_player():
		finished.emit("Chase", {})
		return

	# Langsam auf Spieler zu während Cooldown
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 80.0) * 0.5 * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier * _enemy.decoration_speed_multiplier
	_enemy.velocity = dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()

	if _attack_timer <= 0.0 and dist_sq <= attack_range * attack_range:
		_try_attack()
		_attack_timer = _attack_cooldown
		_stomp_pause = 0.15  # 150ms Pause nach Schlag


func _try_attack() -> void:
	if not _enemy:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	var tgt := _enemy._get_target()
	if not EnemyBase.is_live_player(tgt):
		return
	if tgt.has_method("take_damage"):
		var dmg: float = (_enemy.enemy_data.damage_on_contact if _enemy.enemy_data else 15.0) * _enemy.outgoing_damage_multiplier
		tgt.take_damage(dmg, _enemy)

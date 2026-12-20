## gy_towel_whipper.gd
class_name GyTowelWhipper
extends EnemyBase

const PREFERRED_DIST: float = 200.0
const ATTACK_RANGE: float = 240.0
const ATTACK_DAMAGE: float = 15.0
const ATTACK_COOLDOWN: float = 3.0
const MOVE_SPEED: float = 56.7
var _atk_timer: float = 0.0

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_atk_timer += delta
	var player := _get_target()
	if not player:
		return
	var dist := global_position.distance_to(player.global_position)
	var dir := (player.global_position - global_position).normalized()
	var has_los := has_line_of_sight_to_player()
	if dist > PREFERRED_DIST + 40.0 or not has_los:
		move_with_fast_path(get_navigation_direction_to_player() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)
	elif dist < PREFERRED_DIST - 40.0:
		move_with_fast_path(-dir * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)
	elif knockback_velocity != Vector2.ZERO:
		move_with_fast_path(knockback_velocity, delta, false)
	else:
		velocity = Vector2.ZERO
	if can_attack and not is_target_stealthed() and has_los and _atk_timer >= (enemy_data.attack_cooldown if enemy_data and enemy_data.attack_cooldown > 0.0 else ATTACK_COOLDOWN) and dist <= (enemy_data.attack_range if enemy_data and enemy_data.attack_range > 0.0 else ATTACK_RANGE):
		_atk_timer = 0.0
		## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
		if player.has_method("take_damage"):
			player.take_damage((enemy_data.damage_on_contact if enemy_data else ATTACK_DAMAGE) * outgoing_damage_multiplier, self)

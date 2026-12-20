extends State
## Melee-Angriff: Kontakt-Schaden über Hitbox/Hurtbox-System (Cubicle Drone).

var _enemy: EnemyBase
var _hitbox: Hitbox
var _attack_timer: float = 0.0
var _attack_cooldown: float = 0.8
var _lose_range_sq: float = 3600.0
var _melee_speed: float = 40.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	var attack_range := 40.0
	if _enemy and _enemy.enemy_data:
		_attack_cooldown = _enemy.enemy_data.attack_cooldown
		attack_range = _enemy.enemy_data.attack_range
		_melee_speed = _enemy.enemy_data.move_speed * 0.5
	else:
		_melee_speed = 40.0
	_lose_range_sq = (attack_range * 1.5) * (attack_range * 1.5)
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	if _hitbox:
		_hitbox.set_active(_enemy.can_attack and not _enemy.is_target_stealthed())
	_attack_timer = _attack_cooldown


func exit() -> void:
	if _hitbox:
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	if _enemy.is_target_stealthed():
		finished.emit("Idle", {})
		return
	if not _enemy.can_attack:
		if _hitbox and _hitbox.monitoring:
			_hitbox.set_active(false)
		finished.emit("Chase", {})
		return
	if _hitbox and not _hitbox.monitoring:
		_hitbox.set_active(true)
	_attack_timer -= delta
	var dist_sq := _enemy.get_distance_squared_to_player()

	if dist_sq > _lose_range_sq:
		finished.emit("Chase", {})
		return
	if ((int(Engine.get_physics_frames()) + _enemy.get_instance_id()) % 6) == 0 and not _enemy.has_line_of_sight_to_player():
		finished.emit("Chase", {})
		return

	var dir := _enemy.get_navigation_direction_to_player(dist_sq)
	_enemy.velocity = dir * _melee_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier + _enemy.knockback_velocity
	_enemy.move_and_slide()

	if _attack_timer <= 0.0:
		_pulse_hitbox()
		_attack_timer = _attack_cooldown


## Re-checks overlapping hurtboxes for sustained contact damage.
func _pulse_hitbox() -> void:
	if not _hitbox or not _enemy.can_attack or not CoopManager.should_simulate():
		return
	# Compute from base damage_on_contact * outgoing_damage_multiplier (avoids squaring
	# outgoing_damage_multiplier since _hitbox.damage already includes it via _sync_contact_hitbox).
	var dmg: float = _hitbox.damage
	if _enemy.enemy_data and _enemy.enemy_data.damage_on_contact > 0.0:
		dmg = _enemy.enemy_data.damage_on_contact * _enemy.outgoing_damage_multiplier
	for area_raw: Variant in _hitbox.get_overlapping_areas().duplicate():
		if is_instance_valid(area_raw) and area_raw is Hurtbox:
			var hurtbox := area_raw as Hurtbox
			if not hurtbox.is_player or not EnemyBase.is_live_player(hurtbox.get_parent()):
				continue
			var dir := (hurtbox.global_position - _hitbox.global_position).normalized()
			hurtbox.receive_hit(dmg, _hitbox.knockback_force, dir, _enemy)

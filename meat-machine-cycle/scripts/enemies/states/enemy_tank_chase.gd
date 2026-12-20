extends State
## Firewall Tank Chase — Langsam aber unaufhaltsam. Nimmt reduzierten Knockback.
## Geht direkt auf den Spieler zu, kein Angriffs-State nötig (Kontaktschaden reicht).

var _enemy: EnemyBase
var _hitbox: Hitbox = null
var _base_speed: float = 50.0
var _is_boss: bool = false
var _hit_radius_sq: float = 2500.0
var _contact_cd: float = 0.0
var _contact_tick: float = 0.5


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	# Firewall ist immun gegen Knockback (halbiert)
	if _enemy:
		_is_boss = _enemy.is_in_group(&"boss")
		_base_speed = _enemy.enemy_data.move_speed if _enemy.enemy_data else 50.0
		_enemy.knockback_velocity *= 0.3
		# Kontaktschaden IST der Angriff (s.o.) — die Tank-Szenen liefern die Hitbox
		# aber mit monitoring/monitorable=false aus. Bosse schalten die Hitbox scharf;
		# Non-Boss-Tanks pruefen direkt gegen EnemyBase.get_live_players() (0 BVH-Pairs).
		_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
		var hit_r := 40.0
		if _hitbox:
			_contact_tick = maxf(0.1, _hitbox.contact_tick_interval)
			for ch in _hitbox.get_children():
				if ch is CollisionShape2D:
					var sh := (ch as CollisionShape2D).shape
					if sh is CircleShape2D:
						hit_r = (sh as CircleShape2D).radius + 14.0
						break
					elif sh is RectangleShape2D:
						var sz := (sh as RectangleShape2D).size
						hit_r = maxf(sz.x, sz.y) * 0.5 + 14.0
						break
			if _is_boss and _enemy.can_attack and not _enemy.is_target_stealthed():
				_hitbox.set_active(true)
			else:
				_hitbox.set_active(false)
		_hit_radius_sq = hit_r * hit_r
		_contact_cd = 0.0


func exit() -> void:
	if _hitbox and is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func _tick_direct_contact(delta: float) -> void:
	if _contact_cd > 0.0:
		_contact_cd -= delta
		return
	if not _hitbox or not is_instance_valid(_hitbox) or not _enemy.can_attack or not CoopManager.should_simulate():
		return
	var hpos := _hitbox.global_position
	var hit_any := false
	for p: Node2D in EnemyBase.get_live_players(_enemy.target):
		if hpos.distance_squared_to(p.global_position) > _hit_radius_sq:
			continue
		var hurtbox := p.get_node_or_null("Hurtbox") as Hurtbox
		if not is_instance_valid(hurtbox) or not hurtbox.is_player or not EnemyBase.is_live_player(hurtbox.get_parent()):
			continue
		var dmg: float = _hitbox.damage
		if _enemy.enemy_data and _enemy.enemy_data.damage_on_contact > 0.0:
			dmg = _enemy.enemy_data.damage_on_contact * _enemy.outgoing_damage_multiplier
		var dir := (hurtbox.global_position - hpos).normalized()
		hurtbox.receive_hit(dmg, _hitbox.knockback_force, dir, _enemy)
		hit_any = true
	if hit_any:
		_contact_cd = _contact_tick


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var kb := _enemy.knockback_velocity
	var offscreen_lod := (not _is_boss) and (not _enemy.is_on_screen_cached()) and kb == Vector2.ZERO
	if offscreen_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		if not _is_boss and _contact_cd > 0.0:
			_contact_cd -= delta
		return
	var stealthed := _enemy.is_target_stealthed()
	var want_hb := _enemy.can_attack and not stealthed
	if _is_boss and _hitbox and is_instance_valid(_hitbox) and _hitbox.monitoring != want_hb:
		_hitbox.set_active(want_hb)
	if stealthed:
		if kb != Vector2.ZERO:
			_enemy.move_with_fast_path(kb, delta, _is_boss)
		else:
			_enemy.velocity = Vector2.ZERO
		return
	if not _is_boss:
		_tick_direct_contact(delta * 2.0 if offscreen_lod else delta)
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = _base_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	var base_vel := dir * speed + kb
	if offscreen_lod:
		_enemy.move_with_fast_path(base_vel * 2.0, delta, _is_boss)
		_enemy.velocity = base_vel
	else:
		_enemy.move_with_fast_path(base_vel, delta, _is_boss)

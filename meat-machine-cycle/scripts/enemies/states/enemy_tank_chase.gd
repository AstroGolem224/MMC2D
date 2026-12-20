extends State
## Firewall Tank Chase — Langsam aber unaufhaltsam. Nimmt reduzierten Knockback.
## Geht direkt auf den Spieler zu, kein Angriffs-State nötig (Kontaktschaden reicht).

var _enemy: EnemyBase
var _hitbox: Hitbox = null
var _base_speed: float = 50.0
var _is_boss: bool = false


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	# Firewall ist immun gegen Knockback (halbiert)
	if _enemy:
		_is_boss = _enemy.is_in_group(&"boss")
		_base_speed = _enemy.enemy_data.move_speed if _enemy.enemy_data else 50.0
		_enemy.knockback_velocity *= 0.3
		# Kontaktschaden IST der Angriff (s.o.) — die Tank-Szenen liefern die Hitbox
		# aber mit monitoring/monitorable=false aus. Zentral hier scharf schalten,
		# sonst machen alle 9 Tank-Mobs (firewall/sr_*/ceo_*/kt_*) null Schaden.
		_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
		if _hitbox:
			if _enemy.can_attack and not _enemy.is_target_stealthed():
				_hitbox.set_active(true)
			else:
				_hitbox.set_active(false)


func exit() -> void:
	if _hitbox and is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	var kb := _enemy.knockback_velocity
	var offscreen_lod := (not _is_boss) and (not _enemy.is_on_screen_cached()) and kb == Vector2.ZERO
	if offscreen_lod and (int(Engine.get_physics_frames()) & 1) != (_enemy._sep_phase & 1):
		return
	var stealthed := _enemy.is_target_stealthed()
	var want_hb := _enemy.can_attack and not stealthed
	if _hitbox and is_instance_valid(_hitbox) and _hitbox.monitoring != want_hb:
		_hitbox.set_active(want_hb)
	if stealthed:
		_enemy.velocity = kb
		if kb != Vector2.ZERO:
			_enemy.move_and_slide()
		return
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = _base_speed * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	var base_vel := dir * speed + kb
	if offscreen_lod:
		_enemy.move_with_fast_path(base_vel * 2.0, delta, _is_boss)
		_enemy.velocity = base_vel
	else:
		_enemy.move_with_fast_path(base_vel, delta, _is_boss)

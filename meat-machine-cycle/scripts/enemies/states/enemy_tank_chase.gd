extends State
## Firewall Tank Chase — Langsam aber unaufhaltsam. Nimmt reduzierten Knockback.
## Geht direkt auf den Spieler zu, kein Angriffs-State nötig (Kontaktschaden reicht).

var _enemy: EnemyBase


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	# Firewall ist immun gegen Knockback (halbiert)
	if _enemy:
		_enemy.knockback_velocity *= 0.3
		# Kontaktschaden IST der Angriff (s.o.) — die Tank-Szenen liefern die Hitbox
		# aber mit monitoring/monitorable=false aus. Zentral hier scharf schalten,
		# sonst machen alle 9 Tank-Mobs (firewall/sr_*/ceo_*/kt_*) null Schaden.
		var hb := _enemy.get_node_or_null("Hitbox") as Hitbox
		if hb:
			hb.set_active(true)


func exit() -> void:
	if _enemy:
		var hb := _enemy.get_node_or_null("Hitbox") as Hitbox
		if hb:
			hb.set_active(false)


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	var dir := _enemy.get_navigation_direction_to_player()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 50.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	_enemy.velocity = dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()

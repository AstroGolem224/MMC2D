extends State
## Player Attack State: Feuert Waffe, kehrt sofort zu Idle/Run zurück.
## In einem Twin-Stick-Shooter ist Attack kein langer State —
## die Waffe feuert und der Spieler bewegt sich weiter.
##
## Verwendung: Von Idle/Run bei primary_fire; ein Frame im State.
## Design: Kein Animations-State nötig — try_fire macht alles, Bewegung bleibt möglich.

var _player: CharacterController


func enter(_previous_state_path: String, _data := {}) -> void:
	_player = character as CharacterController
	if not _player:
		return
	var weapon_manager := _player.get_node_or_null("WeaponManager") as WeaponManager
	if weapon_manager:
		weapon_manager.fire_primary()
	# Nächstes State: Run wenn Bewegung, sonst Idle
	var input_dir := _player.get_movement_input()
	if input_dir.length() > 0.1:
		finished.emit("Run", {})
	else:
		finished.emit("Idle", {})

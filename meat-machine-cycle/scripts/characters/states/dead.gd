extends State
## Player Dead State: Spiel ist vorbei.
##
## Verwendung: End-State nach Tod; Transition bei health_component.died nötig.
## Design: Stoppt Physics, dunkelt Sprite ab; kein exit/Transition — End-State.

var _player: CharacterController


func enter(_previous_state_path: String, _data := {}) -> void:
	_player = character as CharacterController
	if not _player:
		return
	_player.velocity = Vector2.ZERO
	# State Machine läuft weiter (Process), aber Character reagiert nicht mehr
	_player.set_physics_process(false)
	if _player._heal_vfx_tween and _player._heal_vfx_tween.is_valid():
		_player._heal_vfx_tween.kill()
		_player._heal_vfx_tween = null
	if _player.sprite:
		_player.sprite.modulate = Color(0.3, 0.3, 0.3, 0.7)
	# SWARM-BUG-56: Im 1.5s-Fenster bis zum Death-Screen weder weiterfeuern
	# noch weitere Hits kassieren.
	var wm := _player.get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		wm.set_all_auto_fire(false)
		wm.locked = true
	if _player.hurtbox:
		_player.hurtbox.set_deferred("invincible", true)

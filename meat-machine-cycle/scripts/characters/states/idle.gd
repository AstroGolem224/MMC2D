extends State
## Player Idle State: Steht still, wartet auf Input.
##
## Verwendung: Start-State oder nach Run/Hurt, wenn keine Bewegung.
## Transitions: Run (Input), Dash (dash), Attack (primary_fire).

var _player: CharacterController

## BUG-28: Friction beim Ausgleiten ohne Input. Bei slip_factor 0 sofortiger Stopp (wie bisher).
const SLIP_FRICTION_NORMAL: float = 8000.0
const SLIP_FRICTION_ICE: float = 0.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_player = character as CharacterController


func physics_update(delta: float) -> void:
	# Debug: Wenn _player null ist, wurde character nicht als CharacterController gesetzt
	if not _player:
		return
	var input_dir := _player.get_movement_input()
	# BUG-28: Auf rutschigem Boden Restschwung ausgleiten lassen statt sofort zu stoppen.
	if _player.slip_factor > 0.0 and _player.move_velocity.length() > 5.0:
		var friction := lerpf(SLIP_FRICTION_NORMAL, SLIP_FRICTION_ICE, _player.slip_factor)
		_player.move_velocity = _player.move_velocity.move_toward(Vector2.ZERO, friction * delta)
	else:
		_player.move_velocity = Vector2.ZERO
	_player.velocity = _player.move_velocity + _player.knockback_velocity + _player.consume_external_pull()
	_player.move_and_slide()

	# Schwellwert 0.1 vermeidet Drift bei analogen Sticks
	if input_dir.length() > 0.1:
		finished.emit("Run", {})


func wants_input() -> bool:
	return true


func handle_input(event: InputEvent) -> void:
	if not _player:
		return
	if _player.health_component and _player.health_component.is_dead:
		return
	if event.is_action_pressed(&"dash") and _player.can_dash and not _player.dash_disabled:
		finished.emit("Dash", {})
	elif event.is_action_pressed(&"primary_fire"):
		var wm := _player.get_node_or_null("WeaponManager") as WeaponManager
		if wm and not wm.locked:
			wm.fire_primary()

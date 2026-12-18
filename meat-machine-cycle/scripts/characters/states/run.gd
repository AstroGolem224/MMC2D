extends State
## Player Run State: Bewegt sich mit WASD.
##
## Verwendung: Nach Idle bei Bewegungs-Input; Knockback additiv zur Bewegungsgeschwindigkeit.
## Transitions: Idle (kein Input), Dash (dash), Attack (primary_fire).

var _player: CharacterController

## BUG-28: Beschleunigung beim Gleiten. Bei slip_factor 0 wird der Pfad gar nicht benutzt
## (instant). NORMAL ≈ praktisch sofort, ICE = spürbares Hinterherlaufen der Velocity.
const SLIP_ACCEL_NORMAL: float = 8000.0
const SLIP_ACCEL_ICE: float = 450.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_player = character as CharacterController


func physics_update(delta: float) -> void:
	if not _player:
		return
	var input_dir := _player.get_movement_input()
	if input_dir.length() < 0.1:
		finished.emit("Idle", {})
		return
	# Effektive Geschwindigkeit inkl. Soft Cap
	var speed := _player.stats.get_effective_move_speed()
	var target := input_dir.normalized() * speed
	if _player.slip_factor > 0.0:
		# Rutschig: Velocity läuft der Eingabe nach (niedrige Beschleunigung → Gleiten).
		var accel := lerpf(SLIP_ACCEL_NORMAL, SLIP_ACCEL_ICE, _player.slip_factor)
		_player.move_velocity = _player.move_velocity.move_toward(target, accel * delta)
	else:
		# Normaler Boden: instant wie bisher.
		_player.move_velocity = target
	_player.velocity = _player.move_velocity + _player.knockback_velocity + _player.consume_external_pull()
	_player.move_and_slide()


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

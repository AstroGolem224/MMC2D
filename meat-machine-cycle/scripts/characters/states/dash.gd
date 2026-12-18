extends State
## Player Dash State: Schneller Vorstoß mit I-Frames.
##
## Verwendung: Von Idle/Run bei dash-Input; Richtung = Bewegungsinput oder Aim.
## Design: Sofortiger Wechsel zu Idle/Run nach Ablauf, kein separates Nachlade-Fenster.

var _player: CharacterController
var _dash_direction: Vector2
var _dash_timer: float = 0.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_player = character as CharacterController
	if not _player:
		return
	if _player.health_component and _player.health_component.is_dead:
		finished.emit("Dead", {})
		return
	if not _player.can_dash or _player.dash_disabled:
		finished.emit("Idle", {})
		return
	# Fallback: Kein Bewegungsinput -> Zieldirection (Maus) verwenden
	_dash_direction = _player.get_movement_input()
	if _dash_direction.length() < 0.1:
		_dash_direction = _player.get_aim_direction()
	_dash_direction = _dash_direction.normalized()
	_dash_timer = CharacterController.DASH_DURATION * _player.dash_distance_mult
	_player.start_dash()


func physics_update(delta: float) -> void:
	if not _player:
		return
	if _player.health_component and _player.health_component.is_dead:
		finished.emit("Dead", {})
		return
	_dash_timer -= delta
	_player.consume_external_pull()
	_player.velocity = _dash_direction * CharacterController.DASH_SPEED
	_player.move_and_slide()

	if _dash_timer <= 0.0:
		_player.end_dash()
		var input_dir := _player.get_movement_input()
		if input_dir.length() > 0.1:
			finished.emit("Run", {})
		else:
			finished.emit("Idle", {})


func exit() -> void:
	# Bei vorzeitigem State-Wechsel (z.B. durch Dead) Dash-Visuals bereinigen
	if _player:
		_player.end_dash()

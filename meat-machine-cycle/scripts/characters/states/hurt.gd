extends State
## Player Hurt State: Kurzer Stun nach Treffer.
##
## Verwendung: Für Treffer-Stun; erwartet Transition mit data(direction, force).
## Design: Kurzer Stun (0.15s) blockiert andere Inputs; Knockback wird hier angewendet.
## Hinweis: CharacterController._on_hit_received muss StateMachine._transition_to("Hurt", data) aufrufen.

var _player: CharacterController
var _stun_timer: float = 0.0
const STUN_DURATION: float = 0.15


func enter(_previous_state_path: String, data := {}) -> void:
	_player = character as CharacterController
	if _player and _player.health_component and _player.health_component.is_dead:
		finished.emit("Dead", {})
		return
	_stun_timer = STUN_DURATION
	# data: direction + force von transition_to; Invariante: beide Keys optional
	var knockback_dir: Vector2 = data.get("direction", Vector2.ZERO)
	var knockback_force: float = data.get("force", 0.0)
	if knockback_force > 0.0:
		_player.apply_knockback(knockback_force, knockback_dir)


func physics_update(delta: float) -> void:
	if not _player:
		return
	if _player.health_component and _player.health_component.is_dead:
		finished.emit("Dead", {})
		return
	_stun_timer -= delta
	# Gepufferten Pull waehrend Stun abbauen, damit er beim State-Exit nicht gebuendelt einschlaegt
	_player.consume_external_pull()
	# Nur Knockback während Stun, keine Bewegungsinput
	_player.velocity = _player.knockback_velocity
	_player.move_and_slide()
	if _stun_timer <= 0.0:
		finished.emit("Idle", {})

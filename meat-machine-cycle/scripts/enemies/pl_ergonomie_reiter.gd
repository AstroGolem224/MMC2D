## pl_ergonomie_reiter.gd
## Zombie auf Bürostuhl. Chase → Dash mit Wall-Bounce → Chase.
## Dash triggert ab 60–280px Distanz, mit eigenem 3.5s Cooldown
## (unabhängig vom attack_cooldown der EnemyData).

class_name PlErgonomieReiter
extends EnemyBase

const DASH_TRIGGER_RANGE: float = 280.0
const DASH_MIN_RANGE: float = 60.0
const DASH_COOLDOWN: float = 3.5

var _dash_cooldown: float = 1.0


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.0, 0.8)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _dash_cooldown > 0.0:
		_dash_cooldown -= delta
		return
	var dist := get_distance_to_player()
	if dist > DASH_MIN_RANGE and dist < DASH_TRIGGER_RANGE:
		var sm := get_node_or_null("StateMachine")
		if sm and sm.has_node("Attack") and sm.state and sm.state.name == "Chase":
			sm.transition_to("Attack", {})
			_dash_cooldown = DASH_COOLDOWN

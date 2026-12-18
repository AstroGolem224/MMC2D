## ft_debugger.gd
## Ranged-Enemy mit einmaliger Revive-Mechanik.
## Stirbt einmal => reviviert mit 50% HP nach kurzer Animation.
## Zweiter Tod => normal.

class_name FtDebugger
extends EnemyBase

const REVIVE_DELAY: float = 1.5
const REVIVE_HP_FRACTION: float = 0.5

var _has_revived: bool = false
var _is_reviving: bool = false

func _ready() -> void:
	super._ready()
	EnemyIdleAnim.start_bob(sprite as Node2D, 1.2, 1.1)


func _on_died() -> void:
	if _has_revived or _is_reviving or not CoopManager.should_simulate():
		super._on_died()
		return
	_is_reviving = true
	_start_revive()


func _start_revive() -> void:
	if not is_inside_tree():
		_has_revived = true
		super._on_died()
		return
	var sm := get_node_or_null("StateMachine")
	if sm:
		if sm is StateMachine:
			(sm as StateMachine).physics_paused = true
		sm.set_physics_process(false)
		sm.set_process(false)
	velocity = Vector2.ZERO
	if sprite:
		sprite.modulate = Color(1.0, 0.2, 0.2, 0.5)
	var tween := create_tween()
	tween.tween_interval(REVIVE_DELAY)
	tween.tween_callback(_finish_revive)


func _finish_revive() -> void:
	_has_revived = true
	_is_reviving = false
	if not is_inside_tree():
		return
	if health_component:
		health_component.is_dead = false
		health_component.set_hp_from_fraction(REVIVE_HP_FRACTION)
	if sprite:
		sprite.modulate = Color.WHITE
	var sm := get_node_or_null("StateMachine")
	if sm:
		if sm is StateMachine:
			(sm as StateMachine).physics_paused = false
			if not (sm as StateMachine).external_physics_driver:
				sm.set_physics_process(true)
		else:
			sm.set_physics_process(true)
		sm.set_process(true)

class_name PassiveDelegation
extends PassiveEffectBase
## Ingrid — Delegation
## Pro Ally-Kill: +4% Schaden fuer 5s (max 6 Stacks).
## Ab 3 aktiven Stacks: jeder Ally-Kill heilt zudem 1 HP.

const MAX_STACKS: int = 6
const STACK_BONUS: float = 0.04
const STACK_DURATION: float = 5.0
const HEAL_THRESHOLD: int = 3
const HEAL_AMOUNT: float = 1.0

var _elapsed: float = 0.0
var _stack_times: Array[float] = []
var _applied_bonus: float = 0.0


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.ally_enemy_killed.connect(_on_ally_kill)


func process(delta: float) -> void:
	_elapsed += delta
	var old_count := _stack_times.size()
	_stack_times = _stack_times.filter(
		func(t: float) -> bool: return _elapsed - t < STACK_DURATION
	)
	if _stack_times.size() != old_count:
		_sync_bonus()


func _on_ally_kill() -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	if _stack_times.size() < MAX_STACKS:
		_stack_times.append(_elapsed)
		_sync_bonus()
	else:
		_stack_times.pop_front()
		_stack_times.append(_elapsed)
	if _stack_times.size() >= HEAL_THRESHOLD and controller and is_instance_valid(controller):
		controller.heal(HEAL_AMOUNT)


func _sync_bonus() -> void:
	var new_bonus := _stack_times.size() * STACK_BONUS
	stats.damage_multiplier -= _applied_bonus
	stats.damage_multiplier += new_bonus
	_applied_bonus = new_bonus


func cleanup() -> void:
	stats.damage_multiplier -= _applied_bonus
	_applied_bonus = 0.0
	if EventBus and EventBus.ally_enemy_killed.is_connected(_on_ally_kill):
		EventBus.ally_enemy_killed.disconnect(_on_ally_kill)

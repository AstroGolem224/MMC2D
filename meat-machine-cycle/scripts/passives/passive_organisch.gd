class_name PassiveOrganisch
extends PassiveEffectBase
## Dr. Fleisch — Organisch
## 1 HP/s Regeneration.
## Bei erhaltenem Schaden: +5% DMG fuer 5s (max 5 Stacks, individuelle Timer).
## Bei Gegner-Tod: +1% MaxHP heilen.

const REGEN_PER_SECOND: float = 1.0
const MAX_STACKS: int = 5
const STACK_BONUS: float = 0.05
const STACK_DURATION: float = 5.0
const KILL_HEAL_PERCENT: float = 0.01

var _regen_accum: float = 0.0
var _elapsed: float = 0.0
var _stack_times: Array[float] = []
var _applied_mult_bonus: float = 0.0


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.player_damaged.connect(_on_damaged)
		EventBus.enemy_killed.connect(_on_enemy_killed)


func process(delta: float) -> void:
	_elapsed += delta

	# Regen: 1 HP pro Sekunde akkumulieren
	_regen_accum += delta
	if _regen_accum >= 1.0:
		_regen_accum -= 1.0
		if controller and is_instance_valid(controller):
			controller.heal(REGEN_PER_SECOND)

	# Abgelaufene Stacks entfernen
	var old_count := _stack_times.size()
	_stack_times = _stack_times.filter(
		func(t: float) -> bool: return _elapsed - t < STACK_DURATION
	)
	if _stack_times.size() != old_count:
		_sync_mult_bonus()


func _on_enemy_killed(_enemy: Node, _position: Vector2) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	if controller and is_instance_valid(controller):
		controller.heal(stats.max_hp * KILL_HEAL_PERCENT)


func _on_damaged(_amount: float, _source: Node) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	if _stack_times.size() < MAX_STACKS:
		_stack_times.append(_elapsed)
		_sync_mult_bonus()
	else:
		_stack_times.pop_front()
		_stack_times.append(_elapsed)


## Setzt damage_multiplier auf Basis der aktuellen Stack-Anzahl.
## Zieht vorherigen Bonus ab und addiert neuen — kein Drift.
func _sync_mult_bonus() -> void:
	var new_bonus := _stack_times.size() * STACK_BONUS
	stats.damage_multiplier -= _applied_mult_bonus
	stats.damage_multiplier += new_bonus
	_applied_mult_bonus = new_bonus


func cleanup() -> void:
	stats.damage_multiplier -= _applied_mult_bonus
	_applied_mult_bonus = 0.0
	if EventBus and EventBus.player_damaged.is_connected(_on_damaged):
		EventBus.player_damaged.disconnect(_on_damaged)
	if EventBus and EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)

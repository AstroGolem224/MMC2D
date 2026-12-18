class_name PassiveRegulatiorisch
extends PassiveEffectBase
## Sabine — Regulatorische Ueberpruefung
## Aura: Alle Gegner in 120px erhalten staendig SLOWED-Status.
## Compliance Violation: Jeder 5. Hit appliziert SLOWED + WEAKENED (3s) auf den getroffenen Gegner.

const AURA_RADIUS: float = 120.0
const AURA_TICK: float = 1.0
const VIOLATION_CYCLE: int = 5
const VIOLATION_DURATION: float = 3.0

var _tick_timer: float = 0.0
var _hit_count: int = 0

const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")
const _WEAKENED_DATA := preload("res://resources/status_effects/weakened_status.tres")


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.enemy_damaged.connect(_on_enemy_damaged)


func process(delta: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not controller or not is_instance_valid(controller):
		return
	_tick_timer += delta
	if _tick_timer < AURA_TICK:
		return
	_tick_timer = 0.0
	for e_raw: Variant in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var dist := controller.global_position.distance_to(e.global_position)
		if dist <= AURA_RADIUS and e.has_method("apply_status"):
			e.apply_status(_SLOWED_DATA, controller)


func _on_enemy_damaged(enemy: Node, _damage: float) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	_hit_count += 1
	if _hit_count < VIOLATION_CYCLE:
		return
	_hit_count = 0
	if not is_instance_valid(enemy) or not enemy.has_method("apply_status"):
		return
	var slowed := _SLOWED_DATA.duplicate() as StatusEffectData
	slowed.duration = VIOLATION_DURATION
	var weakened := _WEAKENED_DATA.duplicate() as StatusEffectData
	weakened.duration = VIOLATION_DURATION
	enemy.apply_status(slowed, controller)
	enemy.apply_status(weakened, controller)


func cleanup() -> void:
	if EventBus and EventBus.enemy_damaged.is_connected(_on_enemy_damaged):
		EventBus.enemy_damaged.disconnect(_on_enemy_damaged)

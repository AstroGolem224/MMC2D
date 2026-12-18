## ds_integritaet.gd
## Shield-Support. Gibt benachbarten Gegnern 30% Schadensreduktion.
## Wird das Integritaet-Objekt zerstoert, verlieren alle Schilde sofort.
class_name DsIntegritaet
extends EnemyBase

const SHIELD_RADIUS: float = 220.0
const SHIELD_RADIUS_SQ: float = SHIELD_RADIUS * SHIELD_RADIUS
const DAMAGE_REDUCTION: float = 0.30
const PULSE_INTERVAL: float = 2.0

var _shielded_targets: Array[EnemyBase] = []
## Tracks the actual reduction applied per enemy, so removal is always symmetric.
var _applied_reductions: Dictionary = {}
var _pulse_timer: float = 0.0


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_pulse_timer += delta
	if _pulse_timer >= PULSE_INTERVAL:
		_pulse_timer = 0.0
		_update_shields()


func _exit_tree() -> void:
	_remove_shields()
	super._exit_tree()


func _update_shields() -> void:
	_remove_shields()
	var enemies := EnemyQueryCache.get_enemies()
	for node in enemies:
		## EnemyQueryCache kann stale Refs zu queue_freed Nodes halten — ohne
		## is_instance_valid crasht der is-Operator auf freigegebenen Instanzen.
		if not is_instance_valid(node) or node == self or not node is EnemyBase:
			continue
		var e := node as EnemyBase
		if global_position.distance_squared_to(e.global_position) <= SHIELD_RADIUS_SQ:
			# Only subtract what can be removed without going below 0.1
			var actual := minf(DAMAGE_REDUCTION, e.incoming_damage_multiplier - 0.1)
			if actual > 0.0:
				e.incoming_damage_multiplier -= actual
				_shielded_targets.append(e)
				_applied_reductions[e] = actual


func _remove_shields() -> void:
	for e in _shielded_targets:
		if is_instance_valid(e):
			e.incoming_damage_multiplier += _applied_reductions.get(e, 0.0)
	_shielded_targets.clear()
	_applied_reductions.clear()


func _on_died() -> void:
	_remove_shields()
	super._on_died()

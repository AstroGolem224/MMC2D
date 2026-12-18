class_name UniqueNeuralInterface
extends UpgradeEffectBase
## Neural-Interface (UNIQUE, Cross-Tag NERVE+VOLT): Dash erzeugt Chain-Lightning.
## Schaden = aktueller Move-Speed-Wert des Spielers. Trifft Gegner in 150 Radius.
##
## Implementierung: Lauscht auf EventBus.player_dashed (muss in CharacterController emittiert werden).
## Fallback: condition_met_for_unique(&"dash_performed") als Proxy.

const LIGHTNING_RADIUS: float = 150.0
const MAX_CHAIN_TARGETS: int = 4

var _connected: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.condition_met_for_unique.connect(_on_condition_met)
		_connected = true


func _on_stack_added() -> void:
	pass


func _on_condition_met(upgrade_id: StringName) -> void:
	if upgrade_id != &"dash_performed":
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player_node) or not (player_node is Node2D) or not owner_stats:
		return
	if EventBus and not EventBus.is_event_for_player(player_node):
		return
	var damage: float = owner_stats.move_speed
	if not is_finite(damage) or damage <= 0.0:
		return
	var source_pos: Vector2 = (player_node as Node2D).global_position
	var targets_hit: int = 0

	for enemy in EnemyQueryCache.get_enemies().duplicate():
		if targets_hit >= MAX_CHAIN_TARGETS:
			break
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var hc: Variant = enemy.get("health_component")
		if not is_instance_valid(hc):
			hc = enemy.get_node_or_null("HealthComponent")
		if is_instance_valid(hc) and bool(hc.get("is_dead")):
			continue
		if (enemy as Node2D).global_position.distance_to(source_pos) > LIGHTNING_RADIUS:
			continue
		for child in enemy.get_children():
			if child is Hurtbox and not (child as Hurtbox).is_player:
				var dir: Vector2 = ((enemy as Node2D).global_position - source_pos).normalized()
				(child as Hurtbox).receive_hit(damage, 0.0, dir, player_node)
				targets_hit += 1
				break


func cleanup() -> void:
	if EventBus and _connected and EventBus.condition_met_for_unique.is_connected(_on_condition_met):
		EventBus.condition_met_for_unique.disconnect(_on_condition_met)
	_connected = false

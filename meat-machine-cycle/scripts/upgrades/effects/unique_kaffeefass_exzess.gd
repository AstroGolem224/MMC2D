class_name UniqueKaffeefassExzess
extends UpgradeEffectBase
## Kaffeefass-Exzess (UNIQUE, Klaus-exklusiv): Einmalige Wiederbelebung bei letalem Treffer.
## Bei Revive: 50% HP + Kaffee-AoE-Schaden (80 Radius, 40 Schaden) um den Spieler.
##
## Implementierung: setzt stats.revive_on_lethal = true.
## CharacterController._on_hit_received() wertet das Flag aus.
## AoE-Schaden wird ueber EventBus.condition_met_for_unique(&"kaffeefass_exzess_revived") getriggert.

const AOE_RADIUS: float = 80.0
const AOE_DAMAGE: float = 40.0

var _connected: bool = false


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.revive_on_lethal = true
	if EventBus and not _connected:
		EventBus.condition_met_for_unique.connect(_on_condition_met)
		_connected = true


func _on_stack_added() -> void:
	pass  # max_stacks=1


func _on_condition_met(upgrade_id: StringName) -> void:
	if upgrade_id != &"kaffeefass_exzess_revived":
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player_node) or not (player_node is Node2D):
		return
	if EventBus and not EventBus.is_event_for_player(player_node):
		return
	var source_pos: Vector2 = (player_node as Node2D).global_position
	for enemy in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(enemy) or not enemy is Node2D:
			continue
		var hc: Variant = enemy.get("health_component")
		if not is_instance_valid(hc):
			hc = enemy.get_node_or_null("HealthComponent")
		if is_instance_valid(hc) and bool(hc.get("is_dead")):
			continue
		if (enemy as Node2D).global_position.distance_to(source_pos) > AOE_RADIUS:
			continue
		for child in enemy.get_children():
			if child is Hurtbox and not (child as Hurtbox).is_player:
				var dir: Vector2 = ((enemy as Node2D).global_position - source_pos).normalized()
				(child as Hurtbox).receive_hit(AOE_DAMAGE, 0.0, dir, player_node)
				break


func cleanup() -> void:
	if owner_stats:
		owner_stats.revive_on_lethal = false
	if EventBus and _connected and EventBus.condition_met_for_unique.is_connected(_on_condition_met):
		EventBus.condition_met_for_unique.disconnect(_on_condition_met)
	_connected = false

class_name UniqueSystemMalfunction
extends UpgradeEffectBase
## System-Malfunction (UNIQUE, Cross-Tag VOLT+GLITCH): Gegner die unter Overclocked sterben
## explodieren (50% HP AoE-Schaden in EXPLOSION_RADIUS).
##
## Implementierung: Lauscht auf EventBus.enemy_killed. Prueft ob enemy in Gruppe "enemy_overclocked".
## AoE-Schaden wird an alle Gegner im Radius ueber Hurtbox.receive_hit gesendet.
## Kettenreaktionen sind INTENTIONAL — kein Loop-Guard.

const EXPLOSION_RADIUS: float = 100.0
const MAX_CHAIN_DEPTH: int = 8

var _chain_depth: int = 0
var _exploding_ids: Dictionary = {}


func _on_effect_applied() -> void:
	pass


func _on_stack_added() -> void:
	pass


static func _is_enemy_dead(node: Node) -> bool:
	var hc: Variant = node.get("health_component")
	if not is_instance_valid(hc):
		hc = node.get_node_or_null("HealthComponent")
	return is_instance_valid(hc) and bool(hc.get("is_dead"))


func on_enemy_killed(enemy: Node, _pos: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(enemy):
		return
	if not (enemy.is_in_group("enemy_overclocked") or enemy.is_in_group("enemy_shocked") or enemy.is_in_group("enemy_corrupted")):
		return
	if not enemy is Node2D:
		return
	if _chain_depth >= MAX_CHAIN_DEPTH:
		return
	var eid := enemy.get_instance_id()
	if _exploding_ids.has(eid):
		return
	if _exploding_ids.size() >= 128:
		_exploding_ids.clear()
	_exploding_ids[eid] = true

	var source_pos: Vector2 = (enemy as Node2D).global_position
	# Schaden = 50% der maximalen HP des explodierten Gegners
	var explosion_damage: float = 50.0  # Fallback
	var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
	if hc and is_finite(hc.max_hp) and hc.max_hp > 0.0:
		explosion_damage = hc.max_hp * 0.5

	_chain_depth += 1
	for other in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(other) or other == enemy:
			continue
		if not other is Node2D:
			continue
		if _is_enemy_dead(other):
			continue
		if (other as Node2D).global_position.distance_to(source_pos) > EXPLOSION_RADIUS:
			continue
		for child in other.get_children():
			if child is Hurtbox and not (child as Hurtbox).is_player:
				var dir: Vector2 = ((other as Node2D).global_position - source_pos).normalized()
				var src: Node = player_node if is_instance_valid(player_node) else null
				(child as Hurtbox).receive_hit(explosion_damage, 0.0, dir, src)
				break
	_chain_depth = maxi(0, _chain_depth - 1)
	if _chain_depth == 0:
		_exploding_ids.clear()


func cleanup() -> void:
	_chain_depth = 0
	_exploding_ids.clear()

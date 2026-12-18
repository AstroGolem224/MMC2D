class_name UniqueViralCode
extends UpgradeEffectBase
## Viral-Code (UNIQUE, Cross-Tag GLITCH+FLESH): Status-Effekte springen mit 30% Chance
## auf den naechsten Gegner in Reichweite wenn ein Gegner mit Status-Effekt stirbt.
##
## Implementierung: on_enemy_killed-Callback via UpgradeManager (kein direkter EventBus-Connect).
## Prueft ob enemy in Gruppe "enemy_burning"/"enemy_slowed"/"enemy_frozen"/"enemy_poisoned" ist.
## Dann Status per add_to_group auf naechsten Gegner in JUMP_RADIUS uebertragen.

const JUMP_CHANCE: float = 0.30
const JUMP_RADIUS: float = 180.0

# Guard pro Frame gegen unendliche Ketten (enemy_id → true)
var _already_jumped: Dictionary = {}


func _on_effect_applied() -> void:
	pass


func _on_stack_added() -> void:
	pass


func on_enemy_killed(enemy: Node, _pos: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(enemy) or not (enemy is Node2D):
		return
	# Collect real active StatusEffectData from dying enemy's StatusEffectComponent
	var active_effects: Array[StatusEffectData] = []
	var sc: Variant = enemy.get("_status_component")
	if not is_instance_valid(sc):
		sc = enemy.get_node_or_null("StatusEffectComponent")
	if is_instance_valid(sc) and "_active" in sc and sc._active is Dictionary:
		for entry in sc._active.values():
			if entry is Dictionary:
				var sd = entry.get("data")
				if sd is StatusEffectData:
					active_effects.append(sd)

	# Also check legacy status groups as fallback (e.g. scripted/test enemies)
	var status_groups: Array[StringName] = []
	for group in [&"enemy_burning", &"enemy_slowed", &"enemy_frozen", &"enemy_poisoned", &"enemy_marked"]:
		if enemy.is_in_group(group):
			status_groups.append(group)
	if active_effects.is_empty() and status_groups.is_empty():
		return
	if randf() > JUMP_CHANCE:
		return

	var source_pos: Vector2 = (enemy as Node2D).global_position
	var closest: Node = null
	var closest_dist_sq: float = JUMP_RADIUS * JUMP_RADIUS

	for other in EnemyQueryCache.get_enemies():
		if not is_instance_valid(other) or other == enemy:
			continue
		if _already_jumped.has(other.get_instance_id()):
			continue
		if not other is Node2D:
			continue
		var dsq: float = (other as Node2D).global_position.distance_squared_to(source_pos)
		if dsq < closest_dist_sq:
			closest_dist_sq = dsq
			closest = other

	if not closest:
		return

	var closest_id := closest.get_instance_id()
	_already_jumped[closest_id] = true
	var src: Node = player_node if is_instance_valid(player_node) else null
	if not active_effects.is_empty() and closest.has_method("apply_status"):
		for sd: StatusEffectData in active_effects:
			closest.apply_status(sd, src)
	else:
		for group in status_groups:
			closest.add_to_group(group)

	# Guard nach 1 Frame clearen
	if player_node and is_instance_valid(player_node) and player_node.is_inside_tree():
		var tree := player_node.get_tree()
		if tree:
			await tree.process_frame
			if not is_instance_valid(self):
				return
	_already_jumped.erase(closest_id)


func cleanup() -> void:
	_already_jumped.clear()

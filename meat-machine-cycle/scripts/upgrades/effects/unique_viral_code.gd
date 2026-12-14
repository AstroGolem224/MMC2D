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
	if not is_instance_valid(enemy) or not enemy is Node2D:
		return
	# Status-Gruppen des sterbenden Gegners sammeln
	var status_groups: Array[StringName] = []
	for group in [&"enemy_burning", &"enemy_slowed", &"enemy_frozen", &"enemy_poisoned", &"enemy_marked"]:
		if enemy.is_in_group(group):
			status_groups.append(group)
	if status_groups.is_empty():
		return
	if randf() > JUMP_CHANCE:
		return

	var source_pos: Vector2 = (enemy as Node2D).global_position
	var closest: Node = null
	var closest_dist: float = JUMP_RADIUS + 1.0

	for other in EnemyQueryCache.get_enemies():
		if not is_instance_valid(other) or other == enemy:
			continue
		if _already_jumped.has(other.get_instance_id()):
			continue
		if not other is Node2D:
			continue
		var d: float = (other as Node2D).global_position.distance_to(source_pos)
		if d < closest_dist:
			closest_dist = d
			closest = other

	if not closest:
		return

	var closest_id := closest.get_instance_id()
	_already_jumped[closest_id] = true
	for group in status_groups:
		closest.add_to_group(group)

	# Guard nach 1 Frame clearen
	if player_node and is_instance_valid(player_node):
		await player_node.get_tree().process_frame
	_already_jumped.erase(closest_id)


func cleanup() -> void:
	_already_jumped.clear()

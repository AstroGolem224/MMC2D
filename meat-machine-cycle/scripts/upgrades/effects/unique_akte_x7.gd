class_name UniqueAkteX7
extends UpgradeEffectBase
## Akte X-7 (UNIQUE, Carmen-exklusiv): Crit-Kills haben 50% Chance auf Redacted-File-Drop.
##
## Implementierung: on_enemy_killed-Callback via UpgradeManager (kein direkter EventBus-Connect).
## 50% Wuerfeln pro Kill. Spawn ueber Pickup-System.

const DROP_CHANCE: float = 0.5
const _PICKUP_SCENE := preload("res://scenes/pickups/redacted_file.tscn")


func _on_effect_applied() -> void:
	pass


func _on_stack_added() -> void:
	pass


func on_enemy_killed(enemy: Node, _pos: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(enemy) or not (enemy is Node2D):
		return
	if not enemy.get("last_hit_was_crit"):
		return
	if randf() > DROP_CHANCE:
		return
	if not enemy.is_inside_tree():
		return
	var tree := enemy.get_tree()
	if not tree or not is_instance_valid(tree.current_scene):
		return
	# Spawn Redacted-File-Pickup an der Gegner-Position (deferred — kein Physics-Flush)
	var pickup_scene := _PICKUP_SCENE
	if not pickup_scene:
		return
	var pickup := pickup_scene.instantiate()
	if not pickup:
		return
	var target_scene := tree.current_scene
	var spawn_pos := (enemy as Node2D).global_position
	var attach := func() -> void:
		if not is_instance_valid(pickup):
			return
		if is_instance_valid(target_scene) and target_scene.is_inside_tree():
			target_scene.add_child(pickup)
			if pickup is Node2D:
				(pickup as Node2D).global_position = spawn_pos
		else:
			pickup.queue_free()
	attach.call_deferred()


func cleanup() -> void:
	pass

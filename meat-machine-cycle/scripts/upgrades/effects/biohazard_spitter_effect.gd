## Biohazard Sucker — Effekt-Script.
## Spawnt bei jedem Gegner-Kill eine BiohazardPuddle an der Todesposition.
## Der Spieler laeuft durch die Pfuetze → heilt +1 HP (BiohazardPuddle.HEAL_AMOUNT).
## Beschreibung in upgrade_manager.gd: "Gegner-Leichen heilen dich um 1 HP wenn du darueberlaeufst."
class_name BiohazardSpitterEffect
extends UpgradeEffectBase

const _PUDDLE_SCENE := preload("res://scenes/weapons/biohazard_puddle.tscn")

func _on_effect_applied() -> void:
	pass

func _on_stack_added() -> void:
	pass

func on_enemy_killed(_enemy: Node, enemy_position: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	var scene_root := _get_scene_root()
	if not scene_root:
		return
	var puddle := _PUDDLE_SCENE.instantiate() as Node2D
	if not puddle:
		return
	var spawn_pos := enemy_position
	var attach := func() -> void:
		if not is_instance_valid(puddle):
			return
		if is_instance_valid(scene_root) and scene_root.is_inside_tree():
			scene_root.add_child(puddle)
			puddle.global_position = spawn_pos
			if puddle.has_method("setup"):
				puddle.setup(30.0)
		else:
			puddle.queue_free()
	attach.call_deferred()

func _get_scene_root() -> Node:
	if is_instance_valid(player_node) and player_node.is_inside_tree():
		var tree := player_node.get_tree()
		return tree.current_scene if tree else null
	return null

func cleanup() -> void:
	pass

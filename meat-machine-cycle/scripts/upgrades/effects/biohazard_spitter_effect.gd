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
	puddle.global_position = enemy_position
	scene_root.call_deferred("add_child", puddle)
	if puddle.has_method("setup"):
		puddle.setup(30.0)

func _get_scene_root() -> Node:
	if is_instance_valid(player_node) and player_node.is_inside_tree():
		var tree := player_node.get_tree()
		return tree.current_scene if tree else null
	return null

func cleanup() -> void:
	pass

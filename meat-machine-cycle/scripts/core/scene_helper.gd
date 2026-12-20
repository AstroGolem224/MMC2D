class_name SceneHelper
extends RefCounted
## R3-STAB-01: Generischer, szenenwechsel-sicherer Spawn-Helper.
##
## Der threaded Szenenwechsel (LOAD-401) erzeugt ein 1-Frame-Fenster, in dem
## `get_tree().current_scene == null` ist. Jedes `current_scene.add_child(...)`,
## das genau in diesen Frame faellt, crasht ("add_child on null instance").
## Dieser Helper kapselt den Null-Guard zentral fuer ALLE Spawner (Waffen, Zonen,
## Passives, Gegner). Bei null-Szene wird der einzelne Spawn still verworfen
## (child queue_free), nie die aufrufende Logik/AI abgebrochen.
##
## EnemyBase.spawn_into_scene delegiert hierher (Rueckwaerts-Kompatibilitaet R2-STAB-02).


## Haengt `child` in die aktuelle Szene. Liefert true bei Erfolg, false wenn keine
## Szene aktiv ist (dann wird `child` freigegeben). Aufrufer brechen bei false nur
## den EINZELNEN Spawn ab.
static func spawn_into_scene(tree: SceneTree, child: Node) -> bool:
	if not is_instance_valid(child) or child.is_queued_for_deletion():
		return false
	if tree == null or not is_instance_valid(tree.current_scene) or tree.current_scene.is_queued_for_deletion():
		child.queue_free()
		return false
	tree.current_scene.add_child(child)
	return true


## Deferred-Variante mit Szenenwechsel-/Teardown-Schutz: prueft parent-Validitaet und
## is_inside_tree() sowohl sofort als auch im naechsten Frame. Falls der Parent bis dahin
## den Tree verlassen hat, wird ein gepooltes Child via release_to_pool() recycelt bzw.
## sonst per queue_free() abgeraeumt — verhindert verwaiste Orphan-Nodes bei Biom-Wechseln.
static func add_child_deferred_safe(parent: Node, child: Node, set_global_pos: Variant = null) -> void:
	if not is_instance_valid(child) or child.is_queued_for_deletion():
		return
	if not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():
		if child.has_method(&"release_to_pool"):
			child.call(&"release_to_pool")
		else:
			child.queue_free()
		return
	_deferred_add_child.call_deferred(parent, child, set_global_pos)


static func _deferred_add_child(parent: Variant, child: Variant, set_global_pos: Variant) -> void:
	if not is_instance_valid(child) or not (child is Node):
		return
	var child_node := child as Node
	if child_node.is_queued_for_deletion():
		return
	if is_instance_valid(parent) and parent is Node and (parent as Node).is_inside_tree() and not (parent as Node).is_queued_for_deletion():
		(parent as Node).add_child(child_node)
		if set_global_pos is Vector2 and child_node is Node2D:
			var gp := set_global_pos as Vector2
			if is_finite(gp.x) and is_finite(gp.y):
				(child_node as Node2D).global_position = gp
	elif child_node.has_method(&"release_to_pool"):
		child_node.call(&"release_to_pool")
	else:
		child_node.queue_free()

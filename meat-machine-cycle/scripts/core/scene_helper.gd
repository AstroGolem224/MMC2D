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

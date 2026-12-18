## pl_mahnschreiben_swarm_spawner.gd
## Spawnt 4 Mahnschreiben aufgefächert: gleichmäßig über den Vollkreis verteilte
## Winkel-Sektoren (+ Jitter) statt reinem Disc-Sampling — verhindert, dass alle
## auf einem Fleck starten. Setzt global_position VOR dem deferred add_child —
## so sieht _ready() der Kinder bereits die korrekte Position.
## Gibt sich selbst frei.

class_name PlMahnschreibenSwarmSpawner
extends Node2D

const SWARM_COUNT: int = 4
const SPAWN_RADIUS_MIN: float = 60.0
const SPAWN_RADIUS_MAX: float = 150.0
const MAHN_SCENE := preload("res://scenes/enemies/06_recycling/pl_mahnschreiben.tscn")


func _ready() -> void:
	if not CoopManager.should_simulate():
		queue_free()
		return
	var parent := get_parent()
	if not parent:
		queue_free()
		return
	var base_angle := randf() * TAU
	if CoopManager.is_coop():
		var tree := get_tree()
		var arena := tree.get_first_node_in_group("wave_arena") if tree else null
		if arena and arena.has_method("_coop_spawn_split_boss"):
			var scene_path := MAHN_SCENE.resource_path
			for i in SWARM_COUNT:
				var angle := base_angle + TAU * float(i) / SWARM_COUNT + randf_range(-0.35, 0.35)
				var radius := randf_range(SPAWN_RADIUS_MIN, SPAWN_RADIUS_MAX)
				var spawn_pos := global_position + Vector2(cos(angle), sin(angle)) * radius
				arena.call_deferred("_coop_spawn_split_boss", scene_path, spawn_pos, {})
		queue_free()
		return
	for i in SWARM_COUNT:
		var enemy := MAHN_SCENE.instantiate()
		var angle := base_angle + TAU * float(i) / SWARM_COUNT + randf_range(-0.35, 0.35)
		var radius := randf_range(SPAWN_RADIUS_MIN, SPAWN_RADIUS_MAX)
		enemy.global_position = global_position + Vector2(cos(angle), sin(angle)) * radius
		SceneHelper.add_child_deferred_safe(parent, enemy)
	queue_free()

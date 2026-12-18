## ft_umstrukturierung.gd
## Split-Mechanic fuer Umstrukturierungs-Enemies.
## Gross stirbt => spawnt 2x Mittel. Mittel stirbt => spawnt 2x Klein. Klein stirbt normal.
##
## Variante via @export:
##   spawn_scene = null        => keine Kinder (Klein-Version)
##   spawn_scene = mittel.tscn => Gross-Version
##   spawn_scene = klein.tscn  => Mittel-Version
##   spawn_count = 2           => Anzahl Kinder

class_name FtUmstrukturierung
extends EnemyBase

@export var spawn_scene: PackedScene = null
@export var spawn_count: int = 2

var _already_split: bool = false


func _on_died() -> void:
	if spawn_scene and not _already_split:
		_already_split = true
		_spawn_children()
	super._on_died()


func _spawn_children() -> void:
	# Phase 3.4 Koop: Split ist host-autoritativ. Clients überspringen den Klon-Spawn komplett —
	# die Kinder kommen via _rpc_spawn_split_boss (Basis-Arena-Helfer), der Original-Tod via M3-Sync.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	# Phase 3.4 Koop: Kinder host-autoritativ replizieren (Clients sehen die Split-Kinder dann auch).
	# Position host-berechnet → auf allen Peers identisch. Pro spawn_count ein Helfer-Aufruf.
	# init_props leer: die Kind-Szene trägt ihren gesamten State (spawn_scene/spawn_count/HP) bereits
	# aus der .tscn; im SP-Pfad wird auf dem Kind nichts außer der Position gesetzt.
	if CoopManager.is_coop():
		var tree := get_tree()
		var arena := tree.get_first_node_in_group("wave_arena") if tree else null
		if arena and arena.has_method("_coop_spawn_split_boss"):
			var scene_path := spawn_scene.resource_path
			for i in spawn_count:
				var offset := Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0))
				var spawn_pos := global_position + offset
				arena.call_deferred("_coop_spawn_split_boss", scene_path, spawn_pos, {})
		return
	var parent := get_parent()
	if not parent:
		return
	for i in spawn_count:
		var child: Node = spawn_scene.instantiate()
		var offset := Vector2(randf_range(-30.0, 30.0), randf_range(-30.0, 30.0))
		var spawn_pos := global_position + offset
		parent.call_deferred("add_child", child)
		child.set_deferred("global_position", spawn_pos)

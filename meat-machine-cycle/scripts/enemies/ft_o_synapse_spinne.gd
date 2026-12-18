## ft_o_synapse_spinne.gd
## Split-Mechanic: Beim Tod spawnt die Synapse-Spinne 2 Ueberwachungsdrohnen.
## spawn_scene wird per @export im .tscn gesetzt (ft_o_drohne.tscn).

class_name FtOSynaspeSpinne
extends EnemyBase

@export var spawn_scene: PackedScene = null
@export var spawn_count: int = 2

var _already_split: bool = false


func _on_died() -> void:
	if spawn_scene and not _already_split:
		_already_split = true
		_spawn_drones()
	super._on_died()


func _spawn_drones() -> void:
	# Phase 3.4 Koop: Der Drohnen-Spawn ist host-autoritativ. _on_died läuft via M3-Tod-
	# Replikation auf JEDEM Peer — ohne dieses Gate würde jeder Client eigene, nicht
	# synchronisierte Drohnen erzeugen (2x N Peers, divergent positioniert). Clients
	# überspringen den Spawn; ihre Drohnen kommen via _rpc_spawn_split_boss vom Host.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	var parent := get_parent()
	if not parent:
		return
	# Phase 3.4 Koop: Drohnen host-autoritativ über die generische Arena-Basis replizieren.
	# Position host-berechnet → auf allen Peers identisch (kein RPC-Neu-Würfeln). Die Drohnen
	# sind reine Adds (FtODrohne extends EnemyBase), KEINE Bosse: _coop_spawn_split_boss ruft
	# register_extra_boss nur via has_method-Guard auf — die Outpost-Arena hat es nicht, also
	# zählen die Drohnen korrekt NICHT zum Victory-Boss-Counter (der läuft über boss_died).
	if CoopManager.is_coop():
		var tree := get_tree()
		var arena := tree.get_first_node_in_group("wave_arena") if tree else null
		if arena and arena.has_method("_coop_spawn_split_boss") and spawn_scene:
			for i in spawn_count:
				var offset := Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0))
				arena.call_deferred("_coop_spawn_split_boss", spawn_scene.resource_path, global_position + offset, {})
		return
	for i in spawn_count:
		var drone: Node = spawn_scene.instantiate()
		var offset := Vector2(randf_range(-35.0, 35.0), randf_range(-35.0, 35.0))
		parent.call_deferred("add_child", drone)
		drone.set_deferred("global_position", global_position + offset)

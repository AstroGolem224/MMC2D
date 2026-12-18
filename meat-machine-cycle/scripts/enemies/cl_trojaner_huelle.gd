## cl_trojaner_huelle.gd
## Tarnt sich als grosses Datenpaket. Beim Tod: spawnt 3 DDoS-Kaskaden.
class_name ClTrojanerHuelle
extends EnemyBase

@export var spawn_scene: PackedScene = null
@export var spawn_count: int = 3

var _already_split: bool = false


func _on_died() -> void:
	if spawn_scene and not _already_split:
		_already_split = true
		_spawn_fragments()
	super._on_died()


func _spawn_fragments() -> void:
	# Phase 3.4 Koop: Fragment-Spawn ist host-autoritativ. Clients überspringen ihn komplett —
	# die DDoS-Kaskaden kommen via _coop_spawn_split_boss → _rpc_spawn_split_boss vom Host.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	# Phase 3.4 Koop: Fragmente host-autoritativ über die generische Arena-Basis replizieren
	# (Clients sehen die DDoS-Kaskaden dann auch). Positionen host-berechnet (gleicher Ring-
	# Offset wie SP) → auf allen Peers identisch. cl_ddos_kaskade hat keinen Init-State, der
	# vor add_child gesetzt werden muss → leere init_props. Pro Fragment ein Aufruf.
	if CoopManager.is_coop():
		var tree := get_tree()
		var arena := tree.get_first_node_in_group("wave_arena") if tree else null
		if arena and arena.has_method("_coop_spawn_split_boss"):
			var scene_path: String = spawn_scene.resource_path
			if not scene_path.is_empty():
				for i in spawn_count:
					var angle_c := (TAU / spawn_count) * i
					var offset_c := Vector2(cos(angle_c), sin(angle_c)) * 30.0
					arena.call_deferred("_coop_spawn_split_boss", scene_path, global_position + offset_c, {})
		return
	var parent := get_parent()
	if not parent:
		return
	for i in spawn_count:
		var fragment: Node = spawn_scene.instantiate()
		var angle := (TAU / spawn_count) * i
		var offset := Vector2(cos(angle), sin(angle)) * 30.0
		parent.call_deferred("add_child", fragment)
		fragment.set_deferred("global_position", global_position + offset)

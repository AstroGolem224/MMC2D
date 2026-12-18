## NodeGroupCache — Wiederverwendbare per-Frame-Cache-Basis für SceneTree-Gruppenabfragen.
## Subklassen überschreiben _group_name() und nutzen _refresh() / _cached_nodes.
## Autoloads EnemyQueryCache und DecorationQueryCache erben von dieser Klasse.
class_name NodeGroupCache
extends Node

var _cached_nodes: Array[Node] = []
var _last_frame: int = -1


## Muss von der Subklasse überschrieben werden — gibt den Gruppennamen zurück.
func _group_name() -> StringName:
	return &""


## Frischt den Cache auf, falls sich das aktuelle Frame geändert hat.
func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_frame:
		return
	_last_frame = frame
	var tree := get_tree()
	_cached_nodes = tree.get_nodes_in_group(_group_name()) if tree else []


## Cache explizit invalidieren (z.B. nach Raum-Wechsel oder Objekt-Zerstörung).
func invalidate() -> void:
	_last_frame = -1
	_cached_nodes.clear()

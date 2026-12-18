## DecorationQueryCache — Zentraler, per-Frame gecachter Dekorations-Snapshot.
## Ersetzt per-Waffe get_nodes_in_group("decoration")-Scans in weapon_base.gd.
## Gibt denselben Array zurück solange das aktuelle Frame unverändert ist.
## Autoload-Name: DecorationQueryCache

extends "res://scripts/core/node_group_cache.gd"

var _cache_2d: Array[Node2D] = []


func _group_name() -> StringName:
	return &"decoration"


## Gibt den gecachten Dekorations-Array fuer dieses Frame zurueck.
func get_decorations() -> Array[Node2D]:
	_refresh()
	return _cache_2d


func invalidate() -> void:
	super.invalidate()
	_cache_2d.clear()


func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_frame:
		return
	_last_frame = frame
	var tree := get_tree()
	if tree == null:
		_cached_nodes.clear()
		_cache_2d.clear()
		return
	_cached_nodes = tree.get_nodes_in_group(&"decoration")
	_cache_2d.clear()
	for d: Variant in _cached_nodes:
		if is_instance_valid(d) and d is Node2D:
			_cache_2d.append(d as Node2D)

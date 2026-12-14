## RunMapData — Datenstruktur fuer das Branching Run-Map System.
## Speichert einen gerichteten Graphen von Raum-Knoten (stages x slots).
class_name RunMapData
extends RefCounted

class MapNode:
	var id: int = 0
	var stage: int = 0
	var room_type: int = 0  # DungeonGenerator.RoomType-Wert
	var slot: int = 0
	var next_ids: Array[int] = []
	var completed: bool = false

var nodes: Dictionary = {}
var current_node_id: int = 0
var stage_count: int = 0


func is_finished() -> bool:
	if not nodes.has(current_node_id):
		return true
	return nodes[current_node_id].next_ids.is_empty()


func get_reachable_next() -> Array[int]:
	if not nodes.has(current_node_id):
		return []
	return nodes[current_node_id].next_ids.duplicate()


func advance_to(node_id: int) -> bool:
	if not nodes.has(current_node_id):
		return false
	var cn: MapNode = nodes[current_node_id]
	if node_id not in cn.next_ids:
		return false
	cn.completed = true
	current_node_id = node_id
	return true


func get_current_room_type() -> int:
	if nodes.has(current_node_id):
		return nodes[current_node_id].room_type
	return 0


func _add_node(nid: int, stage: int, room_type: int, slot: int) -> MapNode:
	var n := MapNode.new()
	n.id = nid
	n.stage = stage
	n.room_type = room_type
	n.slot = slot
	nodes[nid] = n
	return n

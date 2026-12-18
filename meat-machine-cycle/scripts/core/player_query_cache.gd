## PlayerQueryCache — Zentraler, per-Frame gecachter Spieler-Snapshot.
## Ersetzt direkte get_nodes_in_group("player")-Aufrufe in Nicht-EnemyBase-Callern
## (Räume, Allies, HUD, Boss-AIs ohne EnemyBase.target).
## Gibt denselben Spieler-Node zurück solange das aktuelle Frame unverändert ist.
## Autoload-Name: PlayerQueryCache

extends "res://scripts/core/node_group_cache.gd"

var _cache_player: Node2D = null


func _group_name() -> StringName:
	return &"player"


func _ready() -> void:
	if EventBus:
		if not EventBus.run_started.is_connected(_on_run_boundary):
			EventBus.run_started.connect(_on_run_boundary)
		if not EventBus.run_ended.is_connected(_on_run_ended):
			EventBus.run_ended.connect(_on_run_ended)


func _exit_tree() -> void:
	if not EventBus:
		return
	if EventBus.run_started.is_connected(_on_run_boundary):
		EventBus.run_started.disconnect(_on_run_boundary)
	if EventBus.run_ended.is_connected(_on_run_ended):
		EventBus.run_ended.disconnect(_on_run_ended)


## Gibt den gecachten Spieler-Node fuer dieses Frame zurueck (oder null).
func get_player() -> Node2D:
	_refresh()
	if _cache_player != null and not is_instance_valid(_cache_player):
		_cache_player = null
	return _cache_player


## Gibt alle Spieler-Nodes fuer dieses Frame zurueck (SP: O(1) Cache, Koop: 1x/Frame).
func get_players() -> Array:
	_refresh()
	if _cached_nodes.is_empty() and _cache_player != null and is_instance_valid(_cache_player):
		return [_cache_player]
	return _cached_nodes


func invalidate() -> void:
	super.invalidate()
	_cache_player = null


func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_frame:
		if _cache_player == null or (is_instance_valid(_cache_player) and not _cache_player.is_queued_for_deletion()):
			return
	_last_frame = frame
	var tree := get_tree()
	# In Koop koennen mehrere Spieler existieren -> einmal pro Frame Gruppen-Snapshot holen.
	if CoopManager and CoopManager.is_coop():
		_cached_nodes = tree.get_nodes_in_group(&"player") if tree else []
		_cache_player = null
		for p: Node in _cached_nodes:
			if p is Node2D and is_instance_valid(p) and not p.is_queued_for_deletion():
				_cache_player = p as Node2D
				break
		return
	# SP: Spieler ist pro Run ein Singleton — O(1)-Fastpath solange Node gueltig bleibt
	# und Gruppenanzahl stabil (fuer Tests mit temporaer gespawnten Test-Spielern).
	if _cache_player != null and is_instance_valid(_cache_player) and not _cache_player.is_queued_for_deletion() \
			and tree and tree.get_node_count_in_group(&"player") == _cached_nodes.size():
		return
	_cache_player = null
	_cached_nodes = tree.get_nodes_in_group(&"player") if tree else []
	for p: Node in _cached_nodes:
		if p is Node2D and is_instance_valid(p) and not p.is_queued_for_deletion():
			_cache_player = p as Node2D
			break


func _on_run_boundary() -> void:
	invalidate()


func _on_run_ended(_stats: Dictionary) -> void:
	invalidate()

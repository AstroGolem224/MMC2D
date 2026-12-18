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
	if not is_instance_valid(_cache_player):
		_cache_player = null
	return _cache_player


## Gibt im Koop den Spieler-Node des lokalen Peers zurueck (oder null, wenn noch nicht gespawnt).
## Im SP identisch zu get_player().
func get_local_player() -> Node2D:
	_refresh()
	if CoopManager and CoopManager.is_coop():
		var my_id: int = CoopManager.local_peer_id() if CoopManager.has_method("local_peer_id") else (multiplayer.get_unique_id() if multiplayer and multiplayer.has_multiplayer_peer() else 1)
		for raw: Variant in _cached_nodes:
			if not is_instance_valid(raw) or not (raw is Node2D):
				continue
			var p := raw as Node2D
			if p.is_queued_for_deletion():
				continue
			if p.has_method("_is_my_coop_player") and bool(p.call("_is_my_coop_player")):
				return p
			var pid: Variant = p.get("_coop_peer_id")
			if pid is int and int(pid) == my_id:
				return p
			var pid2: Variant = p.get("coop_peer_id")
			if pid2 is int and int(pid2) == my_id:
				return p
			if String(p.name) == "Player_%d" % my_id:
				return p
		return null
	return get_player()


## Gibt alle Spieler-Nodes fuer dieses Frame zurueck (SP: O(1) Cache, Koop: 1x/Frame).
func get_players() -> Array:
	_refresh()
	if _cached_nodes.is_empty() and is_instance_valid(_cache_player):
		return [_cache_player]
	return _cached_nodes


func invalidate() -> void:
	super.invalidate()
	_cache_player = null


func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	var tree := get_tree()
	var group_count := tree.get_node_count_in_group(&"player") if tree else 0
	if frame == _last_frame:
		if not is_instance_valid(_cache_player):
			_cache_player = null
		elif not _cache_player.is_queued_for_deletion() and group_count == _cached_nodes.size():
			return
		elif _cached_nodes.is_empty() and group_count == 0:
			return
	_last_frame = frame
	if group_count == 0:
		_cache_player = null
		_cached_nodes.clear()
		return
	# In Koop koennen mehrere Spieler existieren -> einmal pro Frame Gruppen-Snapshot holen.
	if CoopManager and CoopManager.is_coop():
		var raw_nodes: Array = tree.get_nodes_in_group(&"player")
		_cached_nodes.clear()
		_cache_player = null
		for raw: Variant in raw_nodes:
			if is_instance_valid(raw) and raw is Node2D and not (raw as Node2D).is_queued_for_deletion():
				var p := raw as Node2D
				_cached_nodes.append(p)
				if _cache_player == null:
					_cache_player = p
		return
	# SP: Spieler ist pro Run ein Singleton — O(1)-Fastpath solange Node gueltig bleibt
	# und Gruppenanzahl stabil (fuer Tests mit temporaer gespawnten Test-Spielern).
	if is_instance_valid(_cache_player) and not _cache_player.is_queued_for_deletion() \
			and group_count == _cached_nodes.size():
		return
	_cache_player = null
	var sp_raw: Array = tree.get_nodes_in_group(&"player")
	_cached_nodes.clear()
	for raw: Variant in sp_raw:
		if is_instance_valid(raw) and raw is Node2D and not (raw as Node2D).is_queued_for_deletion():
			var p := raw as Node2D
			_cached_nodes.append(p)
			if _cache_player == null:
				_cache_player = p


func _on_run_boundary() -> void:
	invalidate()


func _on_run_ended(_stats: Dictionary) -> void:
	invalidate()

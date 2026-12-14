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


## Gibt den gecachten Spieler-Node fuer dieses Frame zurueck (oder null).
func get_player() -> Node2D:
	_refresh()
	return _cache_player


func invalidate() -> void:
	super.invalidate()
	_cache_player = null


func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_frame:
		return
	_last_frame = frame
	# Spieler ist pro Run ein Singleton: ist der gecachte Node noch gültig (und nicht
	# zum Free vorgemerkt), überspringen wir den Group-Walk komplett — der eigentliche
	# O(1)-Gewinn ggü. EnemyQueryCache (das jeden Frame neu walkt). Re-Walk nur nach
	# Tod/queue_free oder Run-Grenze (invalidate via run_started/run_ended).
	if _cache_player and is_instance_valid(_cache_player) and not _cache_player.is_queued_for_deletion():
		return
	_cache_player = null
	_cached_nodes = get_tree().get_nodes_in_group(&"player")
	for p: Node in _cached_nodes:
		if p is Node2D and is_instance_valid(p) and not p.is_queued_for_deletion():
			_cache_player = p as Node2D
			break


func _on_run_boundary() -> void:
	invalidate()


func _on_run_ended(_stats: Dictionary) -> void:
	invalidate()

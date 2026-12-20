## EnemyQueryCache — Zentraler, per-Frame gecachter Gegner-Snapshot.
## Ersetzt direkte get_nodes_in_group("enemy")-Aufrufe in Waffen und Upgrade-Effekten.
## Gibt denselben Array zurück solange das aktuelle Frame unverändert ist.
## Autoload-Name: EnemyQueryCache

extends "res://scripts/core/node_group_cache.gd"

var _cache_2d: Array[Node2D] = []
var _cache_pos: PackedVector2Array = PackedVector2Array()
var _pos_dirty: bool = true

## R5-ALLOC-01 Dirty-Flag: invalidate() setzt nur noch dieses Flag statt den Cache
## sofort zu leeren — der Rescan passiert lazy im naechsten _refresh(). Kills ohne
## dazwischenliegende Query kollabieren so auf EINEN Rescan; liegt zwischen zwei
## Kills eine Query, kostet das weiterhin je einen Rescan (kein harter 1x/Frame-Cap,
## aber strikt <= dem alten Sofort-Rescan-Verhalten).
## KONSUMENTEN-HINWEIS: get_enemies()/get_enemy_nodes_2d() koennen bis zum naechsten
## Rescan noch soeben getoetete (aber bis queue_free valide) Nodes enthalten —
## alle Call-Sites guarden bereits mit is_instance_valid().
var _dirty: bool = false


func _group_name() -> StringName:
	return &"enemy"


func _ready() -> void:
	if EventBus and not EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.connect(_on_enemy_killed)


func _exit_tree() -> void:
	if EventBus and EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)
	_cached_nodes = []
	_cache_2d.clear()
	_cache_pos.clear()
	_dirty = true
	_pos_dirty = true


## Gibt den gecachten Gegner-Array fuer dieses Frame zurueck.
func get_enemies() -> Array[Node]:
	_refresh()
	return _cached_nodes


## Gibt den gecachten, auf Node2D gefilterten Gegner-Array zurueck.
func get_enemy_nodes_2d() -> Array[Node2D]:
	_refresh()
	return _cache_2d


## Returns a per-physics-frame PackedVector2Array of global_positions aligned 1:1 with get_enemy_nodes_2d().
## Built lazily once per physics frame on demand, avoiding O(N*scan) C++ global_position + is_instance_valid calls.
func get_enemy_positions() -> PackedVector2Array:
	_refresh()
	if _pos_dirty:
		_pos_dirty = false
		var n := _cache_2d.size()
		if _cache_pos.size() != n:
			_cache_pos.resize(n)
		for i in n:
			var e_raw: Variant = _cache_2d[i]
			_cache_pos[i] = (e_raw as Node2D).global_position if is_instance_valid(e_raw) else Vector2(1e9, 1e9)
	return _cache_pos


func mark_positions_dirty() -> void:
	_pos_dirty = true


func invalidate() -> void:
	# Bewusst KEIN super-Aufruf (wuerde _last_frame=-1 setzen und damit den
	# per-Frame-Cap aushebeln) — nur Flag setzen, Rescan macht _refresh() lazy.
	_dirty = true


func _refresh() -> void:
	var frame := Engine.get_physics_frames()
	if frame == _last_frame and not _dirty:
		return
	_last_frame = frame
	_dirty = false
	_pos_dirty = true
	var tree := get_tree()
	if tree == null:
		_cached_nodes = []
		_cache_2d.clear()
		return
	var raw_nodes: Array = tree.get_nodes_in_group(&"enemy")
	var valid_nodes: Array[Node] = []
	var valid_2d: Array[Node2D] = []
	for raw: Variant in raw_nodes:
		if not is_instance_valid(raw) or not (raw is Node):
			continue
		var n := raw as Node
		valid_nodes.append(n)
		if n is Node2D:
			valid_2d.append(n as Node2D)
	_cached_nodes = valid_nodes
	_cache_2d = valid_2d


func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	invalidate()

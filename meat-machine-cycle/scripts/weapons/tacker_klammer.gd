class_name TackerKlammer
extends Area2D

signal staple_hit(enemy: Node2D)

const SPEED: float = 400.0
const MAX_LIFETIME: float = 0.9
const SPLIT_TRIGGER_CHANCE: float = 0.5

var _direction: Vector2 = Vector2.RIGHT
var _damage: float = 6.0
var _lifetime: float = MAX_LIFETIME
var _hit: bool = false
var is_player_projectile: bool = true
var owner_player: Node = null
var armor_pierce: float = 0.0
var split_count: int = 0
var _split_scene: PackedScene = null

## PERF-206 (R5-PROJ-05): 400 px radius pre-filter, identisch zu projectile.gd:_spawn_splits.
const _SPLIT_SEARCH_RADIUS_SQ: float = 400.0 * 400.0

## PERF-206 (R5-PROJ-05): Wiederverwendeter Member-Puffer für die Split-Kandidaten, spart pro
## Treffer eine frische Array-Allokation. Wird zu Beginn jedes _spawn_splits() geleert; die
## Kandidaten werden synchron innerhalb des Calls ausgelesen (die deferred Spawns kopieren
## Position/Richtung), daher ist die Wiederverwendung über Aufrufe hinweg sicher.
var _split_candidates: Array[Node2D] = []


func launch(direction: Vector2, damage: float) -> void:
	_direction = direction.normalized() if direction.is_finite() and not direction.is_zero_approx() else Vector2.RIGHT
	_damage = maxf(0.0, damage) if is_finite(damage) else 0.0
	rotation = _direction.angle()


func _ready() -> void:
	collision_mask |= 1
	area_entered.connect(_on_area_entered)
	body_entered.connect(func(body: Node2D) -> void:
		if not _hit and body.is_in_group("map_wall"):
			_hit = true
			queue_free()
	)


func _physics_process(delta: float) -> void:
	_lifetime -= delta
	if _lifetime <= 0.0:
		queue_free()
		return
	global_position += _direction * SPEED * delta


func _on_area_entered(area: Area2D) -> void:
	if _hit or not CoopManager.should_simulate():
		return
	if area is Hurtbox and (area as Hurtbox).is_player:
		return
	if not area.has_method("receive_hit"):
		return
	var enemy := area.get_parent()
	if not is_instance_valid(enemy) or not (enemy is Node2D):
		return
	_hit = true
	area.receive_hit(_damage, 0.0, _direction, self, false)
	var enemy_valid := is_instance_valid(enemy) and (enemy is Node2D)
	if enemy_valid:
		staple_hit.emit(enemy as Node2D)
	if split_count > 0 and randf() < SPLIT_TRIGGER_CHANCE and _split_scene:
		_spawn_splits(enemy as Node2D if enemy_valid else null)
	queue_free()


func _spawn_splits(excluded_enemy: Node2D) -> void:
	var tree := get_tree()
	var scene_root := tree.current_scene if tree else null
	if not scene_root:
		return

	# Pre-filter: nur Gegner innerhalb 400 px und valide (O(n), single pass).
	## PERF-206 (R5-PROJ-05): Member-Puffer wiederverwenden statt pro Treffer neu zu allokieren.
	var candidates := _split_candidates
	candidates.clear()
	for e_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		if e == excluded_enemy:
			continue
		if global_position.distance_squared_to(e.global_position) <= _SPLIT_SEARCH_RADIUS_SQ:
			candidates.append(e)
	if candidates.is_empty():
		return

	## PERF-206 (R5-PROJ-05): split_count ist typ. 1–3. Statt die GESAMTE Kandidatenliste per
	## sort_custom (O(n log n) + anonyme Callable-Allokation pro Treffer) zu sortieren, die
	## k nächsten per partieller Selection (O(n·k)) ziehen. Ergebnis ist identisch: die k
	## nächsten Gegner in Nächster-zuerst-Reihenfolge (gleiches Tie-Breaking-Verhalten, da
	## der erste Min-Fund bei Gleichstand gewinnt — wie ein stabiler Distanz-Sort). Kein
	## sort_custom mehr → keine capturing Lambda, keine Sortier-Allokation.
	var n := mini(split_count, candidates.size())
	var count := candidates.size()
	var spawn_pos := global_position
	for i in range(n):
		var best := i
		var best_d := spawn_pos.distance_squared_to(candidates[i].global_position)
		for j in range(i + 1, count):
			var d := spawn_pos.distance_squared_to(candidates[j].global_position)
			if d < best_d:
				best_d = d
				best = j
		if best != i:
			var tmp := candidates[i]
			candidates[i] = candidates[best]
			candidates[best] = tmp
		var sp := _split_scene.instantiate() as TackerKlammer
		sp.armor_pierce = armor_pierce
		sp.split_count = 0  # kein Chain-Split
		sp.owner_player = owner_player if is_instance_valid(owner_player) else null
		sp.launch(spawn_pos.direction_to(candidates[i].global_position), _damage)
		(func(root: Node, child: TackerKlammer, pos: Vector2) -> void:
			if is_instance_valid(root) and root.is_inside_tree():
				root.add_child(child)
				child.global_position = pos
			elif is_instance_valid(child):
				child.queue_free()
		).call_deferred(scene_root, sp, spawn_pos)

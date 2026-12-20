## enemy_looter.gd
## Generic Looter. Sucht XP-Gems im Radius, sammelt ein (akkumuliert "stolen_value").
## Wenn kein Pickup im Radius: Flee vom Player. Wenn Player zu weit (>1500px): despawn.
## Erwartet, dass Owner-Enemy `stolen_scrap_value: int` als var hat.

extends State

const PICKUP_GROUP: StringName = &"xp_gem"
const SEARCH_INTERVAL: float = 0.5
const PICKUP_REACH: float = 24.0
const PICKUP_SEARCH_RADIUS: float = 600.0
const FLEE_DISTANCE: float = 1500.0
const FLEE_SPEED_MULT: float = 1.4
const LOOT_SPEED_MULT: float = 0.9

var _enemy: EnemyBase
var _target_pickup: Node = null
var _search_timer: float = 0.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_target_pickup = null
	_search_timer = 0.0


func physics_update(delta: float) -> void:
	if not is_instance_valid(_enemy) or not _enemy.is_inside_tree():
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if _enemy.get_distance_to_player() > FLEE_DISTANCE:
		# M4-D-Review FIX 1 (Looter): Escape-Despawn über host-autoritativen Pfad leiten.
		# Direktes queue_free() sendet kein _rpc_die → Client-Geist (gleicher Befund wie enemy_suicide).
		if CoopManager.is_coop() and CoopManager.is_host():
			_enemy.rpc("_rpc_die")
		_enemy.set_physics_process(false)
		_enemy.set_process(false)
		_enemy.queue_free()
		return
	_search_timer -= delta
	if _search_timer <= 0.0:
		_search_timer = SEARCH_INTERVAL
		_target_pickup = _find_nearest_pickup()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 130.0) * _enemy.move_speed_multiplier * _enemy.phase_speed_multiplier
	if is_instance_valid(_target_pickup):
		var dir := (_target_pickup as Node2D).global_position - _enemy.global_position
		var dist := dir.length()
		if dist <= PICKUP_REACH:
			_consume_pickup(_target_pickup)
			_target_pickup = null
			return
		_enemy.move_with_fast_path((dir / maxf(dist, 0.001)) * speed * LOOT_SPEED_MULT + _enemy.knockback_velocity, delta, false)
	else:
		var flee := -_enemy.get_direction_to_player()
		_enemy.move_with_fast_path(flee * speed * FLEE_SPEED_MULT + _enemy.knockback_velocity, delta, false)


func _find_nearest_pickup() -> Node:
	if not is_instance_valid(_enemy) or not _enemy.is_inside_tree():
		return null
	var tree := _enemy.get_tree()
	if not tree:
		return null
	var nodes := tree.get_nodes_in_group(PICKUP_GROUP)
	var best: Node = null
	var best_dist_sq := PICKUP_SEARCH_RADIUS * PICKUP_SEARCH_RADIUS
	for n in nodes:
		if not is_instance_valid(n) or not (n is Node2D):
			continue
		var d_sq := _enemy.global_position.distance_squared_to((n as Node2D).global_position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = n
	return best


func _consume_pickup(p: Node) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(p):
		return
	## XPGem hat keinen oeffentlichen value-Getter — jede Gem zaehlt als 1.
	if "stolen_scrap_value" in _enemy:
		_enemy.stolen_scrap_value += 1
	## Bevorzugt release_to_pool() (XPGem nutzt Pool-Reuse).
	## queue_free() wuerde sonst Pool-Instanzen leaken.
	if p.has_method("release_to_pool"):
		p.call("release_to_pool")
	else:
		p.queue_free()

## kantine_reinigungskraft.gd
## Patrol-Enemy. Laeuft festen Pfad ab, hinterlaesst toxische Wischzonen (0.5s Intervall).
## Rage: Spieler betritt Wischzone ODER verursacht Schaden -> 8s Rage-Modus.
## Rage: Verlässt Pfad, verfolgt Spieler direkt. Wischeimer-Slam AoE alle 3s.
## CONFUSED: Chefkoch wird zum Ziel.

class_name KantineReinigungskraft
extends EnemyBase

const PFUETZE_SCENE := preload("res://scenes/enemies/04_cafeteria/kantine_pfuetze.tscn")
const PATROL_SPEED: float = 85.0
const RAGE_SPEED: float = 200.0
const WISCHZONE_INTERVAL: float = 0.5
const RAGE_DURATION: float = 8.0
const SLAM_COOLDOWN: float = 3.0
const SLAM_RADIUS: float = 120.0
const SLAM_DAMAGE: float = 35.0
const WAYPOINT_REACH_DIST: float = 18.0

var _patrol_waypoints: Array[Vector2] = []
var _patrol_index: int = 0
var _spawn_pos: Vector2

var _in_rage: bool = false
var _rage_timer: float = 0.0
var _wischzone_timer: float = 0.0
var _slam_timer: float = SLAM_COOLDOWN
var _rage_target: Node2D = null


func _ready() -> void:
	super._ready()
	add_to_group(&"wrap_shift_listener")
	_spawn_pos = global_position
	_build_patrol_route()
	_wischzone_timer = randf_range(0.2, WISCHZONE_INTERVAL)


func on_wrap_world_shift(shift: Vector2) -> void:
	_spawn_pos += shift
	for i in _patrol_waypoints.size():
		_patrol_waypoints[i] += shift


func _build_patrol_route() -> void:
	_patrol_waypoints = [
		_spawn_pos + Vector2(-110, 0),
		_spawn_pos + Vector2(-110, -80),
		_spawn_pos + Vector2(0, -80),
		_spawn_pos + Vector2(110, -80),
		_spawn_pos + Vector2(110, 0),
		_spawn_pos + Vector2(0, 30),
	]


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_wischzone_timer -= delta
	if _wischzone_timer <= 0.0:
		_wischzone_timer = WISCHZONE_INTERVAL
		_spawn_wischzone()
	if _in_rage:
		_update_rage(delta)
	else:
		_update_patrol(delta)


func _update_patrol(delta: float) -> void:
	if _patrol_waypoints.is_empty():
		return
	var wp := _patrol_waypoints[_patrol_index]
	var dir := (wp - global_position)
	if dir.length() <= WAYPOINT_REACH_DIST:
		_patrol_index = (_patrol_index + 1) % _patrol_waypoints.size()
	else:
		move_with_fast_path(dir.normalized() * PATROL_SPEED * move_speed_multiplier, delta, false)


func _update_rage(delta: float) -> void:
	_rage_timer -= delta
	if _rage_timer <= 0.0:
		_exit_rage()
		return
	var rage_target: Node2D = _rage_target if is_instance_valid(_rage_target) else target
	if is_instance_valid(rage_target):
		var dir: Vector2 = get_navigation_direction_to_player() if rage_target == target else (rage_target.global_position - global_position).normalized()
		move_with_fast_path(dir * RAGE_SPEED * move_speed_multiplier, delta, false)
	_slam_timer -= delta
	if _slam_timer <= 0.0:
		_slam_timer = SLAM_COOLDOWN
		_do_wischeimer_slam()


func _enter_rage() -> void:
	if _in_rage:
		return
	_in_rage = true
	_rage_timer = RAGE_DURATION
	_slam_timer = SLAM_COOLDOWN
	# CONFUSED: redirect to chefkoch if status active
	if has_status(StatusEffectData.StatusType.CONFUSED):
		var tree := get_tree()
		var chefs := tree.get_nodes_in_group("chefkoch") if tree else []
		if not chefs.is_empty() and is_instance_valid(chefs[0]) and chefs[0] is Node2D:
			_rage_target = chefs[0] as Node2D


func _exit_rage() -> void:
	_in_rage = false
	_rage_target = null
	# Snap back to nearest patrol waypoint
	var best_dist := INF
	var best_idx := 0
	for i in _patrol_waypoints.size():
		var d := global_position.distance_to(_patrol_waypoints[i])
		if d < best_dist:
			best_dist = d
			best_idx = i
	_patrol_index = best_idx


func _spawn_wischzone() -> void:
	var parent := get_parent()
	if not is_instance_valid(parent):
		return
	var pfuetze := PFUETZE_SCENE.instantiate() as KantinePfuetze
	pfuetze.pfuetze_radius = 40.0
	pfuetze.slow_fraction = 0.30
	pfuetze.dot_per_second = 3.0
	pfuetze.duration = 4.0
	## SWARM-UX-03: Schadenszone im Telegraph-Rot statt Seifen-Gruen (Gruen = Heilung).
	pfuetze.tint = Color(UITheme.TELEGRAPH_HOSTILE, 0.30)
	pfuetze.global_position = global_position
	# M5 Koop: Hazard für Clients sichtbar (visuelle Kopie; Schaden/Slow bleiben host-autoritativ).
	if CoopManager.is_coop() and CoopManager.is_host():
		var _arena := get_tree().get_first_node_in_group("wave_arena")
		if _arena and _arena.has_method("_coop_spawn_effect"):
			_arena.call("_coop_spawn_effect", PFUETZE_SCENE.resource_path, global_position, {"pfuetze_radius": pfuetze.pfuetze_radius, "tint": pfuetze.tint})
	pfuetze.body_entered.connect(_on_wischzone_player_entered)
	SceneHelper.add_child_deferred_safe(parent, pfuetze)


func _on_wischzone_player_entered(body: Node) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if is_instance_valid(body) and body.is_in_group("player") and EnemyBase.is_live_player(body):
		_enter_rage()


func _do_wischeimer_slam() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	for body in EnemyBase.get_live_players(target):
		if global_position.distance_to(body.global_position) <= SLAM_RADIUS:
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			if body.has_method("take_damage"):
				body.take_damage(SLAM_DAMAGE * outgoing_damage_multiplier, self)
			var kb_dir: Vector2 = (body.global_position - global_position).normalized()
			if body.get("knockback_velocity") != null:
				body.set("knockback_velocity", kb_dir * 600.0)


func _on_hit_received(damage: float, knockback_force: float, direction: Vector2, source: Node) -> void:
	super._on_hit_received(damage, knockback_force, direction, source)
	_enter_rage()

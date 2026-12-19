class_name PatrolChase
extends Node
## Patrol → Chase: Cubicle Drone. Patrouilliert, bei Sicht/Kontakt Verfolgung.

var enemy: CharacterBody2D
var target: Node2D
var patrol_points: Array[Vector2] = []
var patrol_index: int = 0
var chase_speed: float = 80.0
var patrol_speed: float = 40.0
var detection_radius: float = 120.0

func setup(enemy_body: CharacterBody2D, data: EnemyData) -> void:
	enemy = enemy_body
	if data:
		chase_speed = data.move_speed
		patrol_speed = data.move_speed * 0.5

func set_target(t: Node2D) -> void:
	target = t

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	if not target or not EnemyBase.is_live_player(target):
		enemy.velocity = Vector2.ZERO
		enemy.move_and_slide()
		return
	var to_target: Vector2 = target.global_position - enemy.global_position
	var spd_mult: float = (enemy as EnemyBase).move_speed_multiplier * (enemy as EnemyBase).phase_speed_multiplier if enemy is EnemyBase else 1.0
	var stealthed: bool = false
	if enemy is EnemyBase:
		stealthed = (enemy as EnemyBase).is_target_stealthed()
	else:
		var t_stats = target.get("stats")
		if t_stats is CharacterStats:
			stealthed = (t_stats as CharacterStats).is_stealthed
	if to_target.length() <= detection_radius and not stealthed:
		var nav_dir: Vector2 = (enemy as EnemyBase).get_navigation_direction_to_player() if enemy is EnemyBase else to_target.normalized()
		enemy.velocity = nav_dir * chase_speed * spd_mult
	else:
		# Patrol: einfache Kreisbewegung oder Wegpunkte
		if patrol_points.is_empty():
			enemy.velocity = Vector2.ZERO
		else:
			patrol_index = posmod(patrol_index, patrol_points.size())
			var to_point := patrol_points[patrol_index] - enemy.global_position
			if to_point.length() < 8.0:
				patrol_index = (patrol_index + 1) % patrol_points.size()
			enemy.velocity = to_point.normalized() * patrol_speed * spd_mult

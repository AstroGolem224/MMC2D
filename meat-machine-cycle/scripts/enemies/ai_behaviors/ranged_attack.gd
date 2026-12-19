class_name RangedAttack
extends Node
## Ranged (Burst): Spam Bot. Steht still, feuert in Richtung Spieler.

var enemy: CharacterBody2D
var target: Node2D
var attack_range: float = 200.0
var cooldown: float = 0.0
var attack_cooldown: float = 1.5
var projectile_scene: PackedScene
var damage: float = 8.0

func setup(enemy_body: CharacterBody2D, data: EnemyData) -> void:
	enemy = enemy_body
	if data:
		attack_range = data.attack_range
		attack_cooldown = data.attack_cooldown
		damage = data.damage_on_contact

func set_target(t: Node2D) -> void:
	target = t

func _process(delta: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	if enemy is EnemyBase and (enemy as EnemyBase).health_component and (enemy as EnemyBase).health_component.is_dead:
		return
	enemy.velocity = Vector2.ZERO
	if cooldown > 0.0:
		cooldown -= delta
		return
	if EnemyBase.is_live_player(target):
		var dist := enemy.global_position.distance_to(target.global_position)
		var can_atk: bool = (enemy as EnemyBase).can_attack if enemy is EnemyBase else true
		var stealthed: bool = false
		if enemy is EnemyBase:
			stealthed = (enemy as EnemyBase).is_target_stealthed()
		else:
			var t_stats = target.get("stats")
			if t_stats is CharacterStats:
				stealthed = (t_stats as CharacterStats).is_stealthed
		if dist <= attack_range and not stealthed:
			if can_atk:
				_try_fire()
			cooldown = attack_cooldown

func _try_fire() -> void:
	if not projectile_scene or not EnemyBase.is_live_player(target):
		return
	var dir: Vector2 = (target.global_position - enemy.global_position).normalized()
	# R3-PERF-01: Gegner-Projektile poolen; Fallback auf instantiate bei Nicht-Projectile-Scene.
	var proj: Node2D = Projectile.acquire(projectile_scene)
	if proj == null:
		proj = projectile_scene.instantiate()
	if not EnemyBase.spawn_into_scene(enemy.get_tree(), proj):
		return
	proj.global_position = enemy.global_position
	var dmg_mult: float = (enemy as EnemyBase).outgoing_damage_multiplier if enemy is EnemyBase else 1.0
	if proj.has_method("launch"):
		proj.launch(dir, damage * dmg_mult, 200.0)

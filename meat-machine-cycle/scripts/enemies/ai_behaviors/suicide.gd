class_name SuicideBehavior
extends Node
## Patch Tuesday: Rennt auf Spieler zu, explodiert bei Kontakt oder nach Zeit.

var enemy: CharacterBody2D
var target: Node2D
var move_speed: float = 120.0
var explosion_radius: float = 60.0
var explosion_damage: float = 25.0
var explosion_scene: PackedScene  # Optional: AOE-Effekt

func setup(enemy_body: CharacterBody2D, data: EnemyData) -> void:
	enemy = enemy_body
	if data:
		move_speed = data.move_speed

func set_target(t: Node2D) -> void:
	target = t

func _physics_process(_delta: float) -> void:
	if not is_instance_valid(enemy):
		return
	if not target or not is_instance_valid(target):
		enemy.velocity = Vector2.ZERO
		return
	var nav_dir: Vector2 = (enemy as EnemyBase).get_navigation_direction_to_player() if enemy is EnemyBase else (target.global_position - enemy.global_position).normalized()
	enemy.velocity = nav_dir * move_speed

func trigger_explosion() -> void:
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return
	if not CoopManager or CoopManager.should_simulate():
		var world := enemy.get_world_2d()
		if world != null:
			var space := world.direct_space_state
			if space != null:
				var query := PhysicsShapeQueryParameters2D.new()
				var circle := CircleShape2D.new()
				circle.radius = explosion_radius
				query.shape = circle
				query.transform = Transform2D(0.0, enemy.global_position)
				var results: Array = space.intersect_shape(query)
				for r: Dictionary in results:
					var collider: Node = r.collider
					if is_instance_valid(collider) and collider.is_in_group("player") and EnemyBase.is_live_player(collider) and collider.has_method("take_damage"):
						collider.take_damage(explosion_damage, enemy)
	# Optional: Explosion-VFX instanziieren
	enemy.queue_free()

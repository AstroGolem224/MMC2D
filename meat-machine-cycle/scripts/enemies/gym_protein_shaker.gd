## gym_protein_shaker.gd
## Suicide runner. Rushes player, explodes on death.
## BURNING: early detonation with doubled AoE (240px).
## Leaves GymPerfZone after explosion.
class_name GymProteinShaker
extends EnemyBase

const PERF_ZONE_SCENE := preload("res://scenes/enemies/08_gym/gym_perf_zone.tscn")

const EXPLOSION_RADIUS_NORMAL: float = 120.0
const EXPLOSION_RADIUS_BURNING: float = 240.0
const EXPLOSION_DAMAGE: float = 40.0
const RUSH_SPEED: float = 105.0

var _exploded: bool = false


func _ready() -> void:
	super._ready()
	if health_component:
		health_component.died.connect(_on_died_explode)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _exploded:
		return
	## Check BURNING — early detonation
	if _status_component and _status_component._active.get(StatusEffectData.StatusType.BURNING, false):
		_detonate(true)
		return
	var player := _get_target()
	if not player:
		return
	var dir := get_navigation_direction_to_player()
	velocity = dir * (enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else RUSH_SPEED) * move_speed_multiplier + knockback_velocity
	move_and_slide()


func _on_died_explode() -> void:
	_detonate(false)


func _detonate(early: bool) -> void:
	if _exploded:
		return
	_exploded = true
	var radius := EXPLOSION_RADIUS_BURNING if early else (enemy_data.suicide_radius if enemy_data and enemy_data.suicide_radius > 0.0 else EXPLOSION_RADIUS_NORMAL)
	if CoopManager.should_simulate():
		_apply_explosion_damage(radius)
		_spawn_perf_zone()
	if early:
		if health_component:
			health_component.is_dead = true
		_on_died()
	else:
		queue_free()


func _apply_explosion_damage(radius: float) -> void:
	## Damage player — capped at 65% of player max HP to prevent chain-reaction one-shots
	var player := _get_target()
	if player and global_position.distance_to(player.global_position) <= radius:
		var hc := player.get_node_or_null("HealthComponent") as HealthComponent
		if hc and player.has_method("take_damage"):
			var raw := (enemy_data.suicide_damage if enemy_data and enemy_data.suicide_damage > 0.0 else EXPLOSION_DAMAGE) * outgoing_damage_multiplier
			var capped := minf(raw, hc.max_hp * 0.65)
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			player.take_damage(capped, self)
	## Damage other enemies
	for enemy in EnemyQueryCache.get_enemies().duplicate():
		if enemy == self or not is_instance_valid(enemy):
			continue
		if global_position.distance_to(enemy.global_position) <= radius:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.take_damage(enemy_data.suicide_damage if enemy_data and enemy_data.suicide_damage > 0.0 else EXPLOSION_DAMAGE)


func _spawn_perf_zone() -> void:
	var zone: Node = PERF_ZONE_SCENE.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), zone):
		return
	zone.global_position = global_position

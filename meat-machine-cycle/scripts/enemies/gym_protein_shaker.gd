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
	if has_status(StatusEffectData.StatusType.BURNING):
		_detonate(true)
		return
	var player := _get_target()
	if not player:
		return
	var dir := get_navigation_direction_to_player()
	move_with_fast_path(dir * (enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else RUSH_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)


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
	var rad_sq := radius * radius
	var raw_base := enemy_data.suicide_damage if enemy_data and enemy_data.suicide_damage > 0.0 else EXPLOSION_DAMAGE
	var raw_player := raw_base * outgoing_damage_multiplier
	## Damage all in-range players (Co-op parity) — capped at 65% of player max HP
	var players: Array = PlayerQueryCache.get_players() if PlayerQueryCache else []
	if players.is_empty():
		var fallback := _get_target()
		if is_instance_valid(fallback):
			players = [fallback]
	for p_raw: Variant in players:
		if not is_instance_valid(p_raw) or not (p_raw is Node2D):
			continue
		var p := p_raw as Node2D
		if global_position.distance_squared_to(p.global_position) <= rad_sq:
			var hc := p.get_node_or_null("HealthComponent") as HealthComponent
			if hc and p.has_method("take_damage"):
				var capped := minf(raw_player, hc.max_hp * 0.65)
				## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
				p.take_damage(capped, self)
	## Damage other enemies
	for enemy_raw: Variant in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(enemy_raw) or enemy_raw == self or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		if global_position.distance_squared_to(enemy.global_position) <= rad_sq:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.take_damage(raw_base)


func _spawn_perf_zone() -> void:
	var zone: Node = PERF_ZONE_SCENE.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), zone):
		return
	zone.global_position = global_position

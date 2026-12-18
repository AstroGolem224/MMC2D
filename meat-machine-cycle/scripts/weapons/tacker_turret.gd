class_name TackerTurret
extends CharacterBody2D

const LIFETIME: float = 12.0
const FIRE_RATE: float = 3.5
const RANGE: float = 350.0
## Leash: Turret darf nicht weiter als LEASH_RADIUS vom Spieler entfernt sein.
## Bei Überschreitung wird er hard-clamped (teleportiert), damit der Spieler
## keine Turret-Felder hinter sich lässt.
const LEASH_RADIUS: float = 700.0
const LAND_RADIUS: float = 30.0
const LAND_DAMAGE: float = 20.0
const DEATH_RADIUS: float = 100.0
const DEATH_DAMAGE: float = 30.0
const DROP_HEIGHT: float = 200.0
const DROP_DURATION: float = 0.25
const SPRITE_SCALE: float = 0.175

const _KLAMMER_SCENE := preload("res://scenes/weapons/tacker_klammer.tscn")
const _BLEED_DATA    := preload("res://resources/status_effects/bleed_data.tres")
const _SPRITE_TEX    := preload("res://assets/weapons/automatische_heftmaschine.png")

var is_player_projectile: bool = true
var owner_player: Node2D = null
var _damage: float = 6.0
var _armor_pierce: float = 0.0
var _split_count: int = 0
var _hit_count: int = 0
var _fire_cooldown: float = 0.0
var _lifetime: float = LIFETIME
var _landed: bool = false
var _target: Node2D
var _pivot: Node2D
var _retarget_timer: float = 0.0
var _dead: bool = false
const RETARGET_INTERVAL: float = 0.35


func setup(damage: float, armor_pierce: float = 0.0, split_count: int = 0, p_owner: Node2D = null) -> void:
	_damage = maxf(0.0, damage) if is_finite(damage) else 6.0
	_armor_pierce = clampf(armor_pierce, 0.0, 1.0) if is_finite(armor_pierce) else 0.0
	_split_count = maxi(0, split_count)
	owner_player = p_owner


func _ready() -> void:
	add_to_group("tacker_turret")
	_build_visuals()
	_build_collision()
	_start_drop()


func _build_visuals() -> void:
	_pivot = Node2D.new()
	add_child(_pivot)
	var spr := Sprite2D.new()
	spr.texture = _SPRITE_TEX
	spr.scale = Vector2(SPRITE_SCALE, SPRITE_SCALE)
	_pivot.add_child(spr)


func _build_collision() -> void:
	# Layer/Mask 0 so stationary turret never blocks Player/Enemies/LOS as a solid World pillar.
	collision_layer = 0
	collision_mask = 0
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 18.0
	col.shape = shape
	add_child(col)


func _start_drop() -> void:
	global_position.y -= DROP_HEIGHT
	var tw := create_tween()
	tw.tween_property(self, "global_position:y", DROP_HEIGHT, DROP_DURATION).as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_callback(_on_landed)


func _on_landed() -> void:
	if _dead or not is_inside_tree():
		return
	_landed = true
	_deal_aoe(LAND_RADIUS, LAND_DAMAGE)
	SFX.play_varied("shoot_heftklammer", -1.0, 0.04)


func _process(delta: float) -> void:
	if _dead or not _landed:
		return
	_lifetime -= delta
	if _lifetime <= 0.0:
		_die()
		return
	if not CoopManager.should_simulate():
		return
	_clamp_to_leash()
	_retarget_timer -= delta
	if _retarget_timer <= 0.0:
		_retarget_timer = RETARGET_INTERVAL
		_update_target()
	_fire_cooldown -= delta
	if _fire_cooldown > 0.0:
		return
	if _target and is_instance_valid(_target):
		_fire()
		_fire_cooldown = 1.0 / FIRE_RATE


## Harte Positions-Klammer: Turret bleibt im 700-px-Radius des Besitzers (Koop-sicher).
func _clamp_to_leash() -> void:
	var owner: Node2D = owner_player if is_instance_valid(owner_player) else PlayerQueryCache.get_player()
	if owner == null:
		return
	var from_owner := global_position - owner.global_position
	if from_owner.length() > LEASH_RADIUS:
		var clamped := owner.global_position + from_owner.normalized() * LEASH_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(clamped, 20.0):
			clamped = WrapMapData.active_map_data.find_safe_near_position(owner.global_position, 80.0, 260.0, 20.0)
		global_position = clamped


func _update_target() -> void:
	var closest: Node2D = null
	var closest_dist_sq := RANGE * RANGE
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var my_pos := global_position
	for i in range(mini(enemies.size(), positions.size())):
		var e_raw: Variant = enemies[i]
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var d_sq := my_pos.distance_squared_to(positions[i])
		if d_sq < closest_dist_sq:
			closest_dist_sq = d_sq
			closest = e_raw as Node2D
	_target = closest


func _fire() -> void:
	if not CoopManager.should_simulate():
		return
	if not _target or not is_instance_valid(_target):
		return
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var dir := global_position.direction_to(_target.global_position)

	var proj := _KLAMMER_SCENE.instantiate() as TackerKlammer
	tree.current_scene.add_child(proj)
	proj.global_position = global_position
	proj.armor_pierce = _armor_pierce
	proj.split_count = _split_count
	proj._split_scene = _KLAMMER_SCENE
	proj.owner_player = owner_player if is_instance_valid(owner_player) else null
	proj.launch(dir, _damage)
	proj.staple_hit.connect(_on_staple_hit, CONNECT_ONE_SHOT)

	if is_instance_valid(_pivot) and not (SettingsManager and SettingsManager.get_reduced_motion()):
		var tw := create_tween()
		tw.tween_property(_pivot, "scale", Vector2(0.8, 1.3), 0.05)
		tw.tween_property(_pivot, "scale", Vector2(1.0, 1.0), 0.07).set_trans(Tween.TRANS_ELASTIC)

	SFX.play_varied("shoot_heftklammer", -4.0, 0.15)


func _on_staple_hit(enemy: Node2D) -> void:
	_hit_count += 1
	if _hit_count % 10 == 0:
		_trigger_stapled(enemy)


func _trigger_stapled(enemy: Node2D) -> void:
	if not CoopManager.should_simulate() or not is_instance_valid(enemy):
		return
	if enemy.has_method("stun"):
		enemy.stun(0.5)
	if enemy.has_method("apply_status"):
		enemy.apply_status(_BLEED_DATA, self)
	var tree := get_tree()
	if tree and tree.current_scene:
		DamageNumber.spawn_custom(
			tree.current_scene,
			enemy.global_position,
			"STAPLED!",
			Color.YELLOW,
			1.5,
			false
		)
	if ScreenShakeSystem:
		ScreenShakeSystem.hit_freeze(50)


func _deal_aoe(radius: float, damage: float) -> void:
	if not CoopManager.should_simulate() or not is_finite(damage) or damage <= 0.0:
		return
	for enemy_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d().duplicate():
		if not is_instance_valid(enemy_raw) or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		if global_position.distance_squared_to(enemy.global_position) > radius * radius:
			continue
		var hurtbox: Node = enemy.get_node_or_null("Hurtbox")
		if hurtbox and hurtbox.has_method("receive_hit"):
			var dir := global_position.direction_to(enemy.global_position)
			hurtbox.receive_hit(damage, 0.0, dir, self, false)


func _die() -> void:
	if _dead:
		return
	_dead = true
	_deal_aoe(DEATH_RADIUS, DEATH_DAMAGE)
	_spawn_death_particles()
	if EventBus and CoopManager.should_simulate():
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = owner_player if is_instance_valid(owner_player) else null
		EventBus.minion_died.emit(global_position, &"tacker_turret")
		EventBus.active_event_player = prev_ep
	queue_free()


func _spawn_death_particles() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var p := CPUParticles2D.new()
	p.emitting = true
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = 30
	p.lifetime = 0.4
	p.spread = 180.0
	p.initial_velocity_min = 80.0
	p.initial_velocity_max = 220.0
	p.gravity = Vector2(0.0, 400.0)
	p.color = Color(0.85, 0.85, 0.95)
	p.global_position = global_position
	if not SceneHelper.spawn_into_scene(get_tree(), p):
		return
	var tw := p.create_tween()
	tw.tween_interval(0.6)
	tw.tween_callback(p.queue_free)

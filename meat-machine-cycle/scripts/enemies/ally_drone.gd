class_name AllyDrone
extends CharacterBody2D

const MOVE_SPEED_BASE: float = 160.0
const MOVE_SPEED_PER_LEVEL: float = 2.0
const CONTACT_COOLDOWN: float = 0.5
const LIFETIME: float = 15.0

## Schaden: +5% pro Level auf den Basis-Schaden
const DAMAGE_MULT_PER_LEVEL: float = 0.05

## Level 20: Ranged-Modus
const RANGED_LEVEL: int = 20
const SHOOT_INTERVAL: float = 2.0
const SHOOT_RANGE: float = 450.0
const SHOOT_SPEED: float = 380.0
const RANGED_KEEP_DIST: float = 280.0

const _SPRITE_TEX := preload("res://assets/characters/ingrid/ingrid_drones2.png")
const _PROJ_SCENE := preload("res://scenes/weapons/projectile.tscn")

var damage: float = 9.0
var _level: int = 1
var _move_speed: float = MOVE_SPEED_BASE
var _ranged_mode: bool = false
var _owner_player: Node2D
var _had_owner: bool = false
var _lifetime: float = LIFETIME
var _contact_cd: float = 0.0
var _shoot_timer: float = 0.0
var _target: Node2D
var _hitbox: Area2D
var _sprite: Sprite2D
var _retarget_timer: float = 0.0
var _dead: bool = false
const RETARGET_INTERVAL: float = 0.3
## Leash: Drohne entfernt sich nie weiter als LEASH_RADIUS vom Summoner
const LEASH_RADIUS: float = 700.0


func setup(player: Node2D, dmg: float, level: int = 1) -> void:
	_owner_player = player
	_had_owner = player != null
	_level = maxi(1, level)
	var safe_dmg: float = maxf(0.0, dmg) if is_finite(dmg) else 9.0
	damage = safe_dmg * (1.0 + _level * DAMAGE_MULT_PER_LEVEL)
	_move_speed = MOVE_SPEED_BASE + _level * MOVE_SPEED_PER_LEVEL
	_ranged_mode = _level >= RANGED_LEVEL


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	add_to_group("ally")
	add_to_group("ally_drone")
	_build_visuals()
	_build_hitbox()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = _SPRITE_TEX
	_sprite.hframes = 1
	_sprite.vframes = 1
	## Größe wächst leicht mit Level (bis +20% bei Level 20)
	var size_scale := 1.0 + _level * 0.01
	_sprite.scale = Vector2(0.1056, 0.1056) * size_scale
	## Farbe: grüner/heller mit jedem Level; ab Level 20 leuchtendes Cyan
	if _level >= RANGED_LEVEL:
		_sprite.modulate = Color(0.2, 1.0, 1.0)
	else:
		var t := float(_level) / float(RANGED_LEVEL)
		_sprite.modulate = Color(0.4 - t * 0.2, 1.0, 0.5 + t * 0.5)
	add_child(_sprite)
	PixelShadow.attach_to_actor(self, _sprite, 0.85, 8.0)


func _build_hitbox() -> void:
	_hitbox = Area2D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 16
	_hitbox.monitoring = true
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 22.0
	col.shape = circle
	_hitbox.add_child(col)
	add_child(_hitbox)


func _process(delta: float) -> void:
	if _dead:
		return
	if _owner_is_gone_or_dead():
		_die()
		return
	_lifetime -= delta
	if _lifetime <= 0.0:
		_die()
		return
	if not CoopManager.should_simulate():
		return
	_contact_cd = maxf(0.0, _contact_cd - delta)
	_retarget_timer += delta
	if _retarget_timer >= RETARGET_INTERVAL:
		_retarget_timer = 0.0
		_update_target()
	if _ranged_mode:
		_shoot_timer += delta
		if _shoot_timer >= SHOOT_INTERVAL:
			_shoot_timer = 0.0
			_try_shoot()


func _physics_process(_delta: float) -> void:
	if _dead or not CoopManager.should_simulate():
		return
	if _owner_is_gone_or_dead():
		_die()
		return
	if _target and is_instance_valid(_target):
		var dist := global_position.distance_to(_target.global_position)
		if _ranged_mode and dist < RANGED_KEEP_DIST:
			## Halte Abstand im Ranged-Modus
			velocity = global_position.direction_to(_target.global_position) * -_move_speed * 0.6
		else:
			velocity = global_position.direction_to(_target.global_position) * _move_speed
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_clamp_to_leash()
	if not _ranged_mode and _contact_cd <= 0.0:
		_check_contact()


func _owner_is_gone_or_dead() -> bool:
	if not _had_owner:
		return false
	if not is_instance_valid(_owner_player):
		return true
	var hc: Variant = _owner_player.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return true
	return false


## Harte Positions-Klammer: nie weiter als LEASH_RADIUS vom Spieler entfernt.
func _clamp_to_leash() -> void:
	var owner: Node2D = _owner_player if (_owner_player != null and is_instance_valid(_owner_player)) else null
	if not owner:
		if CoopManager and CoopManager.is_coop():
			return
		owner = PlayerQueryCache.get_player()
		if not owner:
			return
	var from_owner := global_position - owner.global_position
	if from_owner.length() > LEASH_RADIUS:
		var clamped := owner.global_position + from_owner.normalized() * LEASH_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(clamped, 20.0):
			clamped = WrapMapData.active_map_data.find_safe_near_position(owner.global_position, 60.0, 240.0, 20.0)
		global_position = clamped


func _update_target() -> void:
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var closest: Node2D = null
	var closest_dist_sq := INF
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


func _check_contact() -> void:
	if not CoopManager.should_simulate() or not is_instance_valid(_hitbox):
		return
	for area_raw: Variant in _hitbox.get_overlapping_areas().duplicate():
		if not is_instance_valid(area_raw) or not (area_raw is Hurtbox):
			continue
		var area := area_raw as Hurtbox
		if area.is_player:
			continue
		var enemy := area.get_parent()
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var dir := ((enemy as Node2D).global_position - global_position).normalized()
		area.receive_hit(damage, 80.0, dir, self)
		_contact_cd = CONTACT_COOLDOWN
		break


func _try_shoot() -> void:
	if not CoopManager.should_simulate():
		return
	if not _target or not is_instance_valid(_target):
		return
	if global_position.distance_squared_to(_target.global_position) > SHOOT_RANGE * SHOOT_RANGE:
		return
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
	tree.current_scene.add_child(proj)
	proj.global_position = global_position
	if proj is Projectile:
		(proj as Projectile)._owner_player = _owner_player if is_instance_valid(_owner_player) else null
	proj.add_to_group("ally")
	var dir := global_position.direction_to(_target.global_position)
	if proj.has_method("launch"):
		proj.launch(dir, damage * 0.8, SHOOT_SPEED)
	## Farbe: Cyan passend zur Drohne
	var color_node := proj.get_node_or_null("Sprite")
	if color_node is ColorRect:
		(color_node as ColorRect).color = Color(0.2, 1.0, 1.0)


func _die() -> void:
	if _dead:
		return
	_dead = true
	if CoopManager.should_simulate() and _owner_player and is_instance_valid(_owner_player):
		if _owner_player.has_method("heal"):
			_owner_player.heal(1.0)
		else:
			var hc := _owner_player.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.heal(1.0)
	if EventBus and CoopManager.should_simulate():
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = _owner_player if is_instance_valid(_owner_player) else null
		EventBus.minion_died.emit(global_position, &"ally_drone")
		EventBus.active_event_player = prev_ep
	queue_free()

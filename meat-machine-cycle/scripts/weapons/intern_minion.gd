class_name InternMinion
extends CharacterBody2D

const MOVE_SPEED: float = 140.0
const LIFETIME: float = 15.0
const SHOOT_INTERVAL_BASE: float = 1.0 / 1.2  # 1.2 Würfe/s Basisrate
const SHOOT_RANGE: float = 300.0
const KEEP_DIST: float = 150.0
const RETARGET_INTERVAL: float = 0.4
## Leash: Minion entfernt sich nie weiter als LEASH_RADIUS vom Summoner
const LEASH_RADIUS: float = 700.0
## Idle-Wander: langsame Random-Bewegung in WANDER_RADIUS um den Spieler,
## damit der Walk-Cycle nie stillsteht.
const WANDER_RADIUS: float = 300.0
const WANDER_SPEED: float = 45.0
const WANDER_REACHED_DIST: float = 24.0
## Sicherheitsfenster: nach dieser Zeit ohne Reach neuen Wander-Punkt picken
## (verhindert dass Minion gegen Wand klemmt und Animation pausiert)
const WANDER_MAX_DURATION: float = 3.0

const _COFFEE_PROJ := preload("res://scenes/weapons/coffee_projectile.tscn")
const _SPRITE_TEX  := preload("res://assets/weapons/praktikant_walk_4x4_256.png")
const BASE_SCALE   := 0.25
## 4x4 Walk-Sheet: 16 Frames als ein durchlaufender Cycle bei 16 FPS.
const WALK_COLS: int = 4
const WALK_ROWS: int = 4
const WALK_TOTAL_FRAMES: int = 16
const WALK_FPS: float = 16.0
const MOVE_THRESHOLD: float = 5.0

var damage: float = 6.0
var _level: int = 1
var _owner_player: Node2D
var _lifetime: float = LIFETIME
var _shoot_timer: float = 0.0
var _target: Node2D
var _sprite: Sprite2D
var _retarget_timer: float = 0.0
var _walk_timer: float = 0.0
var _wander_target: Vector2 = Vector2.ZERO
var _wander_has_target: bool = false
var _wander_timer: float = 0.0
var _dead: bool = false


func setup(player: Node2D, dmg: float, level: int = 1) -> void:
	_owner_player = player
	_level = maxi(1, level)
	damage = maxf(0.0, dmg) if is_finite(dmg) else 6.0


func _ready() -> void:
	add_to_group("ally")
	add_to_group("intern_minion")
	add_to_group(&"wrap_shift_listener")
	_build_visuals()
	_build_collision()


func on_wrap_world_shift(shift: Vector2) -> void:
	if _wander_has_target:
		_wander_target += shift


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = _SPRITE_TEX
	_sprite.hframes = WALK_COLS
	_sprite.vframes = WALK_ROWS
	_sprite.frame = 0
	_sprite.scale = Vector2(BASE_SCALE, BASE_SCALE)
	add_child(_sprite)


func _build_collision() -> void:
	# Layer 0 so InternMinion never acts as a solid World wall blocking Player/Enemies/LOS;
	# Mask 1 so move_and_slide still respects World walls.
	collision_layer = 0
	collision_mask = 1
	var col := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 12.0
	col.shape = shape
	add_child(col)


func _process(delta: float) -> void:
	if _dead:
		return
	_lifetime -= delta
	if _lifetime <= 0.0:
		_die()
		return
	_retarget_timer += delta
	if _retarget_timer >= RETARGET_INTERVAL:
		_retarget_timer = 0.0
		_update_target()
	_shoot_timer += delta
	if _shoot_timer >= _get_shoot_interval():
		_shoot_timer = 0.0
		_try_throw_coffee()


func _physics_process(delta: float) -> void:
	if _dead:
		return
	if _target and is_instance_valid(_target):
		var dist := global_position.distance_to(_target.global_position)
		if dist < KEEP_DIST:
			velocity = global_position.direction_to(_target.global_position) * -MOVE_SPEED * 0.5
		elif dist > SHOOT_RANGE * 0.85:
			velocity = global_position.direction_to(_target.global_position) * MOVE_SPEED
		else:
			## In Shoot-Range aber nicht zu nah → langsam wandern statt stillstehen.
			velocity = _wander_velocity(delta)
	else:
		velocity = _wander_velocity(delta)
	move_and_slide()
	_clamp_to_leash()
	_update_walk_anim(delta)


## Liefert eine Wander-Velocity: Random-Punkt im WANDER_RADIUS um den Spieler,
## neu gepickt wenn erreicht oder Timer abgelaufen. Animation läuft so permanent.
func _wander_velocity(delta: float) -> Vector2:
	var player := _get_player()
	if not player:
		return Vector2.ZERO
	_wander_timer += delta
	var need_new := not _wander_has_target or _wander_timer >= WANDER_MAX_DURATION
	if not need_new:
		if global_position.distance_to(_wander_target) <= WANDER_REACHED_DIST:
			need_new = true
		elif player.global_position.distance_to(_wander_target) > WANDER_RADIUS * 1.2:
			## Spieler ist von altem Wander-Punkt davon gelaufen → re-anchor.
			need_new = true
	if need_new:
		_pick_wander_target(player)
	return global_position.direction_to(_wander_target) * WANDER_SPEED


func _pick_wander_target(player: Node2D) -> void:
	var angle := randf() * TAU
	var radius := sqrt(randf()) * WANDER_RADIUS  # sqrt → gleichmäßige Verteilung in Fläche
	_wander_target = player.global_position + Vector2(cos(angle), sin(angle)) * radius
	_wander_has_target = true
	_wander_timer = 0.0


func _get_player() -> Node2D:
	if _owner_player and is_instance_valid(_owner_player):
		return _owner_player
	return PlayerQueryCache.get_player()


## Walk-Cycle durch alle 16 Frames bei Bewegung; eingefroren bei Stillstand.
## Frame-Reihenfolge RÜCKWÄRTS durch das Sheet — die Quellsequenz war so
## angelegt dass "vorwärts iterieren" einen Rückwärts-Lauf zeigte. Bug #9.
func _update_walk_anim(delta: float) -> void:
	if not _sprite:
		return
	if velocity.length() > MOVE_THRESHOLD:
		if absf(velocity.x) > MOVE_THRESHOLD:
			_sprite.flip_h = velocity.x < 0.0
		_walk_timer += delta
		var frame_dur := 1.0 / WALK_FPS
		if _walk_timer >= frame_dur:
			_walk_timer -= frame_dur
			_sprite.frame = (_sprite.frame - 1 + WALK_TOTAL_FRAMES) % WALK_TOTAL_FRAMES
	else:
		_walk_timer = 0.0


## Harte Positions-Klammer: nie weiter als LEASH_RADIUS vom Spieler entfernt.
func _clamp_to_leash() -> void:
	var summoner := _get_player()
	if not summoner:
		return
	var from_summoner := global_position - summoner.global_position
	if from_summoner.length() > LEASH_RADIUS:
		var clamped := summoner.global_position + from_summoner.normalized() * LEASH_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(clamped, 18.0):
			clamped = WrapMapData.active_map_data.find_safe_near_position(summoner.global_position, 60.0, 240.0, 18.0)
		global_position = clamped


func _get_shoot_interval() -> float:
	var st = _owner_player.get("stats") if _owner_player and is_instance_valid(_owner_player) else null
	var atk_spd: float = st.get_effective_attack_speed() if (st is CharacterStats) else 1.0
	if not is_finite(atk_spd):
		atk_spd = 1.0
	return SHOOT_INTERVAL_BASE / maxf(0.1, atk_spd)


func _update_target() -> void:
	var closest: Node2D = null
	var closest_dist_sq := SHOOT_RANGE * SHOOT_RANGE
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


func _try_throw_coffee() -> void:
	if not CoopManager.should_simulate():
		return
	if not _target or not is_instance_valid(_target):
		return
	if global_position.distance_squared_to(_target.global_position) > SHOOT_RANGE * SHOOT_RANGE:
		return
	var tree := get_tree()
	if not tree or not tree.current_scene:
		return
	var proj := _COFFEE_PROJ.instantiate() as CoffeeProjectile
	tree.current_scene.add_child(proj)
	proj.global_position = global_position
	proj._owner_player = _owner_player if is_instance_valid(_owner_player) else null
	proj.add_to_group("ally")
	proj.launch(global_position.direction_to(_target.global_position), damage, 320.0)
	if is_instance_valid(_sprite) and not (SettingsManager and SettingsManager.get_reduced_motion()):
		_sprite.scale = Vector2(BASE_SCALE * 0.8, BASE_SCALE * 1.2)
		var tw := _sprite.create_tween()
		tw.tween_property(_sprite, "scale", Vector2(BASE_SCALE, BASE_SCALE), 0.2).set_trans(Tween.TRANS_ELASTIC)


func _die() -> void:
	if _dead:
		return
	_dead = true
	if ScreenShakeSystem:
		ScreenShakeSystem.shake(0.08)
	if EventBus and CoopManager.should_simulate():
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = _owner_player if is_instance_valid(_owner_player) else null
		EventBus.minion_died.emit(global_position, &"intern_minion")
		EventBus.active_event_player = prev_ep
	queue_free()

class_name AktenDaemonAlly
extends CharacterBody2D

const MOVE_SPEED: float = 180.0
const LIFETIME: float = 12.0
const DAMAGE_MULT_PER_LEVEL: float = 0.05
const SLOW_DURATION: float = 2.5

## Aura-Konfiguration
const AURA_BASE_RADIUS: float = 60.0
const AURA_TICK_INTERVAL: float = 0.5

const _SPRITE_TEX  := preload("res://assets/weapons/wpn_aktendaemon_4x4_256.png")
const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")

## Animations-Setup (4x4 Ping-Pong-Sheet, 16 Frames)
const SPRITE_HFRAMES: int = 4
const SPRITE_VFRAMES: int = 4
const SPRITE_FRAME_COUNT: int = 16
const SPRITE_FPS: float = 8.0

var damage: float = 10.0
var _level: int = 1
var _owner_player: Node2D
var _lifetime: float = LIFETIME
var _aura_tick_timer: float = 0.0
var _target: Node2D
var _aura_area: Area2D
var _sprite: Sprite2D
var _retarget_timer: float = 0.0
const RETARGET_INTERVAL: float = 0.3
## 256-px-Frame bei 0.546 → ~140 px on screen (2.5× Basis, wächst mit AOE)
const BASE_SCALE: float = 0.546
## Leash: Daemon entfernt sich nie weiter als LEASH_RADIUS vom Summoner
const LEASH_RADIUS: float = 700.0
var _frame_timer: float = 0.0
var _dead: bool = false
## MEM-03: Eine einmal vorkonfigurierte Slow-Instanz (duration = SLOW_DURATION) statt
## pro Gegner/Tick zu duplizieren. StatusEffectComponent haelt die Resource read-only
## (kein Write auf data.*, per-Gegner-State liegt im Wrapper-Dict) → Sharing ist sicher.
var _slowed_template: StatusEffectData


func setup(player: Node2D, dmg: float, level: int = 1) -> void:
	_owner_player = player
	_level = maxi(1, level)
	var safe_dmg: float = maxf(0.0, dmg) if is_finite(dmg) else 10.0
	damage = safe_dmg * (1.0 + _level * DAMAGE_MULT_PER_LEVEL)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 0
	add_to_group("ally")
	add_to_group("akten_daemon")
	_slowed_template = _SLOWED_DATA.duplicate() as StatusEffectData
	_slowed_template.duration = SLOW_DURATION
	_build_visuals()
	_build_aura()


func _build_visuals() -> void:
	_sprite = Sprite2D.new()
	_sprite.texture = _SPRITE_TEX
	_sprite.hframes = SPRITE_HFRAMES
	_sprite.vframes = SPRITE_VFRAMES
	_sprite.frame = 0
	var stat_scale := _get_stat_scale()
	_sprite.scale = Vector2(BASE_SCALE, BASE_SCALE) * stat_scale
	add_child(_sprite)
	PixelShadow.attach_to_actor(self, _sprite)


func _build_aura() -> void:
	var aoe_scale := _get_aoe_scale()
	var aura_radius := AURA_BASE_RADIUS * aoe_scale
	_aura_area = Area2D.new()
	_aura_area.collision_layer = 0
	_aura_area.collision_mask = 16
	_aura_area.monitoring = true
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = aura_radius
	col.shape = circle
	_aura_area.add_child(col)
	add_child(_aura_area)


func _get_stat_scale() -> float:
	var st := _get_stats()
	if not st:
		return 1.0
	return st.aoe_size_scale


func _get_aoe_scale() -> float:
	var st := _get_stats()
	if not st:
		return 1.0
	return st.aoe_size_scale


func _get_stats() -> Object:
	if _owner_player and is_instance_valid(_owner_player):
		return _owner_player.get("stats")
	return null


func _get_effective_damage() -> float:
	var st := _get_stats()
	if not st:
		return damage
	return damage * st.damage_multiplier


func _get_tick_interval() -> float:
	var st := _get_stats()
	if not st:
		return AURA_TICK_INTERVAL
	var spd: float = maxf(0.1, st.attack_speed_multiplier)
	return AURA_TICK_INTERVAL / spd


func _process(delta: float) -> void:
	if _dead:
		return
	_lifetime -= delta
	if _lifetime <= 0.0:
		_die()
		return

	# Sprite-Animation (loopt durch SPRITE_FRAME_COUNT Frames)
	if is_instance_valid(_sprite) and SPRITE_FPS > 0.0:
		_frame_timer += delta
		var frame_dt := 1.0 / SPRITE_FPS
		if _frame_timer >= frame_dt:
			_frame_timer -= frame_dt
			_sprite.frame = (_sprite.frame + 1) % SPRITE_FRAME_COUNT

	_retarget_timer += delta
	if _retarget_timer >= RETARGET_INTERVAL:
		_retarget_timer = 0.0
		_update_target()

	_aura_tick_timer += delta
	if _aura_tick_timer >= _get_tick_interval():
		_aura_tick_timer = 0.0
		_aura_damage_tick()


func _physics_process(_delta: float) -> void:
	if _dead:
		return
	if _target and is_instance_valid(_target):
		velocity = global_position.direction_to(_target.global_position) * MOVE_SPEED
	else:
		velocity = Vector2.ZERO
	move_and_slide()
	_clamp_to_leash()


## Harte Positions-Klammer: Minion kann sich NIE weiter als LEASH_RADIUS vom Spieler
## entfernen, egal wie schnell der Spieler sich bewegt.
func _clamp_to_leash() -> void:
	var owner: Node2D = _owner_player if (_owner_player and is_instance_valid(_owner_player)) else null
	if not owner:
		owner = PlayerQueryCache.get_player()
		if not owner:
			return
	var from_owner := global_position - owner.global_position
	if from_owner.length() > LEASH_RADIUS:
		var clamped := owner.global_position + from_owner.normalized() * LEASH_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(clamped, 20.0):
			clamped = WrapMapData.active_map_data.find_safe_near_position(owner.global_position, 60.0, 240.0, 20.0)
		global_position = clamped


## Targeting-Regeln:
## - Boss vorhanden → alle Daemons greifen den Boss an, EIN Roamer darf frei wählen
## - kein Boss   → jeder Daemon picked möglichst einen anderen Gegner (Diversifikation)
## Roamer-Wahl: Daemon mit kleinster instance_id im "akten_daemon"-Group (stabil pro Frame)
func _update_target() -> void:
	var tree := get_tree()
	if not tree:
		return
	var enemies := EnemyQueryCache.get_enemies()
	if enemies.is_empty():
		_target = null
		return

	var bosses: Array[Node2D] = []
	for e: Node in enemies:
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		if e.is_in_group("boss"):
			bosses.append(e as Node2D)

	# Gruppe EINMAL holen und sowohl an _is_designated_roamer() als auch fuer den
	# Taken-Walk wiederverwenden (CPU-05/MEM-06: vorher 2x get_nodes_in_group pro Retarget).
	var daemons := tree.get_nodes_in_group("akten_daemon")
	var i_am_roamer := _is_designated_roamer(daemons)

	if not bosses.is_empty() and not i_am_roamer:
		_target = _closest_of(bosses)
		return

	# Nicht-Boss-Targeting (oder kein Boss da): Targets der anderen Daemons sammeln
	var taken: Dictionary = {}
	for d: Node in daemons:
		if d == self or not is_instance_valid(d):
			continue
		var t = d.get("_target")
		# WICHTIG: is_instance_valid ZUERST — `is Node2D` auf freed-instance crasht
		if t != null and is_instance_valid(t) and t is Node2D:
			taken[t.get_instance_id()] = true

	var best_free: Node2D = null
	var best_free_dist := INF
	var best_any: Node2D = null
	var best_any_dist := INF
	for e: Node in enemies:
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var n2d := e as Node2D
		var dist := global_position.distance_squared_to(n2d.global_position)
		if dist < best_any_dist:
			best_any_dist = dist
			best_any = n2d
		if not taken.has(n2d.get_instance_id()) and dist < best_free_dist:
			best_free_dist = dist
			best_free = n2d
	_target = best_free if best_free else best_any


func _is_designated_roamer(daemons: Array[Node]) -> bool:
	if daemons.size() < 2:
		return false  # Solo-Daemon roamt nicht — geht trotzdem auf Boss
	var my_id := get_instance_id()
	var lowest := my_id
	for d: Node in daemons:
		if not is_instance_valid(d):
			continue
		var id := d.get_instance_id()
		if id < lowest:
			lowest = id
	return lowest == my_id


func _closest_of(nodes: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	for n in nodes:
		if not is_instance_valid(n):
			continue
		var d := global_position.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


## Schaden an ALLEN Gegnern in der Aura (kein break — Flächenschaden).
func _aura_damage_tick() -> void:
	if not CoopManager.should_simulate() or not is_instance_valid(_aura_area):
		return
	var dmg := _get_effective_damage()
	for area in _aura_area.get_overlapping_areas():
		if not (area is Hurtbox):
			continue
		var enemy := area.get_parent()
		if not is_instance_valid(enemy):
			continue
		(area as Hurtbox).receive_hit(dmg, 0.0, Vector2.ZERO, self)
		if enemy.has_method("apply_status"):
			enemy.apply_status(_slowed_template, self)


func _die() -> void:
	if _dead:
		return
	_dead = true
	if EventBus and CoopManager.should_simulate():
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = _owner_player if is_instance_valid(_owner_player) else null
		EventBus.minion_died.emit(global_position, &"akten_daemon")
		EventBus.active_event_player = prev_ep
	queue_free()

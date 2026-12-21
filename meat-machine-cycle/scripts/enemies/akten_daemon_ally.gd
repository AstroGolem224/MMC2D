class_name AktenDaemonAlly
extends CharacterBody2D
## Optimized on top of fdeb415: keeps full wall/furniture collision & WrapMapRouter routing,
## replaces Area2D aura monitoring with EnemyQueryCache flat scans, adds static daemon registry
## for O(D) retargeting/counting, and throttles redundant WrapMapRouter segment/repath checks.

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

static var _all_daemons: Array[AktenDaemonAlly] = []

var damage: float = 10.0
var _level: int = 1
var _owner_player: Node2D
var _had_owner: bool = false
var _lifetime: float = LIFETIME
var _aura_tick_timer: float = 0.0
var _aura_interval: float = AURA_TICK_INTERVAL
var _aura_radius: float = AURA_BASE_RADIUS
var _target: Node2D
var _sprite: Sprite2D
var _retarget_timer: float = 0.0
const RETARGET_INTERVAL: float = 0.3
## 256-px-Frame bei 0.546 → ~140 px on screen (2.5× Basis, wächst mit AOE)
const BASE_SCALE: float = 0.546
## Leash: Daemon entfernt sich nie weiter als LEASH_RADIUS vom Summoner
const LEASH_RADIUS: float = 700.0
const LEASH_RADIUS_SQ: float = LEASH_RADIUS * LEASH_RADIUS
const BODY_COLLISION_RADIUS: float = 20.0
const _NAV_REPATH_MS: int = 250
const _NAV_WAYPOINT_REACHED_SQ: float = 18.0 * 18.0
const _SEG_CHECK_TICKS: int = 6

var _frame_timer: float = 0.0
var _dead: bool = false
var _owner_hc: HealthComponent = null
var _nav_path: PackedVector2Array = PackedVector2Array()
var _nav_wp_idx: int = 0
var _nav_target_id: int = 0
var _nav_next_repath_ms: int = 0
var _nav_seg_next_tick: int = -1
var _nav_cached_dir: Vector2 = Vector2.ZERO
var _nav_slide_sign: float = 0.0
var _nav_slide_until_ms: int = 0
## MEM-03: Eine einmal vorkonfigurierte Slow-Instanz (duration = SLOW_DURATION) statt
## pro Gegner/Tick zu duplizieren. StatusEffectComponent haelt die Resource read-only
## (kein Write auf data.*, per-Gegner-State liegt im Wrapper-Dict) → Sharing ist sicher.
static var _slowed_template: StatusEffectData = null
var _bosses_buf: Array[Node2D] = []
var _taken_buf: Dictionary = {}


static func count_owned(owner_body: Node) -> int:
	var count := 0
	var i := _all_daemons.size() - 1
	while i >= 0:
		var d: AktenDaemonAlly = _all_daemons[i]
		if not is_instance_valid(d) or d.is_queued_for_deletion():
			_all_daemons.remove_at(i)
			i -= 1
			continue
		if d._owner_player == owner_body:
			count += 1
		i -= 1
	return count


static func clear_registry() -> void:
	_all_daemons.clear()


func setup(player: Node2D, dmg: float, level: int = 1) -> void:
	_owner_player = player
	_had_owner = player != null
	_level = maxi(1, level)
	var safe_dmg: float = maxf(0.0, dmg) if is_finite(dmg) else 10.0
	damage = safe_dmg * (1.0 + _level * DAMAGE_MULT_PER_LEVEL)


func _ready() -> void:
	# Gleiche Welt-Restriktionen wie normale Gegner (EnemyBase): Floating-Top-Down-Body,
	# kollidiert mit World Layer 1 (Waende, Moebel/LowProps, Destructibles, Cloud-Chasms),
	# bleibt selbst auf Layer 0 damit Spieler/Gegner nicht geblockt werden.
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	collision_layer = 0
	collision_mask = 1
	add_to_group("ally")
	add_to_group("akten_daemon")
	add_to_group(&"wrap_shift_listener")
	# Dedicated z-layer above actors and below projectile VFX (4088..4096) so daemons
	# batch into 1 draw call instead of splitting the enemy atlas batch 12+ times.
	z_as_relative = false
	z_index = 4087
	_ensure_body_collision()
	if _slowed_template == null:
		_slowed_template = _SLOWED_DATA.duplicate() as StatusEffectData
		_slowed_template.duration = SLOW_DURATION
	_aura_radius = AURA_BASE_RADIUS * _get_aoe_scale()
	_aura_interval = _get_tick_interval()
	var seed_i: int = get_instance_id() & 63
	_retarget_timer = fmod(float(seed_i) * 0.041, RETARGET_INTERVAL)
	_aura_tick_timer = fmod(float(seed_i) * 0.053, _aura_interval)
	_build_visuals()
	if not _all_daemons.has(self):
		_all_daemons.append(self)


func _enter_tree() -> void:
	if _sprite != null and not _all_daemons.has(self):
		_all_daemons.append(self)


func _exit_tree() -> void:
	_all_daemons.erase(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_all_daemons.erase(self)


func on_wrap_world_shift(shift: Vector2) -> void:
	for i in _nav_path.size():
		_nav_path[i] += shift


func _ensure_body_collision() -> void:
	for c in get_children():
		if c is CollisionShape2D:
			return
	var col := CollisionShape2D.new()
	col.name = "CollisionShape2D"
	var shape := CircleShape2D.new()
	shape.radius = BODY_COLLISION_RADIUS
	col.shape = shape
	add_child(col)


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


func _get_stat_scale() -> float:
	var st := _get_stats()
	if not st:
		return 1.0
	var v: float = float(st.aoe_size_scale)
	return clampf(v, 0.25, 6.0) if is_finite(v) else 1.0


func _get_aoe_scale() -> float:
	return _get_stat_scale()


func _get_stats() -> Object:
	if _owner_player != null and is_instance_valid(_owner_player):
		return _owner_player.get("stats")
	return null


func _get_effective_damage() -> float:
	var st := _get_stats()
	if not st:
		return damage
	var mult: float = float(st.damage_multiplier)
	if not is_finite(mult):
		mult = 1.0
	return damage * clampf(mult, 0.0, 100.0)


func _get_tick_interval() -> float:
	var st := _get_stats()
	if not st:
		return AURA_TICK_INTERVAL
	var raw_spd: float = st.get_effective_attack_speed() if (st is CharacterStats) else float(st.attack_speed_multiplier)
	if not is_finite(raw_spd):
		raw_spd = 1.0
	var spd: float = clampf(raw_spd, 0.1, 20.0)
	return AURA_TICK_INTERVAL / spd


func _owner_is_gone_or_dead() -> bool:
	if not _had_owner:
		return false
	if not is_instance_valid(_owner_player):
		return true
	if _owner_hc == null or not is_instance_valid(_owner_hc):
		_owner_hc = _owner_player.get("health_component") as HealthComponent
	if _owner_hc != null and _owner_hc.is_dead:
		return true
	return false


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

	if is_instance_valid(_sprite) and SPRITE_FPS > 0.0:
		_frame_timer += delta
		var frame_dt := 1.0 / SPRITE_FPS
		if _frame_timer >= frame_dt:
			_frame_timer -= frame_dt
			_sprite.frame = (_sprite.frame + 1) % SPRITE_FRAME_COUNT

	if not CoopManager.should_simulate():
		return

	_retarget_timer += delta
	if _retarget_timer >= RETARGET_INTERVAL:
		_retarget_timer = 0.0
		_update_target()

	_aura_tick_timer += delta
	if _aura_tick_timer >= _aura_interval:
		_aura_tick_timer = 0.0
		_aura_interval = _get_tick_interval()
		_aura_damage_tick()


func _physics_process(delta: float) -> void:
	if _dead or not CoopManager.should_simulate():
		return
	if _owner_is_gone_or_dead():
		_die()
		return
	if _target != null and is_instance_valid(_target):
		var nav_dir := _compute_navigation_direction(_target)
		velocity = nav_dir * MOVE_SPEED
	else:
		velocity = Vector2.ZERO
	var ff := WrapFlowField.active
	if velocity != Vector2.ZERO and ff != null and is_instance_valid(ff):
		var next_pos := global_position + velocity * delta
		if is_finite(next_pos.x) and is_finite(next_pos.y) \
				and ff.is_radius_clear(next_pos, 12.0) \
				and not DestructibleDecoration.is_near_any(next_pos, 56.0):
			global_position = next_pos
			_clamp_to_leash()
			return
	if velocity != Vector2.ZERO:
		move_and_slide()
	_clamp_to_leash()


## Hindernis-umfahrende Verfolgungsrichtung (analog EnemyBase.get_navigation_direction_to_player):
## Direktlinie bei freiem Segment, A*-Routing via WrapMapRouter um Waende/Moebel, plus lokaler
## Tangenten-Slip gegen dynamische Destructibles oder Tuerecken.
func _compute_navigation_direction(target_node: Node2D) -> Vector2:
	var my_pos := global_position
	var tpos := target_node.global_position
	if not (is_finite(my_pos.x) and is_finite(my_pos.y) and is_finite(tpos.x) and is_finite(tpos.y)):
		return Vector2.ZERO
	var wall_hit := is_on_wall() and get_slide_collision_count() > 0
	var dir := my_pos.direction_to(tpos)
	var router := WrapMapRouter.active
	if router != null and router.map_data != null:
		var tid := target_node.get_instance_id()
		var cur_tick := int(Engine.get_physics_frames())
		var check_seg := wall_hit or tid != _nav_target_id or cur_tick >= _nav_seg_next_tick
		if check_seg:
			_nav_seg_next_tick = cur_tick + _SEG_CHECK_TICKS + (get_instance_id() & 3)
			if not wall_hit and router.is_segment_walkable(my_pos, tpos):
				_nav_path = PackedVector2Array()
				_nav_wp_idx = 0
				_nav_target_id = tid
				_nav_cached_dir = dir
			else:
				var now := Time.get_ticks_msec()
				var need_repath := tid != _nav_target_id or _nav_path.is_empty() or _nav_wp_idx >= _nav_path.size() or now >= _nav_next_repath_ms
				if need_repath:
					_nav_path = router.find_path(my_pos, tpos)
					_nav_wp_idx = 0
					_nav_target_id = tid
					_nav_next_repath_ms = now + _NAV_REPATH_MS
				while _nav_wp_idx < _nav_path.size() and (_nav_path[_nav_wp_idx] - my_pos).length_squared() <= _NAV_WAYPOINT_REACHED_SQ:
					_nav_wp_idx += 1
				if _nav_wp_idx < _nav_path.size():
					var d := _nav_path[_nav_wp_idx] - my_pos
					if d.length_squared() > 0.001:
						dir = d.normalized()
				elif not _nav_path.is_empty():
					var last_d := _nav_path[_nav_path.size() - 1] - my_pos
					if last_d.length_squared() > 0.001:
						dir = last_d.normalized()
				_nav_cached_dir = dir
		elif not _nav_path.is_empty():
			while _nav_wp_idx < _nav_path.size() and (_nav_path[_nav_wp_idx] - my_pos).length_squared() <= _NAV_WAYPOINT_REACHED_SQ:
				_nav_wp_idx += 1
			if _nav_wp_idx < _nav_path.size():
				var d2 := _nav_path[_nav_wp_idx] - my_pos
				if d2.length_squared() > 0.001:
					dir = d2.normalized()
		else:
			_nav_cached_dir = dir

	if dir.length_squared() < 0.0001:
		return Vector2.ZERO

	if wall_hit:
		var n := get_slide_collision(0).get_normal()
		if dir.dot(n) < -0.35:
			var t1 := Vector2(-n.y, n.x)
			var now_ms := Time.get_ticks_msec()
			if now_ms >= _nav_slide_until_ms or _nav_slide_sign == 0.0:
				var proj := dir.dot(t1)
				if absf(proj) > 0.10:
					_nav_slide_sign = 1.0 if proj > 0.0 else -1.0
				else:
					_nav_slide_sign = 1.0 if ((get_instance_id() & 1) == 0) else -1.0
				_nav_slide_until_ms = now_ms + 350
			var tangent := t1 * _nav_slide_sign
			dir = (dir * 0.25 + tangent * 0.95).normalized()

	return dir


## Harte Positions-Klammer: Minion kann sich NIE weiter als LEASH_RADIUS vom Spieler
## entfernen, egal wie schnell der Spieler sich bewegt.
func _clamp_to_leash() -> void:
	var owner: Node2D = _owner_player if (_owner_player != null and is_instance_valid(_owner_player)) else null
	if not owner:
		if CoopManager and CoopManager.is_coop():
			return
		owner = PlayerQueryCache.get_player()
		if not owner:
			return
	var from_owner := global_position - owner.global_position
	if from_owner.length_squared() > LEASH_RADIUS_SQ:
		var clamped := owner.global_position + from_owner.normalized() * LEASH_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(clamped, BODY_COLLISION_RADIUS):
			clamped = WrapMapData.active_map_data.find_safe_near_position(owner.global_position, 48.0, 240.0, BODY_COLLISION_RADIUS)
			if not WrapMapData.active_map_data.is_point_walkable(clamped, BODY_COLLISION_RADIUS):
				clamped = owner.global_position
		global_position = clamped
		_nav_path = PackedVector2Array()
		_nav_wp_idx = 0


## Targeting-Regeln:
## - Boss vorhanden → alle Daemons greifen den Boss an, EIN Roamer darf frei wählen
## - kein Boss   → jeder Daemon picked möglichst einen anderen Gegner (Diversifikation)
## Roamer-Wahl: Daemon mit kleinster instance_id desselben Owners (stabil pro Frame, Koop-isoliert)
func _update_target() -> void:
	var tree := get_tree()
	if not tree or not EnemyQueryCache:
		return
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	if n == 0:
		_target = null
		return

	_bosses_buf.clear()
	if tree.get_node_count_in_group("boss") > 0:
		for i in n:
			var e := enemies[i]
			if is_instance_valid(e) and e.is_in_group("boss"):
				_bosses_buf.append(e)

	var my_id := get_instance_id()
	var lowest := my_id
	var owned_count := 1
	_taken_buf.clear()
	var i := _all_daemons.size() - 1
	while i >= 0:
		var d: AktenDaemonAlly = _all_daemons[i]
		if not is_instance_valid(d) or d.is_queued_for_deletion():
			_all_daemons.remove_at(i)
			i -= 1
			continue
		if d != self and d._owner_player == _owner_player:
			owned_count += 1
			var did := d.get_instance_id()
			if did < lowest:
				lowest = did
			if is_instance_valid(d._target):
				_taken_buf[d._target.get_instance_id()] = true
		i -= 1

	var i_am_roamer := owned_count >= 2 and lowest == my_id
	if not _bosses_buf.is_empty() and not i_am_roamer:
		_target = _closest_of(_bosses_buf)
		return

	var gp := global_position
	var ox := gp.x
	var oy := gp.y
	var best_free: Node2D = null
	var best_free_dist := INF
	var best_any: Node2D = null
	var best_any_dist := INF
	for ei in n:
		var ep := positions[ei]
		var dx := ep.x - ox
		var dy := ep.y - oy
		var dist := dx * dx + dy * dy
		if dist >= best_any_dist and dist >= best_free_dist:
			continue
		var n2d := enemies[ei]
		if not is_instance_valid(n2d):
			continue
		if dist < best_any_dist:
			best_any_dist = dist
			best_any = n2d
		if dist < best_free_dist and not _taken_buf.has(n2d.get_instance_id()):
			best_free_dist = dist
			best_free = n2d
	_target = best_free if best_free else best_any


func _is_designated_roamer(daemons: Array) -> bool:
	var my_id := get_instance_id()
	var lowest := my_id
	var owned_count := 0
	for d_raw: Variant in daemons:
		if not is_instance_valid(d_raw):
			continue
		if d_raw.get("_owner_player") != _owner_player:
			continue
		owned_count += 1
		var id := (d_raw as Object).get_instance_id()
		if id < lowest:
			lowest = id
	if owned_count < 2:
		return false
	return lowest == my_id


func _closest_of(nodes: Array[Node2D]) -> Node2D:
	var best: Node2D = null
	var best_d := INF
	var gp := global_position
	for n: Node2D in nodes:
		if not is_instance_valid(n):
			continue
		var d := gp.distance_squared_to(n.global_position)
		if d < best_d:
			best_d = d
			best = n
	return best


## Schaden an ALLEN Gegnern in der Aura (kein break — Flächenschaden).
func _aura_damage_tick() -> void:
	if not CoopManager.should_simulate() or not EnemyQueryCache:
		return
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	if n == 0:
		return
	var dmg := _get_effective_damage()
	var gp := global_position
	var ox := gp.x
	var oy := gp.y
	var r := _aura_radius + 18.0
	var r_sq := r * r
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > r or dx < -r:
			continue
		var dy := ep.y - oy
		if dy > r or dy < -r:
			continue
		if dx * dx + dy * dy > r_sq:
			continue
		var enemy := enemies[i]
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
		if not is_instance_valid(hb) or hb.is_player:
			continue
		hb.receive_hit(dmg, 0.0, Vector2.ZERO, self)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			var is_dead := false
			if enemy is EnemyBase:
				var eb_hc := (enemy as EnemyBase).health_component
				is_dead = eb_hc != null and eb_hc.is_dead
			else:
				var hc: Variant = enemy.get("health_component")
				is_dead = is_instance_valid(hc) and bool(hc.get("is_dead"))
			if not is_dead:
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

## gym_perf_zone.gd
## Protein-Shaker Aftermath — Performance Buff Zone
## 8s duration, 140px radius, +40% speed for ALL bodies (player + enemies)
class_name GymPerfZone
extends Area2D

const ZONE_DURATION: float = 8.0
const ZONE_RADIUS: float = 140.0
const SPEED_BUFF: float = 0.40
const _ZONE_TEX := preload("res://assets/sfx/hz_portal.png")

var _lifetime: float = 0.0
var _redraw_accum: float = 0.0
var _scan_accum: float = 0.0
var _buffed_bodies: Array[Node] = []
var _zone_sprite: Sprite2D = null
const _BUFF_RADIUS_SQ: float = (ZONE_RADIUS + 14.0) * (ZONE_RADIUS + 14.0)


func _ready() -> void:
	collision_layer = 0
	collision_mask = 6  ## Metadata preserved (IMP-002); flat EnemyQueryCache scan replaces Physics2D
	monitoring = false
	monitorable = false
	# Boden-Zone: absolut unter allen y-sortierten Entities, ueber Floor-Tiles.
	z_as_relative = false
	z_index = -4093
	_zone_sprite = Sprite2D.new()
	_zone_sprite.texture = _ZONE_TEX
	_zone_sprite.z_index = -1
	_zone_sprite.scale = Vector2.ONE * (ZONE_RADIUS * 2.0 / 237.0)
	add_child(_zone_sprite)


func _exit_tree() -> void:
	for body in _buffed_bodies:
		if is_instance_valid(body):
			_apply_buff(body, false)
	_buffed_bodies.clear()


func _process(delta: float) -> void:
	_lifetime += delta
	if CoopManager.should_simulate():
		_scan_accum += delta
		if _scan_accum >= 0.15:
			_scan_accum = 0.0
			_sync_buffs_flat()
	# SWARM-PERF-03: Redraw auf 20Hz gedrosselt statt pro Frame (Vorbild: aoe_zone_base).
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		queue_redraw()
		var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
		var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
		if _zone_sprite and is_instance_valid(_zone_sprite):
			_zone_sprite.modulate.a = lerpf(0.85, 0.1, clampf(_lifetime / ZONE_DURATION, 0.0, 1.0)) * vfx_scale
			if not reduced_motion:
				_zone_sprite.rotation = fmod(_zone_sprite.rotation + 0.05 * 0.6, TAU)
	if _lifetime >= ZONE_DURATION:
		_expire()


func _sync_buffs_flat() -> void:
	var my_pos := global_position
	var i := _buffed_bodies.size() - 1
	while i >= 0:
		var b := _buffed_bodies[i]
		if not is_instance_valid(b) or not (b is Node2D) or b.is_queued_for_deletion() \
				or my_pos.distance_squared_to((b as Node2D).global_position) > _BUFF_RADIUS_SQ:
			_on_body_exited(b)
		i -= 1
	for lp: Node2D in EnemyBase.get_live_players():
		if my_pos.distance_squared_to(lp.global_position) <= _BUFF_RADIUS_SQ:
			_on_body_entered(lp)
	if EnemyQueryCache:
		var positions := EnemyQueryCache.get_enemy_positions()
		var enemies := EnemyQueryCache._cache_2d
		var n := mini(enemies.size(), positions.size())
		var ox := my_pos.x
		var oy := my_pos.y
		var r := ZONE_RADIUS + 14.0
		for j in n:
			if j >= enemies.size():
				break
			var ep := positions[j]
			var dx := ep.x - ox
			if dx > r or dx < -r: continue
			var dy := ep.y - oy
			if dy > r or dy < -r: continue
			if dx * dx + dy * dy <= _BUFF_RADIUS_SQ:
				_on_body_entered(enemies[j])


func _draw() -> void:
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var alpha := clampf(1.0 - (_lifetime / ZONE_DURATION), 0.05, 0.55) * vfx_scale
	var pulse := 0.92 if reduced_motion else (0.85 + sin(_lifetime * 4.0) * 0.15)
	draw_circle(Vector2.ZERO, ZONE_RADIUS * pulse, Color(1.0, 0.6, 0.1, alpha * 0.35))
	draw_arc(Vector2.ZERO, ZONE_RADIUS, 0.0, TAU, 48, Color(1.0, 0.75, 0.2, alpha * 0.7), 2.0)


func _on_body_entered(body: Node) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or body in _buffed_bodies:
		return
	if body.is_in_group("player"):
		if not EnemyBase.is_live_player(body):
			return
	elif not body.is_in_group("enemy"):
		return
	_buffed_bodies.append(body)
	_apply_buff(body, true)


func _on_body_exited(body: Node) -> void:
	## Guard: _expire() entfernt Buffs bereits und leert das Array —
	## die beim queue_free nachfeuernden body_exited dürfen nicht doppelt entfernen.
	if body not in _buffed_bodies:
		return
	_buffed_bodies.erase(body)
	_apply_buff(body, false)


func _apply_buff(body: Node, add: bool) -> void:
	if not is_instance_valid(body):
		return
	## Player — multiplikativ auf stats.move_speed (stacking-sicher)
	if body.is_in_group("player"):
		var st: CharacterStats = body.get("stats") as CharacterStats
		if st:
			st.move_speed *= (1.0 + SPEED_BUFF) if add else 1.0 / (1.0 + SPEED_BUFF)
		return
	## Enemies (EnemyBase)
	if body.has_method("get") and body.get("move_speed_multiplier") != null:
		body.move_speed_multiplier += SPEED_BUFF if add else -SPEED_BUFF


func _expire() -> void:
	for body in _buffed_bodies:
		if is_instance_valid(body):
			_apply_buff(body, false)
	_buffed_bodies.clear()
	queue_free()

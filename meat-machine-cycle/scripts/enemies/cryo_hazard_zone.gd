## cryo_hazard_zone.gd — Eisiger Bodenschaden für das Kühlaggregat.
## Spawnt als Area2D auf dem Boden. Schadet dem Spieler per DPS, verlangsamt ihn leicht.
## Verlässt sich auf body_shape_entered des Player CharacterBody2D (layer 2).
class_name CryoHazardZone
extends Area2D

const SLOW_MULTIPLIER: float = 0.65
## SWARM-UX-08: Schaden im 0.5s-Tick statt pro Frame — Per-Frame-take_damage würde
## sonst Dauer-Shake/Hitstop triggern (analog pl_toner_puddle.TICK_INTERVAL).
const TICK_INTERVAL: float = 0.5
const _ZONE_TEX := preload("res://assets/sfx/hz_cryo.png")

var _dps: float = 0.0
var _radius: float = 60.0
var _lifetime: float = 3.5
var _elapsed: float = 0.0
var _tick: float = 0.0
var _redraw_accum: float = 0.0
var _scan_accum: float = 0.0
var _radius_sq: float = 5476.0
var _players_inside: Array[Node] = []
var _zone_sprite: Sprite2D = null


func setup(p_dps: float, p_radius: float, p_lifetime: float) -> void:
	_dps = p_dps
	_radius = p_radius
	_radius_sq = (_radius + 14.0) * (_radius + 14.0)
	_lifetime = maxf(0.05, p_lifetime)
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	# Boden-Zone: absolut unter allen y-sortierten Entities, ueber Floor-Tiles.
	z_as_relative = false
	z_index = -4093
	_zone_sprite = Sprite2D.new()
	_zone_sprite.texture = _ZONE_TEX
	_zone_sprite.z_index = -1
	_zone_sprite.scale = Vector2.ONE * (_radius * 2.0 / 251.0)
	add_child(_zone_sprite)


func _exit_tree() -> void:
	_restore_all_players()


func _process(delta: float) -> void:
	_elapsed += delta
	var safe_life := maxf(0.05, _lifetime)
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		queue_redraw()
	if _zone_sprite and is_instance_valid(_zone_sprite):
		_zone_sprite.modulate.a = lerpf(0.8, 0.0, clampf(_elapsed / safe_life, 0.0, 1.0)) * vfx_scale
		if not reduced_motion:
			_zone_sprite.rotation = fmod(_zone_sprite.rotation + delta * 0.4, TAU)
	if CoopManager.should_simulate():
		_scan_accum += delta
		if _scan_accum >= 0.1:
			_scan_accum = 0.0
			var live := EnemyBase.get_live_players()
			var my_pos := global_position
			var si := _players_inside.size() - 1
			while si >= 0:
				var sp := _players_inside[si]
				if not is_instance_valid(sp) or not EnemyBase.is_live_player(sp) or not (sp is Node2D) \
						or my_pos.distance_squared_to((sp as Node2D).global_position) > _radius_sq:
					_on_body_exited(sp as Node2D)
				si -= 1
			for lp: Node2D in live:
				if my_pos.distance_squared_to(lp.global_position) <= _radius_sq:
					_on_body_entered(lp)
		if not _players_inside.is_empty():
			_tick += delta
			if _tick >= TICK_INTERVAL:
				_tick = 0.0
				var idx := _players_inside.size() - 1
				while idx >= 0:
					var p := _players_inside[idx]
					if not is_instance_valid(p):
						_players_inside.remove_at(idx)
					elif EnemyBase.is_live_player(p) and p.has_method("take_damage"):
						## SWARM-BUG-04: is_dot=true — Tick erzeugt keine I-Frames/Hurt-State.
						p.take_damage(_dps * TICK_INTERVAL, self, true)
					idx -= 1
	if _elapsed >= safe_life:
		_restore_all_players()
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body) or body in _players_inside:
		return
	_players_inside.append(body)
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= SLOW_MULTIPLIER


func _on_body_exited(body: Node2D) -> void:
	if body not in _players_inside:
		return
	_players_inside.erase(body)
	if is_instance_valid(body):
		var st: CharacterStats = body.get("stats") as CharacterStats
		if st:
			st.move_speed /= SLOW_MULTIPLIER


func _restore_all_players() -> void:
	for p in _players_inside:
		if is_instance_valid(p):
			var st: CharacterStats = p.get("stats") as CharacterStats
			if st:
				st.move_speed /= SLOW_MULTIPLIER
	_players_inside.clear()


func _draw() -> void:
	var t := clampf(_elapsed / maxf(0.05, _lifetime), 0.0, 1.0)
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var alpha := lerpf(0.7, 0.1, t) * vfx_scale
	var pulse := 0.5 if reduced_motion else absf(sin(_elapsed * 3.5))
	draw_circle(Vector2.ZERO, _radius, Color(0.25, 0.55, 1.0, alpha * 0.22))
	draw_circle(Vector2.ZERO, _radius * 0.55, Color(0.4, 0.75, 1.0, alpha * lerpf(0.10, 0.22, pulse)))
	for i in 4:
		var offs := lerpf(-3.0, 3.0, float(i) / 3.0)
		var ring_a := alpha * (0.6 - absf(offs) * 0.08) * lerpf(0.5, 1.0, pulse)
		draw_arc(Vector2.ZERO, _radius + offs, 0.0, TAU, 48, Color(0.5, 0.85, 1.0, maxf(0.0, ring_a)), 2.0)

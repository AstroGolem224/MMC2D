## ScreenShakeSystem — Autoload. Camera-Shake + Hit-Freeze.
## register_camera(cam) aufrufen wenn Spieler/Kamera initialisiert wird.
## shake(trauma) und hit_freeze(ms) koennen direkt aufgerufen werden.
extends Node

const TRAUMA_DECAY: float = 1.6
const MAX_OFFSET: float = 14.0
const MAX_ROT: float = 0.04

var _trauma: float = 0.0
var _camera: Camera2D = null
var _rng := RandomNumberGenerator.new()
var _shake_phase: float = 0.0
var _shake_seed_x: float = 0.0
var _shake_seed_y: float = 1.7
var _shake_seed_r: float = 3.1
var _camera_dirty: bool = false

var _last_ms: int = 0
var _freeze_end_ms: int = 0
var _death_slow_end_ms: int = 0
var _owned_time_scale: bool = false
var _previous_time_scale: float = 1.0
var _applied_time_scale: float = 1.0
var _scripted_shake_end_ms: int = 0
var _scripted_trauma_decay: float = TRAUMA_DECAY
const _ZOOM_KICK_COOLDOWN_MS: int = 80
const _PLAYER_HIT_PUSH_RADIUS: float = 110.0
const _PLAYER_HIT_PUSH_FORCE: float = 140.0
var _zoom_kick_active: bool = false
var _zoom_kick_base: Vector2 = Vector2.ONE
var _zoom_kick_amount: float = 0.0
var _zoom_kick_end_ms: int = 0
var _zoom_kick_duration_ms: int = 90
var _last_zoom_kick_ms: int = -1000


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_last_ms = Time.get_ticks_msec()
	set_process(false)
	if EventBus:
		EventBus.player_damaged.connect(_on_player_damaged)
		EventBus.enemy_killed.connect(_on_enemy_killed)
		EventBus.boss_died.connect(_on_boss_died)
		EventBus.player_died.connect(_on_player_died_slow)
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)


func _exit_tree() -> void:
	if _owned_time_scale:
		Engine.time_scale = _previous_time_scale
		_owned_time_scale = false
	_restore_camera_zoom()
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)
	if not EventBus:
		return
	if EventBus.player_damaged.is_connected(_on_player_damaged):
		EventBus.player_damaged.disconnect(_on_player_damaged)
	if EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)
	if EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	if EventBus.player_died.is_connected(_on_player_died_slow):
		EventBus.player_died.disconnect(_on_player_died_slow)


func _restore_camera_zoom() -> void:
	if _zoom_kick_active and is_instance_valid(_camera):
		_camera.zoom = _zoom_kick_base
	_zoom_kick_active = false
	_zoom_kick_amount = 0.0
	_zoom_kick_end_ms = 0


func _on_reduced_motion_changed(enabled: bool) -> void:
	if not enabled:
		return
	_trauma = 0.0
	_scripted_shake_end_ms = 0
	_freeze_end_ms = 0
	_death_slow_end_ms = 0
	if _owned_time_scale:
		Engine.time_scale = _previous_time_scale
		_owned_time_scale = false
	_restore_camera_zoom()
	if is_instance_valid(_camera):
		_camera.offset = Vector2.ZERO
		_camera.rotation = 0.0
	_camera_dirty = false
	set_process(false)


func _wake_process() -> void:
	if not is_processing():
		_last_ms = Time.get_ticks_msec()
		set_process(true)


func register_camera(cam: Camera2D) -> void:
	_restore_camera_zoom()
	_camera = cam
	_camera_dirty = false


func shake(trauma: float) -> void:
	if not is_finite(trauma) or trauma <= 0.0:
		return
	if SettingsManager and (not SettingsManager.get_screen_shake() or SettingsManager.get_reduced_motion()):
		return
	if not is_finite(_trauma):
		_trauma = 0.0
	if _trauma <= 0.001:
		# Fresh random phase seeds per impact burst for varied organic shake direction.
		_shake_seed_x = _rng.randf_range(0.0, TAU)
		_shake_seed_y = _rng.randf_range(0.0, TAU)
		_shake_seed_r = _rng.randf_range(0.0, TAU)
	_trauma = minf(_trauma + trauma, 1.0)
	_wake_process()


func shake_pixels(amplitude_px: float, duration: float) -> void:
	if not is_finite(amplitude_px) or amplitude_px <= 0.0:
		return
	if not is_finite(duration):
		return
	if SettingsManager and (not SettingsManager.get_screen_shake() or SettingsManager.get_reduced_motion()):
		return
	if not is_finite(_trauma):
		_trauma = 0.0
	var trauma := sqrt(clampf(amplitude_px / MAX_OFFSET, 0.0, 1.0))
	if trauma <= 0.0:
		return
	if _trauma <= 0.001:
		_shake_seed_x = _rng.randf_range(0.0, TAU)
		_shake_seed_y = _rng.randf_range(0.0, TAU)
		_shake_seed_r = _rng.randf_range(0.0, TAU)
	_trauma = maxf(_trauma, trauma)
	if duration > 0.0:
		_scripted_shake_end_ms = Time.get_ticks_msec() + int(duration * 1000.0)
		_scripted_trauma_decay = maxf(0.01, trauma / duration)
	_wake_process()


## Brief, cooldown-gated Camera2D zoom-in pulse used as a zero-slowdown replacement for
## global hit-stop. Never mutates Engine.time_scale and cleanly restores _zoom_kick_base.
func zoom_kick(amount: float = 0.02, duration_ms: int = 90) -> void:
	if not is_finite(amount) or amount <= 0.0 or duration_ms <= 0:
		return
	if SettingsManager and (not SettingsManager.get_screen_shake() or SettingsManager.get_reduced_motion()):
		return
	if not is_instance_valid(_camera):
		return
	var clamped := clampf(amount, 0.0, 0.06)
	var now := Time.get_ticks_msec()
	if _zoom_kick_active and clamped <= _zoom_kick_amount and (now - _last_zoom_kick_ms) < _ZOOM_KICK_COOLDOWN_MS:
		return
	if not _zoom_kick_active and (now - _last_zoom_kick_ms) < _ZOOM_KICK_COOLDOWN_MS:
		return
	if not _zoom_kick_active:
		var cur_zoom := _camera.zoom
		if not is_finite(cur_zoom.x) or not is_finite(cur_zoom.y) or cur_zoom.x <= 0.01 or cur_zoom.y <= 0.01:
			return
		_zoom_kick_base = cur_zoom
	_zoom_kick_active = true
	_zoom_kick_amount = maxf(_zoom_kick_amount, clamped)
	_zoom_kick_duration_ms = maxi(1, duration_ms)
	_zoom_kick_end_ms = maxi(_zoom_kick_end_ms, now + _zoom_kick_duration_ms)
	_last_zoom_kick_ms = now
	_camera.zoom = _zoom_kick_base * (1.0 + _zoom_kick_amount)
	_wake_process()


## Never set Engine.time_scale = 0.0: in Godot 4.8, mid-tick time_scale = 0.0 feeds
## delta = 0.0 into CharacterBody2D.move_and_slide(), dividing into real_velocity = NaN
## which propagates into global_position = (NaN, NaN) and permanently corrupts DynamicBVH
## (breaking MagnetArea + all pickup overlaps for the rest of the biome). 0.02 is visually
## identical over 50ms (< 0.1px motion) while keeping physics delta strictly positive.
const MIN_FREEZE_TIME_SCALE: float = 0.02
const DEATH_SLOW_TIME_SCALE: float = 0.12


func hit_freeze(duration_ms: int = 80) -> void:
	if duration_ms <= 0:
		return
	# GD-REV P1.3 / ADR-3: Reduced Motion blockiert den Time-Scale-Sprung.
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	var now := Time.get_ticks_msec()
	if _death_slow_end_ms > now:
		return
	_freeze_end_ms = maxi(_freeze_end_ms, now + duration_ms)
	if not _owned_time_scale:
		_previous_time_scale = maxf(Engine.time_scale, MIN_FREEZE_TIME_SCALE)
	_owned_time_scale = true
	_applied_time_scale = maxf(MIN_FREEZE_TIME_SCALE, minf(_previous_time_scale, 0.05))
	Engine.time_scale = _applied_time_scale
	_wake_process()


func freeze_frame(duration_ms: int = 50) -> void:
	if duration_ms <= 0:
		return
	# GD-REV P1.3 / ADR-3: Reduced Motion blockiert den Freeze-Frame.
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	var now := Time.get_ticks_msec()
	if _death_slow_end_ms > now:
		return
	_freeze_end_ms = maxi(_freeze_end_ms, now + duration_ms)
	if not _owned_time_scale:
		_previous_time_scale = maxf(Engine.time_scale, MIN_FREEZE_TIME_SCALE)
	_owned_time_scale = true
	_applied_time_scale = minf(_previous_time_scale, MIN_FREEZE_TIME_SCALE)
	Engine.time_scale = _applied_time_scale
	_wake_process()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	var real_dt := clampf((now - _last_ms) * 0.001, 0.0, 0.1)
	_last_ms = now

	if _owned_time_scale:
		if now >= _freeze_end_ms and now >= _death_slow_end_ms:
			if is_equal_approx(Engine.time_scale, _applied_time_scale):
				Engine.time_scale = _previous_time_scale
			_owned_time_scale = false
		elif now >= _freeze_end_ms and now < _death_slow_end_ms:
			var target_slow := maxf(MIN_FREEZE_TIME_SCALE, minf(_previous_time_scale, DEATH_SLOW_TIME_SCALE))
			if is_equal_approx(Engine.time_scale, _applied_time_scale) and not is_equal_approx(_applied_time_scale, target_slow):
				_applied_time_scale = target_slow
				Engine.time_scale = _applied_time_scale

	if not is_finite(_trauma):
		_trauma = 0.0
	if _trauma > 0.0:
		var decay := _scripted_trauma_decay if now <= _scripted_shake_end_ms else TRAUMA_DECAY
		if not is_finite(decay) or decay <= 0.0:
			decay = TRAUMA_DECAY
		_trauma = maxf(0.0, _trauma - decay * real_dt)
		_shake_phase = fmod(_shake_phase + real_dt, 62.831853)

	if is_instance_valid(_camera):
		if _zoom_kick_active:
			if now >= _zoom_kick_end_ms:
				_restore_camera_zoom()
			else:
				var rem := clampf(float(_zoom_kick_end_ms - now) / float(maxi(1, _zoom_kick_duration_ms)), 0.0, 1.0)
				_camera.zoom = _zoom_kick_base * (1.0 + _zoom_kick_amount * (rem * rem))
		if _trauma <= 0.0:
			if _camera_dirty:
				_camera.offset = Vector2.ZERO
				_camera.rotation = 0.0
				_camera_dirty = false
		else:
			# FPS-independent smooth multi-frequency harmonic shake (punchy at 60, 144, and 240 FPS).
			var s := _trauma * _trauma
			var p := _shake_phase
			var ox := (sin(p * 47.0 + _shake_seed_x) * 0.65 + sin(p * 83.0 + _shake_seed_x * 1.7) * 0.35) * MAX_OFFSET * s
			var oy := (sin(p * 53.0 + _shake_seed_y) * 0.65 + cos(p * 91.0 + _shake_seed_y * 1.3) * 0.35) * MAX_OFFSET * s
			var rot := (sin(p * 41.0 + _shake_seed_r) * 0.70 + cos(p * 73.0 + _shake_seed_r) * 0.30) * MAX_ROT * s
			_camera.offset = Vector2(ox, oy)
			_camera.rotation = rot
			_camera_dirty = true
	else:
		_camera = null
		_camera_dirty = false
		_zoom_kick_active = false
		_zoom_kick_amount = 0.0
		_zoom_kick_end_ms = 0

	if _trauma <= 0.0 and not _owned_time_scale and not _camera_dirty and not _zoom_kick_active:
		set_process(false)


## SWARM-UX-08: Feedback skaliert mit Schadenshöhe. DoT-Kleinsttreffer (<10)
## bekommen nur einen Mini-Shake — schwere Treffer (>=10) liefern Zoom-Kick,
## roten Screen-Pulse und einen minimalen radialen Rückstoß ohne globalen Hitstop.
func _on_player_damaged(amount: float, _source: Node) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	var ep: Node2D = null
	if EventBus and is_instance_valid(EventBus.active_event_player) and EventBus.active_event_player is Node2D:
		ep = EventBus.active_event_player as Node2D
	if CoopManager and CoopManager.is_coop() and ep != null:
		if ep.has_method("_is_my_coop_player") and not ep._is_my_coop_player():
			return
	shake(clampf(amount / 25.0, 0.1, 0.45))
	if amount >= 10.0:
		zoom_kick(clampf(amount / 1000.0, 0.015, 0.035), 100)
		var flash_host: Node = ep if ep != null else self
		if ScreenFX:
			ScreenFX.flash(flash_host, Color(1.0, 0.12, 0.12, clampf(amount / 140.0, 0.10, 0.22)), 0.12)
		var p_node: Node2D = ep if ep != null else (PlayerQueryCache.get_local_player() if PlayerQueryCache else null)
		if is_instance_valid(p_node) and EnemyQueryCache:
			var px := p_node.global_position.x
			var py := p_node.global_position.y
			var r_sq := _PLAYER_HIT_PUSH_RADIUS * _PLAYER_HIT_PUSH_RADIUS
			var enemies := EnemyQueryCache.get_enemy_nodes_2d()
			var positions := EnemyQueryCache.get_enemy_positions()
			var n := mini(enemies.size(), positions.size())
			for i in n:
				var epos := positions[i]
				var dx := epos.x - px
				if dx > _PLAYER_HIT_PUSH_RADIUS or dx < -_PLAYER_HIT_PUSH_RADIUS:
					continue
				var dy := epos.y - py
				if dy > _PLAYER_HIT_PUSH_RADIUS or dy < -_PLAYER_HIT_PUSH_RADIUS:
					continue
				var d_sq := dx * dx + dy * dy
				if d_sq > r_sq:
					continue
				var e := enemies[i]
				if not is_instance_valid(e) or e.is_queued_for_deletion() or e.is_in_group("boss"):
					continue
				if e.has_method("apply_impact_punch"):
					var push_dir := Vector2(dx, dy) if d_sq > 0.0001 else Vector2.RIGHT
					e.call("apply_impact_punch", 45, push_dir, _PLAYER_HIT_PUSH_FORCE, false)


const KILL_SHAKE_COOLDOWN_MS: int = 45
const KILL_SHAKE_TRAUMA_CAP: float = 0.28
var _last_kill_shake_ms: int = -1000


func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	var now := Time.get_ticks_msec()
	if now - _last_kill_shake_ms < KILL_SHAKE_COOLDOWN_MS:
		return
	if _trauma >= KILL_SHAKE_TRAUMA_CAP:
		return
	_last_kill_shake_ms = now
	shake(minf(0.07, KILL_SHAKE_TRAUMA_CAP - _trauma))


func _on_boss_died() -> void:
	shake(0.85)
	zoom_kick(0.045, 160)
	if ScreenFX:
		ScreenFX.flash(self, Color(1.0, 0.95, 0.85, 0.35), 0.22)


func _on_player_died_slow() -> void:
	shake(0.7)
	# GD-REV P1.3 / ADR-3: Reduced Motion blockiert die Death-Slow-Mo (Tod bleibt via HUD klar).
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	_death_slow_end_ms = Time.get_ticks_msec() + 1200
	if not _owned_time_scale:
		_previous_time_scale = maxf(Engine.time_scale, MIN_FREEZE_TIME_SCALE)
	_owned_time_scale = true
	_applied_time_scale = maxf(MIN_FREEZE_TIME_SCALE, minf(_previous_time_scale, DEATH_SLOW_TIME_SCALE))
	Engine.time_scale = _applied_time_scale
	_wake_process()

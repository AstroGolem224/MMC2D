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

	if _trauma <= 0.0 and not _owned_time_scale and not _camera_dirty:
		set_process(false)


## SWARM-UX-08: Feedback skaliert mit Schadenshöhe. DoT-Kleinsttreffer (<10)
## bekommen nur einen Mini-Shake und keinen Hitstop — sonst stottert das Spiel
## chronisch, solange der Spieler in einer tickenden Schadenszone steht.
func _on_player_damaged(amount: float, _source: Node) -> void:
	if not is_finite(amount) or amount <= 0.0:
		return
	if CoopManager and CoopManager.is_coop() and EventBus and is_instance_valid(EventBus.active_event_player):
		var ep := EventBus.active_event_player
		if ep.has_method("_is_my_coop_player") and not ep._is_my_coop_player():
			return
	shake(clampf(amount / 25.0, 0.1, 0.45))
	if amount >= 10.0:
		hit_freeze(clampi(int(amount * 2.0), 40, 110))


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
	hit_freeze(160)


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

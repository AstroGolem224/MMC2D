class_name BurnFlames
extends Node2D
## Loopende Brand-Flammen für brennende Gegner (BURNING-Status).
## Prozedural gezeichnet (kein Texture-Asset). Wird vom StatusEffectComponent als
## Kind des Gegners gespawnt und beim Ablauf des Brands wieder freigegeben.
## Quality-gated + global gecappt — bei vielen brennenden Gegnern bleibt es billig.

const _PARTICLE_COUNT: int = 6
const _LIFE_MIN: float = 0.35
const _LIFE_MAX: float = 0.6
const _RISE: float = 34.0          ## px pro Sekunde Aufstieg
const _MAX_ACTIVE: int = 24        ## globaler Cap (wie Projektil-VFX)
const _REDRAW_INTERVAL: float = 1.0 / 30.0
const _SEGS: int = 8

static var _active_count: int = 0
static var _flame_ring: PackedVector2Array = PackedVector2Array()

var _spread: float = 14.0
var _fx: PackedFloat32Array = PackedFloat32Array()
var _fbase_r: PackedFloat32Array = PackedFloat32Array()
var _flife: PackedFloat32Array = PackedFloat32Array()
var _fage: PackedFloat32Array = PackedFloat32Array()
var _fwob: PackedFloat32Array = PackedFloat32Array()
var _vfx_alpha: float = 1.0
var _counted: bool = false
var _redraw_accum: float = 0.0

## Pre-allocated particle data (rendered in a single draw call by BurnFlamesOverlay).


## Liefert false, wenn VFX deaktiviert oder Cap erreicht — Aufrufer spawnt dann nichts.
static func can_spawn() -> bool:
	if SettingsManager and SettingsManager.vfx_disabled():
		return false
	return _active_count < _MAX_ACTIVE


static func _ensure_ring() -> void:
	if not _flame_ring.is_empty():
		return
	_flame_ring.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		var ux := cos(a)
		var uy := sin(a)
		# Elongate upper half slightly into a natural flame tip.
		if uy < 0.0:
			uy *= 1.45
		_flame_ring[i] = Vector2(ux, uy)


func setup(p_spread: float = 14.0) -> void:
	_ensure_ring()
	_spread = maxf(6.0, p_spread)
	_vfx_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	if SettingsManager and not SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") and not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	z_as_relative = true
	z_index = 1                      ## knapp über dem Gegner-Sprite
	if not _counted:
		_active_count += 1
		_counted = true
	_fx.resize(_PARTICLE_COUNT)
	_fbase_r.resize(_PARTICLE_COUNT)
	_flife.resize(_PARTICLE_COUNT)
	_fage.resize(_PARTICLE_COUNT)
	_fwob.resize(_PARTICLE_COUNT)
	for i in _PARTICLE_COUNT:
		_reset_flame(i, randf_range(0.0, _LIFE_MAX))
	BurnFlamesOverlay.register_emitter(self)


func _reset_flame(i: int, start_age: float = 0.0) -> void:
	_fx[i] = randf_range(-_spread, _spread)
	_fbase_r[i] = randf_range(_spread * 0.35, _spread * 0.6)
	_flife[i] = randf_range(_LIFE_MIN, _LIFE_MAX)
	_fage[i] = start_age
	_fwob[i] = randf_range(0.0, TAU)


func _on_vfx_alpha_changed(v: float) -> void:
	_vfx_alpha = v


func _on_reduced_motion_changed(_enabled: bool) -> void:
	pass


func _release_active_slot() -> void:
	BurnFlamesOverlay.unregister_emitter(self)
	if _counted:
		_active_count = maxi(0, _active_count - 1)
		_counted = false
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)
	if SettingsManager and SettingsManager.has_signal(&"reduced_motion_changed") and SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
		SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)


func _exit_tree() -> void:
	_release_active_slot()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_active_slot()


func _process(delta: float) -> void:
	if _vfx_alpha <= 0.01:
		return
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	for i in _PARTICLE_COUNT:
		var age := _fage[i] + delta
		if age >= _flife[i]:
			_reset_flame(i, 0.0)
		else:
			_fage[i] = age
	_redraw_accum += delta
	if _redraw_accum >= _REDRAW_INTERVAL:
		_redraw_accum = 0.0

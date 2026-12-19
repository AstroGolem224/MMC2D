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

## Pre-allocated single-draw-call buffers (6 flames * 3 layers * (8+1) verts = 162 verts).
var _pts: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _idx: PackedInt32Array = PackedInt32Array()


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
	var max_layers := _PARTICLE_COUNT * 3
	_pts.resize(max_layers * (_SEGS + 1))
	_cols.resize(max_layers * (_SEGS + 1))
	_idx.resize(max_layers * _SEGS * 3)
	for i in _PARTICLE_COUNT:
		_reset_flame(i, randf_range(0.0, _LIFE_MAX))
	queue_redraw()


func _reset_flame(i: int, start_age: float = 0.0) -> void:
	_fx[i] = randf_range(-_spread, _spread)
	_fbase_r[i] = randf_range(_spread * 0.35, _spread * 0.6)
	_flife[i] = randf_range(_LIFE_MIN, _LIFE_MAX)
	_fage[i] = start_age
	_fwob[i] = randf_range(0.0, TAU)


func _on_vfx_alpha_changed(v: float) -> void:
	_vfx_alpha = v
	queue_redraw()


func _on_reduced_motion_changed(_enabled: bool) -> void:
	queue_redraw()


func _release_active_slot() -> void:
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
		queue_redraw()


func _push_layer(vbase: int, ibase: int, cx: float, cy: float, r: float, col: Color) -> void:
	_pts[vbase] = Vector2(cx, cy)
	_cols[vbase] = col
	for s in _SEGS:
		var u := _flame_ring[s]
		_pts[vbase + 1 + s] = Vector2(cx + u.x * r, cy + u.y * r)
		_cols[vbase + 1 + s] = col
	var ii := ibase
	for s in _SEGS:
		_idx[ii] = vbase
		_idx[ii + 1] = vbase + 1 + s
		_idx[ii + 2] = vbase + 1 + ((s + 1) % _SEGS)
		ii += 3


func _draw() -> void:
	if _vfx_alpha <= 0.01:
		return
	var vc := 0
	var ic := 0
	for i in _PARTICLE_COUNT:
		var t := _fage[i] / _flife[i]
		var r := _fbase_r[i] * (1.0 - t * 0.7)
		var a := (1.0 - t) * 0.85 * _vfx_alpha
		if a <= 0.01 or r <= 0.5:
			continue
		var cx := _fx[i] + sin(_fwob[i] + t * 8.0) * 3.0
		var cy := -t * _RISE
		# Außen rot, Mitte orange, Kern gelb-weiß — in EINEM Draw-Call gebatcht.
		_push_layer(vc, ic, cx, cy, r, Color(0.95, 0.25, 0.05, a * 0.5))
		vc += _SEGS + 1
		ic += _SEGS * 3
		_push_layer(vc, ic, cx, cy + r * 0.08, r * 0.65, Color(1.0, 0.55, 0.12, a * 0.75))
		vc += _SEGS + 1
		ic += _SEGS * 3
		_push_layer(vc, ic, cx, cy + r * 0.14, r * 0.32, Color(1.0, 0.9, 0.5, a))
		vc += _SEGS + 1
		ic += _SEGS * 3
	if ic > 0:
		if ic == _idx.size() and vc == _pts.size():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _idx, _pts, _cols)
		else:
			RenderingServer.canvas_item_add_triangle_array(
				get_canvas_item(),
				_idx.slice(0, ic),
				_pts.slice(0, vc),
				_cols.slice(0, vc)
			)

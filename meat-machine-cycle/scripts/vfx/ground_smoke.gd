class_name GroundSmoke
extends Node2D
## Boden-Rauch-VFX fuer AoE-Zonen und Treffer-Effekte.
## Prozedural gezeichnet (kein Nebel.png mehr). Weiche Kreise mit Drift.

const _PARTICLE_COUNT: int = 5
const _FADE_IN: float = 0.25
const _FADE_OUT: float = 0.6
const _REDRAW_INTERVAL: float = 1.0 / 30.0
const _SEGS: int = 12
const _MAX_ACTIVE: int = 20

static var _unit_ring: PackedVector2Array = PackedVector2Array()
static var _active_count: int = 0

var _duration: float = 3.0
var _radius: float = 80.0
var _elapsed: float = 0.0
var _vfx_alpha: float = 1.0
var _redraw_accum: float = 0.0
var _counted_active: bool = false

var _p_pos: PackedVector2Array = PackedVector2Array()
var _p_drift: PackedVector2Array = PackedVector2Array()
var _p_rad: PackedFloat32Array = PackedFloat32Array()
var _p_delay: PackedFloat32Array = PackedFloat32Array()
var _p_peak_a: PackedFloat32Array = PackedFloat32Array()
var _p_phase: PackedFloat32Array = PackedFloat32Array()
var _p_alpha: PackedFloat32Array = PackedFloat32Array()
var _p_scale: PackedFloat32Array = PackedFloat32Array()

var _pts: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _idx: PackedInt32Array = PackedInt32Array()


static func _ensure_ring() -> void:
	if not _unit_ring.is_empty():
		return
	_unit_ring.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		_unit_ring[i] = Vector2(cos(a), sin(a))


static func can_spawn() -> bool:
	if SettingsManager and SettingsManager.vfx_disabled():
		return false
	return _active_count < _MAX_ACTIVE


func setup(p_radius: float, p_duration: float = 3.0) -> void:
	# LOWEND-05: Rein kosmetischer Boden-Rauch — bei vfx_alpha~0 oder Cap gar nicht aufbauen.
	if not can_spawn():
		set_process(false)
		queue_free()
		return
	if not _counted_active:
		_counted_active = true
		_active_count += 1
	_ensure_ring()
	_radius = p_radius
	_duration = maxf(0.1, p_duration)
	_vfx_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	if SettingsManager and not SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)
	# Boden-Effekt: absolut unter allen y-sortierten Entities (Gegner/Player
	# laufen -4095..4096), aber ueber Floor-Tiles (-4096) und AoE-Zonen (-4095).
	z_as_relative = false
	z_index = -4093

	_p_pos.resize(_PARTICLE_COUNT)
	_p_drift.resize(_PARTICLE_COUNT)
	_p_rad.resize(_PARTICLE_COUNT)
	_p_delay.resize(_PARTICLE_COUNT)
	_p_peak_a.resize(_PARTICLE_COUNT)
	_p_phase.resize(_PARTICLE_COUNT)
	_p_alpha.resize(_PARTICLE_COUNT)
	_p_scale.resize(_PARTICLE_COUNT)

	var max_layers := _PARTICLE_COUNT * 3
	_pts.resize(max_layers * (_SEGS + 1))
	_cols.resize(max_layers * (_SEGS + 1))
	_idx.resize(max_layers * _SEGS * 3)

	for i in _PARTICLE_COUNT:
		var angle := TAU * float(i) / float(_PARTICLE_COUNT) + randf_range(-0.3, 0.3)
		var dist := p_radius * randf_range(0.1, 0.4)
		_p_pos[i] = Vector2(cos(angle), sin(angle)) * dist
		_p_drift[i] = Vector2(randf_range(-1.0, 1.0), randf_range(-1.5, -0.5)) * 14.0
		_p_rad[i] = p_radius * randf_range(0.4, 0.8)
		_p_delay[i] = float(i) * 0.06
		_p_peak_a[i] = randf_range(0.22, 0.34)
		_p_phase[i] = randf_range(0.0, TAU)
		_p_alpha[i] = 0.0
		_p_scale[i] = 0.0
	queue_redraw()


func _on_vfx_alpha_changed(v: float) -> void:
	_vfx_alpha = v
	queue_redraw()


func _release_active_slot() -> void:
	if _counted_active:
		_counted_active = false
		_active_count = maxi(0, _active_count - 1)
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


## STAB-101: SettingsManager (Autoload) ueberlebt dieses VFX — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	_release_active_slot()


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_release_active_slot()


func _process(delta: float) -> void:
	if _p_delay.size() < _PARTICLE_COUNT:
		set_process(false)
		return
	_elapsed += delta
	if _elapsed >= _duration + 0.05:
		set_process(false)
		queue_free()
		return
	for i in _PARTICLE_COUNT:
		var t := _elapsed - _p_delay[i]
		if t < 0.0:
			continue
		var total := maxf(0.1, _duration - _p_delay[i])
		var fade_out_start := maxf(_FADE_IN, total - _FADE_OUT)
		# Smooth organic breathing alpha (fixes per-frame randf_range flicker).
		var breath := 0.88 + 0.12 * sin(t * 2.8 + _p_phase[i])
		var peak := _p_peak_a[i] * breath * _vfx_alpha

		if t < _FADE_IN:
			var f := t / _FADE_IN
			_p_alpha[i] = f * peak
			_p_scale[i] = f
		elif t < fade_out_start:
			_p_alpha[i] = peak
			var mid_span := maxf(0.05, fade_out_start - _FADE_IN)
			_p_scale[i] = lerpf(1.0, 1.25, (t - _FADE_IN) / mid_span)
		else:
			var f := clampf(1.0 - (t - fade_out_start) / _FADE_OUT, 0.0, 1.0)
			_p_alpha[i] = f * peak
			_p_scale[i] = lerpf(1.25, 1.4, 1.0 - f)

		var drift_progress := clampf(t / total, 0.0, 1.0)
		_p_pos[i] = _p_pos[i] + _p_drift[i] * delta * drift_progress

	if _vfx_alpha <= 0.01:
		return
	_redraw_accum += delta
	if _redraw_accum >= _REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _push_disc(vbase: int, ibase: int, pos: Vector2, r: float, col: Color) -> void:
	_pts[vbase] = pos
	_cols[vbase] = col
	var cx := pos.x
	var cy := pos.y
	for s in _SEGS:
		var u := _unit_ring[s]
		_pts[vbase + 1 + s] = Vector2(cx + u.x * r, cy + u.y * r)
		_cols[vbase + 1 + s] = col
	var ii := ibase
	for s in _SEGS:
		_idx[ii] = vbase
		_idx[ii + 1] = vbase + 1 + s
		_idx[ii + 2] = vbase + 1 + ((s + 1) % _SEGS)
		ii += 3


func _draw() -> void:
	if _vfx_alpha <= 0.01 or _p_alpha.size() < _PARTICLE_COUNT:
		return
	var vc := 0
	var ic := 0
	for i in _PARTICLE_COUNT:
		var a := _p_alpha[i]
		if a <= 0.01:
			continue
		var r := _p_rad[i] * _p_scale[i]
		if r <= 0.5:
			continue
		var pos := _p_pos[i]
		_push_disc(vc, ic, pos, r, Color(0.18, 0.22, 0.15, a * 0.5))
		vc += _SEGS + 1
		ic += _SEGS * 3
		_push_disc(vc, ic, pos, r * 0.7, Color(0.22, 0.28, 0.18, a * 0.7))
		vc += _SEGS + 1
		ic += _SEGS * 3
		_push_disc(vc, ic, pos, r * 0.4, Color(0.25, 0.32, 0.2, a * 0.9))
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

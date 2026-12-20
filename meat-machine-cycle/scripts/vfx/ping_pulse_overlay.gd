class_name PingPulseOverlay
extends Node2D
## Single-draw-call batched renderer for active PingProjectile sonar rings and heads (z=4094).
## Replaces 2 draw calls per flying PingProjectile (~100 draws at high multishot) with one mesh.

const _SEGS: int = 16
const _MAX_PULSE_RADIUS: float = 12.0
const _CYAN := Color(0.1, 0.9, 1.0, 1.0)
const _REDRAW_INTERVAL: float = 1.0 / 60.0

static var active: PingPulseOverlay = null
static var _ring_cos := PackedFloat32Array()
static var _ring_sin := PackedFloat32Array()

var _projs: Array[Node2D] = []
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0
var _accum: float = 0.0


static func _ensure_ring() -> void:
	if not _ring_cos.is_empty():
		return
	_ring_cos.resize(_SEGS)
	_ring_sin.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		_ring_cos[i] = cos(a)
		_ring_sin[i] = sin(a)


func _ready() -> void:
	name = "PingPulseOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = 4094
	active = self
	_ensure_ring()
	set_process(false)


func _exit_tree() -> void:
	_projs.clear()
	if active == self:
		active = null


static func clear_all() -> void:
	if is_instance_valid(active):
		active._projs.clear()
		active.set_process(false)
		active.queue_redraw()


static func ensure_for(proj: Node2D) -> PingPulseOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(proj) or not proj.is_inside_tree():
		return null
	var tree := proj.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = proj.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("PingPulseOverlay") as PingPulseOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := PingPulseOverlay.new()
	host.add_child(ov)
	return ov


static func register_proj(proj: Node2D) -> void:
	var ov := ensure_for(proj)
	if ov == null:
		return
	if not ov._projs.has(proj):
		ov._projs.append(proj)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_proj(proj: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._projs.find(proj)
	if idx >= 0:
		var last := active._projs.size() - 1
		if idx != last:
			active._projs[idx] = active._projs[last]
		active._projs.pop_back()
		active.queue_redraw()
		if active._projs.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _projs.is_empty():
		queue_redraw()
		set_process(false)
		return
	_accum += delta
	if _accum >= _REDRAW_INTERVAL:
		_accum = 0.0
		queue_redraw()


func _ensure_cap(need_v: int, need_i: int) -> void:
	if need_v > _vcap:
		_vcap = maxi(_vcap * 2, maxi(1024, need_v))
		_pts.resize(_vcap)
		_cols.resize(_vcap)
	if need_i > _icap:
		_icap = maxi(_icap * 2, maxi(2048, need_i))
		_idx.resize(_icap)


func _draw() -> void:
	var n := _projs.size()
	if n == 0:
		return
	# Per projectile: 1 ring (32 verts, 96 idx) + 1 head quad (4 verts, 6 idx)
	_ensure_cap(n * 36, n * 102)
	var vfx_alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var vb := 0
	var ib := 0
	var i := n - 1
	while i >= 0:
		var p := _projs[i]
		if not is_instance_valid(p) or not p.is_inside_tree() or not p.visible:
			var last := _projs.size() - 1
			if i != last:
				_projs[i] = _projs[last]
			_projs.pop_back()
			i -= 1
			continue
		var pos := p.global_position
		var cx := pos.x
		var cy := pos.y
		var r := float(p.get("_pulse_radius"))
		var alpha := (1.0 - (r / _MAX_PULSE_RADIUS)) * 0.9 * vfx_alpha
		if alpha > 0.01 and r > 0.5:
			var r_in := maxf(0.0, r - 0.75)
			var r_out := r + 0.75
			var rcol := Color(0.1, 0.9, 1.0, alpha)
			for s in _SEGS:
				var ux := _ring_cos[s]
				var uy := _ring_sin[s]
				_pts[vb + s * 2] = Vector2(cx + ux * r_in, cy + uy * r_in)
				_pts[vb + s * 2 + 1] = Vector2(cx + ux * r_out, cy + uy * r_out)
				_cols[vb + s * 2] = rcol
				_cols[vb + s * 2 + 1] = rcol
			var ii := ib
			for s in _SEGS:
				var nxt := (s + 1) % _SEGS
				var i0 := vb + s * 2
				var o0 := i0 + 1
				var i1 := vb + nxt * 2
				var o1 := i1 + 1
				_idx[ii] = i0; _idx[ii + 1] = o0; _idx[ii + 2] = o1
				_idx[ii + 3] = i0; _idx[ii + 4] = o1; _idx[ii + 5] = i1
				ii += 6
			vb += _SEGS * 2
			ib += _SEGS * 6
		var hcol := Color(_CYAN.r, _CYAN.g, _CYAN.b, vfx_alpha)
		_pts[vb] = Vector2(cx - 2.5, cy - 2.5)
		_pts[vb + 1] = Vector2(cx + 2.5, cy - 2.5)
		_pts[vb + 2] = Vector2(cx + 2.5, cy + 2.5)
		_pts[vb + 3] = Vector2(cx - 2.5, cy + 2.5)
		_cols[vb] = hcol; _cols[vb + 1] = hcol; _cols[vb + 2] = hcol; _cols[vb + 3] = hcol
		_idx[ib] = vb; _idx[ib + 1] = vb + 1; _idx[ib + 2] = vb + 2
		_idx[ib + 3] = vb; _idx[ib + 4] = vb + 2; _idx[ib + 5] = vb + 3
		vb += 4
		ib += 6
		i -= 1
	if ib > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_idx.slice(0, ib),
			_pts.slice(0, vb),
			_cols.slice(0, vb),
		)

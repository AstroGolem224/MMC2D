class_name PagerBeepOverlay
extends Node2D
## Single-draw-call batched renderer for landed PagerBombeProjectile beacons (z=4093).
## Replaces 4 separate CanvasItem draw calls per landed pager (~120 draws at high multishot)
## with one flat triangle mesh. Uses wrap_map_container and reads global_position directly.

const _SEGS: int = 16
const _REDRAW_INTERVAL: float = 0.05

static var active: PagerBeepOverlay = null
static var _ring_cos := PackedFloat32Array()
static var _ring_sin := PackedFloat32Array()

var _pagers: Array[Node2D] = []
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
	name = "PagerBeepOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = 4093
	active = self
	_ensure_ring()
	set_process(false)


func _exit_tree() -> void:
	_pagers.clear()
	if active == self:
		active = null


static func clear_all() -> void:
	if is_instance_valid(active):
		active._pagers.clear()
		active.set_process(false)
		active.queue_redraw()


static func ensure_for(pager: Node2D) -> PagerBeepOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(pager) or not pager.is_inside_tree():
		return null
	var tree := pager.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = pager.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("PagerBeepOverlay") as PagerBeepOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := PagerBeepOverlay.new()
	host.add_child(ov)
	return ov


static func register_pager(pager: Node2D) -> void:
	var ov := ensure_for(pager)
	if ov == null:
		return
	if not ov._pagers.has(pager):
		ov._pagers.append(pager)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_pager(pager: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._pagers.find(pager)
	if idx >= 0:
		var last := active._pagers.size() - 1
		if idx != last:
			active._pagers[idx] = active._pagers[last]
		active._pagers.pop_back()
		active.queue_redraw()
		if active._pagers.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _pagers.is_empty():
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


func _push_rect(vb: int, ib: int, cx: float, cy: float, hw: float, hh: float, col: Color) -> void:
	_pts[vb] = Vector2(cx - hw, cy - hh)
	_pts[vb + 1] = Vector2(cx + hw, cy - hh)
	_pts[vb + 2] = Vector2(cx + hw, cy + hh)
	_pts[vb + 3] = Vector2(cx - hw, cy + hh)
	_cols[vb] = col
	_cols[vb + 1] = col
	_cols[vb + 2] = col
	_cols[vb + 3] = col
	_idx[ib] = vb
	_idx[ib + 1] = vb + 1
	_idx[ib + 2] = vb + 2
	_idx[ib + 3] = vb
	_idx[ib + 4] = vb + 2
	_idx[ib + 5] = vb + 3


func _push_ring(vb: int, ib: int, cx: float, cy: float, r_in: float, r_out: float, col: Color) -> void:
	for s in _SEGS:
		var ux := _ring_cos[s]
		var uy := _ring_sin[s]
		_pts[vb + s * 2] = Vector2(cx + ux * r_in, cy + uy * r_in)
		_pts[vb + s * 2 + 1] = Vector2(cx + ux * r_out, cy + uy * r_out)
		_cols[vb + s * 2] = col
		_cols[vb + s * 2 + 1] = col
	var ii := ib
	for s in _SEGS:
		var nxt := (s + 1) % _SEGS
		var i0 := vb + s * 2
		var o0 := i0 + 1
		var i1 := vb + nxt * 2
		var o1 := i1 + 1
		_idx[ii] = i0
		_idx[ii + 1] = o0
		_idx[ii + 2] = o1
		_idx[ii + 3] = i0
		_idx[ii + 4] = o1
		_idx[ii + 5] = i1
		ii += 6


func _draw() -> void:
	var n := _pagers.size()
	if n == 0:
		return
	# Per pager: 2 rings (16*2=32 verts, 16*6=96 idx each) + 3 rects (4 verts, 6 idx each)
	_ensure_cap(n * 76, n * 210)
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	var vfx_alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var vb := 0
	var ib := 0
	var i := n - 1
	while i >= 0:
		var p := _pagers[i]
		if not is_instance_valid(p) or not p.is_inside_tree():
			var last := _pagers.size() - 1
			if i != last:
				_pagers[i] = _pagers[last]
			_pagers.pop_back()
			i -= 1
			continue
		var pos := p.global_position
		var cx := pos.x
		var cy := pos.y
		var beep_t := float(p.get("_beep_timer"))
		var pulse := 0.75 if reduced else (absf(sin(beep_t * TAU * 0.9)) * 0.5 + 0.5)
		_push_ring(vb, ib, cx, cy, 13.0, 19.0, Color(0.2, 0.7, 1.0, (0.12 + 0.10 * pulse) * vfx_alpha))
		vb += _SEGS * 2; ib += _SEGS * 6
		_push_ring(vb, ib, cx, cy, 22.5, 25.5, Color(0.2, 0.7, 1.0, (0.06 + 0.06 * pulse) * vfx_alpha))
		vb += _SEGS * 2; ib += _SEGS * 6
		_push_rect(vb, ib, cx, cy, 7.0, 4.0, Color(0.25, 0.28, 0.32, 0.85 * vfx_alpha))
		vb += 4; ib += 6
		_push_rect(vb, ib, cx - 1.5, cy, 2.5, 2.0, Color(0.3, 0.75, 1.0, (0.4 + 0.3 * pulse) * vfx_alpha))
		vb += 4; ib += 6
		if reduced or pulse > 0.5:
			_push_rect(vb, ib, cx + 5.0, cy - 2.5, 1.5, 1.5, Color(0.4, 0.9, 1.0, pulse * vfx_alpha))
			vb += 4; ib += 6
		i -= 1
	if ib > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_idx.slice(0, ib),
			_pts.slice(0, vb),
			_cols.slice(0, vb),
		)

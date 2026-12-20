class_name BurnFlamesOverlay
extends Node2D
## Single-draw-call batched renderer for all active BurnFlames emitters (z=4092).
## Eliminates up to 24 separate draw calls and prevents Y-sort atlas batching breaks.

const _SEGS: int = 8
const _PARTICLE_COUNT: int = 6
const _RISE: float = 34.0
const _REDRAW_INTERVAL: float = 1.0 / 30.0

static var active: BurnFlamesOverlay = null
static var _flame_ring := PackedVector2Array()

var _emitters: Array[Node2D] = []
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0
var _accum: float = 0.0


static func _ensure_ring() -> void:
	if not _flame_ring.is_empty():
		return
	_flame_ring.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		var ux := cos(a)
		var uy := sin(a)
		if uy < 0.0:
			uy *= 1.45
		_flame_ring[i] = Vector2(ux, uy)


func _ready() -> void:
	name = "BurnFlamesOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = 4088
	active = self
	_ensure_ring()
	set_process(false)


func _exit_tree() -> void:
	_emitters.clear()
	if active == self:
		active = null


static func clear_all() -> void:
	if is_instance_valid(active):
		active._emitters.clear()
		active.set_process(false)
		active.queue_redraw()


static func ensure_for(emitter: Node2D) -> BurnFlamesOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(emitter) or not emitter.is_inside_tree():
		return null
	var tree := emitter.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = emitter.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("BurnFlamesOverlay") as BurnFlamesOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := BurnFlamesOverlay.new()
	host.add_child(ov)
	return ov


static func register_emitter(emitter: Node2D) -> void:
	var ov := ensure_for(emitter)
	if ov == null:
		return
	if not ov._emitters.has(emitter):
		ov._emitters.append(emitter)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_emitter(emitter: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._emitters.find(emitter)
	if idx >= 0:
		var last := active._emitters.size() - 1
		if idx != last:
			active._emitters[idx] = active._emitters[last]
		active._emitters.pop_back()
		active.queue_redraw()
		if active._emitters.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _emitters.is_empty():
		queue_redraw()
		set_process(false)
		return
	_accum += delta
	if _accum >= _REDRAW_INTERVAL:
		_accum = 0.0
		queue_redraw()


func _ensure_cap(need_v: int, need_i: int) -> void:
	if need_v > _vcap:
		_vcap = maxi(_vcap * 2, maxi(2048, need_v))
		_pts.resize(_vcap)
		_cols.resize(_vcap)
	if need_i > _icap:
		_icap = maxi(_icap * 2, maxi(4096, need_i))
		_idx.resize(_icap)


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
	var n := _emitters.size()
	if n == 0:
		return
	# Per emitter: 6 particles * 3 layers * (9 verts, 24 idx)
	_ensure_cap(n * _PARTICLE_COUNT * 3 * (_SEGS + 1), n * _PARTICLE_COUNT * 3 * _SEGS * 3)
	var vc := 0
	var ic := 0
	var i := n - 1
	while i >= 0:
		var e := _emitters[i]
		if not is_instance_valid(e) or not e.is_inside_tree():
			var last := _emitters.size() - 1
			if i != last:
				_emitters[i] = _emitters[last]
			_emitters.pop_back()
			i -= 1
			continue
		var vfx_alpha := float(e.get("_vfx_alpha"))
		if vfx_alpha > 0.01:
			var gpos := e.global_position
			var fx: PackedFloat32Array = e.get("_fx")
			var fbase_r: PackedFloat32Array = e.get("_fbase_r")
			var flife: PackedFloat32Array = e.get("_flife")
			var fage: PackedFloat32Array = e.get("_fage")
			var fwob: PackedFloat32Array = e.get("_fwob")
			var pcnt := mini(_PARTICLE_COUNT, fx.size())
			for j in pcnt:
				var life := flife[j]
				if life <= 0.0:
					continue
				var t := fage[j] / life
				var r := fbase_r[j] * (1.0 - t * 0.7)
				var a := (1.0 - t) * 0.85 * vfx_alpha
				if a <= 0.01 or r <= 0.5:
					continue
				var cx := gpos.x + fx[j] + sin(fwob[j] + t * 8.0) * 3.0
				var cy := gpos.y - t * _RISE
				_push_layer(vc, ic, cx, cy, r, Color(0.95, 0.25, 0.05, a * 0.5))
				vc += _SEGS + 1; ic += _SEGS * 3
				_push_layer(vc, ic, cx, cy + r * 0.08, r * 0.65, Color(1.0, 0.55, 0.12, a * 0.75))
				vc += _SEGS + 1; ic += _SEGS * 3
				_push_layer(vc, ic, cx, cy + r * 0.14, r * 0.32, Color(1.0, 0.9, 0.5, a))
				vc += _SEGS + 1; ic += _SEGS * 3
		i -= 1
	if ic > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_idx.slice(0, ic),
			_pts.slice(0, vc),
			_cols.slice(0, vc),
		)

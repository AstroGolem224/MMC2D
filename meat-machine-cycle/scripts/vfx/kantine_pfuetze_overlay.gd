class_name KantinePfuetzeOverlay
extends Node2D
## Single-draw-call batched renderer for all active KantinePfuetze puddles (z=-4095).
## Eliminates up to 24 separate draw_circle draw calls in main_kantine.

const _SEGS: int = 24
const _REDRAW_INTERVAL: float = 0.05

static var active: KantinePfuetzeOverlay = null
static var _unit_ring := PackedVector2Array()

var _puddles: Array[Node2D] = []
var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0
var _accum: float = 0.0


static func _ensure_ring() -> void:
	if not _unit_ring.is_empty():
		return
	_unit_ring.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		_unit_ring[i] = Vector2(cos(a), sin(a))


func _ready() -> void:
	name = "KantinePfuetzeOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = -4095
	active = self
	_ensure_ring()
	set_process(false)


func _exit_tree() -> void:
	_puddles.clear()
	if active == self:
		active = null


static func clear_all() -> void:
	if is_instance_valid(active):
		active._puddles.clear()
		active.set_process(false)
		active.queue_redraw()


static func ensure_for(puddle: Node2D) -> KantinePfuetzeOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(puddle) or not puddle.is_inside_tree():
		return null
	var tree := puddle.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = puddle.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("KantinePfuetzeOverlay") as KantinePfuetzeOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := KantinePfuetzeOverlay.new()
	host.add_child(ov)
	return ov


static func register_puddle(puddle: Node2D) -> void:
	var ov := ensure_for(puddle)
	if ov == null:
		return
	if not ov._puddles.has(puddle):
		ov._puddles.append(puddle)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_puddle(puddle: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._puddles.find(puddle)
	if idx >= 0:
		var last := active._puddles.size() - 1
		if idx != last:
			active._puddles[idx] = active._puddles[last]
		active._puddles.pop_back()
		active.queue_redraw()
		if active._puddles.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _puddles.is_empty():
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
	var n := _puddles.size()
	if n == 0:
		return
	_ensure_cap(n * (_SEGS + 1), n * _SEGS * 3)
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var vc := 0
	var ic := 0
	var i := n - 1
	while i >= 0:
		var p := _puddles[i]
		if not is_instance_valid(p) or not p.is_inside_tree() or p.is_queued_for_deletion():
			var last := _puddles.size() - 1
			if i != last:
				_puddles[i] = _puddles[last]
			_puddles.pop_back()
			i -= 1
			continue
		var kp := p as KantinePfuetze
		if kp != null and kp.visible:
			var gpos := kp.global_position
			var dur := maxf(0.05, kp.duration)
			var a := kp.tint.a * clampf(1.0 - (kp._lifetime / dur) * 0.55, 0.08, 1.0) * vfx_scale
			if a > 0.005:
				var col := Color(kp.tint.r, kp.tint.g, kp.tint.b, a)
				var r := kp.pfuetze_radius
				var vbase := vc
				_pts[vbase] = gpos
				_cols[vbase] = col
				for s in _SEGS:
					var u := _unit_ring[s]
					_pts[vbase + 1 + s] = Vector2(gpos.x + u.x * r, gpos.y + u.y * r)
					_cols[vbase + 1 + s] = col
				var ii := ic
				for s in _SEGS:
					_idx[ii] = vbase
					_idx[ii + 1] = vbase + 1 + s
					_idx[ii + 2] = vbase + 1 + ((s + 1) % _SEGS)
					ii += 3
				vc += _SEGS + 1
				ic += _SEGS * 3
		i -= 1
	if ic > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_idx.slice(0, ic),
			_pts.slice(0, vc),
			_cols.slice(0, vc),
		)

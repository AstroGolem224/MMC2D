class_name GroundSmokeOverlay
extends Node2D
## Batched single-draw-call renderer for all active GroundSmoke puffs (z=-4093).
## Mirrors BiohazardRingOverlay to eliminate up to 20 separate draw calls per frame.

const _SEGS: int = 12
const _REDRAW_INTERVAL: float = 1.0 / 30.0
const _CULL_MARGIN: float = 140.0

static var active: GroundSmokeOverlay = null
static var _unit_ring: PackedVector2Array = PackedVector2Array()

var _smokes: Array[Node2D] = []
var _pts: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _idx: PackedInt32Array = PackedInt32Array()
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
	name = "GroundSmokeOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = -4093
	active = self
	_ensure_ring()
	set_process(false)


func _exit_tree() -> void:
	_smokes.clear()
	if active == self:
		active = null


static func ensure_for(smoke: Node2D) -> GroundSmokeOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(smoke) or not smoke.is_inside_tree():
		return null
	var tree := smoke.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = smoke.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("GroundSmokeOverlay") as GroundSmokeOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := GroundSmokeOverlay.new()
	host.add_child(ov)
	return ov


static func register_smoke(smoke: Node2D) -> void:
	var ov := ensure_for(smoke)
	if ov == null:
		return
	if not ov._smokes.has(smoke):
		ov._smokes.append(smoke)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_smoke(smoke: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._smokes.find(smoke)
	if idx >= 0:
		var last := active._smokes.size() - 1
		if idx != last:
			active._smokes[idx] = active._smokes[last]
		active._smokes.pop_back()
		active.queue_redraw()
		if active._smokes.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _smokes.is_empty():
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


func _push_disc(vbase: int, ibase: int, cx: float, cy: float, r: float, col: Color) -> void:
	_pts[vbase] = Vector2(cx, cy)
	_cols[vbase] = col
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
	var count := _smokes.size()
	if count == 0:
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	_ensure_ring()

	var has_cull := false
	var min_x := -INF
	var max_x := INF
	var min_y := -INF
	var max_y := INF
	var vp := get_viewport()
	if vp != null:
		var cam := vp.get_camera_2d()
		if cam != null:
			var vp_sz := vp.get_visible_rect().size
			var hw := (vp_sz.x * 0.5) / maxf(0.1, cam.zoom.x) + _CULL_MARGIN
			var hh := (vp_sz.y * 0.5) / maxf(0.1, cam.zoom.y) + _CULL_MARGIN
			var c := cam.get_screen_center_position()
			min_x = c.x - hw
			max_x = c.x + hw
			min_y = c.y - hh
			max_y = c.y + hh
			has_cull = true

	var max_layers := count * GroundSmoke._PARTICLE_COUNT * 3
	_ensure_cap(max_layers * (_SEGS + 1), max_layers * _SEGS * 3)
	var vc := 0
	var ic := 0
	var write_i := 0
	const STEP_V := _SEGS + 1
	const STEP_I := _SEGS * 3

	for read_i in count:
		var raw: Variant = _smokes[read_i]
		if not is_instance_valid(raw) or not (raw is GroundSmoke):
			continue
		var gs := raw as GroundSmoke
		if not gs.is_inside_tree() or not gs.visible or gs._vfx_alpha <= 0.01:
			continue
		_smokes[write_i] = gs
		write_i += 1
		var origin := gs.global_position
		if not is_finite(origin.x) or not is_finite(origin.y):
			continue
		if has_cull and (origin.x < min_x or origin.x > max_x or origin.y < min_y or origin.y > max_y):
			continue
		var p_count := gs._p_alpha.size()
		for i in p_count:
			var a := gs._p_alpha[i]
			if a <= 0.01:
				continue
			var r := gs._p_rad[i] * gs._p_scale[i]
			if r <= 0.5:
				continue
			var p := gs._p_pos[i]
			var cx := origin.x + p.x
			var cy := origin.y + p.y
			_push_disc(vc, ic, cx, cy, r, Color(0.18, 0.22, 0.15, a * 0.5))
			vc += STEP_V
			ic += STEP_I
			_push_disc(vc, ic, cx, cy, r * 0.7, Color(0.22, 0.28, 0.18, a * 0.7))
			vc += STEP_V
			ic += STEP_I
			_push_disc(vc, ic, cx, cy, r * 0.4, Color(0.25, 0.32, 0.2, a * 0.9))
			vc += STEP_V
			ic += STEP_I

	if write_i < count:
		_smokes.resize(write_i)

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

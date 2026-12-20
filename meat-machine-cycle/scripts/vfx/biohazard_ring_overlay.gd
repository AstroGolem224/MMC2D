class_name BiohazardRingOverlay
extends Node2D
## Batched single-draw-call renderer for all active BiohazardZone filled discs + rings.
## Mirrors EnemyHealthBarOverlay: eliminates per-zone _draw() / queue_redraw() batch breaks.

const _SEGS: int = 24
const _RING_THICK: float = 2.0
const _REDRAW_INTERVAL: float = 0.05
const _CULL_MARGIN: float = 96.0

static var active: BiohazardRingOverlay = null
static var _unit_cos: PackedFloat32Array = PackedFloat32Array()
static var _unit_sin: PackedFloat32Array = PackedFloat32Array()

var _zones: Array[Node2D] = []
var _pts: PackedVector2Array = PackedVector2Array()
var _cols: PackedColorArray = PackedColorArray()
var _idx: PackedInt32Array = PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0
var _accum: float = 0.0


static func _ensure_trig() -> void:
	if not _unit_cos.is_empty():
		return
	_unit_cos.resize(_SEGS)
	_unit_sin.resize(_SEGS)
	var step := TAU / float(_SEGS)
	for i in _SEGS:
		var a := float(i) * step
		_unit_cos[i] = cos(a)
		_unit_sin[i] = sin(a)


func _ready() -> void:
	name = "BiohazardRingOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = -4095
	active = self
	_ensure_trig()
	set_process(false)


func _exit_tree() -> void:
	_zones.clear()
	if active == self:
		active = null


static func ensure_for(zone: Node2D) -> BiohazardRingOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(zone) or not zone.is_inside_tree():
		return null
	var tree := zone.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = zone.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("BiohazardRingOverlay") as BiohazardRingOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := BiohazardRingOverlay.new()
	host.add_child(ov)
	return ov


static func register_zone(zone: Node2D) -> void:
	var ov := ensure_for(zone)
	if ov == null:
		return
	if not ov._zones.has(zone):
		ov._zones.append(zone)
		ov.queue_redraw()
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_zone(zone: Node2D) -> void:
	if not is_instance_valid(active):
		return
	var idx := active._zones.find(zone)
	if idx >= 0:
		var last := active._zones.size() - 1
		if idx != last:
			active._zones[idx] = active._zones[last]
		active._zones.pop_back()
		active.queue_redraw()
		if active._zones.is_empty():
			active.set_process(false)


func _process(delta: float) -> void:
	if _zones.is_empty():
		queue_redraw()
		set_process(false)
		return
	_accum += delta
	if _accum >= _REDRAW_INTERVAL:
		_accum = 0.0
		queue_redraw()


func _ensure_cap(need_v: int, need_i: int) -> void:
	if need_v > _vcap:
		_vcap = maxi(_vcap * 2, maxi(512, need_v))
		_pts.resize(_vcap)
		_cols.resize(_vcap)
	if need_i > _icap:
		_icap = maxi(_icap * 2, maxi(1024, need_i))
		_idx.resize(_icap)


func _draw() -> void:
	var count := _zones.size()
	if count == 0:
		return
	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	if vfx_scale <= 0.001:
		return
	_ensure_trig()
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()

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

	# Per zone: filled disc (_SEGS+1 verts, _SEGS*3 idx) + ring quad strip (_SEGS*2 verts, _SEGS*6 idx)
	_ensure_cap(count * (_SEGS * 3 + 1), count * (_SEGS * 9))
	var vc := 0
	var ic := 0
	var write_i := 0
	var lifetime := BiohazardZone.LIFETIME

	for read_i in count:
		var raw: Variant = _zones[read_i]
		if not is_instance_valid(raw) or not (raw is BiohazardZone):
			continue
		var z := raw as BiohazardZone
		if not z.is_inside_tree() or not z.visible:
			continue
		_zones[write_i] = z
		write_i += 1
		var p := z.global_position
		var r := z._visual_radius
		if not is_finite(p.x) or not is_finite(p.y) or r <= 1.0:
			continue
		if has_cull and (p.x + r < min_x or p.x - r > max_x or p.y + r < min_y or p.y - r > max_y):
			continue
		var t := clampf(z._elapsed / lifetime, 0.0, 1.0)
		var fade := 1.0 if t < 0.65 else clampf((1.0 - t) / 0.35, 0.0, 1.0)
		var pulse := 0.92 if reduced else (0.85 + 0.15 * sin(z._elapsed * 6.5))
		var fill_col := Color(0.28, 0.95, 0.14, 0.16 * fade * pulse * vfx_scale)
		var ring_col := Color(0.55, 1.0, 0.22, 0.68 * fade * pulse * vfx_scale)

		# Disc fan
		var center_v := vc
		_pts[vc] = p
		_cols[vc] = fill_col
		vc += 1
		for s in _SEGS:
			_pts[vc] = Vector2(p.x + _unit_cos[s] * r, p.y + _unit_sin[s] * r)
			_cols[vc] = fill_col
			vc += 1
		for s in _SEGS:
			_idx[ic] = center_v
			_idx[ic + 1] = center_v + 1 + s
			_idx[ic + 2] = center_v + 1 + ((s + 1) % _SEGS)
			ic += 3

		# Ring strip
		var r_in := maxf(0.5, r - _RING_THICK * 0.5)
		var r_out := r + _RING_THICK * 0.5
		var ring_v := vc
		for s in _SEGS:
			var cx := _unit_cos[s]
			var sy := _unit_sin[s]
			_pts[vc] = Vector2(p.x + cx * r_in, p.y + sy * r_in)
			_cols[vc] = ring_col
			_pts[vc + 1] = Vector2(p.x + cx * r_out, p.y + sy * r_out)
			_cols[vc + 1] = ring_col
			vc += 2
		for s in _SEGS:
			var n := (s + 1) % _SEGS
			var i0 := ring_v + s * 2
			var i1 := ring_v + s * 2 + 1
			var i2 := ring_v + n * 2
			var i3 := ring_v + n * 2 + 1
			_idx[ic] = i0
			_idx[ic + 1] = i1
			_idx[ic + 2] = i3
			_idx[ic + 3] = i0
			_idx[ic + 4] = i3
			_idx[ic + 5] = i2
			ic += 6

	if write_i < count:
		_zones.resize(write_i)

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

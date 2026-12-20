class_name EnemyHealthBarOverlay
extends Node2D
## Centralized single-draw-call renderer for all damaged enemy health bars.
## Replaces 2 per-enemy ColorRect children (~200-400 batch-breaking draw calls & nodes)
## with ONE frustum-culled RenderingServer.canvas_item_add_triangle_array() call.

const BG_COLOR := Color(0.15, 0.15, 0.15, 0.8)
const CULL_MARGIN: float = 48.0

static var active: EnemyHealthBarOverlay = null

var _tracked: Array = []
var _tri_pts: PackedVector2Array = PackedVector2Array()
var _tri_cols: PackedColorArray = PackedColorArray()
var _tri_idx: PackedInt32Array = PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0


func _ready() -> void:
	name = "EnemyHealthBarOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = 4096
	active = self
	set_process(false)


func _exit_tree() -> void:
	_tracked.clear()
	if active == self:
		active = null


static func ensure_for(enemy: EnemyBase) -> EnemyHealthBarOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(enemy) or not enemy.is_inside_tree():
		return null
	var tree := enemy.get_tree()
	if tree == null:
		return null
	var host: Node = tree.current_scene
	if not is_instance_valid(host):
		host = enemy.get_parent()
	if not is_instance_valid(host):
		return null
	var existing := host.get_node_or_null("EnemyHealthBarOverlay") as EnemyHealthBarOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var overlay := EnemyHealthBarOverlay.new()
	host.add_child(overlay)
	return overlay


static func register_enemy(enemy: EnemyBase) -> void:
	var ov := ensure_for(enemy)
	if ov == null:
		return
	if enemy._hp_bar_registered:
		return
	enemy._hp_bar_registered = true
	ov._tracked.append(enemy)
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_enemy(enemy: EnemyBase) -> void:
	if not enemy._hp_bar_registered:
		return
	enemy._hp_bar_registered = false
	if not is_instance_valid(active):
		return
	var idx := active._tracked.find(enemy)
	if idx >= 0:
		var last := active._tracked.size() - 1
		if idx != last:
			active._tracked[idx] = active._tracked[last]
		active._tracked.pop_back()
		if active._tracked.is_empty():
			active.queue_redraw()
			active.set_process(false)


const _REDRAW_INTERVAL: float = 1.0 / 120.0
var _redraw_accum: float = 0.0


func _process(delta: float) -> void:
	if _tracked.is_empty():
		queue_redraw()
		set_process(false)
		return
	_redraw_accum += delta
	if _redraw_accum >= _REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _ensure_cap(need_v: int, need_i: int) -> void:
	if need_v > _vcap:
		_vcap = maxi(_vcap * 2, maxi(256, need_v))
		_tri_pts.resize(_vcap)
		_tri_cols.resize(_vcap)
	if need_i > _icap:
		_icap = maxi(_icap * 2, maxi(384, need_i))
		_tri_idx.resize(_icap)


func _draw() -> void:
	var count := _tracked.size()
	if count == 0:
		return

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
			var hw := (vp_sz.x * 0.5) / maxf(0.1, cam.zoom.x) + CULL_MARGIN
			var hh := (vp_sz.y * 0.5) / maxf(0.1, cam.zoom.y) + CULL_MARGIN
			var c := cam.get_screen_center_position()
			min_x = c.x - hw
			max_x = c.x + hw
			min_y = c.y - hh
			max_y = c.y + hh
			has_cull = true

	_ensure_cap(count * 8, count * 12)
	var vc := 0
	var ic := 0
	var write_i := 0
	var bar_w_base := EnemyBase.HP_BAR_WIDTH
	var bar_h_base := EnemyBase.HP_BAR_HEIGHT
	var bar_off_y := EnemyBase.HP_BAR_OFFSET_Y

	for read_i in count:
		var raw: Variant = _tracked[read_i]
		if not is_instance_valid(raw) or not (raw is EnemyBase):
			continue
		var e := raw as EnemyBase
		if not e.is_inside_tree():
			continue
		_tracked[write_i] = e
		write_i += 1
		if not e._hp_bar_visible or not e.visible:
			continue
		var pos := e.global_position
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		if has_cull and (pos.x < min_x or pos.x > max_x or pos.y < min_y or pos.y > max_y):
			continue
		var sx := absf(e.scale.x)
		var sy := absf(e.scale.y)
		var w := bar_w_base * sx
		var h := bar_h_base * sy
		var x0 := pos.x - w * 0.5
		var y0 := pos.y + bar_off_y * sy
		var x1 := x0 + w
		var y1 := y0 + h

		# Background quad
		_tri_pts[vc] = Vector2(x0, y0)
		_tri_pts[vc + 1] = Vector2(x1, y0)
		_tri_pts[vc + 2] = Vector2(x1, y1)
		_tri_pts[vc + 3] = Vector2(x0, y1)
		_tri_cols[vc] = BG_COLOR
		_tri_cols[vc + 1] = BG_COLOR
		_tri_cols[vc + 2] = BG_COLOR
		_tri_cols[vc + 3] = BG_COLOR
		_tri_idx[ic] = vc
		_tri_idx[ic + 1] = vc + 1
		_tri_idx[ic + 2] = vc + 2
		_tri_idx[ic + 3] = vc
		_tri_idx[ic + 4] = vc + 2
		_tri_idx[ic + 5] = vc + 3
		vc += 4
		ic += 6

		# Foreground fill quad
		var ratio := e._hp_bar_ratio
		if ratio > 0.001:
			var fx1 := x0 + w * ratio
			var fcol := e._hp_bar_color
			_tri_pts[vc] = Vector2(x0, y0)
			_tri_pts[vc + 1] = Vector2(fx1, y0)
			_tri_pts[vc + 2] = Vector2(fx1, y1)
			_tri_pts[vc + 3] = Vector2(x0, y1)
			_tri_cols[vc] = fcol
			_tri_cols[vc + 1] = fcol
			_tri_cols[vc + 2] = fcol
			_tri_cols[vc + 3] = fcol
			_tri_idx[ic] = vc
			_tri_idx[ic + 1] = vc + 1
			_tri_idx[ic + 2] = vc + 2
			_tri_idx[ic + 3] = vc
			_tri_idx[ic + 4] = vc + 2
			_tri_idx[ic + 5] = vc + 3
			vc += 4
			ic += 6

	if write_i < count:
		_tracked.resize(write_i)

	if ic > 0:
		if ic == _tri_idx.size() and vc == _tri_pts.size():
			RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _tri_idx, _tri_pts, _tri_cols)
		else:
			RenderingServer.canvas_item_add_triangle_array(
				get_canvas_item(),
				_tri_idx.slice(0, ic),
				_tri_pts.slice(0, vc),
				_tri_cols.slice(0, vc)
			)

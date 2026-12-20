class_name StatusIconOverlay
extends Node2D
## Centralized single-draw-call renderer for all enemy status effect indicator dots.
## Replaces 1 Node2D + 8 ColorRect children per affected enemy (~1,000+ nodes and
## 100-200+ batch-breaking draw calls) with ONE frustum-culled triangle array.

const ICON_SIZE: float = 4.0
const ICON_GAP: float = 1.0
const ICON_ROW_OFFSET_Y: float = -25.0
const CULL_MARGIN: float = 48.0

static var active: StatusIconOverlay = null

var _tracked: Array = []
var _tri_pts: PackedVector2Array = PackedVector2Array()
var _tri_cols: PackedColorArray = PackedColorArray()
var _tri_idx: PackedInt32Array = PackedInt32Array()
var _vcap: int = 0
var _icap: int = 0


func _ready() -> void:
	name = "StatusIconOverlay"
	add_to_group("wrap_map_container")
	z_as_relative = false
	z_index = 4096
	active = self
	set_process(false)


func _exit_tree() -> void:
	_tracked.clear()
	if active == self:
		active = null


static func ensure_for(enemy: EnemyBase) -> StatusIconOverlay:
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
	var existing := host.get_node_or_null("StatusIconOverlay") as StatusIconOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := StatusIconOverlay.new()
	host.add_child(ov)
	return ov


static func register_enemy(enemy: EnemyBase) -> void:
	var ov := ensure_for(enemy)
	if ov == null:
		return
	if not ov._tracked.has(enemy):
		ov._tracked.append(enemy)
	if not ov.is_processing():
		ov.set_process(true)


static func unregister_enemy(enemy: EnemyBase) -> void:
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

	var vc := 0
	var ic := 0
	var write_i := 0
	var max_icons := StatusEffectComponent.MAX_STATUS_ICONS

	for read_i in count:
		var raw: Variant = _tracked[read_i]
		if not is_instance_valid(raw) or not (raw is EnemyBase):
			continue
		var e := raw as EnemyBase
		if not e.is_inside_tree():
			continue
		var sc := e._status_component
		if not is_instance_valid(sc) or sc._icon_count <= 0:
			continue
		_tracked[write_i] = e
		write_i += 1
		if not e.visible:
			continue
		var pos := e.global_position
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		if has_cull and (pos.x < min_x or pos.x > max_x or pos.y < min_y or pos.y > max_y):
			continue
		var n := mini(sc._icon_count, max_icons)
		_ensure_cap(vc + n * 4, ic + n * 6)
		var sx := absf(e.scale.x)
		var sy := absf(e.scale.y)
		var total_w: float = (float(n) * ICON_SIZE + float(n - 1) * ICON_GAP) * sx
		var start_x: float = pos.x - total_w * 0.5
		var y0: float = pos.y + (ICON_ROW_OFFSET_Y - ICON_SIZE * 0.5) * sy
		var y1: float = y0 + ICON_SIZE * sy
		var step_x: float = (ICON_SIZE + ICON_GAP) * sx
		var icon_w: float = ICON_SIZE * sx
		for i in n:
			var col: Color = sc._icon_colors[i]
			var x0 := start_x + float(i) * step_x
			var x1 := x0 + icon_w
			_tri_pts[vc] = Vector2(x0, y0)
			_tri_pts[vc + 1] = Vector2(x1, y0)
			_tri_pts[vc + 2] = Vector2(x1, y1)
			_tri_pts[vc + 3] = Vector2(x0, y1)
			_tri_cols[vc] = col
			_tri_cols[vc + 1] = col
			_tri_cols[vc + 2] = col
			_tri_cols[vc + 3] = col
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

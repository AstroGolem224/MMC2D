## WrapMapAnimator — Batched hi-bit pixel-art baked-in animations for wrap-around maps.
## Tiled identically across all 3x3 / 3x1 wrap copies so animations stay 100% seamless.
## Optimized with pre-parsed typed buffers, camera frustum culling, and zero-alloc scratch arrays.
class_name WrapMapAnimator
extends Node2D

enum Kind {
	UNKNOWN = 0,
	CRT_TERMINAL_HYBRID,
	CRT_SMOKE_GLITCH,
	WATER_COOLER_BUBBLES,
	COPIER_SCANNER,
	COFFEE_STEAM,
	SERVER_RACK_LEDS_HYBRID,
	CRYO_TANK_HYBRID,
	FLOOR_FAN_HYBRID,
	FIBER_CHANNEL_HYBRID,
	TAPE_REELS_HYBRID,
	HALLWAY_FLUORESCENT,
	CRT_FLICKER,
	FLUORESCENT_HUM,
	FIBER_CHANNEL,
	SERVER_LEDS,
	COOLING_TANK,
	GOLD_SHIMMER,
	CRYSTAL_PULSE,
	SOUP_CAULDRON,
	CONVEYOR_BELT,
	PUDDLE_SHIMMER,
	SHREDDER_ROLLERS,
	INCINERATOR_GLOW,
	CIRCUIT_HATCH,
	EYEBALL_VAT,
	BIO_VEIN,
	INCUBATOR_PIT,
	TENTACLE_WRITHE,
	SPRINT_TRACK,
	NEON_KETTLEBELL,
	PROTEIN_TANK,
	MATRIX_STREAM,
	DATA_BRIDGE,
	CRASH_CHART,
	BEACON_404,
	GPU_FAN,
	HOLO_CUBE,
	BURN_BARREL_FIRE,
	MICROWAVE_HUM,
	HOLO_CRYSTAL_ORBIT,
	HOLO_CLOUD_LIGHTNING,
	CLOUD_STREAM_FLOOR,
	BIO_STASIS_BUBBLE,
}

const _KIND_MAP: Dictionary = {
	"crt_terminal_hybrid": Kind.CRT_TERMINAL_HYBRID,
	"crt_smoke_glitch": Kind.CRT_SMOKE_GLITCH,
	"water_cooler_bubbles": Kind.WATER_COOLER_BUBBLES,
	"copier_scanner": Kind.COPIER_SCANNER,
	"coffee_steam": Kind.COFFEE_STEAM,
	"server_rack_leds_hybrid": Kind.SERVER_RACK_LEDS_HYBRID,
	"cryo_tank_hybrid": Kind.CRYO_TANK_HYBRID,
	"floor_fan_hybrid": Kind.FLOOR_FAN_HYBRID,
	"fiber_channel_hybrid": Kind.FIBER_CHANNEL_HYBRID,
	"tape_reels_hybrid": Kind.TAPE_REELS_HYBRID,
	"hallway_fluorescent": Kind.HALLWAY_FLUORESCENT,
	"crt_flicker": Kind.CRT_FLICKER,
	"fluorescent_hum": Kind.FLUORESCENT_HUM,
	"fiber_channel": Kind.FIBER_CHANNEL,
	"server_leds": Kind.SERVER_LEDS,
	"cooling_tank": Kind.COOLING_TANK,
	"gold_shimmer": Kind.GOLD_SHIMMER,
	"crystal_pulse": Kind.CRYSTAL_PULSE,
	"soup_cauldron": Kind.SOUP_CAULDRON,
	"conveyor_belt": Kind.CONVEYOR_BELT,
	"puddle_shimmer": Kind.PUDDLE_SHIMMER,
	"shredder_rollers": Kind.SHREDDER_ROLLERS,
	"incinerator_glow": Kind.INCINERATOR_GLOW,
	"circuit_hatch": Kind.CIRCUIT_HATCH,
	"eyeball_vat": Kind.EYEBALL_VAT,
	"bio_vein": Kind.BIO_VEIN,
	"incubator_pit": Kind.INCUBATOR_PIT,
	"tentacle_writhe": Kind.TENTACLE_WRITHE,
	"sprint_track": Kind.SPRINT_TRACK,
	"neon_kettlebell": Kind.NEON_KETTLEBELL,
	"protein_tank": Kind.PROTEIN_TANK,
	"matrix_stream": Kind.MATRIX_STREAM,
	"data_bridge": Kind.DATA_BRIDGE,
	"crash_chart": Kind.CRASH_CHART,
	"beacon_404": Kind.BEACON_404,
	"gpu_fan": Kind.GPU_FAN,
	"holo_cube": Kind.HOLO_CUBE,
	"burn_barrel_fire": Kind.BURN_BARREL_FIRE,
	"microwave_hum": Kind.MICROWAVE_HUM,
	"holo_crystal_orbit": Kind.HOLO_CRYSTAL_ORBIT,
	"holo_cloud_lightning": Kind.HOLO_CLOUD_LIGHTNING,
	"cloud_stream_floor": Kind.CLOUD_STREAM_FLOOR,
	"bio_stasis_bubble": Kind.BIO_STASIS_BUBBLE,
}

var _items: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _door_open: PackedFloat32Array = PackedFloat32Array()
var _doors_moving: bool = false
var _time: float = 0.0
var _redraw_accum: float = 0.0
var _corruption: float = 0.0

## Frustum culling state updated by WrapMapRenderer from active Camera2D.
var _on_screen: bool = true
var _cull_active: bool = false
var _local_view_rect: Rect2 = Rect2()
var _last_drawn_view_pos: Vector2 = Vector2.INF

## Pre-parsed item arrays (built once in setup() — zero Dictionary/String lookups in _draw()).
var _item_count: int = 0
var _item_kind: PackedInt32Array = PackedInt32Array()
var _item_x: PackedFloat32Array = PackedFloat32Array()
var _item_y: PackedFloat32Array = PackedFloat32Array()
var _item_w: PackedFloat32Array = PackedFloat32Array()
var _item_h: PackedFloat32Array = PackedFloat32Array()
var _item_speed: PackedFloat32Array = PackedFloat32Array()
var _item_phase: PackedFloat32Array = PackedFloat32Array()
var _item_c1: PackedColorArray = PackedColorArray()
var _item_c2: PackedColorArray = PackedColorArray()
var _item_axis_h: PackedByteArray = PackedByteArray()
var _item_quads: Array[PackedVector2Array] = []
var _item_bounds: Array[Rect2] = []

## Pre-parsed door arrays (built once in setup()).
var _door_count: int = 0
var _door_x: PackedFloat32Array = PackedFloat32Array()
var _door_y: PackedFloat32Array = PackedFloat32Array()
var _door_w: PackedFloat32Array = PackedFloat32Array()
var _door_h: PackedFloat32Array = PackedFloat32Array()
var _door_axis_h: PackedByteArray = PackedByteArray()
var _door_is_airlock: PackedByteArray = PackedByteArray()
var _door_has_hazard: PackedByteArray = PackedByteArray()
var _door_frame_col: PackedColorArray = PackedColorArray()
var _door_frame_hi: PackedColorArray = PackedColorArray()
var _door_frame_dark: PackedColorArray = PackedColorArray()
var _door_glass_col: PackedColorArray = PackedColorArray()
var _door_glass_hi: PackedColorArray = PackedColorArray()
var _door_plate_col: PackedColorArray = PackedColorArray()
var _door_rib_col: PackedColorArray = PackedColorArray()
var _door_port_col: PackedColorArray = PackedColorArray()
var _door_led_idle: PackedColorArray = PackedColorArray()
var _door_bounds: Array[Rect2] = []

## Reusable scratch polyline buffers to eliminate per-draw heap allocations.
var _scratch_chart: PackedVector2Array = PackedVector2Array()
var _scratch_orbit: PackedVector2Array = PackedVector2Array()
var _scratch_bolt: PackedVector2Array = PackedVector2Array()

## Single-draw-call triangle batcher with persistent capacity (zero per-draw append reallocs).
var _tri_pts: PackedVector2Array = PackedVector2Array()
var _tri_cols: PackedColorArray = PackedColorArray()
var _tri_idx: PackedInt32Array = PackedInt32Array()
var _tri_vcount: int = 0
var _tri_icount: int = 0
var _tri_vcap: int = 0
var _tri_icap: int = 0
var _unit_circles: Dictionary = {}

## ~30 FPS crisp animation tick; bumps to full framerate while a VISIBLE sliding door moves.
const REDRAW_INTERVAL: float = 1.0 / 30.0
const _ITEM_CULL_PAD: float = 64.0
const _DOOR_CULL_PAD: float = 32.0


func _init() -> void:
	_scratch_chart.resize(7)
	_scratch_orbit.resize(25)
	_scratch_bolt.resize(4)


func _ensure_tri_cap(add_v: int, add_i: int) -> void:
	var need_v := _tri_vcount + add_v
	if need_v > _tri_vcap:
		_tri_vcap = maxi(256, maxi(need_v, _tri_vcap * 2))
		_tri_pts.resize(_tri_vcap)
		_tri_cols.resize(_tri_vcap)
	var need_i := _tri_icount + add_i
	if need_i > _tri_icap:
		_tri_icap = maxi(512, maxi(need_i, _tri_icap * 2))
		_tri_idx.resize(_tri_icap)


func _begin_tri_batch() -> void:
	_tri_vcount = 0
	_tri_icount = 0


func _flush_tri_batch() -> void:
	if _tri_icount > 0:
		RenderingServer.canvas_item_add_triangle_array(
			get_canvas_item(),
			_tri_idx.slice(0, _tri_icount),
			_tri_pts.slice(0, _tri_vcount),
			_tri_cols.slice(0, _tri_vcount)
		)
		_tri_vcount = 0
		_tri_icount = 0


func _push_quad(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, col: Color) -> void:
	var base := _tri_vcount
	var ib := _tri_icount
	if base + 4 > _tri_vcap or ib + 6 > _tri_icap:
		_ensure_tri_cap(4, 6)
	_tri_pts[base] = p0
	_tri_pts[base + 1] = p1
	_tri_pts[base + 2] = p2
	_tri_pts[base + 3] = p3
	_tri_cols[base] = col
	_tri_cols[base + 1] = col
	_tri_cols[base + 2] = col
	_tri_cols[base + 3] = col
	_tri_idx[ib] = base
	_tri_idx[ib + 1] = base + 1
	_tri_idx[ib + 2] = base + 2
	_tri_idx[ib + 3] = base
	_tri_idx[ib + 4] = base + 2
	_tri_idx[ib + 5] = base + 3
	_tri_vcount = base + 4
	_tri_icount = ib + 6


func _push_rect(r: Rect2, col: Color) -> void:
	var x0 := r.position.x
	var y0 := r.position.y
	var x1 := x0 + r.size.x
	var y1 := y0 + r.size.y
	_push_quad(Vector2(x0, y0), Vector2(x1, y0), Vector2(x1, y1), Vector2(x0, y1), col)


func _push_line(p0: Vector2, p1: Vector2, col: Color, width: float) -> void:
	var dx := p1.x - p0.x
	var dy := p1.y - p0.y
	var len_sq := dx * dx + dy * dy
	if len_sq < 0.0001:
		return
	var inv_len := (width * 0.5) / sqrt(len_sq)
	var nx := -dy * inv_len
	var ny := dx * inv_len
	_push_quad(
		Vector2(p0.x + nx, p0.y + ny),
		Vector2(p1.x + nx, p1.y + ny),
		Vector2(p1.x - nx, p1.y - ny),
		Vector2(p0.x - nx, p0.y - ny),
		col
	)


func _push_disc(center: Vector2, radius: float, col: Color, segs: int = 10) -> void:
	if radius <= 0.1 or col.a <= 0.001:
		return
	var ring: PackedVector2Array
	if _unit_circles.has(segs):
		ring = _unit_circles[segs]
	else:
		ring = PackedVector2Array()
		ring.resize(segs)
		var step := TAU / float(segs)
		for i in segs:
			var a := float(i) * step
			ring[i] = Vector2(cos(a), sin(a))
		_unit_circles[segs] = ring
	var add_v := segs + 1
	var add_i := segs * 3
	var base := _tri_vcount
	var ib := _tri_icount
	if base + add_v > _tri_vcap or ib + add_i > _tri_icap:
		_ensure_tri_cap(add_v, add_i)
	_tri_pts[base] = center
	_tri_cols[base] = col
	var cx := center.x
	var cy := center.y
	for i in segs:
		var u := ring[i]
		var vi := base + 1 + i
		_tri_pts[vi] = Vector2(cx + u.x * radius, cy + u.y * radius)
		_tri_cols[vi] = col
	var ii := ib
	for i in segs:
		var nxt := base + 1 + ((i + 1) % segs)
		_tri_idx[ii] = base
		_tri_idx[ii + 1] = base + 1 + i
		_tri_idx[ii + 2] = nxt
		ii += 3
	_tri_vcount = base + add_v
	_tri_icount = ib + add_i


func _push_arc(center: Vector2, radius: float, a0: float, a1: float, segs: int, col: Color, width: float) -> void:
	if radius <= 0.1 or segs < 2 or col.a <= 0.001:
		return
	var r_in := maxf(0.1, radius - width * 0.5)
	var r_out := radius + width * 0.5
	var add_v := (segs + 1) * 2
	var add_i := segs * 6
	var base := _tri_vcount
	var ib := _tri_icount
	if base + add_v > _tri_vcap or ib + add_i > _tri_icap:
		_ensure_tri_cap(add_v, add_i)
	var span := a1 - a0
	var inv_segs := 1.0 / float(segs)
	var cx := center.x
	var cy := center.y
	var vi := base
	for i in range(segs + 1):
		var a := a0 + span * (float(i) * inv_segs)
		var ca := cos(a)
		var sa := sin(a)
		_tri_pts[vi] = Vector2(cx + ca * r_in, cy + sa * r_in)
		_tri_pts[vi + 1] = Vector2(cx + ca * r_out, cy + sa * r_out)
		_tri_cols[vi] = col
		_tri_cols[vi + 1] = col
		vi += 2
	var ii := ib
	for i in segs:
		var v := base + i * 2
		_tri_idx[ii] = v
		_tri_idx[ii + 1] = v + 1
		_tri_idx[ii + 2] = v + 3
		_tri_idx[ii + 3] = v
		_tri_idx[ii + 4] = v + 3
		_tri_idx[ii + 5] = v + 2
		ii += 6
	_tri_vcount = base + add_v
	_tri_icount = ib + add_i


func _push_polyline(pts: PackedVector2Array, col: Color, width: float) -> void:
	var n := pts.size()
	for i in range(n - 1):
		_push_line(pts[i], pts[i + 1], col, width)


func _draw_rect_outline(r: Rect2, col: Color, width: float) -> void:
	var x := r.position.x
	var y := r.position.y
	var w := r.size.x
	var h := r.size.y
	var t := width
	_push_rect(Rect2(x, y, w, t), col)
	_push_rect(Rect2(x, y + h - t, w, t), col)
	var inner_h := maxf(0.0, h - t * 2.0)
	if inner_h > 0.0:
		_push_rect(Rect2(x, y + t, t, inner_h), col)
		_push_rect(Rect2(x + w - t, y + t, t, inner_h), col)


func setup(animated_props: Array[Dictionary], doors: Array[Dictionary] = [], linear_filter: bool = false) -> void:
	_items = animated_props
	_doors = doors
	_door_open.resize(_doors.size())
	for i in _door_open.size():
		_door_open[i] = 0.0
	_preparse_items()
	_preparse_doors()
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear_filter else CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func _preparse_items() -> void:
	_item_count = _items.size()
	_item_kind.resize(_item_count)
	_item_x.resize(_item_count)
	_item_y.resize(_item_count)
	_item_w.resize(_item_count)
	_item_h.resize(_item_count)
	_item_speed.resize(_item_count)
	_item_phase.resize(_item_count)
	_item_c1.resize(_item_count)
	_item_c2.resize(_item_count)
	_item_axis_h.resize(_item_count)
	_item_quads.resize(_item_count)
	_item_bounds.resize(_item_count)

	for i in _item_count:
		var item: Dictionary = _items[i]
		var x: float = float(item.get("x", 0.0))
		var y: float = float(item.get("y", 0.0))
		var w: float = float(item.get("w", 32.0))
		var h: float = float(item.get("h", 32.0))
		var kind_str: String = str(item.get("kind", ""))
		var kind_id: int = int(_KIND_MAP.get(kind_str, Kind.UNKNOWN))

		_item_kind[i] = kind_id
		_item_x[i] = x
		_item_y[i] = y
		_item_w[i] = w
		_item_h[i] = h
		_item_speed[i] = float(item.get("speed", 1.0))
		_item_phase[i] = float(item.get("phase", 0.0))
		_item_c1[i] = _col(item, "color", Color(0.3, 0.9, 1.0))
		_item_c2[i] = _col(item, "color2", Color(1.0, 0.4, 0.6))
		_item_axis_h[i] = 1 if str(item.get("axis", "h")) == "h" else 0

		var b := Rect2(x, y, w, h)
		if kind_id == Kind.CRT_TERMINAL_HYBRID or kind_id == Kind.CRT_SMOKE_GLITCH or kind_id == Kind.CRT_FLICKER:
			var q := _get_quad(item, x, y, w, h)
			_item_quads[i] = q
			var min_x := minf(minf(q[0].x, q[1].x), minf(q[2].x, q[3].x))
			var max_x := maxf(maxf(q[0].x, q[1].x), maxf(q[2].x, q[3].x))
			var min_y := minf(minf(q[0].y, q[1].y), minf(q[2].y, q[3].y))
			var max_y := maxf(maxf(q[0].y, q[1].y), maxf(q[2].y, q[3].y))
			b = Rect2(min_x, min_y, max_x - min_x, max_y - min_y)
		else:
			_item_quads[i] = PackedVector2Array()
		_item_bounds[i] = b.grow(_ITEM_CULL_PAD)


func _preparse_doors() -> void:
	const STEEL_FRAME := Color(0.30, 0.35, 0.40, 0.98)
	const STEEL_HI := Color(0.49, 0.56, 0.62, 0.96)
	const STEEL_DARK := Color(0.18, 0.22, 0.26, 0.96)
	const GLASS_FILL := Color(0.45, 0.64, 0.68, 0.84)
	const GLASS_HI := Color(0.68, 0.84, 0.88, 0.56)
	const AIRLOCK_PLATE := Color(0.24, 0.29, 0.35, 0.99)
	const AIRLOCK_RIB := Color(0.38, 0.44, 0.52, 0.96)
	const AIRLOCK_PORT := Color(0.18, 0.56, 0.68, 0.90)

	_door_count = _doors.size()
	_door_x.resize(_door_count)
	_door_y.resize(_door_count)
	_door_w.resize(_door_count)
	_door_h.resize(_door_count)
	_door_axis_h.resize(_door_count)
	_door_is_airlock.resize(_door_count)
	_door_has_hazard.resize(_door_count)
	_door_frame_col.resize(_door_count)
	_door_frame_hi.resize(_door_count)
	_door_frame_dark.resize(_door_count)
	_door_glass_col.resize(_door_count)
	_door_glass_hi.resize(_door_count)
	_door_plate_col.resize(_door_count)
	_door_rib_col.resize(_door_count)
	_door_port_col.resize(_door_count)
	_door_led_idle.resize(_door_count)
	_door_bounds.resize(_door_count)

	for i in _door_count:
		var d: Dictionary = _doors[i]
		var x: float = float(d.get("x", 0.0))
		var y: float = float(d.get("y", 0.0))
		var w: float = float(d.get("w", 272.0))
		var h: float = float(d.get("h", 48.0))
		var style: String = str(d.get("style", "glass"))
		var is_airlock: bool = (style == "airlock" or style == "rust_gate" or style == "kitchen_steel" or style == "bio_bulkhead")
		var has_hazard: bool = (style == "airlock" or style == "rust_gate" or style == "bio_bulkhead")

		var frame_col: Color = STEEL_FRAME
		var frame_hi: Color = STEEL_HI
		var frame_dark: Color = STEEL_DARK
		var glass_col: Color = GLASS_FILL
		var glass_hi_col: Color = GLASS_HI
		var plate_col: Color = AIRLOCK_PLATE
		var rib_col: Color = AIRLOCK_RIB
		var port_col: Color = AIRLOCK_PORT
		var led_idle: Color = Color(0.95, 0.68, 0.18, 0.92) if is_airlock else Color(0.32, 0.80, 0.88, 0.88)

		if style == "brass_glass":
			frame_col = Color(0.56, 0.44, 0.22, 0.98)
			frame_hi = Color(0.82, 0.68, 0.36, 0.96)
			frame_dark = Color(0.28, 0.21, 0.12, 0.96)
			glass_col = Color(0.62, 0.68, 0.66, 0.80)
			glass_hi_col = Color(0.88, 0.84, 0.72, 0.56)
			led_idle = Color(0.92, 0.74, 0.32, 0.90)
		elif style == "kitchen_steel":
			plate_col = Color(0.54, 0.55, 0.53, 0.99)
			frame_hi = Color(0.76, 0.78, 0.76, 0.96)
			frame_dark = Color(0.32, 0.26, 0.22, 0.96)
			rib_col = Color(0.42, 0.34, 0.28, 0.96)
			port_col = Color(0.68, 0.74, 0.72, 0.86)
			led_idle = Color(0.86, 0.68, 0.38, 0.88)
		elif style == "rust_gate":
			plate_col = Color(0.36, 0.24, 0.17, 0.99)
			frame_hi = Color(0.56, 0.38, 0.24, 0.96)
			frame_dark = Color(0.20, 0.14, 0.10, 0.96)
			rib_col = Color(0.48, 0.31, 0.20, 0.96)
			port_col = Color(0.74, 0.42, 0.18, 0.78)
			led_idle = Color(0.92, 0.54, 0.18, 0.92)
		elif style == "lab_glass":
			frame_col = Color(0.58, 0.66, 0.70, 0.98)
			frame_hi = Color(0.82, 0.89, 0.92, 0.96)
			frame_dark = Color(0.28, 0.34, 0.38, 0.96)
			glass_col = Color(0.46, 0.74, 0.78, 0.80)
			glass_hi_col = Color(0.76, 0.94, 0.96, 0.58)
			led_idle = Color(0.28, 0.86, 0.92, 0.92)
		elif style == "bio_bulkhead":
			plate_col = Color(0.30, 0.29, 0.27, 0.99)
			frame_hi = Color(0.58, 0.22, 0.24, 0.96)
			frame_dark = Color(0.18, 0.08, 0.09, 0.96)
			rib_col = Color(0.54, 0.16, 0.18, 0.96)
			port_col = Color(0.20, 0.86, 0.78, 0.86)
			led_idle = Color(0.62, 0.92, 0.24, 0.94)
		elif style == "gym_glass":
			frame_col = Color(0.22, 0.26, 0.32, 0.98)
			frame_hi = Color(0.48, 0.54, 0.62, 0.96)
			frame_dark = Color(0.12, 0.14, 0.18, 0.96)
			glass_col = Color(0.42, 0.58, 0.68, 0.78)
			glass_hi_col = Color(0.76, 0.86, 0.92, 0.54)
			led_idle = Color(0.84, 0.34, 0.74, 0.90)
		elif style == "cloud_gate":
			frame_col = Color(0.08, 0.14, 0.26, 0.98)
			frame_hi = Color(0.92, 0.30, 0.72, 0.96)
			frame_dark = Color(0.05, 0.09, 0.18, 0.96)
			glass_col = Color(0.14, 0.74, 0.90, 0.82)
			glass_hi_col = Color(0.64, 0.96, 1.0, 0.62)
			led_idle = Color(0.94, 0.32, 0.76, 0.94)

		_door_x[i] = x
		_door_y[i] = y
		_door_w[i] = w
		_door_h[i] = h
		_door_axis_h[i] = 1 if str(d.get("axis", "h")) == "h" else 0
		_door_is_airlock[i] = 1 if is_airlock else 0
		_door_has_hazard[i] = 1 if has_hazard else 0
		_door_frame_col[i] = frame_col
		_door_frame_hi[i] = frame_hi
		_door_frame_dark[i] = frame_dark
		_door_glass_col[i] = glass_col
		_door_glass_hi[i] = glass_hi_col
		_door_plate_col[i] = plate_col
		_door_rib_col[i] = rib_col
		_door_port_col[i] = port_col
		_door_led_idle[i] = led_idle
		_door_bounds[i] = Rect2(x, y, w, h).grow(_DOOR_CULL_PAD)


## Called by WrapMapRenderer each frame with the padded Camera2D world viewport rect.
## Offscreen wrap-tile copies stay hidden and skip all _draw() / GPU submissions.
func set_view_cull_rect(world_view_rect: Rect2, tile_size: Vector2, anim_time: float = -1.0) -> void:
	var tile_rect := Rect2(position, tile_size)
	var overlaps := world_view_rect.intersects(tile_rect)
	if not overlaps:
		if _on_screen:
			_on_screen = false
			visible = false
			_doors_moving = false
			set_process(false)
		return

	var local_rect := Rect2(world_view_rect.position - position, world_view_rect.size)
	_local_view_rect = local_rect
	_cull_active = true
	if not _on_screen:
		_on_screen = true
		visible = true
		if anim_time >= 0.0:
			_time = anim_time
		set_process(true)
		_last_drawn_view_pos = local_rect.position
		_redraw_accum = 0.0
		queue_redraw()
	elif _last_drawn_view_pos.distance_squared_to(local_rect.position) > 12544.0:
		# Camera shifted >112 px (safely inside 220 px padding): refresh culled set immediately.
		_last_drawn_view_pos = local_rect.position
		_redraw_accum = 0.0
		queue_redraw()


func clear_view_cull(anim_time: float = -1.0) -> void:
	_cull_active = false
	if not _on_screen:
		_on_screen = true
		visible = true
		if anim_time >= 0.0:
			_time = anim_time
		set_process(true)
		queue_redraw()


func update_door_states(open_amounts: PackedFloat32Array, any_moving: bool, moving_mask: PackedByteArray = PackedByteArray()) -> void:
	if open_amounts.size() != _door_open.size():
		_door_open = open_amounts.duplicate()
	else:
		for i in open_amounts.size():
			_door_open[i] = open_amounts[i]

	if not _on_screen:
		_doors_moving = false
		return

	if not any_moving:
		_doors_moving = false
		return

	# Only bump this tile to full-framerate redraw if a door VISIBLE in this tile is moving.
	var visible_door_moving := false
	if _cull_active and moving_mask.size() == _door_count:
		for i in _door_count:
			if moving_mask[i] != 0 and _local_view_rect.intersects(_door_bounds[i]):
				visible_door_moving = true
				break
	else:
		visible_door_moving = true

	_doors_moving = visible_door_moving
	if _doors_moving:
		_redraw_accum = 0.0
		queue_redraw()


func set_corruption(level: float) -> void:
	_corruption = clampf(level, 0.0, 1.0)


var _last_reduced_motion: bool = false
var _settings_mgr: Node = null
var _settings_mgr_checked: bool = false


func _process(delta: float) -> void:
	if not _settings_mgr_checked:
		_settings_mgr_checked = true
		_settings_mgr = get_node_or_null("/root/SettingsManager")
	var reduced_motion: bool = _settings_mgr != null and is_instance_valid(_settings_mgr) and bool(_settings_mgr.call("get_reduced_motion"))
	var rm_changed: bool = reduced_motion != _last_reduced_motion
	_last_reduced_motion = reduced_motion
	if not reduced_motion:
		_time += delta
	if not _on_screen:
		return
	if reduced_motion:
		if _doors_moving or rm_changed:
			_redraw_accum = 0.0
			if _cull_active:
				_last_drawn_view_pos = _local_view_rect.position
			queue_redraw()
		return
	_redraw_accum += delta
	if _doors_moving or rm_changed or _redraw_accum >= REDRAW_INTERVAL:
		_redraw_accum = 0.0
		if _cull_active:
			_last_drawn_view_pos = _local_view_rect.position
		queue_redraw()


func _col(item: Dictionary, key: String, fallback: Color) -> Color:
	var arr = item.get(key)
	if arr is Array and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return fallback


func _draw() -> void:
	var cull := _cull_active
	var vrect := _local_view_rect
	_begin_tri_batch()
	if _door_count > 0:
		_draw_sliding_doors(cull, vrect)

	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var time_now := 0.0 if reduced_motion else _time
	for idx in _item_count:
		if cull and not vrect.intersects(_item_bounds[idx]):
			continue
		var kind_id: int = _item_kind[idx]
		var x: float = _item_x[idx]
		var y: float = _item_y[idx]
		var w: float = _item_w[idx]
		var h: float = _item_h[idx]
		var t: float = 0.0 if reduced_motion else (time_now * _item_speed[idx] + _item_phase[idx])
		var c1: Color = _item_c1[idx]
		var c2: Color = _item_c2[idx]

		match kind_id:
			Kind.CRT_TERMINAL_HYBRID:
				_draw_crt_terminal_hybrid(_item_quads[idx], t, c1)

			Kind.CRT_SMOKE_GLITCH:
				if reduced_motion:
					var q := _item_quads[idx]
					_push_quad(q[0], q[1], q[2], q[3], Color(c1.r, c1.g, c1.b, 0.12))
				else:
					_draw_crt_smoke_glitch(_item_quads[idx], t, c1, c2)

			Kind.WATER_COOLER_BUBBLES:
				_draw_water_cooler_bubbles(x, y, w, h, t, c1)

			Kind.COPIER_SCANNER:
				_draw_copier_scanner(x, y, w, h, t, c1, c2)

			Kind.COFFEE_STEAM:
				_draw_coffee_steam(x, y, w, h, t)

			Kind.SERVER_RACK_LEDS_HYBRID:
				_draw_server_rack_leds_hybrid(x, y, w, h, t, c1, c2)

			Kind.CRYO_TANK_HYBRID:
				_draw_cryo_tank_hybrid(x, y, w, h, t, c1)

			Kind.FLOOR_FAN_HYBRID:
				_draw_floor_fan_hybrid(x, y, w, h, t, c1)

			Kind.FIBER_CHANNEL_HYBRID:
				_draw_fiber_channel_hybrid(x, y, w, h, t, c1, _item_axis_h[idx] != 0)

			Kind.TAPE_REELS_HYBRID:
				_draw_tape_reels_hybrid(x, y, w, h, t, c1)

			Kind.HALLWAY_FLUORESCENT:
				var pulse := 0.88 if reduced_motion else (0.84 + 0.16 * sin(t * 2.4))
				if not reduced_motion and fposmod(t, 11.5) > 11.34:
					pulse *= 0.42
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.11 * pulse))
				_push_rect(Rect2(x + w * 0.18, y + h * 0.25, w * 0.64, h * 0.5), Color(0.92, 0.98, 1.0, 0.08 * pulse))

			Kind.CRT_FLICKER:
				_draw_crt_flicker(_item_quads[idx], t, c1)

			Kind.FLUORESCENT_HUM:
				var pulse := 0.82 if reduced_motion else (0.75 + 0.25 * sin(t * 4.0))
				if not reduced_motion and fposmod(t, 7.0) > 6.85:
					pulse *= 0.35
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.36 * pulse))
				_push_rect(Rect2(x + 4.0, y + 2.0, maxf(4.0, w - 8.0), maxf(2.0, h - 4.0)), Color(1.0, 1.0, 1.0, 0.28 * pulse))

			Kind.FIBER_CHANNEL:
				for i in 3:
					var u := fposmod(t * 0.28 + float(i) / 3.0, 1.0)
					var px := x + u * maxf(16.0, w - 36.0)
					_push_rect(Rect2(px, y, 32.0, h), Color(c1.r, c1.g, c1.b, 0.72))
					_push_rect(Rect2(px + 22.0, y + 1.0, 10.0, maxf(2.0, h - 2.0)), Color(1.0, 1.0, 1.0, 0.75))

			Kind.SERVER_LEDS:
				var cols := maxi(2, int(w / 8.0))
				for i in cols:
					var on := sin(t * 3.2 + float(i) * 1.7) > -0.1
					var lc := c1 if (i % 3 != 0) else c2
					_push_rect(Rect2(x + float(i) * 8.0, y, 4.0, minf(4.0, h)), Color(lc.r, lc.g, lc.b, 0.92 if on else 0.2))

			Kind.COOLING_TANK:
				var glow := 0.55 + 0.25 * sin(t * 2.1)
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.36 * glow))
				for i in 4:
					var u := fposmod(t * 0.45 + float(i) * 0.27, 1.0)
					var bx := x + 6.0 + fposmod(float(i) * 11.0 + sin(t + float(i)) * 4.0, maxf(8.0, w - 12.0))
					var by := y + h - u * h
					_push_disc(Vector2(bx, by), 2.5 + float(i % 2), Color(1.0, 1.0, 1.0, 0.65 * (1.0 - u)), 8)

			Kind.GOLD_SHIMMER:
				var is_v := h > w
				for i in 3:
					var u := fposmod(t * 0.14 + float(i) / 3.0, 1.0)
					if is_v:
						_push_rect(Rect2(x, y + u * (h - 90.0), w, 90.0), Color(c1.r, c1.g, c1.b, 0.34))
					else:
						_push_rect(Rect2(x + u * (w - 90.0), y, 90.0, h), Color(c1.r, c1.g, c1.b, 0.34))

			Kind.CRYSTAL_PULSE:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var rad := minf(w, h) * (0.36 + 0.1 * sin(t * 2.4))
				_push_disc(center, rad, Color(c1.r, c1.g, c1.b, 0.22), 16)
				for i in 3:
					var a := t * 1.4 + float(i) * TAU / 3.0
					var sp := center + Vector2(cos(a), sin(a)) * (rad * 0.85)
					_push_rect(Rect2(sp.x - 2.0, sp.y - 2.0, 4.0, 4.0), Color(0.85, 1.0, 0.92, 0.82))

			Kind.SOUP_CAULDRON:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r_max := minf(w, h) * 0.38
				for i in 4:
					var u := fposmod(t * 0.55 + float(i) * 0.25, 1.0)
					var ang := float(i) * 1.9 + sin(t * 0.4)
					var bp := center + Vector2(cos(ang), sin(ang)) * (r_max * 0.55 * (0.4 + 0.6 * u))
					_push_arc(bp, 3.0 + u * 6.0, 0.0, TAU, 10, Color(1.0, 1.0, 0.85, 0.65 * (1.0 - u)), 1.5)
				var su := fposmod(t * 0.35, 1.0)
				_push_disc(center + Vector2(sin(t) * 6.0, -su * 26.0), 8.0 + su * 10.0, Color(0.95, 0.98, 0.92, 0.22 * (1.0 - su)), 12)

			Kind.CONVEYOR_BELT:
				var step := 24.0
				var off := fposmod(t * 36.0, step)
				var sx := x + off
				while sx < x + w - 4.0:
					_push_rect(Rect2(sx, y + 2.0, 4.0, maxf(4.0, h - 4.0)), Color(c1.r, c1.g, c1.b, 0.55))
					sx += step
				var bu := fposmod(t * 0.22, 1.0)
				var bx := x + bu * maxf(16.0, w - 34.0)
				var box_r := Rect2(bx, y + h * 0.22, 26.0, h * 0.56)
				_push_rect(box_r, Color(c2.r, c2.g, c2.b, 0.85))
				_draw_rect_outline(box_r, Color(0.15, 0.16, 0.18, 0.9), 2.0)

			Kind.PUDDLE_SHIMMER:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				for i in 3:
					var s := 0.5 + 0.5 * sin(t * 2.6 + float(i) * 2.1)
					var px := center.x + (float(i) - 1.0) * w * 0.22
					var py := center.y + sin(float(i) * 1.8) * h * 0.16
					_push_rect(Rect2(px - 4.0, py - 2.0, 8.0 * s + 2.0, 3.0), Color(c1.r, c1.g, c1.b, 0.45 * s))

			Kind.SHREDDER_ROLLERS:
				var rows := 5
				var row_h := h / float(rows)
				for r in rows:
					var ry := y + float(r) * row_h
					var dir := 1.0 if (r % 2 == 0) else -1.0
					var off := fposmod(t * 48.0 * dir, 28.0)
					_push_rect(Rect2(x, ry + 4.0, w, row_h - 8.0), Color(c2.r, c2.g, c2.b, 0.85))
					var tx := x + off - 28.0
					while tx < x + w:
						var rx0 := maxf(x, tx)
						var rx1 := minf(x + w, tx + 10.0)
						if rx1 > rx0:
							_push_rect(Rect2(rx0, ry + 2.0, rx1 - rx0, row_h - 4.0), Color(c1.r, c1.g, c1.b, 0.9))
						tx += 28.0

			Kind.INCINERATOR_GLOW:
				var pulse := 0.72 + 0.28 * sin(t * 3.6)
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.52 * pulse))
				var bx := x + 10.0
				while bx < x + w - 4.0:
					_push_rect(Rect2(bx, y, 5.0, h), Color(0.12, 0.1, 0.1, 0.82))
					bx += 16.0
				for i in 5:
					var u := fposmod(t * 0.65 + float(i) * 0.21, 1.0)
					var ex := x + fposmod(float(i) * 29.0 + sin(t * 2.0 + float(i)) * 10.0, w)
					var ey := y + h - u * (h + 18.0)
					_push_rect(Rect2(ex, ey, 3.0, 3.0), Color(c2.r, c2.g, c2.b, 0.9 * (1.0 - u)))

			Kind.CIRCUIT_HATCH:
				var pulse := 0.6 + 0.4 * sin(t * 3.0)
				var cx := x + w * 0.5
				var cy := y + h * 0.5
				_push_rect(Rect2(cx - 18.0, cy - 18.0, 36.0, 36.0), Color(c1.r, c1.g, c1.b, 0.58 * pulse))
				_draw_rect_outline(Rect2(cx - 26.0, cy - 26.0, 52.0, 52.0), Color(c1.r, c1.g, c1.b, 0.75 * pulse), 2.0)
				var lc := Color(c1.r, c1.g, c1.b, 0.7 * pulse)
				_push_rect(Rect2(cx + 20.0, cy - 1.5, 18.0, 3.0), lc)
				_push_rect(Rect2(cx - 38.0, cy - 1.5, 18.0, 3.0), lc)
				_push_rect(Rect2(cx - 1.5, cy + 20.0, 3.0, 18.0), lc)
				_push_rect(Rect2(cx - 1.5, cy - 38.0, 3.0, 18.0), lc)

			Kind.EYEBALL_VAT:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.34
				var bob := Vector2(0.0, sin(t * 1.5) * 4.0)
				var look := Vector2(sin(t * 0.7) * 9.0, cos(t * 0.53) * 6.0)
				_push_disc(center, r * 1.38, Color(c1.r, c1.g, c1.b, 0.24 + 0.08 * sin(t * 2.2)), 18)
				for i in 5:
					var u := fposmod(t * 0.42 + float(i) * 0.2, 1.0)
					var bx := center.x + (float(i) - 2.0) * 18.0 + sin(t + float(i)) * 4.0
					var by := center.y + r * 1.2 - u * (r * 2.4)
					_push_disc(Vector2(bx, by), 3.0, Color(0.85, 1.0, 1.0, 0.55 * (1.0 - u)), 8)
				_push_disc(center + bob, r, Color(0.92, 0.90, 0.84, 0.96), 20)
				_push_arc(center + bob, r, 0.0, TAU, 24, Color(0.58, 0.16, 0.18, 0.85), 3.0)
				_push_disc(center + bob + look, r * 0.46, Color(c2.r, c2.g, c2.b, 0.96), 14)
				_push_disc(center + bob + look * 1.15, r * 0.22, Color(0.06, 0.06, 0.08, 1.0), 10)
				_push_disc(center + bob + look + Vector2(-6.0, -6.0), 4.5, Color(1.0, 1.0, 1.0, 0.88), 8)

			Kind.BIO_VEIN:
				var pulse := 0.5 + 0.5 * sin(t * 2.4)
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var boost := 1.0 + _corruption * 0.9
				_push_disc(center, minf(w, h) * (0.24 + 0.08 * pulse), Color(c2.r, c2.g, c2.b, minf(0.7, 0.34 * pulse * boost)), 14)
				_push_arc(center, minf(w, h) * (0.34 + 0.06 * pulse), 0.0, TAU, 16, Color(c1.r, c1.g, c1.b, minf(0.85, 0.48 * pulse * boost)), 2.5)

			Kind.INCUBATOR_PIT:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.44
				_push_disc(center, r * (0.85 + 0.1 * sin(t * 2.2)), Color(c1.r, c1.g, c1.b, 0.34), 16)
				for i in 6:
					var u := fposmod(t * 0.5 + float(i) * 0.17, 1.0)
					var ang := float(i) * 1.05 + t * 0.3
					var bp := center + Vector2(cos(ang), sin(ang)) * (r * 0.65 * (0.3 + 0.7 * u))
					_push_arc(bp, 4.0 + u * 11.0, 0.0, TAU, 12, Color(c2.r, c2.g, c2.b, 0.8 * (1.0 - u)), 2.0)

			Kind.TENTACLE_WRITHE:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				for k in 3:
					var base_ang := float(k) * 0.95 - 0.8
					var ca := cos(base_ang)
					var sa := sin(base_ang)
					var prev := center
					for seg in 5:
						var f := float(seg + 1) / 5.0
						var sway := sin(t * 2.8 + float(k) * 1.7 + f * 3.0) * 12.0 * f
						var nxt := Vector2(center.x + ca * 56.0 * f - sa * sway, center.y + sa * 56.0 * f + ca * sway)
						_push_line(prev, nxt, Color(c1.r, c1.g, c1.b, 0.88), maxf(2.0, 8.0 * (1.0 - f * 0.65)))
						_push_line(prev, nxt, Color(c2.r, c2.g, c2.b, 0.55), maxf(1.0, 3.0 * (1.0 - f * 0.65)))
						prev = nxt

			Kind.SPRINT_TRACK:
				var step := 128.0
				var off := fposmod(t * 96.0, step)
				if _item_axis_h[idx] != 0:
					var px := x + off
					while px < x + w - 24.0:
						_push_rect(Rect2(px, y + h * 0.3, 28.0, 4.0), Color(c1.r, c1.g, c1.b, 0.72))
						_push_rect(Rect2(px + 14.0, y + h * 0.68, 28.0, 4.0), Color(c2.r, c2.g, c2.b, 0.65))
						px += step
				else:
					var py := y + off
					while py < y + h - 24.0:
						_push_rect(Rect2(x + w * 0.3, py, 4.0, 28.0), Color(c1.r, c1.g, c1.b, 0.72))
						_push_rect(Rect2(x + w * 0.68, py + 14.0, 4.0, 28.0), Color(c2.r, c2.g, c2.b, 0.65))
						py += step

			Kind.NEON_KETTLEBELL:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var p := 0.5 + 0.5 * sin(t * 2.6)
				_push_arc(center, minf(w, h) * (0.42 + 0.05 * p), 0.0, TAU, 24, Color(c1.r, c1.g, c1.b, 0.72 * (0.6 + 0.4 * p)), 4.0)
				_push_arc(center, minf(w, h) * (0.34 - 0.03 * p), 0.0, TAU, 20, Color(c2.r, c2.g, c2.b, 0.65), 2.5)

			Kind.PROTEIN_TANK:
				var glow := 0.65 + 0.35 * sin(t * 3.0)
				_push_rect(Rect2(x + 12.0, y + 8.0, w - 24.0, h - 16.0), Color(c1.r, c1.g, c1.b, 0.55 * glow))
				for i in 4:
					var u := fposmod(t * 0.6 + float(i) * 0.25, 1.0)
					_push_disc(Vector2(x + 20.0 + float(i) * 8.0, y + h - 10.0 - u * (h - 20.0)), 3.0, Color(0.9, 1.0, 0.9, 0.75 * (1.0 - u)), 8)

			Kind.MATRIX_STREAM:
				var cols := maxi(3, int(w / 18.0))
				for i in cols:
					var u := fposmod(t * (0.35 + float(i % 3) * 0.14) + float(i) * 0.31, 1.0)
					var gx := x + float(i) * 18.0
					for seg in 5:
						var sy := y + fposmod(u * h - float(seg) * 12.0, h)
						var a := 0.78 * (1.0 - float(seg) / 5.0)
						_push_rect(Rect2(gx, sy, 6.0, 8.0), Color(c1.r, c1.g, c1.b, a))

			Kind.DATA_BRIDGE:
				var step := 144.0
				var off := fposmod(t * 110.0, step)
				if _item_axis_h[idx] != 0:
					var px := x + off
					while px < x + w - 32.0:
						_push_rect(Rect2(px, y + h * 0.25, 36.0, 4.0), Color(c1.r, c1.g, c1.b, 0.62))
						_push_rect(Rect2(px + 20.0, y + h * 0.75, 36.0, 4.0), Color(c2.r, c2.g, c2.b, 0.58))
						px += step
				else:
					var py := y + off
					while py < y + h - 32.0:
						_push_rect(Rect2(x + w * 0.25, py, 4.0, 36.0), Color(c1.r, c1.g, c1.b, 0.62))
						_push_rect(Rect2(x + w * 0.75, py + 20.0, 4.0, 36.0), Color(c2.r, c2.g, c2.b, 0.58))
						py += step

			Kind.CRASH_CHART:
				for i in 7:
					var fx := float(i) / 6.0
					var fy := 0.2 + fx * 0.6 + sin(t * 4.5 + float(i) * 1.9) * 0.16
					_scratch_chart[i] = Vector2(x + fx * w, y + clampf(fy, 0.1, 0.9) * h)
				_push_polyline(_scratch_chart, Color(c1.r, c1.g, c1.b, 0.88), 2.5)
				_push_disc(_scratch_chart[6], 4.0, Color(1.0, 0.85, 0.85, 0.95), 8)

			Kind.BEACON_404:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var pulse := 0.5 + 0.5 * sin(t * 4.4)
				_push_disc(center, minf(w, h) * (0.28 + 0.18 * pulse), Color(c1.r, c1.g, c1.b, 0.34 * pulse), 14)
				_push_arc(center, minf(w, h) * (0.42 * (0.5 + 0.5 * pulse)), t, t + PI * 0.7, 10, Color(c1.r, c1.g, c1.b, 0.85), 3.0)
				_push_disc(center, 6.0, Color(1.0, 0.8, 0.82, 0.92 * pulse + 0.08), 10)

			Kind.GPU_FAN:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.36
				_push_arc(center, r, 0.0, TAU, 16, Color(c1.r, c1.g, c1.b, 0.55), 2.0)
				for i in 4:
					var a := t * 3.0 + float(i) * PI * 0.5
					_push_line(center, center + Vector2(cos(a), sin(a)) * r, Color(c1.r, c1.g, c1.b, 0.78), 3.0)

			Kind.HOLO_CUBE:
				var center := Vector2(x + w * 0.5, y + h * 0.5 + sin(t * 2.2) * 5.0)
				var r := minf(w, h) * 0.32
				var p0 := center + Vector2(0.0, -r)
				var p1 := center + Vector2(r, 0.0)
				var p2 := center + Vector2(0.0, r)
				var p3 := center + Vector2(-r, 0.0)
				_push_quad(p0, p1, p2, p3, Color(c1.r, c1.g, c1.b, 0.24))
				var lc := Color(c1.r, c1.g, c1.b, 0.86)
				_push_line(p0, p1, lc, 2.0)
				_push_line(p1, p2, lc, 2.0)
				_push_line(p2, p3, lc, 2.0)
				_push_line(p3, p0, lc, 2.0)

			Kind.BURN_BARREL_FIRE:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r_base := minf(w, h) * 0.34
				var flick := 0.78 + 0.22 * sin(t * 7.5 + sin(t * 3.1))
				_push_disc(center, r_base * 1.25 * flick, Color(c1.r, c1.g, c1.b, 0.22 * flick), 12)
				for i in 3:
					var ang := t * 2.2 + float(i) * TAU / 3.0
					var fp := center + Vector2(cos(ang) * r_base * 0.28, sin(ang) * r_base * 0.22 - 2.0)
					_push_disc(fp, r_base * (0.48 - float(i) * 0.08) * flick, Color(c1.r, c1.g, c1.b, 0.62), 10)
				_push_disc(center + Vector2(sin(t * 6.0) * 1.5, -2.0), r_base * 0.26 * flick, Color(c2.r, c2.g, c2.b, 0.78), 8)
				for i in 4:
					var su := fposmod(t * 0.55 + float(i) * 0.25, 1.0)
					var sx := center.x + sin(t * 3.0 + float(i) * 2.1) * r_base * 0.7
					var sy := center.y - su * (h * 0.95)
					_push_rect(Rect2(sx - 1.5, sy - 1.5, 3.0, 3.0), Color(c2.r, c2.g, c2.b, 0.88 * (1.0 - su)))

			Kind.MICROWAVE_HUM:
				var pulse := 0.65 + 0.35 * sin(t * 8.0)
				if fposmod(t, 4.7) > 4.45:
					pulse *= 0.45
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.34 * pulse))
				var sy := y + fposmod(t * 14.0, maxf(4.0, h))
				_push_rect(Rect2(x + 1.0, sy - 0.75, maxf(1.0, w - 2.0), 1.5), Color(0.86, 1.0, 0.84, 0.42 * pulse))
				_draw_rect_outline(Rect2(x, y, w, h), Color(0.10, 0.14, 0.12, 0.65), 1.2)

			Kind.HOLO_CRYSTAL_ORBIT:
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var rx := w * 0.44
				var ry := h * 0.24
				var pulse := 0.72 + 0.28 * sin(t * 2.4)
				_push_disc(center, minf(w, h) * 0.26, Color(c1.r, c1.g, c1.b, 0.18 * pulse), 14)
				for ring_idx in 2:
					var tilt := 0.42 if ring_idx == 0 else -0.46
					var ct := cos(tilt)
					var st := sin(tilt)
					var t_off := t * (1.2 if ring_idx == 0 else -1.0)
					for s in 25:
						var a := float(s) / 24.0 * TAU + t_off
						var lx := cos(a) * rx
						var ly := sin(a) * ry
						_scratch_orbit[s] = Vector2(center.x + lx * ct - ly * st, center.y + lx * st + ly * ct)
					_push_polyline(_scratch_orbit, Color(c2.r, c2.g, c2.b, 0.78 * pulse), 2.2)
					_push_disc(_scratch_orbit[0], 3.5, Color(1.0, 0.78, 0.94, 0.94), 8)

			Kind.HOLO_CLOUD_LIGHTNING:
				var cx := x + w * 0.5
				var pulse := 0.68 + 0.32 * sin(t * 3.4)
				_push_disc(Vector2(cx, y + h * 0.82), w * 0.34, Color(c1.r, c1.g, c1.b, 0.18 * pulse), 14)
				for bolt in 2:
					var bx := cx + (-w * 0.14 if bolt == 0 else w * 0.14)
					var j1 := sin(t * 14.0 + float(bolt) * 3.1) * 5.0
					var j2 := cos(t * 17.0 + float(bolt) * 2.3) * 5.0
					_scratch_bolt[0] = Vector2(bx, y + h * 0.18)
					_scratch_bolt[1] = Vector2(bx + j1, y + h * 0.42)
					_scratch_bolt[2] = Vector2(bx - j2 * 0.8, y + h * 0.64)
					_scratch_bolt[3] = Vector2(bx + j1 * 0.4, y + h * 0.82)
					_push_polyline(_scratch_bolt, Color(0.68, 0.98, 1.0, 0.85 * pulse), 2.0)

			Kind.CLOUD_STREAM_FLOOR:
				var step := 68.0
				var lanes := 5
				if _item_axis_h[idx] != 0:
					var lane_h := h / float(lanes)
					for l in lanes:
						var is_mag := (l == 0 or l == lanes - 1)
						var spd := (92.0 + float(l % 3) * 26.0) * (1.0 if l % 2 == 0 else -1.0)
						var off := fposmod(t * spd + float(l) * 19.0, step)
						var ly := y + (float(l) + 0.5) * lane_h - 1.5
						var lc := c2 if is_mag else (Color(0.88, 0.98, 1.0) if l == 2 else c1)
						var col := Color(lc.r, lc.g, lc.b, 0.72)
						var px := x + off
						var x_lim := x + w - 26.0
						var x_end := x + w - 4.0
						while px < x_lim:
							var seg_w := 18.0 + float((int(px) + l * 7) % 16)
							_push_rect(Rect2(px, ly, minf(seg_w, x_end - px), 3.0), col)
							px += step
				else:
					var lane_w := w / float(lanes)
					for l in lanes:
						var is_mag := (l == 0 or l == lanes - 1)
						var spd := (92.0 + float(l % 3) * 26.0) * (1.0 if l % 2 == 0 else -1.0)
						var off := fposmod(t * spd + float(l) * 19.0, step)
						var lx := x + (float(l) + 0.5) * lane_w - 1.5
						var lc := c2 if is_mag else (Color(0.88, 0.98, 1.0) if l == 2 else c1)
						var col := Color(lc.r, lc.g, lc.b, 0.72)
						var py := y + off
						var y_lim := y + h - 26.0
						var y_end := y + h - 4.0
						while py < y_lim:
							var seg_h := 18.0 + float((int(py) + l * 7) % 16)
							_push_rect(Rect2(lx, py, 3.0, minf(seg_h, y_end - py)), col)
							py += step

			Kind.BIO_STASIS_BUBBLE:
				var glow := 0.62 + 0.28 * sin(t * 2.2)
				_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.22 * glow))
				for i in 5:
					var u := fposmod(t * 0.42 + float(i) * 0.21, 1.0)
					var bx := x + 4.0 + fposmod(float(i) * 13.0 + sin(t * 1.4 + float(i)) * 3.0, maxf(6.0, w - 8.0))
					var by := y + h - u * h
					_push_disc(Vector2(bx, by), 2.2 + float(i % 2), Color(0.82, 1.0, 0.98, 0.74 * (1.0 - u)), 8)

	_flush_tri_batch()


# ──────────────────────────────────────────────────────────────────────────────
# HYBRID-A PROXIMITY SLIDING DOORS & RESTRAINED OFFICE ANIMATIONS
# ──────────────────────────────────────────────────────────────────────────────

func _draw_sliding_doors(cull: bool, vrect: Rect2) -> void:
	const INK := Color(0.09, 0.11, 0.14, 0.96)
	const TRACK_COL := Color(0.24, 0.27, 0.31, 0.92)
	const GLASS_SHEEN := Color(0.86, 0.96, 0.98, 0.38)
	const SHADOW_COL := Color(0.05, 0.06, 0.09, 0.32)
	const HAZARD_YEL := Color(0.86, 0.68, 0.16, 0.96)
	const LED_ACTIVE := Color(0.24, 0.95, 0.56, 0.95)

	for i in _door_count:
		if cull and not vrect.intersects(_door_bounds[i]):
			continue
		var x: float = _door_x[i]
		var y: float = _door_y[i]
		var w: float = _door_w[i]
		var h: float = _door_h[i]
		var axis_h: bool = _door_axis_h[i] != 0
		var is_airlock: bool = _door_is_airlock[i] != 0
		var has_hazard_lip: bool = _door_has_hazard[i] != 0
		var open_amt: float = _door_open[i] if i < _door_open.size() else 0.0
		var is_active: bool = open_amt > 0.04

		var frame_col: Color = _door_frame_col[i]
		var frame_hi: Color = _door_frame_hi[i]
		var frame_dark: Color = _door_frame_dark[i]
		var glass_col: Color = _door_glass_col[i]
		var glass_hi_col: Color = _door_glass_hi[i]
		var plate_col: Color = _door_plate_col[i]
		var rib_col: Color = _door_rib_col[i]
		var port_col: Color = _door_port_col[i]
		var led_col: Color = LED_ACTIVE if is_active else _door_led_idle[i]

		if axis_h:
			_push_rect(Rect2(x, y + h - 10.0, w, 10.0), TRACK_COL)
			_push_rect(Rect2(x, y + h - 7.0, w, 2.0), INK)
			_push_rect(Rect2(x, y + h - 10.5, w, 1.0), frame_hi)
			_push_rect(Rect2(x, y + h - 1.75, w, 1.5), INK)
			if is_airlock:
				var led_track_col := Color(led_col.r, led_col.g, led_col.b, 0.65)
				var tx := x + 16.0
				while tx < x + w - 12.0:
					_push_rect(Rect2(tx, y + h - 8.0, 6.0, 2.0), led_track_col)
					tx += 28.0

			var half_w: float = w * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_w - 10.0)
			var vis_w: float = maxf(10.0, half_w - retract)
			var leaf_y: float = y + 6.0
			var leaf_h: float = maxf(24.0, h - 10.0)

			for side in 2:
				var lx: float = x if side == 0 else (x + w - vis_w)
				var lr := Rect2(lx, leaf_y, vis_w, leaf_h)
				_push_rect(Rect2(lx + 2.0, leaf_y + leaf_h, vis_w, 12.0), SHADOW_COL)
				if is_airlock:
					_push_rect(lr, plate_col)
					_push_rect(Rect2(lx + 1.0, leaf_y + 1.0, maxf(2.0, vis_w - 2.0), 6.0), frame_hi)
					_push_rect(Rect2(lx + 2.0, leaf_y + leaf_h - 5.0, maxf(2.0, vis_w - 4.0), 4.0), frame_dark)
					if vis_w > 22.0:
						_push_rect(Rect2(lx + 4.0, leaf_y + 9.0, vis_w - 8.0, 2.0), rib_col)
						_push_rect(Rect2(lx + 4.0, leaf_y + leaf_h - 9.0, vis_w - 8.0, 2.0), rib_col)
						var vx := lx + 10.0
						var vw := maxf(6.0, vis_w - 22.0)
						var vy := leaf_y + 13.0
						var vh := maxf(5.0, leaf_h - 24.0)
						_push_rect(Rect2(vx, vy, vw, vh), port_col)
						_push_rect(Rect2(vx, vy, vw, 2.0), GLASS_SHEEN)
						_draw_rect_outline(Rect2(vx, vy, vw, vh), INK, 1.5)
					var seam_x := (lx + vis_w - 7.0) if side == 0 else (lx + 1.0)
					_push_rect(Rect2(seam_x, leaf_y + 2.0, 6.0, leaf_h - 4.0), frame_dark)
					if has_hazard_lip:
						var hy := leaf_y + 4.0
						var toggle := 0
						while hy < leaf_y + leaf_h - 6.0:
							if toggle % 2 == 0:
								_push_rect(Rect2(seam_x + 1.0, hy, 4.0, minf(4.0, leaf_y + leaf_h - 4.0 - hy)), HAZARD_YEL)
							hy += 5.0
							toggle += 1
					else:
						_push_rect(Rect2(seam_x + 1.0, leaf_y + 6.0, 4.0, maxf(4.0, leaf_h - 12.0)), frame_hi)
					_draw_rect_outline(lr, INK, 2.0)
				else:
					_push_rect(Rect2(lx + 4.0, leaf_y + leaf_h + 2.0, maxf(2.0, vis_w - 8.0), 16.0), Color(glass_col.r, glass_col.g, glass_col.b, 0.14 * (1.0 - open_amt * 0.6)))
					_push_rect(lr, frame_col)
					_push_rect(Rect2(lx + 1.0, leaf_y + 1.0, maxf(2.0, vis_w - 2.0), 6.0), frame_hi)
					if vis_w > 18.0:
						var gx := lx + 6.0
						var gw := vis_w - 12.0
						var gy := leaf_y + 9.0
						var gh := maxf(8.0, leaf_h - 15.0)
						_push_rect(Rect2(gx, gy, gw, gh), glass_col)
						_push_rect(Rect2(gx, gy, gw, minf(4.0, gh * 0.35)), glass_hi_col)
						var sheen_x := gx + gw * 0.25
						while sheen_x < gx + gw - 10.0:
							_push_line(Vector2(sheen_x, gy + gh - 2.0), Vector2(minf(gx + gw - 2.0, sheen_x + 12.0), gy + 2.0), GLASS_SHEEN, 3.0)
							sheen_x += 34.0
						_draw_rect_outline(Rect2(gx, gy, gw, gh), frame_dark, 1.5)
					var seam_x := (lx + vis_w - 6.0) if side == 0 else (lx + 2.0)
					_push_rect(Rect2(seam_x, leaf_y + 10.0, 4.0, maxf(6.0, leaf_h - 16.0)), frame_hi)
					_draw_rect_outline(lr, INK, 2.0)

			var led_halo := Color(led_col.r, led_col.g, led_col.b, 0.24)
			for side_j in 2:
				var jx := (x - 8.0) if side_j == 0 else (x + w + 2.0)
				_push_rect(Rect2(jx, y + 4.0, 6.0, 12.0), frame_dark)
				_draw_rect_outline(Rect2(jx, y + 4.0, 6.0, 12.0), INK, 1.2)
				_push_disc(Vector2(jx + 3.0, y + 10.0), 5.5, led_halo, 10)
				_push_rect(Rect2(jx + 1.5, y + 8.5, 3.0, 3.0), led_col)
		else:
			_push_rect(Rect2(x + w * 0.5 - 5.0, y, 10.0, h), TRACK_COL)
			_push_rect(Rect2(x + w * 0.5 - 1.0, y, 2.0, h), INK)
			_push_rect(Rect2(x + w * 0.5 - 5.5, y, 1.0, h), frame_hi)
			if is_airlock:
				var led_track_col := Color(led_col.r, led_col.g, led_col.b, 0.65)
				var ty := y + 16.0
				while ty < y + h - 12.0:
					_push_rect(Rect2(x + w * 0.5 - 3.0, ty, 2.0, 6.0), led_track_col)
					ty += 28.0

			var half_h: float = h * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_h - 10.0)
			var vis_h: float = maxf(10.0, half_h - retract)
			var leaf_x: float = x + 6.0
			var leaf_w: float = maxf(24.0, w - 12.0)

			for side in 2:
				var ly: float = y if side == 0 else (y + h - vis_h)
				var lr := Rect2(leaf_x, ly, leaf_w, vis_h)
				_push_rect(Rect2(leaf_x + leaf_w, ly + 3.0, 10.0, vis_h), SHADOW_COL)
				if is_airlock:
					_push_rect(lr, plate_col)
					_push_rect(Rect2(leaf_x + 1.0, ly + 1.0, 5.0, maxf(2.0, vis_h - 2.0)), frame_hi)
					_push_rect(Rect2(leaf_x + leaf_w - 5.0, ly + 2.0, 4.0, maxf(2.0, vis_h - 4.0)), frame_dark)
					if vis_h > 22.0:
						_push_rect(Rect2(leaf_x + 8.0, ly + 4.0, 2.0, vis_h - 8.0), rib_col)
						var vx := leaf_x + 12.0
						var vw := maxf(5.0, leaf_w - 20.0)
						var vy := ly + 10.0
						var vh := maxf(6.0, vis_h - 22.0)
						_push_rect(Rect2(vx, vy, vw, vh), port_col)
						_push_rect(Rect2(vx, vy, 2.0, vh), GLASS_SHEEN)
						_draw_rect_outline(Rect2(vx, vy, vw, vh), INK, 1.5)
					var seam_y := (ly + vis_h - 7.0) if side == 0 else (ly + 1.0)
					_push_rect(Rect2(leaf_x + 2.0, seam_y, leaf_w - 4.0, 6.0), frame_dark)
					if has_hazard_lip:
						var hx := leaf_x + 4.0
						var toggle := 0
						while hx < leaf_x + leaf_w - 6.0:
							if toggle % 2 == 0:
								_push_rect(Rect2(hx, seam_y + 1.0, minf(4.0, leaf_x + leaf_w - 4.0 - hx), 4.0), HAZARD_YEL)
							hx += 5.0
							toggle += 1
					else:
						_push_rect(Rect2(leaf_x + 6.0, seam_y + 1.0, maxf(4.0, leaf_w - 12.0), 4.0), frame_hi)
					_draw_rect_outline(lr, INK, 2.0)
				else:
					_push_rect(lr, frame_col)
					_push_rect(Rect2(leaf_x + 1.0, ly + 1.0, 5.0, maxf(2.0, vis_h - 2.0)), frame_hi)
					if vis_h > 18.0:
						var gx := leaf_x + 8.0
						var gw := maxf(8.0, leaf_w - 15.0)
						var gy := ly + 6.0
						var gh := vis_h - 12.0
						_push_rect(Rect2(gx, gy, gw, gh), glass_col)
						_push_rect(Rect2(gx, gy, minf(4.0, gw * 0.35), gh), glass_hi_col)
						var sheen_y := gy + 10.0
						while sheen_y < gy + gh - 8.0:
							_push_line(Vector2(gx + 2.0, sheen_y), Vector2(gx + gw - 2.0, minf(gy + gh - 2.0, sheen_y + 10.0)), GLASS_SHEEN, 2.5)
							sheen_y += 32.0
						_draw_rect_outline(Rect2(gx, gy, gw, gh), frame_dark, 1.5)
					var seam_y := (ly + vis_h - 6.0) if side == 0 else (ly + 2.0)
					_push_rect(Rect2(leaf_x + 8.0, seam_y, maxf(6.0, leaf_w - 16.0), 4.0), frame_hi)
					_draw_rect_outline(lr, INK, 2.0)

			var led_halo := Color(led_col.r, led_col.g, led_col.b, 0.24)
			for side_j in 2:
				var jy := (y - 8.0) if side_j == 0 else (y + h + 2.0)
				_push_rect(Rect2(x + 6.0, jy, 12.0, 6.0), frame_dark)
				_draw_rect_outline(Rect2(x + 6.0, jy, 12.0, 6.0), INK, 1.2)
				_push_disc(Vector2(x + 12.0, jy + 3.0), 5.5, led_halo, 10)
				_push_rect(Rect2(x + 10.5, jy + 1.5, 3.0, 3.0), led_col)


func _get_quad(item: Dictionary, x: float, y: float, w: float, h: float) -> PackedVector2Array:
	var raw_q = item.get("quad")
	if raw_q is Array and raw_q.size() == 4:
		var pts := PackedVector2Array()
		pts.resize(4)
		var valid := true
		for i in 4:
			var p = raw_q[i]
			if p is Array and p.size() >= 2:
				pts[i] = Vector2(float(p[0]), float(p[1]))
			else:
				valid = false
				break
		if valid:
			return pts
	return PackedVector2Array([
		Vector2(x, y),
		Vector2(x + w, y),
		Vector2(x + w, y + h),
		Vector2(x, y + h),
	])


func _quad_pt(q: PackedVector2Array, u: float, v: float) -> Vector2:
	var top := q[0].lerp(q[1], u)
	var bot := q[3].lerp(q[2], u)
	return top.lerp(bot, v)


func _draw_quad_subrect(q: PackedVector2Array, u0: float, v0: float, u1: float, v1: float, col: Color) -> void:
	if u1 <= u0 or v1 <= v0 or col.a <= 0.001:
		return
	_push_quad(
		_quad_pt(q, u0, v0),
		_quad_pt(q, u1, v0),
		_quad_pt(q, u1, v1),
		_quad_pt(q, u0, v1),
		col
	)


func _draw_crt_flicker(q: PackedVector2Array, t: float, c1: Color) -> void:
	var flick := 0.80 + 0.14 * sin(t * 6.8) + 0.06 * sin(t * 21.0)
	_push_quad(q[0], q[1], q[2], q[3], Color(c1.r, c1.g, c1.b, 0.16 * flick))
	var sv := fposmod(t * 0.42, 0.90)
	_draw_quad_subrect(q, 0.0, sv, 1.0, minf(1.0, sv + 0.09), Color(c1.r, c1.g, c1.b, 0.34 * flick))
	_draw_quad_subrect(q, 0.0, sv + 0.025, 1.0, minf(1.0, sv + 0.06), Color(0.92, 1.0, 0.98, 0.20 * flick))
	if fposmod(t * 1.1, 1.0) > 0.86:
		var jv := fposmod(t * 3.7, 0.82) + 0.06
		_draw_quad_subrect(q, 0.04, jv, 0.96, minf(0.98, jv + 0.06), Color(c1.r, c1.g, c1.b, 0.46))


func _draw_crt_terminal_hybrid(q: PackedVector2Array, t: float, c1: Color) -> void:
	var qw := q[0].distance_to(q[1])
	var qh := q[0].distance_to(q[3])
	var flick := 0.88 + 0.08 * sin(t * 5.2) + 0.04 * sin(t * 19.0)

	if qh <= 6.5 or qw <= 10.0:
		_push_quad(q[0], q[1], q[2], q[3], Color(c1.r, c1.g, c1.b, 0.24 * flick))
		var prog := 0.35 + 0.42 * (0.5 + 0.5 * sin(t * 1.4))
		_draw_quad_subrect(q, 0.10, 0.28, prog, 0.72, Color(0.84, 1.0, 0.90, 0.72 * flick))
		if fposmod(t * 1.8, 1.0) < 0.55:
			_draw_quad_subrect(q, 0.80, 0.24, 0.94, 0.76, Color(0.92, 1.0, 0.95, 0.88))
		return

	_push_quad(q[0], q[1], q[2], q[3], Color(c1.r * 0.07, c1.g * 0.14, c1.b * 0.12, 0.24))
	_push_quad(q[0], q[1], q[2], q[3], Color(c1.r, c1.g, c1.b, 0.17 * flick))
	_draw_quad_subrect(q, 0.05, 0.04, 0.72, 0.13, Color(0.92, 1.0, 0.98, 0.09))

	var line_count := clampi(int(round(qh / 3.2)), 3, 5)
	var scroll_idx := int(floor(t * 1.9))
	var type_frac := fposmod(t * 1.9, 1.0)
	var u_min := 0.09
	var u_max := 0.90
	var v_top := 0.14
	var v_span := 0.74
	var row_step := v_span / float(line_count)
	var line_vh := clampf(row_step * 0.44, 0.065, 0.125)

	for row in line_count:
		var rv0 := v_top + float(row) * row_step
		var rv1 := minf(0.94, rv0 + line_vh)
		if row == line_count - 1:
			var typed_u := u_min + (u_max - u_min) * (0.14 + 0.54 * type_frac)
			_draw_quad_subrect(q, u_min, rv0, typed_u, rv1, Color(c1.r, c1.g, c1.b, 0.72 * flick))
			if fposmod(t * 2.6, 1.0) < 0.58:
				var cur_w := clampf(2.2 / maxf(10.0, qw), 0.07, 0.16)
				_draw_quad_subrect(q, minf(0.92 - cur_w, typed_u + 0.03), rv0, minf(0.94, typed_u + 0.03 + cur_w), rv1, Color(0.90, 1.0, 0.95, 0.92))
		else:
			var seed_v := float(row + scroll_idx)
			var h1 := fposmod(sin(seed_v * 12.9898) * 43758.5453, 1.0)
			var h2 := fposmod(sin((seed_v + 17.3) * 78.233) * 19341.123, 1.0)
			var indent := 0.08 if h2 > 0.66 else 0.0
			var seg_end := u_min + indent + (u_max - u_min - indent) * (0.28 + 0.60 * h1)
			_draw_quad_subrect(q, u_min + indent, rv0, minf(u_max, seg_end), rv1, Color(c1.r, c1.g, c1.b, 0.62 * flick))
			if qw >= 22.0 and seg_end < 0.68 and h2 < 0.45:
				var tok_start := seg_end + 0.06
				var tok_end := minf(u_max, tok_start + 0.14 + 0.14 * h2)
				_draw_quad_subrect(q, tok_start, rv0, tok_end, rv1, Color(c1.r, c1.g, c1.b, 0.48 * flick))

	var scan_v := fposmod(t * 0.46, 0.88)
	_draw_quad_subrect(q, 0.0, scan_v, 1.0, minf(1.0, scan_v + 0.11), Color(c1.r, c1.g, c1.b, 0.25 * flick))
	_draw_quad_subrect(q, 0.0, scan_v + 0.03, 1.0, minf(1.0, scan_v + 0.07), Color(0.90, 1.0, 0.96, 0.18 * flick))


func _draw_pixel_wisp(pos: Vector2, half_sz: float, col_outer: Color, col_inner: Color) -> void:
	var px := roundf(pos.x)
	var py := roundf(pos.y)
	var s := maxf(1.5, roundf(half_sz))
	var arm := maxf(1.0, roundf(s * 0.65))
	_push_rect(Rect2(px - s, py - arm, s * 2.0, arm * 2.0), col_outer)
	_push_rect(Rect2(px - arm, py - s, arm * 2.0, s * 2.0), col_outer)
	var core := maxf(1.0, roundf(s * 0.55))
	_push_rect(Rect2(px - core, py - core - 0.5, core * 2.0, core * 1.8), col_inner)


func _push_pixel_wisp(pos: Vector2, half_sz: float, col_outer: Color, col_inner: Color) -> void:
	var px := roundf(pos.x)
	var py := roundf(pos.y)
	var s := maxf(1.5, roundf(half_sz))
	var arm := maxf(1.0, roundf(s * 0.65))
	_push_rect(Rect2(px - s, py - arm, s * 2.0, arm * 2.0), col_outer)
	_push_rect(Rect2(px - arm, py - s, arm * 2.0, s * 2.0), col_outer)
	var core := maxf(1.0, roundf(s * 0.55))
	_push_rect(Rect2(px - core, py - core - 0.5, core * 2.0, core * 1.8), col_inner)


func _draw_crt_smoke_glitch(q: PackedVector2Array, t: float, c1: Color, c2: Color) -> void:
	var raw_burst := 0.5 + 0.5 * sin(t * 6.2 + sin(t * 17.3) * 1.5)
	var burst := pow(raw_burst, 1.55)

	_push_quad(q[0], q[1], q[2], q[3], Color(c1.r, c1.g, c1.b, 0.04 + 0.22 * burst))

	if burst > 0.22:
		for g in 2:
			var gv := fposmod(t * (0.95 + float(g) * 0.55) + float(g) * 0.43, 0.84) + 0.04
			var gu0 := 0.04 + 0.10 * fposmod(sin(floor(t * 9.0 + float(g) * 5.0) * 19.7) * 437.5, 1.0)
			var gu1 := minf(0.96, gu0 + 0.55 + 0.35 * burst)
			_draw_quad_subrect(q, gu0, gv, gu1, minf(0.96, gv + 0.10), Color(c2.r, c2.g, c2.b, 0.64 * burst))

	var spark_cycle := fposmod(t * 1.45, 1.0)
	if spark_cycle < 0.34:
		var sp_u := spark_cycle / 0.34
		var hole_pos := _quad_pt(q, 0.50, 0.52)
		if sp_u < 0.26:
			var fl := 1.0 - sp_u / 0.26
			_push_rect(Rect2(roundf(hole_pos.x) - 2.0, roundf(hole_pos.y) - 2.0, 4.0, 4.0), Color(1.0, 0.84, 0.32, 0.55 * fl))
			_push_rect(Rect2(roundf(hole_pos.x) - 1.0, roundf(hole_pos.y) - 1.0, 2.0, 2.0), Color(1.0, 0.98, 0.82, 0.95 * fl))
		var seed_k: float = floorf(t * 1.45)
		var fade := 1.0 - sp_u
		var spark_c1 := Color(c2.r, c2.g, c2.b, 0.94 * fade)
		var spark_c2 := Color(1.0, 0.98, 0.84, 0.96 * fade)
		var spark_c3 := Color(1.0, 0.95, 0.65, 0.92 * fade)
		for k in 4:
			var ang := -2.35 + float(k) * 0.72 + sin(seed_k * 4.7 + float(k) * 2.3) * 0.35
			var dist := (4.0 + float(k % 3) * 3.8) * sp_u
			var grav := Vector2(0.0, 6.0 * sp_u * sp_u)
			var dir_v := Vector2(cos(ang), sin(ang))
			var p0 := hole_pos + dir_v * (dist * 0.4) + grav * 0.4
			var p1 := hole_pos + dir_v * (dist + 4.4) + grav
			_push_line(p0, p1, spark_c1, 1.5)
			_push_line(p0, p0.lerp(p1, 0.50), spark_c2, 1.0)
			_push_rect(Rect2(roundf(p1.x) - 0.8, roundf(p1.y) - 0.8, 1.8, 1.8), spark_c3)

	var smoke_orig := _quad_pt(q, 0.52, 0.16)
	for i in 4:
		var u := fposmod(t * 0.32 + float(i) * 0.25, 1.0)
		var drift_x := sin(t * 1.7 + float(i) * 2.1) * (2.2 + u * 4.2) + u * 3.0
		var sy := smoke_orig.y - u * 26.0
		var sz := 2.0 + u * 3.6
		var alpha := sin(u * PI) * 0.20
		_push_pixel_wisp(
			Vector2(smoke_orig.x + drift_x, sy),
			sz,
			Color(0.58, 0.62, 0.68, alpha),
			Color(0.80, 0.84, 0.88, alpha * 0.75),
		)


func _draw_water_cooler_bubbles(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	var shimmer := 0.7 + 0.3 * sin(t * 2.4)
	_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.14 * shimmer))
	for i in 3:
		var u := fposmod(t * 0.42 + float(i) * 0.33, 1.0)
		var bx := x + w * (0.28 + float(i) * 0.22) + sin(t * 3.0 + float(i) * 2.0) * 2.2
		var by := y + h - 2.0 - u * maxf(4.0, h - 4.0)
		var alpha := sin(u * PI) * 0.62
		_push_disc(Vector2(bx, by), 1.4 + float(i % 2) * 0.6, Color(0.88, 0.97, 1.0, alpha), 7)


func _draw_copier_scanner(x: float, y: float, w: float, h: float, t: float, c1: Color, c2: Color) -> void:
	var sweep := 0.5 - 0.5 * cos(t * 1.9)
	var sx := x + 2.0 + sweep * maxf(4.0, w - 10.0)
	_push_rect(Rect2(sx, y, 6.0, h), Color(c1.r, c1.g, c1.b, 0.48))
	_push_rect(Rect2(sx + 2.0, y, 2.0, h), Color(0.92, 1.0, 0.98, 0.72))
	var led_on := sin(t * 4.5) > 0.0
	_push_rect(Rect2(x + w - 9.0, y + h + 3.0, 3.0, 2.5), Color(c1.r, c1.g, c1.b, 0.92 if led_on else 0.25))
	_push_rect(Rect2(x + w - 4.5, y + h + 3.0, 3.0, 2.5), Color(c2.r, c2.g, c2.b, 0.30 if led_on else 0.88))


func _draw_coffee_steam(x: float, y: float, w: float, h: float, t: float) -> void:
	var cx := x + w * 0.5
	var base_y := y + h * 0.55
	for i in 3:
		var u := fposmod(t * 0.42 + float(i) * 0.33, 1.0)
		var sx := cx + sin(t * 2.3 + float(i) * 2.2) * (1.8 + u * 2.6)
		var sy := base_y - u * 16.0
		var alpha := sin(u * PI) * 0.26
		_draw_pixel_wisp(
			Vector2(sx, sy),
			1.6 + u * 2.2,
			Color(0.90, 0.90, 0.88, alpha),
			Color(0.98, 0.98, 0.96, alpha * 0.75),
		)


func _draw_server_rack_leds_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color, c2: Color) -> void:
	var rows := clampi(int(round(h / 7.5)), 2, 7)
	var cols := clampi(int(round(w / 6.5)), 2, 5)
	var row_step := h / float(rows)
	var col_step := w / float(cols)
	var c1_on := Color(c1.r, c1.g, c1.b, 0.88)
	var c1_halo := Color(c1.r, c1.g, c1.b, 0.18)
	var c1_off := Color(c1.r, c1.g, c1.b, 0.16)
	var c2_on := Color(c2.r, c2.g, c2.b, 0.88)
	var c2_halo := Color(c2.r, c2.g, c2.b, 0.18)
	var c2_off := Color(c2.r, c2.g, c2.b, 0.16)
	for r in rows:
		var py := y + float(r) * row_step + row_step * 0.35
		for c in cols:
			var px := x + float(c) * col_step + col_step * 0.28
			var hval := sin(t * (2.6 + float((r + c) % 3) * 1.4) + float(r * 7 + c * 13))
			var is_alert := ((r * 3 + c) % 7 == 0)
			var on := hval > (-0.15 if not is_alert else 0.35)
			if on:
				_push_rect(Rect2(px, py, 2.2, 1.6), c2_on if is_alert else c1_on)
				_push_rect(Rect2(px - 0.6, py - 0.5, 3.4, 2.6), c2_halo if is_alert else c1_halo)
			else:
				_push_rect(Rect2(px, py, 2.0, 1.4), c2_off if is_alert else c1_off)


func _draw_cryo_tank_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	var shimmer := 0.72 + 0.28 * sin(t * 2.0)
	_push_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.16 * shimmer))
	var men_y := y + 2.5 + sin(t * 2.6) * 0.8
	_push_rect(Rect2(x + 1.0, men_y, maxf(2.0, w - 2.0), 1.5), Color(0.84, 0.98, 1.0, 0.44 * shimmer))
	for i in 5:
		var u := fposmod(t * (0.34 + float(i % 2) * 0.12) + float(i) * 0.21, 1.0)
		var bx := x + w * (0.18 + float(i) * 0.16) + sin(t * 2.6 + float(i) * 1.9) * 1.6
		var by := y + h - 2.0 - u * maxf(4.0, h - 5.0)
		var alpha := sin(u * PI) * 0.68
		var rad := 1.2 + float(i % 2) * 0.6
		_push_disc(Vector2(bx, by), rad, Color(0.88, 0.99, 1.0, alpha), 7)


func _draw_floor_fan_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	var cx := x + w * 0.5
	var cy := y + h * 0.5
	var rx := w * 0.44
	var ry := h * 0.44
	var base_a := t * 4.8
	var center := Vector2(cx, cy)
	const BLADE_DARK := Color(0.16, 0.20, 0.24, 0.72)
	const BLADE_HI := Color(0.54, 0.62, 0.70, 0.56)
	for i in 5:
		var a := base_a + float(i) * TAU / 5.0
		var tip := Vector2(cx + cos(a) * rx, cy + sin(a) * ry)
		_push_line(center, tip, BLADE_DARK, 3.6)
		_push_line(center, tip, BLADE_HI, 1.6)
	_push_disc(center, minf(rx, ry) * 0.22, Color(0.32, 0.38, 0.44, 0.92), 8)
	_push_arc(center, minf(rx, ry) * 0.75, base_a, base_a + 1.2, 8, Color(c1.r, c1.g, c1.b, 0.20), 1.2)


func _draw_fiber_channel_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color, axis_h: bool) -> void:
	var count := maxi(2, int((w if axis_h else h) / 170.0))
	var col_bg := Color(c1.r, c1.g, c1.b, 0.10)
	var col_pkt := Color(c1.r, c1.g, c1.b, 0.58)
	const COL_HEAD := Color(0.92, 1.0, 1.0, 0.72)
	_push_rect(Rect2(x, y, w, h), col_bg)
	if axis_h:
		var seg_w := minf(26.0, w * 0.25)
		var span := maxf(2.0, w - seg_w)
		var head_h := maxf(1.5, h - 1.0)
		for i in count:
			var u := fposmod(t * 0.24 + float(i) / float(count), 1.0)
			var px := x + u * span
			_push_rect(Rect2(px, y, seg_w, h), col_pkt)
			_push_rect(Rect2(px + seg_w * 0.65, y + 0.5, seg_w * 0.35, head_h), COL_HEAD)
	else:
		var seg_h := minf(26.0, h * 0.25)
		var span := maxf(2.0, h - seg_h)
		var head_w := maxf(1.5, w - 1.0)
		for i in count:
			var u := fposmod(t * 0.24 + float(i) / float(count), 1.0)
			var py := y + u * span
			_push_rect(Rect2(x, py, w, seg_h), col_pkt)
			_push_rect(Rect2(x + 0.5, py + seg_h * 0.65, head_w, seg_h * 0.35), COL_HEAD)


func _draw_tape_reels_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	var r := minf(w * 0.20, h * 0.40)
	var cy := y + h * 0.50
	const SPOKE_COL := Color(0.84, 0.90, 0.94, 0.42)
	const HUB_COL := Color(0.16, 0.20, 0.25, 0.85)
	for side in 2:
		var cx := x + w * (0.27 if side == 0 else 0.73)
		var dir := 1.0 if side == 0 else -1.0
		var ang := t * 2.2 * dir + float(side) * 0.9
		var center := Vector2(cx, cy)
		for s in 3:
			var a := ang + float(s) * TAU / 3.0
			_push_line(center, Vector2(cx + cos(a) * r, cy + sin(a) * r), SPOKE_COL, 1.4)
		_push_disc(center, 1.6, HUB_COL, 7)
	var on := sin(t * 5.2) > -0.1
	_push_rect(Rect2(x + w * 0.46, y + h + 2.0, 3.0, 2.0), Color(c1.r, c1.g, c1.b, 0.88 if on else 0.20))

## WrapMapAnimator — Batched hi-bit pixel-art baked-in animations for wrap-around maps.
## Tiled identically across all 3x3 / 3x1 wrap copies so animations stay 100% seamless.
class_name WrapMapAnimator
extends Node2D

var _items: Array[Dictionary] = []
var _doors: Array[Dictionary] = []
var _door_open: PackedFloat32Array = PackedFloat32Array()
var _doors_moving: bool = false
var _time: float = 0.0
var _redraw_accum: float = 0.0
var _corruption: float = 0.0

## ~30 FPS crisp animation tick; bumps to full framerate while sliding doors move.
const REDRAW_INTERVAL: float = 1.0 / 30.0


func setup(animated_props: Array[Dictionary], doors: Array[Dictionary] = [], linear_filter: bool = false) -> void:
	_items = animated_props
	_doors = doors
	_door_open.resize(_doors.size())
	for i in _door_open.size():
		_door_open[i] = 0.0
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if linear_filter else CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func update_door_states(open_amounts: PackedFloat32Array, any_moving: bool) -> void:
	if open_amounts.size() != _door_open.size():
		_door_open = open_amounts.duplicate()
	else:
		for i in open_amounts.size():
			_door_open[i] = open_amounts[i]
	_doors_moving = any_moving
	if _doors_moving:
		queue_redraw()


func set_corruption(level: float) -> void:
	_corruption = clampf(level, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_redraw_accum += delta
	if _doors_moving or _redraw_accum >= REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _col(item: Dictionary, key: String, fallback: Color) -> Color:
	var arr = item.get(key)
	if arr is Array and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return fallback


func _draw() -> void:
	if not _doors.is_empty():
		_draw_sliding_doors()
	for item in _items:
		var x: float = float(item.get("x", 0.0))
		var y: float = float(item.get("y", 0.0))
		var w: float = float(item.get("w", 32.0))
		var h: float = float(item.get("h", 32.0))
		var kind: String = str(item.get("kind", ""))
		var speed: float = float(item.get("speed", 1.0))
		var phase: float = float(item.get("phase", 0.0))
		var t: float = _time * speed + phase
		var c1 := _col(item, "color", Color(0.3, 0.9, 1.0))
		var c2 := _col(item, "color2", Color(1.0, 0.4, 0.6))

		match kind:
			"crt_terminal_hybrid":
				_draw_crt_terminal_hybrid(x, y, w, h, t, c1)

			"crt_smoke_glitch":
				_draw_crt_smoke_glitch(x, y, w, h, t, c1, c2)

			"water_cooler_bubbles":
				_draw_water_cooler_bubbles(x, y, w, h, t, c1)

			"copier_scanner":
				_draw_copier_scanner(x, y, w, h, t, c1, c2)

			"coffee_steam":
				_draw_coffee_steam(x, y, w, h, t)

			"hallway_fluorescent":
				var pulse := 0.84 + 0.16 * sin(t * 2.4)
				if fposmod(t, 11.5) > 11.34:
					pulse *= 0.42
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.11 * pulse))
				draw_rect(Rect2(x + w * 0.18, y + h * 0.25, w * 0.64, h * 0.5), Color(0.92, 0.98, 1.0, 0.08 * pulse))

			"crt_flicker":
				var flick := 0.78 + 0.16 * sin(t * 7.3) + 0.06 * sin(t * 23.0)
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.34 * flick))
				var scan_y := y + fposmod(t * 14.0, maxf(4.0, h))
				draw_rect(Rect2(x, scan_y, w, 2.0), Color(c1.r, c1.g, c1.b, 0.65))

			"fluorescent_hum":
				var pulse := 0.75 + 0.25 * sin(t * 4.0)
				if fposmod(t, 7.0) > 6.85:
					pulse *= 0.35
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.36 * pulse))
				draw_rect(Rect2(x + 4.0, y + 2.0, maxf(4.0, w - 8.0), maxf(2.0, h - 4.0)), Color(1.0, 1.0, 1.0, 0.28 * pulse))

			"fiber_channel":
				# Racing neon fiber-optic data packets along cable channel
				for i in 3:
					var u := fposmod(t * 0.28 + float(i) / 3.0, 1.0)
					var px := x + u * maxf(16.0, w - 36.0)
					draw_rect(Rect2(px, y, 32.0, h), Color(c1.r, c1.g, c1.b, 0.72))
					draw_rect(Rect2(px + 22.0, y + 1.0, 10.0, maxf(2.0, h - 2.0)), Color(1.0, 1.0, 1.0, 0.75))

			"server_leds":
				var cols := maxi(2, int(w / 8.0))
				for i in cols:
					var on := sin(t * 3.2 + float(i) * 1.7) > -0.1
					var lc := c1 if (i % 3 != 0) else c2
					draw_rect(Rect2(x + float(i) * 8.0, y, 4.0, minf(4.0, h)), Color(lc.r, lc.g, lc.b, 0.92 if on else 0.2))

			"cooling_tank":
				var glow := 0.55 + 0.25 * sin(t * 2.1)
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.36 * glow))
				for i in 4:
					var u := fposmod(t * 0.45 + float(i) * 0.27, 1.0)
					var bx := x + 6.0 + fposmod(float(i) * 11.0 + sin(t + float(i)) * 4.0, maxf(8.0, w - 12.0))
					var by := y + h - u * h
					draw_circle(Vector2(bx, by), 2.5 + float(i % 2), Color(1.0, 1.0, 1.0, 0.65 * (1.0 - u)))

			"gold_shimmer":
				var is_v := h > w
				for i in 3:
					var u := fposmod(t * 0.14 + float(i) / 3.0, 1.0)
					if is_v:
						draw_rect(Rect2(x, y + u * (h - 90.0), w, 90.0), Color(c1.r, c1.g, c1.b, 0.34))
					else:
						draw_rect(Rect2(x + u * (w - 90.0), y, 90.0, h), Color(c1.r, c1.g, c1.b, 0.34))

			"crystal_pulse":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var rad := minf(w, h) * (0.36 + 0.1 * sin(t * 2.4))
				draw_circle(center, rad, Color(c1.r, c1.g, c1.b, 0.22))
				for i in 3:
					var a := t * 1.4 + float(i) * TAU / 3.0
					var sp := center + Vector2(cos(a), sin(a)) * (rad * 0.85)
					draw_rect(Rect2(sp.x - 2.0, sp.y - 2.0, 4.0, 4.0), Color(0.85, 1.0, 0.92, 0.82))

			"soup_cauldron":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r_max := minf(w, h) * 0.38
				for i in 4:
					var u := fposmod(t * 0.55 + float(i) * 0.25, 1.0)
					var ang := float(i) * 1.9 + sin(t * 0.4)
					var bp := center + Vector2(cos(ang), sin(ang)) * (r_max * 0.55 * (0.4 + 0.6 * u))
					draw_arc(bp, 3.0 + u * 6.0, 0.0, TAU, 10, Color(1.0, 1.0, 0.85, 0.65 * (1.0 - u)), 1.5)
				# Soft rising steam puff
				var su := fposmod(t * 0.35, 1.0)
				draw_circle(center + Vector2(sin(t) * 6.0, -su * 26.0), 8.0 + su * 10.0, Color(0.95, 0.98, 0.92, 0.22 * (1.0 - su)))

			"conveyor_belt":
				var step := 24.0
				var off := fposmod(t * 36.0, step)
				var sx := x + off
				while sx < x + w - 4.0:
					draw_rect(Rect2(sx, y + 2.0, 4.0, maxf(4.0, h - 4.0)), Color(c1.r, c1.g, c1.b, 0.55))
					sx += step
				# Moving tray / scrap block along conveyor
				var bu := fposmod(t * 0.22, 1.0)
				var bx := x + bu * maxf(16.0, w - 34.0)
				draw_rect(Rect2(bx, y + h * 0.22, 26.0, h * 0.56), Color(c2.r, c2.g, c2.b, 0.85))
				draw_rect(Rect2(bx, y + h * 0.22, 26.0, h * 0.56), Color(0.15, 0.16, 0.18, 0.9), false, 2.0)

			"puddle_shimmer":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				for i in 3:
					var s := 0.5 + 0.5 * sin(t * 2.6 + float(i) * 2.1)
					var px := center.x + (float(i) - 1.0) * w * 0.22
					var py := center.y + sin(float(i) * 1.8) * h * 0.16
					draw_rect(Rect2(px - 4.0, py - 2.0, 8.0 * s + 2.0, 3.0), Color(c1.r, c1.g, c1.b, 0.45 * s))

			"shredder_rollers":
				# Twin counter-rotating jagged metal shredder shafts
				var rows := 5
				var row_h := h / float(rows)
				for r in rows:
					var ry := y + float(r) * row_h
					var dir := 1.0 if (r % 2 == 0) else -1.0
					var off := fposmod(t * 48.0 * dir, 28.0)
					draw_rect(Rect2(x, ry + 4.0, w, row_h - 8.0), Color(c2.r, c2.g, c2.b, 0.85))
					var tx := x + off - 28.0
					while tx < x + w:
						var rx0 := maxf(x, tx)
						var rx1 := minf(x + w, tx + 10.0)
						if rx1 > rx0:
							draw_rect(Rect2(rx0, ry + 2.0, rx1 - rx0, row_h - 4.0), Color(c1.r, c1.g, c1.b, 0.9))
						tx += 28.0

			"incinerator_glow":
				var pulse := 0.72 + 0.28 * sin(t * 3.6)
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.52 * pulse))
				# Dark grate bars over pulsing fire
				var bx := x + 10.0
				while bx < x + w - 4.0:
					draw_rect(Rect2(bx, y, 5.0, h), Color(0.12, 0.1, 0.1, 0.82))
					bx += 16.0
				# Rising spark embers
				for i in 5:
					var u := fposmod(t * 0.65 + float(i) * 0.21, 1.0)
					var ex := x + fposmod(float(i) * 29.0 + sin(t * 2.0 + float(i)) * 10.0, w)
					var ey := y + h - u * (h + 18.0)
					draw_rect(Rect2(ex, ey, 3.0, 3.0), Color(c2.r, c2.g, c2.b, 0.9 * (1.0 - u)))

			"circuit_hatch":
				var pulse := 0.6 + 0.4 * sin(t * 3.0)
				var cx := x + w * 0.5
				var cy := y + h * 0.5
				draw_rect(Rect2(cx - 18.0, cy - 18.0, 36.0, 36.0), Color(c1.r, c1.g, c1.b, 0.58 * pulse))
				draw_rect(Rect2(cx - 26.0, cy - 26.0, 52.0, 52.0), Color(c1.r, c1.g, c1.b, 0.75 * pulse), false, 2.0)
				for i in 4:
					var a := float(i) * PI * 0.5
					draw_line(Vector2(cx, cy) + Vector2(cos(a), sin(a)) * 20.0, Vector2(cx, cy) + Vector2(cos(a), sin(a)) * 38.0, Color(c1.r, c1.g, c1.b, 0.7 * pulse), 3.0)

			"eyeball_vat":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.34
				var bob := Vector2(0.0, sin(t * 1.5) * 4.0)
				var look := Vector2(sin(t * 0.7) * 9.0, cos(t * 0.53) * 6.0)
				# Stasis fluid shimmer + rising bubbles
				draw_circle(center, r * 1.38, Color(c1.r, c1.g, c1.b, 0.24 + 0.08 * sin(t * 2.2)))
				for i in 5:
					var u := fposmod(t * 0.42 + float(i) * 0.2, 1.0)
					var bx := center.x + (float(i) - 2.0) * 18.0 + sin(t + float(i)) * 4.0
					var by := center.y + r * 1.2 - u * (r * 2.4)
					draw_circle(Vector2(bx, by), 3.0, Color(0.85, 1.0, 1.0, 0.55 * (1.0 - u)))
				# Giant floating eyeball (sclera, red iris, dark pupil, specular)
				draw_circle(center + bob, r, Color(0.92, 0.90, 0.84, 0.96))
				draw_arc(center + bob, r, 0.0, TAU, 24, Color(0.58, 0.16, 0.18, 0.85), 3.0)
				draw_circle(center + bob + look, r * 0.46, Color(c2.r, c2.g, c2.b, 0.96))
				draw_circle(center + bob + look * 1.15, r * 0.22, Color(0.06, 0.06, 0.08, 1.0))
				draw_circle(center + bob + look + Vector2(-6.0, -6.0), 4.5, Color(1.0, 1.0, 1.0, 0.88))

			"bio_vein":
				var pulse := 0.5 + 0.5 * sin(t * 2.4)
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var boost := 1.0 + _corruption * 0.9
				draw_circle(center, minf(w, h) * (0.24 + 0.08 * pulse), Color(c2.r, c2.g, c2.b, minf(0.7, 0.34 * pulse * boost)))
				draw_arc(center, minf(w, h) * (0.34 + 0.06 * pulse), 0.0, TAU, 16, Color(c1.r, c1.g, c1.b, minf(0.85, 0.48 * pulse * boost)), 2.5)

			"incubator_pit":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.44
				draw_circle(center, r * (0.85 + 0.1 * sin(t * 2.2)), Color(c1.r, c1.g, c1.b, 0.34))
				for i in 6:
					var u := fposmod(t * 0.5 + float(i) * 0.17, 1.0)
					var ang := float(i) * 1.05 + t * 0.3
					var bp := center + Vector2(cos(ang), sin(ang)) * (r * 0.65 * (0.3 + 0.7 * u))
					draw_arc(bp, 4.0 + u * 11.0, 0.0, TAU, 12, Color(c2.r, c2.g, c2.b, 0.8 * (1.0 - u)), 2.0)

			"tentacle_writhe":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				for k in 3:
					var base_ang := float(k) * 0.95 - 0.8
					var prev := center
					for seg in 5:
						var f := float(seg + 1) / 5.0
						var sway := sin(t * 2.8 + float(k) * 1.7 + f * 3.0) * 12.0 * f
						var nxt := center + Vector2(cos(base_ang), sin(base_ang)) * (56.0 * f) + Vector2(-sin(base_ang), cos(base_ang)) * sway
						draw_line(prev, nxt, Color(c1.r, c1.g, c1.b, 0.88), maxf(2.0, 8.0 * (1.0 - f * 0.65)))
						draw_line(prev, nxt, Color(c2.r, c2.g, c2.b, 0.55), maxf(1.0, 3.0 * (1.0 - f * 0.65)))
						prev = nxt

			"sprint_track":
				var axis: String = str(item.get("axis", "h"))
				var step := 128.0
				var off := fposmod(t * 96.0, step)
				if axis == "h":
					var px := x + off
					while px < x + w - 24.0:
						draw_rect(Rect2(px, y + h * 0.3, 28.0, 4.0), Color(c1.r, c1.g, c1.b, 0.72))
						draw_rect(Rect2(px + 14.0, y + h * 0.68, 28.0, 4.0), Color(c2.r, c2.g, c2.b, 0.65))
						px += step
				else:
					var py := y + off
					while py < y + h - 24.0:
						draw_rect(Rect2(x + w * 0.3, py, 4.0, 28.0), Color(c1.r, c1.g, c1.b, 0.72))
						draw_rect(Rect2(x + w * 0.68, py + 14.0, 4.0, 28.0), Color(c2.r, c2.g, c2.b, 0.65))
						py += step

			"neon_kettlebell":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var p := 0.5 + 0.5 * sin(t * 2.6)
				draw_arc(center, minf(w, h) * (0.42 + 0.05 * p), 0.0, TAU, 32, Color(c1.r, c1.g, c1.b, 0.72 * (0.6 + 0.4 * p)), 4.0)
				draw_arc(center, minf(w, h) * (0.34 - 0.03 * p), 0.0, TAU, 28, Color(c2.r, c2.g, c2.b, 0.65), 2.5)

			"protein_tank":
				var glow := 0.65 + 0.35 * sin(t * 3.0)
				draw_rect(Rect2(x + 12.0, y + 8.0, w - 24.0, h - 16.0), Color(c1.r, c1.g, c1.b, 0.55 * glow))
				for i in 4:
					var u := fposmod(t * 0.6 + float(i) * 0.25, 1.0)
					draw_circle(Vector2(x + 20.0 + float(i) * 8.0, y + h - 10.0 - u * (h - 20.0)), 3.0, Color(0.9, 1.0, 0.9, 0.75 * (1.0 - u)))

			"matrix_stream":
				var cols := maxi(3, int(w / 18.0))
				for i in cols:
					var u := fposmod(t * (0.35 + float(i % 3) * 0.14) + float(i) * 0.31, 1.0)
					var gx := x + float(i) * 18.0
					for seg in 5:
						var sy := y + fposmod(u * h - float(seg) * 12.0, h)
						var a := 0.78 * (1.0 - float(seg) / 5.0)
						draw_rect(Rect2(gx, sy, 6.0, 8.0), Color(c1.r, c1.g, c1.b, a))

			"data_bridge":
				var axis: String = str(item.get("axis", "h"))
				var step := 144.0
				var off := fposmod(t * 110.0, step)
				if axis == "h":
					var px := x + off
					while px < x + w - 32.0:
						draw_rect(Rect2(px, y + h * 0.25, 36.0, 4.0), Color(c1.r, c1.g, c1.b, 0.62))
						draw_rect(Rect2(px + 20.0, y + h * 0.75, 36.0, 4.0), Color(c2.r, c2.g, c2.b, 0.58))
						px += step
				else:
					var py := y + off
					while py < y + h - 32.0:
						draw_rect(Rect2(x + w * 0.25, py, 4.0, 36.0), Color(c1.r, c1.g, c1.b, 0.62))
						draw_rect(Rect2(x + w * 0.75, py + 20.0, 4.0, 36.0), Color(c2.r, c2.g, c2.b, 0.58))
						py += step

			"crash_chart":
				# Jittering red holographic crash-chart line
				var pts := PackedVector2Array()
				for i in 7:
					var fx := float(i) / 6.0
					var fy := 0.2 + fx * 0.6 + sin(t * 4.5 + float(i) * 1.9) * 0.16
					pts.append(Vector2(x + fx * w, y + clampf(fy, 0.1, 0.9) * h))
				draw_polyline(pts, Color(c1.r, c1.g, c1.b, 0.88), 2.5)
				draw_circle(pts[pts.size() - 1], 4.0, Color(1.0, 0.85, 0.85, 0.95))

			"beacon_404":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var pulse := 0.5 + 0.5 * sin(t * 4.4)
				draw_circle(center, minf(w, h) * (0.28 + 0.18 * pulse), Color(c1.r, c1.g, c1.b, 0.34 * pulse))
				draw_arc(center, minf(w, h) * (0.42 * (0.5 + 0.5 * pulse)), t, t + PI * 0.7, 10, Color(c1.r, c1.g, c1.b, 0.85), 3.0)
				draw_circle(center, 6.0, Color(1.0, 0.8, 0.82, 0.92 * pulse + 0.08))

			"gpu_fan":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r := minf(w, h) * 0.36
				draw_arc(center, r, 0.0, TAU, 18, Color(c1.r, c1.g, c1.b, 0.55), 2.0)
				for i in 4:
					var a := t * 3.0 + float(i) * PI * 0.5
					draw_line(center, center + Vector2(cos(a), sin(a)) * r, Color(c1.r, c1.g, c1.b, 0.78), 3.0)

			"holo_cube":
				var center := Vector2(x + w * 0.5, y + h * 0.5 + sin(t * 2.2) * 5.0)
				var r := minf(w, h) * 0.32
				var pts := PackedVector2Array([
					center + Vector2(0.0, -r),
					center + Vector2(r, 0.0),
					center + Vector2(0.0, r),
					center + Vector2(-r, 0.0),
					center + Vector2(0.0, -r),
				])
				draw_colored_polygon(pts.slice(0, 4), Color(c1.r, c1.g, c1.b, 0.24))
				draw_polyline(pts, Color(c1.r, c1.g, c1.b, 0.86), 2.0)


# ──────────────────────────────────────────────────────────────────────────────
# HYBRID-A PROXIMITY SLIDING DOORS & RESTRAINED OFFICE ANIMATIONS
# ──────────────────────────────────────────────────────────────────────────────

func _draw_sliding_doors() -> void:
	const INK := Color(0.09, 0.11, 0.14, 0.96)
	const STEEL_FRAME := Color(0.30, 0.35, 0.40, 0.98)
	const STEEL_HI := Color(0.49, 0.56, 0.62, 0.96)
	const STEEL_DARK := Color(0.18, 0.22, 0.26, 0.96)
	const TRACK_COL := Color(0.24, 0.27, 0.31, 0.92)
	const GLASS_FILL := Color(0.45, 0.64, 0.68, 0.84)
	const GLASS_HI := Color(0.68, 0.84, 0.88, 0.56)
	const GLASS_SHEEN := Color(0.86, 0.96, 0.98, 0.38)
	const SHADOW_COL := Color(0.05, 0.06, 0.09, 0.32)

	for i in _doors.size():
		var d: Dictionary = _doors[i]
		var x: float = float(d.get("x", 0.0))
		var y: float = float(d.get("y", 0.0))
		var w: float = float(d.get("w", 272.0))
		var h: float = float(d.get("h", 48.0))
		var axis: String = str(d.get("axis", "h"))
		var open_amt: float = _door_open[i] if i < _door_open.size() else 0.0
		var is_active: bool = open_amt > 0.04
		var led_col: Color = Color(0.24, 0.95, 0.56, 0.95) if is_active else Color(0.32, 0.80, 0.88, 0.88)

		if axis == "h":
			# Brushed metal threshold & recessed guide track across doorway
			draw_rect(Rect2(x, y + h - 10.0, w, 10.0), TRACK_COL)
			draw_line(Vector2(x, y + h - 6.0), Vector2(x + w, y + h - 6.0), INK, 2.0)
			draw_line(Vector2(x, y + h - 10.0), Vector2(x + w, y + h - 10.0), STEEL_HI, 1.0)
			draw_line(Vector2(x, y + h - 1.0), Vector2(x + w, y + h - 1.0), INK, 1.5)

			var half_w: float = w * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_w - 10.0)
			var vis_w: float = maxf(10.0, half_w - retract)
			var leaf_y: float = y + 6.0
			var leaf_h: float = maxf(24.0, h - 10.0)

			# Left & Right pocket-sliding frosted glass leaves
			for side in 2:
				var lx: float = x if side == 0 else (x + w - vis_w)
				var lr := Rect2(lx, leaf_y, vis_w, leaf_h)
				# Grounded soft cast shadow & faint cool frosted-glass floor sheen
				draw_rect(Rect2(lx + 2.0, leaf_y + leaf_h, vis_w, 12.0), SHADOW_COL)
				draw_rect(Rect2(lx + 4.0, leaf_y + leaf_h + 2.0, maxf(2.0, vis_w - 8.0), 16.0), Color(0.42, 0.68, 0.72, 0.14 * (1.0 - open_amt * 0.6)))
				# Outer brushed steel frame
				draw_rect(lr, STEEL_FRAME)
				# Top bevel cap
				draw_rect(Rect2(lx + 1.0, leaf_y + 1.0, maxf(2.0, vis_w - 2.0), 6.0), STEEL_HI)
				# Inner frosted teal glass pane (when wide enough)
				if vis_w > 18.0:
					var gx := lx + 6.0
					var gw := vis_w - 12.0
					var gy := leaf_y + 9.0
					var gh := maxf(8.0, leaf_h - 15.0)
					draw_rect(Rect2(gx, gy, gw, gh), GLASS_FILL)
					draw_rect(Rect2(gx, gy, gw, minf(4.0, gh * 0.35)), GLASS_HI)
					# Diagonal frosted specular sheen clipped inside pane
					var sheen_x := gx + gw * 0.25
					while sheen_x < gx + gw - 10.0:
						draw_line(Vector2(sheen_x, gy + gh - 2.0), Vector2(minf(gx + gw - 2.0, sheen_x + 12.0), gy + 2.0), GLASS_SHEEN, 3.0)
						sheen_x += 34.0
					draw_rect(Rect2(gx, gy, gw, gh), STEEL_DARK, false, 1.5)
				# Meeting-edge stainless pull handle & rubber bumper seal
				var seam_x := (lx + vis_w - 6.0) if side == 0 else (lx + 2.0)
				draw_rect(Rect2(seam_x, leaf_y + 10.0, 4.0, maxf(6.0, leaf_h - 16.0)), STEEL_HI)
				draw_rect(lr, INK, false, 2.0)

			# Wall-jamb motion-sensor pods with glowing status LED
			for jx in [x - 8.0, x + w + 2.0]:
				draw_rect(Rect2(jx, y + 4.0, 6.0, 12.0), STEEL_DARK)
				draw_rect(Rect2(jx, y + 4.0, 6.0, 12.0), INK, false, 1.2)
				draw_circle(Vector2(jx + 3.0, y + 10.0), 5.5, Color(led_col.r, led_col.g, led_col.b, 0.22))
				draw_rect(Rect2(jx + 1.5, y + 8.5, 3.0, 3.0), led_col)
		else:
			# Vertical E/W doorway sliding glass leaves
			draw_rect(Rect2(x + w * 0.5 - 5.0, y, 10.0, h), TRACK_COL)
			draw_line(Vector2(x + w * 0.5, y), Vector2(x + w * 0.5, y + h), INK, 2.0)
			draw_line(Vector2(x + w * 0.5 - 5.0, y), Vector2(x + w * 0.5 - 5.0, y + h), STEEL_HI, 1.0)

			var half_h: float = h * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_h - 10.0)
			var vis_h: float = maxf(10.0, half_h - retract)
			var leaf_x: float = x + 6.0
			var leaf_w: float = maxf(24.0, w - 12.0)

			for side in 2:
				var ly: float = y if side == 0 else (y + h - vis_h)
				var lr := Rect2(leaf_x, ly, leaf_w, vis_h)
				draw_rect(Rect2(leaf_x + leaf_w, ly + 3.0, 10.0, vis_h), SHADOW_COL)
				draw_rect(lr, STEEL_FRAME)
				draw_rect(Rect2(leaf_x + 1.0, ly + 1.0, 5.0, maxf(2.0, vis_h - 2.0)), STEEL_HI)
				if vis_h > 18.0:
					var gx := leaf_x + 8.0
					var gw := maxf(8.0, leaf_w - 15.0)
					var gy := ly + 6.0
					var gh := vis_h - 12.0
					draw_rect(Rect2(gx, gy, gw, gh), GLASS_FILL)
					draw_rect(Rect2(gx, gy, minf(4.0, gw * 0.35), gh), GLASS_HI)
					var sheen_y := gy + 10.0
					while sheen_y < gy + gh - 8.0:
						draw_line(Vector2(gx + 2.0, sheen_y), Vector2(gx + gw - 2.0, minf(gy + gh - 2.0, sheen_y + 10.0)), GLASS_SHEEN, 2.5)
						sheen_y += 32.0
					draw_rect(Rect2(gx, gy, gw, gh), STEEL_DARK, false, 1.5)
				var seam_y := (ly + vis_h - 6.0) if side == 0 else (ly + 2.0)
				draw_rect(Rect2(leaf_x + 8.0, seam_y, maxf(6.0, leaf_w - 16.0), 4.0), STEEL_HI)
				draw_rect(lr, INK, false, 2.0)

			for jy in [y - 8.0, y + h + 2.0]:
				draw_rect(Rect2(x + 6.0, jy, 12.0, 6.0), STEEL_DARK)
				draw_rect(Rect2(x + 6.0, jy, 12.0, 6.0), INK, false, 1.2)
				draw_circle(Vector2(x + 12.0, jy + 3.0), 5.5, Color(led_col.r, led_col.g, led_col.b, 0.22))
				draw_rect(Rect2(x + 10.5, jy + 1.5, 3.0, 3.0), led_col)


func _draw_crt_terminal_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	# Subtle restrained CRT display inside bezel + scrolling terminal code lines + tiny keyboard bounce
	var flick := 0.86 + 0.10 * sin(t * 5.2) + 0.04 * sin(t * 19.0)
	draw_rect(Rect2(x, y, w, h), Color(c1.r * 0.14, c1.g * 0.22, c1.b * 0.20, 0.78))
	draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.24 * flick))

	# Scrolling tiny code lines inside monitor screen
	var line_count := maxi(3, int(h / 4.0))
	var scroll_idx := int(floor(t * 2.2))
	for row in line_count:
		var ly := y + 2.0 + float(row) * (h - 3.0) / float(line_count)
		var hash_v := fposmod(sin(float(row + scroll_idx) * 12.9898) * 43758.5453, 1.0)
		var lw := maxf(3.0, (w - 4.0) * (0.28 + 0.62 * hash_v))
		draw_rect(Rect2(x + 2.0, ly, lw, 1.5), Color(c1.r, c1.g, c1.b, 0.72 * flick))

	# Blinking cursor on bottom row
	if fposmod(t * 2.4, 1.0) < 0.55:
		draw_rect(Rect2(x + 3.0, y + h - 3.5, 3.0, 2.0), Color(0.88, 1.0, 0.94, 0.88))

	# Moving faint scanline bar
	var scan_y := y + fposmod(t * 10.0, maxf(3.0, h - 1.0))
	draw_rect(Rect2(x, scan_y, w, 1.4), Color(c1.r, c1.g, c1.b, 0.42))

	# Very subtle, dialed-back screen glow spill immediately in front of monitor (keyboard edge)
	draw_rect(Rect2(x - 3.0, y + h + 1.0, w + 6.0, 7.0), Color(c1.r, c1.g, c1.b, 0.085 * flick))


func _draw_crt_smoke_glitch(x: float, y: float, w: float, h: float, t: float, c1: Color, c2: Color) -> void:
	# Flickering damaged CRT warning screen + crisp intermittent orange sparks + curling smoke wisps
	var burst := 0.5 + 0.5 * sin(t * 6.5 + sin(t * 17.0) * 1.4)
	draw_rect(Rect2(x, y, w, h), Color(0.14, 0.09, 0.08, 0.80))
	draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.34 * burst))
	# Horizontal glitch tear lines
	for g in 2:
		var gy := y + fposmod(t * (13.0 + float(g) * 7.0) + float(g) * 5.0, maxf(3.0, h - 2.0))
		draw_rect(Rect2(x + 1.0, gy, maxf(2.0, w - 2.0), 1.6), Color(c2.r, c2.g, c2.b, 0.78 * burst))

	# Soft localized warm reflection on desk directly below damaged CRT
	draw_circle(Vector2(x + w * 0.5, y + h + 4.0), maxf(10.0, w * 0.55), Color(c1.r, c1.g, c1.b, 0.09 * burst))

	# Intermittent tiny electric sparks
	var spark_cycle := fposmod(t * 1.35, 1.0)
	if spark_cycle < 0.24:
		var sp_u := spark_cycle / 0.24
		var orig := Vector2(x + w * 0.65, y + h * 0.35)
		for k in 3:
			var ang := -2.4 + float(k) * 0.85 + sin(floor(t * 1.35) * 4.7 + float(k)) * 0.4
			var dist := (5.0 + float(k) * 3.0) * sp_u
			var p0 := orig + Vector2(cos(ang), sin(ang)) * (dist * 0.4)
			var p1 := orig + Vector2(cos(ang), sin(ang)) * (dist + 4.0)
			draw_line(p0, p1, Color(1.0, 0.86, 0.38, 0.92 * (1.0 - sp_u)), 1.6)

	# Rising curling translucent gray-ink smoke wisps
	var smoke_orig := Vector2(x + w * 0.52, y + 1.0)
	for i in 5:
		var u := fposmod(t * 0.34 + float(i) * 0.2, 1.0)
		var drift_x := sin(t * 1.8 + float(i) * 2.1) * (4.0 + u * 7.0) + u * 5.0
		var sy := smoke_orig.y - u * 34.0
		var r := 3.5 + u * 8.5
		var alpha := sin(u * PI) * 0.26
		draw_circle(Vector2(smoke_orig.x + drift_x, sy), r, Color(0.68, 0.71, 0.75, alpha))
		draw_circle(Vector2(smoke_orig.x + drift_x - 1.5, sy - 1.0), r * 0.6, Color(0.84, 0.87, 0.90, alpha * 0.7))


func _draw_water_cooler_bubbles(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	# Subtle rising air bubbles + cool meniscus glint inside translucent water cooler jug
	var shimmer := 0.7 + 0.3 * sin(t * 2.4)
	draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.14 * shimmer))
	for i in 3:
		var u := fposmod(t * 0.42 + float(i) * 0.33, 1.0)
		var bx := x + w * (0.28 + float(i) * 0.22) + sin(t * 3.0 + float(i) * 2.0) * 2.2
		var by := y + h - 2.0 - u * maxf(4.0, h - 4.0)
		var alpha := sin(u * PI) * 0.62
		draw_circle(Vector2(bx, by), 1.4 + float(i % 2) * 0.6, Color(0.88, 0.97, 1.0, alpha))


func _draw_copier_scanner(x: float, y: float, w: float, h: float, t: float, c1: Color, c2: Color) -> void:
	# Sweeping green-cyan scanner light bar + status indicator LEDs on office copier
	var sweep := 0.5 - 0.5 * cos(t * 1.9)
	var sx := x + 2.0 + sweep * maxf(4.0, w - 10.0)
	draw_rect(Rect2(sx, y, 6.0, h), Color(c1.r, c1.g, c1.b, 0.48))
	draw_rect(Rect2(sx + 2.0, y, 2.0, h), Color(0.92, 1.0, 0.98, 0.72))
	# Blinking panel status LEDs right of scanner glass
	var led_on := sin(t * 4.5) > 0.0
	draw_rect(Rect2(x + w - 9.0, y + h + 3.0, 3.0, 2.5), Color(c1.r, c1.g, c1.b, 0.92 if led_on else 0.25))
	draw_rect(Rect2(x + w - 4.5, y + h + 3.0, 3.0, 2.5), Color(c2.r, c2.g, c2.b, 0.30 if led_on else 0.88))


func _draw_coffee_steam(x: float, y: float, w: float, h: float, t: float) -> void:
	var cx := x + w * 0.5
	var base_y := y + h * 0.5
	for i in 3:
		var u := fposmod(t * 0.45 + float(i) * 0.33, 1.0)
		var sx := cx + sin(t * 2.4 + float(i) * 2.2) * (2.5 + u * 3.5)
		var sy := base_y - u * 18.0
		var alpha := sin(u * PI) * 0.32
		draw_circle(Vector2(sx, sy), 2.2 + u * 4.2, Color(0.94, 0.93, 0.90, alpha))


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
				_draw_crt_terminal_hybrid(_get_quad(item, x, y, w, h), t, c1, item)

			"crt_smoke_glitch":
				_draw_crt_smoke_glitch(_get_quad(item, x, y, w, h), t, c1, c2)

			"water_cooler_bubbles":
				_draw_water_cooler_bubbles(x, y, w, h, t, c1)

			"copier_scanner":
				_draw_copier_scanner(x, y, w, h, t, c1, c2)

			"coffee_steam":
				_draw_coffee_steam(x, y, w, h, t)

			"server_rack_leds_hybrid":
				_draw_server_rack_leds_hybrid(x, y, w, h, t, c1, c2)

			"cryo_tank_hybrid":
				_draw_cryo_tank_hybrid(x, y, w, h, t, c1)

			"floor_fan_hybrid":
				_draw_floor_fan_hybrid(x, y, w, h, t, c1)

			"fiber_channel_hybrid":
				_draw_fiber_channel_hybrid(x, y, w, h, t, c1, str(item.get("axis", "h")))

			"tape_reels_hybrid":
				_draw_tape_reels_hybrid(x, y, w, h, t, c1)

			"hallway_fluorescent":
				var pulse := 0.84 + 0.16 * sin(t * 2.4)
				if fposmod(t, 11.5) > 11.34:
					pulse *= 0.42
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.11 * pulse))
				draw_rect(Rect2(x + w * 0.18, y + h * 0.25, w * 0.64, h * 0.5), Color(0.92, 0.98, 1.0, 0.08 * pulse))

			"crt_flicker":
				_draw_crt_flicker(_get_quad(item, x, y, w, h), t, c1)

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

			"burn_barrel_fire":
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var r_base := minf(w, h) * 0.34
				var flick := 0.78 + 0.22 * sin(t * 7.5 + sin(t * 3.1))
				draw_circle(center, r_base * 1.25 * flick, Color(c1.r, c1.g, c1.b, 0.22 * flick))
				for i in 3:
					var ang := t * 2.2 + float(i) * TAU / 3.0
					var fp := center + Vector2(cos(ang) * r_base * 0.28, sin(ang) * r_base * 0.22 - 2.0)
					draw_circle(fp, r_base * (0.48 - float(i) * 0.08) * flick, Color(c1.r, c1.g, c1.b, 0.62))
				draw_circle(center + Vector2(sin(t * 6.0) * 1.5, -2.0), r_base * 0.26 * flick, Color(c2.r, c2.g, c2.b, 0.78))
				for i in 4:
					var su := fposmod(t * 0.55 + float(i) * 0.25, 1.0)
					var sx := center.x + sin(t * 3.0 + float(i) * 2.1) * r_base * 0.7
					var sy := center.y - su * (h * 0.95)
					draw_rect(Rect2(sx - 1.5, sy - 1.5, 3.0, 3.0), Color(c2.r, c2.g, c2.b, 0.88 * (1.0 - su)))

			"microwave_hum":
				var pulse := 0.65 + 0.35 * sin(t * 8.0)
				if fposmod(t, 4.7) > 4.45:
					pulse *= 0.45
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.34 * pulse))
				var sy := y + fposmod(t * 14.0, maxf(4.0, h))
				draw_line(Vector2(x + 1.0, sy), Vector2(x + w - 1.0, sy), Color(0.86, 1.0, 0.84, 0.42 * pulse), 1.5)
				draw_rect(Rect2(x, y, w, h), Color(0.10, 0.14, 0.12, 0.65), false, 1.2)

			"holo_crystal_orbit":
				# MMC-3D Quantum Crystal Core: cyan pulse + 2 tilted rotating magenta orbital rings
				var center := Vector2(x + w * 0.5, y + h * 0.5)
				var rx := w * 0.44
				var ry := h * 0.24
				var pulse := 0.72 + 0.28 * sin(t * 2.4)
				draw_circle(center, minf(w, h) * 0.26, Color(c1.r, c1.g, c1.b, 0.18 * pulse))
				for ring_idx in 2:
					var tilt := 0.42 if ring_idx == 0 else -0.46
					var pts := PackedVector2Array()
					for s in 25:
						var a := float(s) / 24.0 * TAU + t * (1.2 if ring_idx == 0 else -1.0)
						var lx := cos(a) * rx
						var ly := sin(a) * ry
						var px := center.x + lx * cos(tilt) - ly * sin(tilt)
						var py := center.y + lx * sin(tilt) + ly * cos(tilt)
						pts.append(Vector2(px, py))
					draw_polyline(pts, Color(c2.r, c2.g, c2.b, 0.78 * pulse), 2.2)
					var orb := pts[0]
					draw_circle(orb, 3.5, Color(1.0, 0.78, 0.94, 0.94))

			"holo_cloud_lightning":
				# MMC-3D Floating Wireframe Holo-Cloud: pulsing cyan pad glow + jagged crackling cyan lightning arcs
				var cx := x + w * 0.5
				var pulse := 0.68 + 0.32 * sin(t * 3.4)
				draw_circle(Vector2(cx, y + h * 0.82), w * 0.34, Color(c1.r, c1.g, c1.b, 0.18 * pulse))
				for bolt in 2:
					var bx := cx + (-w * 0.14 if bolt == 0 else w * 0.14)
					var j1 := sin(t * 14.0 + float(bolt) * 3.1) * 5.0
					var j2 := cos(t * 17.0 + float(bolt) * 2.3) * 5.0
					var pts := PackedVector2Array([
						Vector2(bx, y + h * 0.18),
						Vector2(bx + j1, y + h * 0.42),
						Vector2(bx - j2 * 0.8, y + h * 0.64),
						Vector2(bx + j1 * 0.4, y + h * 0.82),
					])
					draw_polyline(pts, Color(0.68, 0.98, 1.0, 0.85 * pulse), 2.0)

			"cloud_stream_floor":
				# MMC-3D flowing cyan/white/magenta binary bit-stream channels embedded in the floor
				var axis: String = str(item.get("axis", "h"))
				var step := 68.0
				var lanes := 5
				if axis == "h":
					var lane_h := h / float(lanes)
					for l in lanes:
						var is_mag := (l == 0 or l == lanes - 1)
						var spd := (92.0 + float(l % 3) * 26.0) * (1.0 if l % 2 == 0 else -1.0)
						var off := fposmod(t * spd + float(l) * 19.0, step)
						var ly := y + (float(l) + 0.5) * lane_h - 1.5
						var lc := c2 if is_mag else (Color(0.88, 0.98, 1.0) if l == 2 else c1)
						var px := x + off
						while px < x + w - 26.0:
							var seg_w := 18.0 + float((int(px) + l * 7) % 16)
							draw_rect(Rect2(px, ly, minf(seg_w, x + w - px - 4.0), 3.0), Color(lc.r, lc.g, lc.b, 0.72))
							px += step
				else:
					var lane_w := w / float(lanes)
					for l in lanes:
						var is_mag := (l == 0 or l == lanes - 1)
						var spd := (92.0 + float(l % 3) * 26.0) * (1.0 if l % 2 == 0 else -1.0)
						var off := fposmod(t * spd + float(l) * 19.0, step)
						var lx := x + (float(l) + 0.5) * lane_w - 1.5
						var lc := c2 if is_mag else (Color(0.88, 0.98, 1.0) if l == 2 else c1)
						var py := y + off
						while py < y + h - 26.0:
							var seg_h := 18.0 + float((int(py) + l * 7) % 16)
							draw_rect(Rect2(lx, py, 3.0, minf(seg_h, y + h - py - 4.0)), Color(lc.r, lc.g, lc.b, 0.72))
							py += step

			"bio_stasis_bubble":
				# MMC-3D Biom 7 cyan-turquoise stasis cylinder fluid shimmer & rising bubbles
				var glow := 0.62 + 0.28 * sin(t * 2.2)
				draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.22 * glow))
				for i in 5:
					var u := fposmod(t * 0.42 + float(i) * 0.21, 1.0)
					var bx := x + 4.0 + fposmod(float(i) * 13.0 + sin(t * 1.4 + float(i)) * 3.0, maxf(6.0, w - 8.0))
					var by := y + h - u * h
					draw_circle(Vector2(bx, by), 2.2 + float(i % 2), Color(0.82, 1.0, 0.98, 0.74 * (1.0 - u)))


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

	const HAZARD_YEL := Color(0.86, 0.68, 0.16, 0.96)
	const AIRLOCK_PLATE := Color(0.24, 0.29, 0.35, 0.99)
	const AIRLOCK_RIB := Color(0.38, 0.44, 0.52, 0.96)
	const AIRLOCK_PORT := Color(0.18, 0.56, 0.68, 0.90)

	for i in _doors.size():
		var d: Dictionary = _doors[i]
		var x: float = float(d.get("x", 0.0))
		var y: float = float(d.get("y", 0.0))
		var w: float = float(d.get("w", 272.0))
		var h: float = float(d.get("h", 48.0))
		var axis: String = str(d.get("axis", "h"))
		var style: String = str(d.get("style", "glass"))
		var is_airlock: bool = (style == "airlock" or style == "rust_gate" or style == "kitchen_steel" or style == "bio_bulkhead")
		var has_hazard_lip: bool = (style == "airlock" or style == "rust_gate" or style == "bio_bulkhead")
		var open_amt: float = _door_open[i] if i < _door_open.size() else 0.0
		var is_active: bool = open_amt > 0.04

		# Per-style material palette (default = 01_buero glass / 02_server airlock)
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

		var led_col: Color = Color(0.24, 0.95, 0.56, 0.95) if is_active else led_idle

		if axis == "h":
			# Brushed metal threshold & recessed guide track across doorway
			draw_rect(Rect2(x, y + h - 10.0, w, 10.0), TRACK_COL)
			draw_line(Vector2(x, y + h - 6.0), Vector2(x + w, y + h - 6.0), INK, 2.0)
			draw_line(Vector2(x, y + h - 10.0), Vector2(x + w, y + h - 10.0), frame_hi, 1.0)
			draw_line(Vector2(x, y + h - 1.0), Vector2(x + w, y + h - 1.0), INK, 1.5)
			if is_airlock:
				var tx := x + 16.0
				while tx < x + w - 12.0:
					draw_rect(Rect2(tx, y + h - 8.0, 6.0, 2.0), Color(led_col.r, led_col.g, led_col.b, 0.65))
					tx += 28.0

			var half_w: float = w * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_w - 10.0)
			var vis_w: float = maxf(10.0, half_w - retract)
			var leaf_y: float = y + 6.0
			var leaf_h: float = maxf(24.0, h - 10.0)

			for side in 2:
				var lx: float = x if side == 0 else (x + w - vis_w)
				var lr := Rect2(lx, leaf_y, vis_w, leaf_h)
				draw_rect(Rect2(lx + 2.0, leaf_y + leaf_h, vis_w, 12.0), SHADOW_COL)
				if is_airlock:
					draw_rect(lr, plate_col)
					draw_rect(Rect2(lx + 1.0, leaf_y + 1.0, maxf(2.0, vis_w - 2.0), 6.0), frame_hi)
					draw_rect(Rect2(lx + 2.0, leaf_y + leaf_h - 5.0, maxf(2.0, vis_w - 4.0), 4.0), frame_dark)
					if vis_w > 22.0:
						draw_line(Vector2(lx + 4.0, leaf_y + 10.0), Vector2(lx + vis_w - 4.0, leaf_y + 10.0), rib_col, 2.0)
						draw_line(Vector2(lx + 4.0, leaf_y + leaf_h - 8.0), Vector2(lx + vis_w - 4.0, leaf_y + leaf_h - 8.0), rib_col, 2.0)
						var vx := lx + 10.0
						var vw := maxf(6.0, vis_w - 22.0)
						var vy := leaf_y + 13.0
						var vh := maxf(5.0, leaf_h - 24.0)
						draw_rect(Rect2(vx, vy, vw, vh), port_col)
						draw_rect(Rect2(vx, vy, vw, 2.0), GLASS_SHEEN)
						draw_rect(Rect2(vx, vy, vw, vh), INK, false, 1.5)
					var seam_x := (lx + vis_w - 7.0) if side == 0 else (lx + 1.0)
					draw_rect(Rect2(seam_x, leaf_y + 2.0, 6.0, leaf_h - 4.0), frame_dark)
					if has_hazard_lip:
						var hy := leaf_y + 4.0
						var toggle := 0
						while hy < leaf_y + leaf_h - 6.0:
							if toggle % 2 == 0:
								draw_rect(Rect2(seam_x + 1.0, hy, 4.0, minf(4.0, leaf_y + leaf_h - 4.0 - hy)), HAZARD_YEL)
							hy += 5.0
							toggle += 1
					else:
						draw_rect(Rect2(seam_x + 1.0, leaf_y + 6.0, 4.0, maxf(4.0, leaf_h - 12.0)), frame_hi)
					draw_rect(lr, INK, false, 2.0)
				else:
					draw_rect(Rect2(lx + 4.0, leaf_y + leaf_h + 2.0, maxf(2.0, vis_w - 8.0), 16.0), Color(glass_col.r, glass_col.g, glass_col.b, 0.14 * (1.0 - open_amt * 0.6)))
					draw_rect(lr, frame_col)
					draw_rect(Rect2(lx + 1.0, leaf_y + 1.0, maxf(2.0, vis_w - 2.0), 6.0), frame_hi)
					if vis_w > 18.0:
						var gx := lx + 6.0
						var gw := vis_w - 12.0
						var gy := leaf_y + 9.0
						var gh := maxf(8.0, leaf_h - 15.0)
						draw_rect(Rect2(gx, gy, gw, gh), glass_col)
						draw_rect(Rect2(gx, gy, gw, minf(4.0, gh * 0.35)), glass_hi_col)
						var sheen_x := gx + gw * 0.25
						while sheen_x < gx + gw - 10.0:
							draw_line(Vector2(sheen_x, gy + gh - 2.0), Vector2(minf(gx + gw - 2.0, sheen_x + 12.0), gy + 2.0), GLASS_SHEEN, 3.0)
							sheen_x += 34.0
						draw_rect(Rect2(gx, gy, gw, gh), frame_dark, false, 1.5)
					var seam_x := (lx + vis_w - 6.0) if side == 0 else (lx + 2.0)
					draw_rect(Rect2(seam_x, leaf_y + 10.0, 4.0, maxf(6.0, leaf_h - 16.0)), frame_hi)
					draw_rect(lr, INK, false, 2.0)

			# Wall-jamb motion-sensor pods with glowing status LED
			for jx in [x - 8.0, x + w + 2.0]:
				draw_rect(Rect2(jx, y + 4.0, 6.0, 12.0), frame_dark)
				draw_rect(Rect2(jx, y + 4.0, 6.0, 12.0), INK, false, 1.2)
				draw_circle(Vector2(jx + 3.0, y + 10.0), 5.5, Color(led_col.r, led_col.g, led_col.b, 0.24))
				draw_rect(Rect2(jx + 1.5, y + 8.5, 3.0, 3.0), led_col)
		else:
			# Vertical E/W doorway sliding leaves
			draw_rect(Rect2(x + w * 0.5 - 5.0, y, 10.0, h), TRACK_COL)
			draw_line(Vector2(x + w * 0.5, y), Vector2(x + w * 0.5, y + h), INK, 2.0)
			draw_line(Vector2(x + w * 0.5 - 5.0, y), Vector2(x + w * 0.5 - 5.0, y + h), frame_hi, 1.0)
			if is_airlock:
				var ty := y + 16.0
				while ty < y + h - 12.0:
					draw_rect(Rect2(x + w * 0.5 - 3.0, ty, 2.0, 6.0), Color(led_col.r, led_col.g, led_col.b, 0.65))
					ty += 28.0

			var half_h: float = h * 0.5
			var retract: float = clampf(open_amt, 0.0, 1.0) * (half_h - 10.0)
			var vis_h: float = maxf(10.0, half_h - retract)
			var leaf_x: float = x + 6.0
			var leaf_w: float = maxf(24.0, w - 12.0)

			for side in 2:
				var ly: float = y if side == 0 else (y + h - vis_h)
				var lr := Rect2(leaf_x, ly, leaf_w, vis_h)
				draw_rect(Rect2(leaf_x + leaf_w, ly + 3.0, 10.0, vis_h), SHADOW_COL)
				if is_airlock:
					draw_rect(lr, plate_col)
					draw_rect(Rect2(leaf_x + 1.0, ly + 1.0, 5.0, maxf(2.0, vis_h - 2.0)), frame_hi)
					draw_rect(Rect2(leaf_x + leaf_w - 5.0, ly + 2.0, 4.0, maxf(2.0, vis_h - 4.0)), frame_dark)
					if vis_h > 22.0:
						draw_line(Vector2(leaf_x + 9.0, ly + 4.0), Vector2(leaf_x + 9.0, ly + vis_h - 4.0), rib_col, 2.0)
						var vx := leaf_x + 12.0
						var vw := maxf(5.0, leaf_w - 20.0)
						var vy := ly + 10.0
						var vh := maxf(6.0, vis_h - 22.0)
						draw_rect(Rect2(vx, vy, vw, vh), port_col)
						draw_rect(Rect2(vx, vy, 2.0, vh), GLASS_SHEEN)
						draw_rect(Rect2(vx, vy, vw, vh), INK, false, 1.5)
					var seam_y := (ly + vis_h - 7.0) if side == 0 else (ly + 1.0)
					draw_rect(Rect2(leaf_x + 2.0, seam_y, leaf_w - 4.0, 6.0), frame_dark)
					if has_hazard_lip:
						var hx := leaf_x + 4.0
						var toggle := 0
						while hx < leaf_x + leaf_w - 6.0:
							if toggle % 2 == 0:
								draw_rect(Rect2(hx, seam_y + 1.0, minf(4.0, leaf_x + leaf_w - 4.0 - hx), 4.0), HAZARD_YEL)
							hx += 5.0
							toggle += 1
					else:
						draw_rect(Rect2(leaf_x + 6.0, seam_y + 1.0, maxf(4.0, leaf_w - 12.0), 4.0), frame_hi)
					draw_rect(lr, INK, false, 2.0)
				else:
					draw_rect(lr, frame_col)
					draw_rect(Rect2(leaf_x + 1.0, ly + 1.0, 5.0, maxf(2.0, vis_h - 2.0)), frame_hi)
					if vis_h > 18.0:
						var gx := leaf_x + 8.0
						var gw := maxf(8.0, leaf_w - 15.0)
						var gy := ly + 6.0
						var gh := vis_h - 12.0
						draw_rect(Rect2(gx, gy, gw, gh), glass_col)
						draw_rect(Rect2(gx, gy, minf(4.0, gw * 0.35), gh), glass_hi_col)
						var sheen_y := gy + 10.0
						while sheen_y < gy + gh - 8.0:
							draw_line(Vector2(gx + 2.0, sheen_y), Vector2(gx + gw - 2.0, minf(gy + gh - 2.0, sheen_y + 10.0)), GLASS_SHEEN, 2.5)
							sheen_y += 32.0
						draw_rect(Rect2(gx, gy, gw, gh), frame_dark, false, 1.5)
					var seam_y := (ly + vis_h - 6.0) if side == 0 else (ly + 2.0)
					draw_rect(Rect2(leaf_x + 8.0, seam_y, maxf(6.0, leaf_w - 16.0), 4.0), frame_hi)
					draw_rect(lr, INK, false, 2.0)

			for jy in [y - 8.0, y + h + 2.0]:
				draw_rect(Rect2(x + 6.0, jy, 12.0, 6.0), frame_dark)
				draw_rect(Rect2(x + 6.0, jy, 12.0, 6.0), INK, false, 1.2)
				draw_circle(Vector2(x + 12.0, jy + 3.0), 5.5, Color(led_col.r, led_col.g, led_col.b, 0.24))
				draw_rect(Rect2(x + 10.5, jy + 1.5, 3.0, 3.0), led_col)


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
	var poly := PackedVector2Array([
		_quad_pt(q, u0, v0),
		_quad_pt(q, u1, v0),
		_quad_pt(q, u1, v1),
		_quad_pt(q, u0, v1),
	])
	draw_colored_polygon(poly, col)


func _draw_crt_flicker(q: PackedVector2Array, t: float, c1: Color) -> void:
	var flick := 0.80 + 0.14 * sin(t * 6.8) + 0.06 * sin(t * 21.0)
	draw_colored_polygon(q, Color(c1.r, c1.g, c1.b, 0.16 * flick))
	var sv := fposmod(t * 0.42, 0.90)
	_draw_quad_subrect(q, 0.0, sv, 1.0, minf(1.0, sv + 0.09), Color(c1.r, c1.g, c1.b, 0.34 * flick))
	_draw_quad_subrect(q, 0.0, sv + 0.025, 1.0, minf(1.0, sv + 0.06), Color(0.92, 1.0, 0.98, 0.20 * flick))
	# Occasional horizontal sync jitter bar
	if fposmod(t * 1.1, 1.0) > 0.86:
		var jv := fposmod(t * 3.7, 0.82) + 0.06
		_draw_quad_subrect(q, 0.04, jv, 0.96, minf(0.98, jv + 0.06), Color(c1.r, c1.g, c1.b, 0.46))


func _draw_crt_terminal_hybrid(q: PackedVector2Array, t: float, c1: Color, _item: Dictionary) -> void:
	# Perspective-accurate, glass-integrated CRT/LCD display clipped strictly inside the baked bezel
	var qw := q[0].distance_to(q[1])
	var qh := q[0].distance_to(q[3])
	var flick := 0.88 + 0.08 * sin(t * 5.2) + 0.04 * sin(t * 19.0)

	# Compact appliance status LCD (e.g. espresso machine 8x4 px): minimal pulsing status bar
	if qh <= 6.5 or qw <= 10.0:
		draw_colored_polygon(q, Color(c1.r, c1.g, c1.b, 0.24 * flick))
		var prog := 0.35 + 0.42 * (0.5 + 0.5 * sin(t * 1.4))
		_draw_quad_subrect(q, 0.10, 0.28, prog, 0.72, Color(0.84, 1.0, 0.90, 0.72 * flick))
		if fposmod(t * 1.8, 1.0) < 0.55:
			_draw_quad_subrect(q, 0.80, 0.24, 0.94, 0.76, Color(0.92, 1.0, 0.95, 0.88))
		return

	# Translucent phosphor wash so baked CRT glass shading & inner bevel stay crisp and natural
	draw_colored_polygon(q, Color(c1.r * 0.07, c1.g * 0.14, c1.b * 0.12, 0.24))
	draw_colored_polygon(q, Color(c1.r, c1.g, c1.b, 0.17 * flick))

	# Subtle top inner-glass reflection highlight
	_draw_quad_subrect(q, 0.05, 0.04, 0.72, 0.13, Color(0.92, 1.0, 0.98, 0.09))

	# Perspective-sheared scrolling terminal code lines strictly inside inner glass margins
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
			# Active typing line + crisp blinking terminal cursor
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
			# Occasional secondary code token separated by a small space on wider monitors
			if qw >= 22.0 and seg_end < 0.68 and h2 < 0.45:
				var tok_start := seg_end + 0.06
				var tok_end := minf(u_max, tok_start + 0.14 + 0.14 * h2)
				_draw_quad_subrect(q, tok_start, rv0, tok_end, rv1, Color(c1.r, c1.g, c1.b, 0.48 * flick))

	# Moving soft CRT raster scanline bar aligned to exact quad slant
	var scan_v := fposmod(t * 0.46, 0.88)
	_draw_quad_subrect(q, 0.0, scan_v, 1.0, minf(1.0, scan_v + 0.11), Color(c1.r, c1.g, c1.b, 0.25 * flick))
	_draw_quad_subrect(q, 0.0, scan_v + 0.03, 1.0, minf(1.0, scan_v + 0.07), Color(0.90, 1.0, 0.96, 0.18 * flick))


func _draw_pixel_wisp(pos: Vector2, half_sz: float, col_outer: Color, col_inner: Color) -> void:
	# Soft stepped pixel-art puff (cross silhouette) — blends natively with pixel art instead of smooth vector discs
	var px := roundf(pos.x)
	var py := roundf(pos.y)
	var s := maxf(1.5, roundf(half_sz))
	var arm := maxf(1.0, roundf(s * 0.65))
	draw_rect(Rect2(px - s, py - arm, s * 2.0, arm * 2.0), col_outer)
	draw_rect(Rect2(px - arm, py - s, arm * 2.0, s * 2.0), col_outer)
	var core := maxf(1.0, roundf(s * 0.55))
	draw_rect(Rect2(px - core, py - core - 0.5, core * 2.0, core * 1.8), col_inner)


func _draw_crt_smoke_glitch(q: PackedVector2Array, t: float, c1: Color, c2: Color) -> void:
	# Preserves baked shattered glass hole underneath; adds perspective-aligned short-circuit flicker,
	# sharp electric sparks from the smash hole, and delicate pixel-art curling smoke wisps
	var raw_burst := 0.5 + 0.5 * sin(t * 6.2 + sin(t * 17.3) * 1.5)
	var burst := pow(raw_burst, 1.55)

	# Translucent short-circuit amber glow inside the tilted glass (NEVER obscures baked smashed hole!)
	draw_colored_polygon(q, Color(c1.r, c1.g, c1.b, 0.04 + 0.22 * burst))

	# Intermittent perspective-sheared glitch tear strips along the CRT tilt
	if burst > 0.22:
		for g in 2:
			var gv := fposmod(t * (0.95 + float(g) * 0.55) + float(g) * 0.43, 0.84) + 0.04
			var gu0 := 0.04 + 0.10 * fposmod(sin(floor(t * 9.0 + float(g) * 5.0) * 19.7) * 437.5, 1.0)
			var gu1 := minf(0.96, gu0 + 0.55 + 0.35 * burst)
			_draw_quad_subrect(q, gu0, gv, gu1, minf(0.96, gv + 0.10), Color(c2.r, c2.g, c2.b, 0.64 * burst))

	# Intermittent crisp electric sparks shooting directly from the smashed glass hole center
	var spark_cycle := fposmod(t * 1.45, 1.0)
	if spark_cycle < 0.34:
		var sp_u := spark_cycle / 0.34
		var hole_pos := _quad_pt(q, 0.50, 0.52)
		if sp_u < 0.26:
			var fl := 1.0 - sp_u / 0.26
			draw_rect(Rect2(roundf(hole_pos.x) - 2.0, roundf(hole_pos.y) - 2.0, 4.0, 4.0), Color(1.0, 0.84, 0.32, 0.55 * fl))
			draw_rect(Rect2(roundf(hole_pos.x) - 1.0, roundf(hole_pos.y) - 1.0, 2.0, 2.0), Color(1.0, 0.98, 0.82, 0.95 * fl))
		var seed_k: float = floorf(t * 1.45)
		for k in 4:
			var ang := -2.35 + float(k) * 0.72 + sin(seed_k * 4.7 + float(k) * 2.3) * 0.35
			var dist := (4.0 + float(k % 3) * 3.8) * sp_u
			var grav := Vector2(0.0, 6.0 * sp_u * sp_u)
			var dir_v := Vector2(cos(ang), sin(ang))
			var p0 := hole_pos + dir_v * (dist * 0.4) + grav * 0.4
			var p1 := hole_pos + dir_v * (dist + 4.4) + grav
			var fade := 1.0 - sp_u
			draw_line(p0, p1, Color(c2.r, c2.g, c2.b, 0.94 * fade), 1.5)
			draw_line(p0, p0.lerp(p1, 0.50), Color(1.0, 0.98, 0.84, 0.96 * fade), 1.0)
			draw_rect(Rect2(roundf(p1.x) - 0.8, roundf(p1.y) - 0.8, 1.8, 1.8), Color(1.0, 0.95, 0.65, 0.92 * fade))

	# Delicate stepped pixel-art curling smoke wisps rising from upper edge of the smashed CRT glass
	var smoke_orig := _quad_pt(q, 0.52, 0.16)
	for i in 4:
		var u := fposmod(t * 0.32 + float(i) * 0.25, 1.0)
		var drift_x := sin(t * 1.7 + float(i) * 2.1) * (2.2 + u * 4.2) + u * 3.0
		var sy := smoke_orig.y - u * 26.0
		var sz := 2.0 + u * 3.6
		var alpha := sin(u * PI) * 0.20
		_draw_pixel_wisp(
			Vector2(smoke_orig.x + drift_x, sy),
			sz,
			Color(0.58, 0.62, 0.68, alpha),
			Color(0.80, 0.84, 0.88, alpha * 0.75),
		)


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
	# Restrained multi-bay blade-server LED activity pips clipped strictly inside rack front glass
	var rows := clampi(int(round(h / 7.5)), 2, 7)
	var cols := clampi(int(round(w / 6.5)), 2, 5)
	var row_step := h / float(rows)
	var col_step := w / float(cols)
	for r in rows:
		var py := y + float(r) * row_step + row_step * 0.35
		for c in cols:
			var px := x + float(c) * col_step + col_step * 0.28
			var hval := sin(t * (2.6 + float((r + c) % 3) * 1.4) + float(r * 7 + c * 13))
			var is_alert := ((r * 3 + c) % 7 == 0)
			var lc := c2 if is_alert else c1
			var on := hval > (-0.15 if not is_alert else 0.35)
			if on:
				draw_rect(Rect2(px, py, 2.2, 1.6), Color(lc.r, lc.g, lc.b, 0.88))
				draw_rect(Rect2(px - 0.6, py - 0.5, 3.4, 2.6), Color(lc.r, lc.g, lc.b, 0.18))
			else:
				draw_rect(Rect2(px, py, 2.0, 1.4), Color(lc.r, lc.g, lc.b, 0.16))


func _draw_cryo_tank_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	# Subtle translucent chilled coolant shimmer + rising cryo micro-bubbles strictly inside sight glass
	var shimmer := 0.72 + 0.28 * sin(t * 2.0)
	draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.16 * shimmer))
	# Crisp horizontal meniscus glint near top of coolant column
	var men_y := y + 2.5 + sin(t * 2.6) * 0.8
	draw_rect(Rect2(x + 1.0, men_y, maxf(2.0, w - 2.0), 1.5), Color(0.84, 0.98, 1.0, 0.44 * shimmer))
	for i in 5:
		var u := fposmod(t * (0.34 + float(i % 2) * 0.12) + float(i) * 0.21, 1.0)
		var bx := x + w * (0.18 + float(i) * 0.16) + sin(t * 2.6 + float(i) * 1.9) * 1.6
		var by := y + h - 2.0 - u * maxf(4.0, h - 5.0)
		var alpha := sin(u * PI) * 0.68
		var rad := 1.2 + float(i % 2) * 0.6
		draw_circle(Vector2(bx, by), rad, Color(0.88, 0.99, 1.0, alpha))


func _draw_floor_fan_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	# Smooth rotating 5-blade industrial exhaust fan strictly inside dark circular floor air-handler shroud
	var cx := x + w * 0.5
	var cy := y + h * 0.5
	var rx := w * 0.44
	var ry := h * 0.44
	var base_a := t * 4.8
	for i in 5:
		var a := base_a + float(i) * TAU / 5.0
		var tip := Vector2(cx + cos(a) * rx, cy + sin(a) * ry)
		draw_line(Vector2(cx, cy), tip, Color(0.16, 0.20, 0.24, 0.72), 3.6)
		draw_line(Vector2(cx, cy), tip, Color(0.54, 0.62, 0.70, 0.56), 1.6)
	# Subtle center hub + cool cyan airflow ring glint
	draw_circle(Vector2(cx, cy), minf(rx, ry) * 0.22, Color(0.32, 0.38, 0.44, 0.92))
	draw_arc(Vector2(cx, cy), minf(rx, ry) * 0.75, base_a, base_a + 1.2, 8, Color(c1.r, c1.g, c1.b, 0.20), 1.2)


func _draw_fiber_channel_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color, axis: String) -> void:
	# Restrained recessed glass-floor fiber-optic light packets gliding inside conduit rails
	var count := maxi(2, int((w if axis == "h" else h) / 170.0))
	if axis == "h":
		draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.10))
		for i in count:
			var u := fposmod(t * 0.24 + float(i) / float(count), 1.0)
			var seg_w := minf(26.0, w * 0.25)
			var px := x + u * maxf(2.0, w - seg_w)
			draw_rect(Rect2(px, y, seg_w, h), Color(c1.r, c1.g, c1.b, 0.58))
			draw_rect(Rect2(px + seg_w * 0.65, y + 0.5, seg_w * 0.35, maxf(1.5, h - 1.0)), Color(0.92, 1.0, 1.0, 0.72))
	else:
		draw_rect(Rect2(x, y, w, h), Color(c1.r, c1.g, c1.b, 0.10))
		for i in count:
			var u := fposmod(t * 0.24 + float(i) / float(count), 1.0)
			var seg_h := minf(26.0, h * 0.25)
			var py := y + u * maxf(2.0, h - seg_h)
			draw_rect(Rect2(x, py, w, seg_h), Color(c1.r, c1.g, c1.b, 0.58))
			draw_rect(Rect2(x + 0.5, py + seg_h * 0.65, maxf(1.5, w - 1.0), seg_h * 0.35), Color(0.92, 1.0, 1.0, 0.72))


func _draw_tape_reels_hybrid(x: float, y: float, w: float, h: float, t: float, c1: Color) -> void:
	# Subtle spinning spokes on twin retro magnetic tape-backup reels + tiny green drive activity LED
	var r := minf(w * 0.20, h * 0.40)
	var cy := y + h * 0.50
	for side in 2:
		var cx := x + w * (0.27 if side == 0 else 0.73)
		var dir := 1.0 if side == 0 else -1.0
		var ang := t * 2.2 * dir + float(side) * 0.9
		for s in 3:
			var a := ang + float(s) * TAU / 3.0
			draw_line(Vector2(cx, cy), Vector2(cx + cos(a) * r, cy + sin(a) * r), Color(0.84, 0.90, 0.94, 0.42), 1.4)
		draw_circle(Vector2(cx, cy), 1.6, Color(0.16, 0.20, 0.25, 0.85))
	# Tiny drive activity pip below reels
	var on := sin(t * 5.2) > -0.1
	draw_rect(Rect2(x + w * 0.46, y + h + 2.0, 3.0, 2.0), Color(c1.r, c1.g, c1.b, 0.88 if on else 0.20))


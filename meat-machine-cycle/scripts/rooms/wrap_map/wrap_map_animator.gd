## WrapMapAnimator — Batched hi-bit pixel-art baked-in animations for wrap-around maps.
## Tiled identically across all 3x3 / 3x1 wrap copies so animations stay 100% seamless.
class_name WrapMapAnimator
extends Node2D

var _items: Array[Dictionary] = []
var _time: float = 0.0
var _redraw_accum: float = 0.0
var _corruption: float = 0.0

## ~24 FPS crisp retro animation tick (zero per-frame allocations, silky smooth).
const REDRAW_INTERVAL: float = 1.0 / 24.0


func setup(animated_props: Array[Dictionary]) -> void:
	_items = animated_props
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()


func set_corruption(level: float) -> void:
	_corruption = clampf(level, 0.0, 1.0)


func _process(delta: float) -> void:
	_time += delta
	_redraw_accum += delta
	if _redraw_accum >= REDRAW_INTERVAL:
		_redraw_accum = 0.0
		queue_redraw()


func _col(item: Dictionary, key: String, fallback: Color) -> Color:
	var arr = item.get(key)
	if arr is Array and arr.size() >= 3:
		return Color(float(arr[0]), float(arr[1]), float(arr[2]), 1.0)
	return fallback


func _draw() -> void:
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

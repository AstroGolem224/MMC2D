## MenuPixelAtmosphere — Subtile, leichtgewichtige Pixelart-Animation fuer das
## MEAT-CORP-Nachtbuero im Hauptmenue (Pixel-Regen am Fenster, Neon-Puls,
## Schreibtischlampen-Atmen, CRT-Scanline, Kaffeetassen-Dampf, Schaltkasten-LEDs).
## Respektiert SettingsManager.get_reduced_motion().
class_name MenuPixelAtmosphere
extends Control

const _LOGICAL_W: float = 640.0
const _LOGICAL_H: float = 360.0

# 3 Fensterscheiben-Bereiche in logischen 640x360 Koordinaten (exakt auf menu_bg_pixel.png abgestimmt)
const _WINDOW_RECTS: Array[Rect2] = [
	Rect2(272.0, 44.0, 76.0, 220.0),
	Rect2(356.0, 24.0, 108.0, 240.0),
	Rect2(472.0, 6.0, 118.0, 268.0),
]

var _time: float = 0.0
var _drops: Array[Dictionary] = []
var _steam_puffs: Array[Dictionary] = []
var _radial_glow: GradientTexture2D = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_radial_glow = _make_radial_glow()
	_init_particles()


func _make_radial_glow() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _init_particles() -> void:
	_drops.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20260404
	for pane_idx: int in range(_WINDOW_RECTS.size()):
		var pane: Rect2 = _WINDOW_RECTS[pane_idx]
		var count: int = 12 if pane_idx == 0 else 18
		for _i: int in range(count):
			_drops.append({
				"pane": pane_idx,
				"x": rng.randf_range(pane.position.x + 2.0, pane.end.x - 4.0),
				"y": rng.randf_range(pane.position.y, pane.end.y),
				"speed": rng.randf_range(52.0, 96.0),
				"len": rng.randi_range(4, 9),
				"alpha": rng.randf_range(0.14, 0.34),
			})

	_steam_puffs.clear()
	for i: int in range(5):
		_steam_puffs.append({
			"phase": float(i) * 0.2,
			"x_off": rng.randf_range(-2.5, 2.5),
		})


func _process(delta: float) -> void:
	if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
		return
	_time = fmod(_time + delta, 3600.0)
	for d: Dictionary in _drops:
		var pane: Rect2 = _WINDOW_RECTS[int(d["pane"])]
		var spd: float = float(d["speed"])
		d["y"] = float(d["y"]) + spd * delta
		d["x"] = float(d["x"]) - spd * 0.22 * delta
		if float(d["y"]) > pane.end.y or float(d["x"]) < pane.position.x:
			d["y"] = pane.position.y - float(d["len"])
			d["x"] = pane.position.x + fposmod(float(d["x"]) - pane.position.x + pane.size.x * 0.67, pane.size.x - 4.0) + 2.0
	queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var sx: float = size.x / _LOGICAL_W
	var sy: float = size.y / _LOGICAL_H

	# 1) Subtiler diagonaler Pixel-Regen auf den 3 Fensterscheiben
	for d: Dictionary in _drops:
		var pane: Rect2 = _WINDOW_RECTS[int(d["pane"])]
		var lx: float = floorf(float(d["x"]))
		var ly: float = floorf(float(d["y"]))
		var seg_len: int = int(d["len"])
		var col := Color(0.66, 0.92, 1.0, float(d["alpha"]))
		for step: int in range(seg_len):
			var px: float = lx - floorf(float(step) * 0.25)
			var py: float = ly + float(step)
			if pane.has_point(Vector2(px, py)):
				draw_rect(Rect2(px * sx, py * sy, maxf(1.5, sx), maxf(1.5, sy)), col)

	# 2) Nahtloses radiales Cyan-Neon-Atmen ueber dem "MEAT CORP"-Schild
	if _radial_glow != null:
		var neon_pulse: float = 0.11 + 0.055 * sin(_time * 2.4)
		if fposmod(_time, 7.3) > 7.12 and fposmod(_time, 0.08) < 0.04:
			neon_pulse *= 0.35
		draw_texture_rect(
			_radial_glow,
			Rect2(444.0 * sx, 48.0 * sy, 124.0 * sx, 116.0 * sy),
			false,
			Color(0.153, 0.898, 1.0, neon_pulse),
		)

		# 3) Warmes radiales Bernstein-Atmen an der Schreibtischlampe
		var lamp_alpha: float = 0.12 + 0.045 * sin(_time * 1.7 + 0.8)
		draw_texture_rect(
			_radial_glow,
			Rect2(348.0 * sx, 152.0 * sy, 78.0 * sx, 76.0 * sy),
			false,
			Color(1.0, 0.62, 0.16, lamp_alpha),
		)

	# 4) Wandernde CRT-Monitor-Scanline auf dem Retro-Bildschirm
	var crt_y: float = 205.0 + fposmod(_time * 14.0, 24.0)
	draw_rect(
		Rect2(396.0 * sx, floorf(crt_y) * sy, 28.0 * sx, maxf(1.5, 1.2 * sy)),
		Color(0.28, 0.96, 1.0, 0.22),
	)

	# 5) Pixel-Kaffeetassen-Dampf (steigt leise ueber dem Becher auf)
	for puff: Dictionary in _steam_puffs:
		var t: float = fposmod(_time * 0.28 + float(puff["phase"]), 1.0)
		var px: float = floorf(451.0 + float(puff["x_off"]) + sin(t * TAU) * 1.8)
		var py: float = floorf(231.0 - t * 18.0)
		var alpha: float = sin(t * PI) * 0.26
		draw_rect(
			Rect2(px * sx, py * sy, 2.0 * sx, 2.0 * sy),
			Color(0.82, 0.90, 0.96, alpha),
		)

	# 6) Blinkende Status-LEDs am Schaltkasten ganz rechts (x ~ 604..617, y ~ 138..167)
	var led_cyan_on: bool = fposmod(_time, 2.2) < 1.5
	var led_red_on: bool = fposmod(_time + 0.6, 1.6) < 0.7
	if led_cyan_on:
		draw_rect(Rect2(605.0 * sx, 139.0 * sy, 2.5 * sx, 2.5 * sy), Color(0.153, 0.898, 1.0, 0.85))
	if led_red_on:
		draw_rect(Rect2(616.0 * sx, 163.0 * sy, 2.5 * sx, 2.5 * sy), Color(1.0, 0.168, 0.352, 0.90))

## ResultPixelAtmosphere — Biom-spezifische Pixelart-Backdrop-Registry + Dual-Mood-Atmosphaere
## fuer Death Screen (Notbeleuchtung, Crimson-Beacon, Live-Flatline-EKG, CRT-Glitch)
## und Victory Screen (Amber/Cyan-Aufklarung, Daten-Funken, Sektor-Freigabe).
## Respektiert SettingsManager.get_reduced_motion() und TEXTURE_FILTER_NEAREST.
class_name ResultPixelAtmosphere
extends Control

enum Mode { DEATH, VICTORY, FINAL_VICTORY }

const _LOGICAL_W: float = 640.0
const _LOGICAL_H: float = 360.0

## Kanonische 9-Biom-Zuordnung (Synchron zu data/campaign_data.json & BiomeSelectController).
const BIOME_META: Array[Dictionary] = [
	{
		"id": "01_buero",
		"floor": "01",
		"name_key": "BIOME_1_NAME",
		"subtitle_key": "BIOME_1_SUBTITLE",
		"accent": Color(0.25, 0.72, 1.0),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_01_buero.png",
		"fallback_path": "res://assets/ui/levels/01_das_buero_endless_arena.png",
	},
	{
		"id": "02_server",
		"floor": "02",
		"name_key": "BIOME_2_NAME",
		"subtitle_key": "BIOME_2_SUBTITLE",
		"accent": Color(0.23, 0.88, 0.49),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_02_server.png",
		"fallback_path": "res://assets/ui/levels/02_serverraum_schlauch.png",
	},
	{
		"id": "03_ceo",
		"floor": "03",
		"name_key": "BIOME_3_NAME",
		"subtitle_key": "BIOME_3_SUBTITLE",
		"accent": Color(1.0, 0.72, 0.25),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_03_ceo.png",
		"fallback_path": "res://assets/ui/levels/03_ceo_penthouse_endless_arena.png",
	},
	{
		"id": "04_kantine",
		"floor": "04",
		"name_key": "BIOME_5_NAME",
		"subtitle_key": "BIOME_5_SUBTITLE",
		"accent": Color(0.68, 0.90, 0.26),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_04_kantine.png",
		"fallback_path": "res://assets/ui/levels/05_kantine_schlauch.png",
	},
	{
		"id": "05_recycling",
		"floor": "05",
		"name_key": "BIOME_4_NAME",
		"subtitle_key": "BIOME_4_SUBTITLE",
		"accent": Color(1.0, 0.54, 0.14),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_05_recycling.png",
		"fallback_path": "res://assets/ui/levels/04_recycling_endless_arena.png",
	},
	{
		"id": "06_fleshtek",
		"floor": "06",
		"name_key": "BIOME_10_NAME",
		"subtitle_key": "BIOME_10_SUBTITLE",
		"accent": Color(0.95, 0.52, 0.18),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_06_fleshtek.png",
		"fallback_path": "res://assets/ui/levels/07_fleshtek_lab1_endless_arena.png",
	},
	{
		"id": "07_fleshtek_outpost",
		"floor": "07",
		"name_key": "BIOME_6_NAME",
		"subtitle_key": "BIOME_6_SUBTITLE",
		"accent": Color(0.23, 0.88, 0.49),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_07_fleshtek_outpost.png",
		"fallback_path": "res://assets/ui/levels/06_fleshtek_lab2_endless_arena.png",
	},
	{
		"id": "08_gym",
		"floor": "08",
		"name_key": "BIOME_8_NAME",
		"subtitle_key": "BIOME_8_SUBTITLE",
		"accent": Color(1.0, 0.55, 0.10),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_08_gym.png",
		"fallback_path": "res://assets/ui/levels/08_gym_endless_arena.png",
	},
	{
		"id": "09_cloud",
		"floor": "09",
		"name_key": "BIOME_9_NAME",
		"subtitle_key": "BIOME_9_SUBTITLE",
		"accent": Color(0.153, 0.898, 1.0),
		"bg_path": "res://assets/ui/pixel_menu/biome_results/biome_result_09_cloud.png",
		"fallback_path": "res://assets/ui/levels/09_cloud_endless_arena.png",
	},
]

var mode: Mode = Mode.VICTORY
var biome_accent: Color = PixelMenuStyle.COL_CYAN

var _time: float = 0.0
var _motes: Array[Dictionary] = []
var _radial_glow: GradientTexture2D = null


static func resolve_biome_index() -> int:
	var idx: int = 0
	if RunManager:
		idx = RunManager.arena_index
		if idx < 0 or idx >= BIOME_META.size():
			idx = RunManager.selected_biome_index
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		if CoopManager._run_state.has("arena_index"):
			idx = int(CoopManager.run_state_value("arena_index", idx))
	return clampi(idx, 0, BIOME_META.size() - 1)


static func get_biome_meta(index: int) -> Dictionary:
	return BIOME_META[clampi(index, 0, BIOME_META.size() - 1)]


static func load_biome_backdrop(index: int) -> Texture2D:
	var meta := get_biome_meta(index)
	var path: String = String(meta.get("bg_path", ""))
	if not path.is_empty() and ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			return tex
	var fb: String = String(meta.get("fallback_path", ""))
	if not fb.is_empty() and ResourceLoader.exists(fb):
		return load(fb) as Texture2D
	return load("res://assets/ui/pixel_menu/menu_bg_pixel.png") as Texture2D


static func get_biome_display_name(index: int) -> String:
	var meta := get_biome_meta(index)
	var key: String = String(meta.get("name_key", ""))
	if Loc and not key.is_empty():
		var tr := Loc.t(key)
		if tr != key and not tr.is_empty():
			return tr
	if RunManager and index >= 0 and index < RunManager.ARENA_NAMES.size():
		return RunManager.ARENA_NAMES[index]
	return String(meta.get("id", "01_buero")).to_upper()


static func get_biome_subtitle(index: int) -> String:
	var meta := get_biome_meta(index)
	var key: String = String(meta.get("subtitle_key", ""))
	if Loc and not key.is_empty():
		var tr := Loc.t(key)
		if tr != key and not tr.is_empty():
			return tr
	return ""


static func resolve_character_info() -> Dictionary:
	var char_id := ""
	if CoopManager and CoopManager.is_coop() and not String(CoopManager.local_character_id).is_empty():
		char_id = String(CoopManager.local_character_id)
	elif RunManager:
		char_id = String(RunManager.selected_character_id)
	var char_data: CharacterData = null
	for cd: CharacterData in ArenaBootstrap.ALL_CHARACTER_DATA:
		if cd != null and String(cd.character_id) == char_id:
			char_data = cd
			break
	if char_data == null and not ArenaBootstrap.ALL_CHARACTER_DATA.is_empty():
		char_data = ArenaBootstrap.ALL_CHARACTER_DATA[0]
	var display_name := CharacterPortraitResolver.get_display_name(char_data, Loc) if char_data != null else "KLAUS"
	var portrait := CharacterPortraitResolver.get_portrait_texture(char_data) if char_data != null else null
	return {
		"data": char_data,
		"name": display_name,
		"portrait": portrait,
	}


func setup(p_mode: Mode, p_accent: Color) -> void:
	mode = p_mode
	biome_accent = p_accent
	_init_motes()
	queue_redraw()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_radial_glow = _make_radial_glow()
	_init_motes()


func _make_radial_glow() -> GradientTexture2D:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.32), Color(1, 1, 1, 0.0)])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.width = 64
	tex.height = 64
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	return tex


func _init_motes() -> void:
	_motes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261216 + int(mode) * 7919
	var count := 28 if mode == Mode.FINAL_VICTORY else 20
	for _i in range(count):
		_motes.append({
			"x": rng.randf_range(310.0, _LOGICAL_W - 10.0),
			"y": rng.randf_range(16.0, _LOGICAL_H - 16.0),
			"vy": rng.randf_range(-22.0, -9.0) if mode != Mode.DEATH else rng.randf_range(8.0, 22.0),
			"vx": rng.randf_range(-5.0, 5.0),
			"size": 2.0 if rng.randf() < 0.35 else 1.5,
			"phase": rng.randf_range(0.0, TAU),
			"warm": rng.randf() < 0.55,
		})


func _process(delta: float) -> void:
	if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
		return
	_time = fmod(_time + delta, 3600.0)
	for m: Dictionary in _motes:
		var ny: float = float(m["y"]) + float(m["vy"]) * delta
		var nx: float = float(m["x"]) + (float(m["vx"]) + sin(_time * 1.4 + float(m["phase"])) * 3.0) * delta
		if ny < 10.0:
			ny = _LOGICAL_H - 12.0
		elif ny > _LOGICAL_H - 10.0:
			ny = 12.0
		if nx < 306.0:
			nx = _LOGICAL_W - 12.0
		elif nx > _LOGICAL_W - 8.0:
			nx = 312.0
		m["x"] = nx
		m["y"] = ny
	queue_redraw()


func _draw() -> void:
	if size.x <= 1.0 or size.y <= 1.0:
		return
	var sx: float = size.x / _LOGICAL_W
	var sy: float = size.y / _LOGICAL_H

	# 1) Left-to-right readability shade (left terminal crisp dark, right biome breathes)
	var left_w := size.x * 0.58
	var steps := 14
	for i in range(steps):
		var t0 := float(i) / float(steps)
		var t1 := float(i + 1) / float(steps)
		var falloff := pow(1.0 - t0, 1.55)
		var alpha := (0.86 if mode == Mode.DEATH else 0.78) * falloff
		var base := Color(0.035, 0.014, 0.022, alpha) if mode == Mode.DEATH else Color(0.020, 0.030, 0.052, alpha)
		draw_rect(Rect2(left_w * t0, 0.0, left_w * (t1 - t0) + 1.0, size.y), base)

	# 2) Subtle outcome atmospheric wash on the biome showcase half
	if mode == Mode.DEATH:
		# Dark crimson emergency lighting wash
		draw_rect(Rect2(0.0, 0.0, size.x, size.y), Color(0.28, 0.02, 0.06, 0.24))
		if _radial_glow != null:
			var alarm_pulse := 0.14 + 0.09 * (0.5 + 0.5 * sin(_time * 3.4))
			draw_texture_rect(
				_radial_glow,
				Rect2(430.0 * sx, -24.0 * sy, 240.0 * sx, 190.0 * sy),
				false,
				Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, alarm_pulse),
			)
		# Occasional subtle horizontal 1-px CRT tear on the right showcase
		if fposmod(_time, 5.7) > 5.48:
			var gy := floorf(fposmod(_time * 137.0, 290.0) + 32.0)
			draw_rect(
				Rect2(320.0 * sx, gy * sy, 312.0 * sx, maxf(2.0, 1.5 * sy)),
				Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.30),
			)
	else:
		# Victory / Final Victory: subtle warm amber + biome accent radiance on right
		if _radial_glow != null:
			var glow_a := (0.16 if mode == Mode.FINAL_VICTORY else 0.11) + 0.04 * sin(_time * 2.0)
			var glow_col := PixelMenuStyle.COL_AMBER_BRIGHT if mode == Mode.FINAL_VICTORY else biome_accent
			draw_texture_rect(
				_radial_glow,
				Rect2(390.0 * sx, 18.0 * sy, 260.0 * sx, 220.0 * sy),
				false,
				Color(glow_col.r, glow_col.g, glow_col.b, glow_a),
			)

	# 3) Floating pixel motes / embers on right showcase
	for m: Dictionary in _motes:
		var px := floorf(float(m["x"])) * sx
		var py := floorf(float(m["y"])) * sy
		var psz := maxf(2.0, float(m["size"]) * sx)
		var pulse := 0.42 + 0.58 * (0.5 + 0.5 * sin(_time * 2.6 + float(m["phase"])))
		var col: Color
		if mode == Mode.DEATH:
			col = PixelMenuStyle.COL_DANGER if bool(m["warm"]) else Color(0.75, 0.80, 0.88)
			col.a = 0.42 * pulse
		elif mode == Mode.FINAL_VICTORY:
			col = PixelMenuStyle.COL_AMBER_BRIGHT if bool(m["warm"]) else PixelMenuStyle.COL_CYAN
			col.a = 0.62 * pulse
		else:
			col = PixelMenuStyle.COL_AMBER_BRIGHT if bool(m["warm"]) else biome_accent
			col.a = 0.48 * pulse
		draw_rect(Rect2(px, py, psz, psz), col)

	# 4) Subtle bottom & top framing vignette bars
	draw_rect(Rect2(0.0, 0.0, size.x, 42.0 * sy), Color(0.015, 0.022, 0.036, 0.36))
	draw_rect(Rect2(0.0, size.y - 34.0 * sy, size.x, 34.0 * sy), Color(0.015, 0.022, 0.036, 0.48))

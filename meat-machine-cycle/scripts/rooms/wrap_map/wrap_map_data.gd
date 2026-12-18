## WrapMapData — Authoritative data model for a seamless 2D wrap-around biome map.
## Loads `res://data/wrap_maps/<biome_id>.json` produced by `tools/generate_wrap_maps.py`.
class_name WrapMapData
extends RefCounted

var biome_id: String = ""
var display_name: String = ""
var topology: String = "torus"  # "torus" (X+Y wrap) or "tube" (X-only wrap)
var wrap_x: bool = true
var wrap_y: bool = true
var width: float = 3072.0
var height: float = 3072.0
var player_spawn: Vector2 = Vector2(1536.0, 1536.0)
var base_texture_path: String = ""
var wall_top_texture_path: String = ""
var texture_filter_mode: String = "nearest"

var wall_rects: Array[Rect2] = []
var wall_kinds: Array[String] = []
var low_prop_rects: Array[Rect2] = []
var low_prop_kinds: Array[String] = []
var slippery_rects: Array[Rect2] = []
var destructible_slots: Array[Dictionary] = []
var animated_props: Array[Dictionary] = []
var sliding_doors: Array[Dictionary] = []
var swaying_plants: Array[Dictionary] = []


static func load_for_biome(id: String) -> WrapMapData:
	var path := "res://data/wrap_maps/%s.json" % id
	if not FileAccess.file_exists(path):
		push_error("[WrapMapData] Missing wrap map JSON: %s" % path)
		return null
	var raw := FileAccess.get_file_as_string(path)
	var parsed = JSON.parse_string(raw)
	if not (parsed is Dictionary):
		push_error("[WrapMapData] Invalid JSON in %s" % path)
		return null

	var d := parsed as Dictionary
	var data := WrapMapData.new()
	data.biome_id = str(d.get("id", id))
	data.display_name = str(d.get("name", id))
	data.topology = str(d.get("topology", "torus"))
	data.wrap_x = true
	data.wrap_y = (data.topology == "torus")
	var raw_w := float(d.get("width", 3072.0))
	var raw_h := float(d.get("height", 3072.0))
	data.width = maxf(256.0, raw_w) if is_finite(raw_w) else 3072.0
	data.height = maxf(256.0, raw_h) if is_finite(raw_h) else 3072.0
	data.base_texture_path = str(d.get("base_texture", ""))
	data.wall_top_texture_path = str(d.get("wall_top_texture", ""))
	data.texture_filter_mode = str(d.get("texture_filter", "nearest"))

	var sp = d.get("player_spawn", [data.width * 0.5, data.height * 0.5])
	if sp is Array and sp.size() >= 2:
		var sx := float(sp[0])
		var sy := float(sp[1])
		if is_finite(sx) and is_finite(sy):
			data.player_spawn = Vector2(sx, sy)
		else:
			data.player_spawn = Vector2(data.width * 0.5, data.height * 0.5)
	else:
		data.player_spawn = Vector2(data.width * 0.5, data.height * 0.5)

	for r in d.get("wall_rects", []):
		if r is Dictionary:
			data.wall_rects.append(Rect2(float(r["x"]), float(r["y"]), float(r["w"]), float(r["h"])))
			data.wall_kinds.append(str(r.get("kind", "solid")))
	for r in d.get("low_prop_rects", []):
		if r is Dictionary:
			data.low_prop_rects.append(Rect2(float(r["x"]), float(r["y"]), float(r["w"]), float(r["h"])))
			data.low_prop_kinds.append(str(r.get("kind", "prop")))
	for r in d.get("slippery_rects", []):
		if r is Dictionary:
			data.slippery_rects.append(Rect2(float(r["x"]), float(r["y"]), float(r["w"]), float(r["h"])))
	for s in d.get("destructible_slots", []):
		if s is Dictionary:
			data.destructible_slots.append(s)
	for a in d.get("animated_props", []):
		if a is Dictionary:
			data.animated_props.append(a)
	for dr in d.get("sliding_doors", []):
		if dr is Dictionary:
			data.sliding_doors.append(dr)
	for pl in d.get("swaying_plants", []):
		if pl is Dictionary:
			data.swaying_plants.append(pl)
	return data


func wrap_point(p: Vector2) -> Vector2:
	if not is_finite(p.x) or not is_finite(p.y) or width <= 0.0 or height <= 0.0:
		return player_spawn
	var rx := fposmod(p.x, width)
	var ry := fposmod(p.y, height) if wrap_y else p.y
	return Vector2(rx, ry)


## Shortest displacement vector from `from_pos` to `to_pos` respecting Torus/Tube wrapping.
func shortest_delta(from_pos: Vector2, to_pos: Vector2) -> Vector2:
	if not is_finite(from_pos.x) or not is_finite(from_pos.y) or not is_finite(to_pos.x) or not is_finite(to_pos.y):
		return Vector2.ZERO
	if width <= 0.0 or height <= 0.0:
		return Vector2.ZERO
	var dx := fposmod(to_pos.x - from_pos.x + width * 0.5, width) - width * 0.5
	var dy := to_pos.y - from_pos.y
	if wrap_y:
		dy = fposmod(dy + height * 0.5, height) - height * 0.5
	return Vector2(dx, dy)


func is_point_walkable(world_pos: Vector2, margin: float = 24.0) -> bool:
	if not is_finite(world_pos.x) or not is_finite(world_pos.y) or not is_finite(margin):
		return false
	if width <= 0.0 or height <= 0.0:
		return false
	var p := wrap_point(world_pos)
	if not wrap_y:
		if p.y < margin or p.y > height - margin:
			return false
	for r in wall_rects:
		if _rect_contains_wrapped(r, p, margin):
			return false
	for r in low_prop_rects:
		if _rect_contains_wrapped(r, p, margin):
			return false
	return true


func _rect_contains_wrapped(r: Rect2, p: Vector2, margin: float) -> bool:
	var expanded := r.grow(margin)
	if expanded.has_point(p):
		return true
	# Handle periodic wrap when an obstacle sits within `margin` of a seam (0 or W/H).
	if expanded.position.x < 0.0 and expanded.has_point(Vector2(p.x - width, p.y)):
		return true
	if expanded.end.x > width and expanded.has_point(Vector2(p.x + width, p.y)):
		return true
	if wrap_y:
		if expanded.position.y < 0.0 and expanded.has_point(Vector2(p.x, p.y - height)):
			return true
		if expanded.end.y > height and expanded.has_point(Vector2(p.x, p.y + height)):
			return true
		if expanded.position.x < 0.0 and expanded.position.y < 0.0 and expanded.has_point(Vector2(p.x - width, p.y - height)):
			return true
		if expanded.end.x > width and expanded.end.y > height and expanded.has_point(Vector2(p.x + width, p.y + height)):
			return true
		if expanded.position.x < 0.0 and expanded.end.y > height and expanded.has_point(Vector2(p.x - width, p.y + height)):
			return true
		if expanded.end.x > width and expanded.position.y < 0.0 and expanded.has_point(Vector2(p.x + width, p.y - height)):
			return true
	return false


func is_slippery(world_pos: Vector2) -> bool:
	if slippery_rects.is_empty():
		return false
	if not is_finite(world_pos.x) or not is_finite(world_pos.y):
		return false
	var p := wrap_point(world_pos)
	for r in slippery_rects:
		if r.has_point(p):
			return true
	return false


## Active biome WrapMapData reference maintained by WrapWorldController for O(1) walkability checks.
static var active_map_data: WrapMapData = null

## Finds a guaranteed obstacle-free spawn position just outside the player's viewport.
func find_safe_spawn_position(around_pos: Vector2, half_w: float, half_h: float, min_margin: float = 28.0) -> Vector2:
	var origin := around_pos if (is_finite(around_pos.x) and is_finite(around_pos.y)) else player_spawn
	var hw := maxf(64.0, half_w) if is_finite(half_w) else 320.0
	var hh := maxf(64.0, half_h) if is_finite(half_h) else 180.0
	var margin := clampf(min_margin, 0.0, 256.0) if is_finite(min_margin) else 28.0
	for _attempt in 28:
		var cand: Vector2
		if wrap_y:
			# Torus: 360-degree ring outside viewport
			var ang := randf() * TAU
			var dist_x := hw + randf_range(50.0, 180.0)
			var dist_y := hh + randf_range(50.0, 180.0)
			cand = origin + Vector2(cos(ang) * dist_x, sin(ang) * dist_y)
		else:
			# Tube: spawn left/right off-screen inside vertical corridor bounds
			var side := 1.0 if randi() % 2 == 0 else -1.0
			var sx := origin.x + side * (hw + randf_range(60.0, 220.0))
			var sy := randf_range(96.0, maxf(96.0, height - 96.0))
			cand = Vector2(sx, sy)
		if is_point_walkable(cand, margin):
			return cand

	return find_safe_near_position(origin, 180.0, 480.0, margin)


## Finds a guaranteed walkable position within [min_radius, max_radius] around `center`
## (respecting Torus/Tube bounds, walls, low props, and Cloud void_chasm pits).
func find_safe_near_position(center: Vector2, min_radius: float, max_radius: float, margin: float = 36.0) -> Vector2:
	var safe_center := center if (is_finite(center.x) and is_finite(center.y)) else player_spawn
	var min_r := maxf(16.0, min_radius) if is_finite(min_radius) else 180.0
	var max_r := maxf(min_r, max_radius) if is_finite(max_radius) else maxf(min_r, 480.0)
	var safe_margin := clampf(margin, 0.0, 256.0) if is_finite(margin) else 36.0
	for _attempt in 28:
		var ang := randf() * TAU
		var dist := randf_range(min_r, max_r)
		var cand := safe_center + Vector2(cos(ang), sin(ang)) * dist
		if not wrap_y:
			var y_pad := minf(safe_margin + 64.0, height * 0.45)
			cand.y = clampf(cand.y, y_pad, height - y_pad)
		if is_point_walkable(cand, safe_margin):
			return cand

	# Deterministic spiral sweep at relaxed margin before falling back to guaranteed walkable spawn
	var relax_margin := minf(safe_margin, 18.0)
	for r_step: float in [280.0, 380.0, 480.0, 180.0, 120.0]:
		for i in 16:
			var ang := (float(i) / 16.0) * TAU
			var cand: Vector2 = safe_center + Vector2(cos(ang), sin(ang)) * r_step
			if not wrap_y:
				var y_pad := minf(relax_margin + 72.0, height * 0.45)
				cand.y = clampf(cand.y, y_pad, height - y_pad)
			if is_point_walkable(cand, relax_margin):
				return cand
	if is_point_walkable(safe_center, 12.0):
		return safe_center
	return player_spawn

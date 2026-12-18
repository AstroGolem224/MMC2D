class_name InfiniteArenaFloor
extends Node2D
## Gemeinsame Basis fuer alle prozeduralen Arena-Boeden.
## Horizontal unendlich, exakt ROW_COUNT Reihen hoch.
##
## Subklassen implementieren _get_tile_config() und liefern Tile-Pfade.
##
## Tile-Verteilung (Reihen 1 bis ROW_COUNT-2):
##   Main (90%): beliebig nebeneinander
##   Rare (10%): niemals 2 gleiche adjacent (L/R/U/D)
##
## Reihe 0 + ROW_COUNT-1 (Edges): zufaellig Edge0 oder Edge1 (hash-basiert).
##
## ─────────────── Layout ───────────────
##  col: -inf <---- cam_x ----> +inf   (tile_size px / Tile)
##  row:  0  ┌─ Edge0/Edge1 (hash per col) ─────┐
##       1.. │ 90% Main | 10% Rare (no adj dup)  │ tile_size px / Reihe
##       N-1 └─ Edge0/Edge1 (hash per col) ─────┘
## ──────────────────────────────────────

const ROW_COUNT: int = 10
const REDRAW_THRESHOLD: float = 32.0
const MAX_CACHE_SIZE: int = 2000

var _edge_textures: Array[Texture2D] = []
var _main_textures: Array[Texture2D] = []
var _rare_textures: Array[Texture2D] = []
var _fallback_color: Color = Color(0.1, 0.12, 0.16)

var _floor_top: float = -100.0
var _tile_size: float = 49.3
var _endless: bool = false

var _player: Node2D
var _last_draw_pos: Vector2 = Vector2(INF, INF)
var _tile_cache: Dictionary = {}
var _camera_null_warned: bool = false
var _needs_redraw: bool = true


## Subklassen geben hier ihre Tile-Pfade zurueck.
## Struktur: {"edge": [...], "main": [...], "rare": [...]}
func _get_tile_config() -> Dictionary:
	return {"edge": [], "main": [], "rare": []}


## Schwellenwert fuer Rare-Tiles: bucket >= X → Rare. Standard=9 (10%). Override fuer andere Verteilung.
func _get_rare_threshold() -> int:
	return 9


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	_floor_top = floor_top_y
	var height := floor_bottom_y - floor_top_y
	if not is_finite(height) or height <= 0.0:
		_tile_size = 49.3
	elif height > 10000.0:
		_endless = true
		## _tile_size bleibt bei Default (49.3)
	else:
		_tile_size = height / float(ROW_COUNT)
	z_index = -4096
	_load_textures()
	add_to_group("arena_floor")


func _load_textures() -> void:
	var cfg := _get_tile_config()
	_load_into(cfg.get("edge", []), _edge_textures)
	_load_into(cfg.get("main", []), _main_textures)
	_load_into(cfg.get("rare", []), _rare_textures)


func _load_into(paths: Array, target: Array) -> void:
	for path: String in paths:
		var t: Texture2D = load(path)
		if t:
			target.append(t)


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not is_instance_valid(_player):
		_player = PlayerQueryCache.get_player() if PlayerQueryCache else null
		if is_instance_valid(_player):
			_needs_redraw = true
	var ref_pos := Vector2.ZERO
	if is_instance_valid(cam):
		ref_pos = cam.global_position
	elif is_instance_valid(_player):
		ref_pos = _player.global_position
	else:
		return
	if not is_finite(ref_pos.x) or not is_finite(ref_pos.y):
		return
	if _needs_redraw:
		_last_draw_pos = ref_pos
		queue_redraw()
		return
	if ref_pos.distance_to(_last_draw_pos) > REDRAW_THRESHOLD:
		_last_draw_pos = ref_pos
		queue_redraw()
		_cleanup_cache()


func _draw() -> void:
	if _tile_size <= 0.0 or not is_finite(_tile_size):
		return
	var vp := get_viewport()
	if not vp:
		return
	var cam := vp.get_camera_2d()
	if not cam:
		if not _camera_null_warned:
			push_warning("[InfiniteArenaFloor] camera is null — world will be invisible until it returns")
			_camera_null_warned = true
		_needs_redraw = true
		return
	_camera_null_warned = false
	_needs_redraw = false
	var vp_size := get_viewport_rect().size
	var zoom := Vector2(maxf(0.01, cam.zoom.x), maxf(0.01, cam.zoom.y))
	var view_half_w: float = (vp_size.x / zoom.x) * 0.5
	var cam_x: float = cam.global_position.x
	var margin := _tile_size * 2.0
	var col_start := int(floorf((cam_x - view_half_w - margin) / _tile_size))
	var col_end := int(ceilf((cam_x + view_half_w + margin) / _tile_size))

	## +1px Overlap eliminiert Sub-Pixel-Luecken zwischen Tiles
	var ts_draw := Vector2(_tile_size + 1.0, _tile_size + 1.0)

	if _endless:
		var view_half_h: float = (vp_size.y / zoom.y) * 0.5
		var cam_y: float = cam.global_position.y
		var row_start := int(floorf((cam_y - view_half_h - margin) / _tile_size))
		var row_end   := int(ceilf((cam_y + view_half_h + margin) / _tile_size))
		for col in range(col_start, col_end + 1):
			for row in range(row_start, row_end + 1):
				var tex := _get_tile_endless(col, row)
				var rect := Rect2(
					Vector2(col * _tile_size, row * _tile_size),
					ts_draw
				)
				if tex:
					draw_texture_rect(tex, rect, false)
				else:
					draw_rect(rect, _fallback_color)
		return

	for col in range(col_start, col_end + 1):
		for row in range(ROW_COUNT):
			var tex := _get_tile(col, row)
			var rect := Rect2(
				Vector2(col * _tile_size, _floor_top + row * _tile_size),
				ts_draw
			)
			if tex:
				draw_texture_rect(tex, rect, false)
			else:
				draw_rect(rect, _fallback_color)


func _get_tile_endless(col: int, row: int) -> Texture2D:
	var key := Vector2i(col, row)
	if key in _tile_cache:
		return _tile_cache[key]
	var tex := _compute_tile(col, row)
	if _tile_cache.size() < MAX_CACHE_SIZE:
		_tile_cache[key] = tex
	return tex


func _get_tile(col: int, row: int) -> Texture2D:
	var key := Vector2i(col, row)
	if key in _tile_cache:
		return _tile_cache[key]
	var tex := _compute_tile(col, row)
	if _tile_cache.size() < MAX_CACHE_SIZE:
		_tile_cache[key] = tex
	return tex


func _compute_tile(col: int, row: int) -> Texture2D:
	if row == 0 or row == ROW_COUNT - 1:
		return _pick_edge(col, row)
	var bucket: int = _tile_bucket(col, row)
	if bucket >= _get_rare_threshold():
		return _pick_rare(col, row)
	return _pick_main(col, row)


func _pick_edge(col: int, row: int) -> Texture2D:
	if _edge_textures.is_empty():
		return null
	var idx: int = _tile_bucket(col, row * 31 + 7) % _edge_textures.size()
	return _edge_textures[idx]


func _pick_main(col: int, row: int) -> Texture2D:
	if _main_textures.is_empty():
		return null
	var idx: int = _tile_bucket(col * 3 + 1, row * 7 + 2) % _main_textures.size()
	return _main_textures[idx]


func _pick_rare(col: int, row: int) -> Texture2D:
	if _rare_textures.is_empty():
		return _pick_main(col, row)
	var preferred_idx: int = _tile_bucket(col * 13 + 5, row * 17 + 3) % _rare_textures.size()
	if _no_same_rare_adjacent(col, row, preferred_idx):
		return _rare_textures[preferred_idx]
	return _pick_main(col, row)


func _no_same_rare_adjacent(col: int, row: int, rare_idx: int) -> bool:
	if _rare_textures.is_empty():
		return true
	var threshold := _get_rare_threshold()
	for delta: Vector2i in [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)]:
		var nc: int = col + delta.x
		var nr: int = row + delta.y
		if nr <= 0 or nr >= ROW_COUNT - 1:
			continue
		var nb: int = _tile_bucket(nc, nr)
		if nb >= threshold:
			var ni: int = _tile_bucket(nc * 13 + 5, nr * 17 + 3) % _rare_textures.size()
			if ni == rare_idx:
				return false
	return true


func _tile_bucket(col: int, row: int) -> int:
	var h: int = col ^ (row << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h) % 10


func _cleanup_cache() -> void:
	if _tile_cache.size() > MAX_CACHE_SIZE:
		var keys: Array = _tile_cache.keys()
		@warning_ignore("integer_division")
		var remove_count: int = MAX_CACHE_SIZE / 4
		for i in range(mini(remove_count, keys.size())):
			_tile_cache.erase(keys[i])

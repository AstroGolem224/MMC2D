class_name OfficeBueroFloor
extends Node2D
## Büro-Boden (Biom 01) — unendlich scrollend, 6 Tiles.
##
## carpet_floor1/2/4: Saubere Basis-Teppich-Tiles (dominierend, region-abhängig)
## carpet_floor6/8:   Abgenutzte / fleckige Varianten (12% der Fläche)
## new_office_tileset_obj_01: Akzent-Spalten (ca. 1 von 10 Spalten, kein Flip)

const TARGET_DRAW_SIZE: float = 64.0
const MARGIN_TILES: int = 3
const MAX_CACHE: int = 2000
const REDRAW_THRESHOLD: float = 32.0

const _T0 := preload("res://assets/biomes/01_office/tiles/carpet_floor1.jpg")
const _T1 := preload("res://assets/biomes/01_office/tiles/carpet_floor2.jpg")
const _T2 := preload("res://assets/biomes/01_office/tiles/carpet_floor4.jpg")
const _T3 := preload("res://assets/biomes/01_office/tiles/carpet_floor6.jpg")
const _T4 := preload("res://assets/biomes/01_office/tiles/carpet_floor8.jpg")
const _T5 := preload("res://assets/biomes/01_office/tiles/new_office_tileset_obj_01.png")

var _clean: Array[Texture2D] = []
var _worn:  Array[Texture2D] = []

var _draw_size: float = TARGET_DRAW_SIZE
var _cache: Dictionary = {}
var _player: Node2D = null
var _last_draw_pos: Vector2 = Vector2(INF, INF)
var _needs_redraw: bool = true


func _ready() -> void:
	# Tief unter Character-y-Sort-Range (clampi(int(y*0.25), -4095, 4096)).
	z_index = -4096
	_clean = [_T0, _T1, _T2]
	_worn  = [_T3, _T4]
	add_to_group("arena_floor")


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var focus_pos: Vector2
	if is_instance_valid(cam):
		focus_pos = cam.global_position
	else:
		if not is_instance_valid(_player):
			_player = PlayerQueryCache.get_player()
			if is_instance_valid(_player):
				_needs_redraw = true
			return
		focus_pos = _player.global_position
	if _needs_redraw:
		_last_draw_pos = focus_pos
		queue_redraw()
		return
	if focus_pos.distance_to(_last_draw_pos) > REDRAW_THRESHOLD:
		_last_draw_pos = focus_pos
		queue_redraw()


func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		_needs_redraw = true
		return
	_needs_redraw = false
	var vp_size := get_viewport_rect().size
	var cam_pos := cam.global_position
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half := vp_size / (2.0 * zoom)
	var margin := _draw_size * float(MARGIN_TILES)

	var x_min := int(floorf((cam_pos.x - view_half.x - margin) / _draw_size))
	var x_max := int(ceilf((cam_pos.x + view_half.x + margin) / _draw_size))
	var y_min := int(floorf((cam_pos.y - view_half.y - margin) / _draw_size))
	var y_max := int(ceilf((cam_pos.y + view_half.y + margin) / _draw_size))

	for tx in range(x_min, x_max + 1):
		for ty in range(y_min, y_max + 1):
			_draw_tile(tx, ty)

	if _cache.size() > MAX_CACHE:
		_cache.clear()


func _draw_tile(tx: int, ty: int) -> void:
	var key := Vector2i(tx, ty)
	var entry: Array = _cache.get(key, [])
	if entry.is_empty():
		entry = _compute_tile(tx, ty)
		_cache[key] = entry

	var tex: Texture2D = entry[0]
	if not tex:
		return

	var flip_h: bool = entry[1]
	var flip_v: bool = entry[2]
	var pos := Vector2(tx * _draw_size, ty * _draw_size)
	var dst := Rect2(pos, Vector2(_draw_size, _draw_size))

	if not flip_h and not flip_v:
		draw_texture_rect(tex, dst, false)
		return

	var center := pos + Vector2(_draw_size * 0.5, _draw_size * 0.5)
	var sx := -1.0 if flip_h else 1.0
	var sy := -1.0 if flip_v else 1.0
	draw_set_transform(center, 0.0, Vector2(sx, sy))
	var half := _draw_size * 0.5
	draw_texture_rect(tex, Rect2(Vector2(-half, -half), Vector2(_draw_size, _draw_size)), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _compute_tile(tx: int, ty: int) -> Array:
	## Akzent-Spalten: ca. 1 von 10 Spalten bekommt new_office_tileset_obj_01 — kein Flip
	## damit das Muster spaltenweise konsistent durchläuft.
	if _hash2(tx * 31, 7919) % 10 == 0:
		return [_T5, false, false]
	var flip_h: bool = (_hash2(tx * 7, ty * 13) % 2) == 0
	var flip_v: bool = (_hash2(tx * 11, ty * 3) % 2) == 0
	return [_pick_tile(tx, ty), flip_h, flip_v]


func _pick_tile(tx: int, ty: int) -> Texture2D:
	## 5×5-Regionen bekommen deterministisch einen dominanten Clean-Tile-Typ —
	## erzeugt große zusammenhängende Teppich-Patches wie im echten Büro.
	var region_x: int = int(floorf(float(tx) / 5.0))
	var region_y: int = int(floorf(float(ty) / 5.0))
	var region_type: int = _hash2(region_x * 31, region_y * 17) % 3

	var h: int = _hash2(tx, ty) % 1000

	## Abgenutzte Tiles: 12% der Fläche
	if h < 120:
		var worn_idx: int = _hash2(tx * 5, ty * 7) % 2
		return _worn[worn_idx]

	## Saubere Basis-Tiles: Region-dominant mit 25% Abwechslung
	var variety_h: int = _hash2(tx * 13, ty * 29) % 100
	if variety_h < 75:
		return _clean[region_type]
	var alt: int = (region_type + 1 + (_hash2(tx * 19, ty * 23) % 2)) % 3
	return _clean[alt]


func _hash2(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)

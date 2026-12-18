class_name ServerBiomeFloor
extends Node2D
## Server-Biom Boden (Biom 02) — horizontal unendlich, vertikal durch setup() begrenzt.
## Kacheln können in 4 Rotationen (0/90/180/270°) und gespiegelt gerendert werden —
## das erzeugt visuelle Vielfalt aus wenigen Assets ohne neue Grafiken.
##
## Zone-System (6×4-Kachel-Regionen):
##   MAIN  (60 %): helle Haupt-Kacheln, wechselnder dominanter Typ pro 5×5-Patch
##   DARK  (20 %): dunkle Akzent-Kacheln (Server-Cluster-Blöcke)
##   EDGE  (20 %): Mischung aus Leiterbahn- und Haupt-Kacheln
##
## Leiterbahn-Linien: in MAIN-Zonen jede ~11. Spalte eine vertikale Edge-Kachel.

const TARGET_DRAW_SIZE: float = 64.0
const MARGIN_TILES: int = 3
const MAX_CACHE: int = 3000
const REDRAW_THRESHOLD: float = 32.0

## Haupt-Kacheln (256×279 px asset → skaliert auf 64 px)
const _T0 := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles0.png")
const _T1 := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles1.png")
const _T2 := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles_all_3.png")
const _T3 := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles_all_5.png")
const _T4 := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles_all_6.png")

## Akzent-Kacheln — dunkle Server-Cluster (704×768 px)
const _A0 := preload("res://assets/biomes/02_server_room/tiles/server_room2_1.png")
const _A1 := preload("res://assets/biomes/02_server_room/tiles/server_room2_3.png")

## Edge/Leiterbahn-Kacheln (768×704 px)
const _E0 := preload("res://assets/biomes/02_server_room/tiles/server_room2_edge1.png")
const _E1 := preload("res://assets/biomes/02_server_room/tiles/server_room2_edge2.png")

var _main:   Array[Texture2D] = []
var _accent: Array[Texture2D] = []
var _edge:   Array[Texture2D] = []

var _draw_size: float = TARGET_DRAW_SIZE
var _floor_top: float = -100.0
var _floor_bottom: float = 393.0
var _cache: Dictionary = {}
var _player: Node2D = null
var _last_draw_pos: Vector2 = Vector2(INF, INF)


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	if not is_finite(floor_top_y) or not is_finite(floor_bottom_y):
		return
	_floor_top    = floor_top_y
	_floor_bottom = floor_bottom_y
	## Tile-Größe: Höhe gleichmäßig auf ~8 Reihen aufteilen, immer mindestens 56 px.
	## Das passt die Kacheln organisch an die Arena-Höhe an.
	var row_h := (floor_bottom_y - floor_top_y) / 8.0
	_draw_size = maxf(row_h, 56.0)


func _ready() -> void:
	z_index = -4096
	_main   = [_T0, _T1, _T2, _T3, _T4]
	_accent = [_A0, _A1]
	_edge   = [_E0, _E1]


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var focus_pos: Vector2
	if is_instance_valid(cam):
		focus_pos = cam.global_position
	else:
		if not is_instance_valid(_player):
			_player = PlayerQueryCache.get_player()
			return
		focus_pos = _player.global_position
	if focus_pos.distance_to(_last_draw_pos) > REDRAW_THRESHOLD:
		_last_draw_pos = focus_pos
		queue_redraw()


func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	var vp_size    := get_viewport_rect().size
	var cam_pos    := cam.global_position
	var zoom       := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half_w: float = (vp_size.x / zoom.x) * 0.5
	var margin     := _draw_size * float(MARGIN_TILES)

	var x_min := int(floorf((cam_pos.x - view_half_w - margin) / _draw_size))
	var x_max := int(ceilf( (cam_pos.x + view_half_w + margin) / _draw_size))

	## Vertikale Grenzen aus floor_top/bottom ableiten (etwas Rand).
	var y_min := int(floorf((_floor_top    - margin) / _draw_size))
	var y_max := int(ceilf( (_floor_bottom + margin) / _draw_size))

	for tx in range(x_min, x_max + 1):
		for ty in range(y_min, y_max + 1):
			_draw_tile(tx, ty)

	if _cache.size() > MAX_CACHE:
		_cache.clear()


func _draw_tile(tx: int, ty: int) -> void:
	var key   := Vector2i(tx, ty)
	var entry: Array = _cache.get(key, [])
	if entry.is_empty():
		entry = _compute_tile(tx, ty)
		_cache[key] = entry

	var tex: Texture2D = entry[0]
	if not tex:
		return

	## entry = [tex, rot_steps (0-3), flip_h]
	var rot_steps: int = entry[1]
	var flip_h:    bool = entry[2]
	var pos  := Vector2(tx * _draw_size, ty * _draw_size)
	var half := _draw_size * 0.5

	if rot_steps == 0 and not flip_h:
		draw_texture_rect(tex, Rect2(pos, Vector2(_draw_size, _draw_size)), false)
		return

	var center := pos + Vector2(half, half)
	var angle  := rot_steps * PI * 0.5
	var sx     := -1.0 if flip_h else 1.0
	draw_set_transform(center, angle, Vector2(sx, 1.0))
	draw_texture_rect(tex, Rect2(Vector2(-half, -half), Vector2(_draw_size, _draw_size)), false)
	draw_set_transform_matrix(Transform2D.IDENTITY)


func _compute_tile(tx: int, ty: int) -> Array:
	## ─── Zone ermitteln: 6×4-Kachel-Regionen ───────────────────────────────
	var reg_x := int(floorf(float(tx) / 6.0))
	var reg_y := int(floorf(float(ty) / 4.0))
	var reg_h := _hash2(reg_x * 37 + 11, reg_y * 19 + 7)
	## 0-2 → MAIN (60 %), 3 → DARK (20 %), 4 → EDGE-MIX (20 %)
	var zone  := reg_h % 5

	## ─── Leiterbahn-Linien: ~1/11 Spalten → vertikale Edge-Kachel ──────────
	## Nur in MAIN-Zonen, damit dunkle Cluster nicht zerschnitten werden.
	if zone < 3:
		if _hash2(tx * 43 + 1, 8888) % 11 == 0:
			var ei  := _hash2(tx, 3) % 2
			## Rotation 1 = 90° → Kachel steht vertikal
			return [_edge[ei], 1, false]

	## ─── DARK-Zone: Server-Cluster ──────────────────────────────────────────
	if zone == 3:
		var lh := _hash2(tx * 11 + 3, ty * 7 + 1) % 100
		if lh < 60:
			## Kern des Clusters: dunkle Akzent-Kachel, frei drehbar
			var ai  := _hash2(tx * 5, ty * 13) % 2
			var rot := _hash2(tx * 3, ty * 17) % 4
			return [_accent[ai], rot, false]
		if lh < 75:
			## Rand des Clusters: Edge-Kachel als Übergang
			var ei  := _hash2(tx * 7, ty * 11) % 2
			var rot := _hash2(tx * 23, ty * 29) % 4
			return [_edge[ei], rot, false]
		## Äußerer Rand: normaler Haupt-Tile (fließender Übergang)

	## ─── EDGE-MIX-Zone: Leiterbahnen + Haupt-Tiles ──────────────────────────
	if zone == 4:
		var lh := _hash2(tx * 13, ty * 9) % 100
		if lh < 35:
			var ei  := _hash2(tx * 3, ty * 7) % 2
			var rot := _hash2(tx * 17, ty * 19) % 4
			return [_edge[ei], rot, (_hash2(tx * 31, ty * 41) % 2) == 1]

	## ─── MAIN (und Übergangs-Ränder von DARK/EDGE): 5×5-Patch-Regionen ────
	## Jeder 5×5-Patch hat einen dominanten Tile-Typ → organische Teppich-Blöcke.
	var patch_x := int(floorf(float(tx) / 5.0))
	var patch_y := int(floorf(float(ty) / 5.0))
	var dominant: int = _hash2(patch_x * 31, patch_y * 23) % 5

	var main_rot := _hash2(tx * 11, ty * 13) % 4
	var flip_h := (_hash2(tx * 7,  ty * 3)  % 2) == 1

	## 75 % dominant, 25 % Abwechslung → weiche Patch-Grenzen
	var vh := _hash2(tx * 17, ty * 29) % 100
	var tile_idx: int
	if vh < 75:
		tile_idx = dominant
	else:
		tile_idx = (dominant + 1 + _hash2(tx * 19, ty * 23) % 2) % 5
	return [_main[tile_idx], main_rot, flip_h]


func _hash2(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)

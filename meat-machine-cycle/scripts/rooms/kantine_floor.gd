class_name KantineFloor
extends Node2D
## Kantine-Boden (Biom 4) -- unendlich scrollend mit organischen Blob-Clustern.
##
## tile_cafeteria_01_* — Common  (~85%): dominanter Bodenbelag
## tile_cafeteria_02_* — Uncommon (~12%): unregelmäßige Cluster
## tile_cafeteria_03_* — Rare     (~3%): seltene kleine Blobs
##
## Tisch-Reihen:
##   setup(top_y, bottom_y) wird von WaveArenaMain automatisch aufgerufen.

const TILE_SIZE: float = 256.0
const TILE_SCALE: float = 0.25   ## 256 * 0.25 = 64px draw size
const MARGIN_TILES: int = 3
const MAX_CACHE: int = 2000
const REDRAW_THRESHOLD: float = 32.0

const _TABLES: Array[Texture2D] = [
	preload("res://assets/biomes/04_cafeteria/decorations/table_cafeteria_pink.png"),
	preload("res://assets/biomes/04_cafeteria/decorations/table_cafeteria_teal.png"),
	preload("res://assets/biomes/04_cafeteria/decorations/table_cafeteria_grey.png"),
	preload("res://assets/biomes/04_cafeteria/decorations/table_cafeteria_beige.png"),
]

const _TIER1: Array[Texture2D] = [
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_01_01.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_01_02.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_01_03.png"),
]
const _TIER2: Array[Texture2D] = [
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_02_01.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_02_02.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_02_03.png"),
]
const _TIER3: Array[Texture2D] = [
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_03_01.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_03_02.png"),
	preload("res://assets/biomes/04_cafeteria/tiles/tile_cafeteria_03_03.png"),
]

const _U_CELL: int = 5
const _U_CHANCE: int = 55
const _R_CELL: int = 6
const _R_CHANCE: int = 40

var _draw_size: float = 59.0  ## 64 - 5px = tighter tile spacing
var _cache: Dictionary = {}
var _player: Node2D = null
var _last_draw_pos: Vector2 = Vector2(INF, INF)
var _top_row: int = -2
var _bot_row: int = 7
var _mid_row: int = 2
var _upper_mid_row: int = 0
var _lower_mid_row: int = 4

var _mid_bodies: Array[StaticBody2D] = []
var _upper_mid_bodies: Array[StaticBody2D] = []
var _lower_mid_bodies: Array[StaticBody2D] = []
var _last_seg_rebuild_x: float = -999999.0

const _MID_REBUILD_RANGE: int = 50
const _MID_REBUILD_DIST: float = 800.0

## Horizontaler Raster-Abstand fuer Tisch-Visuals UND Mid-Row-Kollision.
const _TABLE_VISUAL_SCALE: float = 1.56

var _top_table_row: KantineTableRow = null
var _bot_table_row: KantineTableRow = null
var _upper_mid_table_row: KantineTableRow = null
var _mid_table_row: KantineTableRow = null
var _lower_mid_table_row: KantineTableRow = null


func setup(top_y: float, bottom_y: float) -> void:
	_top_row = int(ceilf((top_y + 16.0) / _draw_size)) - 1
	_bot_row = int(floorf((bottom_y - 16.0) / _draw_size))
	@warning_ignore("integer_division")
	_mid_row = (_top_row + _bot_row) / 2
	@warning_ignore("integer_division")
	_upper_mid_row = (_top_row + _mid_row) / 2
	@warning_ignore("integer_division")
	_lower_mid_row = (_mid_row + _bot_row) / 2
	_cache.clear()
	queue_redraw()
	_rebuild_table_bodies()


func _rebuild_table_bodies() -> void:
	for child in get_children():
		child.queue_free()
	_mid_bodies.clear()
	_upper_mid_bodies.clear()
	_lower_mid_bodies.clear()
	_top_table_row = null
	_bot_table_row = null
	_upper_mid_table_row = null
	_mid_table_row = null
	_lower_mid_table_row = null

	var top_y := _top_row * _draw_size + _draw_size * 0.5
	var bot_y := _bot_row * _draw_size + _draw_size * 0.5
	_add_table_body(top_y)
	_add_table_body(bot_y)
	_top_table_row = _spawn_table_row(top_y, true, Callable())
	_bot_table_row = _spawn_table_row(bot_y, true, Callable())

	_rebuild_all_segmented_collision(0)
	_upper_mid_table_row = _spawn_table_row(
		_upper_mid_row * _draw_size + _draw_size * 0.5, false,
		Callable(self, "_row_has_table").bind(23, 31))
	_mid_table_row = _spawn_table_row(
		_mid_row * _draw_size + _draw_size * 0.5, false,
		Callable(self, "_row_has_table").bind(13, 17))
	_lower_mid_table_row = _spawn_table_row(
		_lower_mid_row * _draw_size + _draw_size * 0.5, false,
		Callable(self, "_row_has_table").bind(37, 41))


func _spawn_table_row(center_y: float, continuous: bool, has_cb: Callable) -> KantineTableRow:
	var row := KantineTableRow.new()
	row.textures = Array(_TABLES, TYPE_OBJECT, "Texture2D", null)
	row.row_y = center_y
	row.draw_size = _draw_size
	row.continuous = continuous
	row.has_table_cb = has_cb
	add_child(row)
	return row


func _add_table_body(center_y: float) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(0.0, center_y)
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(200000.0, _draw_size)
	shape_node.shape = rect
	body.add_child(shape_node)
	add_child(body)


func _rebuild_all_segmented_collision(center_tx: int) -> void:
	_last_seg_rebuild_x = float(center_tx) * (_draw_size * _TABLE_VISUAL_SCALE)
	_rebuild_segmented_collision(center_tx, _upper_mid_row, _upper_mid_bodies,
		Callable(self, "_row_has_table").bind(23, 31))
	_rebuild_segmented_collision(center_tx, _mid_row, _mid_bodies,
		Callable(self, "_row_has_table").bind(13, 17))
	_rebuild_segmented_collision(center_tx, _lower_mid_row, _lower_mid_bodies,
		Callable(self, "_row_has_table").bind(37, 41))


func _rebuild_segmented_collision(center_tx: int, row_int: int, bodies: Array[StaticBody2D], has_cb: Callable) -> void:
	for b in bodies:
		if is_instance_valid(b):
			b.queue_free()
	bodies.clear()
	var center_y: float = row_int * _draw_size + _draw_size * 0.5
	var tx_min := center_tx - _MID_REBUILD_RANGE
	var tx_max := center_tx + _MID_REBUILD_RANGE
	var group_start: int = -99999
	for tx in range(tx_min, tx_max + 2):
		var has_table: bool = has_cb.call(tx) if tx <= tx_max else false
		if has_table and group_start < -90000:
			group_start = tx
		elif not has_table and group_start > -90000:
			_add_segment(group_start, tx, center_y, bodies)
			group_start = -99999
	if group_start > -90000:
		_add_segment(group_start, tx_max + 1, center_y, bodies)


func _add_segment(from_tx: int, to_tx: int, center_y: float, bodies: Array[StaticBody2D]) -> void:
	var h_stride: float = _draw_size * _TABLE_VISUAL_SCALE
	var w: float = float(to_tx - from_tx) * h_stride
	var cx: float = (float(from_tx) + float(to_tx - from_tx) * 0.5) * h_stride
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = Vector2(cx, center_y)
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(w, _draw_size)
	shape_node.shape = rect
	body.add_child(shape_node)
	add_child(body)
	bodies.append(body)


func _ready() -> void:
	z_index = -4096
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## BUG-28: Blend-Zeit (s), über die slip_factor beim Betreten/Verlassen eines Slip-Tiles
## weich hoch-/runtergefahren wird — verhindert harte Friction-Sprünge an Tile-Kanten.
const SLIP_BLEND_TIME: float = 0.15


var _row_table_cache: Dictionary = {}


func _process(delta: float) -> void:
	var tree := get_tree()
	# BUG-28: slip_factor fuer ALLE Spieler (inkl. Koop Client Player_2) weich nachfuehren.
	if tree != null:
		var players := tree.get_nodes_in_group("player")
		for p: Variant in players:
			if not is_instance_valid(p) or not (p is Node2D):
				continue
			if "slip_factor" in p:
				var slip_target := 1.0 if is_slippery_world_pos((p as Node2D).global_position) else 0.0
				p.slip_factor = move_toward(p.slip_factor, slip_target, delta / SLIP_BLEND_TIME)
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var focus_pos: Vector2
	if is_instance_valid(cam):
		focus_pos = cam.global_position
	else:
		if not is_instance_valid(_player):
			_player = PlayerQueryCache.get_player()
			if not is_instance_valid(_player):
				return
		focus_pos = _player.global_position
	if focus_pos.distance_to(_last_draw_pos) > REDRAW_THRESHOLD:
		_last_draw_pos = focus_pos
		queue_redraw()
	if absf(focus_pos.x - _last_seg_rebuild_x) > _MID_REBUILD_DIST:
		_rebuild_all_segmented_collision(
			int(roundf(focus_pos.x / maxf(1.0, _draw_size * _TABLE_VISUAL_SCALE))))


func set_contamination(_t: float) -> void:
	pass  ## Legacy-Kompatibilität; Contamination-System entfernt.


func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return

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
	var dst := Rect2(pos, Vector2(_draw_size + 1.0, _draw_size + 1.0))

	_blit(tex, dst, flip_h, flip_v)

	if entry.size() > 3 and entry[3] != null:
		draw_texture_rect(entry[3] as Texture2D, dst, false)


func _blit(tex: Texture2D, dst: Rect2, flip_h: bool, flip_v: bool) -> void:
	if not flip_h and not flip_v:
		draw_texture_rect(tex, dst, false)
		return
	var src_x := TILE_SIZE if flip_h else 0.0
	var src_y := TILE_SIZE if flip_v else 0.0
	var src_w := -TILE_SIZE if flip_h else TILE_SIZE
	var src_h := -TILE_SIZE if flip_v else TILE_SIZE
	draw_texture_rect_region(tex, dst, Rect2(src_x, src_y, src_w, src_h))


## Universelle Tisch-Präsenz-Funktion für alle segmentierten Reihen.
## seed_a steuert Tischgruppen-Länge (1-8), seed_b Lücken-Länge (1-4).
func _row_has_table(tx: int, seed_a: int, seed_b: int) -> bool:
	var cache_key := Vector3i(tx, seed_a, seed_b)
	if _row_table_cache.has(cache_key):
		return bool(_row_table_cache[cache_key])
	var p := absi(tx)
	var band_offset := 0 if tx >= 0 else 50000
	var is_table := true
	var accum := 0
	var band := band_offset
	var result := true
	while true:
		var size := ((_hash2(band, seed_a) % 8) + 1) if is_table else ((_hash2(band, seed_b) % 4) + 1)
		if p < accum + size:
			result = is_table
			break
		accum += size
		is_table = not is_table
		band += 1
	if _row_table_cache.size() >= 4096:
		_row_table_cache.clear()
	_row_table_cache[cache_key] = result
	return result


func _compute_tile(tx: int, ty: int) -> Array:
	var tex := _pick_tile(tx, ty)
	return [tex, false, false, null]


## BUG-28: True, wenn die Zelle unter world_pos eines der beiden rutschigen Tiles zeigt
## (tile_cafeteria_03_01 / 03_02 = _TIER3[0]/[1]). Muss exakt der Auswahl in _pick_tile()
## entsprechen, damit "rutschig" genau dort gilt, wo der Spieler die grünen Tiles SIEHT.
func is_slippery_world_pos(world_pos: Vector2) -> bool:
	var tx := int(floorf(world_pos.x / _draw_size))
	var ty := int(floorf(world_pos.y / _draw_size))
	if not _in_blob(tx, ty, _R_CELL, _R_CHANCE, 557, 643):
		return false
	var idx := _hash2(tx + 7, ty + 11) % _TIER3.size()
	return idx == 0 or idx == 1


func _pick_tile(tx: int, ty: int) -> Texture2D:
	if _in_blob(tx, ty, _R_CELL, _R_CHANCE, 557, 643):
		return _TIER3[_hash2(tx + 7, ty + 11) % _TIER3.size()]
	if _in_blob(tx, ty, _U_CELL, _U_CHANCE, 139, 241):
		return _TIER2[_hash2(tx + 3, ty + 17) % _TIER2.size()]
	return _TIER1[_hash2(tx + 19, ty + 5) % _TIER1.size()]


func _in_blob(col: int, row: int, cell_size: int, chance: int, sc: int, sr: int) -> bool:
	var bc0: int = _floor_div(col, cell_size)
	var br0: int = _floor_div(row, cell_size)
	for dc: int in range(-1, 2):
		for dr: int in range(-1, 2):
			var bc: int = bc0 + dc
			var br: int = br0 + dr
			if _hash2(bc * sc + 431, br * sr + 619) % 100 >= chance:
				continue
			var ch: int = _hash2(bc * 719 + 293, br * 881 + 347)
			var cx: float = float(bc * cell_size) + float(ch % cell_size) + 0.5
			var cy: float = float(br * cell_size) + float((ch >> 4) % cell_size) + 0.5
			var rh: int = _hash2(bc + 137, br + 251)
			var max_r: float = float(cell_size) * 0.45
			var eff_r: float = max_r * (0.40 + float(rh % 13) * 0.046)
			var theta: float = float(_hash2(bc + 503, br + 607) % 8) * PI / 8.0
			var dx: float = float(col) + 0.5 - cx
			var dy: float = float(row) + 0.5 - cy
			var cos_t: float = cos(theta)
			var sin_t: float = sin(theta)
			var rx: float = dx * cos_t + dy * sin_t
			var ry: float = -dx * sin_t + dy * cos_t
			var stretch: float = 1.0 + float(_hash2(bc * 3 + 73, br * 7 + 89) % 9) * 0.1
			if sqrt(rx * rx + ry * ry / (stretch * stretch)) <= eff_r:
				return true
	return false


@warning_ignore("integer_division")
func _floor_div(a: int, b: int) -> int:
	if a >= 0:
		return a / b
	return -((-a + b - 1) / b)


func _hash2(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)

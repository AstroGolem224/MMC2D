class_name ServerRoomFloor
extends InfiniteArenaFloor
## Server-Katakomben Boden — Arena 1.
## Zone-System mit 6x4-Regionen, Kabel-Spalten + Gitter-Nachbarn.
## Prop-Spawning lief frueher ueber atlas-geslicete Sheets (props_a/b/c),
## diese Assets wurden durch Einzel-PNGs in decorations/ ersetzt — jetzt
## uebernimmt ArenaRoomDecorator im server_room_main.gd das Decoration-
## Spawning ueber den Standard-Mechanismus.

## Gitter-Tile — wird NUR neben Kabelleitungs-Spalten gezeichnet, nie im Main-Pool
const _GITTER_TEX := preload("res://assets/biomes/02_server_room/tiles/server_room_tiles2.png")

## Separater Cache für Rotation-Einträge [tex, rot_steps, flip_h]
var _rot_cache: Dictionary = {}
var _gitter_texture: Texture2D = null

## ─── Begrenzungs-Racks (Top/Bottom-Walls) ───────────────────────────────
## Wand-Racks aus decorations/Serverwall/, chunk-managed gespawnt.
## Top-Wand: r2_c0 common (70%), r0_c0/r0_c2/r1_c0 je 10% rare.
## Bottom-Wand: nur r0_c0 (einheitlich).
const _TOP_COMMON_PATH: String = "res://assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r2_c0.png"
const _TOP_RARE_PATHS: Array[String] = [
	"res://assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c0.png",
	"res://assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c2.png",
	"res://assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r1_c0.png",
]
const _TOP_RARE_PCT: int = 30  ## 30% → je 10% pro Rare-Asset

const _BOUNDARY_BOT_POOL: Array[String] = [
	"res://assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c0.png",
]

## Top-Wand: uniform Scale auf gleiche Höhe (kein Jitter, keine Breiten-Normierung).
## Alle 4 Assets haben 256px Canvas-Höhe; scale = BOUNDARY_TARGET_H / 256 für beide Achsen.
## Wall-Größe -20% gegenüber Vor-Revision (130→104). Slot-Breite 62 → Common-Racks
## (r2_c0, 56px breit, 70% Pool) liegen nahezu bündig nebeneinander (6px Gap). Rares
## überlappen leicht: r0_c0=63 (-1px), r1_c0=74 (-12px), r0_c2=80 (-18px). Akzeptabel,
## wirkt wie organisch gestaffelte Server-Racks statt "Lücken-Fassade".
const BOUNDARY_TARGET_H: float = 104.0
const BOUNDARY_SLOT_W: float = 62.0
const BOUNDARY_TARGET_W_BOT: float = 58.0  ## Bottom-Wand ebenfalls -20% (war 72).
const BOUNDARY_SPAWN_MARGIN: float = 900.0
const BOUNDARY_DESPAWN_MARGIN: float = 1200.0

## Y-Sort: Sort-Line bei 1/3 der Prop-Hoehe von oben.
const BOUNDARY_SORT_LINE_FRACTION: float = 0.33
const BOUNDARY_Z_SCALE: float = 0.25

var _top_common_tex: Texture2D = null
var _top_rare_pool: Array[Texture2D] = []
var _boundary_bot_pool: Array[Texture2D] = []
var _boundary_top_y: float = 0.0
var _boundary_bot_y: float = 0.0
## Gespawnt: key Vector2i(0=top/1=bot, slot) → StaticBody2D
var _boundary_nodes: Dictionary = {}
var _last_boundary_cam_x: float = INF


func _get_tile_config() -> Dictionary:
	return {
		"edge": [
			"res://assets/biomes/02_server_room/tiles/server_room2_edge1.png",
			"res://assets/biomes/02_server_room/tiles/server_room2_edge2.png",
		],
		"main": [
			"res://assets/biomes/02_server_room/tiles/server_room_tiles0.png",
			"res://assets/biomes/02_server_room/tiles/server_room_tiles1.png",
			## server_room_tiles2.png (Gitter) wird NICHT hier geladen —
			## es erscheint ausschließlich neben Kabelleitungs-Spalten (_gitter_texture).
		],
		"rare": [
			"res://assets/biomes/02_server_room/tiles/server_room2_1.png",
			"res://assets/biomes/02_server_room/tiles/server_room2_3.png",
			"res://assets/biomes/02_server_room/tiles/server_room_tiles_all_3.png",
			"res://assets/biomes/02_server_room/tiles/server_room_tiles_all_5.png",
			"res://assets/biomes/02_server_room/tiles/server_room_tiles_all_6.png",
		],
	}


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	super.setup(floor_top_y, floor_bottom_y)
	_gitter_texture = _GITTER_TEX
	for key in _boundary_nodes:
		var old_node: Variant = _boundary_nodes[key]
		if is_instance_valid(old_node):
			(old_node as Node).queue_free()
	_boundary_nodes.clear()
	_top_rare_pool.clear()
	_boundary_bot_pool.clear()
	_last_boundary_cam_x = INF
	## Racks gegen die inneren Kanten der oberen/unteren Edge-Reihe anlegen.
	## Top-Wand-Offset 64px — Racks sitzen tief genug, dass bei neuer Höhe (104px) KEIN
	## Rack-Top am Bildschirmrand abgeschnitten wird. Vorher 40px → Tops der meisten
	## Racks waren oben gecappt.
	_boundary_top_y = floor_top_y + _tile_size * 0.5 + 64.0
	_boundary_bot_y = floor_top_y + (ROW_COUNT - 1) * _tile_size + _tile_size * 0.5
	_top_common_tex = load(_TOP_COMMON_PATH) as Texture2D
	for path in _TOP_RARE_PATHS:
		var t: Texture2D = load(path)
		if t:
			_top_rare_pool.append(t)
	for path in _BOUNDARY_BOT_POOL:
		var t: Texture2D = load(path)
		if t:
			_boundary_bot_pool.append(t)


func _process(delta: float) -> void:
	super._process(delta)
	_update_boundary_props()


func _update_boundary_props() -> void:
	if _top_common_tex == null and _boundary_bot_pool.is_empty():
		return
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	var cam_x := cam.global_position.x
	if absf(cam_x - _last_boundary_cam_x) < 32.0:
		return
	_last_boundary_cam_x = cam_x
	var slot_start := int(floorf((cam_x - BOUNDARY_SPAWN_MARGIN) / BOUNDARY_SLOT_W))
	var slot_end   := int(ceilf((cam_x + BOUNDARY_SPAWN_MARGIN)  / BOUNDARY_SLOT_W))
	for slot in range(slot_start, slot_end + 1):
		_ensure_top_prop(slot)
		_ensure_bot_prop(slot)
	## Despawn weit entfernte Nodes
	var to_free: Array[Vector2i] = []
	for key: Vector2i in _boundary_nodes:
		var node: Variant = _boundary_nodes[key]
		if not is_instance_valid(node):
			to_free.append(key)
			continue
		if absf((node as Node2D).global_position.x - cam_x) > BOUNDARY_DESPAWN_MARGIN:
			to_free.append(key)
	for key in to_free:
		var old_n: Variant = _boundary_nodes.get(key)
		if is_instance_valid(old_n):
			(old_n as Node).queue_free()
		_boundary_nodes.erase(key)


func _ensure_top_prop(slot: int) -> void:
	if _top_common_tex == null:
		return
	var key := Vector2i(0, slot)
	if _boundary_nodes.has(key):
		return
	var h := _hash2_floor(slot * 13 + 5, "top".hash())
	## Gewichteter Pool-Pick: 100 - _TOP_RARE_PCT % common, Rest rare
	var rarity := h % 100
	var tex: Texture2D
	if rarity < _TOP_RARE_PCT and not _top_rare_pool.is_empty():
		@warning_ignore("integer_division")
		tex = _top_rare_pool[(h / 100) % _top_rare_pool.size()]
	else:
		tex = _top_common_tex
	var flip_h: bool = ((h >> 8) & 1) == 1
	var wx: float = slot * BOUNDARY_SLOT_W
	## Top-Wand: uniform-scale auf gleiche Höhe, unten bündig → alle Racks gleich hoch,
	## Tops fluchten visuell (Kabel laufen bis zum oberen Bildschirmrand).
	_boundary_nodes[key] = _spawn_boundary_prop_uniform_h(tex, wx, _boundary_top_y, flip_h, true)


func _ensure_bot_prop(slot: int) -> void:
	if _boundary_bot_pool.is_empty():
		return
	var key := Vector2i(1, slot)
	if _boundary_nodes.has(key):
		return
	var h := _hash2_floor(slot * 13 + 5, "bot".hash())
	var tex: Texture2D = _boundary_bot_pool[h % _boundary_bot_pool.size()]
	var flip_h: bool = ((h >> 8) & 1) == 1
	var wx: float = slot * BOUNDARY_SLOT_W
	## Bottom-Wand: klassische Breiten-Normierung (nur eine Textur, kein Höhen-Mismatch möglich).
	_boundary_nodes[key] = _spawn_boundary_prop_target_w(tex, wx, _boundary_bot_y, flip_h, false)


## Top-Wand: skaliert auf gemeinsame Welt-Höhe BOUNDARY_TARGET_H; Breite folgt aus Aspect-Ratio.
func _spawn_boundary_prop_uniform_h(tex: Texture2D, wx: float, wy: float, flip_h: bool, bottom_aligned: bool) -> StaticBody2D:
	var tex_w := maxf(1.0, float(tex.get_width()))
	var tex_h := maxf(1.0, float(tex.get_height()))
	var s: float = BOUNDARY_TARGET_H / tex_h
	return _build_boundary_body(tex, wx, wy, flip_h, bottom_aligned, s, s, tex_w * s, tex_h * s)


## Bottom-Wand: skaliert auf gemeinsame Welt-Breite BOUNDARY_TARGET_W_BOT (Legacy-Verhalten).
func _spawn_boundary_prop_target_w(tex: Texture2D, wx: float, wy: float, flip_h: bool, bottom_aligned: bool) -> StaticBody2D:
	var tex_w := maxf(1.0, float(tex.get_width()))
	var tex_h := maxf(1.0, float(tex.get_height()))
	var s: float = BOUNDARY_TARGET_W_BOT / tex_w
	return _build_boundary_body(tex, wx, wy, flip_h, bottom_aligned, s, s, tex_w * s, tex_h * s)


func _build_boundary_body(tex: Texture2D, wx: float, wy: float, flip_h: bool, bottom_aligned: bool, scale_x: float, scale_y: float, disp_w: float, disp_h: float) -> StaticBody2D:

	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.global_position = Vector2(wx, wy)

	## Sprite-Position bestimmen (Sprite-Center relativ zu body.position):
	## bottom_aligned → Sprite-Unterkante bei body.y (Center = -disp_h/2).
	## zentriert → Sprite-Center bei body.y.
	var sprite_cy: float = -disp_h * 0.5 if bottom_aligned else 0.0

	## Kollisions-Box deckt 85% der Sprite-Hoehe ab und sitzt mittig im Sprite,
	## sodass der Spieler nicht durch die Racks laufen kann.
	var shape_node := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(disp_w, disp_h * 0.85)
	shape_node.shape = rect
	shape_node.position = Vector2(0.0, sprite_cy)
	body.add_child(shape_node)

	var sprite := Sprite2D.new()
	sprite.texture = tex
	sprite.scale = Vector2(-scale_x if flip_h else scale_x, scale_y)
	sprite.position = Vector2(0.0, sprite_cy)
	body.add_child(sprite)

	## Y-Sort: Sort-Line auf 1/3 von oben der sichtbaren Rack-Flaeche.
	var sprite_center_y: float = wy + sprite.position.y
	var sort_y: float = sprite_center_y - disp_h * (0.5 - BOUNDARY_SORT_LINE_FRACTION)
	body.z_as_relative = false
	body.z_index = clampi(int(sort_y * BOUNDARY_Z_SCALE), -4095, 4096)

	add_child(body)
	return body


func _exit_tree() -> void:
	for key in _boundary_nodes:
		var node: Variant = _boundary_nodes[key]
		if is_instance_valid(node):
			(node as Node).queue_free()
	_boundary_nodes.clear()


## ─── Rotation-fähiges Draw-Override ────────────────────────────────────────
## Ersetzt InfiniteArenaFloor._draw() — nutzt das 6×4-Zonen-System mit 4-Rotation.
func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	var vp_size    := get_viewport_rect().size
	var zoom       := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half_w: float = (vp_size.x / zoom.x) * 0.5
	var cam_x: float = cam.global_position.x
	var ts := _tile_size
	var margin := ts * 3.0
	var col_start := int(floorf((cam_x - view_half_w - margin) / ts))
	var col_end   := int(ceilf( (cam_x + view_half_w + margin) / ts))
	var half := ts * 0.5
	for col in range(col_start, col_end + 1):
		for row in range(ROW_COUNT):
			var entry: Array = _get_tile_rot(col, row)
			var tex: Texture2D = entry[0]
			var pos := Vector2(col * ts, _floor_top + row * ts)
			if not tex:
				draw_rect(Rect2(pos, Vector2(ts + 1.0, ts + 1.0)), _fallback_color)
				continue
			var rot_steps: int = entry[1]
			var flip_h: bool   = entry[2]
			if rot_steps == 0 and not flip_h:
				draw_texture_rect(tex, Rect2(pos, Vector2(ts + 1.0, ts + 1.0)), false)
			else:
				var center := pos + Vector2(half, half)
				draw_set_transform(center, float(rot_steps) * PI * 0.5, Vector2(-1.0 if flip_h else 1.0, 1.0))
				draw_texture_rect(tex, Rect2(Vector2(-half, -half), Vector2(ts + 1.0, ts + 1.0)), false)
				draw_set_transform_matrix(Transform2D.IDENTITY)


func _get_tile_rot(col: int, row: int) -> Array:
	var key := Vector2i(col, row)
	if _rot_cache.has(key):
		return _rot_cache[key]
	var entry := _calc_tile_rot(col, row)
	if _rot_cache.size() < MAX_CACHE_SIZE:
		_rot_cache[key] = entry
	return entry


## Hilfsfunktion: gibt zurück ob 'col' eine Kabelleitungs-Spalte ist (~1/11 Spalten).
func _is_kabel_spalte(col: int) -> bool:
	return _hash2_floor(col * 43 + 1, 8888) % 11 == 0


func _calc_tile_rot(col: int, row: int) -> Array:
	## Edge-Reihen (0 und ROW_COUNT-1): Edge-Tiles, keine Rotation
	if row == 0 or row == ROW_COUNT - 1:
		if _edge_textures.is_empty():
			return [null, 0, false]
		var ei := _hash2_floor(col, row * 31 + 7) % _edge_textures.size()
		return [_edge_textures[ei], 0, false]

	## ── Kabel-Spalten-System (vor Zone-Logik) ──────────────────────────────
	## Kabelleitungs-Spalten: immer rot=1 (90°) → vertikal, nie horizontal
	if _is_kabel_spalte(col) and not _edge_textures.is_empty():
		var ei := _hash2_floor(col, 3) % _edge_textures.size()
		return [_edge_textures[ei], 1, false]
	## Kabel-Nachbar-Spalten: immer Gitter-Tile (exklusiv neben Kabelleitungs-Spalten)
	if (_is_kabel_spalte(col - 1) or _is_kabel_spalte(col + 1)) and _gitter_texture != null:
		return [_gitter_texture, 0, false]

	## Zone: 6×4-Kachel-Regionen → 0-2 MAIN (60%), 3 DARK (20%), 4 EDGE-MIX (20%)
	var reg_x := int(floorf(float(col) / 6.0))
	var reg_y := int(floorf(float(row) / 4.0))
	var reg_h := _hash2_floor(reg_x * 37 + 11, reg_y * 19 + 7)
	var zone  := reg_h % 5

	## DARK-Zone: rare tiles (kein zufälliges Kabel-Edge-Tile mehr hier)
	if zone == 3 and not _rare_textures.is_empty():
		var lh := _hash2_floor(col * 11 + 3, row * 7 + 1) % 100
		if lh < 60:
			var ai  := _hash2_floor(col * 5, row * 13) % _rare_textures.size()
			var rot := _hash2_floor(col * 3, row * 17) % 4
			return [_rare_textures[ai], rot, false]
		## lh >= 60: fällt durch zu MAIN

	## MAIN: 5×5-Patch-Regionen mit dominantem Tile
	if _main_textures.is_empty():
		return [null, 0, false]
	var patch_x  := int(floorf(float(col) / 5.0))
	var patch_y  := int(floorf(float(row) / 5.0))
	var dominant := _hash2_floor(patch_x * 31, patch_y * 23) % _main_textures.size()
	var main_rot := _hash2_floor(col * 11, row * 13) % 4
	var flip_h   := (_hash2_floor(col * 7, row * 3) % 2) == 1
	var vh       := _hash2_floor(col * 17, row * 29) % 100
	var tile_idx: int
	if vh < 75:
		tile_idx = dominant
	else:
		var alt_count := maxi(_main_textures.size() - 1, 1)
		tile_idx = (dominant + 1 + _hash2_floor(col * 19, row * 23) % alt_count) % _main_textures.size()
	return [_main_textures[tile_idx], main_rot, flip_h]


## Deterministischer Hash für Boden-Tiles.
func _hash2_floor(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)


func _cleanup_cache() -> void:
	super._cleanup_cache()
	if _rot_cache.size() > MAX_CACHE_SIZE:
		_rot_cache.clear()

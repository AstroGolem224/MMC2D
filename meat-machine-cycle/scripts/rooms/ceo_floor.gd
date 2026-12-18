class_name CeoFloor
extends Node2D
## CEO-Penthouse Boden — 2D-unendlich in alle Richtungen.
##
## Superblock-System (BLOCK_SIZE x BLOCK_SIZE Tiles pro Block):
##   btype 0-1 (20%): Teppich-2x2 im Zentrum (lc/lr 3-4)
##   btype 2   (10%): Gold-Rahmen 4x4 (lc/lr 2-5): Ecken + Kanten + Holz-Innen
##   btype 3   (10%): Coin-Medaillon (einzeln, lc=3 lr=3)
##   Rest       (60%): Holzboden (CEO_Floor2_0 10% / CEO_Floor2_4 90%)
##
## Teppich (CEO_Floor2_3): Original = unten-links Ecke.
##   2x2: (0,0)=oben-links=flip_v | (1,0)=oben-rechts=flip_hv
##        (0,1)=unten-links=original | (1,1)=unten-rechts=flip_h
##
## Gold-Rahmen 4x4 (lc/lr 2-5):
##   Ecken: CEO_Floor2_6 — Original = unten-links (└)
##     TL(fc=0,fr=0)=flip_v(┌) | TR(fc=3,fr=0)=flip_hv(┐)
##     BL(fc=0,fr=3)=original(└)| BR(fc=3,fr=3)=flip_h(┘)
##   Kanten oben/unten: CEO_Floor_2.png um 90 Grad gedreht (horizontaler Streifen)
##   Kanten links/rechts: CEO_Floor_2.png original (vertikaler Streifen)
##   Innen (fc/fr 1-2): Holzboden
##
## PatternMode — prozedurale Musterstempelung via add_pattern():
##   FRAME          — Gold-Rahmen beliebiger Groesse
##   DIAGONAL_NW_SE — Diagonale Kette oben-links → unten-rechts (┌┘┌┘...)
##   DIAGONAL_NE_SW — Diagonale Kette oben-rechts → unten-links (┐└┐└...)
##   ZIGZAG_H       — Horizontaler Zickzack, eine Reihe (└┐└┐...)
##   ZIGZAG_V       — Vertikaler Zickzack, eine Spalte (┌┘┌┘...)
##   DIAMOND        — Raute: 8 Ecktiles an den 4 Extrempunkten

enum PatternMode {
	FRAME = 0,
	DIAGONAL_NW_SE = 1,
	DIAGONAL_NE_SW = 2,
	ZIGZAG_H = 3,
	ZIGZAG_V = 4,
	DIAMOND = 5,
}

const TILE_SIZE: float = 64.0
const MARGIN_TILES: int = 3
const BLOCK_SIZE: int = 8
## _draw_tile() tile-type thresholds (0-9 range from _hash2 % 10)
const _BTYPE_CARPET_MAX: int  = 2   ## btype 0-1 → carpet pattern
const _BTYPE_FRAME: int       = 2   ## btype 2   → frame pattern
const _BTYPE_COIN: int        = 3   ## btype 3   → coin tile
## _draw_tile() carpet position within block (2×2 center at lc/lr 3-4)
const _CARPET_INNER_MIN: int  = 3
const _CARPET_INNER_MAX: int  = 4
## _draw_tile() frame position (4×4 centered, lc/lr 2-5)
const _FRAME_INNER_MIN: int   = 2
const _FRAME_INNER_MAX: int   = 5
const _FRAME_LAST: int        = 3   ## local offset for the far edge (fc/fr == 3)
## Hash modulus for tile variant selection
const _BTYPE_MOD: int         = 10
## Threshold below which MAIN0 variant is drawn instead of MAIN4
const _MAIN0_THRESHOLD: int   = 1

const _TEX_MAIN0: Texture2D  = preload("res://assets/biomes/03_ceo/tiles/ceo_floor2_0.png")
const _TEX_MAIN4: Texture2D  = preload("res://assets/biomes/03_ceo/tiles/ceo_floor2_4.png")
const _TEX_CARPET: Texture2D = preload("res://assets/biomes/03_ceo/tiles/ceo_floor2_3.png")
const _TEX_CORNER: Texture2D = preload("res://assets/biomes/03_ceo/tiles/ceo_floor2_6.png")
const _TEX_EDGE: Texture2D   = preload("res://assets/biomes/03_ceo/tiles/ceo_floor_2.png")
const _TEX_COIN: Texture2D   = preload("res://assets/biomes/03_ceo/tiles/ceo_floor2_5.png")

## ─── Prop-System ───
## Zwei Spritesheets, je 3x3 Raster (682px pro Zelle bei 2048x2048px).
const _TEX_PROPS_A: Texture2D = preload("res://assets/biomes/03_ceo/tiles/ceo_props_a.png")
const _TEX_PROPS_B: Texture2D = preload("res://assets/biomes/03_ceo/tiles/ceo_props_b.png")
## Props pro Sheet A: [col,row] → Name
##   [0,0] Sofa           [1,0] CEO-Schreibtisch  [2,0] Compliance-Schild
##   [0,1] Glastisch      [1,1] Garderobe          [2,1] Kristall-Cluster
##   [0,2] Skulptur       [1,2] Sessel             [2,2] Daten-Obelisk
## Props pro Sheet B:
##   [0,0] Buerostu.hle   [1,0] Laptop-Schreibtisch [2,0] Holografische Weltkarte
##   [0,1] Tresor         [1,1] Hologramm-Projektor  [2,1] Gold-Hand-Trophaee
##   [0,2] Boden-Panel    [1,2] VR-Thron-Sessel      [2,2] Holo-Tisch
const SHEET_COLS: int       = 3     ## Spalten pro Sheet
const SHEET_ROWS: int       = 3     ## Reihen pro Sheet
const PROP_CELL_TILES: int  = 3     ## Prop-Gitter: 3 Tiles × 64px = 192px pro Zelle
const PROP_SCALE: float     = 0.17  ## 682px × 0.17 ≈ 116px Darstellungsgrösse
const PROP_FILL_DENOM: int  = 2     ## 1 von 2 Zellen (~50%) — 2.5x dichter als vorher
const PROP_JITTER: float    = 65.0  ## Hash-Jitter ±px pro Zelle — bricht Gitterlinien
const PROP_COL_W: float     = 60.0  ## Hitbox-Breite (World-px)
const PROP_COL_H: float     = 55.0  ## Hitbox-Höhe (World-px)
const PROP_COL_LAYER: int   = 1
const PROP_COL_MASK: int    = 0
const PROP_SPAWN_MARGIN: float   = 800.0
const PROP_DESPAWN_MARGIN: float = 1000.0

## Sort-Line: 1/3 von oben = Y-Anker für z_index (wie in arena_room_decorator.gd)
const SORT_LINE_FRACTION: float = 0.33
const Z_SORT_SCALE: float = 0.25

var _player: Node2D
var _last_draw_pos: Vector2 = Vector2(INF, INF)
var _patterns: Array[Dictionary] = []
var _spawned_props: Dictionary = {}
var _empty_prop_cells: Dictionary = {}
var _needs_redraw: bool = true


func setup(_floor_top_y: float, _floor_bottom_y: float) -> void:
	z_index = -4096
	add_to_group("arena_floor")


## Registriert ein Muster. Wird jeden Frame in _draw() ueber den Basisboden gerendert.
## origin: Tile-Koordinaten (Welt-Tile-Raum, nicht Pixel).
## size:   Ausdehnung in Tiles. Bedeutung je nach Mode:
##   FRAME:          Breite x Hoehe des Rahmens (mind. 2x2)
##   DIAGONAL_*:     mini(size.x, size.y) Schritte entlang der Diagonale
##   ZIGZAG_H:       size.x Tiles in einer Reihe
##   ZIGZAG_V:       size.y Tiles in einer Spalte
##   DIAMOND:        Mittelpunkt bei origin + size/2, Radien rx=size.x/2, ry=size.y/2
func add_pattern(mode: PatternMode, origin: Vector2i, size: Vector2i) -> void:
	_patterns.append({"mode": mode, "origin": origin, "size": size})
	queue_redraw()


## Entfernt alle gespeicherten Muster.
func clear_patterns() -> void:
	_patterns.clear()
	queue_redraw()


var _last_prop_cam_pos: Vector2 = Vector2(INF, INF)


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
	elif focus_pos.distance_to(_last_draw_pos) > TILE_SIZE * 0.5:
		_last_draw_pos = focus_pos
		queue_redraw()
	_update_prop_colliders()


func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		_needs_redraw = true
		return
	_needs_redraw = false
	var vp_size := get_viewport_rect().size
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var hw: float = (vp_size.x / zoom.x) * 0.5 + TILE_SIZE * MARGIN_TILES
	var hh: float = (vp_size.y / zoom.y) * 0.5 + TILE_SIZE * MARGIN_TILES
	var cx: float = cam.global_position.x
	var cy: float = cam.global_position.y
	var c0 := floori((cx - hw) / TILE_SIZE)
	var c1 := ceili((cx + hw) / TILE_SIZE)
	var r0 := floori((cy - hh) / TILE_SIZE)
	var r1 := ceili((cy + hh) / TILE_SIZE)
	for col in range(c0, c1 + 1):
		for row in range(r0, r1 + 1):
			_draw_tile(col, row)
	for p in _patterns:
		_draw_pattern(p.mode, p.origin, p.size)


func _draw_tile(col: int, row: int) -> void:
	var bc: int = floori(float(col) / float(BLOCK_SIZE))
	var br: int = floori(float(row) / float(BLOCK_SIZE))
	var lc: int = col - bc * BLOCK_SIZE
	var lr: int = row - br * BLOCK_SIZE
	var btype: int = _hash2(bc * 17 + 3, br * 13 + 7) % _BTYPE_MOD

	if btype < _BTYPE_CARPET_MAX and lc >= _CARPET_INNER_MIN and lc <= _CARPET_INNER_MAX and lr >= _CARPET_INNER_MIN and lr <= _CARPET_INNER_MAX:
		var oc: int = lc - _CARPET_INNER_MIN
		var or_: int = lr - _CARPET_INNER_MIN
		if _TEX_CARPET:
			_draw_flipped(_TEX_CARPET, col, row, oc == 1, or_ == 0)
			return

	elif btype == _BTYPE_FRAME and lc >= _FRAME_INNER_MIN and lc <= _FRAME_INNER_MAX and lr >= _FRAME_INNER_MIN and lr <= _FRAME_INNER_MAX:
		var fc: int = lc - _FRAME_INNER_MIN
		var fr: int = lr - _FRAME_INNER_MIN
		var is_top: bool    = (fr == 0)
		var is_bottom: bool = (fr == _FRAME_LAST)
		var is_left: bool   = (fc == 0)
		var is_right: bool  = (fc == _FRAME_LAST)
		var is_h_edge: bool = is_top or is_bottom
		var is_v_edge: bool = is_left or is_right

		if is_h_edge and is_v_edge and _TEX_CORNER:
			_draw_flipped(_TEX_CORNER, col, row, is_right, is_top)
			return
		elif is_h_edge and _TEX_EDGE:
			_draw_rotated90(_TEX_EDGE, col, row)
			return
		elif is_v_edge and _TEX_EDGE:
			draw_texture_rect(_TEX_EDGE, _tile_rect(col, row), false)
			return

	elif btype == _BTYPE_COIN and lc == _CARPET_INNER_MIN and lr == _CARPET_INNER_MIN and _TEX_COIN:
		draw_texture_rect(_TEX_COIN, _tile_rect(col, row), false)
		return

	var h: int = _hash2(col, row) % _BTYPE_MOD
	var rect := _tile_rect(col, row)
	if h < _MAIN0_THRESHOLD:
		if _TEX_MAIN0:
			draw_texture_rect(_TEX_MAIN0, rect, false)
	else:
		if _TEX_MAIN4:
			draw_texture_rect(_TEX_MAIN4, rect, false)


func _draw_pattern(mode: int, origin: Vector2i, size: Vector2i) -> void:
	match mode:
		PatternMode.FRAME:          _pattern_frame(origin, size)
		PatternMode.DIAGONAL_NW_SE: _pattern_diagonal(origin, size, false)
		PatternMode.DIAGONAL_NE_SW: _pattern_diagonal(origin, size, true)
		PatternMode.ZIGZAG_H:       _pattern_zigzag_h(origin, size)
		PatternMode.ZIGZAG_V:       _pattern_zigzag_v(origin, size)
		PatternMode.DIAMOND:        _pattern_diamond(origin, size)


## FRAME — Gold-Rahmen beliebiger Groesse (mind. 2x2).
## Ecken: CEO_Floor2_6 in 4 Orientierungen.
## Kanten: CEO_Floor_2 vertikal (original) oder horizontal (rotiert 90 Grad).
func _pattern_frame(origin: Vector2i, size: Vector2i) -> void:
	if not _TEX_CORNER or not _TEX_EDGE:
		return
	for fc in range(size.x):
		for fr in range(size.y):
			var col := origin.x + fc
			var row := origin.y + fr
			var is_top    := fr == 0
			var is_bottom := fr == size.y - 1
			var is_left   := fc == 0
			var is_right  := fc == size.x - 1
			if is_top and is_left:
				_draw_flipped(_TEX_CORNER, col, row, false, true)          # ┌
			elif is_top and is_right:
				_draw_flipped(_TEX_CORNER, col, row, true, true)           # ┐
			elif is_bottom and is_left:
				_draw_flipped(_TEX_CORNER, col, row, false, false)         # └
			elif is_bottom and is_right:
				_draw_flipped(_TEX_CORNER, col, row, true, false)          # ┘
			elif is_top or is_bottom:
				_draw_rotated90(_TEX_EDGE, col, row)                       # ━
			elif is_left or is_right:
				draw_texture_rect(_TEX_EDGE, _tile_rect(col, row), false)  # ┃


## Zeichnet ein 2x2 geschlossenes Rechteck — kleinstes gueltiges PatSys-Element.
## Verbindungsnachweis: ┌→┐ (RIGHT↔LEFT) ┌→└ (BOTTOM↔TOP) └→┘ (RIGHT↔LEFT) ┐→┘ (BOTTOM↔TOP)
func _draw_mini_rect(col: int, row: int) -> void:
	_draw_flipped(_TEX_CORNER, col,     row,     false, true)   # ┌
	_draw_flipped(_TEX_CORNER, col + 1, row,     true,  true)   # ┐
	_draw_flipped(_TEX_CORNER, col,     row + 1, false, false)  # └
	_draw_flipped(_TEX_CORNER, col + 1, row + 1, true,  false)  # ┘


## DIAGONAL — Kette geschlossener 2x2-Rechtecke entlang einer Diagonale.
## ne_sw=false: NW→SE   ne_sw=true: NE→SW
## steps = mini(size.x, size.y) / 2   (jeder Schritt = 2 Tiles)
##
## Visuell NW→SE (steps=3):
##   ┌┐
##   └┘
##      ┌┐
##      └┘
##         ┌┐
##         └┘
func _pattern_diagonal(origin: Vector2i, size: Vector2i, ne_sw: bool) -> void:
	@warning_ignore("integer_division")
	var steps := mini(size.x, size.y) / 2
	for i in range(steps):
		var col := origin.x + (size.x - 2 - i * 2 if ne_sw else i * 2)
		var row := origin.y + i * 2
		_draw_mini_rect(col, row)


## ZIGZAG_H — Horizontale Reihe geschlossener 2x2-Rechtecke.
## count = size.x / 2
##
## Visuell (count=3):
##   ┌┐┌┐┌┐
##   └┘└┘└┘
func _pattern_zigzag_h(origin: Vector2i, size: Vector2i) -> void:
	@warning_ignore("integer_division")
	for i in range(size.x / 2):
		_draw_mini_rect(origin.x + i * 2, origin.y)


## ZIGZAG_V — Vertikale Spalte geschlossener 2x2-Rechtecke.
## count = size.y / 2
##
## Visuell (count=3):
##   ┌┐
##   └┘
##   ┌┐
##   └┘
##   ┌┐
##   └┘
func _pattern_zigzag_v(origin: Vector2i, size: Vector2i) -> void:
	@warning_ignore("integer_division")
	for i in range(size.y / 2):
		_draw_mini_rect(origin.x, origin.y + i * 2)


## DIAMOND — Geschlossene Raute aus 12 Ecktiles (4x4 Tile-Einheit).
##
## Verifizierten geschlossenen Loop (alle 12 Verbindungen geprueft):
##   col:  0  1  2  3
##   r+0:  .  ┌  ┐  .
##   r+1:  ┌  ┘  └  ┐
##   r+2:  └  ┐  ┌  ┘
##   r+3:  .  └  ┘  .
##
## Trace: ┌(1,0)→┐(2,0)→└(3,1)→┌(2,2)→┘(3,2)→└(2,3)→┘(1,3)
##        →┐(1,2)→└(0,2)→┌(0,1)→┘(1,1)→┌(1,0) ✓ geschlossen
func _pattern_diamond(origin: Vector2i, _size: Vector2i) -> void:
	var ox := origin.x
	var oy := origin.y
	_draw_flipped(_TEX_CORNER, ox + 1, oy + 0, false, true)   # ┌
	_draw_flipped(_TEX_CORNER, ox + 2, oy + 0, true,  true)   # ┐
	_draw_flipped(_TEX_CORNER, ox + 0, oy + 1, false, true)   # ┌
	_draw_flipped(_TEX_CORNER, ox + 1, oy + 1, true,  false)  # ┘
	_draw_flipped(_TEX_CORNER, ox + 2, oy + 1, false, false)  # └
	_draw_flipped(_TEX_CORNER, ox + 3, oy + 1, true,  true)   # ┐
	_draw_flipped(_TEX_CORNER, ox + 0, oy + 2, false, false)  # └
	_draw_flipped(_TEX_CORNER, ox + 1, oy + 2, true,  true)   # ┐
	_draw_flipped(_TEX_CORNER, ox + 2, oy + 2, false, true)   # ┌
	_draw_flipped(_TEX_CORNER, ox + 3, oy + 2, true,  false)  # ┘
	_draw_flipped(_TEX_CORNER, ox + 1, oy + 3, false, false)  # └
	_draw_flipped(_TEX_CORNER, ox + 2, oy + 3, true,  false)  # ┘


## Zeichnet Textur mit optionaler Spiegelung via draw_set_transform (Scale -1).
## Godot 4: draw_texture_rect unterstuetzt keine negativen Rect2-Groessen fuer Flipping.
func _draw_flipped(tex: Texture2D, col: int, row: int, flip_h: bool, flip_v: bool) -> void:
	var ts := TILE_SIZE
	var x := col * ts
	var y := row * ts
	var sx := -1.0 if flip_h else 1.0
	var sy := -1.0 if flip_v else 1.0
	var ox := ts if flip_h else 0.0
	var oy := ts if flip_v else 0.0
	draw_set_transform(Vector2(x + ox, y + oy), 0.0, Vector2(sx, sy))
	draw_texture_rect(tex, Rect2(Vector2.ZERO, Vector2(ts, ts)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Zeichnet Textur um 90 Grad im Uhrzeigersinn gedreht (pivot = Tile-Mitte).
func _draw_rotated90(tex: Texture2D, col: int, row: int) -> void:
	var ts := TILE_SIZE
	var cx := col * ts + ts * 0.5
	var cy := row * ts + ts * 0.5
	draw_set_transform(Vector2(cx, cy), PI * 0.5, Vector2.ONE)
	draw_texture_rect(tex, Rect2(Vector2(-ts * 0.5, -ts * 0.5), Vector2(ts, ts)), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tile_rect(col: int, row: int) -> Rect2:
	return Rect2(Vector2(col * TILE_SIZE, row * TILE_SIZE), Vector2(TILE_SIZE, TILE_SIZE))


func _hash2(a: int, b: int) -> int:
	var h: int = a ^ (b << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)


## PatSys — Prozedurales Mustergitter.
##
## Legt einen zentralen Anker (Rahmen + Raute) und ein
## hash-basiertes Raster von Dekorationsmustern um den Ursprung.
##
## Gitter-Layout (PATSYS_GRID = 12 Tiles = 768 px):
##
##   ┌──────────────────────────────────┐
##   │  Aeusseres Raster (±5x±3 Bloecke)│
##   │  ┌──────────────────────────┐    │
##   │  │  Zentralrahmen 20x12     │    │
##   │  │  ┌────────────────┐      │    │
##   │  │  │  Raute 6x6     │      │    │
##   │  │  └────────────────┘      │    │
##   │  └──────────────────────────┘    │
##   └──────────────────────────────────┘
##
## Hash-Verteilung pro Makroblock (seed != 0 verschiebt das Muster):
##   0-1 (20%): kleiner Rahmen 4x4
##   2-3 (20%): Diagonale NW→SE
##   4-5 (20%): Diagonale NE→SW
##   6   (10%): Zickzack horizontal
##   7   (10%): Zickzack vertikal
##   8   (10%): Raute 4x4
##   9   (10%): leer
const PATSYS_GRID: int = 12

func generate_patsys(pat_seed: int = 0) -> void:
	clear_patterns()

	# Zentraler Anker
	add_pattern(PatternMode.FRAME,   Vector2i(-10, -6), Vector2i(20, 12))
	add_pattern(PatternMode.DIAMOND, Vector2i(-3,  -3), Vector2i(6,  6))

	# Prozedurales Dekorations-Raster
	for bc in range(-5, 6):
		for br in range(-3, 4):
			if absi(bc) <= 1 and absi(br) <= 1:
				continue  # Zentrum — durch Anker abgedeckt
			var hv: int = _hash2(bc * 31 + pat_seed * 7 + 3, br * 19 + pat_seed * 13 + 11) % 10
			var ox := bc * PATSYS_GRID
			var oy := br * PATSYS_GRID
			match hv:
				0, 1: add_pattern(PatternMode.FRAME,          Vector2i(ox,     oy),     Vector2i(4, 4))
				2, 3: add_pattern(PatternMode.DIAGONAL_NW_SE, Vector2i(ox,     oy),     Vector2i(4, 4))
				4, 5: add_pattern(PatternMode.DIAGONAL_NE_SW, Vector2i(ox + 3, oy),     Vector2i(4, 4))
				6:    add_pattern(PatternMode.ZIGZAG_H,       Vector2i(ox,     oy + 2), Vector2i(6, 1))
				7:    add_pattern(PatternMode.ZIGZAG_V,       Vector2i(ox + 2, oy),     Vector2i(1, 6))
				8:    add_pattern(PatternMode.DIAMOND,        Vector2i(ox - 2, oy - 2), Vector2i(4, 4))
				9:    pass  # leer

## ─── Prop-System (node-basiert, mit StaticBody2D-Hitboxen) ───
## Props als StaticBody2D-Kinder — Kollision für Spieler und Gegner.
## Chunk-managed: spawn/despawn per Kamera-Abstand.
## Dichte: PROP_CELL_TILES=3 (192px), PROP_FILL_DENOM=2 (~50%) → ~2.5x dichter als vorher.
## Zufall: PROP_JITTER ±px per Zelle bricht die Gitterlinien.

func _update_prop_colliders() -> void:
	if not _TEX_PROPS_A or not _TEX_PROPS_B:
		return
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	var cam_pos := cam.global_position
	if cam_pos.distance_to(_last_prop_cam_pos) < TILE_SIZE * 0.5:
		return
	_last_prop_cam_pos = cam_pos
	var cell_px := float(PROP_CELL_TILES) * TILE_SIZE

	var cell_w_a := _TEX_PROPS_A.get_width()  / float(SHEET_COLS)
	var cell_h_a := _TEX_PROPS_A.get_height() / float(SHEET_ROWS)
	var cell_w_b := _TEX_PROPS_B.get_width()  / float(SHEET_COLS)
	var cell_h_b := _TEX_PROPS_B.get_height() / float(SHEET_ROWS)

	var pc0 := floori((cam_pos.x - PROP_SPAWN_MARGIN) / cell_px)
	var pc1 := ceili ((cam_pos.x + PROP_SPAWN_MARGIN) / cell_px)
	var pr0 := floori((cam_pos.y - PROP_SPAWN_MARGIN) / cell_px)
	var pr1 := ceili ((cam_pos.y + PROP_SPAWN_MARGIN) / cell_px)

	for pc in range(pc0, pc1 + 1):
		for pr in range(pr0, pr1 + 1):
			_ensure_prop(pc, pr, cell_px, cell_w_a, cell_h_a, cell_w_b, cell_h_b)

	## Despawn weit entfernte Nodes
	var to_free: Array[Vector2i] = []
	for key: Vector2i in _spawned_props:
		var node: Variant = _spawned_props[key]
		if not is_instance_valid(node):
			to_free.append(key)
			continue
		if (node as Node2D).global_position.distance_to(cam_pos) > PROP_DESPAWN_MARGIN:
			to_free.append(key)
	for key in to_free:
		var old_n: Variant = _spawned_props.get(key)
		if is_instance_valid(old_n):
			(old_n as Node).queue_free()
		_spawned_props.erase(key)

	## Leere-Zellen-Marker ausserhalb DESPAWN_MARGIN entfernen (Vector2i — 0 String-Split)
	var empty_to_clear: Array[Vector2i] = []
	for key: Vector2i in _empty_prop_cells:
		var px := float(key.x) * cell_px
		var py := float(key.y) * cell_px
		if Vector2(px, py).distance_to(cam_pos) > PROP_DESPAWN_MARGIN:
			empty_to_clear.append(key)
	for key in empty_to_clear:
		_empty_prop_cells.erase(key)


func _ensure_prop(
	pc: int, pr: int, _cell_px: float,
	cell_w_a: float, cell_h_a: float,
	cell_w_b: float, cell_h_b: float
) -> void:
	var key := Vector2i(pc, pr)
	if _spawned_props.has(key) or _empty_prop_cells.has(key):
		return
	var h := _hash_prop(pc, pr)
	if h % PROP_FILL_DENOM != 0:
		_empty_prop_cells[key] = true
		return

	## Prop auswählen
	var prop_idx: int  = (h >> 4) % 18
	var use_b: bool    = prop_idx >= 9
	var local_idx: int = prop_idx % 9
	var p_col: int     = local_idx % SHEET_COLS
	@warning_ignore("integer_division")
	var p_row: int     = local_idx / SHEET_COLS
	var flip: bool     = (h >> 2) & 1 == 1

	## Hash-Jitter für organischere Verteilung
	var hj_x := _hash_prop(pc * 3 + 1, pr * 7 + 5)
	var hj_y := _hash_prop(pc * 11 + 3, pr * 13 + 2)
	var jx := (float(hj_x % 1000) / 1000.0 - 0.5) * 2.0 * PROP_JITTER
	var jy := (float(hj_y % 1000) / 1000.0 - 0.5) * 2.0 * PROP_JITTER

	var wx := (float(pc) * float(PROP_CELL_TILES) + float(PROP_CELL_TILES) * 0.5) * TILE_SIZE + jx
	var wy := (float(pr) * float(PROP_CELL_TILES) + float(PROP_CELL_TILES) * 0.5) * TILE_SIZE + jy

	var tex: Texture2D
	var cw: float
	var ch: float
	if use_b:
		tex = _TEX_PROPS_B
		cw  = cell_w_b
		ch  = cell_h_b
	else:
		tex = _TEX_PROPS_A
		cw  = cell_w_a
		ch  = cell_h_a

	## Sort-Line Y (Welt-Koordinate): 1/3 von oben vom Sprite
	var rendered_h := ch * PROP_SCALE
	var sort_line_y := wy - rendered_h * (0.5 - SORT_LINE_FRACTION)
	var z_sort: int = clampi(int(sort_line_y * Z_SORT_SCALE), -4095, 4096)

	## Destructible props: props_a [2,1] = Kristall-Cluster, props_b [2,1] = Gold-Hand-Trophäe
	if p_col == 2 and p_row == 1:
		var atlas := AtlasTexture.new()
		atlas.atlas = tex
		atlas.region = Rect2(p_col * cw, p_row * ch, cw, ch)
		var drop := DestructibleDecoration.DropType.XP_GEM if not use_b else DestructibleDecoration.DropType.HEALTH
		var deco := DestructibleDecoration.new()
		var _key := key
		deco.setup(atlas, PROP_SCALE, drop, func():
			if is_instance_valid(self):
				_spawned_props.erase(_key)
				_empty_prop_cells[_key] = true
		)
		if flip:
			var spr_node := deco.get_child(0) as Sprite2D
			if spr_node:
				spr_node.scale.x *= -1.0
		add_child(deco)
		deco.global_position = Vector2(wx, wy)
		deco.z_as_relative = false
		deco.z_index = z_sort
		_spawned_props[key] = deco
		return

	var body := StaticBody2D.new()
	body.collision_layer = PROP_COL_LAYER
	body.collision_mask  = PROP_COL_MASK
	## Gruppe "decoration": Bosse laufen hier durch (kein Einklemmen), Spieler/Gegner
	## bleiben geblockt. Konsistent mit den zerstoerbaren CEO-Props (DestructibleDecoration).
	body.add_to_group("decoration")
	body.global_position = Vector2(wx, wy)

	var col_shape := CollisionShape2D.new()
	var rect_shape := RectangleShape2D.new()
	rect_shape.size = Vector2(PROP_COL_W, PROP_COL_H)
	col_shape.shape = rect_shape
	body.add_child(col_shape)

	var spr := Sprite2D.new()
	spr.texture        = tex
	spr.region_enabled = true
	spr.region_rect    = Rect2(p_col * cw, p_row * ch, cw, ch)
	spr.scale          = Vector2(PROP_SCALE, PROP_SCALE) * (Vector2(-1.0, 1.0) if flip else Vector2.ONE)
	body.add_child(spr)

	body.z_as_relative = false
	body.z_index = z_sort

	add_child(body)
	_spawned_props[key] = body


func _exit_tree() -> void:
	for key in _spawned_props:
		var node: Variant = _spawned_props[key]
		if is_instance_valid(node):
			(node as Node).queue_free()
	_spawned_props.clear()
	_empty_prop_cells.clear()


## Deterministischer Hash fuer Prop-Zelle (pc, pr).
func _hash_prop(pc: int, pr: int) -> int:
	var h: int = pc ^ (pr << 16) ^ 0xB7E15163
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)

class_name GymFloor
extends InfiniteArenaFloor
## Boden fuer Biom 08 — Das Firmenfitnessstudio.
## Prozedurale Tile-Verteilung mit organischen Blob-Clustern.
##
## tile_gym_01_* — Common  (~85%): dominanter Bodenbelag
## tile_gym_02_* — Uncommon (~12%): mittelgroße organische Cluster
## tile_gym_03_* — Rare     (~3%): seltene kleine organische Cluster
##
## Cluster-System: Elliptische Blobs mit zufälliger Rotation (22.5°-Schritte).
## Kein Zell-Patch-Raster → keine achsen-ausgerichteten Rechtecke oder Quadrate.

## LOAD-403: Tile-Texturen preloaden statt zur Setup-Zeit per load() — feste Pfade (Literale),
## also bei Script-Compile geladen statt beim Raumstart (vermeidet HDD-Hitch beim Gym-Floor-Setup).
const _TIER1_TEX: Array[Texture2D] = [
	preload("res://assets/biomes/08_gym/tiles/tile_gym_01_01.png"),
	preload("res://assets/biomes/08_gym/tiles/tile_gym_01_02.png"),
	preload("res://assets/biomes/08_gym/tiles/tile_gym_01_03.png"),
]
const _TIER2_TEX: Array[Texture2D] = [
	preload("res://assets/biomes/08_gym/tiles/tile_gym_02_01.png"),
	preload("res://assets/biomes/08_gym/tiles/tile_gym_02_02.png"),
	preload("res://assets/biomes/08_gym/tiles/tile_gym_02_03.png"),
	preload("res://assets/biomes/08_gym/tiles/tile_gym_02_04.png"),
]
const _TIER3_TEX: Array[Texture2D] = [
	preload("res://assets/biomes/08_gym/tiles/tile_gym_03_01.png"),
]

var _tier1: Array[Texture2D] = []
var _tier2: Array[Texture2D] = []
var _tier3: Array[Texture2D] = []

## Uncommon-Blobs: 5×5-Tile-Zellen, 55% der Zellen haben einen Blob-Kern.
## → ~20% aller Tiles landen in Uncommon-Blobs.
const _U_CELL: int = 5
const _U_CHANCE: int = 55
## Rare-Blobs: 6×6-Tile-Zellen, 40% der Zellen haben einen Blob-Kern.
## → ~10% aller Tiles landen in Rare-Blobs.
const _R_CELL: int = 6
const _R_CHANCE: int = 40


func _get_tile_config() -> Dictionary:
	return {"main": [], "edge": [], "rare": []}


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	_tile_size = 61.6
	super.setup(floor_top_y, floor_bottom_y)


func _load_textures() -> void:
	## LOAD-403: preloadete Const-Texturen kopieren — kein Disk-load() zur Setup-Zeit.
	_tier1 = _TIER1_TEX.duplicate()
	_tier2 = _TIER2_TEX.duplicate()
	_tier3 = _TIER3_TEX.duplicate()


func _compute_tile(col: int, row: int) -> Texture2D:
	# Rare hat Priorität über Uncommon, Uncommon über Common
	if not _tier3.is_empty() and _in_blob(col, row, _R_CELL, _R_CHANCE, 557, 643):
		return _tier3[_hash2(col + 7, row + 11) % _tier3.size()]
	if not _tier2.is_empty() and _in_blob(col, row, _U_CELL, _U_CHANCE, 139, 241):
		return _tier2[_hash2(col + 3, row + 17) % _tier2.size()]
	if _tier1.is_empty():
		return null
	return _tier1[_hash2(col + 19, row + 5) % _tier1.size()]


## Prüft ob (col, row) in einem organischen Blob liegt.
##
## Jede Zelle (cell_size × cell_size Tiles) hat mit [chance]% einen Blob-Kern.
## Der Kern liegt an einem deterministisch hash-versetzten Punkt innerhalb der Zelle.
## Die Form ist eine rotierte Ellipse (Rotation in 22.5°-Schritten, zufällig pro Kern)
## → keine achsen-ausgerichteten Rechtecke oder Quadrate.
## Nachbar-Tiles teilen denselben Kern → natürliche Gruppen ("öfter daneben").
func _in_blob(col: int, row: int, cell_size: int, chance: int, sc: int, sr: int) -> bool:
	var bc0: int = _floor_div(col, cell_size)
	var br0: int = _floor_div(row, cell_size)
	for dc: int in range(-1, 2):
		for dr: int in range(-1, 2):
			var bc: int = bc0 + dc
			var br: int = br0 + dr
			# Hat diese Zelle einen Blob-Kern?
			if _hash2(bc * sc + 431, br * sr + 619) % 100 >= chance:
				continue
			# Kern-Position: deterministischer Versatz innerhalb der Zelle
			var ch: int = _hash2(bc * 719 + 293, br * 881 + 347)
			var cx: float = float(bc * cell_size) + float(ch % cell_size) + 0.5
			var cy: float = float(br * cell_size) + float((ch >> 4) % cell_size) + 0.5
			# Effektiver Radius: 40–100% des Zellen-Maximalradius, variiert pro Kern
			var rh: int = _hash2(bc + 137, br + 251)
			var max_r: float = float(cell_size) * 0.45
			var eff_r: float = max_r * (0.40 + float(rh % 13) * 0.046)
			# Rotation: 0..7 × 22.5° → verhindert Achsen-Ausrichtung
			var theta: float = float(_hash2(bc + 503, br + 607) % 8) * PI / 8.0
			var dx: float = float(col) + 0.5 - cx
			var dy: float = float(row) + 0.5 - cy
			var cos_t: float = cos(theta)
			var sin_t: float = sin(theta)
			var rx: float = dx * cos_t + dy * sin_t
			var ry: float = -dx * sin_t + dy * cos_t
			# Elliptische Streckung: 1.0–1.8 entlang einer Achse, variiert pro Kern
			var stretch: float = 1.0 + float(_hash2(bc * 3 + 73, br * 7 + 89) % 9) * 0.1
			if sqrt(rx * rx + ry * ry / (stretch * stretch)) <= eff_r:
				return true
	return false


## Integer-Floor-Division (GDScript `/` rundet bei negativen Zahlen Richtung 0).
func _floor_div(a: int, b: int) -> int:
	if a >= 0:
		@warning_ignore("integer_division")
		return a / b
	@warning_ignore("integer_division")
	return -((-a + b - 1) / b)


## 32-Bit-Hash ohne Modulo — für Gruppen/Tier-Auswahl besser als _tile_bucket.
func _hash2(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)

class_name FleshTekLabFloor
extends InfiniteArenaFloor
## Boden fuer Biom 05 — FleshTek Labor.
## Prozedurale Tile-Verteilung mit organischen Blob-Clustern.
## Uncommon und Rare bewusst sparsam gehalten — das Labor dominiert sauber.
##
## tile_lab_01_* — Common  (~90%): dominanter Laborboden
## tile_lab_02_* — Uncommon (~7%): vereinzelte Cluster
## tile_lab_03_* — Rare     (~3%): seltene kleine Blobs

const _BASE := "res://assets/biomes/05_fleshtek_lab/tiles/"

const _TIER1_PATHS: Array[String] = [
	_BASE + "tile_lab_01_01.png",
	_BASE + "tile_lab_01_03.png",
]
const _TIER2_PATHS: Array[String] = [
	_BASE + "tile_lab_02_01.png",
	_BASE + "tile_lab_02_02.png",
	_BASE + "tile_lab_02_03.png",
	_BASE + "tile_lab_02_04.png",
]
const _TIER3_PATHS: Array[String] = [
	_BASE + "tile_lab_03_01.png",
	_BASE + "tile_lab_03_02.png",
	_BASE + "tile_lab_03_03.png",
]

var _tier1: Array[Texture2D] = []
var _tier2: Array[Texture2D] = []
var _tier3: Array[Texture2D] = []

## Größere Zellen + niedrigere Chance → weniger Blob-Zentren → sparsame Verteilung.
const _U_CELL: int = 7
const _U_CHANCE: int = 18
const _R_CELL: int = 9
const _R_CHANCE: int = 15


func _get_tile_config() -> Dictionary:
	return {"main": [], "edge": [], "rare": []}


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	_tile_size = 61.6
	super.setup(floor_top_y, floor_bottom_y)


## Legacy-Kompatibilität — fleshtek_arena_main.gd ruft set_corruption() auf.
func set_corruption(_t: float) -> void:
	pass


func _load_textures() -> void:
	_load_paths(_TIER1_PATHS, _tier1)
	_load_paths(_TIER2_PATHS, _tier2)
	_load_paths(_TIER3_PATHS, _tier3)


func _load_paths(paths: Array, target: Array[Texture2D]) -> void:
	for path: String in paths:
		var t: Texture2D = load(path)
		if t:
			target.append(t)


func _compute_tile(col: int, row: int) -> Texture2D:
	if not _tier3.is_empty() and _in_blob(col, row, _R_CELL, _R_CHANCE, 557, 643):
		return _tier3[_hash2(col + 7, row + 11) % _tier3.size()]
	if not _tier2.is_empty() and _in_blob(col, row, _U_CELL, _U_CHANCE, 139, 241):
		return _tier2[_hash2(col + 3, row + 17) % _tier2.size()]
	if _tier1.is_empty():
		return null
	return _tier1[_hash2(col + 19, row + 5) % _tier1.size()]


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

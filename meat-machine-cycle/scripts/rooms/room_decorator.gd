## Room Decorator: Procedurale Platzierung von Deko-Assets über dem Boden.
## Büro-Biom: Schreibtische in strukturierten Reihen (3/5/9 nebeneinander, 2 leere Reihen darunter,
##   gleiche Anzahl nochmal, bis zu 5x wiederholt). Snack+Wasser immer als Paar.
## Abhängigkeit: room_floor.gd für tile_size; als separater Node2D in Room-Szene.
extends Node2D

@export var room_size: Vector2 = Vector2(640, 400)
@export var tile_size: float = 32.0
@export var decoration_density: float = 0.45  ## ~45% der Tiles haben Deko
@export var special_count: int = 4            ## Anzahl Snack+Wasser-Paare pro Raum

@export_group("Special Assets")
@export var water_dispenser_files: PackedStringArray = [
	"unsliced1_rotated_v2_asset_02",
	"unsliced1_rotated_v2_asset_03",
	"unsliced1_v2_asset_02",
	"unsliced1_v2_asset_03",
]
@export var snack_machine_files: PackedStringArray = [
	"unsliced1_v2_asset_09",
	"unsliced1_rotated_v2_asset_05",
]
@export var desk_files: PackedStringArray = ["desk", "computer_desk"]

var _regular_assets: Array[Texture2D] = []
var _water_assets: Array[Texture2D] = []
var _snack_assets: Array[Texture2D] = []
var _desk_assets: Array[Texture2D] = []

var decoration_positions: Array[Vector2] = []
var _decoration_tex_indices: Array[int] = []
var _desk_positions: Array[Vector2] = []
var _desk_tex_indices: Array[int] = []
var _special_nodes: Array[DestructibleDecoration] = []
var _deco_seed: int = 0

const DECO_SCALE: float = 0.5
const DESK_SCALE: float = DECO_SCALE * 1.15   ## 15% größer als normale Dekorationen

## Desk-Reihen-Layout — gerade Zahlen: 2, 4, 6 nebeneinander
const DESK_ROW_COUNTS = [2, 4, 6]
const DESK_EMPTY_ROWS: int = 2
const DESK_MAX_SETS: int = 4
## Desk-Varianten: werden über @export var _desk_assets direkt im Inspector zugewiesen.
## Asset-Pfad: biomes/01_office/decorations/desk_variants/
const _DESK_VARIANT_PREFIXES = ["clean_", "rotted_", "rusted_"]


func _ready() -> void:
	_load_decoration_assets()
	_deco_seed = hash(get_path()) ^ int(Time.get_ticks_msec())
	generate_decorations()


func _load_decoration_assets() -> void:
	# Assets werden per @export im Inspector zugewiesen.
	# old_archived/ ist via .gdignore aus dem Godot-Import ausgeschlossen.
	# Migration: Deko-Texturen nach biomes/01_office/decorations/ verschieben
	# und die @export-Arrays im Inspector neu befüllen.
	push_warning("RoomDecorator: Keine Assets zugewiesen — Dekorationen deaktiviert.")
	print("RoomDecorator: %d regular, %d desk, %d water, %d snack assets" % [
		_regular_assets.size(), _desk_assets.size(), _water_assets.size(), _snack_assets.size()
	])


func generate_decorations() -> void:
	decoration_positions.clear()
	_decoration_tex_indices.clear()
	_desk_positions.clear()
	_desk_tex_indices.clear()
	for node in _special_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_special_nodes.clear()

	var rng := RandomNumberGenerator.new()
	rng.seed = _deco_seed

	if not _desk_assets.is_empty():
		_generate_desk_rows(rng)

	if not _regular_assets.is_empty():
		var cols := int(room_size.x / tile_size)
		var rows := int(room_size.y / tile_size)
		for col in range(cols):
			for row in range(rows):
				if rng.randf() < decoration_density:
					decoration_positions.append(Vector2(
						col * tile_size + rng.randf() * tile_size,
						row * tile_size + rng.randf() * tile_size
					))
					_decoration_tex_indices.append(rng.randi() % _regular_assets.size())

	_spawn_special_decorations()
	queue_redraw()


## Schreibtische in strukturierten Bändern platzieren.
## Jedes Set: N Tische nebeneinander, DESK_EMPTY_ROWS leer, nochmal N Tische.
## Bis zu DESK_MAX_SETS Sets, von oben nach unten durch den Raum.
func _generate_desk_rows(rng: RandomNumberGenerator) -> void:
	var cols := int(room_size.x / tile_size)
	var rows := int(room_size.y / tile_size)
	var y_row := 1  ## erste Reihe frei lassen
	var sets_placed := 0

	while sets_placed < DESK_MAX_SETS and y_row + 1 < rows - 1:
		var n: int = DESK_ROW_COUNTS[rng.randi() % DESK_ROW_COUNTS.size()]
		n = mini(n, cols)

		var max_start := cols - n
		var start_col: int = rng.randi() % (max_start + 1) if max_start > 0 else 0

		## Erste Desk-Reihe
		_place_desk_row(start_col, n, y_row, rng)

		## Zweite Desk-Reihe (DESK_EMPTY_ROWS darunter)
		var y2 := y_row + 1 + DESK_EMPTY_ROWS
		if y2 < rows - 1:
			_place_desk_row(start_col, n, y2, rng)
			y_row = y2 + 2   ## Abstand zum nächsten Set
		else:
			break

		sets_placed += 1


func _place_desk_row(start_col: int, count: int, row: int, rng: RandomNumberGenerator) -> void:
	for c in range(count):
		_desk_positions.append(Vector2(
			(start_col + c) * tile_size + tile_size * 0.5,
			row * tile_size + tile_size * 0.5
		))
		_desk_tex_indices.append(rng.randi() % _desk_assets.size())


## Snack-Automaten immer neben Wasser-Spendern spawnen (als Paare).
## Häufigkeit reduziert: nur special_count Paare (default 2).
func _spawn_special_decorations() -> void:
	if _water_assets.is_empty() or _snack_assets.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = _deco_seed ^ 0x51A71
	var margin := tile_size * 2.0
	var pair_gap := tile_size * 1.3   ## horizontaler Abstand zwischen Wasser und Snack

	for i in range(special_count):
		var water_tex := _water_assets[rng.randi() % _water_assets.size()]
		var snack_tex := _snack_assets[rng.randi() % _snack_assets.size()]

		var center_x := rng.randf_range(margin + pair_gap, room_size.x - margin - pair_gap)
		var center_y := rng.randf_range(margin, room_size.y - margin)

		var water_deco := DestructibleDecoration.new()
		add_child(water_deco)
		water_deco.position = Vector2(center_x - pair_gap * 0.5, center_y)
		water_deco.setup(
			water_tex, DECO_SCALE, DestructibleDecoration.DropType.HEALTH,
			func(): if is_instance_valid(self): _special_nodes.erase(water_deco)
		)
		_special_nodes.append(water_deco)

		var snack_deco := DestructibleDecoration.new()
		add_child(snack_deco)
		snack_deco.position = Vector2(center_x + pair_gap * 0.5, center_y)
		snack_deco.setup(
			snack_tex, DECO_SCALE, DestructibleDecoration.DropType.XP_GEM,
			func(): if is_instance_valid(self): _special_nodes.erase(snack_deco)
		)
		_special_nodes.append(snack_deco)


func _draw() -> void:
	## Reguläre Dekorationen
	if not _regular_assets.is_empty():
		for i in decoration_positions.size():
			var pos: Vector2 = decoration_positions[i]
			var texture := _regular_assets[_decoration_tex_indices[i]]
			_draw_asset(pos, texture, DECO_SCALE)

	## Schreibtische (25% größer)
	if not _desk_assets.is_empty():
		for i in _desk_positions.size():
			var pos: Vector2 = _desk_positions[i]
			var texture := _desk_assets[_desk_tex_indices[i]]
			_draw_asset(pos, texture, DESK_SCALE)


func _draw_asset(pos: Vector2, texture: Texture2D, scale: float) -> void:
	var tex_size := Vector2(texture.get_width(), texture.get_height()) * scale
	var shadow_cx := Vector2(pos.x, pos.y - tex_size.y * 0.05)
	draw_texture_rect(texture, Rect2(shadow_cx - Vector2(tex_size.x * 1.75, tex_size.y * 1.34) * 0.5, Vector2(tex_size.x * 1.75, tex_size.y * 1.34)), false, Color(0.0, 0.0, 0.0, 0.08))
	draw_texture_rect(texture, Rect2(shadow_cx - Vector2(tex_size.x * 1.55, tex_size.y * 1.22) * 0.5, Vector2(tex_size.x * 1.55, tex_size.y * 1.22)), false, Color(0.0, 0.0, 0.0, 0.15))
	draw_texture_rect(texture, Rect2(shadow_cx - Vector2(tex_size.x * 1.35, tex_size.y * 1.1) * 0.5, Vector2(tex_size.x * 1.35, tex_size.y * 1.1)), false, Color(0.0, 0.0, 0.0, 0.27))
	draw_texture_rect(texture, Rect2(pos - tex_size * 0.5, tex_size), false)


func clear_decorations() -> void:
	decoration_positions.clear()
	_desk_positions.clear()
	_desk_tex_indices.clear()
	for node in _special_nodes:
		if is_instance_valid(node):
			node.queue_free()
	_special_nodes.clear()
	queue_redraw()


func regenerate_decorations() -> void:
	generate_decorations()

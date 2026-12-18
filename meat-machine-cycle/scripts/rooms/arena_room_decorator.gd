## Arena Room Decorator: Infinite decoration spawning für Arena-Mode
## Angepasste Version von room_decorator.gd für infinite scrolling environments.
## Snack-Automaten werden immer neben Wasser-Spendern platziert (als Paar).
## Wasserspender-Häufigkeit reduziert (jeder Spender hat exakt einen Snack-Partner).
extends Node2D
class_name ArenaRoomDecorator

const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

const SLOTS_PER_TILE: int = 1
const SORT_LINE_FRACTION: float = 0.33  ## Sort-Line bei 1/3 von oben (Y-Sort + Kollision)
const Z_SORT_SCALE: float = 0.25       ## Y→z_index Skalierung (4px Auflösung, ±16k Range)

## Per-Instanz überschreibbar: z.B. 0.75 für hohe isometrische Objekte (Serverracks)
var sort_line_fraction: float = SORT_LINE_FRACTION

## Desk-Cluster-Konfiguration — alle Parameter per Instanz konfigurierbar (Büro vs. CEO etc.)
@export var desk_cluster_grid_size: float = 800.0  ## Cluster-Zone-Raster in Welt-Pixeln
@export var desk_row_gap: float = 85.0             ## Abstand zwischen Desk-Reihen in px
@export var desk_cluster_density: int = 1          ## 1 von N Zonen bekommt einen Cluster
@export var desk_spacing: float = 110.0        ## Abstand Schreibtisch zu Schreibtisch (px)
@export var desk_scale_mult: float = 1.8       ## Skalierungs-Multiplikator für Schreibtische
## Isometrische Diagonale: pro Spalte wird der Schreibtisch um diesen Y-Wert nach unten verschoben.
## 0 = alle in einer Reihe (hintereinander), > 0 = diagonale Anordnung (nebeneinander).
## Faustregel: desk_spacing * 0.5 für klassisches 2:1-Isometrie-Verhältnis.
@export var desk_iso_y_step: float = 0.0
@export var desk_col_range: Vector2i = Vector2i(3, 10)  ## Spalten pro Cluster: min-max
@export var desk_row_range: Vector2i = Vector2i(2, 8)   ## Reihen pro Cluster: min-max
## Desk-Asset-Pfade für den Cluster-Generator — per Instanz konfigurierbar.
## Leer = keine Schreibtisch-Cluster (Standard für alle Nicht-Büro-Biome).
@export var desk_asset_paths: Array[String] = []
## Explizite Decoration-Pfade — werden immer geladen (export-safe, kein DirAccess).
## Wenn gesetzt, wird asset_folder nicht gescannt (DirAccess-listing funktioniert nicht zuverlässig in Godot-4-Release-Builds).
@export var asset_paths: Array[String] = []
## Explizite Pfade für zerstörbare Specials (Wasser/Snack) — export-safe Alternative zu destructibles_folder.
@export var destructible_paths: Array[String] = []
## Absolute Welt-Größe (längste Achse in px) pro Asset-Basename. Überschreibt target_world_size für dieses Item.
var world_size_overrides: Dictionary = {}
## Spawn-Gewicht pro Asset-Basename (int ≥ 1). Höheres Gewicht = öfter im Zufalls-Pool. Standard = 1.
var spawn_weight_overrides: Dictionary = {}
## Sort-Line-Fraction pro Asset-Basename (0.0–1.0). Überschreibt sort_line_fraction für dieses Item.
var sort_line_overrides: Dictionary = {}
## Rotation der Collision-Shape in Grad pro Asset-Basename. Nur für Priority-Assets.
var sort_rotation_overrides: Dictionary = {}

## Prioritäts-Assets: werden VOR allen anderen Decos gespawnt und blockieren zuerst den Occupancy-Grid.
## Jede Grid-Zone bekommt deterministisch maximal ein Prioritäts-Asset.
## Slot-Keys liegen bei x/y + 1_000_000 — kein Konflikt mit Tile- oder Desk-Keys.
var priority_asset_paths: Array[String] = []
var priority_grid_size: float = 650.0   ## Raster-Breite in Welt-px (≈ Abstand zwischen Prioritäts-Spawns)
var priority_density: int = 1           ## 1 von N Zonen bekommt ein Asset (1 = jede Zone)
var _priority_assets: Array[Texture2D] = []

@export var asset_folder: String = "res://assets/biomes/01_office/tiles/slices/"
## Wenn gesetzt, wird nur PNG geladen deren basename mit einem dieser Prefixe beginnt.
## Verhindert dass Tile-Atlanten oder Enemy-Sheets im selben Ordner als Decorations geladen werden.
@export var file_prefix_filter: PackedStringArray = []
@export var decoration_density: float = 1.0
@export var target_world_size: float = 50.0
@export var spawn_radius: float = 1200.0
@export var tile_size: float = 256.0
## Vertikale Spawn-Begrenzung in Welt-Y. Standard = unbegrenzt.
## Biome mit Korridor-Waenden (z.B. Server-Raum) setzen diese, damit
## Decorations nicht auf oder hinter den Waenden gespawnt werden.
@export var spawn_y_min: float = -INF
@export var spawn_y_max: float = INF
## Y-Bänder die von Decoration-Spawns ausgeschlossen sind (z.B. Tischreihen).
## Jeder Eintrag ist Vector2(y_min, y_max) in Welt-Koordinaten.
var excluded_y_bands: Array[Vector2] = []

@export_group("Performance")
@export var max_decorations: int = 500
@export var update_interval: float = 0.5
@export var cleanup_distance: float = 1800.0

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
## Asset-Basenames die als "grosses Objekt" markiert sind (z.B. Tische).
## Spawnen normal als Decoration, aber mit large_object_scale_mult skaliert.
@export var large_object_files: PackedStringArray = []
@export var large_object_scale_mult: float = 1.25

## Optionaler zweiter Ordner für zerstörbare Sonder-Assets (Snack/Wasser).
## Dateien darin werden anhand von water_dispenser_files / snack_machine_files
## als Specials geladen — ohne zum regulären Dekorations-Pool zu gehören.
@export var destructibles_folder: String = ""

## Wenn true: Snack-Automat droppt HEAL, Wasserspender droppt XP_GEM.
## Standard (false): Wasserspender → HEAL, Snack → XP_GEM.
@export var swap_special_drops: bool = false

## Alle geladenen Assets (regular + special gemischt für natürliche Verteilung)
var _all_assets: Array[Texture2D] = []
## Texture2D → scale_mult für grosse Objekte (1.0 default)
var _large_scale_for_tex: Dictionary = {}
## Texture2D → absolute Welt-Größe (längste Achse in px). Befüllt aus world_size_overrides.
var _world_size_for_tex: Dictionary = {}
## Texture2D → sort_line_fraction. Befüllt aus sort_line_overrides.
var _sort_line_for_tex: Dictionary = {}
## Texture2D → Collision-Rotation in Radiant. Befüllt aus sort_rotation_overrides.
var _sort_rotation_for_tex: Dictionary = {}
## Texture2D → DropType für Schnell-Lookup
var _special_type: Dictionary = {}
## Wasser-Textures für Pairing
var _water_textures: Array[Texture2D] = []
## Snack-Textures für Pairing
var _snack_textures: Array[Texture2D] = []
## Slot-Keys die als "Wasser-Anchor" für ein Paar dienen (Snack wird daneben gespawnt)
var _pending_snack_pairs: Dictionary = {}   ## anchor_key → true (verhindert Doppel-Spawn)
var _desk_assets: Array[Texture2D] = []

## Schluessel: Vector2i(tile_pos.x * SLOTS_PER_TILE + sub_slot, tile_pos.y)
var active_decorations: Dictionary = {}
## Zerstörbare Sonder-Dekorationen (Wasserspender, Snackautomaten)
var _special_decorations: Dictionary = {}

## Spatial Occupancy Grid — verhindert dass Decorations/Desk-Cluster/Specials ineinander spawnen.
## Regular Slots, Desk-Cluster-Slots und Special-Pair-Slots nutzen getrennte Key-Schemata
## im active_decorations-Dict, kollidieren aber im Welt-Raum. Occupancy-Cells sind der
## gemeinsame Raum-Konflikt-Check.
const OCCUPANCY_CELL_SIZE: float = 48.0
var _occupied_cells: Dictionary = {}          ## Vector2i(cell) → Variant(slot_key owner)
var _cells_by_owner: Dictionary = {}          ## Variant(slot_key) → Array[Vector2i]

var _player: Node2D
var _last_player_pos: Vector2 = Vector2.ZERO
var _update_timer: float = 0.0
var _decoration_sprite_pool: Array[StaticBody2D] = []
## Pre-allocated remove-buffers for _cleanup_distant_decorations — avoids per-frame allocs (PERF-07)
var _cleanup_slots_cache: Array[Vector2i] = []
var _cleanup_specials_cache: Array[Vector2i] = []
var _shadow_mat: ShaderMaterial = null


func _in_excluded_band(world_y: float) -> bool:
	for band in excluded_y_bands:
		if world_y >= band.x and world_y <= band.y:
			return true
	return false


## Versucht alle Cells für (center, half_w/h) zu reklamieren. Returns true nur wenn ALLE frei
## waren und jetzt owner gehören; false wenn mindestens eine Cell bereits belegt ist.
## Inlined cell-range berechnung — kein temporäres Array für abgelehnte Kandidaten (P-11).
func _try_claim_cells(owner_key: Variant, center: Vector2, half_w: float, half_h: float) -> bool:
	var cs := OCCUPANCY_CELL_SIZE
	var min_x := int(floorf((center.x - half_w) / cs))
	var max_x := int(floorf((center.x + half_w) / cs))
	var min_y := int(floorf((center.y - half_h) / cs))
	var max_y := int(floorf((center.y + half_h) / cs))
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			if _occupied_cells.has(Vector2i(cx, cy)):
				return false
	var cells: Array = []
	for cx in range(min_x, max_x + 1):
		for cy in range(min_y, max_y + 1):
			var c := Vector2i(cx, cy)
			_occupied_cells[c] = owner_key
			cells.append(c)
	_cells_by_owner[owner_key] = cells
	return true


## Gibt alle Cells zurück die der owner_key belegt hat.
func _release_cells(owner_key: Variant) -> void:
	if not _cells_by_owner.has(owner_key):
		return
	for c in _cells_by_owner[owner_key]:
		if _occupied_cells.has(c) and _occupied_cells[c] == owner_key:
			_occupied_cells.erase(c)
	_cells_by_owner.erase(owner_key)


func _ready() -> void:
	z_index = -5
	_load_assets()
	if _all_assets.is_empty() and _desk_assets.is_empty() and _water_textures.is_empty() and _snack_textures.is_empty() and _priority_assets.is_empty():
		set_process(false)
		return
	_create_sprite_pool()
	_update_timer = update_interval
	print("ArenaRoomDecorator: %d regular, %d desk, %d water, %d snack, pool: %d" % [
		_all_assets.size(), _desk_assets.size(), _water_textures.size(), _snack_textures.size(), _decoration_sprite_pool.size()
	])


func _process(delta: float) -> void:
	_update_timer += delta
	if _update_timer >= update_interval:
		_update_timer = 0.0
		_update_decorations()


func _load_assets() -> void:
	# Explicit paths take priority (export-safe — DirAccess directory listing
	# is unreliable in Godot 4 release exports for `res://` paths).
	if not asset_paths.is_empty():
		_load_assets_from_paths(asset_paths, false)
	else:
		_load_assets_from_folder(asset_folder)

	if not destructible_paths.is_empty():
		_load_assets_from_paths(destructible_paths, true)
	elif not destructibles_folder.is_empty():
		_load_assets_from_folder(destructibles_folder, true)

	# Schreibtisch-Assets — nur wenn per Instanz konfiguriert (Büro-exklusiv)
	# LOAD-403: Pfade sind dynamische Instanz-Properties (kein preload möglich) →
	# threaded laden, damit der Decorator-Setup beim Raumstart nicht seriell blockiert.
	for tex in _load_textures_threaded(desk_asset_paths):
		if tex:
			_desk_assets.append(tex)

	_load_priority_assets()


## LOAD-403: Lädt eine Pfadliste über den Background-ResourceLoader.
## Stösst zuerst alle Requests an (parallele Disk-IO), sammelt dann die Ergebnisse —
## ersetzt serielle load()-Aufrufe, die beim Raumstart einen Hitch verursachten.
## Reihenfolge bleibt erhalten; bei Fehler steht null an der Position.
func _load_textures_threaded(paths: Array[String]) -> Array[Texture2D]:
	## R2-STAB-06: Request-Err prüfen — fehlgeschlagene Requests gar nicht erst in die
	## Get-Schleife aufnehmen (sonst Engine-Error bei load_threaded_get auf INVALID-Pfad).
	var requested: Array[String] = []
	for path: String in paths:
		var err := ResourceLoader.load_threaded_request(path)
		if err != OK:
			DebugLogger.warn("ArenaRoomDecorator", "load_threaded_request failed (err %d): %s" % [err, path])
			continue
		requested.append(path)
	var out: Array[Texture2D] = []
	for path: String in requested:
		## Auf Abschluss warten — IN_PROGRESS darf NICHT übersprungen werden (Requests
		## laufen parallel im Hintergrund; die Schleife spinnt nur kurz auf den nächsten).
		## Entspricht dem alten Blockier-Verhalten von load_threaded_get.
		var status := ResourceLoader.load_threaded_get_status(path)
		while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			status = ResourceLoader.load_threaded_get_status(path)
		if status != ResourceLoader.THREAD_LOAD_LOADED:
			DebugLogger.warn("ArenaRoomDecorator", "load_threaded_get status %d (skipped): %s" % [status, path])
			continue
		var tex := ResourceLoader.load_threaded_get(path) as Texture2D
		if tex:
			out.append(tex)
	return out


func _load_priority_assets() -> void:
	var prio_paths := priority_asset_paths
	## R2-STAB-06: Request-Err prüfen — nur erfolgreich angeforderte Pfade abholen.
	var requested: Array[String] = []
	for path: String in prio_paths:
		var err := ResourceLoader.load_threaded_request(path)
		if err != OK:
			DebugLogger.warn("ArenaRoomDecorator", "load_threaded_request failed (err %d): %s" % [err, path])
			continue
		requested.append(path)
	for path: String in requested:
		## Auf Abschluss warten — IN_PROGRESS darf NICHT übersprungen werden.
		var status := ResourceLoader.load_threaded_get_status(path)
		while status == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			status = ResourceLoader.load_threaded_get_status(path)
		if status != ResourceLoader.THREAD_LOAD_LOADED:
			DebugLogger.warn("ArenaRoomDecorator", "load_threaded_get status %d (skipped): %s" % [status, path])
			continue
		var tex := ResourceLoader.load_threaded_get(path) as Texture2D
		if not tex:
			continue
		var base := path.get_file().get_basename()
		if world_size_overrides.has(base):
			_world_size_for_tex[tex] = float(world_size_overrides[base])
		if sort_line_overrides.has(base):
			_sort_line_for_tex[tex] = float(sort_line_overrides[base])
		if sort_rotation_overrides.has(base):
			_sort_rotation_for_tex[tex] = deg_to_rad(float(sort_rotation_overrides[base]))
		_priority_assets.append(tex)


## ELEG-08: shared classification helper — deduplicates the water/snack/large-object
## logic that was copy-pasted in both _load_assets_from_paths and _load_assets_from_folder.
## weight: spawn_weight_overrides value (paths loader supplies it; folder loader passes 1).
func _register_texture(tex: Texture2D, base: String, destructibles_only: bool, weight: int = 1) -> void:
	if water_dispenser_files.has(base):
		_special_type[tex] = DestructibleDecoration.DropType.HEALTH
		_water_textures.append(tex)
	elif snack_machine_files.has(base):
		_special_type[tex] = DestructibleDecoration.DropType.XP_GEM
		_snack_textures.append(tex)
	elif not destructibles_only:
		for _i in range(weight):
			_all_assets.append(tex)
		if large_object_files.has(base):
			_large_scale_for_tex[tex] = large_object_scale_mult


func _load_assets_from_paths(paths: Array[String], destructibles_only: bool) -> void:
	# LOAD-403: threaded statt seriellem load() — Disk-IO parallelisieren, Hitch vermeiden.
	for path: String in paths:
		ResourceLoader.load_threaded_request(path)
	for path: String in paths:
		var tex := ResourceLoader.load_threaded_get(path) as Texture2D
		if not tex:
			DebugLogger.warn("ArenaRoomDecorator", "FAILED to load: " + path)
			continue
		var base := path.get_file().get_basename()
		if world_size_overrides.has(base):
			_world_size_for_tex[tex] = float(world_size_overrides[base])
		if sort_line_overrides.has(base):
			_sort_line_for_tex[tex] = float(sort_line_overrides[base])
		var weight: int = spawn_weight_overrides.get(base, 1)
		_register_texture(tex, base, destructibles_only, weight)  # ELEG-08


func _load_assets_from_folder(folder: String, destructibles_only: bool = false) -> void:
	if folder.is_empty():
		return
	var dir := DirAccess.open(folder)
	if not dir:
		return
	dir.list_dir_begin()
	var file_name := dir.get_next()
	while file_name != "":
		if file_name.ends_with(".png"):
			var passes_prefix := file_prefix_filter.is_empty() or destructibles_only
			if not passes_prefix:
				for p: String in file_prefix_filter:
					if file_name.begins_with(p):
						passes_prefix = true
						break
			if passes_prefix:
				var tex := load(folder + file_name) as Texture2D
				if tex:
					var base := file_name.get_basename()
					_register_texture(tex, base, destructibles_only)  # ELEG-08
		file_name = dir.get_next()
	dir.list_dir_end()
	# Schreibtisch-Assets werden von _load_assets() geladen — kein Duplikat hier. (ELEG-08)


func _create_sprite_pool() -> void:
	_decoration_sprite_pool.clear()
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = _SHADOW_SHADER
	## Deco-Schatten leicht verstärkt gegenüber Default — aber nicht voll schwarz.
	_shadow_mat.set_shader_parameter("peak_alpha", 0.85)
	_shadow_mat.set_shader_parameter("radial_inner", 0.32)
	_shadow_mat.set_shader_parameter("radial_outer", 0.56)
	for i in range(max_decorations):
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.visible = false
		body.add_to_group("decoration")
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		body.add_child(sprite)
		var shape_node := CollisionShape2D.new()
		shape_node.name = "CollisionShape2D"
		shape_node.shape = RectangleShape2D.new()
		shape_node.disabled = true
		body.add_child(shape_node)
		var shadow_sprite := Sprite2D.new()
		shadow_sprite.name = "ShadowSprite"
		shadow_sprite.material = _shadow_mat
		shadow_sprite.z_index = -1
		body.add_child(shadow_sprite)
		add_child(body)
		_decoration_sprite_pool.append(body)


static func _slot_hash(a: int, b: int, salt: int = 0) -> int:
	var h: int = (a * 73856093) ^ (b * 19349663) ^ (salt * 83492791)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)


func _update_decorations() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var player_pos: Vector2
	if is_instance_valid(cam):
		player_pos = cam.global_position
	else:
		if not is_instance_valid(_player):
			_player = PlayerQueryCache.get_player()
			if not is_instance_valid(_player):
				return
			_last_player_pos = _player.global_position + Vector2(9999.0, 0.0)
		player_pos = _player.global_position
	if player_pos.distance_to(_last_player_pos) < 64.0:
		return
	_last_player_pos = player_pos
	_cleanup_distant_decorations(player_pos)
	_spawn_priority_assets_around_player(player_pos)
	_spawn_special_pairs_around_player(player_pos)
	_spawn_desk_clusters_around_player(player_pos)
	_spawn_decorations_around_player(player_pos)


func _cleanup_distant_decorations(player_pos: Vector2) -> void:
	## Distanz an der tatsächlichen Body-Position messen — slot_key ist nur ein
	## Identifier (Cluster-Slots encodieren zone_pos+row+col, das ist KEINE Tile-Koord).
	## Pre-alloc caches avoid Array[Vector2i] heap allocation every cleanup tick (PERF-07).
	_cleanup_slots_cache.clear()
	for slot_key in active_decorations.keys():
		## Untypisiert: zerstoerte Dekos (queue_free durch Waffen) liegen noch im Dict —
		## Zuweisung einer gefreeten Instanz an StaticBody2D wirft zur Laufzeit.
		var body: Variant = active_decorations[slot_key]
		if not is_instance_valid(body) or body.global_position.distance_to(player_pos) > cleanup_distance:
			_cleanup_slots_cache.append(slot_key)
	for slot_key in _cleanup_slots_cache:
		_remove_decoration(slot_key)

	_cleanup_specials_cache.clear()
	for slot_key in _special_decorations.keys():
		var deco: Variant = _special_decorations[slot_key]
		if not is_instance_valid(deco) or deco.global_position.distance_to(player_pos) > cleanup_distance:
			_cleanup_specials_cache.append(slot_key)
	for slot_key in _cleanup_specials_cache:
		var deco: Variant = _special_decorations[slot_key]
		if is_instance_valid(deco):
			deco.queue_free()
		_special_decorations.erase(slot_key)
		_release_cells(slot_key)
		## Pair-Sperre aufheben damit die Zone neu spawnen kann
		var anchor_key := Vector2i(slot_key.x >> 1, slot_key.y)
		var pair_w := Vector2i(anchor_key.x * 2, anchor_key.y)
		var pair_s := Vector2i(anchor_key.x * 2 + 1, anchor_key.y)
		if not _special_decorations.has(pair_w) and not _special_decorations.has(pair_s):
			_pending_snack_pairs.erase(anchor_key)
			_release_cells(Vector3i(anchor_key.x, anchor_key.y, 1))


func _remove_decoration(slot_key: Vector2i) -> void:
	if slot_key in active_decorations:
		var body: Variant = active_decorations[slot_key]
		if not is_instance_valid(body):
			## Zerstoerte Deko: nur Buchfuehrung aufraeumen, nichts in den Pool legen.
			active_decorations.erase(slot_key)
			_release_cells(slot_key)
			return
		body.visible = false
		var sprite := body.get_node_or_null("Sprite") as Sprite2D
		var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if sprite:
			sprite.texture = null
		if shape_node:
			shape_node.disabled = true
		body.z_as_relative = true
		body.z_index = 0
		_decoration_sprite_pool.append(body)
		active_decorations.erase(slot_key)
		_release_cells(slot_key)


func _spawn_decorations_around_player(player_pos: Vector2) -> void:
	if _all_assets.is_empty() or tile_size <= 0.0:
		return
	var tiles_per_radius := int(spawn_radius / tile_size) + 1
	var player_tile := Vector2i(floori(player_pos.x / tile_size), floori(player_pos.y / tile_size))
	var spawned_count := 0
	for x in range(-tiles_per_radius, tiles_per_radius + 1):
		for y in range(-tiles_per_radius, tiles_per_radius + 1):
			var tile_pos := player_tile + Vector2i(x, y)
			var world_pos := Vector2(tile_pos) * tile_size
			if world_pos.distance_to(player_pos) > spawn_radius:
				continue
			for sub in range(SLOTS_PER_TILE):
				var slot_key := Vector2i(tile_pos.x * SLOTS_PER_TILE + sub, tile_pos.y)
				if slot_key in active_decorations or slot_key in _special_decorations:
					continue
				# Deterministischer Offset + Textur-Pick fuer Koop-Paritaet zwischen Host & Clients.
				var sh_x := _slot_hash(slot_key.x, slot_key.y, 11)
				var sh_y := _slot_hash(slot_key.x, slot_key.y, 29)
				var sh_t := _slot_hash(slot_key.x, slot_key.y, 53)
				var spawn_pos := Vector2(tile_pos) * tile_size + Vector2(
					(float(sh_x % 1000) / 1000.0) * tile_size,
					(float(sh_y % 1000) / 1000.0) * tile_size
				)
				## Y-Spawn-Begrenzung (z.B. Server-Raum: nur zwischen Rack-Waenden)
				if spawn_pos.y < spawn_y_min or spawn_pos.y > spawn_y_max:
					continue
				if _in_excluded_band(spawn_pos.y):
					continue
				var texture := _all_assets[sh_t % _all_assets.size()]
				if _decoration_sprite_pool.is_empty():
					continue
				var scale_m: float = _large_scale_for_tex.get(texture, 1.0)
				## Belegung prüfen: Regular-Decos geben ihre wirkliche Render-Bounding-Box
				## an den Occupancy-Grid — Desk-Cluster oder Specials dürfen nicht überlappen.
				var tex_size := texture.get_size()
				var eff_size: float = _world_size_for_tex.get(texture, target_world_size * scale_m)
				var norm_scale: float = eff_size / maxf(1.0, maxf(tex_size.x, tex_size.y))
				var half_w: float = tex_size.x * norm_scale * 0.5
				var half_h: float = tex_size.y * norm_scale * 0.5
				if not _try_claim_cells(slot_key, spawn_pos, half_w, half_h):
					continue
				_spawn_pool_decoration(slot_key, spawn_pos, texture, scale_m)
				spawned_count += 1
				if spawned_count >= 25:
					return


## Prioritäts-Assets spawnen — läuft als allererster Pass, reserviert Flächen bevor andere Decos spawnen.
## Slot-Key-Schema: Vector2i(zone_pos.x + 1_000_000, zone_pos.y + 1_000_000) — kein Konflikt mit
## regulären Tile-Keys (±5) oder Desk-Cluster-Keys (±20000).
func _spawn_priority_assets_around_player(player_pos: Vector2) -> void:
	if _priority_assets.is_empty() or _decoration_sprite_pool.is_empty() or priority_grid_size <= 0.0:
		return
	var zones_per_radius := int(spawn_radius / priority_grid_size) + 1
	var player_zone := Vector2i(floori(player_pos.x / priority_grid_size), floori(player_pos.y / priority_grid_size))
	for zx: int in range(-zones_per_radius, zones_per_radius + 1):
		for zy: int in range(-zones_per_radius, zones_per_radius + 1):
			var zone_pos := player_zone + Vector2i(zx, zy)
			var zone_world := Vector2(float(zone_pos.x), float(zone_pos.y)) * priority_grid_size
			if zone_world.distance_to(player_pos) > spawn_radius + priority_grid_size:
				continue
			var slot_key := Vector2i(zone_pos.x + 1_000_000, zone_pos.y + 1_000_000)
			if slot_key in active_decorations:
				continue
			var zone_hash: int = abs(zone_pos.x * 73856093 ^ zone_pos.y * 19349663)
			if priority_density > 1 and zone_hash % priority_density != 0:
				continue
			var tex: Texture2D = _priority_assets[zone_hash % _priority_assets.size()]
			var tex_size := tex.get_size()
			var eff_size: float = _world_size_for_tex.get(tex, target_world_size)
			var norm_scale: float = eff_size / maxf(1.0, maxf(tex_size.x, tex_size.y))
			var half_w: float = tex_size.x * norm_scale * 0.5
			var half_h: float = tex_size.y * norm_scale * 0.5
			## X: deterministisch innerhalb Zone, mit 10% Rand an beiden Seiten.
			var x_span: int = maxi(1, int(priority_grid_size * 0.8))
			var spawn_x: float = zone_world.x + priority_grid_size * 0.1 + float((zone_hash >> 4) % x_span)
			## Y: innerhalb spawn_y_min/max verteilt (nutzt das Server-Raum-Band direkt).
			var spawn_y: float
			if spawn_y_min > -1e9 and spawn_y_max < 1e9:
				var y_band: float = maxf(1.0, spawn_y_max - spawn_y_min)
				var y_margin: float = half_h  ## Rand = halbe Objekt-Höhe → nie abgeschnitten
				var usable: float = maxf(1.0, y_band - y_margin * 2.0)
				spawn_y = spawn_y_min + y_margin + float((zone_hash >> 12) % maxi(1, int(usable)))
			else:
				spawn_y = zone_world.y + priority_grid_size * 0.1 + float((zone_hash >> 12) % x_span)
			var spawn_pos := Vector2(spawn_x, spawn_y)
			if spawn_pos.y < spawn_y_min or spawn_pos.y > spawn_y_max:
				continue
			if _decoration_sprite_pool.is_empty():
				return
			if not _try_claim_cells(slot_key, spawn_pos, half_w, half_h):
				continue
			_spawn_pool_decoration(slot_key, spawn_pos, tex, 1.0)
			## Priority-Assets sind hohe isometrische Objekte: Kollision an der Vorderkante.
			## Rotation optional via sort_rotation_overrides (z.B. diagonale Rack-Wände).
			if slot_key in active_decorations:
				var body_raw: Variant = active_decorations[slot_key]
				if not is_instance_valid(body_raw) or not (body_raw is StaticBody2D):
					continue
				var body := body_raw as StaticBody2D
				var col := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
				if col and col.shape is RectangleShape2D:
					var eff_sort: float = _sort_line_for_tex.get(tex, sort_line_fraction)
					var front_y: float = half_h * (2.0 * eff_sort - 1.0)
					var eff_rot: float = _sort_rotation_for_tex.get(tex, 0.0)
					var shape_w: float = half_w * 1.8
					(col.shape as RectangleShape2D).size = Vector2(shape_w, 32.0)
					col.position = Vector2(0.0, front_y)
					col.rotation = eff_rot
					body.z_index = clampi(int((spawn_pos.y + front_y) * Z_SORT_SCALE), -4095, 4096)


## Wasser+Snack-Paare spawnen — eigener erster Pass damit Desk-Cluster nicht alle Plätze blockieren.
func _spawn_special_pairs_around_player(player_pos: Vector2) -> void:
	if _water_textures.is_empty() or _snack_textures.is_empty() or tile_size <= 0.0:
		return
	var tiles_per_radius := int(spawn_radius / tile_size) + 1
	var player_tile := Vector2i(floori(player_pos.x / tile_size), floori(player_pos.y / tile_size))
	for x in range(-tiles_per_radius, tiles_per_radius + 1):
		for y in range(-tiles_per_radius, tiles_per_radius + 1):
			var tile_pos := player_tile + Vector2i(x, y)
			var world_pos := Vector2(tile_pos) * tile_size
			if world_pos.distance_to(player_pos) > spawn_radius:
				continue
			var slot_key := Vector2i(tile_pos.x, tile_pos.y)
			if slot_key in _pending_snack_pairs:
				continue
			var pair_hash: int = abs(tile_pos.x * 73856093 ^ tile_pos.y * 19349663) % 20
			if pair_hash != 0:
				continue
			var sp_hx := _slot_hash(tile_pos.x, tile_pos.y, 71)
			var sp_hy := _slot_hash(tile_pos.x, tile_pos.y, 97)
			var spawn_pos := world_pos + Vector2(
				(float(sp_hx % 1000) / 1000.0) * tile_size,
				(float(sp_hy % 1000) / 1000.0) * tile_size
			)
			if spawn_pos.y < spawn_y_min or spawn_pos.y > spawn_y_max:
				continue
			if _in_excluded_band(spawn_pos.y):
				continue
			_spawn_special_pair(slot_key, spawn_pos)


func _spawn_pool_decoration(slot_key: Vector2i, spawn_pos: Vector2, texture: Texture2D, scale_mult: float = 1.0) -> void:
	var body_raw: Variant = _decoration_sprite_pool.pop_back()
	if not is_instance_valid(body_raw) or not (body_raw is StaticBody2D):
		return
	var body := body_raw as StaticBody2D
	var sprite := body.get_node_or_null("Sprite") as Sprite2D
	var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var shadow_sprite := body.get_node_or_null("ShadowSprite") as Sprite2D
	if not sprite or not shape_node or not shadow_sprite:
		push_warning("[ArenaRoomDecorator] Invalid pooled decoration node contract")
		return
	var tex_size := texture.get_size()
	var eff_size: float = _world_size_for_tex.get(texture, target_world_size * scale_mult)
	var norm_scale: float = eff_size / maxf(1.0, maxf(tex_size.x, tex_size.y))
	sprite.texture = texture
	sprite.scale = Vector2(norm_scale, norm_scale)
	## Sort-Line: per-Texture überschreibbar, sonst globaler sort_line_fraction
	var rendered_h: float = tex_size.y * norm_scale
	var rendered_w: float = tex_size.x * norm_scale
	var eff_sort: float = _sort_line_for_tex.get(texture, sort_line_fraction)
	var sort_offset_y: float = -rendered_h * (0.5 - eff_sort)
	(shape_node.shape as RectangleShape2D).size = Vector2(rendered_w, 4.0)
	shape_node.position = Vector2(0.0, sort_offset_y)
	body.set_meta("slot_key", slot_key)
	## Lesbarer Name fürs Hover-Name-Feature (gepoolte Bodies haben sonst nur
	## generische Auto-Namen wie "@StaticBody2D@7").
	if texture and not texture.resource_path.is_empty():
		body.set_meta("display_name", HoverNameResolver.humanize(texture.resource_path.get_file().get_basename()))
	body.collision_layer = 1
	shape_node.disabled = false
	body.z_as_relative = false
	body.z_index = clampi(int((spawn_pos.y + sort_offset_y) * Z_SORT_SCALE), -4095, 4096)
	shadow_sprite.texture = texture
	## Decorations: +5% breiter & höher vs. anderen Shadows (User-Request).
	## X: 1.28 × 1.05 = 1.344, Y: 1.03 × 1.05 = 1.0815.
	shadow_sprite.scale = Vector2(norm_scale * 1.344, norm_scale * 1.0815)
	shadow_sprite.position = Vector2(0.0, -tex_size.y * norm_scale * 0.05)
	body.global_position = spawn_pos
	body.visible = true
	active_decorations[slot_key] = body


func _spawn_special(slot_key: Vector2i, spawn_pos: Vector2, texture: Texture2D) -> void:
	var eff_size: float = _world_size_for_tex.get(texture, target_world_size)
	var norm_scale := eff_size / maxf(1.0, maxf(texture.get_size().x, texture.get_size().y))
	var deco := DestructibleDecoration.new()
	add_child(deco)
	deco.global_position = spawn_pos
	deco.setup(texture, norm_scale, _special_type[texture], func():
		if is_instance_valid(self): _special_decorations.erase(slot_key))
	_special_decorations[slot_key] = deco


## Snack-Automat + Wasser-Spender als Paar nebeneinander spawnen.
func _spawn_special_pair(anchor_key: Vector2i, spawn_pos: Vector2) -> void:
	var water_tex := _water_textures[_slot_hash(anchor_key.x, anchor_key.y, 131) % _water_textures.size()]
	var snack_tex := _snack_textures[_slot_hash(anchor_key.x, anchor_key.y, 173) % _snack_textures.size()]

	var water_key := Vector2i(anchor_key.x * 2, anchor_key.y)
	var snack_key := Vector2i(anchor_key.x * 2 + 1, anchor_key.y)

	var water_drop := DestructibleDecoration.DropType.XP_GEM if swap_special_drops else DestructibleDecoration.DropType.HEALTH
	var snack_drop := DestructibleDecoration.DropType.HEALTH if swap_special_drops else DestructibleDecoration.DropType.XP_GEM

	var water_eff: float = _world_size_for_tex.get(water_tex, target_world_size)
	var water_norm := water_eff / maxf(1.0, maxf(water_tex.get_size().x, water_tex.get_size().y))
	var snack_eff: float = _world_size_for_tex.get(snack_tex, target_world_size)
	var snack_norm := snack_eff / maxf(1.0, maxf(snack_tex.get_size().x, snack_tex.get_size().y))
	var pair_offset := (water_eff + snack_eff) * 0.55

	var water_pos := spawn_pos + Vector2(-pair_offset * 0.5, 0.0)
	var water_half_w: float = water_tex.get_size().x * water_norm * 0.5
	var water_half_h: float = water_tex.get_size().y * water_norm * 0.5

	var snack_pos := spawn_pos + Vector2(pair_offset * 0.5, 0.0)
	var snack_half_w: float = snack_tex.get_size().x * snack_norm * 0.5
	var snack_half_h: float = snack_tex.get_size().y * snack_norm * 0.5

	## Gesamte Paar-Bounding-Box als einen Owner reklamieren — verhindert, dass
	## Wasser- und Snack-Automat sich gegenseitig in derselben 48px-Cell blockieren.
	var pair_min_x := minf(water_pos.x - water_half_w, snack_pos.x - snack_half_w)
	var pair_max_x := maxf(water_pos.x + water_half_w, snack_pos.x + snack_half_w)
	var pair_center := Vector2((pair_min_x + pair_max_x) * 0.5, spawn_pos.y)
	var pair_half_w := (pair_max_x - pair_min_x) * 0.5
	var pair_half_h := maxf(water_half_h, snack_half_h)
	var pair_owner := Vector3i(anchor_key.x, anchor_key.y, 1)
	if not _try_claim_cells(pair_owner, pair_center, pair_half_w, pair_half_h):
		return

	var water_deco := DestructibleDecoration.new()
	add_child(water_deco)
	water_deco.global_position = water_pos
	water_deco.setup(water_tex, water_norm, water_drop,
		func():
			if is_instance_valid(self):
				_special_decorations.erase(water_key)
				if not _special_decorations.has(snack_key):
					_pending_snack_pairs.erase(anchor_key)
					_release_cells(pair_owner))
	_special_decorations[water_key] = water_deco

	var snack_deco := DestructibleDecoration.new()
	add_child(snack_deco)
	snack_deco.global_position = snack_pos
	snack_deco.setup(snack_tex, snack_norm, snack_drop,
		func():
			if is_instance_valid(self):
				_special_decorations.erase(snack_key)
				if not _special_decorations.has(water_key):
					_pending_snack_pairs.erase(anchor_key)
					_release_cells(pair_owner))
	_special_decorations[snack_key] = snack_deco

	_pending_snack_pairs[anchor_key] = true


## Schreibtisch-Cluster deterministisch um den Spieler spawnen.
## Jede Zone bekommt per Hash optional einen Cluster mit zufälliger Spalten-/Reihenanzahl.
func _spawn_desk_clusters_around_player(player_pos: Vector2) -> void:
	if _desk_assets.is_empty() or _decoration_sprite_pool.is_empty() or desk_cluster_grid_size <= 0.0:
		return
	var zones_per_radius := int(spawn_radius / desk_cluster_grid_size) + 1
	var player_zone := Vector2i(floori(player_pos.x / desk_cluster_grid_size), floori(player_pos.y / desk_cluster_grid_size))
	## Max Desks per Schreibtische, die nicht den Pool auf einmal leeren.
	var desk_spawned := 0
	const DESK_SPAWN_CAP := 80

	## Max col_count sodass cluster_w immer < desk_cluster_grid_size bleibt (x_range > 0 garantiert).
	var max_cols := maxi(1, int(desk_cluster_grid_size / desk_spacing) - 1)
	var max_rows := maxi(1, int(desk_cluster_grid_size / desk_row_gap) - 1)

	for zx: int in range(-zones_per_radius, zones_per_radius + 1):
		for zy: int in range(-zones_per_radius, zones_per_radius + 1):
			var zone_pos := player_zone + Vector2i(zx, zy)
			var zone_world := Vector2(zone_pos) * desk_cluster_grid_size
			if zone_world.distance_to(player_pos) > spawn_radius + desk_cluster_grid_size:
				continue

			## Deterministische Entscheidung: hat diese Zone einen Cluster?
			var zone_hash: int = abs(zone_pos.x * 73856093 ^ zone_pos.y * 19349663)
			if zone_hash % desk_cluster_density != 0:
				continue

			## Spalten- und Reihenanzahl deterministisch aus Hash, geclampt damit x/y_range > 0
			var col_count: int = desk_col_range.x + (zone_hash >> 8) % (desk_col_range.y - desk_col_range.x + 1)
			var row_count: int = desk_row_range.x + (zone_hash >> 16) % (desk_row_range.y - desk_row_range.x + 1)
			col_count = mini(col_count, max_cols)
			row_count = mini(row_count, max_rows)

			## Anker-Offset innerhalb der Zone (deterministisch)
			var cluster_w := col_count * int(desk_spacing)
			var cluster_h := row_count * int(desk_row_gap)
			var x_range := maxi(1, int(desk_cluster_grid_size) - cluster_w)
			var y_range := maxi(1, int(desk_cluster_grid_size) - cluster_h)
			var anchor := zone_world + Vector2(
				float((zone_hash >> 4) % x_range),
				float((zone_hash >> 12) % y_range)
			)

			for row: int in range(row_count):
				var row_y := anchor.y + row * desk_row_gap
				for col: int in range(col_count):
					var slot_key := Vector2i(zone_pos.x * 10000 + row * 100 + col, zone_pos.y)
					if slot_key in active_decorations:
						continue
					if _decoration_sprite_pool.is_empty():
						return
					var tex_idx: int = (zone_hash + row * 13 + col * 7) % _desk_assets.size()
					var desk_tex: Texture2D = _desk_assets[tex_idx]
					var desk_pos := Vector2(anchor.x + col * desk_spacing, row_y + col * desk_iso_y_step)
					## Occupancy-Check: Desk-Cluster überschreiben Tile-basierte Decos nicht.
					var dsize := desk_tex.get_size()
					var d_norm: float = target_world_size / maxf(1.0, maxf(dsize.x, dsize.y)) * desk_scale_mult
					var d_half_w: float = dsize.x * d_norm * 0.5
					var d_half_h: float = dsize.y * d_norm * 0.5
					if not _try_claim_cells(slot_key, desk_pos, d_half_w, d_half_h):
						continue
					_spawn_pool_decoration(slot_key, desk_pos, desk_tex, desk_scale_mult)
					desk_spawned += 1
					if desk_spawned >= DESK_SPAWN_CAP:
						return


func clear_all_decorations() -> void:
	for slot_key in active_decorations.keys():
		_remove_decoration(slot_key)
	for slot_key in _special_decorations.keys():
		var deco: Variant = _special_decorations[slot_key]
		if is_instance_valid(deco):
			(deco as Node).queue_free()
	_special_decorations.clear()
	_pending_snack_pairs.clear()
	_occupied_cells.clear()
	_cells_by_owner.clear()


func get_decoration_stats() -> Dictionary:
	return {
		"active_decorations": active_decorations.size(),
		"special_decorations": _special_decorations.size(),
		"available_pool": _decoration_sprite_pool.size(),
		"density": decoration_density
	}

## BiomeRepository — single aggregator for dashboard data.
## Scans arena-main scripts, bosses, enemies, decorations, destructibles.
## Merges scraped data with sidecar .tres. Auto-creates sidecar defaults.
@tool
class_name BiomeRepository
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")
const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")
const EnemyMetadata := preload("res://addons/biome_dashboard/data/resources/enemy_metadata.gd")
const BossMetadata := preload("res://addons/biome_dashboard/data/resources/boss_metadata.gd")
const ObjectMetadata := preload("res://addons/biome_dashboard/data/resources/object_metadata.gd")

const ARENAS_DIR := "res://scripts/rooms/"
const ENEMIES_DIR := "res://scripts/enemies/"
const ASSETS_DECOR_ROOT := "res://assets/sliced_assets/"
const SIDECAR_ROOT := "res://data/biome_dashboard/"

## biomes: Array[Dictionary] — each merged BiomeView
var biomes: Array[Dictionary] = []

## enemy_catalog: Dictionary[String, Dictionary] — keyed by class/filename
var enemy_catalog: Dictionary = {}
var boss_catalog: Dictionary = {}
var decoration_catalog: Dictionary = {}
var destructible_catalog: Dictionary = {}


func biome_ids() -> Array:
	return biomes.map(func(b): return b.get("id", ""))


func get_biome(id: StringName) -> Dictionary:
	for b in biomes:
		if b.get("id") == id:
			return b
	return {}


func refresh() -> void:
	_ensure_sidecar_dirs()
	_refresh_enemy_catalog()
	_refresh_boss_catalog()
	_refresh_decoration_catalog()
	_refresh_destructible_catalog()
	_refresh_biomes()


func _ensure_sidecar_dirs() -> void:
	for sub in ["biomes", "enemies", "bosses", "objects"]:
		DirAccess.make_dir_recursive_absolute(
			ProjectSettings.globalize_path(SIDECAR_ROOT + sub))


## Extra arenas scanned in addition to ARENAS_DIR.
## Maps biome_id → script path for non-standard arena-main locations.
const EXTRA_ARENA_SCRIPTS: Dictionary = {
	&"buero": "res://scripts/arena_main.gd",  # MMC Biom 01 — Office, lives at project root
	# MMC Biom 02 — Server Room. Kanonische Arena heißt server_room_main.gd (NICHT
	# *_arena_main.gd), passt daher nicht in den Standard-Scan. id muss "server_biome"
	# sein: dazu existiert bereits data/biome_dashboard/biomes/server_biome.tres
	# (display_order 2) + 20+ Objekt-Sidecars mit home_biomes=server_biome.
	&"server_biome": "res://scripts/rooms/server_room_main.gd",
}


func _refresh_biomes() -> void:
	biomes.clear()
	# Standard scan: res://scripts/rooms/*_arena_main.gd
	var da := DirAccess.open(ARENAS_DIR)
	if da != null:
		da.list_dir_begin()
		var entry := da.get_next()
		while entry != "":
			if entry.ends_with("_arena_main.gd"):
				var id_str := entry.replace("_arena_main.gd", "")
				var id: StringName = StringName(id_str)
				biomes.append(_build_biome_view(id, ARENAS_DIR + entry))
			entry = da.get_next()
		da.list_dir_end()
	# Extra arenas that don't follow the *_arena_main.gd convention
	for extra_id in EXTRA_ARENA_SCRIPTS.keys():
		var extra_path: String = EXTRA_ARENA_SCRIPTS[extra_id]
		if ResourceLoader.exists(extra_path) or FileAccess.file_exists(extra_path):
			biomes.append(_build_biome_view(extra_id, extra_path))
	biomes.sort_custom(_compare_biomes)


## Sorts by display_order ascending; ties broken alphabetically by id.
## Biomes without a configured order (display_order == 99) appear after configured ones.
static func _compare_biomes(a: Dictionary, b: Dictionary) -> bool:
	var ao: int = a["data"].display_order if a.has("data") and a["data"] != null else 99
	var bo: int = b["data"].display_order if b.has("data") and b["data"] != null else 99
	if ao != bo:
		return ao < bo
	return String(a["id"]) < String(b["id"])


## BiomeView shape (returned as Dictionary):
##   id: StringName                  — biome id, e.g. &"ceo"
##   display_name: String            — user-facing name from BiomeData
##   arena_main_script: String       — res:// path to *_arena_main.gd
##   data: BiomeData                 — the editable sidecar resource
##   scraped: Dictionary             — output of ArenaMainScraper.scrape()
##                                     keys: max_enemies, wave_duration,
##                                           spawn_distance_min/max,
##                                           enemy_scene_keys, boss_scene_paths
##   boss_scene_paths: Array[String] — convenience alias of scraped.boss_scene_paths
##   enemy_scene_keys: Array[String] — convenience alias of scraped.enemy_scene_keys
func _build_biome_view(id: StringName, script_path: String) -> Dictionary:
	var scraped: Dictionary = ArenaMainScraper.scrape(script_path)
	var sidecar_path := SIDECAR_ROOT + "biomes/%s.tres" % id
	var bd: BiomeData = SidecarLoader.ensure(sidecar_path, BiomeData) as BiomeData
	if bd == null:
		bd = BiomeData.new()
	if String(bd.id) == "":
		bd.id = id
		bd.display_name = String(id).capitalize() + " Arena"
		bd.arena_main_script = script_path
		SidecarLoader.save(bd, sidecar_path)

	return {
		"id": id,
		"display_name": bd.display_name,
		"arena_main_script": script_path,
		"data": bd,
		"scraped": scraped,
		"boss_scene_paths": scraped.get("boss_scene_paths", []),
		"enemy_scene_keys": scraped.get("enemy_scene_keys", []),
	}


func _refresh_enemy_catalog() -> void:
	enemy_catalog.clear()
	var da := DirAccess.open(ENEMIES_DIR)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.ends_with(".gd") and entry.find("_boss") < 0:
			if _is_enemy_script(ENEMIES_DIR + entry):
				var key := entry.replace(".gd", "")
				enemy_catalog[key] = _ensure_enemy_metadata(key, ENEMIES_DIR + entry)
		entry = da.get_next()
	da.list_dir_end()


func _refresh_boss_catalog() -> void:
	boss_catalog.clear()
	var da := DirAccess.open(ENEMIES_DIR)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.ends_with(".gd") and entry.find("_boss") >= 0:
			var key := entry.replace(".gd", "")
			boss_catalog[key] = _ensure_boss_metadata(key, ENEMIES_DIR + entry)
		entry = da.get_next()
	da.list_dir_end()


## Maps biome_id → asset folder name under ASSETS_DECOR_ROOT.
## Folder names in the project don't match our biome ids exactly (case, abbreviations).
const BIOME_ASSET_FOLDER_ALIAS: Dictionary = {
	&"buero": "buero",                  # no /objects/ subfolder; desks+sliced are root
	&"server_biome": "serverroom",
	&"kantine": "Kantine",              # capital K on disk
	&"ceo": "CEO-Floor",                # CEO only has floor assets; no objects
	&"fleshtek": "fleshtek",
	&"fleshtek_outpost": "fleshtek",    # uses same assets as main fleshtek
	&"gym": "gym",
	&"cloud": "cloud",
	&"recycling": "recycling",
	&"wave": "",                        # generic, no dedicated assets
}


func _refresh_decoration_catalog() -> void:
	decoration_catalog.clear()
	# Scan every biome folder. For each, try /objects/ first; if empty, fall back
	# to recursive scan of the biome folder root (for biomes like büro that don't use /objects/).
	for biome_id in BIOME_ASSET_FOLDER_ALIAS.keys():
		var folder: String = BIOME_ASSET_FOLDER_ALIAS[biome_id]
		if folder == "":
			continue
		var biome_hint: String = String(biome_id)
		var objects_dir := ASSETS_DECOR_ROOT + folder + "/objects/"
		if _dir_has_pngs(objects_dir):
			_harvest_decorations(objects_dir, biome_hint)
		else:
			_harvest_decorations_recursive(ASSETS_DECOR_ROOT + folder + "/", biome_hint)


func _dir_has_pngs(dir_path: String) -> bool:
	var da := DirAccess.open(dir_path)
	if da == null:
		return false
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.ends_with(".png"):
			da.list_dir_end()
			return true
		entry = da.get_next()
	da.list_dir_end()
	return false


func _harvest_decorations(dir_path: String, biome_hint: String) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.ends_with(".png"):
			var id := entry.replace(".png", "")
			if decoration_catalog.has(id):
				id = "%s__%s" % [biome_hint, id]
			decoration_catalog[id] = _ensure_object_metadata(id, dir_path + entry, 0, biome_hint)
		entry = da.get_next()
	da.list_dir_end()


## Walks `dir_path` and all subdirectories, adding every .png found.
## Used for biomes without a /objects/ convention (e.g. büro has PNGs at root + in desks/, sliced/).
func _harvest_decorations_recursive(dir_path: String, biome_hint: String) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.begins_with(".") or entry == "output":
			entry = da.get_next()
			continue
		if da.current_is_dir():
			_harvest_decorations_recursive(dir_path + entry + "/", biome_hint)
		elif entry.ends_with(".png"):
			var id := entry.replace(".png", "")
			# Prefix with parent dir for disambiguation if same filename in two biomes
			if decoration_catalog.has(id):
				id = "%s__%s" % [biome_hint, id]
			decoration_catalog[id] = _ensure_object_metadata(id, dir_path + entry, 0, biome_hint)
		entry = da.get_next()
	da.list_dir_end()


## Destructibles in MMC are NOT separate scenes — they are instantiated inline via
## `DestructibleDecoration.new()` inside decorator scripts. We scan for these usages
## and list the scripts that create them, plus the base class itself.
func _refresh_destructible_catalog() -> void:
	destructible_catalog.clear()

	# Always include the base class as a reference entry
	var base_path := "res://scripts/rooms/destructible_decoration.gd"
	if ResourceLoader.exists(base_path):
		destructible_catalog["DestructibleDecoration (base class)"] = _ensure_object_metadata(
			"destructible_decoration", base_path, 1, "")

	# Find scripts that instantiate destructibles (currently the decorators)
	for dir_path in ["res://scripts/rooms/", "res://scripts/"]:
		_scan_destructible_users(dir_path)


func _scan_destructible_users(dir_path: String) -> void:
	var da := DirAccess.open(dir_path)
	if da == null:
		return
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if entry.ends_with(".gd"):
			var path := dir_path + entry
			if _uses_destructible(path):
				var key := entry.replace(".gd", "") + " (creates destructibles)"
				if not destructible_catalog.has(key):
					destructible_catalog[key] = _ensure_object_metadata(
						key.replace(" ", "_").replace("(", "").replace(")", ""),
						path, 1, "")
		entry = da.get_next()
	da.list_dir_end()


func _uses_destructible(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var text := f.get_as_text()
	return text.find("DestructibleDecoration.new()") >= 0 \
		or text.find("extends DestructibleDecoration") >= 0


func _is_enemy_script(path: String) -> bool:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return false
	var head := f.get_as_text().substr(0, 800)
	return head.find("extends EnemyBase") >= 0




func _ensure_enemy_metadata(key: String, script_path: String) -> Dictionary:
	var tres_path := SIDECAR_ROOT + "enemies/%s.tres" % key
	var md: EnemyMetadata = SidecarLoader.ensure(tres_path, EnemyMetadata) as EnemyMetadata
	if md == null:
		md = EnemyMetadata.new()
	if String(md.script_path) == "":
		md.class_name_ref = StringName(key)
		md.script_path = script_path
		md.scene_path = _guess_scene_path(script_path)
		SidecarLoader.save(md, tres_path)
	return {"key": key, "script_path": script_path, "metadata": md}


func _ensure_boss_metadata(key: String, script_path: String) -> Dictionary:
	var tres_path := SIDECAR_ROOT + "bosses/%s.tres" % key
	var md: BossMetadata = SidecarLoader.ensure(tres_path, BossMetadata) as BossMetadata
	if md == null:
		md = BossMetadata.new()
	if String(md.script_path) == "":
		md.class_name_ref = StringName(key)
		md.script_path = script_path
		md.scene_path = _guess_scene_path(script_path)
		SidecarLoader.save(md, tres_path)
	var doc: Dictionary = BossDocParser.parse(script_path)
	return {"key": key, "script_path": script_path, "metadata": md, "doc": doc}


func _ensure_object_metadata(id: String, asset_path: String, kind: int, biome_hint: String) -> Dictionary:
	var tres_path := SIDECAR_ROOT + "objects/%s.tres" % id
	var md: ObjectMetadata = SidecarLoader.ensure(tres_path, ObjectMetadata) as ObjectMetadata
	if md == null:
		md = ObjectMetadata.new()
	if String(md.asset_path) == "":
		md.id = StringName(id)
		md.asset_path = asset_path
		md.kind = kind
		if biome_hint != "":
			md.home_biomes = PackedStringArray([biome_hint])
		SidecarLoader.save(md, tres_path)
	return {"id": id, "asset_path": asset_path, "metadata": md}


## Given a script path, guess the scene path (same dir, same basename, .tscn ext).
static func _guess_scene_path(script_path: String) -> String:
	var base := script_path.get_base_dir()
	var name := script_path.get_file().replace(".gd", "")
	var guess := base + "/" + name + ".tscn"
	# Some enemies live in scenes/enemies/<biome>/... — try a search if not found
	if ResourceLoader.exists(guess):
		return guess
	# Fallback: search scenes/enemies/ tree
	return _find_scene_by_name("res://scenes/enemies/", name)


static func _find_scene_by_name(root: String, name: String) -> String:
	var da := DirAccess.open(root)
	if da == null:
		return ""
	da.list_dir_begin()
	var entry := da.get_next()
	while entry != "":
		if da.current_is_dir() and not entry.begins_with("."):
			var found := _find_scene_by_name(root + entry + "/", name)
			if found != "":
				da.list_dir_end()
				return found
		elif entry == name + ".tscn":
			da.list_dir_end()
			return root + entry
		entry = da.get_next()
	da.list_dir_end()
	return ""

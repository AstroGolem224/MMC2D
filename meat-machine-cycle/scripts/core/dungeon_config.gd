class_name DungeonConfig
extends Resource
## GD-REV P3.3 / GD-004 — Volatile Dungeon-Tuningwerte (Raumzahl, Sonderraum-Chance,
## Spawn-Konfiguration). Der Generierungs-ALGORITHMUS bleibt in dungeon_generator.gd;
## hier liegen nur die Parameter, damit Designer sie ohne Script-Edit ändern können.
##
## Bewusst NICHT migriert (strukturell/Content, bleibt im Script): Platzierungs-Ranges,
## Adjazenz-Korrektur, Run-Map-Layouts, Enemy-Typ-Tabellen pro Biom.
##
## Override: resources/dungeon_config.tres. Fehlt/ungültig → sichere Defaults.

const CONFIG_PATH := "res://resources/dungeon_config.tres"

## Raumzahl pro Biom (erstes Biom kürzer für sanfteren Einstieg).
@export var biome_1_size: int = 8
@export var default_biome_size: int = 10
## Wahrscheinlichkeit für einen Geheimraum pro Biom.
@export var secret_chance: float = 0.20

## Enemy-Anzahl: base + room_index * per_room, geclamped auf [min, max].
@export var enemy_count_base: int = 4
@export var enemy_count_per_room: int = 1
@export var enemy_count_min: int = 4
@export var enemy_count_max: int = 14
## HP-Skalierung pro Raumtiefe und Basis-HP-Multiplikator je Biom-Index.
@export var room_hp_scale_per_room: float = 0.08
@export var biome_hp_mult: Array[float] = [1.0, 1.6, 2.4, 3.5, 3.5, 4.0, 4.5]

static var _cached: DungeonConfig = null


static func get_config() -> DungeonConfig:
	if _cached != null:
		return _cached
	var cfg: DungeonConfig = null
	if ResourceLoader.exists(CONFIG_PATH):
		cfg = load(CONFIG_PATH) as DungeonConfig
	if cfg == null:
		cfg = DungeonConfig.new()
	elif not cfg.is_valid():
		push_error("[DungeonConfig] %s ist ungültig — nutze sichere Defaults." % CONFIG_PATH)
		cfg = DungeonConfig.new()
	_cached = cfg
	return cfg


func is_valid() -> bool:
	if biome_1_size < 2 or default_biome_size < 2:
		return false
	if not is_finite(secret_chance) or secret_chance < 0.0 or secret_chance > 1.0:
		return false
	if enemy_count_per_room < 0:
		return false
	if enemy_count_min < 0 or enemy_count_max < enemy_count_min:
		return false
	if not is_finite(room_hp_scale_per_room) or room_hp_scale_per_room < 0.0:
		return false
	if biome_hp_mult.is_empty():
		return false
	for m in biome_hp_mult:
		if not is_finite(m) or m <= 0.0:
			return false
	return true

class_name BalanceConfig
extends Resource
## GD-REV P3.2 / GD-004 — Einzige Quelle volatiler Balance-Tuningwerte.
##
## Nur volatile PARAMETER, keine Mechanik: die Formeln bleiben im Code
## (xp_manager, arena-Scripts, settings_manager). Defaults entsprechen exakt den
## bisherigen Hardcodes → kein Balance-Drift bei der Migration.
##
## Optionaler Override: resources/balance_config.tres. Fehlt/ungültig → sichere Defaults.

const CONFIG_PATH := "res://resources/balance_config.tres"

## XP-Kurve Biom 1: xp_to_next(level) = max(1, int(xp_base_to_level * xp_scaling^(level-1)))
@export var xp_base_to_level: int = 16
@export var xp_scaling: float = 1.2
## XP-Kurve nach Biom 1 (arena_index >= 1): verhindert Level-1-Powerup-Bursts beim Biom-Wechsel
## und zielt auf ca. 1 Power-Up pro Minute ueber Biom 2–9:
## xp_to_next(level) = max(1, int(xp_post_biome1_base * (1 + arena_index * 0.25) * xp_post_biome1_scaling^(level-1)))
@export var xp_post_biome1_base: int = 360
@export var xp_post_biome1_scaling: float = 1.12
## Globaler XP-Faktor auf eingesammelte Gems.
@export var xp_from_gems_mult: float = 1.1

## Difficulty-Multiplikatoren je Stufe [intern, analyst, manager, exec] (ADR-2).
@export var difficulty_mult: Array[float] = [0.675, 0.9, 1.35, 1.8]
## Globaler Threat-Faktor auf Gegner-HP/Damage (ADR-2).
@export var enemy_threat_mult: float = 0.9
## Arena-Basisfaktoren in der HP-/Damage-Skalierung (ADR-2).
@export var enemy_hp_arena_factor: float = 1.2
@export var enemy_damage_arena_factor: float = 3.2

## Zeit-basiertes Gegner-Scaling (Time Pressure): pro Intervall +per_min (linear),
## gedeckelt bei cap. Reset pro Biom/Arena-Load. Betrifft HP + Kontaktschaden.
@export var enemy_time_scale_per_min: float = 0.10
@export var enemy_time_scale_cap: float = 3.0
@export var enemy_time_scale_interval_s: float = 60.0

static var _cached: BalanceConfig = null


## Geladene Override-Config oder Defaults. Cached. Ungültig → Defaults + Fehlerlog.
static func get_config() -> BalanceConfig:
	if _cached != null:
		return _cached
	var cfg: BalanceConfig = null
	if ResourceLoader.exists(CONFIG_PATH):
		cfg = load(CONFIG_PATH) as BalanceConfig
	if cfg == null:
		cfg = BalanceConfig.new()
	elif not cfg.is_valid():
		push_error("[BalanceConfig] %s ist ungültig — nutze sichere Defaults." % CONFIG_PATH)
		cfg = BalanceConfig.new()
	_cached = cfg
	return cfg


## Plausibilitätsprüfung: klare Fehlersignalisierung statt stiller Fehlwerte.
func is_valid() -> bool:
	if xp_base_to_level < 1:
		return false
	if not is_finite(xp_scaling) or xp_scaling <= 1.0:           # XP-Bedarf muss mit dem Level wachsen
		return false
	if xp_post_biome1_base < 1:
		return false
	if not is_finite(xp_post_biome1_scaling) or xp_post_biome1_scaling <= 1.0:
		return false
	if not is_finite(xp_from_gems_mult) or xp_from_gems_mult <= 0.0:
		return false
	if difficulty_mult.size() != 4:
		return false
	for m in difficulty_mult:
		if not is_finite(m) or m <= 0.0:
			return false
	if not is_finite(enemy_threat_mult) or enemy_threat_mult <= 0.0:
		return false
	if not is_finite(enemy_hp_arena_factor) or enemy_hp_arena_factor <= 0.0:
		return false
	if not is_finite(enemy_damage_arena_factor) or enemy_damage_arena_factor <= 0.0:
		return false
	if not is_finite(enemy_time_scale_per_min) or enemy_time_scale_per_min < 0.0:
		return false
	if not is_finite(enemy_time_scale_cap) or enemy_time_scale_cap < 1.0:
		return false
	if not is_finite(enemy_time_scale_interval_s) or enemy_time_scale_interval_s <= 0.0:
		return false
	return true

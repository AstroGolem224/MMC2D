extends RefCounted
## GD-REV-2026-06-01 Phase 3 — P3.2: BalanceConfig (XP- + Difficulty/Threat-Kurven).
## Resource mit Defaults + Validierung; einzige Quelle der volatilen Tuning-Parameter.
## Lauf: bash tests/run_all.sh

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_defaults()
	_test_validation()
	_test_get_config()
	_test_settings_difficulty_wiring()
	_test_wiring_sources()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── Defaults == bisherige Hardcodes (kein Balance-Drift) ─────────────────────
func _test_defaults() -> void:
	var c = BalanceConfig.new()
	_ok(c.xp_base_to_level == 16, "xp_base_to_level default != 16 (%s)" % c.xp_base_to_level)
	_ok(is_equal_approx(c.xp_scaling, 1.2), "xp_scaling default != 1.2")
	_ok(c.xp_post_biome1_base == 360, "xp_post_biome1_base default != 360 (%s)" % c.xp_post_biome1_base)
	_ok(is_equal_approx(c.xp_post_biome1_scaling, 1.12), "xp_post_biome1_scaling default != 1.12")
	_ok(is_equal_approx(c.xp_from_gems_mult, 1.1), "xp_from_gems_mult default != 1.1")
	_ok(is_equal_approx(c.enemy_threat_mult, 0.9), "enemy_threat_mult default != 0.9")
	_ok(is_equal_approx(c.enemy_hp_arena_factor, 1.2), "enemy_hp_arena_factor default != 1.2")
	_ok(is_equal_approx(c.enemy_damage_arena_factor, 3.2), "enemy_damage_arena_factor default != 3.2")
	var dm: Array = c.difficulty_mult
	_ok(dm.size() == 4, "difficulty_mult size != 4")
	if dm.size() == 4:
		_ok(is_equal_approx(dm[0], 0.675) and is_equal_approx(dm[1], 0.9)
			and is_equal_approx(dm[2], 1.35) and is_equal_approx(dm[3], 1.8),
			"difficulty_mult defaults falsch: %s" % str(dm))
	_ok(c.is_valid(), "Default-Config sollte gültig sein")


# ── Validierung: ungültige Werte → is_valid() == false ───────────────────────
func _test_validation() -> void:
	var c = BalanceConfig.new(); c.xp_base_to_level = 0
	_ok(not c.is_valid(), "xp_base_to_level=0 sollte ungültig sein")
	c = BalanceConfig.new(); c.xp_scaling = 1.0
	_ok(not c.is_valid(), "xp_scaling=1.0 (kein Wachstum) sollte ungültig sein")
	c = BalanceConfig.new(); c.xp_post_biome1_base = 0
	_ok(not c.is_valid(), "xp_post_biome1_base=0 sollte ungültig sein")
	c = BalanceConfig.new(); c.xp_post_biome1_scaling = 1.0
	_ok(not c.is_valid(), "xp_post_biome1_scaling=1.0 (kein Wachstum) sollte ungültig sein")
	c = BalanceConfig.new(); c.difficulty_mult.assign([1.0, 2.0])
	_ok(not c.is_valid(), "difficulty_mult mit !=4 Einträgen sollte ungültig sein")
	c = BalanceConfig.new(); c.enemy_threat_mult = 0.0
	_ok(not c.is_valid(), "enemy_threat_mult=0 sollte ungültig sein")


func _test_get_config() -> void:
	var c = BalanceConfig.get_config()
	_ok(c != null, "get_config() lieferte null")
	_ok(c != null and c.is_valid(), "get_config() lieferte ungültige Config")


# ── Wiring: SettingsManager.get_difficulty_mult liest aus BalanceConfig ───────
func _test_settings_difficulty_wiring() -> void:
	var sm = load("res://scripts/core/settings_manager.gd").new()
	if sm == null:
		_failures.append("SettingsManager-Instanz nicht erstellbar"); return
	var dm: Array = BalanceConfig.get_config().difficulty_mult
	# Frische Instanz: _difficulty default = NORMAL (Index 1).
	_ok(is_equal_approx(sm.get_difficulty_mult(), dm[1]),
		"get_difficulty_mult (%f) != BalanceConfig.difficulty_mult[1] (%f)" % [sm.get_difficulty_mult(), dm[1]])
	if sm is Node: (sm as Node).free()


# ── Single Source: Konsumenten lesen aus BalanceConfig/RunManager-Faktoren ───
func _test_wiring_sources() -> void:
	var sm := FileAccess.get_file_as_string("res://scripts/core/settings_manager.gd")
	_ok(sm.contains("BalanceConfig"), "settings_manager liest difficulty_mult nicht aus BalanceConfig")

	var xp := FileAccess.get_file_as_string("res://scripts/pickups/xp_manager.gd")
	_ok(xp.contains("BalanceConfig"), "xp_manager liest XP-Kurve nicht aus BalanceConfig")

	var rm := FileAccess.get_file_as_string("res://scripts/core/run_manager.gd")
	_ok(rm.contains("BalanceConfig"), "run_manager bezieht Balance-Faktoren nicht aus BalanceConfig")

	for path in ["res://scripts/arena_main.gd", "res://scripts/rooms/wave_arena_main.gd", "res://scripts/main.gd"]:
		var src := FileAccess.get_file_as_string(path)
		_ok(src.contains("enemy_hp_arena_factor"),
			"%s nutzt enemy_hp_arena_factor nicht (inline 1.2?)" % path.get_file())

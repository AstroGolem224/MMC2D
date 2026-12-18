extends RefCounted
## GD-REV-2026-06-01 Phase 3 — P3.3: DungeonConfig (Spawn-/Raum-Tuning) + Determinismus.
## Tuning-Skalare in validierbarer Resource; Generierungs-Algorithmus bleibt im Script.
## Lauf: bash tests/run_all.sh

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_defaults()
	_test_validation()
	_test_sizes_from_config()
	_test_enemy_config_from_config()
	_test_determinism_fixed_seed()
	_test_source_guard()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── Defaults == bisherige Hardcodes ──────────────────────────────────────────
func _test_defaults() -> void:
	var c = DungeonConfig.new()
	_ok(c.biome_1_size == 8, "biome_1_size default != 8")
	_ok(c.default_biome_size == 10, "default_biome_size default != 10")
	_ok(is_equal_approx(c.secret_chance, 0.20), "secret_chance default != 0.20")
	_ok(c.enemy_count_base == 4, "enemy_count_base default != 4")
	_ok(c.enemy_count_per_room == 1, "enemy_count_per_room default != 1")
	_ok(c.enemy_count_min == 4 and c.enemy_count_max == 14, "enemy_count min/max defaults falsch")
	_ok(is_equal_approx(c.room_hp_scale_per_room, 0.08), "room_hp_scale_per_room default != 0.08")
	var hp: Array = c.biome_hp_mult
	_ok(hp.size() == 7, "biome_hp_mult size != 7 (%d)" % hp.size())
	if hp.size() == 7:
		_ok(is_equal_approx(hp[0], 1.0) and is_equal_approx(hp[1], 1.6) and is_equal_approx(hp[2], 2.4)
			and is_equal_approx(hp[3], 3.5) and is_equal_approx(hp[4], 3.5)
			and is_equal_approx(hp[5], 4.0) and is_equal_approx(hp[6], 4.5),
			"biome_hp_mult defaults falsch: %s" % str(hp))
	_ok(c.is_valid(), "Default-DungeonConfig sollte gültig sein")


func _test_validation() -> void:
	var c = DungeonConfig.new(); c.biome_1_size = 1
	_ok(not c.is_valid(), "biome_1_size<2 sollte ungültig sein")
	c = DungeonConfig.new(); c.secret_chance = 1.5
	_ok(not c.is_valid(), "secret_chance>1 sollte ungültig sein")
	c = DungeonConfig.new(); c.enemy_count_min = 20
	_ok(not c.is_valid(), "min>max sollte ungültig sein")
	c = DungeonConfig.new(); c.biome_hp_mult.clear()
	_ok(not c.is_valid(), "leeres biome_hp_mult sollte ungültig sein")


# ── Raumzahl kommt aus Config (Designer-editierbar ohne Script) ──────────────
func _test_sizes_from_config() -> void:
	var c = DungeonConfig.get_config()
	var b0: Array = DungeonGenerator.generate_biome(0)
	var b1: Array = DungeonGenerator.generate_biome(1)
	_ok(b0.size() == c.biome_1_size, "generate_biome(0).size %d != config.biome_1_size %d" % [b0.size(), c.biome_1_size])
	_ok(b1.size() == c.default_biome_size, "generate_biome(1).size %d != config.default_biome_size %d" % [b1.size(), c.default_biome_size])
	# Letzter Raum ist immer BOSS (Mechanik unverändert).
	_ok(b1[b1.size() - 1] == DungeonGenerator.RoomType.BOSS, "Letzter Raum ist nicht BOSS")


# ── Enemy-Count-Formel kommt aus Config ──────────────────────────────────────
func _test_enemy_config_from_config() -> void:
	var c = DungeonConfig.get_config()
	for room_index in [0, 3, 5, 12]:
		var cfg: Dictionary = DungeonGenerator.get_enemy_config(room_index, 0)
		var expected := clampi(c.enemy_count_base + room_index * c.enemy_count_per_room, c.enemy_count_min, c.enemy_count_max)
		_ok(int(cfg["count"]) == expected,
			"get_enemy_config(%d).count %s != %d" % [room_index, cfg.get("count"), expected])


# ── Determinismus: fester Seed → identische Karte ────────────────────────────
func _test_determinism_fixed_seed() -> void:
	seed(123456)
	var a: Array = DungeonGenerator.generate_biome(1)
	seed(123456)
	var b: Array = DungeonGenerator.generate_biome(1)
	_ok(a == b, "generate_biome(1) nicht deterministisch bei festem Seed:\n  %s\n  %s" % [str(a), str(b)])


func _test_source_guard() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/rooms/dungeon_generator.gd")
	_ok(src.contains("DungeonConfig"), "dungeon_generator nutzt DungeonConfig nicht")

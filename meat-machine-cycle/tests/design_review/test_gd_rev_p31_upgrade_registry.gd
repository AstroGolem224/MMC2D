extends RefCounted
## GD-REV-2026-06-01 Phase 3 — P3.1: Upgrade-Katalog → UpgradeRegistry.
## Beweist: Registry baut EXAKT den Pre-Refactor-Pool (Snapshot-Fixture) + Validierung +
## Rarity-Gewichte/Pity unverändert. Lauf: bash tests/run_all.sh

const SNAPSHOT := "res://tests/fixtures/design_review_2026_06_01/upgrade_pool_snapshot.json"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_standard_pool_matches_snapshot()
	_test_unique_pool_matches_snapshot()
	_test_base_rarity_weights()
	_test_validate_clean()
	_test_validate_detects_duplicate()
	_test_validate_detects_missing_name()
	_test_filters()
	_test_rarity_weight_pity_unchanged()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _load_snapshot() -> Dictionary:
	var raw := FileAccess.get_file_as_string(SNAPSHOT)
	var d: Variant = JSON.parse_string(raw)
	return d if typeof(d) == TYPE_DICTIONARY else {}


func _index_by_id(arr: Array) -> Dictionary:
	var m := {}
	for e in arr: m[String(e["id"])] = e
	return m


func _compare_pool(built: Array, snap: Array, label: String) -> void:
	_ok(built.size() == snap.size(), "%s: Größe %d != Snapshot %d" % [label, built.size(), snap.size()])
	var snap_by_id := _index_by_id(snap)
	for ud in built:
		var id := String(ud.upgrade_id)
		if not snap_by_id.has(id):
			_failures.append("%s: %s nicht im Snapshot" % [label, id]); continue
		var s: Dictionary = snap_by_id[id]
		_ok(ud.rarity == int(s["rarity"]), "%s %s: rarity %d != %d" % [label, id, ud.rarity, int(s["rarity"])])
		_ok(ud.primary_tag == int(s["tag"]), "%s %s: tag falsch" % [label, id])
		_ok(ud.max_stacks == int(s["max_stacks"]), "%s %s: max_stacks %d != %d" % [label, id, ud.max_stacks, int(s["max_stacks"])])
		_ok((ud.effect_script != null) == bool(s["has_effect"]), "%s %s: has_effect falsch" % [label, id])
		_ok(ud.upgrade_name != "" and bool(s["desc_nonempty"]) == (ud.description != ""), "%s %s: Texte falsch" % [label, id])
		_ok(ud.bonus_max_hp == int(s["bonus_max_hp"]), "%s %s: bonus_max_hp falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_speed_percent, float(s["bonus_speed_percent"])), "%s %s: speed falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_armor_percent, float(s["bonus_armor_percent"])), "%s %s: armor falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_damage_percent, float(s["bonus_damage_percent"])), "%s %s: damage falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_crit_chance, float(s["bonus_crit_chance"])), "%s %s: crit_chance falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_attack_speed_percent, float(s["bonus_attack_speed_percent"])), "%s %s: atkspd falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_luck, float(s["bonus_luck"])), "%s %s: luck falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_xp_percent, float(s["bonus_xp_percent"])), "%s %s: xp falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_magnet_percent, float(s["bonus_magnet_percent"])), "%s %s: magnet falsch" % [label, id])
		_ok(is_equal_approx(ud.bonus_aoe_size_percent, float(s["bonus_aoe_size_percent"])), "%s %s: aoe falsch" % [label, id])


func _test_standard_pool_matches_snapshot() -> void:
	_compare_pool(UpgradeRegistry.build_standard_pool(), _load_snapshot().get("standard", []), "standard")


func _test_unique_pool_matches_snapshot() -> void:
	var built: Array = UpgradeRegistry.build_unique_pool()
	_compare_pool(built, _load_snapshot().get("unique", []), "unique")
	for ud in built:
		_ok(ud.rarity == UpgradeData.Rarity.UNIQUE, "Unique %s rarity != UNIQUE" % ud.upgrade_id)
		_ok(ud.max_stacks == 1, "Unique %s max_stacks != 1" % ud.upgrade_id)


func _test_base_rarity_weights() -> void:
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.COMMON), 8.4), "base COMMON != 8.4")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.UNCOMMON), 1.4), "base UNCOMMON != 1.4")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.RARE), 0.7), "base RARE != 0.7")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.EPIC), 0.35), "base EPIC != 0.35")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.LEGENDARY), 0.175), "base LEGENDARY != 0.175")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.CURSED), 0.175), "base CURSED != 0.175")
	_ok(is_equal_approx(UpgradeRegistry.base_rarity_weight(UpgradeData.Rarity.UNIQUE), 0.0), "base UNIQUE != 0.0")


func _test_validate_clean() -> void:
	var errors: Array = UpgradeRegistry.validate()
	_ok(errors.is_empty(), "validate() meldet Fehler im echten Katalog: %s" % str(errors))


func _test_validate_detects_duplicate() -> void:
	var defs := [
		{"id": &"dup", "name": "A", "desc": "d", "flavor": "f", "rarity": UpgradeData.Rarity.COMMON,
		 "tag": UpgradeData.Tag.FLESH, "stats": {"bonus_max_hp": 1}, "effect": "", "max_stacks": 5},
		{"id": &"dup", "name": "B", "desc": "d", "flavor": "f", "rarity": UpgradeData.Rarity.RARE,
		 "tag": UpgradeData.Tag.CHROME, "stats": {"bonus_max_hp": 1}, "effect": "", "max_stacks": 5},
	]
	var errors: Array = UpgradeRegistry.validate_defs(defs)
	var found := false
	for e in errors:
		if String(e).contains("dup"): found = true
	_ok(found, "validate_defs erkennt doppelte upgrade_id nicht: %s" % str(errors))


func _test_validate_detects_missing_name() -> void:
	var defs := [
		{"id": &"x", "name": "", "desc": "d", "flavor": "f", "rarity": UpgradeData.Rarity.COMMON,
		 "tag": UpgradeData.Tag.FLESH, "stats": {"bonus_max_hp": 1}, "effect": "", "max_stacks": 5},
	]
	_ok(not UpgradeRegistry.validate_defs(defs).is_empty(), "validate_defs erkennt fehlenden Namen nicht")


func _test_filters() -> void:
	var pool: Array = UpgradeRegistry.build_standard_pool()
	var commons: Array = UpgradeRegistry.filter_by_rarity(pool, UpgradeData.Rarity.COMMON)
	_ok(commons.size() > 0, "filter_by_rarity COMMON leer")
	for ud in commons:
		_ok(ud.rarity == UpgradeData.Rarity.COMMON, "filter_by_rarity lieferte fremde Rarity")
	var flesh: Array = UpgradeRegistry.filter_by_tag(pool, UpgradeData.Tag.FLESH)
	for ud in flesh:
		_ok(ud.primary_tag == UpgradeData.Tag.FLESH, "filter_by_tag lieferte fremden Tag")


# ── Rarity-Gewicht/Pity unverändert (Charakterisierung über UpgradeManager) ──
func _test_rarity_weight_pity_unchanged() -> void:
	var um = load("res://scripts/upgrades/upgrade_manager.gd").new()
	var stats = load("res://scripts/characters/character_stats.gd").new()
	um._owner_stats = stats
	stats.luck = 0.0
	um._common_streak = 0
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.COMMON), 8.4), "COMMON base falsch")
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.RARE), 0.7), "RARE base falsch")
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.UNIQUE), 0.0), "UNIQUE nie im Pool != 0")
	um._common_streak = 5
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.COMMON), 2.1), "Pity COMMON (streak5) != 2.1")
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.RARE), 2.1), "Pity RARE (streak5) != 2.1")
	um._common_streak = 0
	stats.luck = 10.0
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.COMMON), 7.9), "Luck COMMON falsch")
	_ok(is_equal_approx(um._get_rarity_weight(UpgradeData.Rarity.RARE), 0.91), "Luck RARE falsch")
	if um is Node: (um as Node).free()

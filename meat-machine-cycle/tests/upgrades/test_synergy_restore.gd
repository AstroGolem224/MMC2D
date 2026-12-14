## Tests für UpgradeManager._check_synergies — Tier-Akkumulation und restore_upgrades.
## Regression SWARM-BUG-23: restore_upgrades ruft _check_synergies nur EINMAL auf;
## es müssen ALLE Tiers bis zum aktuellen angewendet werden (nicht nur der höchste).
## Ohne Autoload-Kontext: UpgradeManager wird direkt instanziiert, kein setup().
extends RefCounted

const CHROME_ARMOR_PER_TIER: float = 10.0


func _make_manager(stats: CharacterStats) -> Node:
	var um := Node.new()
	um.set_script(load("res://scripts/upgrades/upgrade_manager.gd"))
	um.set("_owner_stats", stats)
	return um


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- Test 1: _check_synergies wendet bei tier=2 BEIDE Tiers an ---
	var stats := CharacterStats.new()
	var base_armor: float = stats.armor
	var um := _make_manager(stats)
	var tag_counts: Dictionary = um.get("_tag_counts")
	tag_counts[UpgradeData.Tag.CHROME] = 6
	um.call("_check_synergies")
	if is_equal_approx(stats.armor, base_armor + 2.0 * CHROME_ARMOR_PER_TIER):
		passed += 1
	else:
		failures.append("tier=2 direct: armor expected %s, got %s" % [base_armor + 20.0, stats.armor])

	# --- Test 2: erneuter Aufruf ist idempotent (keine Doppel-Boni) ---
	um.call("_check_synergies")
	if is_equal_approx(stats.armor, base_armor + 2.0 * CHROME_ARMOR_PER_TIER):
		passed += 1
	else:
		failures.append("idempotency: armor expected %s, got %s" % [base_armor + 20.0, stats.armor])

	# --- Test 3: inkrementeller Pfad bleibt korrekt (3 → Tier 1, 6 → Tier 2) ---
	var stats2 := CharacterStats.new()
	var um2 := _make_manager(stats2)
	var tag_counts2: Dictionary = um2.get("_tag_counts")
	tag_counts2[UpgradeData.Tag.CHROME] = 3
	um2.call("_check_synergies")
	var after_tier1: float = stats2.armor
	tag_counts2[UpgradeData.Tag.CHROME] = 6
	um2.call("_check_synergies")
	if is_equal_approx(after_tier1, base_armor + CHROME_ARMOR_PER_TIER) \
			and is_equal_approx(stats2.armor, base_armor + 2.0 * CHROME_ARMOR_PER_TIER):
		passed += 1
	else:
		failures.append("incremental: armor after tier1=%s, after tier2=%s" % [after_tier1, stats2.armor])

	# --- Test 4: restore_upgrades mit 6 CHROME-Upgrades → +20 Armor (beide Tiers) ---
	var stats3 := CharacterStats.new()
	var um3 := _make_manager(stats3)
	um3.call("_load_upgrade_pool")
	var ids: Array[StringName] = []
	for i in 6:
		ids.append(&"magnet_spule_s")  # CHROME-Tag, kein effect_script, kein Armor-Stat
	um3.call("restore_upgrades", ids)
	if is_equal_approx(stats3.armor, base_armor + 2.0 * CHROME_ARMOR_PER_TIER):
		passed += 1
	else:
		failures.append("restore 6x CHROME: armor expected %s, got %s" % [base_armor + 20.0, stats3.armor])

	um.free()
	um2.free()
	um3.free()
	return {"passed": passed, "failed": failures.size(), "failures": failures}

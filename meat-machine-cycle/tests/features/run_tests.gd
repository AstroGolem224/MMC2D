extends Node
## Feature-Tests (#27 SHOCK, #28 Kantine-Slip, Meatcoin-Pickup).
##
## ACHTUNG: Als SZENE laufen lassen, NICHT via --script. Die Test-Skripte preloaden
## Produktiv-Code (kantine_floor.gd, status_effect_component.gd), der Autoloads
## referenziert (PlayerQueryCache, EnemyQueryCache). Im --script-Modus werden Autoloads
## nicht registriert → "Identifier not found" beim Compile → ganze Suite fällt aus.
## Als Szene gebootet sind die Autoloads vorhanden. Vgl. tests/test_killed_by_dot.tscn.
##   godot --headless --import --path .                       # einmalig Cache aufbauen
##   godot --headless --path . res://tests/features/run_tests.tscn
## Exit-Code = 0 (grün) bzw. 1 (mind. ein Failure).

func _ready() -> void:
	var suites: Array[String] = [
		"res://tests/features/test_shock_status.gd",
		"res://tests/features/test_kantine_slip.gd",
		"res://tests/features/test_meatcoin_pickup.gd",
		"res://tests/features/test_xp_gem_tiers.gd",
		"res://tests/features/test_scrap_shop_catalog.gd",
		"res://tests/features/test_scrap_shop_pager.gd",
		"res://tests/features/test_run_stats_bar.gd",
		"res://tests/features/test_weapon_auto_aim.gd",
		"res://tests/features/test_weapon_offer_unlock_filter.gd",
		"res://tests/features/test_enemy_global_damage_tuning.gd",
		"res://tests/features/test_printer_jam_visual_center.gd",
		"res://tests/features/test_enemy_sprite_flip_precedence.gd",
		"res://tests/features/test_playtest_2607_progression_fixes.gd",
		"res://tests/features/test_playtest_2607_xp_rarity_depth.gd",
	]
	var total_passed := 0
	var total_failed := 0
	var all_failures: Array = []
	for path in suites:
		var suite: Object = load(path).new()
		var result: Dictionary = suite.run()
		total_passed += int(result.get("passed", 0))
		total_failed += int(result.get("failed", 0))
		for f in result.get("failures", []):
			all_failures.append("%s: %s" % [String(path).get_file(), f])
	print("---")
	print("PASS %d / FAIL %d" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: %s" % f)
	get_tree().quit(1 if total_failed > 0 else 0)

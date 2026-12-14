extends Node
## Upgrade-Manager-Tests (Synergie-Tiers + restore_upgrades).
##
## ACHTUNG: Als SZENE laufen lassen, NICHT via --script. Die Test-Skripte laden
## Produktiv-Code (upgrade_manager.gd), der Autoloads referenziert (EventBus,
## MetaProgression, Telemetry). Im --script-Modus werden Autoloads nicht
## registriert → "Identifier not found" beim Compile. Vgl. tests/features/run_tests.gd.
##   godot --headless --import --path .                       # einmalig Cache aufbauen
##   godot --headless --path . res://tests/upgrades/run_tests.tscn
## Exit-Code = 0 (grün) bzw. 1 (mind. ein Failure).

func _ready() -> void:
	var suites: Array[String] = [
		"res://tests/upgrades/test_synergy_restore.gd",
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

## Boss-Spec-Fixes Regressions-Runner (2026-06-14).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/boss_spec_fixes/run_tests.gd
##
## Deckt ab: Decoration-Pass-through/50%-Slow (alle Bosse), CEO-Mech radiale 8er-Salve
## + Drone-Respawn, Abteilungsleiter Stretch-VFX, HR-Tribunal Revive (woertlich zur Spec),
## Kosmetik (Toner-Neon, CEO-Invert-Flash, HR-Glitch, Compliance-Dome, Reviewer-Telegraph).
## Statische Source-Assertions (headless-safe, kein Boot-Hang — siehe reference_mmc_headless_tests).
extends SceneTree

const SUITES: Array[String] = [
	"res://tests/boss_spec_fixes/test_boss_spec_fixes.gd",
]

var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var total_passed := 0
	var total_failed := 0
	var all_failures: Array = []
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null:
			total_failed += 1
			all_failures.append("%s: KONNTE NICHT GELADEN WERDEN" % String(path).get_file())
			continue
		var suite: Object = script.new()
		if not suite.has_method("run"):
			total_failed += 1
			all_failures.append("%s: kein run()" % String(path).get_file())
			continue
		var result: Dictionary = suite.run()
		total_passed += int(result.get("passed", 0))
		total_failed += int(result.get("failed", 0))
		for f in result.get("failures", []):
			all_failures.append("%s: %s" % [String(path).get_file(), f])
	print("─".repeat(50))
	print("BOSS-SPEC-FIXES TESTS: %d passed, %d failed" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: ", f)
	print("RESULT: ", "ALL_GREEN" if total_failed == 0 else "FAILED")
	quit(1 if total_failed > 0 else 0)
	return true

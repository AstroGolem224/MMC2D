## Server-Room Boss-Features Regressions-Runner.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/server_boss/run_tests.gd
## Tests laufen in _process() (erste Frame), erst dann sind Autoloads registriert.
extends SceneTree

const SUITES: Array[String] = [
	"res://tests/server_boss/test_server_boss_features.gd",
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
	print("SERVER-BOSS TESTS: %d passed, %d failed" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: ", f)
	print("RESULT: ", "ALL_GREEN" if total_failed == 0 else "FAILED")
	quit(1 if total_failed > 0 else 0)
	return true

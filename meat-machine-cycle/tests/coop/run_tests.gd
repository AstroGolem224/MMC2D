extends Node
## Koop-Test-Runner. Als SZENE booten (run_tests.tscn), NICHT via --script —
## die Tests greifen auf den CoopManager-Autoload zu.
##   godot --headless --path . res://tests/coop/run_tests.tscn
## Exit-Code 0 = grün, 1 = mindestens ein Failure.

func _ready() -> void:
	var suites: Array[String] = [
		"res://tests/coop/test_coop_manager.gd",
		"res://tests/coop/test_coop_roster.gd",
		"res://tests/coop/test_webrtc_teardown.gd",
		"res://tests/coop/test_net_input_keepalive.gd",
		"res://tests/coop/test_connect_watchdog.gd",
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

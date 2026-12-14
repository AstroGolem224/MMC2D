## Save-Management Headless-Test-Runner (Feature SAVE 2026-06-04).
## Invoke: godot --headless --path . --script res://tests/save_management/run_tests.gd
## Testet die reine SaveTransfer-Kernlogik (Format, Checksum, Integrität, Round-Trip).
extends SceneTree

func _init() -> void:
	var suites: Array[String] = [
		"res://tests/save_management/test_save_format.gd",
		"res://tests/save_management/test_save_transfer.gd",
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
	quit(1 if total_failed > 0 else 0)

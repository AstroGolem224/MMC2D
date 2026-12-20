## Weapon-Data-Tests.
## Invoke: godot --headless --path meat-machine-cycle --script res://tests/weapon_data/run_tests.gd
extends SceneTree

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	var total_pass := 0
	var total_fail := 0
	var all_failures: Array[String] = []
	for path in [
		"res://tests/weapon_data/test_attack_type_label.gd",
		"res://tests/weapon_data/test_weapon_data_sync.gd",
	]:
		var suite: Object = load(path).new()
		var result: Dictionary = suite.run()
		total_pass += int(result.get("passed", 0))
		total_fail += int(result.get("failed", 0))
		for f in result.get("failures", []):
			all_failures.append(str(f))
	print("---")
	print("PASS %d / FAIL %d" % [total_pass, total_fail])
	for f in all_failures:
		print("  FAIL: %s" % f)
	quit(1 if total_fail > 0 else 0)

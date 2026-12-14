## Weapon-Data-Tests.
## Invoke: godot --headless --path meat-machine-cycle --script res://tests/weapon_data/run_tests.gd
extends SceneTree

func _init() -> void:
	var suite: Object = load("res://tests/weapon_data/test_attack_type_label.gd").new()
	var result: Dictionary = suite.run()
	print("---")
	print("PASS %d / FAIL %d" % [result.get("passed", 0), result.get("failed", 0)])
	for f in result.get("failures", []):
		print("  FAIL: %s" % f)
	quit(1 if result.get("failed", 0) > 0 else 0)

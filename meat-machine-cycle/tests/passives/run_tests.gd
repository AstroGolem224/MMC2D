extends Node
## Passive-Spawn-Test-Runner. Als SZENE booten (run_tests.tscn), NICHT via --script —
## die Tests instanziieren echte Player-Szenen und brauchen die Autoloads
## (CoopManager/EventBus/…).
##   godot --headless --path . res://tests/passives/run_tests.tscn
## Exit-Code 0 = grün, 1 = mindestens ein Failure.
##
## Deferred ausgeführt: in _ready() ist der Tree-Root noch "busy setting up children",
## add_child() würde fehlschlagen. Nach call_deferred ist der Tree fertig aufgebaut.

func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var suites: Array[String] = [
		"res://tests/passives/test_passive_spawn.gd",
		"res://tests/passives/test_passive_coop_visuals.gd",
		"res://tests/passives/test_jurgen_trap_repeat.gd",
	]
	var total_passed := 0
	var total_failed := 0
	var all_failures: Array = []
	for path in suites:
		var suite: Object = load(path).new()
		var result: Dictionary = suite.run(self)
		total_passed += int(result.get("passed", 0))
		total_failed += int(result.get("failed", 0))
		for f in result.get("failures", []):
			all_failures.append("%s: %s" % [String(path).get_file(), f])
	print("---")
	print("PASS %d / FAIL %d" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: %s" % f)
	get_tree().quit(1 if total_failed > 0 else 0)

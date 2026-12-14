## GD-REV-2026-06-01 Design-Review-Regressions-Runner.
## Lauf:
##   godot --headless --path meat-machine-cycle --script res://tests/design_review/run_tests.gd
##
## Ausführung in _process() (erste Frame) statt _init(): erst dann sind die Autoloads
## (EventBus, SettingsManager, RunManager, ...) registriert. Im _init() schlägt sonst das
## Kompilieren autoload-referenzierender Scripts fehl → betroffene Suiten würden still als
## null geladen und übersprungen. Null-Load wird hier explizit als Fehler gewertet.
extends SceneTree

const SUITES: Array[String] = [
	"res://tests/design_review/test_gd_rev_quickwins.gd",
	"res://tests/design_review/test_gd_rev_p21_catalog.gd",
	"res://tests/design_review/test_gd_rev_p22_rewards.gd",
	"res://tests/design_review/test_gd_rev_p23_hp_authority.gd",
	"res://tests/design_review/test_gd_rev_p32_balance_config.gd",
	"res://tests/design_review/test_gd_rev_p33_dungeon_config.gd",
	"res://tests/design_review/test_gd_rev_p31_upgrade_registry.gd",
	"res://tests/design_review/test_gd_rev_p41_telemetry.gd",
	"res://tests/design_review/test_gd_rev_p42_event_tracer.gd",
	"res://tests/design_review/test_gd_rev_p43_domain_map.gd",
	"res://tests/design_review/test_gd_rev_p51_profiling.gd",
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
	print("---")
	print("PASS %d / FAIL %d" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: %s" % f)
	quit(1 if total_failed > 0 else 0)
	return true

## R5-Delta-Audit Test-Runner.
## Laeuft in _process (erster Frame) — dann sind Autoloads registriert (autoload-referenzierende
## Scripts kompilieren). Flusht 2 Frames vor dem Quit, damit queue_free'd Test-Nodes sauber
## freigegeben werden (kein Orphan-Warning → pristine Output).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd
extends SceneTree

const SUITES: Array[String] = [
	"res://tests/perf_stability_r5/test_r5_alloc01_enemy_cache_dirty.gd",
	"res://tests/perf_stability_r5/test_r5_alloc02_death_vfx_cap.gd",
	"res://tests/perf_stability_r5/test_r5_alloc03_corpo_drone_trail.gd",
	"res://tests/perf_stability_r5/test_r5_alloc04_meatcoin_pool.gd",
	"res://tests/perf_stability_r5/test_r5_bus.gd",
	"res://tests/perf_stability_r5/test_r5_helpers.gd",
	"res://tests/perf_stability_r5/test_r5_proj03_orbiter_contact_throttle.gd",
	"res://tests/perf_stability_r5/test_r5_proj_05_tacker_klammer_splits.gd",
	"res://tests/perf_stability_r5/test_r5_proj_pool.gd",
	"res://tests/perf_stability_r5/test_r5_spawn01_office_wave_queue.gd",
	"res://tests/perf_stability_r5/test_r5_hud_arrows.gd",
	"res://tests/perf_stability_r5/test_r5_vfx01_impact_texture_cache.gd",
	"res://tests/perf_stability_r5/test_r5_vfx03_shadow_mat_cache.gd",
	"res://tests/perf_stability_r5/test_r5_enemy02_aura_distance_sq.gd",
	"res://tests/perf_stability_r5/test_r5_phys02_knockback_length_sq.gd",
	"res://tests/perf_stability_r5/test_r5_phys01_separation_and_collision_mask.gd",
]

var _ran := false
var _flush_frames := 0
var _exit_code := 0


func _process(_delta: float) -> bool:
	if not _ran:
		_ran = true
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
			var res: Dictionary = suite.run()
			total_passed += int(res.get("passed", 0))
			total_failed += int(res.get("failed", 0))
			for f in res.get("failures", []):
				all_failures.append("%s: %s" % [String(path).get_file(), f])
		print("\n=== R5 Tests: %d passed, %d failed ===" % [total_passed, total_failed])
		for f in all_failures:
			print("  FAIL: ", f)
		_exit_code = 0 if total_failed == 0 else 1
		return false  # noch nicht quitten — Frames flushen
	# queue_free'd Nodes flushen
	_flush_frames += 1
	if _flush_frames >= 2:
		quit(_exit_code)
		return true
	return false

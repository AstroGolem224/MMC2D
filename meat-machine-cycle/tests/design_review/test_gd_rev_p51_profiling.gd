extends RefCounted
## GD-REV-2026-06-01 Phase 5 — P5.1: ProfilingProbe (Auswertung).
## Testet die reine summarize()-Logik + CSV-Header/Row (headless-sicher, ohne Sampling).
## Lauf: bash tests/run_all.sh

const PROBE := "res://scripts/core/profiling_probe.gd"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_summarize()
	_test_summarize_empty()
	_test_csv_header_matches_row()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_summarize() -> void:
	var P = load(PROBE)
	var samples := [
		{"frame_ms": 10.0, "physics_ms": 2.0, "fps": 100.0, "peak_nodes": 500, "fired": 20, "killed": 5},
		{"frame_ms": 20.0, "physics_ms": 6.0, "fps": 50.0,  "peak_nodes": 900, "fired": 40, "killed": 15},
		{"frame_ms": 30.0, "physics_ms": 4.0, "fps": 33.0,  "peak_nodes": 700, "fired": 0,  "killed": 0},
	]
	var s: Dictionary = P.summarize(samples)
	_ok(int(s["samples"]) == 3, "samples != 3")
	_ok(is_equal_approx(float(s["avg_frame_ms"]), 20.0), "avg_frame_ms != 20 (%s)" % s["avg_frame_ms"])
	_ok(is_equal_approx(float(s["max_frame_ms"]), 30.0), "max_frame_ms != 30")
	_ok(is_equal_approx(float(s["avg_physics_ms"]), 4.0), "avg_physics_ms != 4 (%s)" % s["avg_physics_ms"])
	_ok(is_equal_approx(float(s["max_physics_ms"]), 6.0), "max_physics_ms != 6")
	_ok(is_equal_approx(float(s["min_fps"]), 33.0), "min_fps != 33")
	_ok(int(s["peak_nodes"]) == 900, "peak_nodes != 900")
	_ok(int(s["total_fired"]) == 60, "total_fired != 60")
	_ok(int(s["total_killed"]) == 20, "total_killed != 20")
	# Durchschnittliche Spawns/s = total_fired / samples (1 Sample = 1 s).
	_ok(is_equal_approx(float(s["avg_spawns_per_s"]), 20.0), "avg_spawns_per_s != 20 (%s)" % s["avg_spawns_per_s"])


func _test_summarize_empty() -> void:
	var P = load(PROBE)
	var s: Dictionary = P.summarize([])
	_ok(int(s["samples"]) == 0, "leere Auswertung: samples != 0")
	_ok(is_equal_approx(float(s["avg_frame_ms"]), 0.0), "leere Auswertung: avg != 0 (kein Div/0)")
	_ok(is_equal_approx(float(s["avg_physics_ms"]), 0.0), "leere Auswertung: avg_physics != 0 (kein Div/0)")


func _test_csv_header_matches_row() -> void:
	var P = load(PROBE)
	var header: String = P.csv_header()
	var row: String = P.csv_row({"t": 1.0, "frame_ms": 16.6, "fps": 60.0,
		"peak_nodes": 500, "object_count": 1000, "draw_calls": 200, "fired": 10, "killed": 3})
	_ok(header.split(",").size() == row.split(",").size(),
		"CSV-Header (%d Spalten) passt nicht zur Row (%d)" % [header.split(",").size(), row.split(",").size()])

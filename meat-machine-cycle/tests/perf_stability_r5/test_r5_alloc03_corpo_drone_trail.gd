extends RefCounted
## R5-ALLOC-03 Regressionstest (statisch, Source-Contains-Muster).
## corpo_drone_trail.gd darf Gradient.new() NUR EINMAL bauen (in _ready), nicht
## bei jedem qualifizierenden Bewegungs-Sample in _physics_process. Prueft das
## Verhaltensmuster per Source-Scan, keine Laufzeit-Autoload-Aufrufe (headless-safe).
## Lauf: godot --headless --path . --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_gradient_built_once_not_per_sample()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_gradient_built_once_not_per_sample() -> void:
	var path := "res://scripts/enemies/vfx/corpo_drone_trail.gd"
	var f := FileAccess.open(path, FileAccess.READ)
	_ok(f != null, "corpo_drone_trail.gd nicht lesbar")
	if f == null:
		return
	var src: String = f.get_as_text()
	f.close()

	# _ready() und _physics_process() als Teilstrings isolieren.
	var ready_start: int = src.find("func _ready()")
	var phys_start: int = src.find("func _physics_process(")
	_ok(ready_start != -1 and phys_start != -1, "beide Funktionen muessen im Source vorhanden sein")
	if ready_start == -1 or phys_start == -1:
		return
	var ready_body: String = src.substr(ready_start, phys_start - ready_start)
	var phys_body: String = src.substr(phys_start, src.length() - phys_start)

	_ok(ready_body.find("Gradient.new()") != -1,
		"Gradient.new() muss in _ready() einmalig gebaut werden")
	_ok(phys_body.find("Gradient.new()") == -1,
		"Gradient.new() darf NICHT mehr in _physics_process() stehen (Alloc pro Sample)")
	_ok(src.find("var _trail_gradient") != -1,
		"Gradient muss als Member-Variable gecacht werden (_trail_gradient)")

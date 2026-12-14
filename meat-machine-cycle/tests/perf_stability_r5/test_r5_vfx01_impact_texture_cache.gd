extends RefCounted
## R5-VFX-01 Regressionstest (statisch, Source-Contains-Muster).
## impact_vfx.gd darf load()/ResourceLoader.exists() fuer die Impact-Textur nur noch
## in einem statischen Cache-Helfer ausfuehren (Miss-Pfad), NICHT mehr direkt im
## Pool-Reuse-Pfad _activate() bei jedem Treffer. Prueft das Verhaltensmuster per
## Source-Scan, keine Laufzeit-Autoload-Aufrufe (headless-safe).
## Lauf: godot --headless --path . --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_activate_uses_cache_not_direct_load()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_activate_uses_cache_not_direct_load() -> void:
	const PATH := "res://scripts/vfx/impact_vfx.gd"
	var f := FileAccess.open(PATH, FileAccess.READ)
	_ok(f != null, "impact_vfx.gd nicht lesbar")
	if f == null:
		return
	var src: String = f.get_as_text()
	f.close()

	# _activate() und _get_cached_texture() als Teilstrings isolieren.
	var activate_start: int = src.find("func _activate()")
	var cache_fn_start: int = src.find("func _get_cached_texture(")
	_ok(activate_start != -1 and cache_fn_start != -1,
		"beide Funktionen muessen im Source vorhanden sein")
	if activate_start == -1 or cache_fn_start == -1:
		return
	# _activate() endet vor der Lifetime-Coroutine (naechste func nach _activate).
	var activate_next_fn: int = src.find("\nfunc ", activate_start + 1)
	_ok(activate_next_fn != -1, "Ende von _activate() muss auffindbar sein")
	if activate_next_fn == -1:
		return
	var activate_body: String = src.substr(activate_start, activate_next_fn - activate_start)
	# _get_cached_texture() bis zum Dateiende (letzte relevante Funktion) betrachten.
	var cache_fn_next: int = src.find("\nfunc ", cache_fn_start + 1)
	if cache_fn_next == -1:
		cache_fn_next = src.length()
	var cache_fn_body: String = src.substr(cache_fn_start, cache_fn_next - cache_fn_start)

	_ok(activate_body.find("load(") == -1,
		"_activate() darf load() nicht mehr direkt aufrufen (muss ueber Cache-Helfer laufen)")
	_ok(activate_body.find("ResourceLoader.exists(") == -1,
		"_activate() darf ResourceLoader.exists() nicht mehr direkt aufrufen")
	_ok(activate_body.find("_get_cached_texture(") != -1,
		"_activate() muss den statischen Textur-Cache-Helfer benutzen")

	_ok(cache_fn_body.find("static var _tex_cache") != -1 or
		src.find("static var _tex_cache") != -1,
		"Textur-Cache muss als statisches Dictionary klassenweit gecacht sein (_tex_cache)")
	_ok(cache_fn_body.find("load(") != -1,
		"Cache-Helfer muss load() im Miss-Pfad ausfuehren")
	_ok(cache_fn_body.find("ResourceLoader.exists(") != -1,
		"Cache-Helfer muss ResourceLoader.exists() im Miss-Pfad pruefen")

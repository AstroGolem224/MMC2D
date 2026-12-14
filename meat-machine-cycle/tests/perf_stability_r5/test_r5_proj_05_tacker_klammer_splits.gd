extends RefCounted
## R5-PROJ-05 Regressionstest (statischer Source-Check).
## Bewusst STATISCH / Source-Contains — kein Laufzeit-Autoload, kein gebauter SceneTree noetig.
## Stellt sicher, dass tacker_klammer.gd:_spawn_splits das etablierte O(n*k)-Partial-Selection-
## Pattern aus projectile.gd nutzt (kein sort_custom mehr, Radius-Prefilter + wiederverwendeter
## Member-Puffer vorhanden), statt pro Treffer eine volle Kandidatenliste zu sortieren.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

const TACKER_PATH := "res://scripts/weapons/tacker_klammer.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_no_sort_custom_in_spawn_splits()
	_test_radius_prefilter_present()
	_test_member_buffer_reused()
	_test_partial_selection_present()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _read_source() -> String:
	var f := FileAccess.open(TACKER_PATH, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


## R5-PROJ-05: sort_custom (O(n log n) + capturing Lambda pro Treffer) darf nicht mehr
## AUFGERUFEN werden — ersetzt durch O(n*k) Partial-Selection. Prueft den Call
## "candidates.sort_custom(" statt der reinen Substring "sort_custom", da erklaerende
## Kommentare (analog zu projectile.gd) den Begriff legitim erwaehnen duerfen.
func _test_no_sort_custom_in_spawn_splits() -> void:
	var src := _read_source()
	_ok(not src.is_empty(), "tacker_klammer.gd muss ladbar sein (%s)" % TACKER_PATH)
	_ok(not src.contains(".sort_custom("), "tacker_klammer.gd darf sort_custom nicht mehr AUFRUFEN (R5-PROJ-05 Fix)")


## R5-PROJ-05: 400px-Radius-Prefilter analog projectile.gd (_SPLIT_SEARCH_RADIUS_SQ).
func _test_radius_prefilter_present() -> void:
	var src := _read_source()
	_ok(src.contains("_SPLIT_SEARCH_RADIUS_SQ"), "tacker_klammer.gd muss einen 400px-Radius-Prefilter (_SPLIT_SEARCH_RADIUS_SQ) haben")
	_ok(src.contains("400.0 * 400.0"), "Radius-Konstante muss wie in projectile.gd 400.0 * 400.0 sein")


## R5-PROJ-05: wiederverwendeter Member-Puffer statt lokaler Neuallokation pro Treffer.
func _test_member_buffer_reused() -> void:
	var src := _read_source()
	_ok(src.contains("_split_candidates"), "tacker_klammer.gd muss einen wiederverwendeten Member-Puffer _split_candidates haben")
	_ok(src.contains("var _split_candidates: Array[Node2D] = []"),
		"_split_candidates muss als typisiertes Member-Array deklariert sein")


## R5-PROJ-05: O(n*k)-Partial-Selection-Schleife (best/best_d-Muster) muss vorhanden sein.
func _test_partial_selection_present() -> void:
	var src := _read_source()
	_ok(src.contains("var best := i"), "Partial-Selection-Pattern (best-Index) muss vorhanden sein")
	_ok(src.contains("var best_d :="), "Partial-Selection-Pattern (best_d-Distanz) muss vorhanden sein")

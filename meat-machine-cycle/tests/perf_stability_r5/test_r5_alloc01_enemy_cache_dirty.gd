extends RefCounted
## R5-ALLOC-01 Regressionstest (statisch / Source-Contains + Logik).
## Ziel: EnemyQueryCache.invalidate() darf den Cache NICHT mehr sofort resetten
## (super.invalidate() setzte _last_frame=-1 → voller O(N)-Rescan pro Gegner-Tod,
## bei Massentod O(N^2)), sondern setzt nur ein Dirty-Flag; _refresh() scannt
## dadurch maximal einmal pro Kill-Welle neu.
## Bewusst STATISCH: kein SceneTree/Autoload-Aufruf noetig — Source-Scan plus
## Instanz-Test von invalidate() (beruehrt weder Tree noch EventBus).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

const CACHE_PATH := "res://scripts/core/enemy_query_cache.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_invalidate_sets_flag_only_source()
	_test_refresh_checks_dirty_flag_source()
	_test_invalidate_behavior_no_frame_reset()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _read_source() -> String:
	var f := FileAccess.open(CACHE_PATH, FileAccess.READ)
	if f == null:
		return ""
	var src := f.get_as_text()
	f.close()
	return src


func _extract_func(src: String, header: String) -> String:
	var start := src.find(header)
	if start == -1:
		return ""
	var next_func := src.find("\nfunc ", start + 1)
	return src.substr(start, next_func - start if next_func != -1 else -1)


## Source-Contains: invalidate() darf kein super.invalidate() mehr rufen
## (das wuerde _last_frame resetten), muss stattdessen das Dirty-Flag setzen.
func _test_invalidate_sets_flag_only_source() -> void:
	var src := _read_source()
	_ok(not src.is_empty(), "enemy_query_cache.gd lesbar")
	if src.is_empty():
		return
	_ok(src.contains("var _dirty"), "Dirty-Flag-Variable muss existieren")
	var body := _extract_func(src, "func invalidate(")
	_ok(not body.is_empty(), "invalidate() gefunden")
	if body.is_empty():
		return
	_ok(not body.contains("super.invalidate()"),
		"invalidate() darf _last_frame nicht mehr via super.invalidate() resetten")
	_ok(body.contains("_dirty = true"),
		"invalidate() muss das Dirty-Flag setzen")


## Source-Contains: _refresh() muss das Dirty-Flag zusaetzlich zum Frame-Vergleich
## pruefen und nach dem Scan zuruecksetzen.
func _test_refresh_checks_dirty_flag_source() -> void:
	var src := _read_source()
	if src.is_empty():
		return
	var body := _extract_func(src, "func _refresh(")
	_ok(not body.is_empty(), "_refresh() gefunden")
	if body.is_empty():
		return
	_ok(body.contains("not _dirty"),
		"_refresh() muss das Dirty-Flag im Early-Return-Check beruecksichtigen")
	_ok(body.contains("_dirty = false"),
		"_refresh() muss das Dirty-Flag nach dem Scan zuruecksetzen")
	# Kill-Handler muss weiterhin invalidieren (Flag-Weg, nicht entfernt).
	var kill_body := _extract_func(src, "func _on_enemy_killed(")
	_ok(kill_body.contains("invalidate()"),
		"_on_enemy_killed() muss weiterhin invalidate() (Flag) aufrufen")


## Verhaltenstest ohne SceneTree: invalidate() setzt nur das Flag —
## _last_frame bleibt unangetastet (kein Sofort-Rescan-Trigger mehr),
## mehrfacher Aufruf (Massentod) bleibt idempotent.
func _test_invalidate_behavior_no_frame_reset() -> void:
	var script: GDScript = load(CACHE_PATH)
	_ok(script != null, "enemy_query_cache.gd ladbar")
	if script == null:
		return
	var cache: Node = script.new()
	cache.set("_last_frame", 42)
	cache.invalidate()
	cache.invalidate()
	cache.invalidate()
	_ok(bool(cache.get("_dirty")) == true,
		"invalidate() setzt das Dirty-Flag")
	_ok(int(cache.get("_last_frame")) == 42,
		"invalidate() laesst _last_frame unangetastet (kein Reset auf -1)")
	cache.free()

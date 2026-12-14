extends RefCounted
## R5-SPAWN-01 Regressionstest (statisch, Source-Contains-Muster).
## arena_main.gd (Office) darf eine Spawn-Welle NICHT mehr komplett in einem
## Frame instanziieren: _spawn_enemy_wave() legt nur noch die Wellengroesse in
## eine Warteschlange (_pending_wave_spawns), _drain_spawn_queue() baut sie mit
## einem Pro-Frame-Batch-Limit (MAX_SPAWNS_PER_FRAME) ab und wird zusaetzlich
## aus _process nachgezogen. Prueft das Verhaltensmuster per Source-Scan,
## keine Laufzeit-Autoload-Aufrufe (headless-safe).
## Lauf: godot --headless --path . --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_wave_spawns_queued_not_bursted()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_wave_spawns_queued_not_bursted() -> void:
	var path := "res://scripts/arena_main.gd"
	var f := FileAccess.open(path, FileAccess.READ)
	_ok(f != null, "arena_main.gd nicht lesbar")
	if f == null:
		return
	var src: String = f.get_as_text()
	f.close()

	# Warteschlangen-State + Batch-Limit muessen existieren.
	_ok(src.find("_pending_wave_spawns") != -1,
		"Rest-Warteschlange _pending_wave_spawns muss existieren")
	_ok(src.find("MAX_SPAWNS_PER_FRAME") != -1,
		"Pro-Frame-Batch-Limit MAX_SPAWNS_PER_FRAME muss existieren")

	# Funktionskoerper isolieren.
	var wave_start: int = src.find("func _spawn_enemy_wave(")
	var drain_start: int = src.find("func _drain_spawn_queue(")
	_ok(wave_start != -1 and drain_start != -1,
		"_spawn_enemy_wave und _drain_spawn_queue muessen beide existieren")
	if wave_start == -1 or drain_start == -1:
		return
	var wave_body: String = src.substr(wave_start, drain_start - wave_start) \
		if drain_start > wave_start else _func_body(src, wave_start)
	var drain_body: String = _func_body(src, drain_start)

	# _spawn_enemy_wave darf selbst NICHT mehr instanziieren (kein Burst im Tick-Frame),
	# nur noch die Warteschlange fuellen und den Drain anstossen.
	_ok(wave_body.find("instantiate(") == -1,
		"_spawn_enemy_wave darf nicht mehr direkt instanziieren (Burst-Spike)")
	_ok(wave_body.find("_pending_wave_spawns") != -1,
		"_spawn_enemy_wave muss die Wellengroesse in _pending_wave_spawns legen")

	# Der Drain macht die eigentlichen Spawns — aber batch-limitiert.
	_ok(drain_body.find("instantiate(") != -1,
		"_drain_spawn_queue muss die eigentliche Instanziierung enthalten")
	_ok(drain_body.find("MAX_SPAWNS_PER_FRAME") != -1,
		"_drain_spawn_queue muss das Pro-Frame-Limit MAX_SPAWNS_PER_FRAME anwenden")

	# Rest der Welle wird aus _process nachgezogen: mind. 2 Call-Sites von
	# _drain_spawn_queue() zusaetzlich zur Definition.
	var occurrences: int = src.count("_drain_spawn_queue()")
	_ok(occurrences >= 3,
		"_drain_spawn_queue() braucht Call-Sites in _spawn_enemy_wave UND _process (Definition + >=2 Calls, gefunden: %d)" % occurrences)


## Schneidet den Koerper einer Funktion ab `start` bis zur naechsten Top-Level-
## Funktionsdefinition (oder Dateiende) heraus.
func _func_body(src: String, start: int) -> String:
	var next_fn: int = src.find("\nfunc ", start + 1)
	if next_fn == -1:
		return src.substr(start, src.length() - start)
	return src.substr(start, next_fn - start)

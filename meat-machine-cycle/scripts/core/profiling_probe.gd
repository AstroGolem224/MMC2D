## ProfilingProbe — GD-REV P5.1 / GD-008.
## Opt-in Performance-Sampler für die Endgame-Profiling-Baseline. Loggt sekündlich Godot-
## Performance-Monitore (FPS, Frame-/Physics-Zeit, Node/Object-Count, Draw-Calls) + EventBus-Raten
## (weapon_fired = Projektil-Spawns/s, enemy_killed/s) als CSV unter user://profiling/.
##
## Default AUS → kein Overhead. Toggle: F9 (nur Debug-Build) oder start(scenario)/stop().
## KEINE Hot-Path-Edits (reine Beobachtung über Performance-API + EventBus).
## Autoload-Name: ProfilingProbe.
extends Node

const SAMPLE_INTERVAL: float = 1.0
const LOG_DIR: String = "user://profiling/"

var _active: bool = false
var _scenario: String = ""
var _accum: float = 0.0
var _fired: int = 0
var _killed: int = 0
var _peak_nodes: int = 0
var _samples: Array = []
var _file: FileAccess = null
var _run_t: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)


func _exit_tree() -> void:
	_disconnect_bus()
	if _file:
		_file.close()
		_file = null


func _on_weapon_fired(_w: Variant, _d: Variant) -> void:
	_fired += 1


func _on_enemy_killed(_e: Variant, _p: Variant) -> void:
	_killed += 1


func _connect_bus() -> void:
	if not EventBus:
		return
	if not EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.connect(_on_weapon_fired)
	if not EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.connect(_on_enemy_killed)


func _disconnect_bus() -> void:
	if not EventBus:
		return
	if EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)
	if EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.disconnect(_on_enemy_killed)


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build():
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F9:
		if _active:
			stop()
		else:
			start("manual")


func is_active() -> bool:
	return _active


## Startet eine Profiling-Session. scenario landet im Dateinamen + Report.
func start(scenario: String) -> void:
	if _active:
		return
	_scenario = scenario
	_accum = 0.0; _fired = 0; _killed = 0; _peak_nodes = 0; _run_t = 0.0
	_samples.clear()
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var path := LOG_DIR + "profile_%s.csv" % scenario
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file:
		_file.store_line(csv_header())
	_connect_bus()
	_active = true
	set_process(true)
	print("[ProfilingProbe] START '%s' → %s (F9 zum Stoppen)" % [scenario, path])


## Stoppt + schreibt Summary-Zeile. Gibt Pfad + Kurzauswertung aus.
func stop() -> void:
	if not _active:
		return
	_active = false
	set_process(false)
	_disconnect_bus()
	var s := summarize(_samples)
	if _file:
		_file.store_line("# SUMMARY " + JSON.stringify(s))
		_file.close()
		_file = null
	print("[ProfilingProbe] STOP '%s': %s" % [_scenario, JSON.stringify(s)])


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	_run_t += delta
	_accum += delta
	_peak_nodes = maxi(_peak_nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
	if _accum >= SAMPLE_INTERVAL:
		var row := {
			"t": snappedf(_run_t, 0.1),
			"frame_ms": snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01),
			"physics_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
			"fps": Performance.get_monitor(Performance.TIME_FPS),
			"peak_nodes": _peak_nodes,
			"object_count": int(Performance.get_monitor(Performance.OBJECT_COUNT)),
			"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			"fired": _fired,
			"killed": _killed,
		}
		_samples.append(row)
		if _file:
			_file.store_line(csv_row(row))
			_file.flush()
		_accum = 0.0; _fired = 0; _killed = 0; _peak_nodes = 0


# ── Reine Helfer (testbar) ───────────────────────────────────────────────────
static func csv_header() -> String:
	return "t,frame_ms,physics_ms,fps,peak_nodes,object_count,draw_calls,spawns,kills"


static func csv_row(r: Dictionary) -> String:
	return "%s,%s,%s,%s,%s,%s,%s,%s,%s" % [
		r.get("t", 0), r.get("frame_ms", 0), r.get("physics_ms", 0), r.get("fps", 0),
		r.get("peak_nodes", 0), r.get("object_count", 0), r.get("draw_calls", 0),
		r.get("fired", 0), r.get("killed", 0)]


## Aggregiert Sample-Zeilen. 1 Sample = 1 s (SAMPLE_INTERVAL).
static func summarize(samples: Array) -> Dictionary:
	var n := samples.size()
	if n == 0:
		return {"samples": 0, "avg_frame_ms": 0.0, "max_frame_ms": 0.0,
			"avg_physics_ms": 0.0, "max_physics_ms": 0.0, "min_fps": 0.0,
			"peak_nodes": 0, "total_fired": 0, "total_killed": 0, "avg_spawns_per_s": 0.0}
	var sum_ms := 0.0
	var max_ms := 0.0
	var sum_phys_ms := 0.0
	var max_phys_ms := 0.0
	var min_fps := INF
	var peak_nodes := 0
	var total_fired := 0
	var total_killed := 0
	for r in samples:
		var ms := float(r.get("frame_ms", 0.0))
		sum_ms += ms
		max_ms = maxf(max_ms, ms)
		var phys_ms := float(r.get("physics_ms", 0.0))
		sum_phys_ms += phys_ms
		max_phys_ms = maxf(max_phys_ms, phys_ms)
		min_fps = minf(min_fps, float(r.get("fps", 0.0)))
		peak_nodes = maxi(peak_nodes, int(r.get("peak_nodes", 0)))
		total_fired += int(r.get("fired", 0))
		total_killed += int(r.get("killed", 0))
	return {
		"samples": n,
		"avg_frame_ms": snappedf(sum_ms / n, 0.01),
		"max_frame_ms": snappedf(max_ms, 0.01),
		"avg_physics_ms": snappedf(sum_phys_ms / n, 0.01),
		"max_physics_ms": snappedf(max_phys_ms, 0.01),
		"min_fps": snappedf(min_fps, 0.1),
		"peak_nodes": peak_nodes,
		"total_fired": total_fired,
		"total_killed": total_killed,
		"avg_spawns_per_s": snappedf(float(total_fired) / n, 0.01),
	}

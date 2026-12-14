## bench_entity_density.gd — R5 Perf-Baseline: CPU-Kosten pro Entity-Dichte (headless).
##
## Misst Wandzeit pro Main-Loop-Iteration (= 1 Physics-Tick bei --fixed-fps 60)
## fuer N Gegner (office_drone, Melee-Trash mit StateMachine/Chase) und optional
## zusaetzliche Projektile. Fake-Player (CharacterBody2D in Gruppe "player") kreist
## langsam, damit der Schwarm dauerhaft in Bewegung bleibt (Chase + Enemy-Enemy-
## Kollisionen = repraesentative Last).
##
## Lauf (WICHTIG: --fixed-fps entkoppelt von Echtzeit → Frame-Wandzeit = Rechenkosten):
##   timeout 240 godot --headless --fixed-fps 60 --path meat-machine-cycle \
##     --script res://tests/perf_stability_r5/bench_entity_density.gd
##
## Muster wie tests/perf_stability_r3/run_tests.gd: Setup erst im ersten _process-
## Frame (Autoloads registriert), statisch, quittet selbststaendig.
extends SceneTree

const ENEMY_SCENE_PATH := "res://scenes/enemies/01_office/office_drone.tscn"
const PROJ_SCENE_PATH := "res://scenes/weapons/enemy_projectile.tscn"
const WARMUP_FRAMES := 60
const MEASURE_FRAMES := 300
const FLUSH_FRAMES := 20

## Phasen: {n: Gegneranzahl, p: Projektilanzahl}
const PHASES := [
	{"n": 0, "p": 0},
	{"n": 60, "p": 0},
	{"n": 120, "p": 0},
	{"n": 240, "p": 0},
	{"n": 480, "p": 0},
	{"n": 120, "p": 200},
]

var _booted := false
var _world: Node2D
var _player: CharacterBody2D
var _enemy_scene: PackedScene
var _proj_scene: PackedScene

var _phase_idx := -1
var _state := "idle"          # spawn -> warmup -> measure -> flush
var _frames := 0
var _last_usec := 0
var _wall_samples: PackedFloat64Array = PackedFloat64Array()
var _phys_samples: PackedFloat64Array = PackedFloat64Array()
var _orbit_t := 0.0
var _rng := RandomNumberGenerator.new()
var _results: Array = []


func _process(_delta: float) -> bool:
	if not _booted:
		_booted = true
		_rng.seed = 0xC0FFEE
		_enemy_scene = load(ENEMY_SCENE_PATH)
		_proj_scene = load(PROJ_SCENE_PATH)
		if _enemy_scene == null:
			push_error("BENCH: Gegner-Szene nicht ladbar: " + ENEMY_SCENE_PATH)
			quit(2)
			return true
		_world = Node2D.new()
		_world.name = "BenchWorld"
		root.add_child(_world)
		_player = CharacterBody2D.new()
		_player.name = "FakePlayer"
		_player.add_to_group("player")
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = 14.0
		col.shape = shape
		_player.add_child(col)
		_player.collision_layer = 2
		_player.collision_mask = 1
		_world.add_child(_player)
		_player.position = Vector2.ZERO
		print("BENCH: Setup ok — Godot %s, Physics %d tps" % [
			Engine.get_version_info().get("string", "?"), Engine.physics_ticks_per_second])
		_phase_idx = -1
		_advance_phase()
	return false


func _physics_process(_delta: float) -> bool:
	if not _booted or _state == "idle":
		return false
	var now := Time.get_ticks_usec()
	# Fake-Player kreisen lassen (Radius 150, ~0.15 Umdrehung/s) — haelt Chase aktiv.
	_orbit_t += 1.0 / 60.0
	_player.position = Vector2(150, 0).rotated(_orbit_t * TAU * 0.15)

	match _state:
		"spawn":
			_spawn_phase_entities()
			_state = "warmup"
			_frames = 0
			_last_usec = 0
		"warmup":
			_frames += 1
			if _frames >= WARMUP_FRAMES:
				_state = "measure"
				_wall_samples = PackedFloat64Array()
				_phys_samples = PackedFloat64Array()
				_last_usec = 0
		"measure":
			if _last_usec > 0:
				_wall_samples.append(float(now - _last_usec) / 1000.0)  # ms
				_phys_samples.append(
					Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0)
			_last_usec = Time.get_ticks_usec()
			if _wall_samples.size() >= MEASURE_FRAMES:
				_report_phase()
				_teardown_phase()
				_state = "flush"
				_frames = 0
		"flush":
			_frames += 1
			if _frames >= FLUSH_FRAMES:
				_advance_phase()
	return false


func _advance_phase() -> void:
	_phase_idx += 1
	if _phase_idx >= PHASES.size():
		_finish()
		return
	_state = "spawn"


func _spawn_phase_entities() -> void:
	var ph: Dictionary = PHASES[_phase_idx]
	var n: int = ph["n"]
	var p: int = ph["p"]
	for i in n:
		var e: Node2D = _enemy_scene.instantiate()
		# Ring 150..700 px um den Player-Orbit — Mix aus Idle-Annaeherung und Chase.
		var ang := _rng.randf() * TAU
		var dist := _rng.randf_range(150.0, 700.0)
		e.position = Vector2(dist, 0).rotated(ang)
		_world.add_child(e)
	if p > 0 and _proj_scene:
		for i in p:
			var pr: Node2D = _proj_scene.instantiate()
			pr.set("max_distance", 1.0e12)  # nie despawnen waehrend der Messung
			pr.position = Vector2(_rng.randf_range(-300, 300), _rng.randf_range(-300, 300))
			_world.add_child(pr)
			if pr.has_method("launch"):
				pr.launch(Vector2.RIGHT.rotated(_rng.randf() * TAU), 5.0, 250.0)
	print("BENCH: Phase %d gestartet — %d Gegner, %d Projektile (Nodes im Tree: %d)" % [
		_phase_idx, n, p, root.get_child_count() + _count_nodes(root)])


func _count_nodes(node: Node) -> int:
	var c := node.get_child_count()
	for ch in node.get_children():
		c += _count_nodes(ch)
	return c


func _report_phase() -> void:
	var ph: Dictionary = PHASES[_phase_idx]
	var stats := _stats(_wall_samples)
	var pstats := _stats(_phys_samples)
	var line := "PHASE n=%d p=%d | wall ms/frame avg=%.3f med=%.3f p95=%.3f max=%.3f | physics-cb ms avg=%.3f max=%.3f | samples=%d orphans=%d" % [
		ph["n"], ph["p"],
		stats.avg, stats.med, stats.p95, stats.max,
		pstats.avg, pstats.max,
		_wall_samples.size(),
		int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
	]
	print(line)
	_results.append({"n": ph["n"], "p": ph["p"], "stats": stats, "pstats": pstats})


func _stats(samples: PackedFloat64Array) -> Dictionary:
	if samples.is_empty():
		return {"avg": 0.0, "med": 0.0, "p95": 0.0, "max": 0.0}
	var sorted := samples.duplicate()
	sorted.sort()
	var sum := 0.0
	for s in sorted:
		sum += s
	return {
		"avg": sum / sorted.size(),
		"med": sorted[sorted.size() / 2],
		"p95": sorted[int(floor(sorted.size() * 0.95))],
		"max": sorted[sorted.size() - 1],
	}


func _teardown_phase() -> void:
	for ch in _world.get_children():
		if ch != _player:
			ch.queue_free()


func _finish() -> void:
	print("BENCH: fertig — %d Phasen." % _results.size())
	quit(0)

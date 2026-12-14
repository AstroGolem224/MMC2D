extends RefCounted
## R3-Delta-Audit Regressionstests (Logik-Helfer).
## Bewusst STATISCH / Pure-Function — kein Laufzeit-Autoload, kein gebauter SceneTree noetig.
## RED vor den Fixes (SceneHelper + WaveArenaMain.scale_cap fehlen), GRUEN danach.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r3/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_scene_helper_null_tree_guard()
	_test_scale_cap_math()
	_test_xpgem_pool_robustness()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── R3 Bugfix: XP-Gem-Pool darf nie freed/doppelte Refs enthalten ────────────
## Regress für die Debugger-Fehler "acquire: Trying to assign invalid previously freed
## instance" + "_spawn_gems: global_position auf Nil". Ursache: Doppel-Release dupliziert
## den Pool, ein späteres free() hinterlässt eine freed instance im Pool.
func _test_xpgem_pool_robustness() -> void:
	var scene: PackedScene = load("res://scenes/pickups/xp_gem.tscn")
	_ok(scene != null, "xp_gem.tscn ladbar")
	if scene == null:
		return
	XPGem.clear_pool()
	var g: XPGem = XPGem.acquire(XPGem.GemSize.SMALL, scene)
	_ok(is_instance_valid(g), "acquire liefert valides Gem")
	g.release_to_pool()
	g.release_to_pool()  # Doppel-Release
	_ok(XPGem._pool.size() == 1, "Doppel-Release dupliziert den Pool NICHT (size==1, war %d)" % XPGem._pool.size())
	g.free()  # PREDELETE muss die Referenz aus dem Pool nehmen
	_ok(XPGem._pool.size() == 0, "PREDELETE entfernt das gefreete Gem aus dem Pool (size==0, war %d)" % XPGem._pool.size())
	var g2: XPGem = XPGem.acquire(XPGem.GemSize.SMALL, scene)
	_ok(is_instance_valid(g2), "acquire nach free eines gepoolten Gems liefert valides (nicht-freed) Gem")
	if is_instance_valid(g2):
		g2.free()
	XPGem.clear_pool()


# ── R3-STAB-01: SceneHelper.spawn_into_scene Null-Guard ──────────────────────
## Bei null tree (≡ null current_scene) darf NICHT add_child gerufen werden:
## false zurueck + child wird freigegeben (Crash-Klasse-Schutz).
func _test_scene_helper_null_tree_guard() -> void:
	var SH: GDScript = load("res://scripts/core/scene_helper.gd")
	_ok(SH != null, "scripts/core/scene_helper.gd fehlt (class_name SceneHelper)")
	if SH == null:
		return
	var child := Node.new()
	var r: bool = SH.spawn_into_scene(null, child)
	_ok(r == false, "spawn_into_scene(null, child) muss false liefern (Guard)")
	_ok(is_instance_valid(child) and child.is_queued_for_deletion(),
		"spawn_into_scene(null, child) muss das child queue_free'n")
	# kein manuelles free() — child ist bereits queued; der Runner flusht die Frames.


# ── R3-LOW-01: WaveArenaMain.scale_cap Density-Mathe ─────────────────────────
## maxi(1, round(base*scale)) — ABER base<=0 bedeutet "kein Cap/unlimited" und MUSS 0 bleiben.
func _test_scale_cap_math() -> void:
	var W: GDScript = load("res://scripts/rooms/wave_arena_main.gd")
	_ok(W != null, "wave_arena_main.gd fehlt")
	if W == null:
		return
	_ok(W.scale_cap(75, 0.8) == 60, "scale_cap(75, 0.8) muss 60 sein, war %s" % str(W.scale_cap(75, 0.8)))
	_ok(W.scale_cap(90, 0.8) == 72, "scale_cap(90, 0.8) muss 72 sein, war %s" % str(W.scale_cap(90, 0.8)))
	_ok(W.scale_cap(45, 1.0) == 45, "scale_cap(45, 1.0) muss 45 sein (HIGH unveraendert)")
	_ok(W.scale_cap(0, 0.8) == 0, "scale_cap(0, 0.8) muss 0 bleiben (0 = unlimited)")
	_ok(W.scale_cap(1, 0.0) == 1, "scale_cap(1, 0.0) muss 1 sein (maxi-Guard, nie 0 bei positivem base)")

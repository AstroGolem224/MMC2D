extends RefCounted
## R5-PHYS-01: Enemy-Enemy-Broadphase-Fix — zwei Teile:
##  1) Separation-Steering in enemy_base.gd ersetzt die physische Enemy-Enemy-Kollision
##     (Trash-Gegner stossen sich sonst nicht mehr ab und stapeln).
##  2) collision_mask der Trash-Gegner-Szenen 5 -> 1 (nur World, kein EnemyBody mehr).
## Bosse/Elites bleiben unveraendert (mask=5, kein Steering-Opt-in noetig).
## Statisch / Source-Contains + Stichproben-.tscn-Grep. Kein Laufzeit-Autoload, kein
## gebauter SceneTree noetig — keine fragilen Literal-Erwartungen (prueft Vorhandensein
## der Mechanik, nicht exakte Tuning-Zahlen).
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_separation_steering_present_in_enemy_base()
	_test_separation_excludes_boss_and_elite()
	_test_separation_has_scan_and_stagger_caps()
	_test_trash_scenes_have_mask_world_only()
	_test_boss_scenes_unchanged_mask()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	var src := f.get_as_text()
	f.close()
	return src


## enemy_base.gd muss das Separation-Steering implementieren und es NACH move_and_slide()
## desselben Ticks anwenden (process_physics_priority-Reihenfolge), nicht nur deklarieren.
func _test_separation_steering_present_in_enemy_base() -> void:
	var path := "res://scripts/enemies/enemy_base.gd"
	var src := _read(path)
	_ok(src != "", "enemy_base.gd nicht lesbar")
	if src == "":
		return
	_ok(src.contains("func _apply_separation_steering("),
		"enemy_base.gd: _apply_separation_steering() nicht gefunden")
	_ok(src.contains("_apply_separation_steering(delta)"),
		"enemy_base.gd: _apply_separation_steering() wird nicht aus _physics_process aufgerufen")
	_ok(src.contains("set_physics_process_priority("),
		"enemy_base.gd: process_physics_priority nicht gesetzt — Separation liefe sonst VOR dem State-Machine-move_and_slide() und wuerde ueberschrieben")
	_ok(src.contains("EnemyQueryCache.get_enemy_nodes_2d()"),
		"enemy_base.gd: Separation muss ueber EnemyQueryCache.get_enemy_nodes_2d() gehen (gecachter Snapshot, kein direkter get_nodes_in_group-Aufruf pro Gegner)")


## Bosse/Elites duerfen NICHT separiert werden (ihre Kollisionssituation bleibt
## unveraendert — mask=5, physische Kollision wie bisher).
func _test_separation_excludes_boss_and_elite() -> void:
	var path := "res://scripts/enemies/enemy_base.gd"
	var src := _read(path)
	if src == "":
		return
	_ok(src.contains("func _wants_separation_steering("),
		"enemy_base.gd: _wants_separation_steering() Gate fehlt")
	_ok(src.contains("is_in_group(\"boss\")") and src.contains("return false"),
		"enemy_base.gd: Separation-Gate muss Bosse ausschliessen")
	_ok(src.contains("enemy_data.is_elite"),
		"enemy_base.gd: Separation-Gate muss Elites (enemy_data.is_elite) ausschliessen")


## Division-durch-0-Guard + Kosten-Deckelung MUESSEN vorhanden sein (siehe
## .audit/2026-07-07/bench_after_phys01.md: ein naiver Voll-Scan pro Tick ohne Deckel
## war NACH dem Mask-Fix nachweislich langsamer als die Baseline).
func _test_separation_has_scan_and_stagger_caps() -> void:
	var path := "res://scripts/enemies/enemy_base.gd"
	var src := _read(path)
	if src == "":
		return
	_ok(src.contains("_SEPARATION_MAX_SCAN"),
		"enemy_base.gd: harte Scan-Obergrenze (_SEPARATION_MAX_SCAN) fehlt — sonst O(N^2)-artiger Voll-Scan bei geklumpten Gegnern")
	_ok(src.contains("_SEPARATION_STAGGER_TICKS"),
		"enemy_base.gd: Round-Robin-Stagger (_SEPARATION_STAGGER_TICKS) fehlt — amortisiert die Scankosten ueber mehrere Ticks")
	_ok(src.contains("is_finite(offset.x)") or src.contains("is_finite("),
		"enemy_base.gd: Separation-Offset braucht einen is_finite-Guard (NaN-Familie, Bug #42)")
	_ok(src.contains("dsq < 0.0001") or src.contains("Division-durch-0"),
		"enemy_base.gd: Division-durch-0-Guard bei identischen Positionen fehlt")


## Stichprobe: 3 Trash-Szenen muessen collision_mask=1 haben (World-only), keine 5 mehr.
func _test_trash_scenes_have_mask_world_only() -> void:
	var samples := [
		"res://scenes/enemies/01_office/office_drone.tscn",
		"res://scenes/enemies/06_recycling/pl_akten_zombie.tscn",
		"res://scenes/enemies/09_cloud/cl_krypto_miner.tscn",
	]
	for p: String in samples:
		var src := _read(p)
		_ok(src != "", "%s nicht lesbar" % p)
		if src == "":
			continue
		_ok(src.contains("collision_layer = 4\ncollision_mask = 1"),
			"%s: erwartet collision_layer=4/collision_mask=1 (Trash, World-only), Szene nicht wie erwartet umgestellt" % p)
		_ok(not src.contains("collision_mask = 5"),
			"%s: collision_mask=5 (EnemyBody) sollte fuer Trash entfernt sein" % p)


## Stichprobe: 2 Boss-Szenen (inkl. eine, die nur ueber Script add_to_group("boss")
## erkennbar ist, nicht ueber Dateinamen/statische Szenen-Gruppe) muessen UNVERAENDERT
## bei collision_mask=5 bleiben.
func _test_boss_scenes_unchanged_mask() -> void:
	var samples := [
		"res://scenes/enemies/03_ceo/merger_megalith_boss.tscn",
		"res://scenes/enemies/shared/fleischwolf_ki.tscn",  # add_to_group("boss") im Script, nicht im Dateinamen/Szenen-Gruppen-Tag
	]
	for p: String in samples:
		var src := _read(p)
		_ok(src != "", "%s nicht lesbar" % p)
		if src == "":
			continue
		_ok(src.contains("collision_layer = 4\ncollision_mask = 5"),
			"%s: Boss-Szene darf NICHT auf collision_mask=1 umgestellt worden sein" % p)

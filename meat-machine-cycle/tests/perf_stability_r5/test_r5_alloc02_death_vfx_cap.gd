extends RefCounted
## [R5-ALLOC-02] Death-VFX-Population-Cap (statischer Source-Check).
## Verhalten: _spawn_death_vfx zaehlt eine Gruppe (death_vfx) und skippt bei Ueberschreitung
## eines Caps das Instantiate — Bosse sind vom Cap ausgenommen; jede Instanz tritt der Gruppe bei.
## Bewusst STATISCH — kein Laufzeit-Autoload, kein SceneTree noetig (headless-safe).

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_death_vfx_cap()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_death_vfx_cap() -> void:
	var f := FileAccess.open("res://scripts/enemies/enemy_base.gd", FileAccess.READ)
	_ok(f != null, "enemy_base.gd lesbar")
	if f == null:
		return
	var src := f.get_as_text()

	# Cap-Infrastruktur vorhanden (Gruppe + Max-Konstante).
	_ok(src.contains("_DEATH_VFX_GROUP"), "Gruppen-Konstante _DEATH_VFX_GROUP fehlt")
	_ok(src.contains("_MAX_DEATH_VFX"), "Cap-Konstante _MAX_DEATH_VFX fehlt")

	# Auf den Funktionskoerper von _spawn_death_vfx eingrenzen.
	var start := src.find("func _spawn_death_vfx(")
	_ok(start >= 0, "_spawn_death_vfx() fehlt")
	if start < 0:
		return
	var end := src.find("\nfunc ", start + 1)
	var body := src.substr(start, (end - start) if end > start else -1)

	# Guard: Gruppen-Count gegen Cap VOR dem instantiate(), Bosse ausgenommen.
	var guard_pos := body.find("get_node_count_in_group(_DEATH_VFX_GROUP)")
	var inst_pos := body.find(".instantiate()")
	_ok(guard_pos >= 0, "Cap-Guard (get_node_count_in_group auf _DEATH_VFX_GROUP) fehlt in _spawn_death_vfx")
	_ok(inst_pos >= 0, "instantiate() fehlt in _spawn_death_vfx")
	_ok(guard_pos >= 0 and inst_pos >= 0 and guard_pos < inst_pos,
		"Cap-Guard muss VOR dem instantiate() greifen")
	var guard_line_start := body.rfind("\n", guard_pos) + 1
	var guard_line_end := body.find("\n", guard_pos)
	var guard_line := body.substr(guard_line_start, guard_line_end - guard_line_start)
	_ok(guard_line.contains("not is_boss"), "Boss-Ausnahme (not is_boss) fehlt im Cap-Guard")

	# Jede gespawnte Instanz muss der Gruppe beitreten, sonst zaehlt der Guard ins Leere.
	_ok(body.contains("add_to_group(_DEATH_VFX_GROUP)"),
		"gespawntes VFX tritt der Gruppe _DEATH_VFX_GROUP nicht bei")

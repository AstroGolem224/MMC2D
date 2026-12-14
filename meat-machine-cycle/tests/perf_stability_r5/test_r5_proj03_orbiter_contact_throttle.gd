extends RefCounted
## R5-PROJ-03: Orbiter-Kontakt-Checks (fallakte/schluesselband/spreadsheet) sind auf
## eine gemeinsame Tick-Rate gedrosselt statt jeden (Physics-)Frame get_overlapping_areas()
## + Decoration-Loop zu fahren. Bewusst STATISCH (Source-Contains auf Verhaltensmuster) —
## kein Laufzeit-Autoload noetig.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/perf_stability_r5/run_tests.gd

const _WEAPON_BASE := "res://scripts/weapons/weapon_base.gd"
const _ORBITERS: Array[String] = [
	"res://scripts/weapons/fallakte_weapon.gd",
	"res://scripts/weapons/schluesselband_weapon.gd",
	"res://scripts/weapons/spreadsheet_weapon.gd",
]

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


func run() -> Dictionary:
	_test_shared_tick_constant()
	_test_orbiters_throttled()
	_test_fallakte_reuses_containers()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── Gemeinsame Drossel-Konstante in der Basisklasse ──────────────────────────
func _test_shared_tick_constant() -> void:
	var src := FileAccess.get_file_as_string(_WEAPON_BASE)
	_ok(not src.is_empty(), "weapon_base.gd lesbar")
	_ok(src.contains("ORBIT_CONTACT_TICK_INTERVAL"),
		"weapon_base.gd definiert die gemeinsame Drossel-Konstante ORBIT_CONTACT_TICK_INTERVAL")


# ── Alle 3 Orbiter-Waffen nutzen Akkumulator + gemeinsame Rate ───────────────
func _test_orbiters_throttled() -> void:
	for path in _ORBITERS:
		var file := String(path).get_file()
		var src := FileAccess.get_file_as_string(path)
		_ok(not src.is_empty(), "%s lesbar" % file)
		if src.is_empty():
			continue
		_ok(src.contains("_contact_tick_accum"),
			"%s: Kontakt-Check nutzt Drossel-Akkumulator (_contact_tick_accum)" % file)
		_ok(src.contains("ORBIT_CONTACT_TICK_INTERVAL"),
			"%s: Drosselung nutzt die gemeinsame Basisklassen-Konstante" % file)
		# Akkumuliertes delta muss weitergereicht werden, damit Cooldowns korrekt ablaufen.
		_ok(src.contains("(_contact_tick_accum)"),
			"%s: gedrosselter Tick bekommt das akkumulierte delta uebergeben" % file)


# ── Fallakte: wiederverwendete Member-Container statt Alloc pro Aufruf ───────
func _test_fallakte_reuses_containers() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/weapons/fallakte_weapon.gd")
	if src.is_empty():
		return  # bereits oben als Failure erfasst
	_ok(src.contains("_expired_cache"),
		"fallakte_weapon.gd: expired-Liste als wiederverwendetes Member-Feld (_expired_cache)")
	_ok(src.contains("_hitboxes_cache"),
		"fallakte_weapon.gd: Hitbox-Liste als wiederverwendetes Member-Feld (_hitboxes_cache)")
	var sb := FileAccess.get_file_as_string("res://scripts/weapons/schluesselband_weapon.gd")
	_ok(sb.contains("_expired_cache"),
		"schluesselband_weapon.gd: Cooldown-Remove-Liste als wiederverwendetes Member-Feld (_expired_cache)")

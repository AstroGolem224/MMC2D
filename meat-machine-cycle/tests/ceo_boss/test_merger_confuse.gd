extends RefCounted
## CEO-Floor Boss 1 (Merger Megalith) — USB-CONFUSED-Freeze-Stall (2026-06-09).
##
## Stall: USB-Granate appliziert CONFUSED -> Merger.target = naechster Gegner.
## Merger absorbiert genau diesen (queue_free) -> target ungueltig -> _physics_process
## zeroed velocity, kein Re-Target -> Boss friert reglos hinter Schreibtisch-Clustern
## ein (z-sort), absorbiert weiter Trash (1.5%/s) -> stirbt nie -> _bosses_alive bleibt
## >0 -> kein Fortschritt. User-Symptom: "Boss unter Tiles, HP-Bar leer, lebt ewig".
##
## Fixes (Source-Contains, da Headless-Boot bei Autoloads haengt — s. reference_mmc_headless_tests):
##   A  Merger reacquired Ziel via _get_target() statt einzufrieren.
##   B  Merger in Gruppe "boss" (Off-Screen-Pfeil, Konsistenz).
##   C1 Absorption heilt nicht unter HP-Floor (fast-toter Boss bleibt killbar).
##   C2 Absorption frisst keine anderen Bosse (kein Counter-Tangle).
##   D  CONFUSED waehlt neues Ziel, wenn das aktuelle stirbt (Freeze-Klasse projektweit).
##   E  Bosse sind 100% confuse-immun (apply_effect skippt CONFUSED fuer Gruppe "boss").

const MERGER_PATH := "res://scripts/enemies/merger_megalith_boss.gd"
const STATUS_PATH := "res://scripts/components/status_effect_component.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	return "" if f == null else f.get_as_text()


func _func_body(src: String, signature: String) -> String:
	var start := src.find(signature)
	if start < 0:
		return ""
	var rest := src.substr(start + signature.length())
	var next_func := rest.find("\nfunc ")
	return rest if next_func < 0 else rest.substr(0, next_func)


func run() -> Dictionary:
	_test_merger_in_boss_group()
	_test_merger_no_freeze_reacquire()
	_test_absorb_hp_floor()
	_test_absorb_skips_bosses()
	_test_confuse_retarget_on_lost_target()
	_test_bosses_confuse_immune()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


## B
func _test_merger_in_boss_group() -> void:
	var ready := _func_body(_read(MERGER_PATH), "func _ready()")
	_ok(ready.contains("add_to_group(\"boss\")"),
		"merger _ready() muss add_to_group(\"boss\") aufrufen")


## A — Merger holt sich bei ungueltigem Ziel ein neues (kein velocity=0-Freeze).
func _test_merger_no_freeze_reacquire() -> void:
	var phys := _func_body(_read(MERGER_PATH), "func _physics_process(")
	_ok(phys != "", "merger _physics_process nicht gefunden")
	_ok(phys.contains("_get_target()"),
		"merger _physics_process muss _get_target() nutzen (Re-Target statt Freeze)")


## C1
func _test_absorb_hp_floor() -> void:
	var absorb := _func_body(_read(MERGER_PATH), "func _try_absorb_enemies()")
	_ok(absorb != "", "_try_absorb_enemies nicht gefunden")
	_ok(absorb.contains("ABSORB_MIN_HP_PCT"),
		"_try_absorb_enemies muss unter HP-Floor (ABSORB_MIN_HP_PCT) nicht mehr heilen")


## C2
func _test_absorb_skips_bosses() -> void:
	var absorb := _func_body(_read(MERGER_PATH), "func _try_absorb_enemies()")
	_ok(absorb.contains("is_in_group(\"boss\")"),
		"_try_absorb_enemies muss andere Bosse ueberspringen (is_in_group(\"boss\"))")


## D — generischer Confuse-Re-Target, wenn das verwirrte Ziel stirbt.
func _test_confuse_retarget_on_lost_target() -> void:
	var src := _read(STATUS_PATH)
	var proc := _func_body(src, "func _process(")
	_ok(proc.contains("_reconfuse_retarget"),
		"_process muss bei verlorenem CONFUSED-Ziel neu zielen (_reconfuse_retarget)")
	_ok(src.contains("func _reconfuse_retarget"),
		"Helper _reconfuse_retarget muss existieren")


## E — Bosse sind 100% confuse-immun.
func _test_bosses_confuse_immune() -> void:
	var apply := _func_body(_read(STATUS_PATH), "func apply_effect(")
	_ok(apply != "", "apply_effect nicht gefunden")
	_ok(apply.contains("is_in_group(\"boss\")"),
		"apply_effect muss CONFUSED fuer Gruppe \"boss\" blocken (confuse-immun)")

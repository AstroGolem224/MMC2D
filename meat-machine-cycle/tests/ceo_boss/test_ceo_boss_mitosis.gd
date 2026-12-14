extends RefCounted
## CEO-Floor Boss-Stall Regressions (2026-06-09).
## Boss 3 (reorg_committee_boss) teilt sich per Mitose in bis zu 4 Fragmente. Drei
## Defekte fuehrten zum Stall "geht nach Boss 3 nicht weiter":
##   1. reorg + board_member NICHT in Gruppe "boss" -> Boss-Pfeil-Indikator
##      (boss_indicator.gd) trackt Fragmente nicht -> kein Pfeil zum letzten
##      Fragment in der wandlosen Arena.
##   2. HEALER-Rolle heilt auch Fragmente (gen>0) 2%/s max_hp -> letztes kleines
##      Fragment heilt sich gegen schwache DPS unsterblich.
##   3. board_member-Klon wird nie via register_extra_boss beim Arena-Counter
##      angemeldet -> Klon zaehler-blind / kein Indikator.
##
## Autoload/scene-abhaengiger Boss-Code (EnemyBase._ready, EventBus, SFX) wird
## headless NICHT instanziiert (Boot haengt, siehe reference_mmc_headless_tests) —
## daher Source-Contains-Assertions wie in tests/server_boss.

const REORG_PATH := "res://scripts/enemies/reorg_committee_boss.gd"
const BOARD_PATH := "res://scripts/enemies/board_member_construct_boss.gd"

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()


## Schneidet den Quelltext einer Funktion bis zur naechsten top-level `func `.
func _func_body(src: String, signature: String) -> String:
	var start := src.find(signature)
	if start < 0:
		return ""
	var rest := src.substr(start + signature.length())
	var next_func := rest.find("\nfunc ")
	return rest if next_func < 0 else rest.substr(0, next_func)


func run() -> Dictionary:
	_test_reorg_in_boss_group()
	_test_reorg_healer_only_gen0()
	_test_board_in_boss_group()
	_test_board_clone_registered()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


## Fix 1a: Reorg tritt der "boss"-Gruppe bei -> Indikator-Safety-Net trackt Fragmente.
func _test_reorg_in_boss_group() -> void:
	var src := _read(REORG_PATH)
	_ok(src != "", "reorg-Quelle nicht lesbar")
	var ready := _func_body(src, "func _ready()")
	_ok(ready.contains("add_to_group(\"boss\")"),
		"reorg _ready() muss add_to_group(\"boss\") aufrufen (Indikator-Pfeil fuer Fragmente)")


## Fix 2: HEALER-Heal nur fuer das Original (gen0). Fragmente (gen>0) heilen NICHT.
func _test_reorg_healer_only_gen0() -> void:
	var src := _read(REORG_PATH)
	var healer := _func_body(src, "func _process_healer(")
	_ok(healer != "", "_process_healer nicht gefunden")
	_ok(healer.contains("heal("),
		"_process_healer soll weiterhin heal() enthalten (gen0)")
	_ok(healer.contains("_gen == 0"),
		"_process_healer muss heal() auf _gen == 0 gaten (kein unsterbliches Fragment)")


## Fix 1b: board_member tritt ebenfalls der "boss"-Gruppe bei (Original + Klon).
func _test_board_in_boss_group() -> void:
	var src := _read(BOARD_PATH)
	_ok(src != "", "board_member-Quelle nicht lesbar")
	var ready := _func_body(src, "func _ready()")
	_ok(ready.contains("add_to_group(\"boss\")"),
		"board_member _ready() muss add_to_group(\"boss\") aufrufen")


## Fix 3: board_member-Klon wird beim Arena-Boss-Counter registriert.
func _test_board_clone_registered() -> void:
	var src := _read(BOARD_PATH)
	var spawn := _func_body(src, "func _deferred_spawn_clone(")
	_ok(spawn != "", "_deferred_spawn_clone nicht gefunden")
	_ok(spawn.contains("register_extra_boss"),
		"_deferred_spawn_clone muss den Klon via register_extra_boss anmelden")

## Round-Trip-, Integritäts- & Determinismus-Tests der SaveTransfer-Kernlogik (SAVE-T1).
## Rein & autoload-frei — headless im --script-Modus.
## (Die Disk-/Reset-Methoden von MetaProgression hängen an Autoloads und werden
##  in der manuellen Integrations-Checkliste T7 verifiziert.)
extends RefCounted

const SaveTransfer := preload("res://scripts/core/save_transfer.gd")
const SAVE_VERSION := 8

var _passed := 0
var _failed := 0
var _failures: Array = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failed += 1
		_failures.append(msg)


func _make_payload(coins: int, kills: int, chars: Array) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("meta", "meat_coins", coins)
	cfg.set_value("meta", "unlocked_characters", chars)
	cfg.set_value("meta", "unlocked_weapons", [])
	cfg.set_value("meta", "runs_completed", 3)
	cfg.set_value("highscores", "best_kills", kills)
	cfg.set_value("highscores", "best_level", 7)
	cfg.set_value("highscores", "best_damage", 0.0)
	cfg.set_value("lifetime", "total_kills", 123)
	cfg.set_value("lifetime", "ncpf_earned_total", 0)
	cfg.set_value("artefakte", "notfallkoffer", false)
	cfg.set_value("artefakte", "sicherheitsausweis", false)
	cfg.set_value("artefakte", "ueberstunden_chip", false)
	cfg.set_value("artefakte", "magnet_implantat", false)
	cfg.set_value("integrity", "checksum", SaveTransfer.compute_integrity_checksum(
		kills, 7, 0, 3, 123, 0, coins, chars.size(), 0, 0))
	return cfg


func run() -> Dictionary:
	_passed = 0
	_failed = 0
	_failures = []

	# 1) Werte überstehen den Round-Trip verlustfrei.
	var text := SaveTransfer.build_export_text(_make_payload(7777, 250, ["klaus", "roxy", "unit_404"]), SAVE_VERSION, "0.4.0")
	var parsed := SaveTransfer.parse_import(text, SAVE_VERSION)
	_ok(int(parsed["code"]) == SaveTransfer.ImportResult.OK, "round-trip OK (got %s)" % parsed["code"])
	if int(parsed["code"]) == SaveTransfer.ImportResult.OK:
		var payload: ConfigFile = parsed["payload_cfg"]
		_ok(int(payload.get_value("meta", "meat_coins", -1)) == 7777, "coins survive (got %s)" % payload.get_value("meta", "meat_coins", -1))
		_ok(int(payload.get_value("highscores", "best_kills", -1)) == 250, "best_kills survive")
		var chars: Array = payload.get_value("meta", "unlocked_characters", [])
		_ok("unit_404" in chars, "unlock survives round-trip")
		_ok(not payload.has_section(SaveTransfer.EXPORT_SECTION), "payload has no [mmc_export] section")

	# 2) Meta-Header wird korrekt zurückgegeben.
	var meta: Dictionary = parsed["meta"]
	_ok(int(meta.get("save_version", -1)) == SAVE_VERSION, "meta.save_version correct")
	_ok(str(meta.get("app_version", "")) == "0.4.0", "meta.app_version correct")

	# 3) verify_integrity: korrekte Checksum -> true, manipuliert -> false.
	var good := _make_payload(100, 10, ["klaus"])
	_ok(SaveTransfer.verify_integrity(good), "valid integrity checksum verifies true")
	good.set_value("meta", "meat_coins", 50000)  # ohne Checksum-Update
	_ok(not SaveTransfer.verify_integrity(good), "tampered integrity verifies false")

	# 4) Alte Saves ohne [integrity] checksum werden akzeptiert (Migrationspfad).
	var legacy := ConfigFile.new()
	legacy.set_value("meta", "meat_coins", 5)
	_ok(SaveTransfer.verify_integrity(legacy), "legacy save without checksum accepted")

	# 5) canonical_payload_string ist deterministisch & ignoriert [mmc_export].
	var p := _make_payload(42, 4, ["klaus", "roxy"])
	var canon_a := SaveTransfer.canonical_payload_string(p)
	p.set_value(SaveTransfer.EXPORT_SECTION, "magic", "X")  # Header darf Canon nicht ändern
	var canon_b := SaveTransfer.canonical_payload_string(p)
	_ok(canon_a == canon_b, "canonical string ignores [mmc_export] section")

	return {"passed": _passed, "failed": _failed, "failures": _failures}

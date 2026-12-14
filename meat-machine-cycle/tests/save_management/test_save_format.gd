## Format- & Validierungstests für das .mmcsave-Export-Format (SAVE-T2).
## Testet die reine, autoload-freie SaveTransfer-Logik — headless im --script-Modus.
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


## Baut eine gültige Payload-ConfigFile mit passender [integrity]-Checksum.
func _make_payload(coins: int, kills: int) -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", SAVE_VERSION)
	cfg.set_value("meta", "meat_coins", coins)
	cfg.set_value("meta", "unlocked_characters", ["klaus", "roxy"])
	cfg.set_value("meta", "unlocked_weapons", [])
	cfg.set_value("meta", "runs_completed", 9)
	cfg.set_value("highscores", "best_kills", kills)
	cfg.set_value("highscores", "best_level", 12)
	cfg.set_value("highscores", "best_damage", 0.0)
	cfg.set_value("lifetime", "total_kills", 999)
	cfg.set_value("lifetime", "ncpf_earned_total", 0)
	cfg.set_value("artefakte", "notfallkoffer", true)
	cfg.set_value("artefakte", "sicherheitsausweis", false)
	cfg.set_value("artefakte", "ueberstunden_chip", false)
	cfg.set_value("artefakte", "magnet_implantat", false)
	# Bits: nur notfallkoffer -> 1; char_cnt=2, wpn_cnt=0
	cfg.set_value("integrity", "checksum", SaveTransfer.compute_integrity_checksum(
		kills, 12, 0, 9, 999, 0, coins, 2, 0, 1))
	return cfg


func run() -> Dictionary:
	_passed = 0
	_failed = 0
	_failures = []

	var valid_text := SaveTransfer.build_export_text(_make_payload(4200, 137), SAVE_VERSION, "0.4.0")

	# 1) Gültiger Round-Trip.
	var parsed := SaveTransfer.parse_import(valid_text, SAVE_VERSION)
	_ok(int(parsed["code"]) == SaveTransfer.ImportResult.OK, "valid round-trip -> OK (got %s)" % parsed["code"])

	# 2) Magic vorhanden, kein Header -> BAD_MAGIC.
	var no_magic := _make_payload(1, 1).encode_to_text()
	_ok(int(SaveTransfer.parse_import(no_magic, SAVE_VERSION)["code"]) == SaveTransfer.ImportResult.BAD_MAGIC,
		"payload without [mmc_export] -> BAD_MAGIC")

	# 3) Neuere save_version -> VERSION_TOO_NEW (Payload-Checksum bleibt gültig).
	var newer := ConfigFile.new(); newer.parse(valid_text)
	newer.set_value(SaveTransfer.EXPORT_SECTION, "save_version", SAVE_VERSION + 1)
	_ok(int(SaveTransfer.parse_import(newer.encode_to_text(), SAVE_VERSION)["code"]) == SaveTransfer.ImportResult.VERSION_TOO_NEW,
		"save_version > current -> VERSION_TOO_NEW")

	# 3b) Ältere save_version wird akzeptiert.
	var older := ConfigFile.new(); older.parse(valid_text)
	older.set_value(SaveTransfer.EXPORT_SECTION, "save_version", SAVE_VERSION - 1)
	# Payload-Checksum unberührt (Header zählt nicht), Integrity unberührt -> OK
	_ok(int(SaveTransfer.parse_import(older.encode_to_text(), SAVE_VERSION)["code"]) == SaveTransfer.ImportResult.OK,
		"older save_version accepted -> OK")

	# 4) Manipulierter Payload OHNE Checksum-Update -> CHECKSUM_MISMATCH.
	var tampered := ConfigFile.new(); tampered.parse(valid_text)
	tampered.set_value("meta", "meat_coins", 999999)
	_ok(int(SaveTransfer.parse_import(tampered.encode_to_text(), SAVE_VERSION)["code"]) == SaveTransfer.ImportResult.CHECKSUM_MISMATCH,
		"tampered payload, stale envelope checksum -> CHECKSUM_MISMATCH")

	# 5) Manipuliert MIT korrigierter Envelope-Checksum -> INTEGRITY_FAILED (Anti-Tamper Ebene 2).
	var tampered2 := ConfigFile.new(); tampered2.parse(valid_text)
	tampered2.set_value("meta", "meat_coins", 999999)
	tampered2.set_value(SaveTransfer.EXPORT_SECTION, "payload_checksum",
		str(SaveTransfer.canonical_payload_string(tampered2).hash()))
	_ok(int(SaveTransfer.parse_import(tampered2.encode_to_text(), SAVE_VERSION)["code"]) == SaveTransfer.ImportResult.INTEGRITY_FAILED,
		"tampered payload, fixed envelope checksum -> INTEGRITY_FAILED")

	# 6) Müll-Text -> READ_FAILED oder BAD_MAGIC (kein Crash).
	var garbage := int(SaveTransfer.parse_import("%%% not a config ][ @@@", SAVE_VERSION)["code"])
	_ok(garbage == SaveTransfer.ImportResult.READ_FAILED or garbage == SaveTransfer.ImportResult.BAD_MAGIC,
		"garbage input rejected without crash (got %s)" % garbage)

	# 7) Payload-Checksum stabil über wiederholte Exports (Idempotenz).
	var t1 := SaveTransfer.build_export_text(_make_payload(50, 5), SAVE_VERSION, "0.4.0")
	var t2 := SaveTransfer.build_export_text(_make_payload(50, 5), SAVE_VERSION, "0.4.0")
	var c1 := ConfigFile.new(); c1.parse(t1)
	var c2 := ConfigFile.new(); c2.parse(t2)
	_ok(str(c1.get_value(SaveTransfer.EXPORT_SECTION, "payload_checksum", "x")) ==
		str(c2.get_value(SaveTransfer.EXPORT_SECTION, "payload_checksum", "y")),
		"payload_checksum stable across identical exports")

	return {"passed": _passed, "failed": _failed, "failures": _failures}

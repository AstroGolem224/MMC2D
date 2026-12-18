## SaveTransfer — reine, autoload-freie Kern-Logik für Export/Import des Spielstands.
## (Feature SAVE 2026-06-04.) Bewusst OHNE Referenzen auf Autoload-Singletons
## (EventBus, SteamManager, …), damit die Format-, Checksum- & Integritäts-Logik
## headless im --script-Modus testbar ist. MetaProgression delegiert hierher.
##
## .mmcsave-Format: ConfigFile mit allen Save-Sektionen (+ [integrity]) plus
## einem [mmc_export]-Header. Zwei-Ebenen-Integrität:
##   1) Envelope-Checksum (payload_checksum) — erkennt Transport-Korruption.
##   2) [integrity] checksum — bestehende Anti-Tamper-Prüfsumme der Gameplay-Werte.
extends RefCounted

const EXPORT_MAGIC: String = "MMC_SAVE_EXPORT"
const EXPORT_FORMAT_VERSION: int = 1
const EXPORT_SECTION: String = "mmc_export"
const INTEGRITY_SALT: String = "MMC_S4V3_INT3GR1TY_2026"

enum ExportResult { OK, NO_SAVE, WRITE_FAILED }
enum ImportResult {
	OK, FILE_NOT_FOUND, READ_FAILED, BAD_MAGIC, VERSION_TOO_NEW,
	CHECKSUM_MISMATCH, INTEGRITY_FAILED, WRITE_FAILED,
}


## Deterministische, encode-reihenfolge-unabhängige Repräsentation aller
## Payload-Sektionen (ohne [mmc_export]). Basis für die Envelope-Checksum.
static func canonical_payload_string(cfg: ConfigFile) -> String:
	var parts := PackedStringArray()
	var sections := Array(cfg.get_sections())
	sections.sort()
	for section: String in sections:
		if section == EXPORT_SECTION:
			continue
		var keys := Array(cfg.get_section_keys(section))
		keys.sort()
		for key: String in keys:
			parts.append("%s.%s=%s" % [section, key, var_to_str(cfg.get_value(section, key))])
	return "\n".join(parts)


## Anti-Tamper-Checksum über gameplay-kritische Roh-Felder (gesalzen).
## MUSS exakt mit MetaProgression's Save-Algorithmus übereinstimmen.
static func compute_integrity_checksum(
		bk: int, bl: int, bd: int, rc: int, tk: int, ncpf: int,
		mc: int, char_cnt: int, wpn_cnt: int, artefakte_bits: int) -> String:
	var payload := "%d|%d|%d|%d|%d|%d|%d|%d|%d|%d|%s" % [
		bk, bl, bd, rc, tk, ncpf, mc, char_cnt, wpn_cnt, artefakte_bits,
		INTEGRITY_SALT,
	]
	return str(payload.hash())


## Prüft die [integrity]-Checksum eines Payload-ConfigFile (member-unabhängig).
## Alte Saves ohne Checksum werden akzeptiert (Migrationspfad).
static func verify_integrity(cfg: ConfigFile) -> bool:
	var stored: String = str(cfg.get_value("integrity", "checksum", ""))
	if stored.is_empty():
		return true
	var chars: Variant = cfg.get_value("meta", "unlocked_characters", ["klaus"])
	var char_cnt: int = chars.size() if chars is Array else 1
	var weapons: Variant = cfg.get_value("meta", "unlocked_weapons", [])
	var wpn_cnt: int = weapons.size() if weapons is Array else 0
	var artefakte_bits: int = (
		(1 if bool(cfg.get_value("artefakte", "notfallkoffer", false)) else 0) |
		(2 if bool(cfg.get_value("artefakte", "sicherheitsausweis", false)) else 0) |
		(4 if bool(cfg.get_value("artefakte", "ueberstunden_chip", false)) else 0) |
		(8 if bool(cfg.get_value("artefakte", "magnet_implantat", false)) else 0)
	)
	var raw_bd: float = float(cfg.get_value("highscores", "best_damage", 0.0))
	if not is_finite(raw_bd):
		return false
	var expected := compute_integrity_checksum(
		int(cfg.get_value("highscores", "best_kills", 0)),
		int(cfg.get_value("highscores", "best_level", 1)),
		int(raw_bd),
		int(cfg.get_value("meta", "runs_completed", 0)),
		int(cfg.get_value("lifetime", "total_kills", 0)),
		int(cfg.get_value("lifetime", "ncpf_earned_total", 0)),
		int(cfg.get_value("meta", "meat_coins", 0)),
		char_cnt, wpn_cnt, artefakte_bits
	)
	return stored == expected


## Baut den vollständigen .mmcsave-Text aus einer fertigen Payload-ConfigFile
## (alle Save-Sektionen + [integrity] bereits gesetzt). Fügt den [mmc_export]-Header an.
static func build_export_text(payload_cfg: ConfigFile, save_version: int, app_version: String) -> String:
	var checksum := str(canonical_payload_string(payload_cfg).hash())
	payload_cfg.set_value(EXPORT_SECTION, "magic", EXPORT_MAGIC)
	payload_cfg.set_value(EXPORT_SECTION, "export_format_version", EXPORT_FORMAT_VERSION)
	payload_cfg.set_value(EXPORT_SECTION, "game", "Meat Machine Cycle")
	payload_cfg.set_value(EXPORT_SECTION, "app_version", app_version)
	payload_cfg.set_value(EXPORT_SECTION, "save_version", save_version)
	payload_cfg.set_value(EXPORT_SECTION, "exported_at", Time.get_datetime_string_from_system(false, true))
	payload_cfg.set_value(EXPORT_SECTION, "exported_at_unix", int(Time.get_unix_time_from_system()))
	payload_cfg.set_value(EXPORT_SECTION, "payload_checksum", checksum)
	return payload_cfg.encode_to_text()


## Parst & validiert .mmcsave-Text. Reine Funktion (kein Disk-IO).
## Rückgabe: { "code": ImportResult, "payload_cfg": ConfigFile|null, "meta": Dictionary }
static func parse_import(text: String, current_save_version: int) -> Dictionary:
	var cfg := ConfigFile.new()
	if cfg.parse(text) != OK:
		return {"code": ImportResult.READ_FAILED, "payload_cfg": null, "meta": {}}
	if str(cfg.get_value(EXPORT_SECTION, "magic", "")) != EXPORT_MAGIC:
		return {"code": ImportResult.BAD_MAGIC, "payload_cfg": null, "meta": {}}
	var export_fmt := int(cfg.get_value(EXPORT_SECTION, "export_format_version", 1))
	if export_fmt > EXPORT_FORMAT_VERSION:
		return {"code": ImportResult.VERSION_TOO_NEW, "payload_cfg": null, "meta": {"export_format_version": export_fmt}}
	var save_version := int(cfg.get_value(EXPORT_SECTION, "save_version", 0))
	if save_version > current_save_version:
		return {"code": ImportResult.VERSION_TOO_NEW, "payload_cfg": null, "meta": {"save_version": save_version}}
	var stored_checksum := str(cfg.get_value(EXPORT_SECTION, "payload_checksum", ""))
	var actual_checksum := str(canonical_payload_string(cfg).hash())
	if stored_checksum != actual_checksum:
		return {"code": ImportResult.CHECKSUM_MISMATCH, "payload_cfg": null, "meta": {}}
	# Payload-cfg ohne Export-Header rekonstruieren.
	var payload := ConfigFile.new()
	payload.parse(text)
	payload.erase_section(EXPORT_SECTION)
	if not verify_integrity(payload):
		return {"code": ImportResult.INTEGRITY_FAILED, "payload_cfg": null, "meta": {}}
	var meta := {
		"save_version": save_version,
		"exported_at": str(cfg.get_value(EXPORT_SECTION, "exported_at", "")),
		"app_version": str(cfg.get_value(EXPORT_SECTION, "app_version", "")),
	}
	return {"code": ImportResult.OK, "payload_cfg": payload, "meta": meta}

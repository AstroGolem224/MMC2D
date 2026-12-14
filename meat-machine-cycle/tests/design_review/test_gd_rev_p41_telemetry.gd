extends RefCounted
## GD-REV-2026-06-01 Phase 4 — P4.1: Telemetry-Schema v2.
## Prüft Versionierung, Schema-Validator (Pflichtfelder je Eventtyp) und JSONL-Parsebarkeit.
## Telemetry hat keinen class_name (Autoload) → Zugriff über load() auf statische API.
## Lauf: bash tests/run_all.sh

const TELE := "res://scripts/core/telemetry.gd"

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_schema_version()
	_test_schema_has_event_types()
	_test_validate_complete_payloads()
	_test_validate_detects_missing_field()
	_test_jsonl_roundtrip()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_schema_version() -> void:
	var T = load(TELE)
	_ok(int(T.SCHEMA_VERSION) == 2, "SCHEMA_VERSION != 2 (%s)" % T.SCHEMA_VERSION)


func _test_schema_has_event_types() -> void:
	var T = load(TELE)
	var schema: Dictionary = T.SCHEMA
	# Die in GD-005 geforderten neuen Eventtypen müssen im Schema definiert sein.
	for et in ["run_start", "upgrade_offered", "upgrade_collected", "reroll",
			"map_node_selected", "shop_transaction", "reward_breakdown", "player_died"]:
		_ok(schema.has(et), "Schema kennt Eventtyp '%s' nicht" % et)


func _test_validate_complete_payloads() -> void:
	var T = load(TELE)
	var samples := {
		"run_start": {"run_id": 1, "character": "klaus", "difficulty": "Manager",
			"mode": "campaign", "arena_index": 0, "build": "0.13", "meta_bonuses": {}},
		"upgrade_offered": {"run_id": 1, "offered": [{"id": "koffein_basis", "rarity": 0}]},
		"upgrade_collected": {"run_id": 1, "upgrade_id": "koffein_basis", "rarity": 0},
		"reroll": {"run_id": 1},
		"map_node_selected": {"run_id": 1, "node_id": 3},
		"shop_transaction": {"action": "buy", "item_id": "notfallkoffer", "price": 750,
			"balance_before": 1000, "balance_after": 250},
		"reward_breakdown": {"run_id": 1, "outcome": "victory", "final_ncpfs": 100, "raw_meatcoins": 66},
		"player_died": {"run_id": 1, "death_source": "server_cloud_boss"},
	}
	for et in samples:
		var errors: Array = T.validate_event(et, samples[et])
		_ok(errors.is_empty(), "validate_event('%s', vollständig) meldet Fehler: %s" % [et, str(errors)])


func _test_validate_detects_missing_field() -> void:
	var T = load(TELE)
	# shop_transaction ohne price → Fehler erwartet.
	var errors: Array = T.validate_event("shop_transaction",
		{"action": "buy", "item_id": "x", "balance_before": 1, "balance_after": 0})
	_ok(not errors.is_empty(), "validate_event erkennt fehlendes Pflichtfeld 'price' nicht")
	# Unbekannter Eventtyp → Fehler.
	_ok(not T.validate_event("gibts_nicht", {}).is_empty(),
		"validate_event akzeptiert unbekannten Eventtyp")


func _test_jsonl_roundtrip() -> void:
	var T = load(TELE)
	var line := {"event": "run_start", "run_id": 7, "character": "roxy",
		"difficulty": "Exec", "mode": "arena", "arena_index": 4, "build": "0.13",
		"meta_bonuses": {"speed": 5.0}, "ts": 123.0}
	var s := JSON.stringify(line)
	var parsed: Variant = JSON.parse_string(s)
	_ok(typeof(parsed) == TYPE_DICTIONARY, "JSONL-Zeile nicht parsebar")
	if typeof(parsed) == TYPE_DICTIONARY:
		_ok(String(parsed.get("event", "")) == "run_start", "Roundtrip verlor 'event'")
		_ok(T.validate_event("run_start", parsed).is_empty(),
			"Geparste run_start-Zeile erfüllt Schema nicht: %s" % str(T.validate_event("run_start", parsed)))

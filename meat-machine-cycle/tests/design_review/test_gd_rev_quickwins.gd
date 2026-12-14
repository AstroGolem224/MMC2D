extends RefCounted
## GD-REV-2026-06-01 Phase 1 Quick-Win-Regressionstests (P1.4).
## Deckt P1.1 (Artefaktpreise), P1.2 (Difficulty einmal) und P1.3 (Reduced Motion) ab.
## Bewusst STATISCH gehalten (Source-/Fixture-/Pure-Function-Checks), damit der Lauf nicht
## von Laufzeit-Autoloads (Netzwerk, Save-IO) abhaengt — wie die biome_dashboard-Suite.
## Diese Tests schlagen mit dem Zustand VOR den Fixes fehl und nach den Fixes durch.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/design_review/run_tests.gd

const EXPECTED_PRICES := {
	"notfallkoffer": 750,
	"sicherheitsausweis": 875,
	"ueberstunden_chip": 1125,
	"magnet_implantat": 1250,
}
const UNLOCK_FN := {
	"notfallkoffer": "unlock_artefakt_notfallkoffer",
	"sicherheitsausweis": "unlock_artefakt_sicherheitsausweis",
	"ueberstunden_chip": "unlock_artefakt_ueberstunden_chip",
	"magnet_implantat": "unlock_artefakt_magnet_implantat",
}
const REFUND_FN := {
	"notfallkoffer": "refund_artefakt_notfallkoffer",
	"sicherheitsausweis": "refund_artefakt_sicherheitsausweis",
	"ueberstunden_chip": "refund_artefakt_ueberstunden_chip",
	"magnet_implantat": "refund_artefakt_magnet_implantat",
}

var _passed := 0
var _failures: Array[String] = []


func _ok(cond: bool, msg: String) -> void:
	if cond:
		_passed += 1
	else:
		_failures.append(msg)


## Rumpf einer Funktion bis zur naechsten Top-Level-func-Deklaration.
func _func_body(src: String, header: String) -> String:
	var start := src.find(header)
	if start < 0:
		return ""
	var rest := src.substr(start + header.length())
	var next := rest.find("\nfunc ")
	return rest.substr(0, next) if next >= 0 else rest


## Block ab `"id": "<id>"` bis zur schliessenden `}` (ein Item der Const-Arrays).
func _item_block(src: String, id: String) -> String:
	var key := "\"id\": \"%s\"" % id
	var start := src.find(key)
	if start < 0:
		return ""
	var rest := src.substr(start)
	var brace := rest.find("}")
	return rest.substr(0, brace) if brace >= 0 else rest.substr(0, 300)


func run() -> Dictionary:
	_test_p11_ui_prices_source()
	_test_p11_meta_buy_refund_source()
	_test_p12_enemy_base_single_difficulty()
	_test_p12_difficulty_matrix_fixture()
	_test_p13_screenfx_alpha_cap()
	_test_p13_screen_shake_gating_source()
	_test_p13_settings_persistence_source()
	_test_p13_mmcoptions_wiring_source()
	_test_p13_loc_keys()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── P1.1 (post-P2.1): Preise leben jetzt autoritativ im MetaShopCatalog ──────
## Behavior (UI==Kauf==Refund) ist in test_gd_rev_p21_catalog.gd abgedeckt; hier nur,
## dass die ADR-1-Preise an der einzigen Quelle (Katalog) korrekt sind.
func _test_p11_ui_prices_source() -> void:
	for id in EXPECTED_PRICES:
		_ok(MetaShopCatalog.price_of(StringName(id)) == EXPECTED_PRICES[id],
			"MetaShopCatalog.price_of(%s) != %d (ADR-1)" % [id, EXPECTED_PRICES[id]])


func _test_p11_meta_buy_refund_source() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/core/meta_progression.gd")
	_ok(src.contains("func buy_catalog_item"),
		"meta_progression.gd: generischer buy_catalog_item fehlt")
	_ok(src.contains("func refund_catalog_item"),
		"meta_progression.gd: generischer refund_catalog_item fehlt")
	_ok(src.contains("MetaShopCatalog.get_entry"),
		"buy/refund lesen den Preis nicht aus dem Katalog")


# ── P1.2: Difficulty wirkt genau einmal auf HP ───────────────────────────────
func _test_p12_enemy_base_single_difficulty() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/enemies/enemy_base.gd")
	_ok(src.contains("enemy_data.max_health * arena_hp_mult"),
		"enemy_base.gd: erwartete HP-Zeile 'max_health * arena_hp_mult' fehlt")
	_ok(not src.contains("max_health * _difficulty_mult * arena_hp_mult"),
		"enemy_base.gd: Difficulty wird doppelt auf HP angewandt (_difficulty_mult * arena_hp_mult)")


func _test_p12_difficulty_matrix_fixture() -> void:
	var raw := FileAccess.get_file_as_string("res://tests/fixtures/design_review_2026_06_01/difficulty_matrix.json")
	var data: Variant = JSON.parse_string(raw)
	if typeof(data) != TYPE_DICTIONARY:
		_failures.append("difficulty_matrix.json nicht parsebar")
		return
	var rows: Array = data.get("rows", [])
	var arenas_seen := {}
	var diffs_seen := {}
	for row in rows:
		var arena_scale: float = 1.0 + float(row["arena_index"]) * 0.25
		var dm: float = float(row["diff_mult"])
		var expected_mult: float = snappedf(arena_scale * dm * 1.2 * 0.9, 0.000001)
		_ok(is_equal_approx(float(row["enemy_hp_multiplier"]), expected_mult),
			"Matrix enemy_hp_multiplier falsch (%s a%s)" % [row["difficulty"], row["arena_index"]])
		_ok(is_equal_approx(float(row["hp_factor_after_fix"]), float(row["enemy_hp_multiplier"])),
			"Matrix after_fix != enemy_hp_multiplier (%s a%s)" % [row["difficulty"], row["arena_index"]])
		_ok(is_equal_approx(float(row["hp_factor_before_fix"]), snappedf(dm * float(row["enemy_hp_multiplier"]), 0.000001)),
			"Matrix before_fix dokumentiert die doppelte Anwendung nicht (%s a%s)" % [row["difficulty"], row["arena_index"]])
		arenas_seen[int(row["arena_index"])] = true
		diffs_seen[String(row["difficulty"])] = true
	for a in [0, 4, 8]:
		_ok(arenas_seen.has(a), "Matrix deckt Arena-Index %d nicht ab" % a)
	for d in ["intern", "analyst", "manager", "exec"]:
		_ok(diffs_seen.has(d), "Matrix deckt Difficulty %s nicht ab" % d)


# ── P1.3: Reduced Motion ─────────────────────────────────────────────────────
## Reine Funktion auf frischer Instanz — kein Autoload, kein SceneTree noetig.
func _test_p13_screenfx_alpha_cap() -> void:
	var fx: Object = load("res://scripts/systems/screen_fx.gd").new()
	var cap: float = fx.REDUCED_MOTION_FLASH_ALPHA_CAP
	_ok(cap <= 0.25 and cap > 0.0, "REDUCED_MOTION_FLASH_ALPHA_CAP unplausibel: %f" % cap)
	_ok(is_equal_approx(fx.capped_alpha(0.95, true), cap),
		"capped_alpha(0.95, reduced) sollte auf %.2f deckeln" % cap)
	_ok(is_equal_approx(fx.capped_alpha(0.10, true), 0.10),
		"capped_alpha(0.10, reduced) sollte unveraendert bleiben")
	_ok(is_equal_approx(fx.capped_alpha(0.95, false), 0.95),
		"capped_alpha(0.95, normal) darf nicht deckeln")
	if fx is Node:
		(fx as Node).free()


func _test_p13_screen_shake_gating_source() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/systems/screen_shake.gd")
	_ok(_func_body(src, "func hit_freeze").contains("get_reduced_motion"),
		"hit_freeze() gated nicht auf reduced_motion")
	_ok(_func_body(src, "func freeze_frame").contains("get_reduced_motion"),
		"freeze_frame() gated nicht auf reduced_motion")
	_ok(_func_body(src, "func _on_player_died_slow").contains("get_reduced_motion"),
		"_on_player_died_slow() gated den Slow-Mo nicht auf reduced_motion")


func _test_p13_settings_persistence_source() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/core/settings_manager.gd")
	# Speichern + Laden muessen reduced_motion abdecken (Persistenz ueber Neustart).
	_ok(_func_body(src, "func save_settings").contains("reduced_motion"),
		"save_settings() persistiert reduced_motion nicht")
	_ok(_func_body(src, "func load_settings").contains("reduced_motion"),
		"load_settings() laedt reduced_motion nicht")


func _test_p13_mmcoptions_wiring_source() -> void:
	var src := FileAccess.get_file_as_string("res://options/MMCOptions.gd")
	_ok(src.contains("\"reduced_motion\""), "MMCOptions settings-Dict kennt 'reduced_motion' nicht")
	_ok(src.contains("OPT_REDUCED_MOTION_ROW"), "MMCOptions _build_accessibility hat keine Reduced-Motion-Zeile")
	_ok(src.contains("set_reduced_motion"), "MMCOptions schreibt reduced_motion nicht in SettingsManager")
	_ok(src.contains("get_reduced_motion"), "MMCOptions liest reduced_motion nicht aus SettingsManager")


func _test_p13_loc_keys() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/core/loc.gd")
	_ok(src.contains("OPT_REDUCED_MOTION_ROW"), "Loc: OPT_REDUCED_MOTION_ROW fehlt")
	_ok(src.contains("OPT_DESC_REDUCED_MOTION"), "Loc: OPT_DESC_REDUCED_MOTION fehlt")

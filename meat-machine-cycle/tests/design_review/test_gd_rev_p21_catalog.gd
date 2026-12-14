extends RefCounted
## GD-REV-2026-06-01 Phase 2 — P2.1: MetaShopCatalog als einzige Shop-Datenquelle (Artefakte).
## Behavioral (frische MetaProgression-Instanz, persist=false → kein Save-IO) + Single-Source-Guards.
## Lauf: bash tests/run_all.sh  (Import-Cache zuerst!)

const EXPECTED_PRICES := {
	&"notfallkoffer": 750,
	&"sicherheitsausweis": 875,
	&"ueberstunden_chip": 1125,
	&"magnet_implantat": 1250,
}
const TIER_PROP := {
	&"notfallkoffer": &"artefakt_notfallkoffer",
	&"sicherheitsausweis": &"artefakt_sicherheitsausweis",
	&"ueberstunden_chip": &"artefakt_ueberstunden_chip",
	&"magnet_implantat": &"artefakt_magnet_implantat",
}

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)


func run() -> Dictionary:
	_test_catalog_prices()
	_test_catalog_entries()
	_test_catalog_unknown()
	_test_buy_refund_behaviour()
	_test_single_source_guards()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


# ── Katalog (pure, statisch) ─────────────────────────────────────────────────
func _test_catalog_prices() -> void:
	for id in EXPECTED_PRICES:
		_ok(MetaShopCatalog.price_of(id) == EXPECTED_PRICES[id],
			"MetaShopCatalog.price_of(%s) = %d, erwartet %d" % [id, MetaShopCatalog.price_of(id), EXPECTED_PRICES[id]])


func _test_catalog_entries() -> void:
	var entries: Array = MetaShopCatalog.entries_for_category(&"artefakte")
	_ok(entries.size() == 4, "entries_for_category(artefakte) = %d, erwartet 4" % entries.size())
	for e in entries:
		var id: StringName = e.get("id", &"")
		_ok(TIER_PROP.has(id), "Unbekanntes Artefakt im Katalog: %s" % id)
		if TIER_PROP.has(id):
			_ok(StringName(e.get("tier_prop", &"")) == TIER_PROP[id],
				"tier_prop %s falsch: %s" % [id, e.get("tier_prop")])
		_ok(int(e.get("max_tier", 0)) == 1, "max_tier %s != 1" % id)
		_ok(String(e.get("label", "")) != "", "label %s leer" % id)
		_ok(String(e.get("desc", "")) != "", "desc %s leer" % id)


func _test_catalog_unknown() -> void:
	_ok(MetaShopCatalog.get_entry(&"gibts_nicht").is_empty(),
		"get_entry(unbekannt) sollte leeres Dict liefern")
	_ok(MetaShopCatalog.price_of(&"gibts_nicht") == 0,
		"price_of(unbekannt) sollte 0 sein")


# ── Generischer Kauf/Refund (behavioral, persist=false) ──────────────────────
func _test_buy_refund_behaviour() -> void:
	var mp = load("res://scripts/core/meta_progression.gd").new()
	if mp == null:
		_failures.append("MetaProgression-Instanz konnte nicht erstellt werden")
		return
	var id := &"ueberstunden_chip"
	var price: int = EXPECTED_PRICES[id]
	var prop: StringName = TIER_PROP[id]

	# Kauf bei ausreichendem Guthaben: bucht exakt den Katalogpreis ab + setzt Besitz.
	mp.set(prop, false)
	mp.meat_coins = price + 500
	var bought: bool = mp.buy_catalog_item(id, false)
	_ok(bought, "buy_catalog_item(%s) sollte gelingen" % id)
	_ok(mp.meat_coins == 500, "Kauf buchte %d ab, erwartet %d" % [(price + 500) - mp.meat_coins, price])
	_ok(bool(mp.get(prop)) == true, "Besitz-Flag %s nach Kauf nicht gesetzt" % prop)

	# Doppelkauf: kein erneutes Abbuchen.
	var again: bool = mp.buy_catalog_item(id, false)
	_ok(not again, "Doppelkauf %s sollte fehlschlagen" % id)
	_ok(mp.meat_coins == 500, "Doppelkauf hat erneut abgebucht")

	# Refund: erstattet exakt den Katalogpreis + entzieht Besitz.
	var refunded: bool = mp.refund_catalog_item(id, false)
	_ok(refunded, "refund_catalog_item(%s) sollte gelingen" % id)
	_ok(mp.meat_coins == price + 500, "Refund erstattete nicht exakt %d (Saldo %d)" % [price, mp.meat_coins])
	_ok(bool(mp.get(prop)) == false, "Besitz-Flag %s nach Refund noch gesetzt" % prop)

	# Refund ohne Besitz: schlägt fehl.
	_ok(not mp.refund_catalog_item(id, false), "Refund ohne Besitz sollte fehlschlagen")

	# Kauf bei zu wenig Guthaben: schlägt fehl, kein Besitz, kein Abbuchen.
	mp.set(prop, false)
	mp.meat_coins = price - 1
	_ok(not mp.buy_catalog_item(id, false), "Kauf ohne Deckung sollte fehlschlagen")
	_ok(mp.meat_coins == price - 1, "Fehlkauf hat Guthaben verändert")
	_ok(bool(mp.get(prop)) == false, "Fehlkauf hat Besitz gesetzt")

	# Unbekanntes Item: schlägt fehl.
	_ok(not mp.buy_catalog_item(&"gibts_nicht", false), "Kauf unbekannten Items sollte fehlschlagen")

	if mp is Node:
		(mp as Node).free()


# ── Single Source: Preis existiert nur noch im Katalog ───────────────────────
func _test_single_source_guards() -> void:
	var mp_src := FileAccess.get_file_as_string("res://scripts/core/meta_progression.gd")
	_ok(not mp_src.contains("func unlock_artefakt_notfallkoffer"),
		"Alte Sondermethode unlock_artefakt_notfallkoffer noch vorhanden (Preis dupliziert)")
	_ok(not mp_src.contains("func refund_artefakt_magnet_implantat"),
		"Alte Sondermethode refund_artefakt_magnet_implantat noch vorhanden")
	_ok(mp_src.contains("MetaShopCatalog"),
		"meta_progression.gd referenziert den Katalog nicht")

	var ui_src := FileAccess.get_file_as_string("res://scripts/ui/unlock_shop_controller.gd")
	_ok(not ui_src.contains("unlock_artefakt_notfallkoffer"),
		"UI dispatcht noch über alte Artefakt-Sondermethode")
	_ok(ui_src.contains("MetaShopCatalog"),
		"UI baut Artefakte nicht aus dem Katalog")

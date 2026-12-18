class_name MetaShopCatalog
extends RefCounted
## GD-REV P2.1 / GD-001 — Einzige autoritative Datenquelle für Shop-Items.
##
## Artefakte (4): Preis, Metadaten und Besitz-Property liegen NUR hier.
## Der Besitz selbst bleibt in MetaProgression (artefakt_<id>: bool) + dessen Save (Kompat).
##
## SWARM-ARCH-01: Migration abgeschlossen — boni/waffen/charaktere/uniques haben
## ihre PREISE jetzt ebenfalls NUR hier (price_of). Labels/Descs/Icons bleiben als
## Präsentation in unlock_shop_controller; MetaProgression bucht ausschließlich
## Katalogpreise (kein cost-Parameter mehr von der UI). price 0 = nicht käuflich
## (Starter/Achievement-Unlock).

const ENTRIES: Array[Dictionary] = [
	{
		"id": &"notfallkoffer", "category": &"artefakte",
		"label": "NOTFALLKOFFER",
		"desc": "+25 Max HP beim Run-Start. Permanenter Bonus.",
		"price": 750, "max_tier": 1, "tier_prop": &"artefakt_notfallkoffer",
	},
	{
		"id": &"sicherheitsausweis", "category": &"artefakte",
		"label": "SICHERHEITSAUSWEIS",
		"desc": "+7 Ruestung beim Run-Start. Weniger Schaden einstecken.",
		"price": 875, "max_tier": 1, "tier_prop": &"artefakt_sicherheitsausweis",
	},
	{
		"id": &"ueberstunden_chip", "category": &"artefakte",
		"label": "UEBERSTUNDEN-CHIP",
		"desc": "+7% Angriffsgeschwindigkeit + Bewegungsgeschwindigkeit.",
		"price": 1125, "max_tier": 1, "tier_prop": &"artefakt_ueberstunden_chip",
	},
	{
		"id": &"magnet_implantat", "category": &"artefakte",
		"label": "MAGNET-IMPLANTAT",
		"desc": "+50% Pickup-Magnetbereich. Erfahrung und Items saugen.",
		"price": 1250, "max_tier": 1, "tier_prop": &"artefakt_magnet_implantat",
	},

	# ── Boni (Stat-Upgrades) — SWARM-ARCH-01 ──
	{ "id": &"hp",            "category": &"boni", "price": 500 },
	{ "id": &"speed",         "category": &"boni", "price": 375 },
	{ "id": &"atk_spd",       "category": &"boni", "price": 500 },
	{ "id": &"luck",          "category": &"boni", "price": 625 },
	{ "id": &"aoe",           "category": &"boni", "price": 500 },
	{ "id": &"damage",        "category": &"boni", "price": 625 },
	{ "id": &"xp",            "category": &"boni", "price": 375 },
	{ "id": &"start_upgrade", "category": &"boni", "price": 1000 },

	# ── Waffen — SWARM-ARCH-01 ──
	{ "id": &"staubsauger",                  "category": &"waffen", "price": 0 },
	{ "id": &"toaster_arm",                  "category": &"waffen", "price": 500 },
	{ "id": &"buro_tacker",                  "category": &"waffen", "price": 500 },
	{ "id": &"staplerpistole",               "category": &"waffen", "price": 500 },
	{ "id": &"locher_shotgun",               "category": &"waffen", "price": 625 },
	{ "id": &"ping",                         "category": &"waffen", "price": 625 },
	{ "id": &"kabel_peitsche",               "category": &"waffen", "price": 750 },
	{ "id": &"usb_granate",                  "category": &"waffen", "price": 750 },
	{ "id": &"der_locher",                   "category": &"waffen", "price": 875 },
	{ "id": &"mikrowelle",                   "category": &"waffen", "price": 875 },
	{ "id": &"co2_feuerloescher",            "category": &"waffen", "price": 875 },
	{ "id": &"papier_shuriken",              "category": &"waffen", "price": 875 },
	{ "id": &"powerpoint",                   "category": &"waffen", "price": 1000 },
	{ "id": &"kaffeekanne_flammenwerfer",    "category": &"waffen", "price": 1000 },
	{ "id": &"compliance_megaphon",          "category": &"waffen", "price": 1000 },
	{ "id": &"dauer_praesentation",          "category": &"waffen", "price": 1000 },
	{ "id": &"biohazard_spitter",            "category": &"waffen", "price": 1000 },
	{ "id": &"meeting_protokoll",            "category": &"waffen", "price": 1125 },
	{ "id": &"spreadsheet",                  "category": &"waffen", "price": 1125 },
	{ "id": &"der_wischmopp",                "category": &"waffen", "price": 1125 },
	{ "id": &"redacted_file",                "category": &"waffen", "price": 1125 },
	{ "id": &"fallakte",                     "category": &"waffen", "price": 1125 },
	{ "id": &"grease_gun",                   "category": &"waffen", "price": 1125 },
	{ "id": &"improvisiertes_taschenmesser", "category": &"waffen", "price": 1250 },
	{ "id": &"kettensaegen_regenschirm",     "category": &"waffen", "price": 1250 },
	{ "id": &"schluesselband_des_ruins",     "category": &"waffen", "price": 1250 },
	{ "id": &"pager_bombe",                  "category": &"waffen", "price": 1250 },
	{ "id": &"aktenkoffer",                  "category": &"waffen", "price": 1375 },
	{ "id": &"gas9",                         "category": &"waffen", "price": 1125 },
	{ "id": &"mainframe_stab",               "category": &"waffen", "price": 1125 },
	{ "id": &"ausbildungsleiter",            "category": &"waffen", "price": 1125 },
	{ "id": &"automatische_heftmaschine",    "category": &"waffen", "price": 1125 },

	# ── Charaktere — SWARM-ARCH-01 (0 = Starter/Achievement-Unlock) ──
	{ "id": &"klaus",      "category": &"charaktere", "price": 0 },
	{ "id": &"carmen",     "category": &"charaktere", "price": 0 },
	{ "id": &"roxy",       "category": &"charaktere", "price": 500 },
	{ "id": &"unit_404",   "category": &"charaktere", "price": 0 },
	{ "id": &"dr_fleisch", "category": &"charaktere", "price": 0 },
	{ "id": &"ingrid",     "category": &"charaktere", "price": 0 },
	{ "id": &"kosta",      "category": &"charaktere", "price": 0 },
	{ "id": &"sabine",     "category": &"charaktere", "price": 0 },
	{ "id": &"jurgen",     "category": &"charaktere", "price": 0 },
	{ "id": &"null",       "category": &"charaktere", "price": 0 },
	{ "id": &"maxim",      "category": &"charaktere", "price": 1250 },
	{ "id": &"robert",     "category": &"charaktere", "price": 0 },
	{ "id": &"albune",     "category": &"charaktere", "price": 0 },

	# ── Uniques (Leistungspakete) — SWARM-ARCH-01 ──
	{ "id": &"random_access_memory",   "category": &"uniques", "price": 2000 },
	{ "id": &"golden_parachute",       "category": &"uniques", "price": 2000 },
	{ "id": &"rootkit",               "category": &"uniques", "price": 2250 },
	{ "id": &"kaffeefass_exzess",     "category": &"uniques", "price": 1875 },
	{ "id": &"schwarzmarkt_garantie", "category": &"uniques", "price": 1750 },
	{ "id": &"akte_x7",               "category": &"uniques", "price": 1750 },
	{ "id": &"unpaid_overtime",       "category": &"uniques", "price": 1625 },
	{ "id": &"cyber_organik",         "category": &"uniques", "price": 2500 },
	{ "id": &"neural_interface",      "category": &"uniques", "price": 2500 },
	{ "id": &"viral_code",            "category": &"uniques", "price": 2500 },
	{ "id": &"precision_engineering", "category": &"uniques", "price": 2500 },
	{ "id": &"system_malfunction",    "category": &"uniques", "price": 2500 },
	{ "id": &"hostile_takeover",      "category": &"uniques", "price": 3000 },
]


## Vollständiger Katalogeintrag für eine Item-ID, oder leeres Dict wenn unbekannt.
static func get_entry(id: StringName) -> Dictionary:
	for e in ENTRIES:
		if e["id"] == id:
			return e
	return {}


## Preis einer Item-ID, 0 wenn unbekannt.
static func price_of(id: StringName) -> int:
	var e := get_entry(id)
	return int(e.get("price", 0))


## Alle Einträge einer Kategorie (z.B. &"artefakte"), in Definitionsreihenfolge.
static func entries_for_category(category: StringName) -> Array:
	var out: Array = []
	for e in ENTRIES:
		if e["category"] == category:
			out.append(e)
	return out

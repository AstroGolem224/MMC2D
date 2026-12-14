class_name UpgradeRegistry
extends RefCounted
## GD-REV P3.1 / GD-004 — Einzige Datenquelle für den Upgrade-Pool.
##
## Zuvor inline in upgrade_manager.gd (_load_upgrade_pool/_load_unique_pool). Hier als Daten
## (STANDARD_DEFS/UNIQUE_DEFS) + build_*-Funktionen, die UpgradeData erzeugen, + Validierung
## + Filter nach Pool/Rarity/Tag. Mechanik (generate_choices, Pity, Effekt-Pipeline) bleibt im
## UpgradeManager; Effect-Scripts bleiben Code (hier nur per Pfad referenziert).
##
## Rarity-Basisgewichte (ohne Luck/Pity) liegen ebenfalls hier; die Luck/Pity-FORMEL bleibt im
## UpgradeManager (_get_rarity_weight liest nur die Basiswerte).

const EFFECT_DIR := "res://scripts/upgrades/effects/"

## Basisgewichte bei luck=0, ohne Pity (Summe 11.2). UNIQUE nie im Normal-Pool.
const RARITY_BASE_WEIGHT := {
	UpgradeData.Rarity.COMMON: 8.4,
	UpgradeData.Rarity.UNCOMMON: 1.4,
	UpgradeData.Rarity.RARE: 0.7,
	UpgradeData.Rarity.EPIC: 0.35,
	UpgradeData.Rarity.LEGENDARY: 0.175,
	UpgradeData.Rarity.CURSED: 0.175,
	UpgradeData.Rarity.UNIQUE: 0.0,
}


static func base_rarity_weight(rarity: int) -> float:
	return float(RARITY_BASE_WEIGHT.get(rarity, 1.0))


## Standard-Pool-Definitionen. effect = Dateiname in EFFECT_DIR ("" = kein Effect-Script).
const STANDARD_DEFS := [
	# --- COMMON / Basis ---
	{"id": &"koffein_basis", "name": "Koffein-Basis", "desc": "+5% Move Speed.",
	 "flavor": "Leicht gedopt. Reicht.", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_speed_percent": 5.0}, "effect": ""},
	{"id": &"discount_panzerung", "name": "Discount-Panzerung", "desc": "+10% Armor, aber 5% Chance dass sie abfaellt.",
	 "flavor": "MeatCorp™ Qualitaet.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_armor_percent": 10.0}, "effect": "discount_panzerung_effect.gd"},
	{"id": &"rage_compiler", "name": "Rage-Compiler", "desc": "Jeder Kill: +3% Schaden (max. +30%). Reset bei neuem Raum.",
	 "flavor": "Segmentation Fault: Enemies", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.NERVE,
	 "stats": {}, "effect": "rage_compiler_effect.gd"},
	{"id": &"spam_filter", "name": "Spam-Filter", "desc": "20% Dodge-Chance auf feindliche Projektile.",
	 "flavor": "Diese Kugel wurde als Spam markiert.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.VOLT,
	 "stats": {}, "effect": "spam_filter_effect.gd"},
	{"id": &"subdermal_patch", "name": "Subdermal-Patch", "desc": "+8% Armor. Sauber eingebaut.",
	 "flavor": "Garantiert ohne Nebenwirkungen.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_armor_percent": 8.0}, "effect": ""},
	{"id": &"bio_expansion_s", "name": "Bio-Expansion S", "desc": "+5 Max HP.",
	 "flavor": "Kleines Upgrade. Trotzdem Fleisch.", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.FLESH,
	 "stats": {"bonus_max_hp": 5}, "effect": ""},
	# --- UNCOMMON ---
	{"id": &"koffein_implantat", "name": "Koffein-Implantat", "desc": "+10% Move Speed. -10° Accuracy (Zittern).",
	 "flavor": "Zittern ist ein Feature.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_speed_percent": 10.0}, "effect": "koffein_implantat_effect.gd"},
	{"id": &"praezisions_chip", "name": "Praezisions-Chip", "desc": "+10% Crit Chance.",
	 "flavor": "Jeder Schuss zaehlt. Dieser mehr.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_crit_chance": 0.10}, "effect": ""},
	{"id": &"bio_expansion_m", "name": "Bio-Expansion M", "desc": "+10 Max HP.",
	 "flavor": "Mehr Fleisch, mehr Widerstand.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.FLESH,
	 "stats": {"bonus_max_hp": 10}, "effect": ""},
	{"id": &"xp_booster", "name": "XP-Booster", "desc": "+25% XP-Gewinn.",
	 "flavor": "Lernen durch Toeten.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {"bonus_xp_percent": 25.0}, "effect": ""},
	{"id": &"magnet_spule_s", "name": "Magnet-Spule S", "desc": "+5% Sammelradius. Kristalle kommen zu dir.",
	 "flavor": "Leicht magnetisch. Auch Bueroklammern.", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_magnet_percent": 5.0}, "effect": ""},
	{"id": &"magnet_spule_m", "name": "Magnet-Spule M", "desc": "+10% Sammelradius. Kristalle fliegen von weitem.",
	 "flavor": "Starke Anziehungskraft. Auf Metall.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_magnet_percent": 10.0}, "effect": ""},
	{"id": &"magnet_spule_l", "name": "Magnet-Spule L", "desc": "+20% Sammelradius. Kristalle fliegen raumweit.",
	 "flavor": "Bitte Herzschrittmacher ablegen.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_magnet_percent": 20.0}, "effect": ""},
	{"id": &"glueck_chip_s", "name": "Gluecks-Chip S", "desc": "+5% Luck. Seltenere Powerups haeufiger.",
	 "flavor": "Ein Funken Glueck.", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {"bonus_luck": 5.0}, "effect": ""},
	{"id": &"glueck_chip_m", "name": "Gluecks-Chip M", "desc": "+10% Luck. Seltenere Powerups deutlich haeufiger.",
	 "flavor": "Das Universum schuldet dir was.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {"bonus_luck": 10.0}, "effect": ""},
	{"id": &"glueck_chip_l", "name": "Gluecks-Chip L", "desc": "+15% Luck. Legendaere Powerups kein Traum mehr.",
	 "flavor": "Vielleicht hast du Schulden beim Universum.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {"bonus_luck": 15.0}, "effect": ""},
	# --- RARE/EPIC/LEGENDARY ---
	{"id": &"bio_expansion_l", "name": "Bio-Expansion L", "desc": "+20 Max HP.",
	 "flavor": "Volle Fleischdichte. Premium.", "rarity": UpgradeData.Rarity.EPIC, "tag": UpgradeData.Tag.FLESH,
	 "stats": {"bonus_max_hp": 20}, "effect": ""},
	{"id": &"bio_extraktor", "name": "Bio-Extraktor", "desc": "Jeder Kill heilt 1 HP sofort.",
	 "flavor": "Warum wegwerfen, was man braucht?", "rarity": UpgradeData.Rarity.LEGENDARY, "tag": UpgradeData.Tag.FLESH,
	 "stats": {}, "effect": "on_kill_heal_effect.gd", "max_stacks": 1},
	{"id": &"todesstoss_modul", "name": "Todesstoss-Modul", "desc": "+25% Crit-Schaden.",
	 "flavor": "Der Unterschied zwischen Treffer und Ende.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_crit_damage_percent": 25.0}, "effect": ""},
	{"id": &"multishot", "name": "Multishot-Implantat", "desc": "+1 Projektil pro Schuss (±12° Spread). +1 Minion-Kapazität.",
	 "flavor": "Mehr hilft mehr.", "rarity": UpgradeData.Rarity.LEGENDARY, "tag": UpgradeData.Tag.CHROME,
	 "stats": {}, "effect": "multishot_effect.gd"},
	{"id": &"pierce", "name": "Panzerbrechend", "desc": "Projektile durchdringen +1 Gegner.",
	 "flavor": "Danke fuers Stillhalten.", "rarity": UpgradeData.Rarity.EPIC, "tag": UpgradeData.Tag.NERVE,
	 "stats": {}, "effect": "pierce_effect.gd"},
	{"id": &"split", "name": "Splittergeschoss", "desc": "Projektile splitten beim Aufprall in Richtung naechster Gegner.",
	 "flavor": "Kollateralschaden ist auch Schaden.", "rarity": UpgradeData.Rarity.LEGENDARY, "tag": UpgradeData.Tag.VOLT,
	 "stats": {}, "effect": "split_effect.gd"},
	{"id": &"projektil_groesse", "name": "Massekaliber", "desc": "Projektile sind +25% groeßer und haben eine groeßere Hitbox.",
	 "flavor": "Kompensiert durch Groeße.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {}, "effect": "projectile_size_effect.gd"},
	{"id": &"biohazard_spitter", "name": "Biohazard Sucker", "desc": "Gegner-Leichen heilen dich um 1 HP wenn du darueberlaeufst.",
	 "flavor": "Waste not, want not.", "rarity": UpgradeData.Rarity.EPIC, "tag": UpgradeData.Tag.FLESH,
	 "stats": {}, "effect": "biohazard_spitter_effect.gd", "max_stacks": 1},
	{"id": &"stack_overflow", "name": "Stack Overflow", "desc": "Nach 10 Kills im Raum: 50 AoE-Schaden an alle sichtbaren Gegner.",
	 "flavor": "Der Call-Stack hat Gefuehle.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {}, "effect": "stack_overflow_effect.gd"},
	{"id": &"attackspeed_s", "name": "Ueberstunden-Stimulans S", "desc": "+5% Feuerrate auf alle Waffen.",
	 "flavor": "Nur ein bisschen schneller. Ganz harmlos.", "rarity": UpgradeData.Rarity.COMMON, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_attack_speed_percent": 5.0}, "effect": ""},
	{"id": &"attackspeed_m", "name": "Ueberstunden-Stimulans M", "desc": "+10% Feuerrate auf alle Waffen.",
	 "flavor": "Haende zittern. Schuesse auch. Passt.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_attack_speed_percent": 10.0}, "effect": ""},
	{"id": &"attackspeed_l", "name": "Ueberstunden-Stimulans L", "desc": "+15% Feuerrate auf alle Waffen.",
	 "flavor": "Das Herz hat aufgehoert zu fragen.", "rarity": UpgradeData.Rarity.EPIC, "tag": UpgradeData.Tag.NERVE,
	 "stats": {"bonus_attack_speed_percent": 15.0}, "effect": ""},
	{"id": &"aoe_expander_s", "name": "Ueberdruckventil S", "desc": "+10% Radius auf alle platzierten Zonen.",
	 "flavor": "Ein bisschen mehr Reichweite. Vorsicht.", "rarity": UpgradeData.Rarity.UNCOMMON, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_aoe_size_percent": 10.0}, "effect": ""},
	{"id": &"aoe_expander_m", "name": "Ueberdruckventil M", "desc": "+15% Radius auf alle platzierten Zonen.",
	 "flavor": "Die Zone ist jetzt ein Zimmer.", "rarity": UpgradeData.Rarity.RARE, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_aoe_size_percent": 15.0}, "effect": ""},
	{"id": &"aoe_expander_l", "name": "Ueberdruckventil L", "desc": "+20% Radius auf alle platzierten Zonen.",
	 "flavor": "Sicherheitsabstand? Welcher Sicherheitsabstand.", "rarity": UpgradeData.Rarity.EPIC, "tag": UpgradeData.Tag.CHROME,
	 "stats": {"bonus_aoe_size_percent": 20.0}, "effect": ""},
	{"id": &"404_not_found", "name": "404 Not Found", "desc": "Jeder 4. Treffer: 50% Chance auf 0 Schaden oder 4x Schaden.",
	 "flavor": "Error: Damage not found.", "rarity": UpgradeData.Rarity.LEGENDARY, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {}, "effect": "glitch_404_effect.gd"},
	# --- CURSED ---
	{"id": &"glass_cannon_chip", "name": "Glass Cannon Chip", "desc": "+100% Schaden. Max HP halbiert.",
	 "flavor": "Fragil. Toedlich. Keine Kompromisse.", "rarity": UpgradeData.Rarity.CURSED, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {"bonus_damage_percent": 100.0}, "effect": "glass_cannon_chip_effect.gd", "max_stacks": 1},
	{"id": &"yolo_protocol", "name": "YOLO Protocol", "desc": "Erster Treffer pro Gegner: 3x Schaden. Heilung deaktiviert.",
	 "flavor": "Keine zweite Chance. Kein Problem.", "rarity": UpgradeData.Rarity.CURSED, "tag": UpgradeData.Tag.GLITCH,
	 "stats": {}, "effect": "yolo_protocol_effect.gd", "max_stacks": 1},
]


## Unique-Pool. Rarity = UNIQUE, max_stacks = 1, keine Stat-Boni. effect = Dateiname ("" = keiner).
const UNIQUE_DEFS := [
	{"id": &"random_access_memory", "name": "Random Access Memory", "desc": "Beim Upgrade-Auswahl erscheint ein Extra-Item.",
	 "flavor": "Der Speicher hat mehr als erwartet.", "tag": UpgradeData.Tag.GLITCH, "effect": ""},
	{"id": &"golden_parachute", "name": "Golden Parachute", "desc": "Bei Tod: dein kompletter Scrap → NCPF (1:1 statt Formel).",
	 "flavor": "Corporate zieht immer einen Fallschirm.", "tag": UpgradeData.Tag.CHROME, "effect": "unique_golden_parachute.gd"},
	{"id": &"rootkit", "name": "Rootkit", "desc": "Durch Ping markierte Gegner: 50% des Schadens trifft auch alle in Reichweite.",
	 "flavor": "Fehler 000 kannte immer die Schwachstellen.", "tag": UpgradeData.Tag.VOLT, "effect": "unique_rootkit.gd"},
	{"id": &"kaffeefass_exzess", "name": "Kaffeefass-Exzess", "desc": "Bei letalem Treffer: einmalige Wiederbelebung mit 50% HP + Kaffee-AoE-Schaden.",
	 "flavor": "Klaus haette wirklich rechtzeitig aufhoeren sollen.", "tag": UpgradeData.Tag.FLESH, "effect": "unique_kaffeefass_exzess.gd"},
	{"id": &"schwarzmarkt_garantie", "name": "Schwarzmarkt-Garantie", "desc": "DIY-Implantate verlieren den Malus-Anteil. Nur Boni bleiben.",
	 "flavor": "Roxys Lieferant kennt einen Lieferanten.", "tag": UpgradeData.Tag.CHROME, "effect": "unique_schwarzmarkt_garantie.gd"},
	{"id": &"akte_x7", "name": "Akte X-7", "desc": "Crit-Kills haben 50% Chance auf Redacted-File-Pickup-Drop.",
	 "flavor": "Klassifiziert. Vernichtet. Wieder gefunden.", "tag": UpgradeData.Tag.NERVE, "effect": "unique_akte_x7.gd"},
	{"id": &"unpaid_overtime", "name": "Unpaid Overtime", "desc": "+10% Speed alle 10s im Kampfraum (max +100%). Reset bei Raumwechsel.",
	 "flavor": "Kosta hat keine Wahl. Kosta hat nie eine gehabt.", "tag": UpgradeData.Tag.GLITCH, "effect": "unique_unpaid_overtime.gd"},
	{"id": &"cyber_organik", "name": "Cyber-Organik", "desc": "FLESH+CHROME: Armor regeneriert 1/10s. Ueberschuss-Lifesteal → temp. Armor.",
	 "flavor": "Fleisch und Stahl. Untrennbar.", "tag": UpgradeData.Tag.FLESH, "effect": "unique_cyber_organik.gd"},
	{"id": &"neural_interface", "name": "Neural-Interface", "desc": "NERVE+VOLT: Dash erzeugt Chain-Lightning (Schaden = aktueller Move-Speed-Wert).",
	 "flavor": "Geschwindigkeit wird Strom. Strom wird Tod.", "tag": UpgradeData.Tag.NERVE, "effect": "unique_neural_interface.gd"},
	{"id": &"viral_code", "name": "Viral-Code", "desc": "GLITCH+FLESH: Status-Effekte springen mit 30% Chance auf naechsten Gegner.",
	 "flavor": "Biologische Viren. Digitale Ausbreitung.", "tag": UpgradeData.Tag.GLITCH, "effect": "unique_viral_code.gd"},
	{"id": &"precision_engineering", "name": "Precision-Engineering", "desc": "CHROME+NERVE: Kritische Treffer ignorieren Armor vollstaendig.",
	 "flavor": "Kalkuliert. Chirurgisch. Toedlich.", "tag": UpgradeData.Tag.CHROME, "effect": "unique_precision_engineering.gd"},
	{"id": &"system_malfunction", "name": "System-Malfunction", "desc": "VOLT+GLITCH: Gegner die unter Overclocked sterben explodieren (50% HP AoE).",
	 "flavor": "Kritischer Fehler. Kein Backup vorhanden.", "tag": UpgradeData.Tag.VOLT, "effect": "unique_system_malfunction.gd"},
	{"id": &"hostile_takeover", "name": "Hostile Takeover", "desc": "Bosse droppen +2 Scrap + garantiertes Legendary. Gegner +15% HP.",
	 "flavor": "Wachstum hat einen Preis. Meistens zaehlen die anderen.", "tag": UpgradeData.Tag.CHROME, "effect": "unique_hostile_takeover.gd"},
]


## GC-02: Pool-Cache — build_*_pool() befuellt beim ersten Call, danach wird die
## Referenz zurueckgegeben (kein duplicate noetig: UpgradeData ist eine reine
## @export-Datenklasse und wird nie mutiert; Stack-Zustand liegt separat in
## UpgradeManager._stack_counts). Spart ~43 UpgradeData.new() pro Call-Site
## (Arena-Load, pro Koop-Spieler, HUD).
static var _standard_cache: Array[UpgradeData] = []
static var _unique_cache: Array[UpgradeData] = []


static func build_standard_pool() -> Array[UpgradeData]:
	if _standard_cache.is_empty():
		for d in STANDARD_DEFS:
			_standard_cache.append(_build(d, d["rarity"], int(d.get("max_stacks", 5))))
	return _standard_cache


static func build_unique_pool() -> Array[UpgradeData]:
	if _unique_cache.is_empty():
		for d in UNIQUE_DEFS:
			_unique_cache.append(_build(d, UpgradeData.Rarity.UNIQUE, 1))
	return _unique_cache


static func _build(d: Dictionary, rarity: int, max_stacks: int) -> UpgradeData:
	var ud := UpgradeData.new()
	ud.upgrade_id = d["id"]
	ud.upgrade_name = d["name"]
	ud.description = d["desc"]
	ud.flavor_text = d["flavor"]
	ud.rarity = rarity as UpgradeData.Rarity
	ud.primary_tag = d["tag"]
	ud.max_stacks = max_stacks
	var stats: Dictionary = d.get("stats", {})
	ud.bonus_max_hp = stats.get("bonus_max_hp", 0)
	ud.bonus_speed_percent = stats.get("bonus_speed_percent", 0.0)
	ud.bonus_armor_percent = stats.get("bonus_armor_percent", 0.0)
	ud.bonus_damage_percent = stats.get("bonus_damage_percent", 0.0)
	ud.bonus_crit_chance = stats.get("bonus_crit_chance", 0.0)
	ud.bonus_crit_damage_percent = stats.get("bonus_crit_damage_percent", 0.0)
	ud.bonus_attack_speed_percent = stats.get("bonus_attack_speed_percent", 0.0)
	ud.bonus_luck = stats.get("bonus_luck", 0.0)
	ud.bonus_xp_percent = stats.get("bonus_xp_percent", 0.0)
	ud.bonus_magnet_percent = stats.get("bonus_magnet_percent", 0.0)
	ud.bonus_aoe_size_percent = stats.get("bonus_aoe_size_percent", 0.0)
	var effect: String = String(d.get("effect", ""))
	if effect != "":
		ud.effect_script = load(EFFECT_DIR + effect)
	return ud


## Filter-Helfer (Plan: nach Pool/Rarity/Tag filtern).
static func filter_by_rarity(pool: Array, rarity: int) -> Array:
	var out: Array = []
	for ud in pool:
		if ud.rarity == rarity:
			out.append(ud)
	return out


static func filter_by_tag(pool: Array, tag: int) -> Array:
	var out: Array = []
	for ud in pool:
		if ud.primary_tag == tag:
			out.append(ud)
	return out


## Validiert den realen Katalog (Standard + Unique). Leer = ok.
static func validate() -> Array:
	return validate_defs(STANDARD_DEFS + UNIQUE_DEFS)


## Prüft: doppelte IDs, fehlende Texte, ungültige Rarity, fehlende Effect-Scripts.
static func validate_defs(defs: Array) -> Array:
	var errors: Array = []
	var seen := {}
	for d in defs:
		var id := String(d.get("id", ""))
		if id == "":
			errors.append("Eintrag ohne upgrade_id")
			continue
		if seen.has(id):
			errors.append("Doppelte upgrade_id: %s" % id)
		seen[id] = true
		if String(d.get("name", "")) == "":
			errors.append("%s: leerer Name" % id)
		if String(d.get("desc", "")) == "":
			errors.append("%s: leere Beschreibung" % id)
		if d.has("rarity"):
			var r := int(d["rarity"])
			if r < 0 or r > int(UpgradeData.Rarity.UNIQUE):
				errors.append("%s: ungültige Rarity %d" % [id, r])
		var effect := String(d.get("effect", ""))
		if effect != "" and not ResourceLoader.exists(EFFECT_DIR + effect):
			errors.append("%s: Effect-Script fehlt: %s" % [id, EFFECT_DIR + effect])
	return errors

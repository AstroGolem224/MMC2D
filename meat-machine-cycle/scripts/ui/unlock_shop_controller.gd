## Unlock Shop — Cyber-Terminal-Design (identisch zu MMCOptions / Char- / Biome-Selector).
## Tabs: BONI / WAFFEN / CHARAKTERE / ARTEFAKTE / LEISTUNGSPAKET
## Kaufen + Refund pro Item.
class_name UnlockShopController
extends Control

const ORBITRON  := preload("res://hud/fonts/Orbitron-Bold.ttf")
const RAJDHANI  := preload("res://hud/fonts/Rajdhani-SemiBold.ttf")
const MONO      := preload("res://hud/fonts/ShareTechMono-Regular.ttf")

## Cyber-Terminal-Palette — zentral definiert in scripts/ui/cyber_theme.gd
const BG_VOID          := CyberTheme.BG_VOID
const BG_SURFACE       := CyberTheme.BG_SURFACE
const ACCENT_CYAN      := CyberTheme.ACCENT_CYAN
const ACCENT_CYAN_L    := CyberTheme.ACCENT_CYAN_L
const ACCENT_MAGENTA   := CyberTheme.ACCENT_MAGENTA
const ACCENT_MAGENTA_L := CyberTheme.ACCENT_MAGENTA_L
const ACCENT_GREEN     := CyberTheme.ACCENT_GREEN
const ACCENT_RED       := CyberTheme.ACCENT_RED
const TEXT_INK         := CyberTheme.TEXT_INK
const TEXT_DIM         := CyberTheme.TEXT_DIM
const TEXT_FAINT       := CyberTheme.TEXT_FAINT

## Shop table tuning: centered, compact enough that status/action columns do not
## drift too far away from the item text on wide monitors.
const SHOP_TABLE_WIDTH := 980.0
const SHOP_TABLE_SIDE_PAD := 12
const SHOP_ICON_DISPLAY_SIZE := 150.0

## LOAD4-02: Session-Cache für Item-Icons (Muster: SPRITESHEETS in
## character_select_new_controller.gd). _rebuild_items() queue_freet bei jedem
## Tab-Wechsel alle Cards — ohne eigenen Cache fallen die Texturen aus Godots
## ResourceCache und werden beim nächsten Tab-Besuch neu von Platte dekodiert.
static var _icon_cache: Dictionary = {}

## Icon glyphs for BONI tab (no dedicated artwork exists for stat upgrades).
const BONI_GLYPHS: Dictionary = {
	"hp":            ["♥",  "HP"],
	"speed":         ["⚡", "SPD"],
	"atk_spd":       ["↻",  "ATK"],
	"luck":          ["◈",  "LUCK"],
	"aoe":           ["◎",  "AOE"],
	"damage":        ["✦",  "DMG"],
	"xp":            ["▲",  "XP"],
	"start_upgrade": ["✦",  "PRIME"],
}

## Weapon sprites — extracted 150×150px icons generated from weapon_icons1/2.png.
## Kept as direct paths so the shop uses the new centered black-background assets.
const WEAPON_ICON_PATHS: Dictionary = {
	"aktenkoffer":                   "res://assets/ui/weapon_icons_extracted/weapon_icons1_07.png",
	"ausbildungsleiter":             "res://assets/ui/weapon_icons_extracted/weapon_icons2_25.png",
	"automatische_heftmaschine":     "res://assets/ui/weapon_icons_extracted/weapon_icon_automatische_heftmaschine.png",
	"biohazard_spitter":             "res://assets/ui/weapon_icons_extracted/weapon_icons2_04.png",
	"buro_tacker":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_01.png",
	"co2_feuerloescher":             "res://assets/ui/weapon_icons_extracted/weapon_icons1_16.png",
	"compliance_megaphon":           "res://assets/ui/weapon_icons_extracted/weapon_icons1_17.png",
	"dauer_praesentation":           "res://assets/ui/weapon_icons_extracted/weapon_icons1_18.png",
	"der_locher":                    "res://assets/ui/weapon_icons_extracted/weapon_icons1_02.png",
	"der_wischmopp":                 "res://assets/ui/weapon_icons_extracted/weapon_icons1_06.png",
	"fallakte":                      "res://assets/ui/weapon_icons_extracted/weapon_icons2_08.png",
	"gas9":                          "res://assets/ui/weapon_icons_extracted/weapon_icons1_03.png",
	"grease_gun":                    "res://assets/ui/weapon_icons_extracted/weapon_icons2_06.png",
	"improvisiertes_taschenmesser":  "res://assets/ui/weapon_icons_extracted/weapon_icons1_05.png",
	"kabel_peitsche":                "res://assets/ui/weapon_icons_extracted/weapon_icons1_08.png",
	"kaffeekanne_flammenwerfer":     "res://assets/ui/weapon_icons_extracted/weapon_icons1_15.png",
	"kettensaegen_regenschirm":      "res://assets/ui/weapon_icons_extracted/weapon_icons1_04.png",
	"locher_shotgun":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_07.png",
	"mainframe_stab":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_20.png",
	"meeting_protokoll":             "res://assets/ui/weapon_icons_extracted/weapon_icons2_17.png",
	"mikrowelle":                    "res://assets/ui/weapon_icons_extracted/weapon_icons1_14.png",
	"pager_bombe":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_11.png",
	"papier_shuriken":               "res://assets/ui/weapon_icons_extracted/weapon_icons2_09.png",
	"ping":                          "res://assets/ui/weapon_icons_extracted/weapon_icons2_22.png",
	"powerpoint":                    "res://assets/ui/weapon_icons_extracted/weapon_icons2_14.png",
	"redacted_file":                 "res://assets/ui/weapon_icons_extracted/weapon_icons2_23.png",
	"schluesselband_des_ruins":      "res://assets/ui/weapon_icons_extracted/weapon_icons1_13.png",
	"spreadsheet":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_16.png",
	"staplerpistole":                "res://assets/ui/weapon_icons_extracted/weapon_icons2_02.png",
	"staubsauger":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_03.png",
	"toaster_arm":                   "res://assets/ui/weapon_icons_extracted/weapon_icons1_01.png",
	"usb_granate":                   "res://assets/ui/weapon_icons_extracted/weapon_icons2_12.png",
}

## Character portraits — shop-sized copies (≤150×150px) in assets/ui/shop_icons/.
const CHAR_PORTRAIT_PATHS: Dictionary = {
	"albune":    "res://assets/ui/shop_icons_pretty/chr_albune.png",
	"carmen":    "res://assets/ui/shop_icons_pretty/chr_carmen.png",
	"dr_fleisch":"res://assets/ui/shop_icons_pretty/chr_dr_fleisch.png",
	"ingrid":    "res://assets/ui/shop_icons_pretty/chr_ingrid.png",
	"jurgen":    "res://assets/ui/shop_icons_pretty/chr_jurgen.png",
	"julius":    "",
	"klaus":     "res://assets/ui/shop_icons_pretty/chr_klaus.png",
	"kosta":     "res://assets/ui/shop_icons_pretty/chr_kosta.png",
	"maxim":     "res://assets/ui/shop_icons_pretty/chr_maxim.png",
	"null":      "res://assets/ui/shop_icons_pretty/chr_null.png",
	"robert":    "res://assets/ui/shop_icons_pretty/chr_robert.png",
	"roxy":      "res://assets/ui/shop_icons_pretty/chr_roxy.png",
	"sabine":    "res://assets/ui/shop_icons_pretty/chr_sabine.png",
	"unit_404":  "res://assets/ui/shop_icons_pretty/chr_unit_404.png",
}

## Artefakt powerup icons — shop-sized copies (≤150×150px) in assets/ui/shop_icons/.
const ARTEFAKT_ICON_PATHS: Dictionary = {
	"notfallkoffer":      "res://assets/ui/shop_icons_pretty/art_notfallkoffer.png",
	"sicherheitsausweis": "res://assets/ui/shop_icons_pretty/art_sicherheitsausweis.png",
	"ueberstunden_chip":  "res://assets/ui/shop_icons_pretty/art_ueberstunden_chip.png",
	"magnet_implantat":   "res://assets/ui/shop_icons_pretty/art_magnet_implantat.png",
}

## Unique / Leistungspaket icons — shop-sized copies (≤150×150px) in assets/ui/shop_icons/.
const UNIQUE_ICON_PATHS: Dictionary = {
	"golden_parachute":      "res://assets/ui/shop_icons_pretty/uniq_golden_parachute.png",
	"rootkit":               "res://assets/ui/shop_icons_pretty/uniq_rootkit.png",
	"kaffeefass_exzess":     "res://assets/ui/shop_icons_pretty/uniq_kaffeefass_exzess.png",
	"schwarzmarkt_garantie": "res://assets/ui/shop_icons_pretty/uniq_schwarzmarkt_garantie.png",
	"akte_x7":               "res://assets/ui/shop_icons_pretty/uniq_akte_x7.png",
	"unpaid_overtime":       "res://assets/ui/shop_icons_pretty/uniq_unpaid_overtime.png",
	"cyber_organik":         "res://assets/ui/shop_icons_pretty/uniq_cyber_organik.png",
	"neural_interface":      "res://assets/ui/shop_icons_pretty/uniq_neural_interface.png",
	"viral_code":            "res://assets/ui/shop_icons_pretty/uniq_viral_code.png",
	"precision_engineering": "res://assets/ui/shop_icons_pretty/uniq_precision_engineering.png",
	"system_malfunction":    "res://assets/ui/shop_icons_pretty/uniq_system_malfunction.png",
	"hostile_takeover":      "res://assets/ui/shop_icons_pretty/uniq_hostile_takeover.png",
}

## ELEG-03: "tier_prop" / "buy_fn" / "refund_fn" allow generic dispatch in _get_tier/_do_buy/_do_refund.
const BONI_ITEMS: Array[Dictionary] = [
	{ "id": "hp",            "label": "VITAL CORE",    "desc": "+10 max HP pro Stufe",               "max_tier": 5,
	  "tier_prop": &"hp_upgrades_bought",     "buy_fn": &"buy_hp_upgrade",           "refund_fn": &"refund_hp_upgrade" },
	{ "id": "speed",         "label": "MOBILITY MOD",  "desc": "+5% Bewegungsgeschwindigkeit",        "max_tier": 3,
	  "tier_prop": &"speed_upgrades_bought",  "buy_fn": &"buy_speed_upgrade",        "refund_fn": &"refund_speed_upgrade" },
	{ "id": "atk_spd",       "label": "REFLEX CHIP",   "desc": "+5% Angriffsgeschwindigkeit",         "max_tier": 3,
	  "tier_prop": &"attack_speed_upgrades",  "buy_fn": &"buy_attack_speed_upgrade", "refund_fn": &"refund_attack_speed_upgrade" },
	{ "id": "luck",          "label": "LUCK MODULE",   "desc": "+10% Luck pro Stufe",                 "max_tier": 3,
	  "tier_prop": &"luck_upgrades_bought",   "buy_fn": &"buy_luck_upgrade",         "refund_fn": &"refund_luck_upgrade" },
	{ "id": "aoe",           "label": "BLAST RADIUS",  "desc": "+10% AOE-Radius pro Stufe",           "max_tier": 3,
	  "tier_prop": &"aoe_upgrades_bought",    "buy_fn": &"buy_aoe_upgrade",          "refund_fn": &"refund_aoe_upgrade" },
	{ "id": "damage",        "label": "DAMAGE CORE",   "desc": "+5% Schaden pro Stufe",               "max_tier": 3,
	  "tier_prop": &"damage_upgrades_bought", "buy_fn": &"buy_damage_upgrade",       "refund_fn": &"refund_damage_upgrade" },
	{ "id": "xp",            "label": "XP AMPLIFIER",  "desc": "+10% XP-Gewinn pro Stufe",            "max_tier": 3,
	  "tier_prop": &"xp_upgrades_bought",     "buy_fn": &"buy_xp_upgrade",           "refund_fn": &"refund_xp_upgrade" },
	{ "id": "start_upgrade", "label": "LOADOUT PRIME", "desc": "Run startet mit einem Gratis-Upgrade", "max_tier": 1,
	  "tier_prop": &"start_upgrade_unlocked", "buy_fn": &"unlock_start_upgrade",     "refund_fn": &"refund_start_upgrade" },
]

const WAFFEN_ITEMS: Array[Dictionary] = [
	# --- STANDARD (immer im Pool) ---
	{ "id": "staubsauger",                 "label": "STAUBSAUGER",          "desc": "Vacuum-Suction + Kontaktschaden. Roxy-Starter.",          "max_tier": 1 },
	# --- TIER 1 (200-300 MC) ---
	{ "id": "toaster_arm",                 "label": "TOASTER ARM",          "desc": "Erhitzte Toast-Projektile. Klaus-Starter.",               "max_tier": 1 },
	{ "id": "buro_tacker",                 "label": "BUERO-TACKER",         "desc": "Schnelle Nahkampf-Tackerstift-Salven.",                   "max_tier": 1 },
	{ "id": "staplerpistole",              "label": "STAPLERPISTOLE",       "desc": "Hohe Feuerrate, geringer Schaden. Streut breit.",         "max_tier": 1 },
	{ "id": "locher_shotgun",              "label": "LOCHER-SHOTGUN",       "desc": "5-Projektil-Burst im Faecher. Kurze Reichweite.",         "max_tier": 1 },
	{ "id": "ping",                        "label": "PING",                 "desc": "Langsames Tracking-Projektil. Null-Starter.",             "max_tier": 1 },
	{ "id": "kabel_peitsche",              "label": "KABEL-PEITSCHE",       "desc": "Elektrische Peitsche. Kettenblitz bei Treffer.",          "max_tier": 1 },
	{ "id": "usb_granate",                 "label": "USB-STICK GRANATE",    "desc": "Wurf-Granate mit Kurzzuender. Kleiner AOE-Burst.",        "max_tier": 1 },
	# --- TIER 2 (350-450 MC) ---
	{ "id": "der_locher",                  "label": "DER LOCHER",           "desc": "Armor-Pierce-Schuss. Sabine-Starter.",                   "max_tier": 1 },
	{ "id": "mikrowelle",                  "label": "MIKROWELLE",           "desc": "AOE-Strahlung im Nahbereich. Unit-404-Starter.",          "max_tier": 1 },
	{ "id": "co2_feuerloescher",           "label": "CO2-FEUERLOESCHER",    "desc": "Eisstrahl: Slow + FROZEN-Status im Kegel.",               "max_tier": 1 },
	{ "id": "papier_shuriken",             "label": "PAPIER-SHURIKEN",      "desc": "Wurfsterne aus Bueropapier. Durchdringend + 30% SLOWED.",  "max_tier": 1 },
	{ "id": "powerpoint",                  "label": "POWERPOINT",           "desc": "PowerPoint-Fernbedienung. Betaeubender Laser-Pointer.",   "max_tier": 1 },
	{ "id": "kaffeekanne_flammenwerfer",   "label": "KAFFEEKANNE",          "desc": "Kaffeekanne-Flammenwerfer. Burning-Zone-Kegel.",          "max_tier": 1 },
	{ "id": "compliance_megaphon",         "label": "COMPLIANCE-MEGAPHON",  "desc": "AOE-Schockwelle + SILENCED-Status im Radius.",           "max_tier": 1 },
	{ "id": "dauer_praesentation",         "label": "DAUER-PRAESENTATION",  "desc": "Dauerhafter Frustrations-Strahl. WEAKENED-Debuff.",       "max_tier": 1 },
	# --- TIER 3 Charakter-Waffen (400-500 MC) ---
	{ "id": "biohazard_spitter",           "label": "BIOHAZARD SPITTER",    "desc": "Bio-Projektile + Gift-Pool. Dr.-Fleisch-Starter.",        "max_tier": 1 },
	{ "id": "meeting_protokoll",           "label": "MEETING-PROTOKOLL",    "desc": "Beschwort Alliierte Drohnen. Ingrid-Starter.",            "max_tier": 1 },
	{ "id": "spreadsheet",                 "label": "SPREADSHEET",          "desc": "Orbit-Tabellenkalkulationen. Formeln-Debuff. Kosta-Starter.", "max_tier": 1 },
	{ "id": "der_wischmopp",               "label": "DER WISCHMOPP",        "desc": "Kegel-Melee + Buff-Strip. Juergen-Starter.",              "max_tier": 1 },
	{ "id": "redacted_file",               "label": "REDACTED FILE",        "desc": "Klassifizierte Projektile. Tarnung bei Feuer. Carmen-Starter.", "max_tier": 1 },
	{ "id": "fallakte",                    "label": "FALLAKTE",             "desc": "Kreisende Leitz-Ordner im Spiralmuster. Maxim-Starter.",   "max_tier": 1 },
	{ "id": "grease_gun",                  "label": "GREASE GUN",           "desc": "Schmierstoff-Schuss: Knockback + SLOWED 3s. Robert-Starter.", "max_tier": 1 },
	# --- TIER 4 Premium (500-600 MC) ---
	{ "id": "improvisiertes_taschenmesser","label": "TASCHENMESSER",        "desc": "Backstab-Krit bei Flanke. Hoher Einzelschaden.",          "max_tier": 1 },
	{ "id": "kettensaegen_regenschirm",    "label": "KETTENSAEGE",          "desc": "Melee-Spinner + iFrame-Block beim Einsatz.",              "max_tier": 1 },
	{ "id": "schluesselband_des_ruins",    "label": "SCHLUESSELBAND",       "desc": "Orbit-Schlaeger + Boden-Slam beim Ableben.",              "max_tier": 1 },
	{ "id": "pager_bombe",                 "label": "RETRO-PAGER",          "desc": "AOE-Explosion + Slow-Zone beim Aufprall.",                "max_tier": 1 },
	{ "id": "aktenkoffer",                 "label": "AKTENKOFFER",          "desc": "Aktenkoffer des Schmerzes. Massiver Nahkampf-Smash.",     "max_tier": 1 },
	# --- TIER 5 Sonder-Buero (500-600 MC) ---
	{ "id": "gas9",                        "label": "GAS-9 GEHALTSFLINTE",  "desc": "3 Lohnabzuege im Faecher. WEAKENED 35% Chance.",         "max_tier": 1 },
	{ "id": "mainframe_stab",             "label": "MAINFRAME-STAB",       "desc": "Beschwört Akten-Dämonen. Kaffee-KI + CORRUPTED. ALBUNE-Starter.", "max_tier": 1 },
	{ "id": "ausbildungsleiter",          "label": "AUSBILDUNGSLEITER",    "desc": "Beschwört Praktikanten. Kaffee-Würfe + BURNING. Hohe Synergie mit Delegation.", "max_tier": 1 },
	{ "id": "automatische_heftmaschine", "label": "AUTOMATISCHE HEFTANLAGE", "desc": "Setzt bis zu 3 Tacker-Geschütze. 10. Treffer: BLEED + Stun. Explodiert beim Ableben.", "max_tier": 1 },
]

const CHARAKTER_ITEMS: Array[Dictionary] = [
	{ "id": "klaus",      "label": "KLAUS",       "desc": "Der Klassiker — ausgewogene Stats",         "max_tier": 1 },
	{ "id": "carmen",     "label": "CARMEN",      "desc": "Klassifizierte Akte. CEO-Floor abschliessen.", "max_tier": 1, "unlock_hint": "CEO-Floor abschliessen" },
	{ "id": "roxy",       "label": "ROXY",        "desc": "Schnell und aggressiv",                     "max_tier": 1 },
	{ "id": "unit_404",   "label": "UNIT-404",    "desc": "Mikrowellen-Strahlung. Schweigend.",        "max_tier": 1, "unlock_hint": "3 Bosse besiegen" },
	{ "id": "dr_fleisch", "label": "DR. FLEISCH", "desc": "Bio-Waffen. Unethisch effektiv.",           "max_tier": 1, "unlock_hint": "50 Map-Quest-Elites besiegen" },
	{ "id": "ingrid",     "label": "INGRID",      "desc": "Drohnen-Kommandantin. Meeting-Protokoll.", "max_tier": 1, "unlock_hint": "50 Verbündete-Kills" },
	{ "id": "kosta",      "label": "KOSTA",       "desc": "Tabellenkalkulationen. Orbit-Formeln.",     "max_tier": 1, "unlock_hint": "5 Runs abschliessen" },
	{ "id": "sabine",     "label": "SABINE",      "desc": "Locher-Shotgun. Armor Pierce. Verstoss.",   "max_tier": 1, "unlock_hint": "5 Bosse besiegen" },
	{ "id": "jurgen",     "label": "JUERGEN",     "desc": "Wischmopp. Reinigt den Flur.",              "max_tier": 1, "unlock_hint": "15 Event-Raeume besuchen" },
	{ "id": "null",       "label": "NULL",        "desc": "Letzter Charakter. Letzter Weg.",           "max_tier": 1, "unlock_hint": "Mit allen anderen gewinnen" },
	{ "id": "maxim",      "label": "MAXIM",       "desc": "Jurist. Orbiting-Fallakten. Bewegungsbefreit per Vertrag.", "max_tier": 1 },
	{ "id": "robert",     "label": "ROBERT",      "desc": "Aufzugstechniker. Grease Gun. Knockback + SLOWED.",        "max_tier": 1, "unlock_hint": "50 Zonen-Map-Quests abschliessen" },
	{ "id": "albune",     "label": "ALBUNE",      "desc": "Automated Legacy Backup. Akten-Dämonen-Beschwörer.",      "max_tier": 1, "unlock_hint": "100 Map-Quest-Truhen oeffnen" },
]

# GD-REV P2.1 / GD-001: Artefakte kommen jetzt aus MetaShopCatalog (einzige Preisquelle).
# Siehe _build_artefakt_items(). Dispatch über "catalog_id" → MetaProgression.buy_catalog_item.

const UNIQUE_ITEMS: Array[Dictionary] = [
	{ "id": "golden_parachute",       "label": "GOLDEN PARACHUTE",        "desc": "Bei Tod: Scrap → NCPFs 1:1. Kein Verlust.",                               "max_tier": 1, "char": "" },
	{ "id": "rootkit",                "label": "ROOTKIT",                 "desc": "Ping-markierte Gegner leiten 50% Schaden im Radius weiter. [NULL]",        "max_tier": 1, "char": "null" },
	{ "id": "kaffeefass_exzess",      "label": "KAFFEEFASS-EXZESS",       "desc": "Einmalige Wiederbelebung mit 50% HP + Kaffee-AoE. [KLAUS]",               "max_tier": 1, "char": "klaus" },
	{ "id": "schwarzmarkt_garantie",  "label": "SCHWARZMARKT-GARANTIE",   "desc": "DIY-Implantate verlieren Malus-Anteil. Nur Boni. [ROXY]",                 "max_tier": 1, "char": "roxy" },
	{ "id": "akte_x7",                "label": "AKTE X-7",                "desc": "Crit-Kills: 50% Chance auf Redacted-File-Drop. [CARMEN]",                 "max_tier": 1, "char": "carmen" },
	{ "id": "unpaid_overtime",        "label": "UNPAID OVERTIME",         "desc": "+10% Speed alle 10s (max +100%). Reset bei Raumwechsel. [KOSTA]",          "max_tier": 1, "char": "kosta" },
	{ "id": "cyber_organik",          "label": "CYBER-ORGANIK",           "desc": "FLESH+CHROME: Armor regen 1/10s. Lifesteal-Ueberschuss → temp. Armor.",   "max_tier": 1, "char": "" },
	{ "id": "neural_interface",       "label": "NEURAL-INTERFACE",        "desc": "NERVE+VOLT: Dash erzeugt Chain-Lightning (Schaden = Move-Speed).",        "max_tier": 1, "char": "" },
	{ "id": "viral_code",             "label": "VIRAL-CODE",              "desc": "GLITCH+FLESH: Status-Effekte springen mit 30% auf naechsten Gegner.",     "max_tier": 1, "char": "" },
	{ "id": "precision_engineering",  "label": "PRECISION-ENGINEERING",   "desc": "CHROME+NERVE: Kritische Treffer ignorieren Armor.",                       "max_tier": 1, "char": "" },
	{ "id": "system_malfunction",     "label": "SYSTEM-MALFUNCTION",      "desc": "VOLT+GLITCH: Gegner unter Overclocked explodieren (50% HP AoE).",         "max_tier": 1, "char": "" },
	{ "id": "hostile_takeover",       "label": "HOSTILE TAKEOVER",        "desc": "Bosse: +2 Scrap + Legendary. Gegner +15% HP.",                            "max_tier": 1, "char": "" },
]

var _current_tab: int = 0
var _tab_buttons: Array[Button] = []

@onready var _coins_label: Label = $Wrapper/WrapperContent/MarginContainer/RootVBox/Header/CoinsLabel
@onready var _items_vbox: VBoxContainer = $Wrapper/WrapperContent/MarginContainer/RootVBox/ShopScroll/ItemsContainer
@onready var _back_button: Button = $Wrapper/WrapperContent/MarginContainer/RootVBox/Footer/BackButton


func _ready() -> void:
	_setup_tab_buttons()
	_style_back_btn(_back_button)
	_back_button.pressed.connect(_on_back_pressed)
	_apply_items_margin()
	_switch_tab(0)
	_update_coins_label()


func _apply_items_margin() -> void:
	var scroll: ScrollContainer = $Wrapper/WrapperContent/MarginContainer/RootVBox/ShopScroll
	_items_vbox.get_parent().remove_child(_items_vbox)

	var center := CenterContainer.new()
	center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(center)

	var wrapper := MarginContainer.new()
	wrapper.custom_minimum_size = Vector2(SHOP_TABLE_WIDTH, 0)
	wrapper.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	wrapper.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wrapper.add_theme_constant_override("margin_left",  SHOP_TABLE_SIDE_PAD)
	wrapper.add_theme_constant_override("margin_right", SHOP_TABLE_SIDE_PAD)
	wrapper.add_theme_constant_override("margin_top",    0)
	wrapper.add_theme_constant_override("margin_bottom", 0)
	center.add_child(wrapper)

	_items_vbox.custom_minimum_size = Vector2(SHOP_TABLE_WIDTH - float(SHOP_TABLE_SIDE_PAD * 2), 0)
	_items_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrapper.add_child(_items_vbox)


func _setup_tab_buttons() -> void:
	var tab_bar: HBoxContainer = $Wrapper/WrapperContent/MarginContainer/RootVBox/TabBar
	for btn: Button in tab_bar.get_children():
		_tab_buttons.append(btn)
		var idx := _tab_buttons.size() - 1
		btn.pressed.connect(func() -> void: _switch_tab(idx))
	_update_tab_styles()


func _switch_tab(tab_index: int) -> void:
	_current_tab = tab_index
	if SFX:
		SFX.play("menu_select", -8.0)
	_update_tab_styles()
	_rebuild_items()


func _update_tab_styles() -> void:
	for i in _tab_buttons.size():
		_apply_tab_style(_tab_buttons[i], i == _current_tab)


func _apply_tab_style(btn: Button, selected: bool) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.071, 0.031, 0.09, 0.95) if selected else BG_SURFACE
	s.border_color = ACCENT_MAGENTA if selected else ACCENT_CYAN_L
	s.set_border_width_all(1)
	s.content_margin_left = 16.0
	s.content_margin_right = 16.0
	s.content_margin_top = 6.0
	s.content_margin_bottom = 6.0
	btn.add_theme_stylebox_override("normal", s)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.024, 0.063, 0.094, 0.95)
	h.border_color = ACCENT_MAGENTA if selected else ACCENT_CYAN
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", s)
	btn.add_theme_font_override("font", RAJDHANI)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", ACCENT_MAGENTA if selected else TEXT_DIM)
	btn.add_theme_color_override("font_hover_color", ACCENT_MAGENTA if selected else ACCENT_CYAN)


func _style_back_btn(btn: Button) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0, 0, 0, 0)
	s.set_border_width_all(0)
	s.content_margin_left = 12.0; s.content_margin_right = 12.0
	s.content_margin_top = 6.0; s.content_margin_bottom = 6.0
	for state: String in ["normal", "hover", "focus", "pressed"]:
		btn.add_theme_stylebox_override(state, s)
	btn.add_theme_font_override("font", RAJDHANI)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", TEXT_DIM)
	btn.add_theme_color_override("font_hover_color", ACCENT_CYAN)
	btn.add_theme_color_override("font_pressed_color", ACCENT_MAGENTA)


func _rebuild_items() -> void:
	for child in _items_vbox.get_children():
		child.queue_free()
	var items: Array = _get_items_for_tab(_current_tab).duplicate()
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.label < b.label)
	for item: Dictionary in items:
		_items_vbox.add_child(_make_item_card(item))


func _get_items_for_tab(tab: int) -> Array:
	match tab:
		0: return BONI_ITEMS
		1: return WAFFEN_ITEMS
		2: return CHARAKTER_ITEMS
		3: return _build_artefakt_items()
		4: return UNIQUE_ITEMS
	return []


## GD-REV P2.1: Artefakt-Items aus MetaShopCatalog ableiten (Preis nur dort definiert).
func _build_artefakt_items() -> Array:
	var out: Array = []
	for e in MetaShopCatalog.entries_for_category(&"artefakte"):
		out.append({
			"id": String(e["id"]),                 # String-Key für ARTEFAKT_ICON_PATHS / _get_tier
			"label": e["label"],
			"desc": e["desc"],
			# SWARM-ARCH-01: kein cost-Feld — Preis liest _item_price via catalog_id.
			"max_tier": int(e["max_tier"]),
			"tier_prop": e["tier_prop"],
			"catalog_id": e["id"],                 # StringName für buy_catalog_item
		})
	return out


func _get_icon_texture(item: Dictionary) -> Texture2D:
	var path := ""
	match _current_tab:
		1: path = WEAPON_ICON_PATHS.get(item.id, "")
		2: path = CHAR_PORTRAIT_PATHS.get(item.id, "")
		3: path = ARTEFAKT_ICON_PATHS.get(item.id, "")
		4: path = UNIQUE_ICON_PATHS.get(item.id, "")
	if path.is_empty() or not ResourceLoader.exists(path):
		return null
	var cached: Texture2D = _icon_cache.get(path)
	if cached != null:
		return cached
	var tex := load(path) as Texture2D
	if tex != null:
		_icon_cache[path] = tex
	return tex


func _make_icon_cell(item: Dictionary, is_owned: bool) -> PanelContainer:
	var icon_panel := PanelContainer.new()
	icon_panel.custom_minimum_size = Vector2(SHOP_ICON_DISPLAY_SIZE, SHOP_ICON_DISPLAY_SIZE)
	icon_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon_panel.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	icon_panel.clip_children = CanvasItem.CLIP_CHILDREN_ONLY

	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.020, 0.059, 0.035) if is_owned else Color(0.024, 0.055, 0.094)
	ps.border_color = ACCENT_CYAN_L
	ps.border_width_right = 1
	ps.content_margin_left   = 0.0
	ps.content_margin_right  = 1.0
	ps.content_margin_top    = 0.0
	ps.content_margin_bottom = 0.0
	icon_panel.add_theme_stylebox_override("panel", ps)

	if _current_tab == 0:
		var glyph_data: Array = BONI_GLYPHS.get(item.id, ["◈", ""])
		_build_glyph_content(icon_panel, glyph_data[0], glyph_data[1])
		return icon_panel

	var texture := _get_icon_texture(item)
	if texture == null:
		_build_glyph_content(icon_panel, "◈", "")
		return icon_panel

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_left",   0)
	pad.add_theme_constant_override("margin_right",  0)
	pad.add_theme_constant_override("margin_top",    0)
	pad.add_theme_constant_override("margin_bottom", 0)
	icon_panel.add_child(pad)
	var tex_pad := TextureRect.new()
	tex_pad.texture = texture
	tex_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_pad.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	tex_pad.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pad.add_child(tex_pad)
	return icon_panel


func _build_glyph_content(parent: PanelContainer, glyph: String, sublabel: String) -> void:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)

	var g_lbl := Label.new()
	g_lbl.text = glyph
	g_lbl.add_theme_font_override("font", MONO)
	g_lbl.add_theme_font_size_override("font_size", 30)
	g_lbl.add_theme_color_override("font_color", ACCENT_CYAN)
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(g_lbl)

	if not sublabel.is_empty():
		var s_lbl := Label.new()
		s_lbl.text = sublabel
		s_lbl.add_theme_font_override("font", MONO)
		s_lbl.add_theme_font_size_override("font_size", 11)
		s_lbl.add_theme_color_override("font_color", TEXT_DIM)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(s_lbl)

	parent.add_child(vbox)


func _add_pip_bar(parent: VBoxContainer, tier: int, max_tier: int) -> void:
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 3)
	pills.custom_minimum_size = Vector2(0, 4)
	for i in range(max_tier):
		var pill := Panel.new()
		pill.custom_minimum_size = Vector2(0, 4)
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pill_s := StyleBoxFlat.new()
		pill_s.bg_color = ACCENT_CYAN if i < tier else Color(0.05, 0.08, 0.10)
		pill.add_theme_stylebox_override("panel", pill_s)
		pills.add_child(pill)
	parent.add_child(pills)


## SWARM-ARCH-01: Preis kommt IMMER aus MetaShopCatalog (einzige Preisquelle).
## Die const-Dicts dieser Datei tragen keine cost-Felder mehr.
func _item_price(item: Dictionary) -> int:
	return MetaShopCatalog.price_of(StringName(item.get("catalog_id", item.id)))


func _make_item_card(item: Dictionary) -> PanelContainer:
	var tier      := _get_tier(item)
	var max_tier  : int  = item.max_tier
	var cost      : int  = _item_price(item)
	var is_free   := cost <= 0
	var is_maxed  := max_tier > 0 and tier >= max_tier
	var can_afford := MetaProgression != null and MetaProgression.can_afford(cost) and not is_free
	var can_refund := not is_free and tier > 0
	var has_hint  := "unlock_hint" in item

	var default_border := ACCENT_GREEN * Color(1, 1, 1, 0.35) if is_maxed else ACCENT_CYAN_L

	# ── Card shell ────────────────────────────────────────────────────────────
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(0, SHOP_ICON_DISPLAY_SIZE)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bg := StyleBoxFlat.new()
	bg.bg_color = BG_SURFACE
	bg.border_color = default_border
	bg.set_border_width_all(1)
	bg.content_margin_left   = 0.0
	bg.content_margin_right  = 0.0
	bg.content_margin_top    = 0.0
	bg.content_margin_bottom = 0.0
	card.add_theme_stylebox_override("panel", bg)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 0)
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	card.add_child(hbox)

	# ── Column 1 — compact icon block ─────────────────────────────────────────
	hbox.add_child(_make_icon_cell(item, is_maxed))

	# ── Column 2 — name + description (1fr) ──────────────────────────────────
	var text_wrap := MarginContainer.new()
	text_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_wrap.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	text_wrap.add_theme_constant_override("margin_left",   10)
	text_wrap.add_theme_constant_override("margin_right",  6)
	text_wrap.add_theme_constant_override("margin_top",    8)
	text_wrap.add_theme_constant_override("margin_bottom", 8)
	hbox.add_child(text_wrap)

	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 3)
	text_wrap.add_child(lv)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", ORBITRON)
	name_lbl.add_theme_font_size_override("font_size", 15)
	name_lbl.add_theme_color_override("font_color", TEXT_INK)
	name_lbl.text = item.label
	lv.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.add_theme_font_override("font", RAJDHANI)
	desc_lbl.add_theme_font_size_override("font_size", 15)
	desc_lbl.add_theme_color_override("font_color", TEXT_DIM)
	desc_lbl.text = item.desc
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(desc_lbl)

	# ── Column 3 — status (88px) ──────────────────────────────────────────────
	var sm := MarginContainer.new()
	sm.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sm.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	sm.add_theme_constant_override("margin_left",   4)
	sm.add_theme_constant_override("margin_right",  4)
	sm.add_theme_constant_override("margin_top",    8)
	sm.add_theme_constant_override("margin_bottom", 8)
	hbox.add_child(sm)

	var sv := VBoxContainer.new()
	sv.custom_minimum_size = Vector2(88, 0)
	sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 4)
	sm.add_child(sv)

	if has_hint:
		var hl := Label.new()
		hl.add_theme_font_override("font", MONO)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if tier > 0:
			hl.add_theme_font_size_override("font_size", 14)
			hl.add_theme_color_override("font_color", ACCENT_GREEN)
			hl.text = "// OWNED"
		else:
			hl.add_theme_font_size_override("font_size", 13)
			hl.add_theme_color_override("font_color", TEXT_FAINT)
			hl.text = item["unlock_hint"]
		sv.add_child(hl)
	elif is_free:
		var fl := Label.new()
		fl.add_theme_font_override("font", MONO)
		fl.add_theme_font_size_override("font_size", 14)
		fl.add_theme_color_override("font_color", TEXT_FAINT)
		fl.text = "STANDARD"
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(fl)
	elif is_maxed:
		var ml := Label.new()
		ml.add_theme_font_override("font", MONO)
		ml.add_theme_font_size_override("font_size", 14)
		ml.add_theme_color_override("font_color", ACCENT_GREEN)
		ml.text = "// MAX" if max_tier > 1 else "// OWNED"
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(ml)
		if max_tier > 1:
			_add_pip_bar(sv, tier, max_tier)
	elif max_tier > 1 and tier > 0:
		var tl := Label.new()
		tl.add_theme_font_override("font", MONO)
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", ACCENT_CYAN)
		tl.text = "TIER %d / %d" % [tier, max_tier]
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(tl)
		_add_pip_bar(sv, tier, max_tier)
		var cl := Label.new()
		cl.add_theme_font_override("font", MONO)
		cl.add_theme_font_size_override("font_size", 12)
		cl.add_theme_color_override("font_color", ACCENT_CYAN if can_afford else TEXT_FAINT)
		cl.text = "MC %d" % cost
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(cl)
	else:
		var cl := Label.new()
		cl.add_theme_font_override("font", MONO)
		cl.add_theme_font_size_override("font_size", 14)
		cl.add_theme_color_override("font_color", ACCENT_CYAN if can_afford else TEXT_FAINT)
		cl.text = "MC %d" % cost
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(cl)

	# ── Column 4 — actions (100px) ────────────────────────────────────────────
	var am := MarginContainer.new()
	am.size_flags_horizontal = Control.SIZE_SHRINK_END
	am.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	am.add_theme_constant_override("margin_left",   2)
	am.add_theme_constant_override("margin_right",  8)
	am.add_theme_constant_override("margin_top",    8)
	am.add_theme_constant_override("margin_bottom", 8)
	hbox.add_child(am)

	var rv := VBoxContainer.new()
	rv.custom_minimum_size = Vector2(78, 0)
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 4)
	am.add_child(rv)

	if has_hint:
		if tier > 0:
			var ob := Button.new()
			ob.text = "// OWNED"
			ob.disabled = true
			ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_owned_btn(ob)
			rv.add_child(ob)
		else:
			var lb := Button.new()
			lb.text = "LOCKED"
			lb.disabled = true
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_disabled_btn(lb)
			rv.add_child(lb)
	elif is_free:
		pass
	elif is_maxed:
		var ob := Button.new()
		ob.text = "// MAX" if max_tier > 1 else "// OWNED"
		ob.disabled = true
		ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_owned_btn(ob)
		rv.add_child(ob)
		if can_refund:
			var ref_btn := Button.new()
			ref_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			ref_btn.text = Loc.t("SHOP_REFUND")
			ref_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_refund_btn(ref_btn)
			ref_btn.pressed.connect(func() -> void: _do_refund(item))
			rv.add_child(ref_btn)
	else:
		var buy_btn := Button.new()
		buy_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		buy_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		buy_btn.text = Loc.t("SHOP_BUY")
		if can_afford:
			_style_buy_btn(buy_btn)
			buy_btn.pressed.connect(func() -> void: _do_buy(item))
		else:
			_style_disabled_btn(buy_btn)
			buy_btn.pressed.connect(func() -> void: _flash_rejection())
		rv.add_child(buy_btn)

		if can_refund:
			var ref_btn := Button.new()
			ref_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			ref_btn.text = Loc.t("SHOP_REFUND")
			ref_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_style_refund_btn(ref_btn)
			ref_btn.pressed.connect(func() -> void: _do_refund(item))
			rv.add_child(ref_btn)

	## Hover: magenta border flash, restores to state-appropriate color.
	card.mouse_entered.connect(func() -> void: bg.border_color = ACCENT_MAGENTA_L)
	card.mouse_exited.connect(func() -> void: bg.border_color = default_border)

	return card


func _style_buy_btn(btn: Button) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = BG_SURFACE
	s.border_color = ACCENT_CYAN_L
	s.set_border_width_all(1)
	s.content_margin_left = 10.0; s.content_margin_right = 10.0
	s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", s)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.024, 0.063, 0.094, 0.95)
	h.border_color = ACCENT_CYAN
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_font_override("font", MONO)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", ACCENT_CYAN)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)


func _style_owned_btn(btn: Button) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.008, 0.03, 0.016, 0.85)
	s.border_color = ACCENT_GREEN
	s.set_border_width_all(1)
	s.content_margin_left = 10.0; s.content_margin_right = 10.0
	s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("disabled", s)
	btn.add_theme_font_override("font", MONO)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", ACCENT_GREEN)
	btn.add_theme_color_override("font_disabled_color", ACCENT_GREEN)


func _style_disabled_btn(btn: Button) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.008, 0.012, 0.016, 0.65)
	s.border_color = TEXT_FAINT
	s.set_border_width_all(1)
	s.content_margin_left = 10.0; s.content_margin_right = 10.0
	s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("disabled", s)
	btn.add_theme_font_override("font", MONO)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", TEXT_FAINT)
	btn.add_theme_color_override("font_disabled_color", TEXT_FAINT)


func _style_refund_btn(btn: Button) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.04, 0.008, 0.016, 0.85)
	s.border_color = ACCENT_MAGENTA_L
	s.set_border_width_all(1)
	s.content_margin_left = 10.0; s.content_margin_right = 10.0
	s.content_margin_top = 4.0; s.content_margin_bottom = 4.0
	btn.add_theme_stylebox_override("normal", s)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.071, 0.031, 0.09, 0.95)
	h.border_color = ACCENT_MAGENTA
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_font_override("font", MONO)
	btn.add_theme_font_size_override("font_size", 17)
	btn.add_theme_color_override("font_color", ACCENT_MAGENTA_L)
	btn.add_theme_color_override("font_hover_color", ACCENT_MAGENTA)


func _update_coins_label() -> void:
	_coins_label.text = "MC %d" % (MetaProgression.meat_coins if MetaProgression else 0)


## ELEG-03: Generic dispatch — no more ~80-line match blocks per function.
## Boni + Artefakte carry "tier_prop"/"buy_fn"/"refund_fn" in their const dicts.
## Characters, Uniques and Weapons fall back to category-based dispatch via _current_tab.
func _get_tier(item: Dictionary) -> int:
	if not MetaProgression:
		return 0
	if "tier_prop" in item:
		var val = MetaProgression.get(item.tier_prop)
		return (1 if val else 0) if val is bool else int(val)
	match _current_tab:
		2: return 1 if MetaProgression.has_character_unlocked(item.id) else 0   # CHARAKTER
		4: return 1 if MetaProgression.is_unique_unlocked(StringName(item.id)) else 0  # UNIQUE
		_: return 1 if MetaProgression.has_weapon_unlocked(item.id) else 0      # WAFFEN + fallback


func _do_buy(item: Dictionary) -> void:
	if not MetaProgression:
		return
	var ok := false
	if "catalog_id" in item:
		ok = MetaProgression.buy_catalog_item(item.catalog_id)        # GD-REV P2.1
	elif "buy_fn" in item:
		ok = MetaProgression.call(item.buy_fn)
	else:
		# SWARM-ARCH-01: kein cost-Durchreichen mehr — MetaProgression bucht
		# den Katalogpreis (MetaShopCatalog.price_of) selbst.
		match _current_tab:
			2: ok = MetaProgression.unlock_character(item.id)           # CHARAKTER
			4: ok = MetaProgression.unlock_unique(StringName(item.id))  # UNIQUE
			_:                                                           # WAFFEN
				if _item_price(item) > 0:
					ok = MetaProgression.unlock_weapon(item.id)
	if ok:
		_flash_purchase()
		_refresh()


func _flash_purchase() -> void:
	var flash := Label.new()
	flash.text = Loc.t("SHOP_TRANSACTION_OK")
	flash.add_theme_font_override("font", MONO)
	flash.add_theme_font_size_override("font_size", 17)
	flash.add_theme_color_override("font_color", ACCENT_GREEN)
	flash.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	flash.offset_top = 60.0
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(flash, "modulate:a", 0.0, 1.2)
	tw.tween_callback(flash.queue_free)


func _flash_rejection() -> void:
	var flash := Label.new()
	flash.text = Loc.t("SHOP_NOT_ENOUGH") if Loc else "Nicht genug MeatCoins!"
	flash.add_theme_font_override("font", MONO)
	flash.add_theme_font_size_override("font_size", 17)
	flash.add_theme_color_override("font_color", ACCENT_RED)
	flash.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	flash.offset_top = 60.0
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(flash, "modulate:a", 0.0, 1.2)
	tw.tween_callback(flash.queue_free)


func _do_refund(item: Dictionary) -> void:
	if not MetaProgression:
		return
	var ok := false
	if "catalog_id" in item:
		ok = MetaProgression.refund_catalog_item(item.catalog_id)     # GD-REV P2.1
	elif "refund_fn" in item:
		ok = MetaProgression.call(item.refund_fn)
	else:
		# SWARM-ARCH-01: Refund-Betrag kommt aus MetaShopCatalog, nicht aus der UI.
		match _current_tab:
			2: ok = MetaProgression.refund_character(item.id)           # CHARAKTER
			4: ok = MetaProgression.refund_unique(StringName(item.id))  # UNIQUE
			_:                                                           # WAFFEN
				if _item_price(item) > 0:
					ok = MetaProgression.refund_weapon(item.id)
	if ok:
		_refresh()


func _refresh() -> void:
	_update_coins_label()
	_rebuild_items()


func _on_back_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()

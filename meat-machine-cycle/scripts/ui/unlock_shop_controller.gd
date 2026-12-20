## Unlock Shop — Corporate Benefits im MEAT-CORP-Pixelart-Terminal-Stil (MMC2D v0.4).
## Tabs: BONI / WAFFEN / CHARAKTERE / ARTEFAKTE / LEISTUNGSPAKET
## Kaufen + Refund pro Item (Preise ausschließlich aus MetaShopCatalog — SWARM-ARCH-01).
class_name UnlockShopController
extends Control

const _BG_TEX   := preload("res://assets/ui/pixel_menu/shop_bg_pixel.png")
const _COIN_TEX := preload("res://assets/pickups/coin/coin_01.png")

const SHOP_ICON_DISPLAY_SIZE := 84.0

## LOAD4-02: Session-Cache für Item-Icons (verhindert wiederholte Disk-Dekodierung beim Tab-Wechsel).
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
	"start_upgrade": ["★",  "PRIME"],
}

## Weapon sprites — extracted 150×150px icons generated from weapon_icons1/2.png.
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

const CHAR_PORTRAIT_PATHS: Dictionary = {
	"albune":     "res://assets/ui/shop_icons_pretty/chr_albune.png",
	"carmen":     "res://assets/ui/shop_icons_pretty/chr_carmen.png",
	"dr_fleisch": "res://assets/ui/shop_icons_pretty/chr_dr_fleisch.png",
	"ingrid":     "res://assets/ui/shop_icons_pretty/chr_ingrid.png",
	"jurgen":     "res://assets/ui/shop_icons_pretty/chr_jurgen.png",
	"julius":     "",
	"klaus":      "res://assets/ui/shop_icons_pretty/chr_klaus.png",
	"kosta":      "res://assets/ui/shop_icons_pretty/chr_kosta.png",
	"maxim":      "res://assets/ui/shop_icons_pretty/chr_maxim.png",
	"null":       "res://assets/ui/shop_icons_pretty/chr_null.png",
	"robert":     "res://assets/ui/shop_icons_pretty/chr_robert.png",
	"roxy":       "res://assets/ui/shop_icons_pretty/chr_roxy.png",
	"sabine":     "res://assets/ui/shop_icons_pretty/chr_sabine.png",
	"unit_404":   "res://assets/ui/shop_icons_pretty/chr_unit_404.png",
}

const ARTEFAKT_ICON_PATHS: Dictionary = {
	"notfallkoffer":      "res://assets/ui/shop_icons_pretty/art_notfallkoffer.png",
	"sicherheitsausweis": "res://assets/ui/shop_icons_pretty/art_sicherheitsausweis.png",
	"ueberstunden_chip":  "res://assets/ui/shop_icons_pretty/art_ueberstunden_chip.png",
	"magnet_implantat":   "res://assets/ui/shop_icons_pretty/art_magnet_implantat.png",
}

const UNIQUE_ICON_PATHS: Dictionary = {
	"random_access_memory":  "res://assets/ui/powerups/sliced/icons/powerup_icon_random_access_memory.png",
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
	{ "id": "mainframe_stab",              "label": "MAINFRAME-STAB",       "desc": "Beschwört Akten-Dämonen. Kaffee-KI + CORRUPTED. ALBUNE-Starter.", "max_tier": 1 },
	{ "id": "ausbildungsleiter",           "label": "AUSBILDUNGSLEITER",    "desc": "Beschwört Praktikanten. Kaffee-Würfe + BURNING. Hohe Synergie mit Delegation.", "max_tier": 1 },
	{ "id": "automatische_heftmaschine",   "label": "AUTOMATISCHE HEFTANLAGE", "desc": "Setzt bis zu 3 Tacker-Geschütze. 10. Treffer: BLEED + Stun. Explodiert beim Ableben.", "max_tier": 1 },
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
	{ "id": "jurgen",     "label": "JUERGEN",     "desc": "Wischmopp. Reinigt den Flur.",              "max_tier": 1, "unlock_hint": "15 PUSS-Shops besuchen" },
	{ "id": "null",       "label": "NULL",        "desc": "Letzter Charakter. Letzter Weg.",           "max_tier": 1, "unlock_hint": "Mit allen anderen gewinnen" },
	{ "id": "maxim",      "label": "MAXIM",       "desc": "Jurist. Orbiting-Fallakten. Bewegungsbefreit per Vertrag.", "max_tier": 1 },
	{ "id": "robert",     "label": "ROBERT",      "desc": "Aufzugstechniker. Grease Gun. Knockback + SLOWED.",        "max_tier": 1, "unlock_hint": "50 Zonen-Map-Quests abschliessen" },
	{ "id": "albune",     "label": "ALBUNE",      "desc": "Automated Legacy Backup. Akten-Dämonen-Beschwörer.",      "max_tier": 1, "unlock_hint": "100 Map-Quest-Truhen oeffnen" },
]

# GD-REV P2.1 / GD-001: Artefakte kommen aus MetaShopCatalog (einzige Preisquelle).
const UNIQUE_ITEMS: Array[Dictionary] = [
	{ "id": "random_access_memory",   "label": "RANDOM ACCESS MEMORY",    "desc": "Beim Level-Up erscheint eine zusaetzliche 4. Upgrade-Karte.",           "max_tier": 1, "char": "" },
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
	{ "id": "system_malfunction",     "label": "SYSTEM-MALFUNCTION",      "desc": "VOLT+GLITCH: Gegner unter Shock/Corrupted/Overclocked explodieren (50% HP AoE).", "max_tier": 1, "char": "" },
	{ "id": "hostile_takeover",       "label": "HOSTILE TAKEOVER",        "desc": "Bosse: +2 Scrap + Legendary. Gegner +15% HP.",                            "max_tier": 1, "char": "" },
]

const _TAB_DEFS: Array[Dictionary] = [
	{ "name": "BoniTab",           "label": "BONI",           "loc_key": "SHOP_TAB_BONI" },
	{ "name": "WaffenTab",         "label": "WAFFEN",         "loc_key": "SHOP_TAB_WEAPONS" },
	{ "name": "CharaktereTab",     "label": "CHARAKTERE",     "loc_key": "SHOP_TAB_CHARS" },
	{ "name": "ArtefakteTab",      "label": "ARTEFAKTE",      "loc_key": "SHOP_TAB_ARTIFACTS" },
	{ "name": "LeistungspaketTab", "label": "LEISTUNGSPAKET", "loc_key": "SHOP_TAB_BUNDLE" },
]

var _current_tab: int = 0
var _tab_buttons: Array[Button] = []
var _ui_root: Control = null
var _coins_label: Label = null
var _items_vbox: VBoxContainer = null
var _scroll: ScrollContainer = null
var _back_button: Button = null
var _title_label: Label = null
var _banner_tween: Tween = null
var _leaving: bool = false


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_build_ui()
	_switch_tab(0, false)
	_update_coins_label()
	if not _tab_buttons.is_empty() and is_instance_valid(_tab_buttons[0]):
		_tab_buttons[0].grab_focus.call_deferred()


func _exit_tree() -> void:
	if is_instance_valid(_banner_tween):
		_banner_tween.kill()
		_banner_tween = null
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _build_ui() -> void:
	var lb := ColorRect.new()
	lb.color = Color.BLACK
	lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lb)

	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(arc)

	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	arc.add_child(_ui_root)

	# Pixelart Vault Backdrop (640x360 NEAREST)
	var bg := TextureRect.new()
	bg.name = "ShopBackdrop"
	bg.texture = _BG_TEX
	bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(bg)

	var scrim := ColorRect.new()
	scrim.color = Color(0.02, 0.032, 0.052, 0.34)
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ui_root.add_child(scrim)

	# Zentrales MEAT-CORP-Pixelart-Terminal (laesst links Spind/Vitrine & rechts Regal/Monitor sichtbar!)
	var terminal := PanelContainer.new()
	terminal.name = "ShopTerminal"
	terminal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	terminal.anchor_left = 0.135
	terminal.anchor_top = 0.045
	terminal.anchor_right = 0.865
	terminal.anchor_bottom = 0.955
	terminal.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(26.0, 20.0))
	_ui_root.add_child(terminal)

	var root_vbox := VBoxContainer.new()
	root_vbox.name = "RootVBox"
	root_vbox.add_theme_constant_override("separation", 12)
	terminal.add_child(root_vbox)

	# 1) Hazard-Strip ganz oben
	root_vbox.add_child(PixelMenuStyle.make_hazard_bar(10.0))

	# 2) Kopfzeile: Titel links, MeatCoins-Badge rechts
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 16)
	root_vbox.add_child(header)

	var title_col := VBoxContainer.new()
	title_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_col.add_theme_constant_override("separation", 2)
	header.add_child(title_col)

	_title_label = Label.new()
	_title_label.name = "TitleLabel"
	_title_label.text = "// %s //" % (Loc.t("MENU_BENEFITS") if Loc else "CORPORATE BENEFITS")
	_title_label.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_title_label.add_theme_font_size_override("font_size", 28)
	_title_label.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	title_col.add_child(_title_label)

	var sub_lbl := Label.new()
	sub_lbl.text = Loc.t("SHOP_META_SUB") if Loc else "● MEAT CORP META-KATALOG  ·  FREISCHALTEN & REFUND"
	sub_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	title_col.add_child(sub_lbl)

	var coins_badge := PanelContainer.new()
	coins_badge.name = "CoinsBadge"
	coins_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coins_badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_badge.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 26.0, 18.0, 8.0))
	header.add_child(coins_badge)

	var coins_row := HBoxContainer.new()
	coins_row.add_theme_constant_override("separation", 10)
	coins_badge.add_child(coins_row)

	var coin_icon := TextureRect.new()
	coin_icon.texture = _COIN_TEX
	coin_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	coin_icon.custom_minimum_size = Vector2(26, 26)
	coin_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	coin_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	coin_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(coin_icon)

	_coins_label = Label.new()
	_coins_label.name = "CoinsLabel"
	_coins_label.text = "MC 0"
	_coins_label.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	_coins_label.add_theme_font_size_override("font_size", 20)
	_coins_label.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	_coins_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	coins_row.add_child(_coins_label)

	root_vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.34)))

	# 3) Tab-Leiste (5 Kategorien)
	var tab_bar := HBoxContainer.new()
	tab_bar.name = "TabBar"
	tab_bar.add_theme_constant_override("separation", 8)
	root_vbox.add_child(tab_bar)

	_tab_buttons.clear()
	for i: int in range(_TAB_DEFS.size()):
		var tdef: Dictionary = _TAB_DEFS[i]
		var tbtn := Button.new()
		tbtn.name = str(tdef["name"])
		tbtn.text = str(tdef["label"])
		tbtn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size = Vector2(0, 44)
		var tab_idx := i
		tbtn.pressed.connect(func() -> void: _switch_tab(tab_idx))
		tab_bar.add_child(tbtn)
		_tab_buttons.append(tbtn)

	# 4) Scrollbarer Item-Bereich im eingelassenen CRT-Rahmen
	var list_inset := PanelContainer.new()
	list_inset.name = "ListInset"
	list_inset.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	list_inset.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list_inset.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(14.0, 12.0))
	root_vbox.add_child(list_inset)

	_scroll = ScrollContainer.new()
	_scroll.name = "ShopScroll"
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	list_inset.add_child(_scroll)

	_items_vbox = VBoxContainer.new()
	_items_vbox.name = "ItemsContainer"
	_items_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_items_vbox.add_theme_constant_override("separation", 8)
	_scroll.add_child(_items_vbox)

	# 5) Footer: ZURUECK-Button links, Steuerung Mitte, Aktenzeichen rechts
	root_vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.28)))

	var footer := HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 16)
	root_vbox.add_child(footer)

	_back_button = Button.new()
	_back_button.name = "BackButton"
	var back_txt := Loc.t("SAVE_BACK") if Loc and Loc.t("SAVE_BACK") != "SAVE_BACK" else "ZURÜCK"
	_back_button.text = "< %s" % back_txt
	_back_button.custom_minimum_size = Vector2(220, 50)
	PixelMenuStyle.apply_pixel_button(_back_button, &"cyan", 17, 50.0)
	_back_button.pressed.connect(_on_back_pressed)
	footer.add_child(_back_button)

	var hint_lbl := Label.new()
	hint_lbl.text = Loc.t("SHOP_HINT") if Loc else "[Q / E] SWITCH TAB  ·  [ESC] BACK"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	hint_lbl.add_theme_font_size_override("font_size", 13)
	hint_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL)
	footer.add_child(hint_lbl)

	var ref_lbl := Label.new()
	ref_lbl.text = "BENEFITS §4.2.A"
	ref_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ref_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	ref_lbl.add_theme_font_size_override("font_size", 12)
	ref_lbl.add_theme_color_override("font_color", Color(1.0, 0.722, 0.31, 0.75))
	footer.add_child(ref_lbl)


func _switch_tab(tab_index: int, play_sfx: bool = true) -> void:
	_current_tab = clampi(tab_index, 0, _tab_buttons.size() - 1)
	if play_sfx and SFX:
		SFX.play("menu_select", -8.0)
	_update_tab_styles()
	_rebuild_items(false)
	if _scroll:
		_scroll.scroll_vertical = 0
	if _current_tab >= 0 and _current_tab < _tab_buttons.size() and is_instance_valid(_tab_buttons[_current_tab]):
		_tab_buttons[_current_tab].grab_focus.call_deferred()


func _update_tab_styles() -> void:
	for i: int in range(_tab_buttons.size()):
		var btn: Button = _tab_buttons[i]
		var selected: bool = (i == _current_tab)
		var count_str := _tab_progress_suffix(i)
		var loc_key := str(_TAB_DEFS[i].get("loc_key", ""))
		var tab_lbl := Loc.t(loc_key) if (Loc and not loc_key.is_empty()) else str(_TAB_DEFS[i]["label"])
		btn.text = "%s %s" % [tab_lbl, count_str]
		_apply_tab_style(btn, selected)


func _tab_progress_suffix(tab_idx: int) -> String:
	var items: Array = _get_items_for_tab(tab_idx)
	if items.is_empty() or not MetaProgression:
		return ""
	var owned := 0
	for item: Dictionary in items:
		var tier := _get_tier_for_tab(item, tab_idx)
		var max_t: int = int(item.get("max_tier", 1))
		if tier >= max_t and max_t > 0:
			owned += 1
	return "(%d/%d)" % [owned, items.size()]


func _apply_tab_style(btn: Button, selected: bool) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.145, 0.085, 0.025, 0.96) if selected else Color(0.055, 0.082, 0.125, 0.88)
	s.border_color = PixelMenuStyle.COL_AMBER_BRIGHT if selected else Color(0.153, 0.898, 1.0, 0.32)
	s.set_border_width_all(2 if selected else 1)
	s.content_margin_left = 12.0
	s.content_margin_right = 12.0
	s.content_margin_top = 8.0
	s.content_margin_bottom = 8.0

	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = Color(0.175, 0.105, 0.032, 0.98) if selected else Color(0.075, 0.125, 0.185, 0.95)
	h.border_color = PixelMenuStyle.COL_AMBER_BRIGHT if selected else PixelMenuStyle.COL_CYAN

	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD if selected else PixelMenuStyle.FONT_PIXEL)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT if selected else PixelMenuStyle.COL_STEEL_DIM)
	btn.add_theme_color_override("font_hover_color", Color.WHITE if selected else PixelMenuStyle.COL_CYAN_BRIGHT)
	btn.add_theme_color_override("font_focus_color", Color.WHITE if selected else PixelMenuStyle.COL_CYAN_BRIGHT)


func _collect_focusable_buttons(node: Node, out: Array[Button]) -> void:
	if node is Button:
		var b := node as Button
		if b.visible and not b.disabled and b.focus_mode != Control.FOCUS_NONE:
			out.append(b)
	for c in node.get_children():
		_collect_focusable_buttons(c, out)


func _rebuild_items(preserve_focus: bool = true) -> void:
	if not _items_vbox:
		return
	var had_item_focus := false
	var prev_card_idx := -1
	var prev_btn_idx := 0
	var vp := get_viewport()
	if preserve_focus and vp != null:
		var focus_owner := vp.gui_get_focus_owner()
		if is_instance_valid(focus_owner) and _items_vbox.is_ancestor_of(focus_owner):
			had_item_focus = true
			var old_cards := _items_vbox.get_children()
			for ci in old_cards.size():
				var card: Node = old_cards[ci]
				if card == focus_owner or card.is_ancestor_of(focus_owner):
					prev_card_idx = ci
					var btns: Array[Button] = []
					_collect_focusable_buttons(card, btns)
					var bi := btns.find(focus_owner)
					if bi >= 0:
						prev_btn_idx = bi
					break
	for child: Node in _items_vbox.get_children():
		_items_vbox.remove_child(child)
		child.queue_free()
	var items: Array = _get_items_for_tab(_current_tab).duplicate()
	items.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return str(a.label) < str(b.label))
	for item: Dictionary in items:
		_items_vbox.add_child(_make_item_card(item))
	if had_item_focus:
		var new_cards := _items_vbox.get_children()
		var target_btn: Button = null
		if prev_card_idx >= 0 and prev_card_idx < new_cards.size():
			var btns: Array[Button] = []
			_collect_focusable_buttons(new_cards[prev_card_idx], btns)
			if not btns.is_empty():
				target_btn = btns[clampi(prev_btn_idx, 0, btns.size() - 1)]
		if target_btn == null:
			var all_btns: Array[Button] = []
			_collect_focusable_buttons(_items_vbox, all_btns)
			if not all_btns.is_empty():
				target_btn = all_btns[0]
		if target_btn != null:
			target_btn.grab_focus.call_deferred()
		elif _current_tab >= 0 and _current_tab < _tab_buttons.size() and is_instance_valid(_tab_buttons[_current_tab]):
			_tab_buttons[_current_tab].grab_focus.call_deferred()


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
			"id": String(e["id"]),
			"label": e["label"],
			"desc": e["desc"],
			# SWARM-ARCH-01: kein cost-Feld — Preis liest _item_price via catalog_id.
			"max_tier": int(e["max_tier"]),
			"tier_prop": e["tier_prop"],
			"catalog_id": e["id"],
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
	icon_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon_panel.custom_minimum_size = Vector2(SHOP_ICON_DISPLAY_SIZE, SHOP_ICON_DISPLAY_SIZE)
	icon_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	icon_panel.size_flags_vertical   = Control.SIZE_SHRINK_CENTER

	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.032, 0.088, 0.058, 0.96) if is_owned else Color(0.035, 0.055, 0.092, 0.96)
	ps.border_color = PixelMenuStyle.COL_GREEN if is_owned else Color(0.153, 0.898, 1.0, 0.42)
	ps.set_border_width_all(2)
	ps.content_margin_left   = 4.0
	ps.content_margin_right  = 4.0
	ps.content_margin_top    = 4.0
	ps.content_margin_bottom = 4.0
	icon_panel.add_theme_stylebox_override("panel", ps)

	if _current_tab == 0:
		var glyph_data: Array = BONI_GLYPHS.get(item.id, ["◈", ""])
		_build_glyph_content(icon_panel, str(glyph_data[0]), str(glyph_data[1]), is_owned)
		return icon_panel

	var texture := _get_icon_texture(item)
	if texture == null:
		_build_glyph_content(icon_panel, "◈", "", is_owned)
		return icon_panel

	var tex_rect := TextureRect.new()
	tex_rect.texture = texture
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex_rect.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tex_rect.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_panel.add_child(tex_rect)
	return icon_panel


func _build_glyph_content(parent: PanelContainer, glyph: String, sublabel: String, is_owned: bool) -> void:
	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_theme_constant_override("separation", 2)

	var g_lbl := Label.new()
	g_lbl.text = glyph
	g_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	g_lbl.add_theme_font_size_override("font_size", 28)
	g_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN if is_owned else PixelMenuStyle.COL_AMBER_BRIGHT)
	g_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(g_lbl)

	if not sublabel.is_empty():
		var s_lbl := Label.new()
		s_lbl.text = sublabel
		s_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		s_lbl.add_theme_font_size_override("font_size", 11)
		s_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
		s_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vbox.add_child(s_lbl)

	parent.add_child(vbox)


func _add_pip_bar(parent: VBoxContainer, tier: int, max_tier: int) -> void:
	var pills := HBoxContainer.new()
	pills.add_theme_constant_override("separation", 4)
	pills.custom_minimum_size = Vector2(0, 6)
	for i: int in range(max_tier):
		var pill := ColorRect.new()
		pill.custom_minimum_size = Vector2(0, 6)
		pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pill.color = PixelMenuStyle.COL_AMBER_BRIGHT if i < tier else Color(0.12, 0.17, 0.24, 0.9)
		pills.add_child(pill)
	parent.add_child(pills)


## SWARM-ARCH-01: Preis kommt IMMER aus MetaShopCatalog (einzige Preisquelle).
func _item_price(item: Dictionary) -> int:
	return MetaShopCatalog.price_of(StringName(item.get("catalog_id", item.id)))


func _loc_or_fallback(key: String, fallback: String) -> String:
	if Loc and not key.is_empty():
		var translated := Loc.t(key)
		if translated != key:
			return translated
	return fallback


func _localized_item_label(item: Dictionary) -> String:
	var id_up := str(item.id).to_upper()
	match _current_tab:
		1:
			return _loc_or_fallback("WEAPON_%s_NAME" % id_up, str(item.label)).to_upper()
		2:
			return _loc_or_fallback("CHAR_NAME_%s" % id_up, str(item.label)).to_upper()
		3:
			return _loc_or_fallback("SHOP_ART_%s_NAME" % id_up, str(item.label)).to_upper()
	return str(item.label)


func _localized_item_desc(item: Dictionary) -> String:
	var id_up := str(item.id).to_upper()
	match _current_tab:
		0:
			return _loc_or_fallback("SHOP_BONI_%s_DESC" % id_up, str(item.desc))
		3:
			return _loc_or_fallback("SHOP_ART_%s_DESC" % id_up, str(item.desc))
	return str(item.desc)


func _localized_unlock_hint(item: Dictionary) -> String:
	var id_up := str(item.id).to_upper()
	var base := _loc_or_fallback("SHOP_UNLOCK_%s" % id_up, str(item.get("unlock_hint", "")))
	if MetaProgression:
		var prog := MetaProgression.get_character_unlock_progress(StringName(item.id))
		if prog != "":
			return "%s  %s" % [base, prog]
	return base


func _make_item_card(item: Dictionary) -> PanelContainer:
	var tier      := _get_tier(item)
	var max_tier  : int  = int(item.max_tier)
	var cost      : int  = _item_price(item)
	var is_free   := cost <= 0
	var is_maxed  := max_tier > 0 and tier >= max_tier
	var can_afford := MetaProgression != null and MetaProgression.can_afford(cost) and not is_free
	var can_refund := not is_free and tier > 0
	if can_refund and _current_tab == 1 and MetaProgression:
		can_refund = StringName(item.id) in MetaProgression.unlocked_weapon_ids
	var has_hint  := "unlock_hint" in item

	var default_border := Color(0.231, 0.878, 0.486, 0.58) if is_maxed else Color(0.153, 0.898, 1.0, 0.26)
	var default_bg     := Color(0.036, 0.082, 0.062, 0.92) if is_maxed else Color(0.052, 0.074, 0.112, 0.92)

	var card := PanelContainer.new()
	card.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	card.custom_minimum_size = Vector2(0, 98.0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var bg := StyleBoxFlat.new()
	bg.bg_color = default_bg
	bg.border_color = default_border
	bg.set_border_width_all(2 if is_maxed else 1)
	bg.content_margin_left   = 10.0
	bg.content_margin_right  = 12.0
	bg.content_margin_top    = 7.0
	bg.content_margin_bottom = 7.0
	card.add_theme_stylebox_override("panel", bg)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	card.add_child(hbox)

	# 1) Pixelart-Icon-Box
	hbox.add_child(_make_icon_cell(item, is_maxed))

	# 2) Titel + Beschreibung
	var lv := VBoxContainer.new()
	lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lv.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	lv.add_theme_constant_override("separation", 4)
	hbox.add_child(lv)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN_BRIGHT if is_maxed else PixelMenuStyle.COL_PAPER)
	name_lbl.text = _localized_item_label(item)
	lv.add_child(name_lbl)

	var desc_lbl := Label.new()
	desc_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	desc_lbl.add_theme_font_size_override("font_size", 14)
	desc_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	desc_lbl.text = _localized_item_desc(item)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lv.add_child(desc_lbl)

	# 3) Status & Preis
	var sv := VBoxContainer.new()
	sv.custom_minimum_size = Vector2(150, 0)
	sv.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sv.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	sv.alignment = BoxContainer.ALIGNMENT_CENTER
	sv.add_theme_constant_override("separation", 5)
	hbox.add_child(sv)

	if has_hint:
		var hl := Label.new()
		hl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD if tier > 0 else PixelMenuStyle.FONT_MONO)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		if tier > 0:
			hl.add_theme_font_size_override("font_size", 13)
			hl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN)
			hl.text = "✓ " + (Loc.t("SHOP_OWNED") if Loc else "OWNED")
		else:
			hl.add_theme_font_size_override("font_size", 12)
			hl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
			hl.text = _localized_unlock_hint(item)
		sv.add_child(hl)
	elif is_free:
		var fl := Label.new()
		fl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		fl.add_theme_font_size_override("font_size", 12)
		fl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
		fl.text = Loc.t("SHOP_DEFAULT") if Loc else "DEFAULT"
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(fl)
	elif is_maxed:
		var ml := Label.new()
		ml.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		ml.add_theme_font_size_override("font_size", 13)
		ml.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN)
		ml.text = "✓ MAX" if max_tier > 1 else (Loc.t("SHOP_OWNED") if Loc else "✓ OWNED")
		ml.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(ml)
		if max_tier > 1:
			_add_pip_bar(sv, tier, max_tier)
	elif max_tier > 1 and tier > 0:
		var tl := Label.new()
		tl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		tl.add_theme_font_size_override("font_size", 12)
		tl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
		tl.text = (Loc.t("SHOP_TIER_FMT") if Loc else "TIER %d / %d") % [tier, max_tier]
		tl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(tl)
		_add_pip_bar(sv, tier, max_tier)
		var cl := Label.new()
		cl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		cl.add_theme_font_size_override("font_size", 13)
		cl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT if can_afford else PixelMenuStyle.COL_STEEL_DIM)
		cl.text = "%d MC" % cost
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(cl)
	else:
		var cl := Label.new()
		cl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		cl.add_theme_font_size_override("font_size", 15)
		cl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT if can_afford else PixelMenuStyle.COL_STEEL_DIM)
		cl.text = "%d MC" % cost
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sv.add_child(cl)

	# 4) Aktions-Buttons (Kaufen / Refund / Owned / Locked)
	var rv := VBoxContainer.new()
	rv.custom_minimum_size = Vector2(158, 0)
	rv.size_flags_horizontal = Control.SIZE_SHRINK_END
	rv.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	rv.alignment = BoxContainer.ALIGNMENT_CENTER
	rv.add_theme_constant_override("separation", 6)
	hbox.add_child(rv)

	if has_hint:
		if tier > 0:
			var ob := _make_compact_btn(Loc.t("SHOP_OWNED") if Loc else "✓ OWNED", PixelMenuStyle.COL_GREEN, Color(0.03, 0.10, 0.06, 0.9), true)
			rv.add_child(ob)
		else:
			var lb := _make_compact_btn(Loc.t("SHOP_LOCKED") if Loc else "LOCKED", PixelMenuStyle.COL_STEEL_DIM, Color(0.04, 0.05, 0.08, 0.8), true)
			rv.add_child(lb)
	elif is_free:
		var sb_std := _make_compact_btn(Loc.t("SHOP_ACTIVE") if Loc else "ACTIVE", PixelMenuStyle.COL_CYAN, Color(0.04, 0.08, 0.12, 0.85), true)
		rv.add_child(sb_std)
	elif is_maxed:
		var ob := _make_compact_btn("✓ MAX" if max_tier > 1 else (Loc.t("SHOP_OWNED") if Loc else "✓ OWNED"), PixelMenuStyle.COL_GREEN, Color(0.03, 0.10, 0.06, 0.9), true)
		rv.add_child(ob)
		if can_refund:
			var ref_btn := _make_compact_btn(Loc.t("SHOP_REFUND") if Loc else "REFUND", PixelMenuStyle.COL_DANGER_SOFT, Color(0.13, 0.03, 0.05, 0.92), false, PixelMenuStyle.COL_DANGER)
			ref_btn.pressed.connect(func() -> void: _do_refund(item))
			rv.add_child(ref_btn)
	else:
		var buy_text := Loc.t("SHOP_BUY") if Loc else "KAUFEN"
		var buy_btn: Button
		if can_afford:
			buy_btn = _make_compact_btn(buy_text, PixelMenuStyle.COL_AMBER_BRIGHT, Color(0.16, 0.09, 0.02, 0.95), false, PixelMenuStyle.COL_AMBER)
			buy_btn.pressed.connect(func() -> void: _do_buy(item))
		else:
			buy_btn = _make_compact_btn(buy_text, PixelMenuStyle.COL_STEEL_DIM, Color(0.05, 0.06, 0.09, 0.82), false, Color(0.28, 0.35, 0.44, 0.7))
			buy_btn.pressed.connect(func() -> void: _flash_rejection())
		rv.add_child(buy_btn)

		if can_refund:
			var ref_btn := _make_compact_btn(Loc.t("SHOP_REFUND") if Loc else "REFUND", PixelMenuStyle.COL_DANGER_SOFT, Color(0.13, 0.03, 0.05, 0.92), false, PixelMenuStyle.COL_DANGER)
			ref_btn.pressed.connect(func() -> void: _do_refund(item))
			rv.add_child(ref_btn)

	card.mouse_entered.connect(func() -> void:
		bg.border_color = PixelMenuStyle.COL_CYAN
		bg.bg_color = Color(0.075, 0.112, 0.165, 0.96) if not is_maxed else Color(0.045, 0.105, 0.078, 0.96)
	)
	card.mouse_exited.connect(func() -> void:
		bg.border_color = default_border
		bg.bg_color = default_bg
	)

	return card


func _make_compact_btn(label_txt: String, fg: Color, bg_col: Color, is_disabled: bool, border_col: Color = Color.TRANSPARENT) -> Button:
	var btn := Button.new()
	btn.text = label_txt.to_upper()
	btn.disabled = is_disabled
	btn.custom_minimum_size = Vector2(148, 36)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if is_disabled else Control.CURSOR_POINTING_HAND

	var bcol := fg if border_col == Color.TRANSPARENT else border_col
	var s := StyleBoxFlat.new()
	s.bg_color = bg_col
	s.border_color = bcol
	s.set_border_width_all(2)
	s.content_margin_left = 10.0
	s.content_margin_right = 10.0
	s.content_margin_top = 5.0
	s.content_margin_bottom = 5.0

	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = bg_col.lightened(0.16)
	h.border_color = Color.WHITE if not is_disabled else bcol

	btn.add_theme_stylebox_override("normal", s)
	btn.add_theme_stylebox_override("hover", h)
	btn.add_theme_stylebox_override("pressed", h)
	btn.add_theme_stylebox_override("focus", h)
	btn.add_theme_stylebox_override("disabled", s)
	btn.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", fg)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", fg)
	return btn


func _update_coins_label() -> void:
	if _coins_label:
		_coins_label.text = "%d MC" % (MetaProgression.meat_coins if MetaProgression else 0)


func _get_tier(item: Dictionary) -> int:
	return _get_tier_for_tab(item, _current_tab)


func _get_tier_for_tab(item: Dictionary, tab_idx: int) -> int:
	if not MetaProgression:
		return 0
	if "tier_prop" in item:
		var val = MetaProgression.get(item.tier_prop)
		return (1 if val else 0) if val is bool else int(val)
	match tab_idx:
		2: return 1 if MetaProgression.has_character_unlocked(item.id) else 0
		4: return 1 if MetaProgression.is_unique_unlocked(StringName(item.id)) else 0
		_: return 1 if MetaProgression.has_weapon_unlocked(item.id) else 0


func _do_buy(item: Dictionary) -> void:
	if not MetaProgression:
		return
	var ok := false
	if "catalog_id" in item:
		ok = MetaProgression.buy_catalog_item(item.catalog_id)
	elif "buy_fn" in item:
		ok = MetaProgression.call(item.buy_fn)
	else:
		match _current_tab:
			2: ok = MetaProgression.unlock_character(item.id)
			4: ok = MetaProgression.unlock_unique(StringName(item.id))
			_:
				if _item_price(item) > 0:
					ok = MetaProgression.unlock_weapon(item.id)
	if ok:
		if SFX: SFX.play("menu_confirm", -6.0)
		_flash_banner(Loc.t("SHOP_TRANSACTION_OK") if Loc else "TRANSAKTION OK", PixelMenuStyle.COL_GREEN)
		_refresh()


func _flash_rejection() -> void:
	if SFX: SFX.play("menu_select", -10.0)
	_flash_banner(Loc.t("SHOP_NOT_ENOUGH") if Loc else "Nicht genug MeatCoins!", PixelMenuStyle.COL_DANGER)


var _active_banner: PanelContainer = null


func _flash_banner(txt: String, col: Color) -> void:
	if is_instance_valid(_banner_tween):
		_banner_tween.kill()
		_banner_tween = null
	if is_instance_valid(_active_banner):
		_active_banner.queue_free()
		_active_banner = null
	var host: Node = _ui_root if _ui_root else self
	var badge := PanelContainer.new()
	_active_banner = badge
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	badge.offset_left = -200.0
	badge.offset_right = 200.0
	badge.offset_top = 18.0
	badge.offset_bottom = 58.0
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.10, 0.96)
	sb.border_color = col
	sb.set_border_width_all(2)
	sb.content_margin_left = 18.0
	sb.content_margin_right = 18.0
	sb.content_margin_top = 8.0
	sb.content_margin_bottom = 8.0
	badge.add_theme_stylebox_override("panel", sb)

	var lbl := Label.new()
	lbl.text = txt.to_upper()
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", 15)
	lbl.add_theme_color_override("font_color", col)
	badge.add_child(lbl)

	host.add_child(badge)
	var reduced_motion: bool = SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_banner_tween = tw
	if reduced_motion:
		tw.tween_interval(1.35)
	else:
		tw.tween_property(badge, "modulate:a", 0.0, 1.35)
	tw.tween_callback(func() -> void:
		if _banner_tween == tw:
			_banner_tween = null
		if _active_banner == badge:
			_active_banner = null
		if is_instance_valid(badge):
			badge.queue_free()
	)


func _do_refund(item: Dictionary) -> void:
	if not MetaProgression:
		return
	var ok := false
	if "catalog_id" in item:
		ok = MetaProgression.refund_catalog_item(item.catalog_id)
	elif "refund_fn" in item:
		ok = MetaProgression.call(item.refund_fn)
	else:
		match _current_tab:
			2: ok = MetaProgression.refund_character(item.id)
			4: ok = MetaProgression.refund_unique(StringName(item.id))
			_:
				if _item_price(item) > 0:
					ok = MetaProgression.refund_weapon(item.id)
	if ok:
		if SFX: SFX.play("menu_select", -6.0)
		_refresh()


func _refresh() -> void:
	_update_coins_label()
	_update_tab_styles()
	_rebuild_items()


func _on_back_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_Q and not _tab_buttons.is_empty():
			_switch_tab((_current_tab - 1 + _tab_buttons.size()) % _tab_buttons.size())
			get_viewport().set_input_as_handled()
		elif kc == KEY_E and not _tab_buttons.is_empty():
			_switch_tab((_current_tab + 1) % _tab_buttons.size())
			get_viewport().set_input_as_handled()
	elif event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and not _tab_buttons.is_empty():
		var jb := (event as InputEventJoypadButton).button_index
		if jb == JOY_BUTTON_LEFT_SHOULDER:
			_switch_tab((_current_tab - 1 + _tab_buttons.size()) % _tab_buttons.size())
			get_viewport().set_input_as_handled()
		elif jb == JOY_BUTTON_RIGHT_SHOULDER:
			_switch_tab((_current_tab + 1) % _tab_buttons.size())
			get_viewport().set_input_as_handled()

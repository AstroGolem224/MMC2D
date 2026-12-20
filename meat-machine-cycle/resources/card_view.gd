## CardView — Adapter-Resource für PowerupCard.
## Bündelt alle für die Anzeige nötigen Felder, unabhängig vom Daten-Typ
## (UpgradeData / WeaponData / später UnlockShopItem).
class_name CardView
extends Resource

const _CardColors := preload("res://scripts/ui/card_colors.gd")

@export var title_key: String = ""
@export var tag_key: String = ""
@export var effect_key: String = ""
@export var flavor_key: String = ""
@export var icon: Texture2D
@export var rarity: int = 0  # UpgradeData.Rarity enum value
@export var tag_color: Color = Color.TRANSPARENT
@export var rarity_color: Color = Color.WHITE

# Raw-Fallbacks (werden genutzt, wenn Loc.t() den key unverändert zurückgibt)
@export var title_fallback: String = ""
@export var tag_fallback: String = ""
@export var effect_fallback: String = ""
@export var flavor_fallback: String = ""

const _TAG_NAMES: Array[String] = ["FLESH", "CHROME", "NERVE", "VOLT", "GLITCH"]

## Waffen-Icon-Pfade. Gespiegelt aus unlock_shop_controller.gd:44
## (WEAPON_ICON_PATHS). Bei Änderungen beide Stellen synchron halten;
## kurzfristiger Plan: in eine geteilte Konstanten-Datei extrahieren.
const _WEAPON_ICON_PATHS: Dictionary = {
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

## Mapping von upgrade_id auf Icon-Dateiname (ohne .png).
## Aus der archivierten Python-Pipeline portiert
## (_archive/legacy_powerup_card_pipeline/generate_powerup_cards.py:47).
## IDs die hier nicht stehen, fallen zurück auf die Konvention
## "powerup_icon_<id>".
const _UPGRADE_ICON_MAP: Dictionary = {
	"attackspeed_s":  "powerup_icon_ueberstunden_stimulans_s",
	"attackspeed_m":  "powerup_icon_ueberstunden_chip",
	"attackspeed_l":  "powerup_icon_ueberstunden_stimulans_l",
	"aoe_expander_s": "powerup_icon_ueberdruck_kaliber",
	"aoe_expander_m": "powerup_icon_ueberdruck_kaliber",
	"aoe_expander_l": "powerup_icon_ueberdruck_kaliber",
	"magnet_spule_m": "powerup_icon_magnet_spule_l",  # _m asset fehlt, reuse _l
	"multishot":      "powerup_icon_multishot_implantat",
	"pierce":         "powerup_icon_panzerbrechend",
	"split":          "powerup_icon_splittergeschoss",
	"projektil_groesse": "powerup_icon_ueberdruck_kaliber",
	"biohazard_spitter": "powerup_icon_biohazard_sucker",
	"glueck_chip_s":  "powerup_icon_gluecks_chip_s",
	"glueck_chip_m":  "powerup_icon_gluecks_chip_m",
	"glueck_chip_l":  "powerup_icon_gluecks_chip_l",
}

static func from_upgrade(u: UpgradeData) -> CardView:
	if u == null:
		push_error("CardView.from_upgrade: upgrade is null")
		return null
	var v := CardView.new()
	var id_upper := String(u.upgrade_id).to_upper()
	v.title_key      = "UPGRADE_%s_NAME"   % id_upper
	v.effect_key     = "UPGRADE_%s_DESC"   % id_upper
	v.flavor_key     = "UPGRADE_%s_FLAVOR" % id_upper
	v.tag_key        = "TAG_%s" % _TAG_NAMES[u.primary_tag]
	v.icon           = u.icon if u.icon != null else _try_resolve_upgrade_icon(u.upgrade_id)
	v.rarity         = u.rarity
	v.tag_color      = _CardColors.tag_color(u.primary_tag)
	v.rarity_color   = _CardColors.rarity_color(u.rarity)
	v.title_fallback   = u.upgrade_name
	v.effect_fallback  = u.description
	v.flavor_fallback  = u.flavor_text
	v.tag_fallback     = _TAG_NAMES[u.primary_tag]
	return v

static func from_weapon(w: WeaponData) -> CardView:
	if w == null:
		push_error("CardView.from_weapon: weapon is null")
		return null
	var v := CardView.new()
	var id_upper := String(w.weapon_id).to_upper()
	v.title_key      = "WEAPON_%s_NAME"   % id_upper
	v.effect_key     = "WEAPON_%s_DESC"   % id_upper
	v.flavor_key     = "WEAPON_%s_FLAVOR" % id_upper
	v.tag_key        = ""  # WeaponData hat keinen Tag → TagLabel wird ausgeblendet
	v.icon           = w.icon if w.icon != null else _try_resolve_weapon_icon(w.weapon_id)
	# Waffen werden mit dem UNIQUE-Rahmen gezeigt (kein dediziertes Rarity-Feld
	# in WeaponData; UNIQUE als visuelle Hervorhebung von Waffen-Drops).
	v.rarity         = 6   # UNIQUE
	v.tag_color      = Color.TRANSPARENT
	v.rarity_color   = _CardColors.rarity_color(6)
	v.title_fallback   = w.weapon_name
	if w.fire_rate > 0.0 and w.range_distance > 0.0:
		v.effect_fallback  = "DMG %s | RATE %.1f/s | RANGE %d" % [
			_format_float(w.damage),
			w.fire_rate,
			int(w.range_distance),
		]
	else:
		v.effect_fallback  = "DMG %s | ORBIT" % _format_float(w.damage)
	v.flavor_fallback  = w.flavor_text
	v.tag_fallback     = ""
	return v

static func _format_float(f: float) -> String:
	# "10" statt "10.0" für ganze Zahlen
	if f == floor(f):
		return str(int(f))
	return "%.1f" % f

## Versucht ein Icon nach Konvention aus assets/ui/powerups/sliced/icons/ zu laden.
## Wird genutzt wenn UpgradeData/WeaponData.icon null ist (legacy: alle Upgrades
## ohne expliziten icon-Zuweisung in upgrade_manager.gd).
static func _try_load_icon(filename_base: String) -> Texture2D:
	var path := "res://assets/ui/powerups/sliced/icons/%s.png" % filename_base
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null

## Resolve-Reihenfolge für Upgrade-Icons:
## 1. expliziter Eintrag im _UPGRADE_ICON_MAP
## 2. Konvention "powerup_icon_<upgrade_id>"
static func _try_resolve_upgrade_icon(upgrade_id: StringName) -> Texture2D:
	var id_str := String(upgrade_id)
	if _UPGRADE_ICON_MAP.has(id_str):
		var mapped: Texture2D = _try_load_icon(_UPGRADE_ICON_MAP[id_str])
		if mapped != null:
			return mapped
	return _try_load_icon("powerup_icon_%s" % id_str)

## Resolve für Waffen-Icons über _WEAPON_ICON_PATHS (direkter res://-Pfad).
## Kein Konventions-Fallback, weil die Filenames in /weapon_icons_extracted/
## numerisch sind und nicht aus weapon_id ableitbar.
static func _try_resolve_weapon_icon(weapon_id: StringName) -> Texture2D:
	var id_str := String(weapon_id)
	if not _WEAPON_ICON_PATHS.has(id_str):
		return null
	var path: String = _WEAPON_ICON_PATHS[id_str]
	if not ResourceLoader.exists(path):
		push_warning("CardView: weapon icon missing on disk: %s (id=%s)" % [path, id_str])
		return null
	return load(path) as Texture2D

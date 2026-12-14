"""Generates powerup card images by compositing card frames, icons, and text.
Zones measured from actual pixel data of card template PNGs:
  Title bar black:  x=44..356 (312px wide), y=31..95  (64px tall)
  Icon area:        x=44..356 (312px wide), y=100..308 (208px tall)
  Gray panel:       x=44..356 (312px wide), y=308..442 (134px tall)
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np
import os

# script lives at meat-machine-cycle/assets/ui/powerups/ → 4 levels up = meat-machine-cycle/
BASE = str(Path(__file__).resolve().parent.parent.parent.parent)
CARDS_DIR = f"{BASE}/assets/ui/powerups/sliced/cards"
ICONS_DIR = f"{BASE}/assets/ui/powerups/sliced/icons"
FONTS_DIR = f"{BASE}/assets/fonts"
OUTPUT_DIR = f"{BASE}/assets/ui/powerups/generated_cards"

os.makedirs(OUTPUT_DIR, exist_ok=True)

FONT_VT323 = f"{FONTS_DIR}/vt323_regular.ttf"
FONT_SILK_BOLD = f"{FONTS_DIR}/silkscreen_bold.ttf"
FONT_SILK_REG = f"{FONTS_DIR}/silkscreen_regular.ttf"

# Measured pixel bounds of each zone
TITLE_X1, TITLE_X2 = 44, 356   # inner black rect x range
TITLE_Y1, TITLE_Y2 = 31, 95    # inner black rect y range
ICON_X1, ICON_X2   = 44, 356   # icon area x range
ICON_Y1, ICON_Y2   = 100, 308  # icon area y range
PANEL_X1, PANEL_X2 = 44, 356   # gray panel x range
PANEL_Y1, PANEL_Y2 = 308, 442  # gray panel y range
PANEL_PAD_H = 14                # horizontal padding inside gray panel for text
PANEL_PAD_TOP = 18              # top padding for description text
# Flavor text zone inside gray panel (bottom portion)
FLAVOR_H = 40                   # height reserved for flavor text at bottom of panel

RARITY_STYLE = {
    "COMMON":    ("card_common.png",    "#c8c8c8", "#606060"),
    "UNCOMMON":  ("card_uncommon.png",  "#50d050", "#207020"),
    "RARE":      ("card_rare.png",      "#50aaff", "#1055aa"),
    "EPIC":      ("card_epic.png",       "#cc66ff", "#771199"),
    "CURSED":    ("card_cursed.png",    "#ff4444", "#bb0000"),
    "UNIQUE":    ("card_unique.png",    "#ffc000", "#aa7700"),
    "LEGENDARY": ("card_legendary.png", "#ff9922", "#bb5500"),
}

ICON_MAP = {
    "koffein_basis":         "powerup_icon_koffein_basis.png",
    "discount_panzerung":    "powerup_icon_discount_panzerung.png",
    "rage_compiler":         "powerup_icon_rage_compiler.png",
    "spam_filter":           "powerup_icon_spam_filter.png",
    "subdermal_patch":       "powerup_icon_subdermal_patch.png",
    "bio_expansion_s":       "powerup_icon_bio_expansion_s.png",
    "bio_expansion_m":       "powerup_icon_bio_expansion_m.png",
    "bio_expansion_l":       "powerup_icon_bio_expansion_l.png",
    "koffein_implantat":     "powerup_icon_koffein_implantat.png",
    "praezisions_chip":      "powerup_icon_praezisions_chip.png",
    "xp_booster":            "powerup_icon_xp_booster.png",
    "magnet_spule_s":        "powerup_icon_magnet_spule_s.png",
    "magnet_spule_m":        "powerup_icon_magnet_spule_l.png",  # WILD-07: _m icon missing — reuses _l until asset is created
    "magnet_spule_l":        "powerup_icon_magnet_spule_l.png",
    "glueck_chip_s":         "powerup_icon_gluecks_chip_s.png",
    "glueck_chip_m":         "powerup_icon_gluecks_chip_m.png",
    "glueck_chip_l":         "powerup_icon_gluecks_chip_l.png",
    # WILD-07: duplicate "bio_expansion_l" key removed here (was line 65, shadowed line 55)
    "bio_extraktor":         "powerup_icon_bio_extraktor.png",
    "todesstoss_modul":      "powerup_icon_todesstoss_modul.png",
    "multishot":             "powerup_icon_multishot_implantat.png",
    "pierce":                "powerup_icon_panzerbrechend.png",
    "split":                 "powerup_icon_splittergeschoss.png",
    "projektil_groesse":     "powerup_icon_massekaliber.png",
    "biohazard_spitter":     "powerup_icon_biohazard_sucker.png",
    "stack_overflow":        "powerup_icon_stack_overflow.png",
    "attackspeed_s":         "powerup_icon_ueberstunden_stimulans_s.png",
    "attackspeed_m":         "powerup_icon_ueberstunden_chip.png",
    "attackspeed_l":         "powerup_icon_ueberstunden_stimulans_l.png",
    "aoe_expander_s":        "powerup_icon_ueberdruckventil.png",
    "aoe_expander_m":        "powerup_icon_ueberdruckventil.png",
    "aoe_expander_l":        "powerup_icon_ueberdruckventil.png",
    "404_not_found":         "powerup_icon_404_not_found.png",
    "glass_cannon_chip":     "powerup_icon_glass_cannon_chip.png",
    "yolo_protocol":         "powerup_icon_yolo_protocol.png",
    "random_access_memory":  "powerup_icon_random_access_memory.png",
    "golden_parachute":      "powerup_icon_golden_parachute.png",
    "nda_breach":            "powerup_icon_nda_breach.png",
    "rootkit":               "powerup_icon_rootkit.png",
    "kaffeefass_exzess":     "powerup_icon_kaffeefass_exzess.png",
    "schwarzmarkt_garantie": "powerup_icon_schwarzmarkt_garantie.png",
    "akte_x7":               "powerup_icon_akte_x7.png",
    "unpaid_overtime":       "powerup_icon_unpaid_overtime.png",
    "cyber_organik":         "powerup_icon_cyber_organik.png",
    "neural_interface":      "powerup_icon_neural_interface.png",
    "viral_code":            "powerup_icon_viral_code.png",
    "precision_engineering": "powerup_icon_precision_engineering.png",
    "system_malfunction":    "powerup_icon_system_malfunction.png",
    "hostile_takeover":      "powerup_icon_hostile_takeover.png",
}

POWERUPS = [
    # id, name, rarity, tag, description, flavor_text
    ("koffein_basis",         "Koffein-Basis",           "COMMON",   "NERVE",   "+5% Move Speed.",                                                              "Leicht gedopt. Reicht."),
    ("discount_panzerung",    "Discount-Panzerung",      "RARE",     "CHROME",  "+10% Armor, aber 5% Chance dass sie abfaellt.",                                 "MeatCorp™ Qualitaet."),
    ("rage_compiler",         "Rage-Compiler",           "COMMON",   "NERVE",   "Jeder Kill: +3% Schaden (max. +30%). Reset bei neuem Raum.",                    "Segmentation Fault: Enemies"),
    ("spam_filter",           "Spam-Filter",             "RARE",     "VOLT",    "20% Dodge-Chance auf feindliche Projektile.",                                   "Diese Kugel wurde als Spam markiert."),
    ("subdermal_patch",       "Subdermal-Patch",         "RARE",     "CHROME",  "+8% Armor. Sauber eingebaut.",                                                  "Garantiert ohne Nebenwirkungen."),
    ("bio_expansion_s",       "Bio-Expansion S",         "COMMON",   "FLESH",   "+5 Max HP.",                                                                    "Kleines Upgrade. Trotzdem Fleisch."),
    ("magnet_spule_s",        "Magnet-Spule S",          "COMMON",   "CHROME",  "+5% Sammelradius. Kristalle kommen zu dir.",                                    "Leicht magnetisch. Auch Bueroklammern."),
    ("glueck_chip_s",         "Gluecks-Chip S",          "COMMON",   "GLITCH",  "+5% Luck. Seltenere Powerups haeufiger.",                                       "Ein Funken Glueck."),
    ("attackspeed_s",         "Ueberstunden-Stimulans S","COMMON",   "NERVE",   "+5% Feuerrate auf alle Waffen.",                                                "Nur ein bisschen schneller. Ganz harmlos."),
    ("koffein_implantat",     "Koffein-Implantat",       "RARE",     "NERVE",   "+10% Move Speed. -10° Accuracy (Zittern).",                                "Zittern ist ein Feature."),
    ("praezisions_chip",      "Praezisions-Chip",        "UNCOMMON", "NERVE",   "+10% Crit Chance.",                                                             "Jeder Schuss zaehlt. Dieser mehr."),
    ("bio_expansion_m",       "Bio-Expansion M",         "UNCOMMON", "FLESH",   "+10 Max HP.",                                                                   "Mehr Fleisch, mehr Widerstand."),
    ("xp_booster",            "XP-Booster",              "UNCOMMON", "GLITCH",  "+25% XP-Gewinn.",                                                               "Lernen durch Toeten."),
    ("magnet_spule_m",        "Magnet-Spule M",          "UNCOMMON", "CHROME",  "+10% Sammelradius. Kristalle fliegen von weitem.",                              "Starke Anziehungskraft. Auf Metall."),
    ("glueck_chip_m",         "Gluecks-Chip M",          "UNCOMMON", "GLITCH",  "+10% Luck. Seltenere Powerups deutlich haeufiger.",                             "Das Universum schuldet dir was."),
    ("attackspeed_m",         "Ueberstunden-Stimulans M","RARE",     "NERVE",   "+10% Feuerrate auf alle Waffen.",                                               "Haende zittern. Schuesse auch. Passt."),
    ("aoe_expander_s",        "Ueberdruckventil S",      "UNCOMMON", "CHROME",  "+10% Radius auf alle platzierten Zonen.",                                       "Ein bisschen mehr Reichweite. Vorsicht."),
    ("bio_expansion_l",       "Bio-Expansion L",         "EPIC",     "FLESH",   "+20 Max HP.",                                                                   "Volle Fleischdichte. Premium."),
    ("bio_extraktor",         "Bio-Extraktor",           "LEGENDARY","FLESH",   "Jeder Kill heilt 1 HP sofort.",                                                 "Warum wegwerfen, was man braucht?"),
    ("todesstoss_modul",      "Todesstoss-Modul",        "RARE",     "CHROME",  "+25% Crit-Schaden.",                                                            "Der Unterschied zwischen Treffer und Ende."),
    ("multishot",             "Multishot-Implantat",     "LEGENDARY","CHROME",  "+1 Projektil pro Schuss (±12° Spread).",                               "Mehr hilft mehr."),
    ("pierce",                "Panzerbrechend",          "EPIC",     "NERVE",   "Projektile durchdringen +1 Gegner.",                                            "Danke fuers Stillhalten."),
    ("split",                 "Splittergeschoss",        "LEGENDARY","VOLT",    "Projektile splitten beim Aufprall in Richtung naechster Gegner.",                "Kollateralschaden ist auch Schaden."),
    ("projektil_groesse",     "Massekaliber",            "RARE",     "CHROME",  "Projektile sind +25% groesser und haben eine groessere Hitbox.",                "Kompensiert durch Groesse."),
    ("magnet_spule_l",        "Magnet-Spule L",          "RARE",     "CHROME",  "+20% Sammelradius. Kristalle fliegen raumweit.",                                "Bitte Herzschrittmacher ablegen."),
    ("glueck_chip_l",         "Gluecks-Chip L",          "RARE",     "GLITCH",  "+15% Luck. Legendaere Powerups kein Traum mehr.",                               "Vielleicht hast du Schulden beim Universum."),
    ("attackspeed_l",         "Ueberstunden-Stimulans L","EPIC",     "NERVE",   "+15% Feuerrate auf alle Waffen.",                                               "Das Herz hat aufgehoert zu fragen."),
    ("aoe_expander_m",        "Ueberdruckventil M",      "RARE",     "CHROME",  "+15% Radius auf alle platzierten Zonen.",                                       "Die Zone ist jetzt ein Zimmer."),
    ("aoe_expander_l",        "Ueberdruckventil L",      "EPIC",     "CHROME",  "+20% Radius auf alle platzierten Zonen.",                                       "Sicherheitsabstand? Welcher Sicherheitsabstand."),
    ("stack_overflow",        "Stack Overflow",          "RARE",     "GLITCH",  "Nach 10 Kills im Raum: 50 AoE-Schaden an alle sichtbaren Gegner.",              "Der Call-Stack hat Gefuehle."),
    ("404_not_found",         "404 Not Found",           "RARE",     "GLITCH",  "Jeder 4. Treffer: 50% Chance auf 0 Schaden oder 4x Schaden.",                   "Error: Damage not found."),
    ("biohazard_spitter",     "Biohazard Sucker",        "EPIC",     "FLESH",   "Gegner-Leichen heilen dich um 1 HP wenn du darueberlaeufst.",                   "Waste not, want not."),
    ("glass_cannon_chip",     "Glass Cannon Chip",       "CURSED",   "GLITCH",  "+100% Schaden. Max HP halbiert.",                                               "Fragil. Toedlich. Keine Kompromisse."),
    ("yolo_protocol",         "YOLO Protocol",           "CURSED",   "GLITCH",  "Erster Treffer pro Gegner: 3x Schaden. Heilung deaktiviert.",                   "Keine zweite Chance. Kein Problem."),
    ("random_access_memory",  "Random Access Memory",    "UNIQUE",   "GLITCH",  "Beim Upgrade-Auswahl erscheint ein Extra-Item.",                                "Der Speicher hat mehr als erwartet."),
    ("golden_parachute",      "Golden Parachute",        "UNIQUE",   "CHROME",  "Bei Tod: dein kompletter Scrap wird zu NCPF (1:1 statt Formel).",               "Corporate zieht immer einen Fallschirm."),
    ("nda_breach",            "NDA Breach",              "UNIQUE",   "GLITCH",  "Minimap vollstaendig aufgedeckt. Kein Bereich mehr unbekannt.",                 "Nicht autorisiertes Vorauswissen. Sehr effektiv."),
    ("rootkit",               "Rootkit",                 "UNIQUE",   "VOLT",    "Durch Ping markierte Gegner: 50% des Schadens trifft auch alle in Reichweite.", "Fehler 000 kannte immer die Schwachstellen."),
    ("kaffeefass_exzess",     "Kaffeefass-Exzess",       "UNIQUE",   "FLESH",   "Bei letalem Treffer: Wiederbelebung mit 50% HP + Kaffee-AoE-Schaden.",          "Klaus haette wirklich rechtzeitig aufhoeren sollen."),
    ("schwarzmarkt_garantie", "Schwarzmarkt-Garantie",   "UNIQUE",   "CHROME",  "DIY-Implantate verlieren den Malus-Anteil. Nur Boni bleiben.",                  "Roxys Lieferant kennt einen Lieferanten."),
    ("akte_x7",               "Akte X-7",                "UNIQUE",   "NERVE",   "Crit-Kills haben 50% Chance auf Redacted-File-Pickup-Drop.",                    "Klassifiziert. Vernichtet. Wieder gefunden."),
    ("unpaid_overtime",       "Unpaid Overtime",         "UNIQUE",   "GLITCH",  "+10% Speed alle 10s im Kampfraum (max +100%). Reset bei Raumwechsel.",          "Kosta hat keine Wahl. Kosta hat nie eine gehabt."),
    ("cyber_organik",         "Cyber-Organik",           "UNIQUE",   "FLESH",   "FLESH+CHROME: Armor regeneriert 1/10s. Lifesteal-Ueberschuss wird Armor.",      "Fleisch und Stahl. Untrennbar."),
    ("neural_interface",      "Neural-Interface",        "UNIQUE",   "NERVE",   "NERVE+VOLT: Dash erzeugt Chain-Lightning (Schaden = Move-Speed-Wert).",         "Geschwindigkeit wird Strom. Strom wird Tod."),
    ("viral_code",            "Viral-Code",              "UNIQUE",   "GLITCH",  "GLITCH+FLESH: Status-Effekte springen mit 30% auf naechsten Gegner.",           "Biologische Viren. Digitale Ausbreitung."),
    ("precision_engineering", "Precision-Engineering",   "UNIQUE",   "CHROME",  "CHROME+NERVE: Kritische Treffer ignorieren Armor vollstaendig.",                "Kalkuliert. Chirurgisch. Toedlich."),
    ("system_malfunction",    "System-Malfunction",      "UNIQUE",   "VOLT",    "VOLT+GLITCH: Gegner unter Overclocked sterben explosiv (50% HP AoE).",          "Kritischer Fehler. Kein Backup vorhanden."),
    ("hostile_takeover",      "Hostile Takeover",        "UNIQUE",   "CHROME",  "Bosse droppen 2x Scrap + garantiertes Legendary. Gegner +15% HP.",              "Wachstum hat einen Preis. Meistens zaehlen die anderen."),
]


def hex_rgba(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def load_font(path, size):
    return ImageFont.truetype(path, size)


def measure_w(font, text):
    bb = font.getbbox(text)
    return bb[2] - bb[0]


def measure_h(font, text):
    bb = font.getbbox(text)
    return bb[3] - bb[1]


def wrap_text(text, font, max_w):
    """Word-wrap text so each line fits within max_w pixels."""
    words = text.split(' ')
    lines, current = [], []
    for word in words:
        test = ' '.join(current + [word])
        if measure_w(font, test) <= max_w:
            current.append(word)
        else:
            if current:
                lines.append(' '.join(current))
            current = [word]
    if current:
        lines.append(' '.join(current))
    return lines


def crop_alpha(img):
    """Return image cropped to its non-transparent bounding box."""
    arr = np.array(img)
    alpha = arr[:, :, 3]
    rows = np.any(alpha > 10, axis=1)
    cols = np.any(alpha > 10, axis=0)
    if not rows.any() or not cols.any():
        return img
    r0, r1 = np.where(rows)[0][[0, -1]]
    c0, c1 = np.where(cols)[0][[0, -1]]
    return img.crop((c0, r0, c1 + 1, r1 + 1))


def draw_title(draw, name, title_color, glow_color):
    """Draw title centered and fully within the title bar black zone."""
    zone_w = TITLE_X2 - TITLE_X1      # 312
    zone_h = TITLE_Y2 - TITLE_Y1      # 64
    max_text_w = zone_w - 16           # 296 — 8px margin each side

    size = 26
    font = load_font(FONT_VT323, size)
    while measure_w(font, name) > max_text_w and size > 10:
        size -= 1
        font = load_font(FONT_VT323, size)

    tw = measure_w(font, name)
    bb = font.getbbox(name)
    th = bb[3] - bb[1]
    x = TITLE_X1 + (zone_w - tw) // 2
    y = TITLE_Y1 + (zone_h - th) // 2 - bb[1]

    glow = hex_rgba(glow_color, 150)
    color = hex_rgba(title_color)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1), (0, -2), (0, 2)):
        draw.text((x + dx, y + dy), name, font=font, fill=glow)
    draw.text((x, y), name, font=font, fill=color)


def place_icon(card, uid):
    """Place icon centered (content-center, not bounding-box-center) in icon area."""
    icon_file = ICON_MAP.get(uid)
    if not icon_file:
        return
    icon_path = os.path.join(ICONS_DIR, icon_file)
    if not os.path.exists(icon_path):
        return

    icon = Image.open(icon_path).convert("RGBA")
    icon = crop_alpha(icon)  # trim transparent padding for true centering

    area_w = ICON_X2 - ICON_X1   # 312
    area_h = ICON_Y2 - ICON_Y1   # 208

    # Scale to fit with a small margin (10px each side)
    max_w = area_w - 20
    max_h = area_h - 20
    scale = min(max_w / icon.width, max_h / icon.height)
    if scale < 1.0:
        nw = max(1, int(icon.width * scale))
        nh = max(1, int(icon.height * scale))
        icon = icon.resize((nw, nh), Image.NEAREST)

    ox = ICON_X1 + (area_w - icon.width) // 2
    oy = ICON_Y1 + (area_h - icon.height) // 2
    card.paste(icon, (ox, oy), icon)


def draw_description(draw, tag, desc):
    """Draw synergy tag + effect description in the top portion of the gray panel."""
    text_x = PANEL_X1 + PANEL_PAD_H     # 44 + 14 = 58
    text_x_right = PANEL_X2 - PANEL_PAD_H  # 356 - 14 = 342
    max_w = text_x_right - text_x       # 284 px — equal margin both sides
    text_y = PANEL_Y1 + PANEL_PAD_TOP   # 308 + 18 = 326

    size = 11
    fb = load_font(FONT_SILK_BOLD, size)
    fr = load_font(FONT_SILK_REG, size)
    lh = size + 4
    white = (255, 255, 255, 255)
    gray = (210, 210, 210, 255)

    # --- Row 1: "Synergy-Tag: TAG" ---
    label1 = "Synergy-Tag: "
    lw1 = measure_w(fb, label1)
    draw.text((text_x, text_y), label1, font=fb, fill=white)
    draw.text((text_x + lw1, text_y), tag, font=fr, fill=white)
    text_y += lh + 1

    # --- Row 2+: "Effekt: " + wrapped description ---
    label2 = "Effekt: "
    lw2 = measure_w(fb, label2)

    # Build wrapped lines; first line has less room (after the label)
    first_max_w = max_w - lw2
    words = desc.split(' ')
    lines = []
    current = []
    first_done = False
    for word in words:
        test = ' '.join(current + [word])
        cap = first_max_w if not first_done else max_w
        if measure_w(fr, test) <= cap:
            current.append(word)
        else:
            if current:
                lines.append(' '.join(current))
                first_done = True
            current = [word]
    if current:
        lines.append(' '.join(current))

    draw.text((text_x, text_y), label2, font=fb, fill=white)
    if lines:
        draw.text((text_x + lw2, text_y), lines[0], font=fr, fill=white)
        text_y += lh
        for line in lines[1:]:
            draw.text((text_x, text_y), line, font=fr, fill=gray)
            text_y += lh


def draw_flavor(draw, text):
    """Draw flavor text (quoted, centered, 2-line capable) at the bottom of the gray panel."""
    # Quote the text
    quoted = f'"{text}"'

    size = 15
    font = load_font(FONT_VT323, size)

    zone_x = PANEL_X1 + PANEL_PAD_H    # 58
    zone_x2 = PANEL_X2 - PANEL_PAD_H   # 342
    zone_w = zone_x2 - zone_x           # 284
    zone_y1 = PANEL_Y2 - FLAVOR_H       # 442 - 40 = 402
    zone_y2 = PANEL_Y2 - 4              # 438 (leave a tiny gap at bottom)

    lines = wrap_text(quoted, font, zone_w)
    # If too many lines, try shrinking
    while len(lines) > 2 and size > 10:
        size -= 1
        font = load_font(FONT_VT323, size)
        lines = wrap_text(quoted, font, zone_w)

    lh = size + 2
    total_h = len(lines) * lh
    start_y = zone_y1 + ((zone_y2 - zone_y1) - total_h) // 2

    flavor_color = (200, 200, 200, 255)
    for line in lines:
        lw = measure_w(font, line)
        lx = zone_x + (zone_w - lw) // 2
        draw.text((lx, start_y), line, font=font, fill=flavor_color)
        start_y += lh


def generate_card(uid, name, rarity, tag, description, flavor_text):
    frame_file, title_color, glow_color = RARITY_STYLE[rarity]
    card = Image.open(os.path.join(CARDS_DIR, frame_file)).convert("RGBA")

    place_icon(card, uid)

    draw = ImageDraw.Draw(card)
    draw_title(draw, name, title_color, glow_color)
    draw_description(draw, tag, description)
    draw_flavor(draw, flavor_text)

    out_path = os.path.join(OUTPUT_DIR, f"card_{uid}.png")
    card.save(out_path)
    return out_path


if __name__ == "__main__":
    for entry in POWERUPS:
        uid, name, rarity, tag, desc, flavor = entry
        generate_card(uid, name, rarity, tag, desc, flavor)
        print(f"  card_{uid}.png")
    print(f"\nDone: {len(POWERUPS)} cards → {OUTPUT_DIR}")

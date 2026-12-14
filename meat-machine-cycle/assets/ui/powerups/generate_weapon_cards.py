"""Generates LEGENDARY-framed weapon card images from spritesheet icons + weapon .tres data.
Card template: 399×482px (same zones as powerup cards, scaled proportionally).
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import numpy as np
import os
import re

# WILD-05: derive BASE from script location — works on any machine.
BASE = str(Path(__file__).resolve().parent / "meat-machine-cycle")
CARDS_DIR  = f"{BASE}/assets/ui/powerups/sliced/cards"
FONTS_DIR  = f"{BASE}/assets/fonts"
OUTPUT_DIR = f"{BASE}/assets/ui/powerups/generated_cards"
WEAPONS_DIR = f"{BASE}/resources/weapons"
SHEET1 = f"{BASE}/assets/ui/weapon_icons1.png"
SHEET2 = f"{BASE}/assets/ui/weapon_icons2.png"

os.makedirs(OUTPUT_DIR, exist_ok=True)

FONT_VT323      = f"{FONTS_DIR}/vt323_regular.ttf"
FONT_SILK_BOLD  = f"{FONTS_DIR}/silkscreen_bold.ttf"
FONT_SILK_REG   = f"{FONTS_DIR}/silkscreen_regular.ttf"

# Card zones (measured from card_legendary.png 399×482)
# Title bar:   x=44..356, y=31..95
# Icon area:   x=44..356, y=100..308
# Gray panel:  x=44..356, y=308..442
TITLE_X1, TITLE_X2 = 44, 356
TITLE_Y1, TITLE_Y2 = 31, 95
ICON_X1,  ICON_X2  = 44, 356
ICON_Y1,  ICON_Y2  = 100, 308
PANEL_X1, PANEL_X2 = 44, 356
PANEL_Y1, PANEL_Y2 = 308, 442
PANEL_PAD_H   = 14
PANEL_PAD_TOP = 14
FLAVOR_H      = 38

LEGENDARY_TITLE = "#ff9922"
LEGENDARY_GLOW  = "#bb5500"

WEAPON_TYPE_NAMES = {
    0: "Projektil",
    1: "Streuschuss",
    2: "Nahkampf",
    3: "Spezial",
    4: "Flaechenwaffe",
    5: "Orbital",
}

# --- Spritesheet cell boundaries (detected from actual pixel data) ---
# Sheet 1: 5×5 grid
SHEET1_ROW_BANDS = [(24, 230), (273, 481), (517, 711), (751, 952), (983, 1217)]
SHEET1_COL_BANDS = [(18, 226), (270, 475), (523, 727), (761, 983), (1010, 1240)]
# Sheet 2: 5×5 grid
SHEET2_ROW_BANDS = [(50, 218), (280, 455), (517, 686), (745, 938), (1005, 1164)]
SHEET2_COL_BANDS = [(35, 243), (285, 472), (526, 714), (768, 963), (1027, 1204)]

# weapon_id → (sheet_num, row, col)
ICON_CELLS = {
    "toaster_arm":       (1, 0, 0),
    "locher":            (1, 0, 1),
    "taschenmesser":     (1, 0, 4),
    "wischmopp":         (1, 1, 0),
    "aktenkoffer":       (1, 1, 1),
    "kabel_peitsche":    (1, 1, 2),
    "schluesselband":    (1, 2, 2),
    "mikrowelle":        (1, 2, 3),
    "kaffeekanne":       (1, 2, 4),
    "co2_feuerloescher": (1, 3, 0),
    "megaphon":          (1, 3, 1),
    "dauer_praesentation":(1, 3, 2),
    "ausbildungsleiter": (1, 3, 3),
    "mainframe_stab":    (1, 3, 4),
    "kettensaege":       (1, 0, 3),
    "buro_tacker":       (2, 0, 0),
    "staplerpistole":    (2, 0, 1),
    "staubsauger":       (2, 0, 2),
    "biohazard_spitter": (2, 0, 3),
    "gas9":              (2, 0, 4),
    "grease_gun":        (2, 1, 0),
    "locher_shotgun":    (2, 1, 1),
    "fallakte":          (2, 1, 2),
    "papier_shuriken":   (2, 1, 3),
    "powerpoint":        (2, 1, 4),
    "pager_bombe":       (2, 2, 0),
    "usb_granate":       (2, 2, 1),
    "spreadsheet":       (2, 3, 0),
    "meeting_protokoll": (2, 3, 1),
    "ping":              (2, 4, 1),
    "redacted_file":     (2, 4, 2),
}

_sheet_cache = {}

def get_icon(weapon_id: str) -> Image.Image | None:
    cell = ICON_CELLS.get(weapon_id)
    if cell is None:
        return None
    sheet_num, row, col = cell
    if sheet_num not in _sheet_cache:
        path = SHEET1 if sheet_num == 1 else SHEET2
        _sheet_cache[sheet_num] = Image.open(path).convert("RGBA")
    img = _sheet_cache[sheet_num]
    row_bands = SHEET1_ROW_BANDS if sheet_num == 1 else SHEET2_ROW_BANDS
    col_bands = SHEET1_COL_BANDS if sheet_num == 1 else SHEET2_COL_BANDS
    y0, y1 = row_bands[row]
    x0, x1 = col_bands[col]
    return img.crop((x0, y0, x1 + 1, y1 + 1))


def read_tres(weapon_id: str) -> dict:
    path = os.path.join(WEAPONS_DIR, f"{weapon_id}_data.tres")
    data = {}
    with open(path, "r", encoding="utf-8") as f:
        content = f.read()
    for key in ["weapon_name", "flavor_text", "damage", "fire_rate", "range_distance",
                "weapon_type", "armor_pierce"]:
        m = re.search(rf'^{key}\s*=\s*(.+)$', content, re.MULTILINE)
        if m:
            val = m.group(1).strip().strip('"')
            try:
                val = float(val)
            except ValueError:
                pass
            data[key] = val
    return data


def hex_rgba(h, a=255):
    h = h.lstrip('#')
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)


def load_font(path, size):
    return ImageFont.truetype(path, size)


def measure_w(font, text):
    bb = font.getbbox(text)
    return bb[2] - bb[0]


def wrap_text(text, font, max_w):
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


def draw_title(draw, name):
    zone_w = TITLE_X2 - TITLE_X1
    zone_h = TITLE_Y2 - TITLE_Y1
    max_text_w = zone_w - 16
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
    glow = hex_rgba(LEGENDARY_GLOW, 150)
    color = hex_rgba(LEGENDARY_TITLE)
    for dx, dy in ((-1, -1), (1, -1), (-1, 1), (1, 1), (0, -2), (0, 2)):
        draw.text((x + dx, y + dy), name, font=font, fill=glow)
    draw.text((x, y), name, font=font, fill=color)


def place_icon(card, weapon_id):
    icon = get_icon(weapon_id)
    if icon is None:
        return
    # Convert black background to transparent for proper alpha compositing
    icon_rgb = icon.convert("RGBA")
    arr = np.array(icon_rgb)
    # Mark near-black pixels as transparent
    black_mask = (arr[:,:,0] < 15) & (arr[:,:,1] < 15) & (arr[:,:,2] < 15)
    arr[:,:,3] = np.where(black_mask, 0, 255)
    icon = Image.fromarray(arr, "RGBA")

    area_w = ICON_X2 - ICON_X1
    area_h = ICON_Y2 - ICON_Y1
    max_w = area_w - 20
    max_h = area_h - 20
    scale = min(max_w / icon.width, max_h / icon.height)
    if scale < 1.0:
        nw = max(1, int(icon.width * scale))
        nh = max(1, int(icon.height * scale))
        icon = icon.resize((nw, nh), Image.LANCZOS)
    ox = ICON_X1 + (area_w - icon.width) // 2
    oy = ICON_Y1 + (area_h - icon.height) // 2
    card.paste(icon, (ox, oy), icon)


def draw_stats(draw, data):
    """Draw weapon stats (type, damage, fire rate, range) in the panel."""
    text_x = PANEL_X1 + PANEL_PAD_H
    text_x_right = PANEL_X2 - PANEL_PAD_H
    max_w = text_x_right - text_x
    text_y = PANEL_Y1 + PANEL_PAD_TOP

    size = 11
    fb = load_font(FONT_SILK_BOLD, size)
    fr = load_font(FONT_SILK_REG, size)
    lh = size + 4
    white = (255, 255, 255, 255)
    gold  = hex_rgba(LEGENDARY_TITLE)

    dmg   = data.get("damage", 0.0)
    rate  = data.get("fire_rate", 0.0)
    rng   = data.get("range_distance", 0.0)
    wtype = int(data.get("weapon_type", 0))
    pierce = data.get("armor_pierce", 0.0)

    type_name = WEAPON_TYPE_NAMES.get(wtype, "Spezial")

    # Row 1: Type + Damage
    row1 = f"Typ: {type_name}  |  DMG: {dmg:.0f}"
    draw.text((text_x, text_y), row1, font=fr, fill=white)
    text_y += lh + 1

    # Row 2: Fire rate + Range
    range_str = "Nah" if rng < 100 else ("Mittel" if rng < 250 else "Weit")
    row2 = f"Rate: {rate:.1f}/s  |  Reichweite: {range_str}"
    draw.text((text_x, text_y), row2, font=fr, fill=white)
    text_y += lh + 1

    # Row 3: Armor pierce if > 0
    if pierce and pierce > 0:
        row3 = f"Durchdringung: {pierce:.0f}"
        draw.text((text_x, text_y), row3, font=fr, fill=gold)


def draw_flavor(draw, text):
    quoted = f'"{text}"'
    size = 15
    font = load_font(FONT_VT323, size)
    zone_x = PANEL_X1 + PANEL_PAD_H
    zone_x2 = PANEL_X2 - PANEL_PAD_H
    zone_w = zone_x2 - zone_x
    zone_y1 = PANEL_Y2 - FLAVOR_H
    zone_y2 = PANEL_Y2 - 4
    lines = wrap_text(quoted, font, zone_w)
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


def generate_weapon_card(weapon_id: str) -> str:
    data = read_tres(weapon_id)
    frame_path = os.path.join(CARDS_DIR, "card_legendary.png")
    card = Image.open(frame_path).convert("RGBA")

    place_icon(card, weapon_id)

    draw = ImageDraw.Draw(card)
    draw_title(draw, data.get("weapon_name", weapon_id).upper())
    draw_stats(draw, data)
    draw_flavor(draw, data.get("flavor_text", ""))

    out_path = os.path.join(OUTPUT_DIR, f"card_weapon_{weapon_id}.png")
    card.save(out_path)
    return out_path


if __name__ == "__main__":
    weapon_ids = list(ICON_CELLS.keys())
    for wid in sorted(weapon_ids):
        out = generate_weapon_card(wid)
        print(f"  {os.path.basename(out)}")
    print(f"\nDone: {len(weapon_ids)} weapon cards → {OUTPUT_DIR}")

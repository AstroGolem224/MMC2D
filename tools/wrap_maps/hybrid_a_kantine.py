"""Hybrid-A 'Aus einem Guss' 3072x1152 Tube (X-Wrap) Map Builder for Biom 4 (04_kantine).

Follows Matthias's selected direction (4C 1970s retro diner cafeteria shifted toward
muted dusty old-rose / Altrosa & pastel mustard / Pastell-Senf), powered by unified
image-generator Hybrid-A sheets (`ig_*.png`) — ZERO legacy assets:
- 5 distinct walled cafeteria rooms + seamless X-Wrap loop:
  1. North-Center Commercial Kitchen (dark anti-slip tiles, cauldrons, ovens, meat grinder, prep islands)
  2. Center-South Buffet & Tray-Return Foyer (twin 4-pan serving counters, cash register, salad bar, conveyor)
  3. West Retro Main Dining Hall (6-stool mustard tables, 4-stool altrosa tables, vinyl booths, soft-serve)
  4. NE Enclosed Pantry & Dish-Storage Room (stocked wire shelving racks, dish rack, waste barrels)
  5. SE Late-Shift Diner Booth Lounge (cozy vinyl booths, battered green-glow microwave, retro tables)
- 10 proximity-triggered 'kitchen_steel' sliding doors & 6 shader-swaying honey-wood planters
- 5 glossy organic slippery soup/gravy puddles & 100% WrapFlowField reachability
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

from hybrid_a_buero import (
    build_shuffled_floor,
    extract_clean_rgba,
    make_contact_ao_shadow,
    trim_rgba,
)
from hybrid_wall_themed import (
    ThemedHybridWallPainter,
    check_wrap_flow_field,
    clear_enclosed_white_pockets,
)
from render_lib import ASSETS_DIR, WrapMapBuilder

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "04_kantine"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_04_kantine"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_04_kantine"


def draw_tray_rail(b: WrapMapBuilder, x: int, y: int, w: int, h: int = 14) -> None:
    """Draws a crisp brushed-steel cafeteria tray-slide railing with grounded shadow."""
    sd = ImageDraw.Draw(b.shadow_img)
    sd.rectangle([x + 3, y + 6, x + w + 5, y + h + 8], fill=(12, 10, 14, 96))
    pd = ImageDraw.Draw(b.prop_img)
    ink = (22, 26, 33, 255)
    pd.rectangle([x, y + 2, x + w, y + h - 2], fill=(172, 178, 180, 255), outline=ink, width=2)
    pd.line([(x + 3, y + 4), (x + w - 3, y + 4)], fill=(230, 236, 238, 230), width=2)
    for px in range(x + 12, x + w - 8, 44):
        pd.rectangle([px - 3, y, px + 3, y + h], fill=(134, 140, 144, 255), outline=ink, width=1)
    b.low_prop_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": "tray_railing"})


def draw_tray_conveyor_alcove(b: WrapMapBuilder, x: int, y: int, w: int, h: int) -> None:
    """Bakes a hand-inked stainless-steel dirty-tray return conveyor frame underneath the live belt animation."""
    sd = ImageDraw.Draw(b.shadow_img)
    sd.rectangle([x + 3, y + 6, x + w + 8, y + h + 10], fill=(12, 10, 14, 118))
    pd = ImageDraw.Draw(b.prop_img)
    ink = (22, 26, 33, 255)
    pd.rectangle([x, y, x + w, y + h], fill=(132, 138, 140, 255), outline=ink, width=3)
    pd.rectangle([x + 3, y + 3, x + w - 3, y + 8], fill=(192, 198, 200, 225))
    pd.rectangle([x + 3, y + h - 10, x + w - 3, y + h - 3], fill=(82, 86, 90, 235))
    pd.rectangle([x + 12, y + 11, x + w - 12, y + h - 13], fill=(44, 48, 52, 255), outline=ink, width=2)
    for rx in range(x + 22, x + w - 18, 24):
        pd.line([(rx, y + 13), (rx, y + h - 15)], fill=(78, 84, 88, 255), width=2)
    b.low_prop_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": "tray_conveyor"})


def build_04_kantine_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 1152
    b = WrapMapBuilder("04_kantine", "Die Kantine", "tube", W, H, seed=404, readability_darken=0.88)
    b.texture_filter = "linear"
    rng = random.Random(404)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless Image-Generator 4x4 Altrosa & Pastell-Senf Floor ──────────
    b.floor_img = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_altrosa_senf.png", seed=404, tile_px=64,
        sat_factor=0.88, bright_factor=0.84,
    )

    # Subtle dusty-rose / warm-wood runner bands framing the main horizontal dining axis (X-Wrap!)
    dd = ImageDraw.Draw(b.decal_img)
    for ry in (564, 824):
        dd.rectangle([0, ry, W, ry + 8], fill=(144, 96, 98, 128))
        dd.line([(0, ry), (W, ry)], fill=(78, 52, 54, 145), width=1)
        dd.line([(0, ry + 8), (W, ry + 8)], fill=(78, 52, 54, 145), width=1)

    # Commercial Kitchen Bay + NE Pantry Room: dark anti-slip brown-charcoal kitchen tiles!
    kitchen_floor = build_shuffled_floor(
        1248, 368, KIT_DIR / "tile_kitchen_dark.png", seed=405, tile_px=48,
        sat_factor=0.85, bright_factor=0.92,
    )
    b.floor_img.paste(kitchen_floor, (912, 64))

    pantry_floor = build_shuffled_floor(
        704, 368, KIT_DIR / "tile_kitchen_dark.png", seed=406, tile_px=48,
        sat_factor=0.82, bright_factor=0.96, rgb_mul=(1.04, 1.01, 0.96),
    )
    b.floor_img.paste(pantry_floor, (2160, 64))

    # Subtle warm diner ceiling light pools
    for lx in range(256, W, 512):
        b.paint_light_pool(lx, 620, 150, 110, (248, 232, 196), peak_alpha=14)
    b.paint_light_pool(1536, 240, 260, 140, (244, 236, 206), peak_alpha=18)
    b.paint_light_pool(2500, 240, 180, 110, (244, 236, 206), peak_alpha=14)

    # ── 2) Warm Honey-Wood & Altrosa-Tiled Walls + 10 'kitchen_steel' Doors ───
    wp = ThemedHybridWallPainter(b, KIT_DIR / "tex_kantine_wood_tile_wall.png", theme="kantine", cap_bright=0.88, face_bright=0.82)
    wp.add_wall(0, 0, W, 72, kind="solid", face_height=28)
    wp.add_wall(0, H - 64, W, 64, kind="solid", face_height=22)

    # Room 1: Commercial Kitchen Bay (x=912..2160, y=72..440) — 4 proximity doors!
    wp.add_segmented_h(912, 2160, 396, 44, [(968, 1164), (1908, 2104)], kind="solid", add_doors=True, door_style="kitchen_steel")
    wp.add_segmented_v(912, 72, 396, 40, [(172, 332)], kind="solid", add_doors=True, door_style="kitchen_steel")
    wp.add_segmented_v(2120, 72, 396, 40, [(172, 332)], kind="solid", add_doors=True, door_style="kitchen_steel")

    # Room 2 <-> Room 3 & Room 5 Partition Walls (separating Buffet Foyer from West & East Dining Rooms!) — 4 proximity doors!
    wp.add_segmented_v(912, 440, 1088, 40, [(520, 696), (836, 1012)], kind="solid", add_doors=True, door_style="kitchen_steel")
    wp.add_segmented_v(2120, 440, 1088, 40, [(520, 696), (836, 1012)], kind="solid", add_doors=True, door_style="kitchen_steel")

    # Room 4: NE Enclosed Pantry & Dish-Storage Room (x=2160..2864, y=72..440) — 2 proximity doors!
    wp.add_segmented_h(2160, 2864, 396, 44, [(2432, 2624)], kind="solid", add_doors=True, door_style="kitchen_steel")
    wp.add_segmented_v(2824, 72, 396, 40, [(172, 332)], kind="solid", add_doors=True, door_style="kitchen_steel")

    # ── 3) Extract All 20 Fresh Image-Generator Hybrid-A Kantine Sprites ──────
    din_raw = Image.open(KIT_DIR / "ig_props_dining_buffet.png")
    tbl_mustard = trim_rgba(extract_clean_rgba(din_raw.crop((130, 30, 580, 390)), 230, 22, 0))
    tbl_altrosa = trim_rgba(extract_clean_rgba(din_raw.crop((775, 30, 1195, 390)), 230, 22, 0))
    booth_set = trim_rgba(extract_clean_rgba(din_raw.crop((115, 400, 600, 735)), 230, 22, 0))
    serving_counter = trim_rgba(extract_clean_rgba(din_raw.crop((735, 435, 1235, 720)), 230, 22, 0))

    kit_raw = Image.open(KIT_DIR / "ig_props_kitchen_line.png")
    cauldron_green = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(kit_raw.crop((75, 40, 420, 380)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.14, 0.0, 0.86, 1.0),),
    )
    cauldron_orange = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(kit_raw.crop((500, 40, 845, 380)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.14, 0.0, 0.86, 1.0),),
    )
    stove_double = trim_rgba(extract_clean_rgba(kit_raw.crop((940, 45, 1255, 385)), 230, 22, 0))
    meat_grinder = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(kit_raw.crop((110, 390, 380, 725)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.0, 0.0, 1.0, 0.58),),
    )
    prep_table = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(kit_raw.crop((455, 425, 890, 725)), 230, 22, 0)),
        thresh=214, sat=14, keep_boxes=((0.0, 0.0, 1.0, 0.56), (0.04, 0.72, 0.96, 0.86)),
    )
    dish_rack = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(kit_raw.crop((945, 425, 1250, 725)), 230, 22, 0)),
        thresh=240, sat=12, keep_boxes=((0.10, 0.08, 0.56, 0.84),),
    )

    pan_raw = Image.open(KIT_DIR / "ig_props_pantry_details.png")
    salad_bar = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(pan_raw.crop((40, 70, 425, 360)), 230, 22, 0)),
        thresh=220, sat=14, keep_boxes=((0.0, 0.0, 1.0, 0.25), (0.0, 0.52, 1.0, 1.0)),
    )
    cash_register = trim_rgba(extract_clean_rgba(pan_raw.crop((445, 85, 720, 360)), 230, 22, 0))
    soft_serve = trim_rgba(extract_clean_rgba(pan_raw.crop((775, 50, 960, 365)), 230, 22, 0))
    toxic_microwave = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(pan_raw.crop((1020, 100, 1255, 365)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.0, 0.0, 1.0, 0.52),),
    )
    soda_vending = trim_rgba(extract_clean_rgba(pan_raw.crop((100, 395, 305, 705)), 230, 22, 0))
    soup_trolley = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(pan_raw.crop((360, 460, 600, 705)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.22, 0.05, 0.78, 0.80),),
    )
    diner_planter = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(pan_raw.crop((625, 440, 940, 705)), 228, 22, 0)),
        thresh=226, sat=22, keep_boxes=((0.0, 0.48, 1.0, 1.0),),
    )
    waste_barrel = trim_rgba(extract_clean_rgba(pan_raw.crop((960, 540, 1033, 700)), 230, 22, 0))
    pantry_rack = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(pan_raw.crop((1033, 400, 1217, 705)), 230, 22, 0)),
        thresh=236, sat=14,
    )
    rose_trash_bin = trim_rgba(extract_clean_rgba(pan_raw.crop((1217, 560, 1305, 705)), 230, 22, 0))

    # Save runtime transparent Hybrid-A sprites for swaying plants & destructibles
    diner_planter.save(RUNTIME_HYBRID_DIR / "kantine_planter_wood.png", optimize=True)
    soda_vending.save(RUNTIME_HYBRID_DIR / "kantine_soda_vending.png", optimize=True)
    soup_trolley.save(RUNTIME_HYBRID_DIR / "kantine_toxic_cauldron.png", optimize=True)

    PROP_SCALE = 0.60  # 1:1 human scale vs playable characters (31x74 px = ~41 px/m)

    def place_prop(
        spr: Image.Image,
        cx_p: int,
        cy_p: int,
        target_w: int,
        collision: bool = True,
        col_inset: tuple[float, float, float, float] = (0.10, 0.22, 0.10, 0.08),
        kind: str = "prop",
        flip_x: bool = False,
        shadow_offset: tuple[int, int] = (2, 4),
    ) -> tuple[int, int, int, int]:
        s = spr.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip_x else spr
        nw = max(14, int(round(target_w * PROP_SCALE)))
        nh = max(8, int(round(s.height * (nw / max(1, s.width)))))
        resized = s.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx_p - nw // 2
        y0 = cy_p - nh // 2
        ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=shadow_offset)
        b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
        b._alpha_composite_wrapped(b.prop_img, resized, x0, y0)
        if collision:
            il, it, ir, ib = col_inset
            rx = int(x0 + nw * il)
            ry = int(y0 + nh * it)
            rw = max(14, int(nw * (1.0 - il - ir)))
            rh = max(12, int(nh * (1.0 - it - ib)))
            b.low_prop_rects.append({"x": rx, "y": ry, "w": rw, "h": rh, "kind": kind})
        return (x0, y0, nw, nh)

    def place_swaying_plant(cx_p: int, cy_p: int, target_w: int = 108) -> None:
        nw = max(24, int(round(target_w * PROP_SCALE)))
        nh = max(16, int(round(diner_planter.height * (nw / max(1, diner_planter.width)))))
        resized = diner_planter.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx_p - nw // 2
        y0 = cy_p - nh // 2
        ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=(2, 4), soft_alpha=0.38, tight_alpha=0.44)
        b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
        box_y = int(y0 + nh * 0.50)
        box_h = max(14, int(nh * 0.48))
        b.low_prop_rects.append({"x": x0 + 4, "y": box_y, "w": max(14, nw - 8), "h": box_h, "kind": "planter"})
        b.swaying_plants.append({
            "x": x0, "y": y0, "w": nw, "h": nh,
            "tex": f"{RES_HYBRID_PREFIX}/kantine_planter_wood.png",
            "anchor_y": 0.52,
            "phase": round(rng.uniform(0.0, math.tau), 3),
            "speed": round(rng.uniform(1.2, 1.6), 3),
            "amp": round(rng.uniform(2.2, 3.0), 2),
        })

    def place_cauldron(spr: Image.Image, cx_p: int, cy_p: int, color: tuple[int, int, int], speed: float) -> None:
        box = place_prop(spr, cx_p, cy_p, target_w=92, col_inset=(0.12, 0.22, 0.12, 0.10), kind="soup_cauldron")
        b.add_animated_prop(
            box[0] + int(box[2] * 0.20), box[1] + int(box[3] * 0.14),
            max(14, int(box[2] * 0.60)), max(12, int(box[3] * 0.44)),
            "soup_cauldron", color=color, speed=speed,
        )

    def place_microwave(cx_p: int, cy_p: int, speed: float = 1.4) -> None:
        mw_box = place_prop(toxic_microwave, cx_p, cy_p, target_w=74, col_inset=(0.10, 0.28, 0.10, 0.06), kind="toxic_microwave")
        b.add_animated_prop(
            mw_box[0] + int(mw_box[2] * 0.18),
            mw_box[1] + int(mw_box[3] * 0.14),
            max(12, int(mw_box[2] * 0.44)),
            max(10, int(mw_box[3] * 0.24)),
            "microwave_hum", color=(112, 232, 118), speed=speed,
        )

    # ── 4) ROOM 1 · COMMERCIAL KITCHEN BAY (x=952..2120, y=72..396) ──────────
    # Back-wall hot line: 3 bubbling soup cauldrons, 3 double stoves, 2 grinders, 3 dish racks, 2 waste barrels
    place_cauldron(cauldron_green, 1004, 116, (122, 206, 62), 1.9)
    place_cauldron(cauldron_orange, 1086, 116, (216, 138, 44), 1.7)
    place_cauldron(cauldron_green, 1168, 116, (122, 206, 62), 2.05)

    place_prop(stove_double, 1284, 118, target_w=112, col_inset=(0.06, 0.24, 0.06, 0.06), kind="kitchen_stove")
    place_prop(stove_double, 1384, 118, target_w=112, col_inset=(0.06, 0.24, 0.06, 0.06), kind="kitchen_stove")
    place_prop(stove_double, 1484, 118, target_w=112, col_inset=(0.06, 0.24, 0.06, 0.06), kind="kitchen_stove")
    place_prop(meat_grinder, 1580, 120, target_w=78, col_inset=(0.14, 0.30, 0.14, 0.06), kind="meat_grinder")
    place_prop(meat_grinder, 1656, 120, target_w=78, col_inset=(0.14, 0.30, 0.14, 0.06), kind="meat_grinder", flip_x=True)
    place_prop(dish_rack, 1756, 118, target_w=100, col_inset=(0.08, 0.26, 0.08, 0.06), kind="dish_rack")
    place_prop(dish_rack, 1848, 118, target_w=100, col_inset=(0.08, 0.26, 0.08, 0.06), kind="dish_rack", flip_x=True)
    place_prop(dish_rack, 1940, 118, target_w=100, col_inset=(0.08, 0.26, 0.08, 0.06), kind="dish_rack")
    place_prop(waste_barrel, 2024, 122, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")
    place_prop(waste_barrel, 2076, 122, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")

    # 3 Stainless-steel central prep islands (generous aisles to all 4 kitchen doors!)
    place_prop(prep_table, 1272, 266, target_w=156, col_inset=(0.06, 0.24, 0.06, 0.08), kind="prep_island")
    place_prop(prep_table, 1536, 266, target_w=156, col_inset=(0.06, 0.24, 0.06, 0.08), kind="prep_island", flip_x=True)
    place_prop(prep_table, 1800, 266, target_w=156, col_inset=(0.06, 0.24, 0.06, 0.08), kind="prep_island")
    place_prop(rose_trash_bin, 1196, 366, target_w=36, collision=False, kind="trash_bin")
    place_prop(rose_trash_bin, 1876, 366, target_w=36, collision=False, kind="trash_bin")
    b.add_animated_prop(1446, 80, 180, 10, "fluorescent_hum", color=(248, 238, 196), speed=1.2)

    # ── 5) ROOM 2 · CENTER-SOUTH BUFFET & TRAY-RETURN FOYER (952..2120) ──────
    # Triple 4-pan buffet serving line flanked by twin cash registers!
    place_prop(cash_register, 1216, 488, target_w=86, col_inset=(0.08, 0.24, 0.08, 0.06), kind="cash_register")
    sv1 = place_prop(serving_counter, 1360, 488, target_w=246, col_inset=(0.04, 0.18, 0.04, 0.08), kind="serving_counter")
    sv2 = place_prop(serving_counter, 1536, 488, target_w=246, col_inset=(0.04, 0.18, 0.04, 0.08), kind="serving_counter", flip_x=True)
    sv3 = place_prop(serving_counter, 1712, 488, target_w=246, col_inset=(0.04, 0.18, 0.04, 0.08), kind="serving_counter")
    place_prop(cash_register, 1856, 488, target_w=86, col_inset=(0.08, 0.24, 0.08, 0.06), kind="cash_register", flip_x=True)
    b.add_animated_prop(sv1[0] + int(sv1[2] * 0.12), sv1[1] + int(sv1[3] * 0.08), int(sv1[2] * 0.24), int(sv1[3] * 0.28), "coffee_steam", color=(242, 240, 234), speed=0.85)
    b.add_animated_prop(sv2[0] + int(sv2[2] * 0.62), sv2[1] + int(sv2[3] * 0.08), int(sv2[2] * 0.24), int(sv2[3] * 0.28), "coffee_steam", color=(242, 240, 234), speed=0.95)
    b.add_animated_prop(sv3[0] + int(sv3[2] * 0.14), sv3[1] + int(sv3[3] * 0.08), int(sv3[2] * 0.24), int(sv3[3] * 0.28), "coffee_steam", color=(242, 240, 234), speed=0.90)

    draw_tray_rail(b, 1290, 540, 140, 10)
    draw_tray_rail(b, 1466, 540, 140, 10)
    draw_tray_rail(b, 1642, 540, 140, 10)

    # Twin self-serve salad bars with central walkthrough & flanking planters/bins
    place_prop(salad_bar, 1384, 738, target_w=244, col_inset=(0.05, 0.18, 0.05, 0.08), kind="salad_bar")
    place_prop(salad_bar, 1688, 738, target_w=244, col_inset=(0.05, 0.18, 0.05, 0.08), kind="salad_bar", flip_x=True)
    place_prop(rose_trash_bin, 1278, 744, target_w=36, collision=False, kind="trash_bin")
    place_prop(rose_trash_bin, 1794, 744, target_w=36, collision=False, kind="trash_bin")
    place_swaying_plant(1134, 744, target_w=108)
    place_swaying_plant(1938, 744, target_w=108)

    # South wall tray-return conveyor, soft-serve machines, bins & planters
    draw_tray_conveyor_alcove(b, 1356, 1026, 360, 52)
    b.add_animated_prop(1368, 1036, 336, 32, "conveyor_belt", color=(122, 130, 136), color2=(204, 194, 178), speed=1.65)
    place_prop(rose_trash_bin, 1326, 1054, target_w=36, collision=False, kind="trash_bin")
    place_prop(rose_trash_bin, 1746, 1054, target_w=36, collision=False, kind="trash_bin")
    place_swaying_plant(1248, 1052, target_w=108)
    place_swaying_plant(1824, 1052, target_w=108)
    place_prop(soft_serve, 1164, 1044, target_w=56, col_inset=(0.12, 0.30, 0.12, 0.06), kind="soft_serve")
    place_prop(soft_serve, 1908, 1044, target_w=56, col_inset=(0.12, 0.30, 0.12, 0.06), kind="soft_serve", flip_x=True)

    # ── 6) ROOM 3 · WEST RETRO MAIN DINING HALL (0..912, X-Wrap West!) ───────
    # North wall amenities
    place_swaying_plant(108, 106, target_w=108)
    place_swaying_plant(456, 106, target_w=108)
    place_prop(soft_serve, 738, 114, target_w=56, col_inset=(0.12, 0.30, 0.12, 0.06), kind="soft_serve")
    place_microwave(816, 112, speed=1.35)
    place_prop(rose_trash_bin, 868, 116, target_w=36, collision=False, kind="trash_bin")

    # 3x4 dense retro diner dining grid (12 seating groups — 1:1 human scale!)
    west_grid = [
        (160, 256, booth_set, 190, "diner_booth"),
        (456, 256, tbl_mustard, 184, "dining_table"),
        (752, 256, tbl_altrosa, 172, "dining_table"),
        (160, 468, tbl_altrosa, 172, "dining_table"),
        (456, 468, booth_set, 190, "diner_booth"),
        (752, 468, tbl_mustard, 184, "dining_table"),
        (160, 696, tbl_mustard, 184, "dining_table"),
        (456, 696, tbl_altrosa, 172, "dining_table"),
        (752, 696, booth_set, 190, "diner_booth"),
        (160, 918, booth_set, 190, "diner_booth"),
        (456, 918, tbl_mustard, 184, "dining_table"),
        (752, 918, tbl_altrosa, 172, "dining_table"),
    ]
    for gx, gy, spr, tw, knd in west_grid:
        place_prop(spr, gx, gy, target_w=tw, col_inset=(0.06, 0.16, 0.06, 0.10), kind=knd)

    # South wall amenities
    place_prop(waste_barrel, 92, 1050, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")
    place_swaying_plant(308, 1052, target_w=108)
    place_swaying_plant(604, 1052, target_w=108)
    place_prop(rose_trash_bin, 864, 1056, target_w=36, collision=False, kind="trash_bin")

    # ── 7) ROOM 4 · NE ENCLOSED PANTRY & DISH-STORAGE ROOM (2160..2824, 72..396)
    place_prop(pantry_rack, 2224, 118, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack")
    place_prop(pantry_rack, 2308, 118, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack", flip_x=True)
    place_prop(dish_rack, 2418, 118, target_w=100, col_inset=(0.08, 0.26, 0.08, 0.06), kind="dish_rack")
    place_prop(pantry_rack, 2536, 118, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack")
    place_prop(pantry_rack, 2620, 118, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack", flip_x=True)
    place_prop(dish_rack, 2722, 118, target_w=100, col_inset=(0.08, 0.26, 0.08, 0.06), kind="dish_rack", flip_x=True)
    place_prop(waste_barrel, 2788, 122, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")

    # Pantry south wall storage racks (clear of central 2432..2624 door!)
    place_prop(pantry_rack, 2236, 344, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack")
    place_prop(pantry_rack, 2324, 344, target_w=82, col_inset=(0.08, 0.28, 0.08, 0.06), kind="pantry_rack", flip_x=True)
    place_prop(waste_barrel, 2774, 354, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")

    # Outer X-wrap NE corner swaying planter & bin (clear of East Pantry door!)
    place_swaying_plant(2954, 106, target_w=108)
    place_prop(rose_trash_bin, 3028, 112, target_w=36, collision=False, kind="trash_bin")

    # ── 8) ROOM 5 · SE LATE-SHIFT DINER BOOTH LOUNGE (2160..3072, 440..1088) ─
    place_microwave(2252, 476, speed=1.4)
    place_prop(rose_trash_bin, 2312, 480, target_w=36, collision=False, kind="trash_bin")
    place_prop(soft_serve, 2374, 482, target_w=56, col_inset=(0.12, 0.30, 0.12, 0.06), kind="soft_serve")

    place_microwave(2704, 476, speed=1.55)
    place_prop(rose_trash_bin, 2764, 480, target_w=36, collision=False, kind="trash_bin")
    place_swaying_plant(2868, 480, target_w=108)

    # 3x2 dense late-shift booth & table grid (6 seating groups — 1:1 human scale!)
    east_grid = [
        (2316, 668, booth_set, 190, "diner_booth"),
        (2612, 668, tbl_mustard, 184, "dining_table"),
        (2908, 668, booth_set, 190, "diner_booth"),
        (2316, 918, tbl_altrosa, 172, "dining_table"),
        (2612, 918, booth_set, 190, "diner_booth"),
        (2908, 918, tbl_mustard, 184, "dining_table"),
    ]
    for gx, gy, spr, tw, knd in east_grid:
        place_prop(spr, gx, gy, target_w=tw, col_inset=(0.06, 0.16, 0.06, 0.10), kind=knd)

    place_prop(rose_trash_bin, 2208, 1054, target_w=36, collision=False, kind="trash_bin")
    place_swaying_plant(2464, 1052, target_w=108)
    place_swaying_plant(2760, 1052, target_w=108)
    place_prop(waste_barrel, 2994, 1050, target_w=42, col_inset=(0.14, 0.34, 0.14, 0.06), kind="waste_barrel")

    # ── 9) Organic Glossy Slippery Soup & Gravy Puddles (test_wrap_maps invariant!)
    for px, py, rx, ry, col, rim in [
        (308, 584, 52, 36, (124, 164, 52), (76, 106, 28)),
        (1176, 616, 56, 38, (164, 110, 42), (104, 66, 22)),
        (1896, 616, 56, 38, (124, 164, 52), (76, 106, 28)),
        (2464, 792, 54, 38, (164, 110, 42), (104, 66, 22)),
        (604, 808, 50, 34, (124, 164, 52), (76, 106, 28)),
    ]:
        b.add_slippery_puddle(px, py, rx, ry, col, rim)

    # Subtle X-wrap entry floor strips along West/East seam
    b.paint_hazard_stripes(0, 464, 18, 208)
    b.paint_hazard_stripes(W - 18, 464, 18, 208)

    # ── 10) Interactive Destructible Specials (Wall-Backed & 1:1 Player Scale!) ──
    b.destructible_slots.append({"x": 636, "y": 114, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/kantine_soda_vending.png", "size": 64.0})
    b.destructible_slots.append({"x": 2694, "y": 344, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/kantine_toxic_cauldron.png", "size": 54.0})
    b.destructible_slots.append({"x": 1036, "y": 1044, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/kantine_soda_vending.png", "size": 64.0})
    b.destructible_slots.append({"x": 2036, "y": 1044, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/kantine_toxic_cauldron.png", "size": 54.0})

    b.player_spawn = (1156, 616)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 04_kantine WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_04_kantine_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 04_kantine Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} plants={len(res.get('swaying_plants', []))} "
        f"| puddles={len(res['slippery_rects'])} anims={len(res['animated_props'])} "
        f"| flow_unreach={unreach_n} | validation={res['validation']}"
    )

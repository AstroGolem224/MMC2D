"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 5 (05_recycling).

Follows Matthias's selected direction (5A Concrete/Shredder/Grates with HEAVIER RUST & EARTHY BROWN),
powered by unified image-generator Hybrid-A sheets (`ig_*.png`) — ZERO legacy assets:
- 5 distinct walled zones + seamless Torus wrap corridors:
  1. NW Paper Mill & Shredding Room (3 rust_gate doors)
  2. NE Auto Wreck & Hydraulic Compactor Bay (3 rust_gate doors)
  3. SW Sorting Yard & Burn Bay (3 rust_gate doors)
  4. SE E-Waste Dismantling & Control Room (3 rust_gate doors)
  5. Central Shredder, Incinerator & Conveyor Hall
- 12 proximity-triggered 'rust_gate' blast doors embedded in corroded corrugated-rust & wire-mesh walls
- 19 Klaus-calibrated (34x72 px) heavily rusted industrial props & live animations
  (shredder rollers, incinerator glow, burn barrels, circuit hatches, conveyors, consoles, coolant puddles)
"""

from __future__ import annotations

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

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "05_recycling"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_05_recycling"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_05_recycling"


def paint_rusted_hazard(decal_img: Image.Image, x: int, y: int, w: int, h: int) -> None:
    """Paints aged, slightly rust-dulled yellow-and-charcoal industrial hazard stripes."""
    strip = Image.new("RGBA", (w, h), (42, 34, 28, 232))
    sd = ImageDraw.Draw(strip)
    period = 28
    for i in range(-h, w + h, period):
        pts = [(i, h), (i + 14, h), (i + 14 + h, 0), (i + h, 0)]
        sd.polygon(pts, fill=(192, 142, 34, 224))
    sd.rectangle([0, 0, w - 1, h - 1], outline=(24, 20, 18, 235), width=2)
    decal_img.alpha_composite(strip, (x, y))


def paint_coolant_puddle(b: WrapMapBuilder, cx: int, cy: int) -> None:
    """Paints a restrained muted-green leaking pipe coolant puddle with subtle shimmer."""
    dd = ImageDraw.Draw(b.decal_img)
    dd.ellipse([cx - 46, cy - 20, cx + 38, cy + 20], fill=(82, 134, 88, 96), outline=(44, 78, 48, 128), width=2)
    dd.ellipse([cx - 16, cy - 24, cx + 48, cy + 12], fill=(88, 144, 94, 88))
    dd.ellipse([cx - 26, cy - 10, cx + 18, cy + 8], fill=(134, 194, 138, 66))
    b.add_animated_prop(cx - 40, cy - 18, 80, 36, "puddle_shimmer", color=(144, 222, 148), speed=1.25)


def build_05_recycling_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("05_recycling", "Recycling-Anlage", "torus", W, H, seed=505, readability_darken=0.88)
    b.texture_filter = "linear"
    rng = random.Random(505)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless Image-Generator Rust-Brown Concrete & Steel Grate Walkways ──
    b.floor_img = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_rust_concrete.png", seed=505, tile_px=96,
        sat_factor=0.90, bright_factor=0.84, rgb_mul=(1.03, 0.96, 0.90),
    )

    # Corroded rust-brown steel floor grating ring around central shredder core
    grate_h = build_shuffled_floor(
        1024, 128, KIT_DIR / "tile_rust_grate.png", seed=511, tile_px=64,
        sat_factor=0.92, bright_factor=0.84, rgb_mul=(1.06, 0.92, 0.84),
    )
    grate_v = build_shuffled_floor(
        128, 640, KIT_DIR / "tile_rust_grate.png", seed=512, tile_px=64,
        sat_factor=0.92, bright_factor=0.84, rgb_mul=(1.06, 0.92, 0.84),
    )
    b.floor_img.paste(grate_h, (1024, 1184))
    b.floor_img.paste(grate_h, (1024, 1760))
    b.floor_img.paste(grate_v, (1024, 1216))
    b.floor_img.paste(grate_v, (1920, 1216))

    # Subtle grate workpads inside NW Paper Mill, NE Compactor Bay & SE E-Waste Control Room
    bay_pad = build_shuffled_floor(
        384, 256, KIT_DIR / "tile_rust_grate.png", seed=515, tile_px=64,
        sat_factor=0.88, bright_factor=0.82, rgb_mul=(1.04, 0.92, 0.84),
    )
    b.floor_img.paste(bay_pad, (2272, 2368))
    b.floor_img.paste(bay_pad, (224, 128))
    b.floor_img.paste(bay_pad, (2016, 128))

    dd = ImageDraw.Draw(b.decal_img)
    # Subtle weathered oil blotches & rust dust stains across concrete bays (drawn UNDER hazard stripes!)
    for _ in range(28):
        sx = rng.randint(120, W - 120)
        sy = rng.randint(120, H - 120)
        rx = rng.randint(24, 58)
        ry = rng.randint(16, 40)
        col = (68, 42, 24, 42) if rng.random() < 0.65 else (28, 24, 22, 46)
        dd.ellipse([sx - rx, sy - ry, sx + rx, sy + ry], fill=col)

    dd.rectangle([1024, 1184, 2047, 1887], outline=(32, 24, 18, 220), width=4)
    dd.rectangle([1152, 1312, 1919, 1759], outline=(32, 24, 18, 220), width=4)
    for px, py in ((2272, 2368), (224, 128), (2016, 128)):
        dd.rectangle([px, py, px + 383, py + 255], outline=(32, 24, 18, 215), width=3)

    # Aged rusted hazard borders framing the wide Torus main cross-corridors
    for hx in (1320, 1728):
        paint_rusted_hazard(b.decal_img, hx, 0, 24, 1120)
        paint_rusted_hazard(b.decal_img, hx, 1952, 24, 1120)
    for hy in (1320, 1728):
        paint_rusted_hazard(b.decal_img, 0, hy, 880, 24)
        paint_rusted_hazard(b.decal_img, 2192, hy, 880, 24)
    paint_rusted_hazard(b.decal_img, 1000, 1160, 1072, 24)
    paint_rusted_hazard(b.decal_img, 1000, 1888, 1072, 24)

    # ── 2) Corroded Corrugated Rust Walls, Wire-Mesh Partitions & 12 'rust_gate' Doors ──
    wp = ThemedHybridWallPainter(
        b, KIT_DIR / "tex_corrugated_rust_wall.png", theme="recycling",
        crop_margin=(0, 74, 0, 74), cap_bright=0.92, face_bright=0.76,
    )
    # Outer Torus perimeter walls with wide 384px open wrap passages (zero doubled seam gates!)
    wp.add_segmented_h(0, W, 0, 44, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_h(0, W, H - 44, 44, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_v(0, 44, H - 44, 44, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_v(W - 44, 44, H - 44, 44, [(1344, 1728)], kind="solid", add_doors=False)

    # Room 1: NW Paper Mill & Shredding Room (44..1216, 44..1152) — 3 'rust_gate' doors!
    wp.add_segmented_h(44, 1216, 1108, 44, [(240, 448), (816, 1024)], kind="mesh", add_doors=True, door_style="rust_gate")
    wp.add_segmented_v(1172, 44, 1108, 44, [(440, 664)], kind="solid", add_doors=True, door_style="rust_gate")

    # Room 2: NE Auto Wreck & Compactor Bay (1856..3028, 44..1152) — 3 'rust_gate' doors!
    wp.add_segmented_h(1856, 3028, 1108, 44, [(2048, 2256), (2624, 2832)], kind="mesh", add_doors=True, door_style="rust_gate")
    wp.add_segmented_v(1856, 44, 1108, 44, [(440, 664)], kind="solid", add_doors=True, door_style="rust_gate")

    # Room 3: SW Sorting Yard & Burn Bay (44..1216, 1920..3028) — 3 'rust_gate' doors!
    wp.add_segmented_h(44, 1216, 1920, 44, [(240, 448), (816, 1024)], kind="mesh", add_doors=True, door_style="rust_gate")
    wp.add_segmented_v(1172, 1964, 3028, 44, [(2408, 2632)], kind="solid", add_doors=True, door_style="rust_gate")

    # Room 4: SE E-Waste Dismantling & Control Room (1856..3028, 1920..3028) — 3 'rust_gate' doors!
    wp.add_segmented_h(1856, 3028, 1920, 44, [(2048, 2256), (2624, 2832)], kind="mesh", add_doors=True, door_style="rust_gate")
    wp.add_segmented_v(1856, 1964, 3028, 44, [(2408, 2632)], kind="solid", add_doors=True, door_style="rust_gate")

    # ── 3) Extract All 19 Fresh Image-Generator Hybrid-A Recycling Sprites ────
    mach_raw = Image.open(KIT_DIR / "ig_props_heavy_machines.png")
    shredder_pit = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(mach_raw.crop((160, 30, 510, 360)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.12, 0.12, 0.88, 0.88),),
    )
    incinerator_pit = trim_rgba(extract_clean_rgba(mach_raw.crop((835, 40, 1180, 360)), 230, 22, 0))
    paper_shredder = trim_rgba(extract_clean_rgba(mach_raw.crop((165, 395, 520, 745)), 230, 22, 0))
    compactor_press = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(mach_raw.crop((835, 390, 1180, 735)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.0, 0.0, 1.0, 0.34), (0.0, 0.72, 1.0, 1.0)),
    )

    salv_raw = Image.open(KIT_DIR / "ig_props_salvage_bays.png")
    conveyor_spr = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(salv_raw.crop((25, 100, 445, 320)), 230, 22, 0)),
        thresh=234, sat=14,
    )
    control_console = trim_rgba(extract_clean_rgba(salv_raw.crop((505, 65, 840, 340)), 230, 22, 0))
    circuit_hatch_spr = trim_rgba(extract_clean_rgba(salv_raw.crop((970, 55, 1270, 355)), 230, 22, 0))
    junk_car = trim_rgba(extract_clean_rgba(salv_raw.crop((25, 445, 460, 680)), 230, 22, 0))
    ewaste_bench = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(salv_raw.crop((465, 440, 880, 695)), 230, 22, 0)),
        thresh=234, sat=16, keep_boxes=((0.08, 0.06, 0.90, 0.84),),
    )
    scrap_dumpster = trim_rgba(extract_clean_rgba(salv_raw.crop((920, 435, 1320, 705)), 230, 22, 0))

    scrap_raw = Image.open(KIT_DIR / "ig_props_scrap_dest.png")
    paper_bales = trim_rgba(extract_clean_rgba(scrap_raw.crop((25, 45, 340, 370)), 230, 22, 0))
    crt_junk_pile = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(scrap_raw.crop((345, 60, 680, 365)), 230, 22, 0)),
        thresh=234, sat=14,
    )
    oil_drums_3 = trim_rgba(extract_clean_rgba(scrap_raw.crop((685, 55, 985, 370)), 230, 22, 0))
    crushed_cube_spool = trim_rgba(extract_clean_rgba(scrap_raw.crop((1000, 60, 1320, 360)), 230, 22, 0))
    shopping_cart = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(scrap_raw.crop((30, 385, 330, 730)), 230, 22, 0)),
        thresh=228, sat=18,
    )
    burn_barrel = trim_rgba(extract_clean_rgba(scrap_raw.crop((405, 405, 615, 725)), 230, 22, 0))
    valve_archive = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(scrap_raw.crop((665, 410, 1000, 720)), 230, 22, 0)),
        thresh=232, sat=16, keep_boxes=((0.42, 0.38, 1.0, 1.0),),
    )
    rust_water_cooler = trim_rgba(extract_clean_rgba(scrap_raw.crop((1020, 405, 1140, 715)), 230, 22, 0))
    rust_locker = trim_rgba(extract_clean_rgba(scrap_raw.crop((1140, 400, 1310, 730)), 230, 22, 0))

    # Save runtime transparent Hybrid-A sprites for interactive destructibles
    rust_water_cooler.save(RUNTIME_HYBRID_DIR / "rust_water_cooler.png", optimize=True)
    rust_locker.save(RUNTIME_HYBRID_DIR / "rust_scrap_router.png", optimize=True)

    def place_prop(
        spr: Image.Image,
        cx_p: int,
        cy_p: int,
        target_w: int,
        collision: bool = True,
        col_inset: tuple[float, float, float, float] = (0.10, 0.20, 0.10, 0.08),
        kind: str = "prop",
        flip_x: bool = False,
        shadow_offset: tuple[int, int] = (4, 6),
        to_decal: bool = False,
    ) -> tuple[int, int, int, int]:
        s = spr.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip_x else spr
        nw = target_w
        nh = max(8, int(round(s.height * (target_w / max(1, s.width)))))
        resized = s.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx_p - nw // 2
        y0 = cy_p - nh // 2
        if not to_decal:
            ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=shadow_offset)
            b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
            b._alpha_composite_wrapped(b.prop_img, resized, x0, y0)
        else:
            b._alpha_composite_wrapped(b.decal_img, resized, x0, y0)
        if collision:
            il, it, ir, ib = col_inset
            rx = int(x0 + nw * il)
            ry = int(y0 + nh * it)
            rw = max(18, int(nw * (1.0 - il - ir)))
            rh = max(16, int(nh * (1.0 - it - ib)))
            b.low_prop_rects.append({"x": rx, "y": ry, "w": rw, "h": rh, "kind": kind})
        return (x0, y0, nw, nh)

    # ── 4) ROOM 5 · CENTRAL SHREDDER, INCINERATOR & CONVEYOR HALL ─────────────
    cx, cy = 1536, 1536
    sp_box = place_prop(shredder_pit, cx, cy, target_w=276, col_inset=(0.06, 0.06, 0.06, 0.06), kind="shredder_pit", shadow_offset=(2, 4))
    b.add_animated_prop(sp_box[0] + 44, sp_box[1] + 50, sp_box[2] - 88, sp_box[3] - 100, "shredder_rollers", color=(158, 122, 92), color2=(66, 46, 36), speed=2.4)

    # Twin Recessed Amber Incinerator Grate Pits flanking central Shredder Pit
    for ix, iy in [(1144, 1536), (1928, 1536)]:
        inc_box = place_prop(incinerator_pit, ix, iy, target_w=166, col_inset=(0.08, 0.08, 0.08, 0.08), kind="incinerator", shadow_offset=(2, 4))
        b.add_animated_prop(inc_box[0] + 22, inc_box[1] + 22, inc_box[2] - 44, inc_box[3] - 44, "incinerator_glow", color=(236, 124, 34), color2=(255, 206, 86), speed=2.0)
        b.paint_light_pool(ix, iy, 210, 210, (232, 114, 34), peak_alpha=26)

    # Walkable Recessed Green E-Waste Circuit Floor Hatches (North & South approaches to Core)
    for hx, hy in [(1536, 1248), (1536, 1824)]:
        place_prop(circuit_hatch_spr, hx, hy, target_w=108, collision=False, kind="circuit_hatch", to_decal=True)
        b.add_animated_prop(hx - 36, hy - 36, 72, 72, "circuit_hatch", color=(56, 226, 122), speed=1.8)
        b.paint_light_pool(hx, hy, 118, 118, (48, 212, 116), peak_alpha=18)

    # Twin Industrial Roller Conveyor Belts feeding the Central Hall from West & East Corridors
    cv1 = place_prop(conveyor_spr, 624, 1536, target_w=308, col_inset=(0.04, 0.22, 0.04, 0.14), kind="conveyor")
    b.add_animated_prop(cv1[0] + 18, cv1[1] + int(cv1[3] * 0.26), cv1[2] - 36, int(cv1[3] * 0.42), "conveyor_belt", color=(138, 104, 78), color2=(186, 148, 102), speed=1.9)
    cv2 = place_prop(conveyor_spr, 2448, 1536, target_w=308, col_inset=(0.04, 0.22, 0.04, 0.14), kind="conveyor", flip_x=True)
    b.add_animated_prop(cv2[0] + 18, cv2[1] + int(cv2[3] * 0.26), cv2[2] - 36, int(cv2[3] * 0.42), "conveyor_belt", color=(138, 104, 78), color2=(186, 148, 102), speed=-1.9)

    # ── 5) ROOM 1 · NW PAPER MILL & SHREDDING ROOM (44..1172, 44..1108) ──────
    place_prop(paper_shredder, 272, 228, target_w=134, col_inset=(0.08, 0.22, 0.08, 0.06), kind="paper_shredder")
    place_prop(paper_bales, 466, 236, target_w=112, col_inset=(0.08, 0.24, 0.08, 0.08), kind="paper_bales")
    place_prop(paper_shredder, 654, 228, target_w=134, col_inset=(0.08, 0.22, 0.08, 0.06), kind="paper_shredder", flip_x=True)
    place_prop(scrap_dumpster, 932, 234, target_w=172, col_inset=(0.06, 0.20, 0.06, 0.08), kind="scrap_dumpster")

    place_prop(valve_archive, 212, 576, target_w=114, col_inset=(0.10, 0.26, 0.10, 0.08), kind="pipe_valve")
    paint_coolant_puddle(b, 312, 628)
    place_prop(paper_bales, 608, 592, target_w=114, col_inset=(0.08, 0.24, 0.08, 0.08), kind="paper_bales", flip_x=True)
    place_prop(oil_drums_3, 964, 576, target_w=96, col_inset=(0.10, 0.24, 0.10, 0.08), kind="oil_drums")

    place_prop(shopping_cart, 212, 874, target_w=92, col_inset=(0.12, 0.28, 0.12, 0.08), kind="shopping_cart")
    cc1 = place_prop(control_console, 632, 994, target_w=108, col_inset=(0.08, 0.26, 0.08, 0.06), kind="control_console")
    b.add_animated_prop(cc1[0] + 22, cc1[1] + int(cc1[3] * 0.44), cc1[2] - 44, 8, "server_leds", color=(72, 234, 126), color2=(236, 78, 56), speed=2.0)

    # ── 6) ROOM 2 · NE AUTO WRECK & COMPACTOR BAY (1900..3028, 44..1108) ─────
    place_prop(compactor_press, 2144, 230, target_w=144, col_inset=(0.08, 0.20, 0.08, 0.06), kind="compactor_press")
    place_prop(crushed_cube_spool, 2374, 240, target_w=118, col_inset=(0.10, 0.24, 0.10, 0.08), kind="scrap_cube")
    place_prop(junk_car, 2736, 250, target_w=236, col_inset=(0.06, 0.14, 0.06, 0.12), kind="junk_car")

    cc2 = place_prop(control_console, 2140, 564, target_w=108, col_inset=(0.08, 0.26, 0.08, 0.06), kind="control_console")
    b.add_animated_prop(cc2[0] + 22, cc2[1] + int(cc2[3] * 0.44), cc2[2] - 44, 8, "server_leds", color=(72, 234, 126), color2=(236, 78, 56), speed=2.1)
    place_prop(crushed_cube_spool, 2480, 608, target_w=118, col_inset=(0.10, 0.24, 0.10, 0.08), kind="scrap_cube", flip_x=True)
    place_prop(scrap_dumpster, 2834, 588, target_w=174, col_inset=(0.06, 0.20, 0.06, 0.08), kind="scrap_dumpster", flip_x=True)

    bb_ne = place_prop(burn_barrel, 2440, 886, target_w=68, col_inset=(0.14, 0.26, 0.14, 0.08), kind="burn_barrel")
    b.add_animated_prop(bb_ne[0] + 10, bb_ne[1] + 6, bb_ne[2] - 20, bb_ne[3] - 32, "burn_barrel_fire", color=(244, 128, 36), color2=(255, 224, 96), speed=1.45)
    b.paint_light_pool(2440, 886, 130, 130, (238, 122, 34), peak_alpha=22)
    place_prop(oil_drums_3, 2896, 892, target_w=96, col_inset=(0.10, 0.24, 0.10, 0.08), kind="oil_drums")

    # ── 7) ROOM 3 · SW SORTING YARD & BURN BAY (44..1172, 1964..3028) ────────
    bb1 = place_prop(burn_barrel, 256, 2368, target_w=68, col_inset=(0.14, 0.26, 0.14, 0.08), kind="burn_barrel")
    b.add_animated_prop(bb1[0] + 10, bb1[1] + 6, bb1[2] - 20, bb1[3] - 32, "burn_barrel_fire", color=(244, 128, 36), color2=(255, 224, 96), speed=1.4)
    b.paint_light_pool(256, 2368, 130, 130, (238, 122, 34), peak_alpha=22)
    place_prop(shopping_cart, 444, 2376, target_w=94, col_inset=(0.12, 0.28, 0.12, 0.08), kind="shopping_cart", flip_x=True)

    bb2 = place_prop(burn_barrel, 712, 2392, target_w=68, col_inset=(0.14, 0.26, 0.14, 0.08), kind="burn_barrel")
    b.add_animated_prop(bb2[0] + 10, bb2[1] + 6, bb2[2] - 20, bb2[3] - 32, "burn_barrel_fire", color=(244, 128, 36), color2=(255, 224, 96), speed=1.58)
    b.paint_light_pool(712, 2392, 130, 130, (238, 122, 34), peak_alpha=22)
    place_prop(shopping_cart, 916, 2376, target_w=94, col_inset=(0.12, 0.28, 0.12, 0.08), kind="shopping_cart")

    place_prop(scrap_dumpster, 268, 2828, target_w=176, col_inset=(0.06, 0.20, 0.06, 0.08), kind="scrap_dumpster")
    place_prop(paper_bales, 512, 2838, target_w=114, col_inset=(0.08, 0.24, 0.08, 0.08), kind="paper_bales")
    place_prop(oil_drums_3, 712, 2844, target_w=96, col_inset=(0.10, 0.24, 0.10, 0.08), kind="oil_drums")
    place_prop(paper_shredder, 944, 2826, target_w=134, col_inset=(0.08, 0.22, 0.08, 0.06), kind="paper_shredder", flip_x=True)

    # ── 8) ROOM 4 · SE E-WASTE DISMANTLING & CONTROL ROOM (1900..3028, 1964..3028)
    place_prop(circuit_hatch_spr, 2464, 2496, target_w=108, collision=False, kind="circuit_hatch", to_decal=True)
    b.add_animated_prop(2464 - 36, 2496 - 36, 72, 72, "circuit_hatch", color=(56, 226, 122), speed=1.7)
    b.paint_light_pool(2464, 2496, 118, 118, (48, 212, 116), peak_alpha=18)

    ew1 = place_prop(ewaste_bench, 2178, 2194, target_w=176, col_inset=(0.06, 0.20, 0.06, 0.10), kind="ewaste_bench")
    b.add_animated_prop(ew1[0] + int(ew1[2] * 0.66), ew1[1] + int(ew1[3] * 0.26), 24, 16, "server_leds", color=(76, 232, 138), color2=(244, 186, 56), speed=1.8)
    ew2 = place_prop(ewaste_bench, 2746, 2194, target_w=176, col_inset=(0.06, 0.20, 0.06, 0.10), kind="ewaste_bench", flip_x=True)
    b.add_animated_prop(ew2[0] + int(ew2[2] * 0.18), ew2[1] + int(ew2[3] * 0.26), 24, 16, "server_leds", color=(76, 232, 138), color2=(244, 186, 56), speed=1.6)

    place_prop(valve_archive, 2854, 2478, target_w=114, col_inset=(0.10, 0.26, 0.10, 0.08), kind="pipe_valve", flip_x=True)
    paint_coolant_puddle(b, 2748, 2530)

    cc3 = place_prop(control_console, 2124, 2844, target_w=108, col_inset=(0.08, 0.26, 0.08, 0.06), kind="control_console")
    b.add_animated_prop(cc3[0] + 22, cc3[1] + int(cc3[3] * 0.44), cc3[2] - 44, 8, "server_leds", color=(72, 234, 126), color2=(236, 78, 56), speed=2.2)
    place_prop(crt_junk_pile, 2436, 2834, target_w=144, col_inset=(0.10, 0.22, 0.10, 0.08), kind="crt_junk_pile")
    place_prop(crt_junk_pile, 2808, 2826, target_w=144, col_inset=(0.10, 0.22, 0.10, 0.08), kind="crt_junk_pile", flip_x=True)

    # ── 9) Interactive Destructible Specials (Rusted & Klaus-Calibrated!) ────
    b.destructible_slots.append({"x": 1094, "y": 156, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/rust_water_cooler.png", "size": 84.0})
    b.destructible_slots.append({"x": 2886, "y": 1222, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/rust_water_cooler.png", "size": 84.0})
    b.destructible_slots.append({"x": 182, "y": 1848, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/rust_scrap_router.png", "size": 98.0})
    b.destructible_slots.append({"x": 1974, "y": 2864, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/rust_scrap_router.png", "size": 98.0})

    b.player_spawn = (1536, 980)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 05_recycling WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_05_recycling_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 05_recycling Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} anims={len(res['animated_props'])} "
        f"| flow_unreach={unreach_n} | validation={res['validation']}"
    )

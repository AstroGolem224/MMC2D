"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 8 (08_gym).

Powered by unified image-generator Hybrid-A sheets (`ig_*.png`) — ZERO legacy assets:
- 4 distinct walled gym studios + central kettlebell & free-weights arena + seamless Torus sprint track:
  1. NW Functional, Hamster-Wheel & VR Studio (3 gym_glass doors)
  2. NE Boxing & Martial-Arts Parquet Studio (3 gym_glass doors)
  3. SW Cardio, Treadmill & Spinning Hall (3 gym_glass doors)
  4. SE Locker Room & Protein Shake Bar (3 gym_glass doors)
  5. Central Kettlebell Monument & East Steel Free-Weights Zone
- 12 proximity-triggered 'gym_glass' sliding doors & 6 shader-swaying slate gym planters
- 20 Klaus-calibrated (34x72 px) gym props with 2-layer grounded AO & dialed-back indoor lighting
- Live animations: sprint_track, neon_kettlebell, protein_tank, treadmill console LEDs, swaying plants
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from typing import Any

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

from hybrid_a_buero import (
    KIT_DIR as BUERO_KIT_DIR,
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
from render_lib import ASSETS_DIR, WrapMapBuilder, make_parquet_array, rgba

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "08_gym"
SERVER_KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "02_server"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_08_gym"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_08_gym"


def tile_interlocking_rubber(W: int, H: int, path: Path, block_px: int = 256) -> Image.Image:
    """Tiles the 4x4 interlocking rubber puzzle-mat sheet cleanly without rotating individual puzzle tabs."""
    sheet = Image.open(path).convert("RGB").resize((block_px, block_px), Image.Resampling.LANCZOS)
    sheet = ImageEnhance.Brightness(sheet).enhance(0.92)
    out = Image.new("RGB", (W, H))
    for y in range(0, H, block_px):
        for x in range(0, W, block_px):
            out.paste(sheet, (x, y))
    return out.convert("RGBA")


def build_08_gym_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("08_gym", "Firmenfitnessstudio", "torus", W, H, seed=808, readability_darken=0.88)
    b.texture_filter = "linear"
    rng = random.Random(808)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless Interlocking Rubber Gym Floor + Parquet, Steel & Tile Zones ─
    b.floor_img = tile_interlocking_rubber(W, H, KIT_DIR / "ig_tile_rubber_floor.png", block_px=256)

    # NE Boxing & Mat Studio: Warm Wood Parquet (cleanly inside 1984..2944, 128..960!)
    b.paint_floor_zone(1984, 128, 960, 832, make_parquet_array(960, 832, seed=811), border_color=(72, 82, 92), border_px=4)

    # East Free-Weights Zone: Brushed Gunmetal Steel Plates (1920..2752, 1216..1856)
    steel_zone = build_shuffled_floor(
        832, 640, SERVER_KIT_DIR / "tile_server_control.png", seed=812, tile_px=64,
        sat_factor=0.75, bright_factor=0.92,
    )
    b.floor_img.paste(steel_zone, (1920, 1216))

    # SE Locker Room & Protein Lounge: Clean Slate Gym Tiles (1984..2944, 2112..2944)
    locker_zone = build_shuffled_floor(
        960, 832, SERVER_KIT_DIR / "ig_tile_raised_floor.png", seed=813, tile_px=64,
        sat_factor=0.72, bright_factor=0.74, rgb_mul=(0.94, 0.98, 1.04),
    )
    b.floor_img.paste(locker_zone, (1984, 2112))

    # Restrained Athletic Indoor Sprint Track (Torus-Wrap N<->S and E<->W, dialed-back color!)
    dd = ImageDraw.Draw(b.decal_img)
    dd.rectangle([1920, 1216, 2751, 1855], outline=(24, 28, 34, 225), width=3)

    track_bg = (38, 42, 52)
    track_berry = (196, 68, 166)
    track_cyan = (62, 194, 214)

    def draw_track_band_h(x0: int, x1: int, cy: int, half_w: int = 76) -> None:
        dd.rectangle([x0, cy - half_w, x1, cy + half_w], fill=rgba(track_bg, 238))
        dd.line([(x0, cy - half_w + 4), (x1, cy - half_w + 4)], fill=rgba(track_cyan, 200), width=4)
        dd.line([(x0, cy + half_w - 4), (x1, cy + half_w - 4)], fill=rgba(track_cyan, 200), width=4)
        dd.line([(x0, cy - 22), (x1, cy - 22)], fill=rgba(track_berry, 175), width=3)
        dd.line([(x0, cy + 22), (x1, cy + 22)], fill=rgba(track_berry, 175), width=3)
        b.add_animated_prop(x0, cy - half_w + 16, x1 - x0, (half_w - 16) * 2, "sprint_track", color=track_berry, color2=track_cyan, speed=1.6, extra={"axis": "h"})

    def draw_track_band_v(y0: int, y1: int, cx: int, half_w: int = 76) -> None:
        dd.rectangle([cx - half_w, y0, cx + half_w, y1], fill=rgba(track_bg, 238))
        dd.line([(cx - half_w + 4, y0), (cx - half_w + 4, y1)], fill=rgba(track_cyan, 200), width=4)
        dd.line([(cx + half_w - 4, y0), (cx + half_w - 4, y1)], fill=rgba(track_cyan, 200), width=4)
        dd.line([(cx - 22, y0), (cx - 22, y1)], fill=rgba(track_berry, 175), width=3)
        dd.line([(cx + 22, y0), (cx + 22, y1)], fill=rgba(track_berry, 175), width=3)
        b.add_animated_prop(cx - half_w + 16, y0, (half_w - 16) * 2, y1 - y0, "sprint_track", color=track_berry, color2=track_cyan, speed=1.6, extra={"axis": "v"})

    # Main Torus wrap cross (split cleanly around kx=980 kettlebell!) + symmetric full perimeter indoor sprint loop
    draw_track_band_v(0, H, 1536, half_w=76)
    draw_track_band_h(0, 864, 1536, half_w=76)
    draw_track_band_h(1096, W, 1536, half_w=76)
    draw_track_band_h(216, 2864, 1088, half_w=54)
    draw_track_band_h(216, 2864, 1984, half_w=54)
    draw_track_band_v(1142, 1930, 216, half_w=54)
    draw_track_band_v(1142, 1930, 2864, half_w=54)
    # Clean corner junction pads so outer sprint loop joins without line overhang
    for jx, jy in [(216, 1088), (2864, 1088), (216, 1984), (2864, 1984)]:
        dd.rectangle([jx - 54, jy - 54, jx + 54, jy + 54], fill=rgba(track_bg, 245), outline=rgba(track_cyan, 200), width=4)
        dd.rectangle([jx - 22, jy - 22, jx + 22, jy + 22], outline=rgba(track_berry, 175), width=3)

    # Blue wrestling/sparring mat inside NE Boxing Studio
    dd.rounded_rectangle([2440, 480, 2848, 764], radius=12, fill=(52, 104, 152, 230), outline=(24, 30, 38, 245), width=4)
    dd.rounded_rectangle([2454, 494, 2834, 750], radius=8, outline=(112, 168, 212, 195), width=2)

    # Restrained overhead gym spotlights
    for lx, ly in [(1536, 520), (1536, 2552), (560, 1536), (2340, 1536)]:
        b.paint_light_pool(lx, ly, 160, 110, (192, 224, 242), peak_alpha=14)

    # ── 2) Graphite-Steel & Glass Studio Walls + 12 'gym_glass' Sliding Doors ─
    wp = ThemedHybridWallPainter(
        b, BUERO_KIT_DIR / "tex_steel_wall.png", theme="gym",
        cap_bright=0.72, face_bright=0.62,
    )
    WT = 40

    # Outer Torus perimeter walls with wide 384px open sprint-track wrap passages
    wp.add_segmented_h(0, W, 0, WT, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_h(0, W, H - WT, WT, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_v(0, WT, H - WT, WT, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_v(W - WT, WT, H - WT, WT, [(1344, 1728)], kind="solid", add_doors=False)

    # Room 1: NW Functional, Hamster-Wheel & VR Studio (128..1088, 128..960) — 3 gym_glass doors!
    wp.add_wall(128, 128, 960, 36, kind="solid")
    wp.add_wall(128, 164, 36, 796, kind="solid")
    wp.add_segmented_h(164, 1088, 924, 36, [(272, 464), (720, 912)], kind="glass", add_doors=True, door_style="gym_glass")
    wp.add_segmented_v(1052, 164, 924, 36, [(440, 648)], kind="solid", add_doors=True, door_style="gym_glass")

    # Room 2: NE Boxing & Parquet Studio (1984..2944, 128..960) — 3 gym_glass doors!
    wp.add_wall(1984, 128, 960, 36, kind="solid")
    wp.add_wall(2908, 164, 36, 796, kind="solid")
    wp.add_segmented_h(1984, 2908, 924, 36, [(2160, 2352), (2608, 2800)], kind="glass", add_doors=True, door_style="gym_glass")
    wp.add_segmented_v(1984, 164, 924, 36, [(440, 648)], kind="solid", add_doors=True, door_style="gym_glass")

    # Room 3: SW Cardio & Treadmill Hall (128..1088, 2112..2944) — 3 gym_glass doors!
    wp.add_wall(128, 2908, 960, 36, kind="solid")
    wp.add_wall(128, 2112, 36, 796, kind="solid")
    wp.add_segmented_h(164, 1088, 2112, 36, [(272, 464), (720, 912)], kind="glass", add_doors=True, door_style="gym_glass")
    wp.add_segmented_v(1052, 2148, 2908, 36, [(2424, 2632)], kind="solid", add_doors=True, door_style="gym_glass")

    # Room 4: SE Locker Room & Protein Shake Bar (1984..2944, 2112..2944) — 3 gym_glass doors!
    wp.add_wall(1984, 2908, 960, 36, kind="solid")
    wp.add_wall(2908, 2112, 36, 796, kind="solid")
    wp.add_segmented_h(1984, 2908, 2112, 36, [(2160, 2352), (2608, 2800)], kind="glass", add_doors=True, door_style="gym_glass")
    wp.add_segmented_v(1984, 2148, 2908, 36, [(2424, 2632)], kind="solid", add_doors=True, door_style="gym_glass")

    # ── 3) Extract All 20 Fresh Image-Generator Hybrid-A Gym Sprites ──────────
    cw_raw = Image.open(KIT_DIR / "ig_props_cardio_weights.png")
    kettle_monument = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((92, 32, 392, 372)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    bench_press = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((456, 68, 888, 372)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    dumbbell_rack = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((916, 108, 1280, 356)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    treadmill = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((116, 392, 364, 732)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    spin_bike = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((520, 416, 820, 732)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    hamster_wheel = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(cw_raw.crop((952, 384, 1248, 732)), 232, 20, 0)),
        thresh=232, sat=16,
    )

    sb_raw = Image.open(KIT_DIR / "ig_props_studio_bar.png")
    protein_bar = trim_rgba(extract_clean_rgba(sb_raw.crop((64, 104, 452, 364)), 232, 20, 0))
    # Punching bag has a small detached grey oval at bottom center (632..712, 316..352) -> strip cleanly!
    pb_crop = sb_raw.crop((560, 48, 784, 370)).convert("RGBA")
    pb_rgba = clear_enclosed_white_pockets(extract_clean_rgba(pb_crop, 202, 16, 0), thresh=202, sat=16)
    pb_arr = np.asarray(pb_rgba).copy()
    pb_arr[260:, 62:162, 3] = 0
    punching_bag = trim_rgba(Image.fromarray(pb_arr, mode="RGBA"))

    gym_mirror = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(sb_raw.crop((928, 64, 1102, 372)), 232, 20, 0)),
        thresh=234, sat=14, keep_boxes=((0.14, 0.04, 0.86, 0.86),),
    )
    weight_tree = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(sb_raw.crop((1102, 152, 1244, 372)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    vr_pod = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(sb_raw.crop((116, 392, 400, 724)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    gym_lockers = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(sb_raw.crop((512, 396, 828, 724)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    yoga_cluster = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(sb_raw.crop((912, 508, 1264, 692)), 232, 20, 0)),
        thresh=232, sat=16,
    )

    det_raw = Image.open(KIT_DIR / "ig_props_gym_details_dest.png")
    gym_vending = trim_rgba(extract_clean_rgba(det_raw.crop((116, 44, 368, 396)), 232, 20, 0))
    gym_water_cooler = trim_rgba(extract_clean_rgba(det_raw.crop((608, 44, 768, 396)), 232, 20, 0))
    gym_protein_shaker = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((1016, 44, 1196, 396)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.12, 0.04, 0.82, 0.56),),
    )
    gym_planter = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((84, 444, 416, 724)), 228, 22, 0)),
        thresh=226, sat=22, keep_boxes=((0.0, 0.50, 1.0, 1.0),),
    )
    towel_hamper = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((524, 492, 704, 724)), 232, 20, 0)),
        thresh=234, sat=14, keep_boxes=((0.14, 0.04, 0.86, 0.44),),
    )
    gym_trash_bin = trim_rgba(extract_clean_rgba(det_raw.crop((704, 548, 820, 724)), 232, 20, 0))
    poster_easel = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((984, 428, 1224, 724)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.06, 0.04, 0.82, 0.84),),
    )

    # Save runtime transparent Hybrid-A sprites for swaying plants & interactive destructibles
    gym_planter.save(RUNTIME_HYBRID_DIR / "gym_planter_slate.png", optimize=True)
    gym_water_cooler.save(RUNTIME_HYBRID_DIR / "gym_water_cooler.png", optimize=True)
    gym_protein_shaker.save(RUNTIME_HYBRID_DIR / "gym_protein_shaker.png", optimize=True)

    PROP_SCALE = 0.64  # 1:1 human scale vs playable characters (31x74 px = ~41 px/m)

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

    def place_swaying_plant(cx_p: int, cy_p: int, target_w: int = 112) -> None:
        nw = max(24, int(round(target_w * PROP_SCALE)))
        nh = max(16, int(round(gym_planter.height * (nw / max(1, gym_planter.width)))))
        resized = gym_planter.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx_p - nw // 2
        y0 = cy_p - nh // 2
        ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=(2, 4), soft_alpha=0.38, tight_alpha=0.44)
        b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
        box_y = int(y0 + nh * 0.54)
        box_h = max(14, int(nh * 0.44))
        b.low_prop_rects.append({"x": x0 + 4, "y": box_y, "w": max(14, nw - 8), "h": box_h, "kind": "planter"})
        b.swaying_plants.append({
            "x": x0, "y": y0, "w": nw, "h": nh,
            "tex": f"{RES_HYBRID_PREFIX}/gym_planter_slate.png",
            "anchor_y": 0.54,
            "phase": round(rng.uniform(0.0, math.tau), 3),
            "speed": round(rng.uniform(1.15, 1.55), 3),
            "amp": round(rng.uniform(2.2, 3.0), 2),
        })

    # ── 4) CENTRAL KETTLEBELL MONUMENT & EAST FREE-WEIGHTS ARENA ─────────────
    kx, ky = 980, 1536
    place_prop(kettle_monument, kx, ky, target_w=204, col_inset=(0.12, 0.24, 0.12, 0.08), kind="neon_kettlebell")
    b.add_animated_prop(kx - 76, ky - 76, 152, 152, "neon_kettlebell", color=(224, 78, 198), color2=(72, 214, 232), speed=1.7)
    b.paint_light_pool(kx, ky, 180, 180, (216, 74, 192), peak_alpha=24)

    # Central Hub Flanking Free-Weight Stations
    place_prop(dumbbell_rack, 1212, 1344, target_w=134, col_inset=(0.06, 0.22, 0.06, 0.08), kind="dumbbell_rack")
    place_prop(dumbbell_rack, 1348, 1344, target_w=134, col_inset=(0.06, 0.22, 0.06, 0.08), kind="dumbbell_rack", flip_x=True)
    place_prop(bench_press, 1208, 1728, target_w=156, col_inset=(0.08, 0.22, 0.08, 0.08), kind="bench_press")
    place_prop(bench_press, 1352, 1728, target_w=156, col_inset=(0.08, 0.22, 0.08, 0.08), kind="bench_press", flip_x=True)

    # East Steel Free-Weights Zone (1920..2752, 1216..1856) — 4-wide bench & dumbbell rows!
    for bx in (2036, 2224, 2412, 2600):
        place_prop(bench_press, bx, 1336, target_w=154, col_inset=(0.08, 0.22, 0.08, 0.08), kind="bench_press")
        place_prop(dumbbell_rack, bx, 1736, target_w=134, col_inset=(0.06, 0.22, 0.06, 0.08), kind="dumbbell_rack")
    place_prop(weight_tree, 2712, 1344, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree")
    place_prop(weight_tree, 2712, 1736, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree", flip_x=True)
    place_prop(gym_trash_bin, 1948, 1344, target_w=36, collision=False, kind="trash_bin")
    place_prop(gym_trash_bin, 1948, 1736, target_w=36, collision=False, kind="trash_bin")

    # ── 5) ROOM 1 · NW FUNCTIONAL, HAMSTER-WHEEL & VR STUDIO (164..1052, 164..924)
    place_prop(hamster_wheel, 288, 280, target_w=138, col_inset=(0.10, 0.28, 0.10, 0.06), kind="hamster_wheel")
    place_prop(hamster_wheel, 436, 280, target_w=138, col_inset=(0.10, 0.28, 0.10, 0.06), kind="hamster_wheel", flip_x=True)
    place_prop(poster_easel, 600, 264, target_w=82, col_inset=(0.12, 0.30, 0.12, 0.08), kind="poster_easel")
    place_prop(vr_pod, 768, 280, target_w=122, col_inset=(0.10, 0.24, 0.10, 0.10), kind="vr_pod")
    place_prop(vr_pod, 904, 280, target_w=122, col_inset=(0.10, 0.24, 0.10, 0.10), kind="vr_pod", flip_x=True)
    place_prop(gym_mirror, 996, 276, target_w=68, col_inset=(0.12, 0.34, 0.12, 0.06), kind="gym_mirror")
    place_prop(gym_mirror, 996, 376, target_w=68, col_inset=(0.12, 0.34, 0.12, 0.06), kind="gym_mirror")

    place_prop(weight_tree, 232, 524, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree")
    place_prop(yoga_cluster, 356, 688, target_w=154, collision=False, kind="yoga_mats")
    place_prop(yoga_cluster, 560, 688, target_w=154, collision=False, kind="yoga_mats", flip_x=True)
    place_prop(weight_tree, 720, 692, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree", flip_x=True)

    place_swaying_plant(220, 868, target_w=108)
    place_swaying_plant(592, 868, target_w=108)
    place_prop(towel_hamper, 968, 848, target_w=54, col_inset=(0.14, 0.34, 0.14, 0.06), kind="towel_hamper")
    place_prop(gym_trash_bin, 1016, 860, target_w=36, collision=False, kind="trash_bin")

    # ── 6) ROOM 2 · NE BOXING & PARQUET STUDIO (2020..2908, 164..924) ────────
    for px in (2164, 2312, 2460, 2608, 2756):
        place_prop(punching_bag, px, 268, target_w=104, col_inset=(0.16, 0.32, 0.16, 0.06), kind="punching_bag")
    place_prop(towel_hamper, 2072, 264, target_w=54, col_inset=(0.14, 0.34, 0.14, 0.06), kind="towel_hamper")
    place_prop(gym_trash_bin, 2072, 340, target_w=36, collision=False, kind="trash_bin")
    place_prop(gym_mirror, 2856, 268, target_w=68, col_inset=(0.12, 0.34, 0.12, 0.06), kind="gym_mirror", flip_x=True)
    place_prop(poster_easel, 2848, 412, target_w=82, col_inset=(0.12, 0.30, 0.12, 0.08), kind="poster_easel", flip_x=True)

    place_prop(yoga_cluster, 2184, 520, target_w=150, collision=False, kind="yoga_mats", flip_x=True)
    place_prop(yoga_cluster, 2184, 656, target_w=150, collision=False, kind="yoga_mats")
    place_prop(gym_mirror, 2076, 772, target_w=68, col_inset=(0.12, 0.34, 0.12, 0.06), kind="gym_mirror")
    place_prop(weight_tree, 2180, 800, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree")
    place_prop(weight_tree, 2300, 800, target_w=64, col_inset=(0.14, 0.30, 0.14, 0.06), kind="weight_tree", flip_x=True)
    place_swaying_plant(2484, 868, target_w=108)
    place_swaying_plant(2848, 868, target_w=108)

    # ── 7) ROOM 3 · SW CARDIO & TREADMILL HALL (164..1052, 2148..2908) ───────
    for cx_p in (268, 412, 556, 700, 844):
        tm = place_prop(treadmill, cx_p, 2292, target_w=100, col_inset=(0.10, 0.22, 0.10, 0.08), kind="treadmill")
        b.add_animated_prop(
            tm[0] + int(tm[2] * 0.30), tm[1] + int(tm[3] * 0.16),
            max(14, int(tm[2] * 0.40)), 6,
            "server_leds", color=(68, 224, 238), color2=(228, 76, 186), speed=1.8,
        )
        place_prop(spin_bike, cx_p, 2728, target_w=104, col_inset=(0.12, 0.26, 0.12, 0.08), kind="spin_bike")
    place_prop(hamster_wheel, 976, 2296, target_w=134, col_inset=(0.10, 0.28, 0.10, 0.06), kind="hamster_wheel", flip_x=True)
    place_prop(poster_easel, 976, 2684, target_w=82, col_inset=(0.12, 0.30, 0.12, 0.08), kind="poster_easel")
    place_swaying_plant(220, 2852, target_w=108)
    place_swaying_plant(592, 2852, target_w=108)
    place_prop(towel_hamper, 968, 2836, target_w=54, col_inset=(0.14, 0.34, 0.14, 0.06), kind="towel_hamper")
    place_prop(gym_trash_bin, 1016, 2848, target_w=36, collision=False, kind="trash_bin")

    # ── 8) ROOM 4 · SE LOCKER ROOM & PROTEIN SHAKE BAR (2020..2908, 2148..2908)
    place_prop(gym_vending, 2076, 2236, target_w=88, col_inset=(0.08, 0.28, 0.08, 0.06), kind="gym_vending")
    place_prop(gym_vending, 2156, 2236, target_w=88, col_inset=(0.08, 0.28, 0.08, 0.06), kind="gym_vending", flip_x=True)
    pb_box = place_prop(protein_bar, 2464, 2236, target_w=236, col_inset=(0.04, 0.24, 0.04, 0.08), kind="protein_bar")
    b.add_animated_prop(
        pb_box[0] + int(pb_box[2] * 0.08), pb_box[1] + int(pb_box[3] * 0.06),
        max(14, int(pb_box[2] * 0.16)), max(16, int(pb_box[3] * 0.40)),
        "protein_tank", color=(88, 226, 118), speed=2.0,
    )
    b.paint_light_pool(pb_box[0] + int(pb_box[2] * 0.16), pb_box[1] + 22, 108, 86, (72, 224, 114), peak_alpha=22)

    place_prop(gym_vending, 2700, 2236, target_w=88, col_inset=(0.08, 0.28, 0.08, 0.06), kind="gym_vending")
    place_prop(poster_easel, 2836, 2244, target_w=80, col_inset=(0.12, 0.30, 0.12, 0.08), kind="poster_easel", flip_x=True)
    place_prop(towel_hamper, 2844, 2520, target_w=54, col_inset=(0.14, 0.34, 0.14, 0.06), kind="towel_hamper")
    place_prop(gym_trash_bin, 2792, 2536, target_w=36, collision=False, kind="trash_bin")
    place_prop(towel_hamper, 2076, 2716, target_w=54, col_inset=(0.14, 0.34, 0.14, 0.06), kind="towel_hamper")

    for lx in (2136, 2300, 2464, 2628, 2792):
        place_prop(gym_lockers, lx, 2824, target_w=172, col_inset=(0.06, 0.22, 0.06, 0.08), kind="gym_lockers")

    # Corridor Swaying Gym Planters flanking the central studio entrances
    place_swaying_plant(1876, 868, target_w=108)
    place_swaying_plant(1876, 2196, target_w=108)
    place_swaying_plant(1164, 768, target_w=108)
    place_swaying_plant(1164, 2300, target_w=108)

    # ── 9) Interactive Destructible Specials (Wall-Backed & 1:1 Player Scale!) ─
    b.destructible_slots.append({"x": 1164, "y": 868, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/gym_water_cooler.png", "size": 54.0})
    b.destructible_slots.append({"x": 1916, "y": 984, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/gym_protein_shaker.png", "size": 58.0})
    b.destructible_slots.append({"x": 1164, "y": 2196, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/gym_protein_shaker.png", "size": 58.0})
    b.destructible_slots.append({"x": 2840, "y": 2412, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/gym_water_cooler.png", "size": 54.0})

    b.player_spawn = (1536, 1536)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 08_gym WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_08_gym_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 08_gym Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} plants={len(res.get('swaying_plants', []))} "
        f"| anims={len(res['animated_props'])} | flow_unreach={unreach_n} | validation={res['validation']}"
    )

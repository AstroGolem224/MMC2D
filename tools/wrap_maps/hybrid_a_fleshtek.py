"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 6 (06_fleshtek).

Powered by unified image-generator Hybrid-A sheets (`ig_*.png`) — ZERO legacy assets:
- 5 distinct walled clinical biolab rooms + seamless Torus cleanroom corridors:
  1. Central Glass Observation & Stasis Chamber ("Auge im Tank", 4 lab_glass doors)
  2. NW Surgery & Centrifuge Wing (4 lab_glass doors)
  3. NE Cryo Stasis & Specimen Vault (4 lab_glass doors)
  4. SW Bio-Analysis & Outbreak Lab (4 lab_glass doors)
  5. SE Contamination Monitoring & DNA Server Wing (4 lab_glass doors)
- 20 proximity-triggered 'lab_glass' sliding doors
- 17 Klaus-calibrated (34x72 px) clinical & early-outbreak biolab props with 2-layer grounded AO
- Live animations: central floating eyeball_vat, pulsing bio_vein outbreaks (corruption-reactive!),
  cryo_tank_hybrid, server_rack_leds_hybrid, cooling_tank, and fluorescent_hum
"""

from __future__ import annotations

import random
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw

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
from render_lib import ASSETS_DIR, WrapMapBuilder, rgba

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "06_fleshtek"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_06_fleshtek"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_06_fleshtek"


def draw_cleanroom_drain(decal_img: Image.Image, gx: int, gy: int) -> None:
    """Draws a crisp hand-inked stainless cleanroom floor drain grate."""
    d = ImageDraw.Draw(decal_img)
    ink = (22, 26, 33, 255)
    d.rectangle([gx - 36, gy - 26, gx + 36, gy + 26], fill=(92, 106, 114, 240), outline=ink, width=2)
    d.rectangle([gx - 31, gy - 21, gx + 31, gy + 21], fill=(54, 64, 70, 240), outline=(168, 184, 192, 200), width=1)
    for sy in range(gy - 15, gy + 18, 8):
        d.line([(gx - 26, sy), (gx + 26, sy)], fill=(22, 28, 32, 245), width=3)


def build_06_fleshtek_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("06_fleshtek", "FleshTek Labor", "torus", W, H, seed=606, readability_darken=0.84)
    b.texture_filter = "linear"
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless Image-Generator Cleanroom Floor + Tinted Lab Wing Pads ────
    b.floor_img = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_lab_floor.png", seed=606, tile_px=64,
        sat_factor=0.88, bright_factor=0.82, rgb_mul=(0.94, 0.99, 1.01),
    )

    # Central Observation Chamber: cooler slate-teal anti-static lab tile pad
    center_floor = build_shuffled_floor(
        704, 704, KIT_DIR / "ig_tile_lab_floor.png", seed=610, tile_px=64,
        sat_factor=0.95, bright_factor=0.72, rgb_mul=(0.86, 0.98, 1.02),
    )
    b.floor_img.paste(center_floor, (1184, 1184))

    # Subtle per-wing floor tone differentiation (sterile steel-blue vs. slightly tainted south labs)
    wing_specs = [
        (128, 128, 1024, 1024, 611, 0.78, (0.93, 0.98, 1.02)),   # NW Surgery
        (1920, 128, 1024, 1024, 612, 0.75, (0.88, 0.99, 1.04)),  # NE Cryo Vault
        (128, 1920, 1024, 1024, 613, 0.76, (0.96, 0.95, 0.93)),  # SW Outbreak Lab
        (1920, 1920, 1024, 1024, 614, 0.75, (0.94, 0.95, 0.98)), # SE Contamination Wing
    ]
    for wx, wy, ww, wh, wseed, wbr, wrgb in wing_specs:
        wf = build_shuffled_floor(ww, wh, KIT_DIR / "ig_tile_lab_floor.png", seed=wseed, tile_px=64, bright_factor=wbr, rgb_mul=wrgb)
        b.floor_img.paste(wf, (wx, wy))

    # Crisp cleanroom floor guidance bands & recessed stainless drains (split cleanly outside central chamber)
    dd = ImageDraw.Draw(b.decal_img)
    cyan_seam = (62, 192, 208)
    for gx in (1356, 1716):
        for y0_r, y1_r in ((0, 1184), (1888, H)):
            dd.rectangle([gx - 5, y0_r, gx + 5, y1_r], fill=(64, 78, 86, 170))
            dd.line([(gx, y0_r), (gx, y1_r)], fill=rgba(cyan_seam, 185), width=3)
    for gy in (1356, 1716):
        for x0_r, x1_r in ((0, 1184), (1888, W)):
            dd.rectangle([x0_r, gy - 5, x1_r, gy + 5], fill=(64, 78, 86, 170))
            dd.line([(x0_r, gy), (x1_r, gy)], fill=rgba(cyan_seam, 185), width=3)

    for gx, gy in [
        (1100, 1100), (1972, 1100), (1100, 1972), (1972, 1972),
        (1536, 980), (1536, 2092), (980, 1536), (2092, 1536),
    ]:
        draw_cleanroom_drain(b.decal_img, gx, gy)

    # Central Eyeball Stasis Containment Hazard Ring
    cx, cy = 1536, 1536
    b.paint_hazard_stripes(cx - 156, cy - 156, 312, 18)
    b.paint_hazard_stripes(cx - 156, cy + 138, 312, 18)
    b.paint_hazard_stripes(cx - 156, cy - 138, 18, 276)
    b.paint_hazard_stripes(cx + 138, cy - 138, 18, 276)

    # Organic branching bio-breach spots on corridor & outbreak lab floors (reactive to corruption!)
    for bx, by, br in [
        (1040, 1310, 96), (2032, 1310, 102), (2032, 1768, 98),
        (468, 2680, 96), (2648, 2500, 96), (1710, 1356, 76),
    ]:
        b.draw_organic_breach(bx, by, br, vein_col=(124, 34, 42), slime_col=(72, 134, 46))
        b.add_animated_prop(bx - br // 2, by - br // 2, br, br, "bio_vein", color=(184, 46, 56), color2=(104, 212, 58), speed=1.7)

    # Restrained overhead clinical lighting pools
    for lx, ly in [(1536, 480), (1536, 2592), (480, 1536), (2592, 1536)]:
        b.paint_light_pool(lx, ly, 165, 115, (182, 232, 240), peak_alpha=15)
        b.add_animated_prop(lx - 48, ly - 8, 96, 16, "fluorescent_hum", color=(146, 238, 246), speed=1.4)
    b.paint_light_pool(cx, cy, 240, 240, (72, 224, 218), peak_alpha=24)

    # ── 2) Sterile Cleanroom & Observation-Glass Walls + 20 'lab_glass' Doors ─
    wp = ThemedHybridWallPainter(
        b, BUERO_KIT_DIR / "tex_steel_wall.png", theme="fleshtek",
        cap_bright=1.18, face_bright=1.06,
    )
    WT = 44

    # Room 1: Central Observation-Glass Containment Chamber (1184..1888, 1184..1888) — 4 lab_glass doors!
    wp.add_segmented_h(1184, 1888, 1184, WT, [(1408, 1664)], kind="glass", add_doors=True, door_style="lab_glass")
    wp.add_segmented_h(1184, 1888, 1844, WT, [(1408, 1664)], kind="glass", add_doors=True, door_style="lab_glass")
    wp.add_segmented_v(1184, 1228, 1844, WT, [(1408, 1664)], kind="solid", add_doors=True, door_style="lab_glass")
    wp.add_segmented_v(1844, 1228, 1844, WT, [(1408, 1664)], kind="solid", add_doors=True, door_style="lab_glass")

    # Rooms 2-5: 4 Distinct Research Lab Wings — 16 lab_glass doors!
    for key, (qx, qy) in [("nw", (128, 128)), ("ne", (1920, 128)), ("sw", (128, 1920)), ("se", (1920, 1920))]:
        qw, qh = 1024, 1024
        n_kind = "glass" if key in ("sw", "se") else "solid"
        s_kind = "glass" if key in ("nw", "ne") else "solid"
        wp.add_segmented_h(qx, qx + qw, qy, WT, [(qx + 384, qx + 640)], kind=n_kind, add_doors=True, door_style="lab_glass")
        wp.add_segmented_h(qx, qx + qw, qy + qh - WT, WT, [(qx + 384, qx + 640)], kind=s_kind, add_doors=True, door_style="lab_glass")
        wp.add_segmented_v(qx, qy + WT, qy + qh - WT, WT, [(qy + 384, qy + 640)], kind="solid", add_doors=True, door_style="lab_glass")
        wp.add_segmented_v(qx + qw - WT, qy + WT, qy + qh - WT, WT, [(qy + 384, qy + 640)], kind="solid", add_doors=True, door_style="lab_glass")

    # Outer Torus wrap-seam framing walls (aligned seamlessly across N<->S and E<->W seams!)
    for s0, s1 in [(256, 1280), (1792, 2816)]:
        wp.add_wall(s0, 0, s1 - s0, 32, kind="solid", face_height=14)
        wp.add_wall(s0, H - 32, s1 - s0, 32, kind="solid", face_height=14)
        wp.add_wall(0, s0, 32, s1 - s0, kind="solid", face_height=14)
        wp.add_wall(W - 32, s0, 32, s1 - s0, kind="solid", face_height=14)

    # ── 3) Extract All 17 Fresh Image-Generator Hybrid-A FleshTek Sprites ─────
    core_raw = Image.open(KIT_DIR / "ig_props_med_core.png")
    eyeball_vat_spr = trim_rgba(extract_clean_rgba(core_raw.crop((144, 32, 528, 368)), 232, 20, 0))
    surgery_tbl = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(core_raw.crop((816, 24, 1200, 364)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.0, 0.44, 1.0, 0.72),),
    )
    cryo_chamber = trim_rgba(extract_clean_rgba(core_raw.crop((212, 384, 460, 748)), 232, 20, 0))
    centrifuge = trim_rgba(extract_clean_rgba(core_raw.crop((864, 412, 1152, 728)), 232, 20, 0))

    stat_raw = Image.open(KIT_DIR / "ig_props_lab_stations.png")
    microscope_desk = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(stat_raw.crop((76, 52, 456, 380)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.0, 0.0, 1.0, 0.56),),
    )
    instrument_cart = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(stat_raw.crop((548, 112, 796, 376)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    lab_server = trim_rgba(extract_clean_rgba(stat_raw.crop((992, 36, 1180, 384)), 232, 20, 0))
    robot_arm = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(stat_raw.crop((144, 400, 392, 736)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    specimen_fridge = trim_rgba(extract_clean_rgba(stat_raw.crop((572, 388, 772, 736)), 232, 20, 0))
    slime_whiteboard = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(stat_raw.crop((924, 416, 1248, 736)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.0, 0.0, 1.0, 0.66),),
    )

    flesh_raw = Image.open(KIT_DIR / "ig_props_flesh_dest.png")
    flesh_pod = trim_rgba(extract_clean_rgba(flesh_raw.crop((84, 36, 372, 380)), 232, 20, 0))
    flesh_server = trim_rgba(extract_clean_rgba(flesh_raw.crop((536, 28, 804, 372)), 232, 20, 0))
    eyeball_jar = trim_rgba(extract_clean_rgba(flesh_raw.crop((1024, 40, 1212, 364)), 232, 20, 0))
    biohazard_bin = trim_rgba(extract_clean_rgba(flesh_raw.crop((100, 448, 264, 708)), 232, 20, 0))
    caution_cone = trim_rgba(extract_clean_rgba(flesh_raw.crop((262, 576, 364, 720)), 232, 20, 0))
    bio_fluid_tank = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(flesh_raw.crop((592, 380, 752, 740)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.0, 0.0, 1.0, 0.60),),
    )
    dna_kiosk = trim_rgba(extract_clean_rgba(flesh_raw.crop((1016, 380, 1208, 740)), 232, 20, 0))

    # Save runtime transparent Hybrid-A sprites for interactive destructibles
    bio_fluid_tank.save(RUNTIME_HYBRID_DIR / "lab_bio_tank.png", optimize=True)
    dna_kiosk.save(RUNTIME_HYBRID_DIR / "lab_dna_kiosk.png", optimize=True)

    PROP_SCALE = 0.66  # 1:1 human scale vs playable characters (31x74 px = ~41 px/m)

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

    def place_cryo(cx_p: int, cy_p: int, target_w: int = 76) -> tuple[int, int, int, int]:
        box = place_prop(cryo_chamber, cx_p, cy_p, target_w=target_w, col_inset=(0.12, 0.34, 0.12, 0.06), kind="cryo_chamber")
        b.add_animated_prop(
            box[0] + int(box[2] * 0.22), box[1] + int(box[3] * 0.32),
            max(12, int(box[2] * 0.56)), max(14, int(box[3] * 0.46)),
            "cryo_tank_hybrid", color=(72, 224, 236), speed=1.05,
        )
        return box

    def place_eyeball_jar(cx_p: int, cy_p: int, color: tuple[int, int, int] = (78, 228, 224), speed: float = 1.25) -> tuple[int, int, int, int]:
        ej = place_prop(eyeball_jar, cx_p, cy_p, target_w=64, col_inset=(0.14, 0.34, 0.14, 0.06), kind="eyeball_jar")
        b.add_animated_prop(
            ej[0] + int(ej[2] * 0.18), ej[1] + int(ej[3] * 0.24),
            max(10, int(ej[2] * 0.64)), max(14, int(ej[3] * 0.48)),
            "cooling_tank", color=color, speed=speed,
        )
        return ej

    def place_microscope(cx_p: int, cy_p: int, flip_x: bool = False, c1: tuple[int, int, int] = (72, 232, 238), c2: tuple[int, int, int] = (82, 236, 146), speed: float = 1.45) -> tuple[int, int, int, int]:
        md = place_prop(microscope_desk, cx_p, cy_p, target_w=166, col_inset=(0.06, 0.20, 0.06, 0.10), kind="microscope_desk", flip_x=flip_x)
        u_led = 0.16 if flip_x else 0.68
        b.add_animated_prop(
            md[0] + int(md[2] * u_led), md[1] + int(md[3] * 0.28),
            max(10, int(md[2] * 0.16)), max(8, int(md[3] * 0.14)),
            "server_leds", color=c1, color2=c2, speed=speed,
        )
        return md

    def place_server(cx_p: int, cy_p: int, infected: bool = False, flip_x: bool = False) -> tuple[int, int, int, int]:
        spr = flesh_server if infected else lab_server
        tw = 82 if infected else 64
        box = place_prop(spr, cx_p, cy_p, target_w=tw, col_inset=(0.12, 0.30, 0.12, 0.06), kind="lab_server", flip_x=flip_x)
        col1 = (232, 68, 72) if infected else (64, 224, 236)
        col2 = (112, 232, 68) if infected else (244, 174, 58)
        b.add_animated_prop(
            box[0] + int(box[2] * 0.34), box[1] + int(box[3] * 0.26),
            max(10, int(box[2] * 0.36)), max(14, int(box[3] * 0.42)),
            "server_rack_leds_hybrid", color=col1, color2=col2, speed=1.3 if infected else 1.1,
        )
        return box

    # ── 4) ROOM 1 · CENTRAL OBSERVATION CHAMBER ("AUGE IM TANK") ─────────────
    vat_box = place_prop(eyeball_vat_spr, cx, cy, target_w=246, col_inset=(0.10, 0.14, 0.10, 0.10), kind="eyeball_vat")
    # Animate live drifting eyeball & rising stasis bubbles cleanly over the top dome!
    b.add_animated_prop(
        vat_box[0] + int(vat_box[2] * 0.26), vat_box[1] + int(vat_box[3] * 0.18),
        int(vat_box[2] * 0.48), int(vat_box[3] * 0.42),
        "eyeball_vat", color=(76, 238, 224), color2=(198, 52, 58), speed=1.35,
    )

    place_prop(instrument_cart, 1316, 1304, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart")
    place_eyeball_jar(1756, 1304, speed=1.2)
    place_eyeball_jar(1316, 1756, speed=1.32)
    place_prop(instrument_cart, 1756, 1756, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart", flip_x=True)
    place_prop(biohazard_bin, 1296, 1372, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")
    place_prop(biohazard_bin, 1776, 1692, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")
    place_prop(caution_cone, 1384, 1312, target_w=34, collision=False, kind="caution_cone")
    place_prop(caution_cone, 1688, 1756, target_w=34, collision=False, kind="caution_cone")

    # ── 5) ROOM 2 · NW SURGERY & CENTRIFUGE WING (interior 172..1108) ────────
    place_prop(specimen_fridge, 232, 232, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge")
    place_prop(specimen_fridge, 304, 232, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge", flip_x=True)
    place_prop(surgery_tbl, 384, 380, target_w=172, col_inset=(0.08, 0.28, 0.08, 0.08), kind="surgery_table")
    place_prop(instrument_cart, 252, 412, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart")
    place_prop(surgery_tbl, 856, 392, target_w=172, col_inset=(0.08, 0.28, 0.08, 0.08), kind="surgery_table", flip_x=True)
    place_prop(instrument_cart, 988, 412, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart", flip_x=True)
    place_prop(centrifuge, 836, 240, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge")
    place_prop(centrifuge, 932, 240, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge", flip_x=True)
    place_prop(biohazard_bin, 1036, 240, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")

    place_server(228, 988, infected=False)
    place_server(296, 988, infected=False, flip_x=True)
    place_cryo(384, 988, target_w=76)
    place_cryo(460, 988, target_w=76)
    place_prop(robot_arm, 268, 824, target_w=92, col_inset=(0.14, 0.34, 0.14, 0.08), kind="robot_arm")
    place_microscope(848, 964, flip_x=False, speed=1.4)
    place_microscope(848, 824, flip_x=True, speed=1.55)
    place_prop(biohazard_bin, 1028, 824, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")
    place_prop(caution_cone, 1032, 988, target_w=34, collision=False, kind="caution_cone")

    # ── 6) ROOM 3 · NE CRYO STASIS & SPECIMEN VAULT (1964..2900, 172..1108) ──
    for cx_c in (2036, 2116, 2196, 2276):
        place_cryo(cx_c, 244, target_w=78)
    place_prop(centrifuge, 2628, 244, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge")
    place_prop(centrifuge, 2724, 244, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge", flip_x=True)
    place_eyeball_jar(2824, 248, speed=1.2)
    place_eyeball_jar(2824, 384, speed=1.32)

    place_microscope(2180, 424, flip_x=False, speed=1.45)
    place_prop(robot_arm, 2784, 560, target_w=92, col_inset=(0.14, 0.34, 0.14, 0.08), kind="robot_arm")
    place_prop(robot_arm, 2064, 792, target_w=92, col_inset=(0.14, 0.34, 0.14, 0.08), kind="robot_arm", flip_x=True)

    place_prop(specimen_fridge, 2028, 988, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge")
    place_prop(specimen_fridge, 2100, 988, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge", flip_x=True)
    place_prop(surgery_tbl, 2256, 956, target_w=172, col_inset=(0.08, 0.28, 0.08, 0.08), kind="surgery_table", flip_x=True)
    place_prop(instrument_cart, 2380, 972, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart")
    place_server(2656, 988, infected=False, flip_x=True)
    place_server(2728, 988, infected=False)
    place_eyeball_jar(2824, 988, speed=1.38)
    place_prop(biohazard_bin, 2824, 836, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")

    # ── 7) ROOM 4 · SW BIO-ANALYSIS & OUTBREAK LAB (172..1108, 1964..2900) ───
    place_prop(slime_whiteboard, 296, 2048, target_w=134, col_inset=(0.08, 0.28, 0.08, 0.08), kind="slime_whiteboard")
    place_prop(slime_whiteboard, 424, 2048, target_w=134, col_inset=(0.08, 0.28, 0.08, 0.08), kind="slime_whiteboard", flip_x=True)
    place_server(832, 2056, infected=True)
    place_server(916, 2056, infected=True, flip_x=True)
    place_prop(biohazard_bin, 1024, 2056, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")

    place_microscope(344, 2248, flip_x=True, c1=(112, 236, 78), c2=(236, 76, 64), speed=1.6)
    place_prop(specimen_fridge, 224, 2248, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge")
    place_prop(centrifuge, 888, 2248, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge")
    place_prop(centrifuge, 984, 2248, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge", flip_x=True)

    place_prop(flesh_pod, 276, 2684, target_w=112, col_inset=(0.12, 0.26, 0.12, 0.08), kind="flesh_pod")
    place_prop(flesh_pod, 392, 2784, target_w=112, col_inset=(0.12, 0.26, 0.12, 0.08), kind="flesh_pod", flip_x=True)
    place_microscope(836, 2656, flip_x=False, c1=(112, 236, 78), c2=(236, 76, 64), speed=1.5)
    place_prop(instrument_cart, 836, 2816, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="instrument_cart", flip_x=True)
    place_prop(robot_arm, 984, 2804, target_w=92, col_inset=(0.14, 0.34, 0.14, 0.08), kind="robot_arm", flip_x=True)
    place_prop(biohazard_bin, 236, 2820, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")
    place_prop(caution_cone, 992, 2656, target_w=34, collision=False, kind="caution_cone")

    # ── 8) ROOM 5 · SE CONTAMINATION & DNA SERVER WING (1964..2900, 1964..2900)
    for idx_s, sx in enumerate((2036, 2120, 2204, 2288)):
        place_server(sx, 2056, infected=True, flip_x=(idx_s % 2 == 1))
    place_microscope(2680, 2064, flip_x=False, c1=(72, 232, 238), c2=(238, 86, 68), speed=1.5)
    place_prop(specimen_fridge, 2824, 2060, target_w=72, col_inset=(0.10, 0.32, 0.10, 0.06), kind="specimen_fridge")

    place_prop(slime_whiteboard, 2756, 2248, target_w=132, col_inset=(0.08, 0.28, 0.08, 0.08), kind="slime_whiteboard", flip_x=True)
    place_prop(centrifuge, 2088, 2248, target_w=92, col_inset=(0.10, 0.24, 0.10, 0.08), kind="centrifuge")
    place_microscope(2248, 2248, flip_x=True, c1=(72, 232, 238), c2=(238, 86, 68), speed=1.6)

    place_cryo(2044, 2796, target_w=78)
    place_cryo(2128, 2796, target_w=78)
    place_eyeball_jar(2224, 2800, color=(94, 232, 168), speed=1.25)
    place_eyeball_jar(2308, 2800, color=(94, 232, 168), speed=1.38)
    place_prop(flesh_pod, 2784, 2792, target_w=112, col_inset=(0.12, 0.26, 0.12, 0.08), kind="flesh_pod", flip_x=True)
    place_prop(flesh_pod, 2664, 2704, target_w=112, col_inset=(0.12, 0.26, 0.12, 0.08), kind="flesh_pod")
    place_prop(biohazard_bin, 2608, 2816, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")
    place_prop(biohazard_bin, 2044, 2652, target_w=54, col_inset=(0.12, 0.30, 0.12, 0.06), kind="biohazard_bin")

    # ── 9) Interactive Destructible Specials (Wall-Backed & 1:1 Player Scale!) ─
    b.destructible_slots.append({"x": 1280, "y": 1112, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/lab_bio_tank.png", "size": 56.0})
    b.destructible_slots.append({"x": 1792, "y": 1962, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/lab_dna_kiosk.png", "size": 62.0})
    b.destructible_slots.append({"x": 1792, "y": 1112, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/lab_dna_kiosk.png", "size": 62.0})
    b.destructible_slots.append({"x": 1280, "y": 1962, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/lab_bio_tank.png", "size": 56.0})

    b.player_spawn = (1536, 980)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 06_fleshtek WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_06_fleshtek_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 06_fleshtek Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} anims={len(res['animated_props'])} "
        f"| flow_unreach={unreach_n} | validation={res['validation']}"
    )

"""Hybrid-A 'Aus einem Guss' 3072x1152 Tube Wrap-Around Map Builder for Biom 2 (02_server).

Powered by unified image-generator Hybrid-A sheets (`ig_*.png`) — ZERO legacy assets:
- 5 distinct walled datacenter rooms + seamless X-Wrap high-voltage power substation:
  1. West Cold-Aisle Blade-Rack Vault (4 airlocks)
  2. Central Core-Switch Chamber ("Der Kern", 4 airlocks)
  3. North Cryo Liquid-Cooling Room (2 side airlocks + Core north airlock)
  4. South NOC Admin & Night-Shift Control Room (2 side airlocks + Core south airlock)
  5. East Firewall Security, Tape Archive & Locker Vault (4 airlocks)
- 16 proximity-triggered self-opening steel airlocks (`style="airlock"`)
- 20 unified Klaus-calibrated (34x72 px) datacenter props with 2-layer grounded AO
- Recessed fiber-optic conduits, stainless cryo coolant pipes, taped floor cables, and
  pixel-calibrated CRT/LED/cryo/fan/tape/steam animations
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from typing import Any, Sequence

from PIL import Image, ImageDraw

from hybrid_a_buero import (
    KIT_DIR as BUERO_KIT_DIR,
    HybridWallPainter,
    build_shuffled_floor,
    draw_floor_vent_grate,
    draw_taped_cable_run,
    extract_clean_rgba,
    make_contact_ao_shadow,
    trim_rgba,
)
from hybrid_wall_themed import check_wrap_flow_field, clear_enclosed_white_pockets
from render_lib import ASSETS_DIR, WrapMapBuilder

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "02_server"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_02_server"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_02_server"

INK = (20, 24, 32, 255)


# ──────────────────────────────────────────────────────────────────────────────
# HAND-INKED DATACENTER FLOOR ARCHITECTURE (CONDUITS, PIPES, HAZARD TRIM)
# ──────────────────────────────────────────────────────────────────────────────

def draw_zone_border(
    decal_img: Image.Image,
    x: int,
    y: int,
    w: int,
    h: int,
    accent: tuple[int, int, int, int] = (76, 178, 198, 170),
) -> None:
    """Draws a crisp brushed-steel floor transition trim around a functional zone pad."""
    d = ImageDraw.Draw(decal_img)
    d.rectangle([x, y, x + w - 1, y + h - 1], outline=INK, width=3)
    d.rectangle([x + 3, y + 3, x + w - 4, y + h - 4], outline=(104, 118, 130, 185), width=1)
    d.rectangle([x + 5, y + 5, x + w - 6, y + h - 6], outline=accent, width=1)


def draw_hazard_stripe_h(
    decal_img: Image.Image,
    x0: int,
    x1: int,
    y: int,
    h: int = 8,
    alpha: int = 210,
) -> None:
    """Draws a crisp hand-inked industrial yellow-black hazard floor stripe (horizontal)."""
    d = ImageDraw.Draw(decal_img)
    d.rectangle([x0, y, x1 - 1, y + h - 1], fill=(28, 32, 38, alpha), outline=INK, width=1)
    step = 18
    for sx in range(x0 + 2, x1 - 4, step):
        poly = [
            (sx, y + h - 2),
            (min(x1 - 2, sx + 8), y + h - 2),
            (min(x1 - 2, sx + 12), y + 1),
            (min(x1 - 2, sx + 4), y + 1),
        ]
        d.polygon(poly, fill=(214, 172, 46, alpha))


def draw_recessed_fiber_conduit(
    b: WrapMapBuilder,
    x0: int,
    y0: int,
    x1: int,
    y1: int,
    color: tuple[int, int, int] = (54, 218, 236),
    speed: float = 1.25,
) -> None:
    """Bakes a recessed steel+glass optical conduit channel and registers fiber_channel_hybrid."""
    d = ImageDraw.Draw(b.decal_img)
    horiz = abs(x1 - x0) >= abs(y1 - y0)
    if horiz:
        xa, xb = min(x0, x1), max(x0, x1)
        cy = (y0 + y1) // 2
        d.rectangle([xa, cy - 8, xb, cy + 8], fill=(32, 38, 46, 238), outline=INK, width=2)
        d.line([(xa + 1, cy - 6), (xb - 1, cy - 6)], fill=(108, 122, 134, 175), width=1)
        d.rectangle([xa + 2, cy - 4, xb - 2, cy + 4], fill=(14, 24, 32, 245))
        d.rectangle([xa + 2, cy - 2, xb - 2, cy + 2], fill=(color[0] // 3, color[1] // 3, color[2] // 3, 210))
        for gx in range(xa + 32, xb - 16, 64):
            d.rectangle([gx - 1, cy - 7, gx + 1, cy + 7], fill=(64, 74, 84, 230))
        b.add_animated_prop(
            xa + 2, cy - 2, max(12, xb - xa - 4), 4,
            "fiber_channel_hybrid", color=color, speed=speed, extra={"axis": "h"},
        )
    else:
        ya, yb = min(y0, y1), max(y0, y1)
        cx = (x0 + x1) // 2
        d.rectangle([cx - 8, ya, cx + 8, yb], fill=(32, 38, 46, 238), outline=INK, width=2)
        d.line([(cx - 6, ya + 1), (cx - 6, yb - 1)], fill=(108, 122, 134, 175), width=1)
        d.rectangle([cx - 4, ya + 2, cx + 4, yb - 2], fill=(14, 24, 32, 245))
        d.rectangle([cx - 2, ya + 2, cx + 2, yb - 2], fill=(color[0] // 3, color[1] // 3, color[2] // 3, 210))
        for gy in range(ya + 32, yb - 16, 64):
            d.rectangle([cx - 7, gy - 1, cx + 7, gy + 1], fill=(64, 74, 84, 230))
        b.add_animated_prop(
            cx - 2, ya + 2, 4, max(12, yb - ya - 4),
            "fiber_channel_hybrid", color=color, speed=speed, extra={"axis": "v"},
        )


def draw_coolant_pipe_run(
    decal_img: Image.Image,
    x: int,
    y0: int,
    y1: int,
    twin: bool = True,
) -> None:
    """Draws hand-inked brushed-steel cryo coolant floor pipes running from Cryo Vats into Core."""
    d = ImageDraw.Draw(decal_img)
    offsets = (-6, 6) if twin else (0,)
    for off in offsets:
        px = x + off
        d.rectangle([px - 3, y0 + 2, px + 5, y1 + 2], fill=(10, 12, 20, 95))
        d.rectangle([px - 4, y0, px + 4, y1], fill=(78, 92, 104, 245), outline=INK, width=1)
        d.line([(px - 2, y0 + 1), (px - 2, y1 - 1)], fill=(154, 178, 194, 235), width=1)
        d.line([(px, y0 + 2), (px, y1 - 2)], fill=(92, 196, 218, 130), width=1)
        for fy in range(y0 + 18, y1 - 12, 38):
            d.rectangle([px - 6, fy - 2, px + 6, fy + 2], fill=(54, 62, 72, 250), outline=INK, width=1)


def draw_core_octagon_floor_inlay(decal_img: Image.Image, cx: int, cy: int, r: int = 128) -> None:
    """Paints an armored octagonal brushed-steel + cyan-lit floor platform beneath the Core Pillar."""
    d = ImageDraw.Draw(decal_img)
    pts_outer: list[tuple[int, int]] = []
    pts_inner: list[tuple[int, int]] = []
    for k in range(8):
        ang = math.pi / 8.0 + k * (math.pi / 4.0)
        pts_outer.append((int(round(cx + math.cos(ang) * r)), int(round(cy + math.sin(ang) * r))))
        pts_inner.append((int(round(cx + math.cos(ang) * (r - 12))), int(round(cy + math.sin(ang) * (r - 12)))))
    d.polygon(pts_outer, fill=(44, 52, 62, 225), outline=INK)
    d.line(pts_outer + [pts_outer[0]], fill=INK, width=3)
    d.polygon(pts_inner, fill=(32, 40, 48, 220), outline=(72, 196, 218, 170))
    d.line(pts_inner + [pts_inner[0]], fill=(78, 206, 226, 150), width=2)
    for ox, oy in pts_inner:
        bx = int(cx + (ox - cx) * 0.90)
        by = int(cy + (oy - cy) * 0.90)
        d.ellipse([bx - 3, by - 3, bx + 3, by + 3], fill=(96, 110, 124, 240), outline=INK)


def draw_server_floor_scuffs(decal_img: Image.Image, rng: random.Random) -> None:
    """Adds subtle datacenter boot tracks, caster wheel scuffs, and oil smudges."""
    d = ImageDraw.Draw(decal_img)
    tracks = [
        [(310, 562), (348, 578), (386, 562), (424, 578)],
        [(1088, 560), (1126, 576), (1164, 562), (1202, 576)],
        [(1878, 564), (1916, 580), (1954, 564), (1992, 580)],
        [(1522, 224), (1540, 260), (1522, 296)],
        [(1522, 846), (1540, 882), (1522, 918)],
    ]
    for track in tracks:
        horiz = abs(track[1][0] - track[0][0]) > abs(track[1][1] - track[0][1])
        for fx, fy in track:
            if horiz:
                d.ellipse([fx - 9, fy - 4, fx + 3, fy + 4], fill=(18, 22, 28, 36))
                d.ellipse([fx + 5, fy - 3, fx + 11, fy + 3], fill=(18, 22, 28, 30))
            else:
                d.ellipse([fx - 4, fy - 9, fx + 4, fy + 3], fill=(18, 22, 28, 36))
                d.ellipse([fx - 3, fy + 5, fx + 3, fy + 11], fill=(18, 22, 28, 30))

    for sx, sy in [
        (196, 332), (892, 446), (1380, 912), (2390, 464), (2790, 740),
        (610, 624), (1680, 252), (2210, 918),
    ]:
        r = rng.randint(9, 16)
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=(14, 18, 24, 34))


# ──────────────────────────────────────────────────────────────────────────────
# MAIN BUILDER — BIOM 2 (02_server) HYBRID A (5 WALLED ROOMS + 16 AIRLOCKS)
# ──────────────────────────────────────────────────────────────────────────────

def build_02_server_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 1152
    b = WrapMapBuilder("02_server", "Server-Katakomben", "tube", W, H, seed=202, readability_darken=0.88)
    b.texture_filter = "linear"
    rng = random.Random(202)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless 3072x1152 Image-Generator Raised Floor + Zone Pads ────────
    b.floor_img = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_raised_floor.png", seed=202, tile_px=64,
        sat_factor=0.92, bright_factor=0.94,
    )

    # Room 1: West Cold-Aisle Steel Grate Strip (x=512..992, y=480..672)
    b.floor_img.paste(
        build_shuffled_floor(480, 192, KIT_DIR / "tile_server_grate.png", seed=211, tile_px=64, bright_factor=0.96),
        (512, 480),
    )
    draw_zone_border(b.decal_img, 512, 480, 480, 192, accent=(74, 206, 226, 150))

    # Room 3: North Cryo Liquid-Cooling Room Grate Floor (x=1280..1792, y=80..336)
    b.floor_img.paste(
        build_shuffled_floor(512, 256, KIT_DIR / "tile_server_grate.png", seed=212, tile_px=64, rgb_mul=(0.93, 1.02, 1.07)),
        (1280, 80),
    )
    draw_zone_border(b.decal_img, 1280, 80, 512, 256, accent=(68, 218, 238, 175))

    # Room 2: Central Core-Switch Chamber ("Der Kern") Control-Plate Floor (x=1280..1792, y=384..768)
    b.floor_img.paste(
        build_shuffled_floor(512, 384, KIT_DIR / "tile_server_control.png", seed=213, tile_px=64, bright_factor=0.95),
        (1280, 384),
    )
    draw_zone_border(b.decal_img, 1280, 384, 512, 384, accent=(62, 224, 240, 185))
    draw_core_octagon_floor_inlay(b.decal_img, 1536, 576, r=128)

    # Room 4: South NOC Admin & Night-Shift Control Room Floor (x=1280..1792, y=816..1072)
    b.floor_img.paste(
        build_shuffled_floor(512, 256, KIT_DIR / "tile_server_control.png", seed=214, tile_px=64, rgb_mul=(1.04, 1.00, 0.96)),
        (1280, 816),
    )
    draw_zone_border(b.decal_img, 1280, 816, 512, 256, accent=(92, 214, 154, 165))

    # Room 5: East Firewall & Twin-Reel Tape-Archive Vault Floor (x=2080..2560, y=288..864)
    b.floor_img.paste(
        build_shuffled_floor(480, 576, KIT_DIR / "tile_server_control.png", seed=215, tile_px=64, rgb_mul=(1.03, 0.98, 0.94)),
        (2080, 288),
    )
    draw_zone_border(b.decal_img, 2080, 288, 480, 576, accent=(226, 174, 58, 155))

    # X-Wrap High-Voltage Power Substation Floor Markings (wraps cleanly across x=0 / x=3072!)
    draw_hazard_stripe_h(b.decal_img, 0, 384, 232, h=8)
    draw_hazard_stripe_h(b.decal_img, 2688, W, 232, h=8)
    draw_hazard_stripe_h(b.decal_img, 0, 384, 912, h=8)
    draw_hazard_stripe_h(b.decal_img, 2688, W, 912, h=8)

    # ── 2) Recessed Glass Fiber-Optic Conduits, Cryo Pipes, Vents & Lighting ─
    draw_recessed_fiber_conduit(b, 0, 576, 464, 576, color=(56, 224, 240), speed=1.25)
    draw_recessed_fiber_conduit(b, 512, 576, 992, 576, color=(64, 226, 156), speed=1.20)
    draw_recessed_fiber_conduit(b, 1040, 576, 1466, 576, color=(56, 224, 240), speed=1.35)
    draw_recessed_fiber_conduit(b, 1606, 576, 2032, 576, color=(56, 224, 240), speed=1.35)
    draw_recessed_fiber_conduit(b, 2080, 576, 2560, 576, color=(238, 176, 58), speed=1.15)
    draw_recessed_fiber_conduit(b, 2608, 576, W, 576, color=(56, 224, 240), speed=1.25)

    draw_recessed_fiber_conduit(b, 1536, 224, 1536, 492, color=(62, 230, 246), speed=1.30)
    draw_recessed_fiber_conduit(b, 1536, 660, 1536, 924, color=(74, 232, 162), speed=1.22)

    jbd = ImageDraw.Draw(b.decal_img)
    for jx, jy, jcol in [
        (112, 576, (76, 218, 238)),
        (2960, 576, (76, 218, 238)),
        (1536, 224, (76, 228, 244)),
        (1536, 924, (82, 232, 162)),
    ]:
        jbd.rectangle([jx - 13, jy - 13, jx + 13, jy + 13], fill=(46, 54, 64, 245), outline=INK, width=2)
        jbd.rectangle([jx - 9, jy - 9, jx + 9, jy + 9], fill=(68, 78, 90, 240), outline=(128, 144, 158, 200), width=1)
        jbd.rectangle([jx - 4, jy - 4, jx + 4, jy + 4], fill=(*jcol, 215), outline=INK, width=1)

    # Stainless Cryo Coolant Pipes running from Cryo Vats into Core Chamber wall
    for px in (1326, 1412, 1660, 1746):
        draw_coolant_pipe_run(b.decal_img, px, 194, 336, twin=True)
    for px in (2348, 2452):
        draw_coolant_pipe_run(b.decal_img, px, 194, 240, twin=True)

    # Restrained overhead cool datacenter fluorescent pools & floor vents
    for hx in (1136, 1936):
        for hy in (240, 576, 912):
            b.paint_light_pool(hx, hy, 118, 86, (172, 224, 238), peak_alpha=18)
            b.add_animated_prop(hx - 28, hy - 7, 56, 14, "hallway_fluorescent", color=(168, 230, 244), speed=0.85)
    for hx in (232, 752, 2320, 2840):
        b.paint_light_pool(hx, 160, 110, 76, (166, 220, 236), peak_alpha=15)
        b.paint_light_pool(hx, 992, 110, 76, (166, 220, 236), peak_alpha=15)
    b.paint_light_pool(1536, 576, 210, 156, (66, 216, 238), peak_alpha=26)

    for vx, vy, horiz in [
        (388, 360, False), (388, 792, False), (2684, 360, False), (2684, 792, False),
        (1136, 384, True), (1136, 768, True), (1936, 384, True), (1936, 768, True),
    ]:
        draw_floor_vent_grate(b.decal_img, vx, vy, horizontal=horiz)
    draw_server_floor_scuffs(b.decal_img, rng)

    # ── 3) 5 Distinct Walled Rooms + 16 Self-Opening Airlocks ─────────────────
    wp = HybridWallPainter(b, BUERO_KIT_DIR / "tex_steel_wall.png")
    WT = 48

    # Solid North & South Perimeter Bulkheads (Tube bounds y=0..80 and y=1072..1152)
    wp.add_wall(0, 0, W, 80, kind="solid", face_height=28)
    wp.add_wall(0, H - 80, W, 80, kind="solid", face_height=28)

    wbd = ImageDraw.Draw(b.wall_base_img)
    for lx in range(64, W, 128):
        wbd.rectangle([lx - 14, 58, lx + 14, 62], fill=(42, 62, 72, 235), outline=INK, width=1)
        wbd.rectangle([lx - 10, 59, lx + 10, 61], fill=(78, 210, 232, 215))

    # Room 2: Central Core-Switch Chamber ("Der Kern") — 4 Airlocks
    wp.add_segmented_h(1232, 1840, 336, WT, [(1432, 1640)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=230.0)
    wp.add_segmented_h(1232, 1840, 768, WT, [(1432, 1640)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=230.0)
    wp.add_segmented_v(1232, 384, 768, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)
    wp.add_segmented_v(1792, 384, 768, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)

    # Room 3: North Cryo Liquid-Cooling Room (x=1232..1840, y=80..336) — 2 Side Airlocks!
    wp.add_segmented_v(1232, 80, 336, WT, [(152, 296)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_v(1792, 80, 336, WT, [(152, 296)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=225.0)

    # Room 4: South NOC Admin & Night-Shift Room (x=1232..1840, y=816..1072) — 2 Side Airlocks!
    wp.add_segmented_v(1232, 816, 1072, WT, [(848, 992)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_v(1792, 816, 1072, WT, [(848, 992)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=225.0)

    # Room 1: West Cold-Aisle Blade-Rack Vault (x=464..1040, y=240..912) — 4 Airlocks!
    wp.add_segmented_h(464, 1040, 240, WT, [(672, 832)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_h(464, 1040, 864, WT, [(672, 832)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_v(464, 288, 864, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)
    wp.add_segmented_v(992, 288, 864, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)

    # Room 5: East Firewall Security & Twin-Reel Tape-Archive Vault (x=2032..2608, y=240..912) — 4 Airlocks!
    wp.add_segmented_h(2032, 2608, 240, WT, [(2112, 2272)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_h(2032, 2608, 864, WT, [(2368, 2528)], kind="glass", add_doors=True, door_style="airlock", trigger_radius=225.0)
    wp.add_segmented_v(2032, 288, 864, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)
    wp.add_segmented_v(2560, 288, 864, WT, [(472, 680)], kind="solid", add_doors=True, door_style="airlock", trigger_radius=230.0)

    # ── 4) Extract All 20 Fresh Image-Generator Hybrid-A Sprites ──────────────
    racks_raw = Image.open(KIT_DIR / "ig_props_racks_core.png")
    rack_blade = trim_rgba(extract_clean_rgba(racks_raw.crop((160, 50, 370, 370)), 230, 22, 0))
    rack_firewall = trim_rgba(extract_clean_rgba(racks_raw.crop((570, 50, 780, 370)), 230, 22, 0))
    rack_damaged = trim_rgba(extract_clean_rgba(racks_raw.crop((970, 50, 1190, 375)), 230, 22, 0))
    rack_tape = trim_rgba(extract_clean_rgba(racks_raw.crop((160, 400, 370, 710)), 230, 22, 0))
    core_pillar = trim_rgba(extract_clean_rgba(racks_raw.crop((490, 390, 855, 710)), 230, 22, 0))
    ups_bank = trim_rgba(extract_clean_rgba(racks_raw.crop((940, 400, 1220, 710)), 230, 22, 0))

    ops_raw = Image.open(KIT_DIR / "ig_props_cryo_ops.png")
    cryo_vat = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(ops_raw.crop((120, 30, 380, 415)), 230, 22, 0)),
        thresh=234, sat=18, keep_boxes=((0.10, 0.0, 0.36, 0.22),),
    )
    fiber_cabinet = trim_rgba(extract_clean_rgba(ops_raw.crop((540, 45, 810, 415)), 230, 22, 0))
    noc_desk = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(ops_raw.crop((900, 95, 1280, 425)), 230, 22, 0)),
        thresh=236, sat=16, keep_boxes=((0.16, 0.32, 0.32, 0.46), (0.72, 0.36, 0.96, 0.56)),
    )
    workbench = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(ops_raw.crop((65, 425, 440, 725)), 230, 22, 0)),
        thresh=234, sat=18, keep_boxes=((0.0, 0.0, 1.0, 0.62),),
    )
    crash_cart = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(ops_raw.crop((525, 440, 810, 725)), 230, 22, 0)),
        thresh=234, sat=18,
    )
    floor_fan = trim_rgba(extract_clean_rgba(ops_raw.crop((950, 460, 1235, 725)), 230, 22, 0))

    det_raw = Image.open(KIT_DIR / "ig_props_details_dest.png")
    water_disp = trim_rgba(extract_clean_rgba(det_raw.crop((100, 40, 270, 370)), 230, 22, 0))
    vending_mach = trim_rgba(extract_clean_rgba(det_raw.crop((385, 40, 625, 370)), 230, 22, 0))
    floor_hatch = trim_rgba(extract_clean_rgba(det_raw.crop((695, 90, 990, 355)), 230, 22, 0))
    co2_sign = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((1055, 70, 1295, 355)), 230, 22, 0)),
        thresh=234, sat=18, keep_boxes=((0.14, 0.30, 0.48, 0.68),),
    )
    crates_spool = trim_rgba(extract_clean_rgba(det_raw.crop((35, 450, 340, 720)), 230, 22, 0))
    coffee_counter = trim_rgba(extract_clean_rgba(det_raw.crop((360, 440, 650, 720)), 230, 22, 0))
    equip_locker = trim_rgba(extract_clean_rgba(det_raw.crop((725, 395, 955, 720)), 230, 22, 0))
    coat_rack_bin = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((1055, 405, 1275, 720)), 230, 22, 0)),
        thresh=234, sat=18, keep_boxes=((0.56, 0.64, 0.96, 0.80),),
    )

    # Export runtime transparent Hybrid-A sprites for interactive Biom 2 destructibles
    water_disp.save(RUNTIME_HYBRID_DIR / "hybrid_server_water.png", optimize=True)
    vending_mach.save(RUNTIME_HYBRID_DIR / "hybrid_server_vending.png", optimize=True)

    PROP_SCALE = 0.72  # Calibrated 1:1 to playable character height (~74px = 1.80m -> ~41px/m)

    # ── Placement & Pixel-Calibrated Animation Helpers ────────────────────────
    def place_prop(
        spr: Image.Image,
        cx: int,
        cy: int,
        target_w: int,
        collision: bool = True,
        col_inset: tuple[float, float, float, float] = (0.12, 0.22, 0.12, 0.08),
        kind: str = "prop",
        flip_x: bool = False,
        shadow_offset: tuple[int, int] = (2, 4),
        floor_flat: bool = False,
    ) -> tuple[int, int, int, int]:
        s = spr.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip_x else spr
        nw = max(16, int(round(target_w * PROP_SCALE)))
        nh = max(8, int(round(s.height * (nw / max(1, s.width)))))
        resized = s.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx - nw // 2
        y0 = cy - nh // 2
        if floor_flat:
            b._alpha_composite_wrapped(b.decal_img, resized, x0, y0)
        else:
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

    def add_screen_anim(
        box: tuple[int, int, int, int],
        u0: float, v0: float, u1: float, v1: float,
        kind: str,
        color: tuple[int, int, int],
        color2: tuple[int, int, int] | None = None,
        speed: float = 1.1,
        extra: dict[str, Any] | None = None,
    ) -> None:
        x0, y0, nw, nh = box
        ax = int(round(x0 + nw * u0))
        ay = int(round(y0 + nh * v0))
        aw = max(5, int(round(nw * (u1 - u0))))
        ah = max(5, int(round(nh * (v1 - v0))))
        b.add_animated_prop(ax, ay, aw, ah, kind, color=color, color2=color2, speed=speed, extra=extra)

    def add_screen_quad(
        box: tuple[int, int, int, int],
        uv_quad: Sequence[tuple[float, float]],
        kind: str,
        color: tuple[int, int, int],
        color2: tuple[int, int, int] | None = None,
        speed: float = 1.1,
        extra: dict[str, Any] | None = None,
    ) -> None:
        x0, y0, nw, nh = box
        quad = [[int(round(x0 + nw * u)), int(round(y0 + nh * v))] for u, v in uv_quad]
        xs = [p[0] for p in quad]
        ys = [p[1] for p in quad]
        ax, ay = min(xs), min(ys)
        aw = max(4, max(xs) - ax)
        ah = max(4, max(ys) - ay)
        merged: dict[str, Any] = {"quad": quad}
        if extra:
            merged.update(extra)
        b.add_animated_prop(ax, ay, aw, ah, kind, color=color, color2=color2, speed=speed, extra=merged)

    def mirror_quad(uv_quad: Sequence[tuple[float, float]]) -> tuple[tuple[float, float], ...]:
        tl, tr, br, bl = uv_quad
        return (
            (1.0 - tr[0], tr[1]),
            (1.0 - tl[0], tl[1]),
            (1.0 - bl[0], bl[1]),
            (1.0 - br[0], br[1]),
        )

    # ── Reusable Animated Prop Placers (1:1 Human Scale!) ────────────────────
    def place_blade_rack(cx: int, cy: int, color: tuple[int, int, int] = (54, 224, 238)) -> tuple[int, int, int, int]:
        box = place_prop(rack_blade, cx, cy, target_w=54, col_inset=(0.08, 0.30, 0.08, 0.04), kind="server_rack")
        add_screen_anim(box, 0.22, 0.26, 0.78, 0.84, "server_rack_leds_hybrid", color, (242, 86, 62), speed=1.15)
        return box

    def place_firewall_rack(cx: int, cy: int) -> tuple[int, int, int, int]:
        box = place_prop(rack_firewall, cx, cy, target_w=56, col_inset=(0.08, 0.30, 0.08, 0.04), kind="firewall_rack")
        add_screen_anim(box, 0.20, 0.50, 0.42, 0.64, "server_rack_leds_hybrid", (245, 168, 52), (242, 68, 62), speed=1.35)
        return box

    def place_damaged_rack(cx: int, cy: int, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(rack_damaged, cx, cy, target_w=56, col_inset=(0.08, 0.30, 0.08, 0.04), kind="damaged_rack")
        if add_crt:
            add_screen_quad(
                box,
                ((0.52, 0.26), (0.84, 0.26), (0.84, 0.78), (0.52, 0.78)),
                "crt_smoke_glitch",
                (248, 120, 44),
                (255, 210, 74),
                speed=1.15,
            )
        return box

    def place_tape_rack(cx: int, cy: int) -> tuple[int, int, int, int]:
        box = place_prop(rack_tape, cx, cy, target_w=58, col_inset=(0.08, 0.30, 0.08, 0.04), kind="tape_archive")
        add_screen_anim(box, 0.14, 0.24, 0.86, 0.47, "tape_reels_hybrid", (76, 232, 146), speed=1.1)
        return box

    def place_cryo_vat(cx: int, cy: int, color: tuple[int, int, int] = (72, 224, 246), target_w: int = 68) -> tuple[int, int, int, int]:
        box = place_prop(cryo_vat, cx, cy, target_w=target_w, col_inset=(0.14, 0.34, 0.14, 0.06), kind="cryo_vat")
        add_screen_anim(box, 0.24, 0.36, 0.76, 0.78, "cryo_tank_hybrid", color, speed=1.05)
        b.paint_light_pool(cx, cy + 10, 50, 40, color, peak_alpha=20)
        return box

    def place_floor_fan(cx: int, cy: int, collision: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(floor_fan, cx, cy, target_w=68, collision=collision, col_inset=(0.12, 0.16, 0.12, 0.12), kind="floor_fan", shadow_offset=(2, 3))
        add_screen_anim(box, 0.16, 0.15, 0.84, 0.85, "floor_fan_hybrid", (92, 218, 238), speed=1.15)
        return box

    def place_noc_desk(cx: int, cy: int, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(noc_desk, cx, cy, target_w=160, col_inset=(0.06, 0.20, 0.06, 0.12), kind="noc_console")
        if add_crt:
            add_screen_quad(
                box,
                ((0.085, 0.085), (0.310, 0.035), (0.310, 0.220), (0.085, 0.275)),
                "crt_terminal_hybrid", (72, 224, 238), speed=1.10,
            )
            add_screen_quad(
                box,
                ((0.365, 0.025), (0.635, 0.025), (0.635, 0.215), (0.365, 0.215)),
                "crt_terminal_hybrid", (82, 232, 146), speed=1.20,
            )
            add_screen_quad(
                box,
                ((0.685, 0.035), (0.910, 0.085), (0.910, 0.275), (0.685, 0.220)),
                "crt_terminal_hybrid", (78, 216, 236), speed=1.02,
            )
        add_screen_anim(box, 0.21, 0.34, 0.28, 0.43, "coffee_steam", (236, 236, 232), speed=0.90)
        return box

    def place_workbench(cx: int, cy: int, flip_x: bool = False, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(workbench, cx, cy, target_w=148, col_inset=(0.06, 0.18, 0.06, 0.10), kind="diag_workbench", flip_x=flip_x)
        if add_crt:
            osc_uv = ((0.505, 0.215), (0.635, 0.245), (0.635, 0.365), (0.505, 0.335))
            if flip_x:
                osc_uv = mirror_quad(osc_uv)
            add_screen_quad(box, osc_uv, "crt_terminal_hybrid", (88, 236, 142), speed=1.30)
        return box

    def place_crash_cart(cx: int, cy: int, flip_x: bool = False, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(crash_cart, cx, cy, target_w=72, col_inset=(0.12, 0.22, 0.12, 0.08), kind="crash_cart", flip_x=flip_x)
        if add_crt:
            lap_uv = ((0.180, 0.080), (0.430, 0.030), (0.470, 0.210), (0.220, 0.260))
            if flip_x:
                lap_uv = mirror_quad(lap_uv)
            add_screen_quad(box, lap_uv, "crt_terminal_hybrid", (74, 224, 240), speed=1.15)
        return box

    # ── 5) ROOM 2 · CENTRAL CORE-SWITCH CHAMBER ("DER KERN") ──────────────────
    core_box = place_prop(core_pillar, 1536, 576, target_w=140, col_inset=(0.12, 0.26, 0.12, 0.08), kind="core_switch")
    add_screen_quad(
        core_box,
        ((0.355, 0.450), (0.645, 0.450), (0.645, 0.635), (0.355, 0.635)),
        "crt_terminal_hybrid",
        (68, 230, 248),
        speed=1.25,
    )
    place_blade_rack(1328, 434, color=(56, 224, 240))
    place_firewall_rack(1744, 434)
    place_firewall_rack(1328, 718)
    place_blade_rack(1744, 718, color=(68, 232, 162))
    place_floor_fan(1400, 444)
    place_floor_fan(1672, 708)
    place_prop(floor_hatch, 1672, 444, target_w=80, collision=False, floor_flat=True, kind="floor_hatch")
    place_prop(floor_hatch, 1400, 708, target_w=80, collision=False, floor_flat=True, kind="floor_hatch")

    # ── 6) ROOM 3 · NORTH CRYO LIQUID-COOLING ROOM (x=1280..1792, y=80..336) ──
    for cx_v, col_v in [
        (1312, (64, 224, 246)), (1372, (76, 232, 226)), (1432, (64, 224, 246)),
        (1640, (64, 224, 246)), (1700, (76, 232, 226)), (1760, (64, 224, 246)),
    ]:
        place_cryo_vat(cx_v, 130, color=col_v, target_w=66)
    place_floor_fan(1372, 286, collision=False)
    place_floor_fan(1700, 286, collision=False)
    # Fiber breaker cabinets outside Cryo room flanks along North wall
    place_prop(fiber_cabinet, 1108, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet")
    place_prop(fiber_cabinet, 1168, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet")
    place_prop(fiber_cabinet, 1904, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet", flip_x=True)
    place_prop(fiber_cabinet, 1964, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet", flip_x=True)
    draw_taped_cable_run(b.decal_img, [(1174, 118), (1204, 122), (1232, 118)], 2, (0,))
    draw_taped_cable_run(b.decal_img, [(1898, 118), (1868, 122), (1840, 118)], 2, (0,))

    # ── 7) ROOM 4 · SOUTH NOC ADMIN & NIGHT-SHIFT ROOM (x=1280..1792, y=816..1072)
    place_noc_desk(1376, 1004)
    coffee_box = place_prop(coffee_counter, 1716, 1008, target_w=108, col_inset=(0.08, 0.24, 0.08, 0.06), kind="coffee_counter")
    add_screen_anim(coffee_box, 0.16, 0.10, 0.34, 0.34, "coffee_steam", (236, 236, 232), speed=0.88)
    place_prop(equip_locker, 1628, 1006, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_prop(coat_rack_bin, 1764, 858, target_w=46, collision=False, kind="coat_rack")
    place_prop(co2_sign, 1312, 858, target_w=46, collision=False, kind="co2_sign")
    place_prop(crates_spool, 1364, 862, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool")
    draw_taped_cable_run(b.decal_img, [(1454, 960), (1488, 924), (1522, 924)], 2, (1,))

    # ── 8) ROOM 1 · WEST COLD-AISLE BLADE-RACK VAULT (x=464..1040, y=240..912)
    # Dense 3-rack + 3-rack cold-aisle rows (12 racks total!)
    place_blade_rack(540, 344, color=(56, 224, 240))
    place_firewall_rack(590, 344)
    place_blade_rack(640, 344, color=(68, 232, 162))
    place_blade_rack(862, 344, color=(68, 232, 162))
    place_blade_rack(912, 344, color=(56, 224, 240))
    place_damaged_rack(962, 344)  # Overheating sparking rack!

    place_crash_cart(888, 434)
    place_floor_fan(588, 434)
    place_floor_fan(588, 718)
    place_floor_fan(888, 718)

    place_blade_rack(540, 804, color=(68, 232, 162))
    place_blade_rack(590, 804, color=(56, 224, 240))
    place_firewall_rack(640, 804)
    place_firewall_rack(862, 804)
    place_blade_rack(912, 804, color=(56, 224, 240))
    place_blade_rack(962, 804, color=(68, 232, 162))

    # West Vault Outer North & South Maintenance Corridors
    place_prop(fiber_cabinet, 520, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet")
    place_prop(fiber_cabinet, 578, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet")
    place_prop(crates_spool, 646, 144, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool")
    place_prop(floor_hatch, 752, 162, target_w=82, collision=False, floor_flat=True, kind="floor_hatch")
    place_prop(co2_sign, 864, 140, target_w=52, col_inset=(0.14, 0.36, 0.14, 0.08), kind="co2_sign")
    place_prop(equip_locker, 922, 132, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_prop(fiber_cabinet, 982, 130, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet", flip_x=True)
    draw_taped_cable_run(b.decal_img, [(536, 190), (546, 222), (554, 240)], 2, (0,))
    draw_taped_cable_run(b.decal_img, [(968, 190), (956, 222), (948, 240)], 2, (0,))

    # South Hardware-Repair Maintenance Alcove (outside West Vault)
    place_prop(crates_spool, 528, 1006, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool", flip_x=True)
    place_prop(equip_locker, 608, 1006, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_workbench(904, 1006)
    place_crash_cart(1012, 1010, flip_x=True, add_crt=False)
    place_prop(floor_hatch, 752, 990, target_w=82, collision=False, floor_flat=True, kind="floor_hatch")

    # ── 9) ROOM 5 · EAST FIREWALL, TAPE ARCHIVE & LOCKER VAULT ────────────────
    for tx in (2310, 2364, 2418, 2472, 2526):
        place_tape_rack(tx, 344)
    place_crash_cart(2418, 434, flip_x=True)
    place_prop(coat_rack_bin, 2104, 336, target_w=46, collision=False, kind="coat_rack")
    place_prop(co2_sign, 2104, 412, target_w=46, collision=False, kind="co2_sign")

    for fx in (2112, 2166, 2220):
        place_firewall_rack(fx, 804)
    place_prop(equip_locker, 2278, 804, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_prop(equip_locker, 2334, 804, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_floor_fan(2144, 712)
    place_floor_fan(2496, 712)
    place_prop(floor_hatch, 2254, 446, target_w=82, collision=False, floor_flat=True, kind="floor_hatch")

    # East Vault Outer North (Reserve Cryo) & South (Diagnostics Workbench & Lockers) Corridors
    for cx_e, col_e in [(2324, (72, 226, 242)), (2390, (82, 236, 198)), (2456, (72, 226, 242))]:
        place_cryo_vat(cx_e, 130, color=col_e, target_w=68)
    place_prop(crates_spool, 2544, 144, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool")
    place_workbench(2148, 1006, flip_x=True)
    place_prop(equip_locker, 2260, 1006, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_prop(equip_locker, 2318, 1006, target_w=64, col_inset=(0.10, 0.30, 0.10, 0.06), kind="equip_locker")
    place_prop(crates_spool, 2576, 1006, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool")

    # ── 10) X-WRAP HIGH-VOLTAGE POWER SUBSTATION & UPS CORRIDOR ───────────────
    place_prop(ups_bank, 96, 144, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank")
    place_prop(ups_bank, 184, 144, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank")
    place_prop(ups_bank, 2976, 144, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank", flip_x=True)
    place_prop(ups_bank, 2888, 144, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank", flip_x=True)
    place_prop(fiber_cabinet, 272, 134, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet")
    place_prop(fiber_cabinet, 2800, 134, target_w=62, col_inset=(0.12, 0.34, 0.12, 0.06), kind="fiber_cabinet", flip_x=True)
    place_prop(co2_sign, 344, 144, target_w=52, col_inset=(0.14, 0.36, 0.14, 0.08), kind="co2_sign")

    place_prop(ups_bank, 96, 1000, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank")
    place_prop(ups_bank, 184, 1000, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank")
    place_prop(ups_bank, 2976, 1000, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank", flip_x=True)
    place_prop(ups_bank, 2888, 1000, target_w=104, col_inset=(0.10, 0.28, 0.10, 0.06), kind="ups_bank", flip_x=True)
    place_prop(crates_spool, 284, 1006, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool")
    place_prop(crates_spool, 2796, 1006, target_w=76, col_inset=(0.12, 0.24, 0.12, 0.08), kind="crates_spool", flip_x=True)
    place_floor_fan(366, 1004)
    place_floor_fan(2710, 1004)

    draw_taped_cable_run(b.decal_img, [(112, 224), (112, 394), (112, 562)], 3, (0, 1))
    draw_taped_cable_run(b.decal_img, [(2960, 224), (2960, 394), (2960, 562)], 3, (0, 1))
    draw_taped_cable_run(b.decal_img, [(112, 924), (112, 756), (112, 590)], 3, (0, 1))
    draw_taped_cable_run(b.decal_img, [(2960, 924), (2960, 756), (2960, 590)], 3, (0, 1))

    place_prop(floor_hatch, 244, 434, target_w=84, collision=False, floor_flat=True, kind="floor_hatch")
    place_prop(floor_hatch, 2828, 718, target_w=84, collision=False, floor_flat=True, kind="floor_hatch")

    # ── 11) Interactive Destructible Specials (1:1 Human Scale!) ──────────────
    b.destructible_slots.append({"x": 1536, "y": 134, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/hybrid_server_water.png", "size": 56.0})
    b.destructible_slots.append({"x": 1536, "y": 1008, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/hybrid_server_vending.png", "size": 68.0})
    b.destructible_slots.append({"x": 2704, "y": 138, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/hybrid_server_water.png", "size": 56.0})
    b.destructible_slots.append({"x": 2668, "y": 1004, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/hybrid_server_vending.png", "size": 68.0})

    b.player_spawn = (1136, 576)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 02_server WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_02_server_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 02_server Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| airlocks={len(res.get('sliding_doors', []))} "
        f"| anims={len(res['animated_props'])} | flow_unreach={unreach_n} | validation={res['validation']}"
    )

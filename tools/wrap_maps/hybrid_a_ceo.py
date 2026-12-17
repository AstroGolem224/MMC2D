"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 3 (03_ceo).

Blends 3A (Mahogany & Burgundy Classic Corporate Luxury) with 3C (Warm Travertine Marble
& Brushed-Brass High-Rise Gallery), powered by unified image-generator Hybrid-A sheets (`ig_*.png`):
- Seamless hand-inked warm travertine marble corridors with dark slate & brass inlay runners
- Central circular burgundy-carpet boardroom plaza with grand oval mahogany table & holo emitter
- 4 distinctly furnished walled luxury suites (NW CEO Executive Office, NE Emerald Crystal Vault
  Gallery, SW Cocktail Bar & Cigar Lounge, SE Board Library & Reading Salon)
- 16 proximity-triggered 'brass_glass' sliding doors & 12 shader-swaying marble planters
- 20 unified Klaus-calibrated (34x72 px) props, calibrated CRT monitor quads & 100% flow reachability
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from typing import Any, Sequence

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

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "03_ceo"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_03_ceo"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_03_ceo"


def paint_circular_carpet(
    floor_img: Image.Image,
    decal_img: Image.Image,
    cx: int,
    cy: int,
    radius: int,
    carpet_sheet: Path,
) -> None:
    """Inlays a circular burgundy carpet plaza with dark-slate & brushed-brass concentric rings."""
    size = radius * 2
    sq = build_shuffled_floor(size, size, carpet_sheet, seed=390, tile_px=64, bright_factor=0.92, sat_factor=0.92)
    mask = Image.new("L", (size, size), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([0, 0, size - 1, size - 1], fill=255)
    floor_img.paste(sq, (cx - radius, cy - radius), mask)

    dd = ImageDraw.Draw(decal_img)
    dd.ellipse([cx - radius - 10, cy - radius - 10, cx + radius + 10, cy + radius + 10], outline=(42, 46, 52, 235), width=10)
    dd.ellipse([cx - radius - 14, cy - radius - 14, cx + radius + 14, cy + radius + 14], outline=(22, 26, 33, 245), width=2)
    dd.ellipse([cx - radius, cy - radius, cx + radius, cy + radius], outline=(198, 160, 74, 240), width=5)
    dd.ellipse([cx - radius + 14, cy - radius + 14, cx + radius - 14, cy + radius - 14], outline=(164, 126, 52, 185), width=2)
    dd.ellipse([cx - radius + 44, cy - radius + 44, cx + radius - 44, cy + radius - 44], outline=(188, 148, 66, 140), width=2)


def draw_brass_railing(
    b: WrapMapBuilder,
    x: int,
    y: int,
    w: int,
    h: int,
) -> None:
    """Draws a crisp hand-inked brushed-brass velvet stanchion railing with grounded shadow."""
    sd = ImageDraw.Draw(b.shadow_img)
    sd.rectangle([x + 3, y + 6, x + w + 5, y + h + 9], fill=(12, 10, 14, 110))
    pd = ImageDraw.Draw(b.prop_img)
    ink = (22, 26, 33, 255)
    pd.rectangle([x + 4, y + 3, x + w - 4, y + h - 3], fill=(176, 138, 56, 255), outline=ink, width=2)
    pd.line([(x + 6, y + 5), (x + w - 6, y + 5)], fill=(238, 206, 118, 230), width=2)
    n_posts = max(2, w // 46 + 1)
    for i in range(n_posts):
        px = x + int(round(i * (w - 12) / max(1, n_posts - 1))) + 6
        pd.ellipse([px - 7, y - 1, px + 7, y + h + 1], fill=(198, 158, 68, 255), outline=ink, width=2)
        pd.ellipse([px - 3, y + 3, px + 2, y + h - 5], fill=(246, 220, 142, 240))
    b.low_prop_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": "brass_railing"})


def build_03_ceo_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("03_ceo", "Penthouse-Etage", "torus", W, H, seed=303, readability_darken=0.90)
    b.texture_filter = "linear"
    rng = random.Random(303)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless Image-Generator Travertine Marble + Burgundy & Slate Suites ──
    b.floor_img = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_travertine.png", seed=303, tile_px=64,
        sat_factor=0.84, bright_factor=0.84, rgb_mul=(0.99, 0.97, 0.94),
    )

    suites = {
        "nw": (192, 192, 960, 960),
        "ne": (1920, 192, 960, 960),
        "sw": (192, 1920, 960, 960),
        "se": (1920, 1920, 960, 960),
    }

    dd = ImageDraw.Draw(b.decal_img)

    # Suite floors: NW/SW/SE deep burgundy executive carpet (3A), NE dark slate marble gallery (3A/3C)
    for key in ("nw", "sw", "se"):
        qx, qy, qw, qh = suites[key]
        carp = build_shuffled_floor(qw, qh, KIT_DIR / "tile_burgundy_carpet.png", seed=310 + hash(key) % 97, tile_px=64, bright_factor=0.96)
        b.floor_img.paste(carp, (qx, qy))
        dd.rectangle([qx + 52, qy + 52, qx + qw - 53, qy + qh - 53], outline=(196, 156, 68, 210), width=4)
        dd.rectangle([qx + 62, qy + 62, qx + qw - 63, qy + qh - 63], outline=(146, 112, 46, 150), width=2)

    nx, ny, nw_s, nh_s = suites["ne"]
    slate = build_shuffled_floor(nw_s, nh_s, KIT_DIR / "tile_slate_marble.png", seed=319, tile_px=64, bright_factor=0.92)
    b.floor_img.paste(slate, (nx, ny))
    dd.rectangle([nx + 52, ny + 52, nx + nw_s - 53, ny + nh_s - 53], outline=(196, 156, 68, 225), width=4)
    dd.rectangle([nx + 64, ny + 64, nx + nw_s - 65, ny + nh_s - 65], outline=(146, 112, 46, 155), width=2)

    # Dark slate & brushed-brass runner inlays cleanly split around central circular plaza (r=424)
    slate_band = (52, 56, 62, 210)
    gold_hi = (206, 166, 74, 228)
    gold_lo = (142, 108, 44, 175)
    for gx in (1376, 1696):
        for y0_r, y1_r in ((0, 1140), (1932, H)):
            dd.rectangle([gx - 12, y0_r, gx + 12, y1_r], fill=slate_band)
            dd.line([(gx - 12, y0_r), (gx - 12, y1_r)], fill=gold_hi, width=3)
            dd.line([(gx + 12, y0_r), (gx + 12, y1_r)], fill=gold_hi, width=3)
            dd.line([(gx, y0_r), (gx, y1_r)], fill=gold_lo, width=2)
    for gy in (1376, 1696):
        for x0_r, x1_r in ((0, 1140), (1932, W)):
            dd.rectangle([x0_r, gy - 12, x1_r, gy + 12], fill=slate_band)
            dd.line([(x0_r, gy - 12), (x1_r, gy - 12)], fill=gold_hi, width=3)
            dd.line([(x0_r, gy + 12), (x1_r, gy + 12)], fill=gold_hi, width=3)
            dd.line([(x0_r, gy), (x1_r, gy)], fill=gold_lo, width=2)

    for s0, s1, ph in [(0, 1060, 0.0), (2012, H, 2.2)]:
        b.add_animated_prop(1372, s0, 10, s1 - s0, "gold_shimmer", color=(248, 212, 112), speed=0.75, phase=ph)
        b.add_animated_prop(1690, s0, 10, s1 - s0, "gold_shimmer", color=(248, 212, 112), speed=0.75, phase=ph + 3.1)
    for s0, s1, ph in [(0, 1060, 1.5), (2012, W, 4.6)]:
        b.add_animated_prop(s0, 1372, s1 - s0, 10, "gold_shimmer", color=(248, 212, 112), speed=0.75, phase=ph)
        b.add_animated_prop(s0, 1690, s1 - s0, 10, "gold_shimmer", color=(248, 212, 112), speed=0.75, phase=ph + 3.1)

    cx, cy = 1536, 1536
    paint_circular_carpet(b.floor_img, b.decal_img, cx, cy, 424, KIT_DIR / "tile_burgundy_carpet.png")
    b.paint_light_pool(cx, cy, 380, 380, (242, 206, 128), peak_alpha=18)

    for lx, ly in [(1536, 560), (1536, 2512), (560, 1536), (2512, 1536)]:
        b.paint_light_pool(lx, ly, 160, 120, (244, 224, 178), peak_alpha=14)

    # ── 2) Walnut/Slate & Brushed-Brass Walls + 16 'brass_glass' Proximity Doors ──
    wp = ThemedHybridWallPainter(b, KIT_DIR / "tex_walnut_brass_wall.png", theme="ceo", cap_bright=0.88, face_bright=0.76)
    WT = 48
    for key, (qx, qy, qw, qh) in suites.items():
        mx, my = qx + qw // 2, qy + qh // 2
        gap = 136
        n_kind = "glass" if key in ("sw", "se") else "solid"
        s_kind = "glass" if key in ("nw", "ne") else "solid"
        wp.add_segmented_h(qx, qx + qw, qy, WT, [(mx - gap, mx + gap)], kind=n_kind, add_doors=True, door_style="brass_glass")
        wp.add_segmented_h(qx, qx + qw, qy + qh - WT, WT, [(mx - gap, mx + gap)], kind=s_kind, add_doors=True, door_style="brass_glass")
        wp.add_segmented_v(qx, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True, door_style="brass_glass")
        wp.add_segmented_v(qx + qw - WT, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True, door_style="brass_glass")

    # Outer Torus wrap-seam framing walls (aligned seamlessly across N<->S and E<->W seams!)
    for s0, s1 in [(320, 1216), (1856, 2752)]:
        wp.add_wall(s0, 0, s1 - s0, 32, kind="solid", face_height=14)
        wp.add_wall(s0, H - 32, s1 - s0, 32, kind="solid", face_height=14)
        wp.add_wall(0, s0, 32, s1 - s0, kind="solid", face_height=14)
        wp.add_wall(W - 32, s0, 32, s1 - s0, kind="solid", face_height=14)

    # ── 3) Extract All 20 Fresh Image-Generator Hybrid-A CEO Sprites ──────────
    desks_raw = Image.open(KIT_DIR / "ig_props_boardroom_desks.png")
    board_tbl = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(desks_raw.crop((35, 45, 700, 425)), 182, 14, 0)),
        thresh=182, sat=14, keep_boxes=((0.14, 0.24, 0.86, 0.62),),
    )
    ceo_desk = trim_rgba(extract_clean_rgba(desks_raw.crop((795, 35, 1215, 380)), 186, 14, 0))
    cocktail_bar = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(desks_raw.crop((125, 460, 610, 735)), 186, 14, 0)),
        thresh=186, sat=14, keep_boxes=((0.0, 0.0, 1.0, 0.60),),
    )
    assist_desk = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(desks_raw.crop((800, 440, 1215, 735)), 186, 14, 0)),
        thresh=186, sat=14, keep_boxes=((0.0, 0.0, 1.0, 0.50),),
    )

    lounge_raw = Image.open(KIT_DIR / "ig_props_lounge_library.png")
    sofa_set = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(lounge_raw.crop((75, 90, 420, 345)), 188, 14, 0)),
        thresh=188, sat=14, keep_boxes=((0.16, 0.56, 0.84, 0.80),),
    )
    armchairs_set = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(lounge_raw.crop((455, 110, 890, 330)), 188, 14, 0)),
        thresh=188, sat=14, keep_boxes=((0.34, 0.34, 0.66, 0.68),),
    )
    espresso_credenza = trim_rgba(extract_clean_rgba(lounge_raw.crop((950, 105, 1245, 320)), 192, 14, 0))
    bookshelf_ceo = trim_rgba(extract_clean_rgba(lounge_raw.crop((105, 380, 390, 685)), 192, 14, 0))
    credenza_globe = trim_rgba(extract_clean_rgba(lounge_raw.crop((520, 435, 825, 675)), 192, 14, 0))
    reading_table = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(lounge_raw.crop((940, 395, 1255, 710)), 184, 14, 0)),
        thresh=184, sat=14, keep_boxes=((0.06, 0.30, 0.94, 0.60),),
    )

    troph_raw = Image.open(KIT_DIR / "ig_props_trophies_plants.png")
    emerald_trophy = trim_rgba(extract_clean_rgba(troph_raw.crop((95, 45, 265, 375)), 230, 22, 0))
    gold_bust = trim_rgba(extract_clean_rgba(troph_raw.crop((425, 40, 595, 375)), 230, 22, 0))
    ceo_water_cooler = trim_rgba(extract_clean_rgba(troph_raw.crop((765, 40, 930, 375)), 230, 22, 0))
    ceo_vip_vending = trim_rgba(extract_clean_rgba(troph_raw.crop((1055, 40, 1270, 375)), 230, 22, 0))
    planter_slate = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(troph_raw.crop((30, 440, 330, 725)), 228, 22, 0)),
        thresh=224, sat=22, keep_boxes=((0.0, 0.58, 1.0, 1.0),),
    )
    planter_cream = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(troph_raw.crop((340, 420, 675, 725)), 228, 22, 0)),
        thresh=224, sat=22, keep_boxes=((0.0, 0.56, 1.0, 1.0),),
    )
    brass_lamp = trim_rgba(extract_clean_rgba(troph_raw.crop((725, 405, 832, 725)), 230, 22, 0))
    coat_rack = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(troph_raw.crop((832, 405, 955, 725)), 230, 22, 0)),
        thresh=232, sat=18,
    )
    side_table = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(troph_raw.crop((1040, 535, 1190, 725)), 230, 22, 0)),
        thresh=232, sat=18, keep_boxes=((0.0, 0.0, 1.0, 0.44), (0.14, 0.56, 0.86, 0.82)),
    )
    leather_bin = trim_rgba(extract_clean_rgba(troph_raw.crop((1190, 590, 1285, 720)), 230, 22, 0))

    # Save runtime transparent Hybrid-A sprites for shader-animated plants & destructibles
    planter_slate.save(RUNTIME_HYBRID_DIR / "ceo_planter_slate.png", optimize=True)
    planter_cream.save(RUNTIME_HYBRID_DIR / "ceo_planter_cream.png", optimize=True)
    ceo_water_cooler.save(RUNTIME_HYBRID_DIR / "ceo_water_cooler.png", optimize=True)
    ceo_vip_vending.save(RUNTIME_HYBRID_DIR / "ceo_vip_vending.png", optimize=True)

    PROP_SCALE = 0.66  # Calibrated 1:1 to playable character height (~74px = 1.80m -> ~41px/m)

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

    def place_swaying_plant(cx_p: int, cy_p: int, variant: str = "slate", target_w: int = 108) -> None:
        spr = planter_slate if variant == "slate" else planter_cream
        nw = max(24, int(round(target_w * PROP_SCALE)))
        nh = max(16, int(round(spr.height * (nw / max(1, spr.width)))))
        resized = spr.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx_p - nw // 2
        y0 = cy_p - nh // 2
        ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=(2, 4), soft_alpha=0.38, tight_alpha=0.44)
        b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
        box_y = int(y0 + nh * 0.56)
        box_h = max(16, int(nh * 0.42))
        b.low_prop_rects.append({"x": x0 + 4, "y": box_y, "w": nw - 8, "h": box_h, "kind": "planter"})
        b.swaying_plants.append({
            "x": x0, "y": y0, "w": nw, "h": nh,
            "tex": f"{RES_HYBRID_PREFIX}/ceo_planter_{variant}.png",
            "anchor_y": 0.58 if variant == "slate" else 0.56,
            "phase": round(rng.uniform(0.0, math.tau), 3),
            "speed": round(rng.uniform(1.15, 1.55), 3),
            "amp": round(rng.uniform(2.5, 3.3), 2),
        })

    def add_anim_uv(
        box: tuple[int, int, int, int],
        u0: float, v0: float, u1: float, v1: float,
        kind: str, color: tuple[int, int, int],
        color2: tuple[int, int, int] | None = None,
        speed: float = 1.1,
    ) -> None:
        x0, y0, nw, nh = box
        ax = int(x0 + nw * u0)
        ay = int(y0 + nh * v0)
        aw = max(6, int(nw * (u1 - u0)))
        ah = max(6, int(nh * (v1 - v0)))
        b.add_animated_prop(ax, ay, aw, ah, kind, color=color, color2=color2, speed=speed)

    def add_quad_uv(
        box: tuple[int, int, int, int],
        uv_quad: Sequence[tuple[float, float]],
        kind: str,
        color: tuple[int, int, int],
        speed: float = 1.1,
    ) -> None:
        x0, y0, nw, nh = box
        quad = [[int(round(x0 + nw * u)), int(round(y0 + nh * v))] for u, v in uv_quad]
        xs = [p[0] for p in quad]
        ys = [p[1] for p in quad]
        ax, ay = min(xs), min(ys)
        aw = max(4, max(xs) - ax)
        ah = max(4, max(ys) - ay)
        b.add_animated_prop(ax, ay, aw, ah, kind, color=color, speed=speed, extra={"quad": quad})

    def place_assist_desk(cx_p: int, cy_p: int, flip_x: bool = False, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(assist_desk, cx_p, cy_p, target_w=160, col_inset=(0.06, 0.18, 0.06, 0.10), kind="assistant_desk", flip_x=flip_x)
        if not add_crt:
            return box
        mon_uv = ((0.385, 0.045), (0.620, 0.045), (0.620, 0.220), (0.385, 0.220))
        if flip_x:
            tl, tr, br, bl = mon_uv
            mon_uv = ((1.0 - tr[0], tr[1]), (1.0 - tl[0], tl[1]), (1.0 - bl[0], bl[1]), (1.0 - br[0], br[1]))
        add_quad_uv(box, mon_uv, "crt_terminal_hybrid", (82, 224, 236), speed=1.10)
        return box

    # ── 4) CENTRAL BOARDROOM PLAZA (1536, 1536) ───────────────────────────────
    draw_brass_railing(b, cx - 350, cy - 246, 132, 16)
    draw_brass_railing(b, cx + 218, cy - 246, 132, 16)
    draw_brass_railing(b, cx - 350, cy + 230, 132, 16)
    draw_brass_railing(b, cx + 218, cy + 230, 132, 16)

    place_prop(board_tbl, cx, cy, target_w=412, col_inset=(0.12, 0.16, 0.12, 0.12), kind="boardroom_table")
    b.add_animated_prop(cx - 18, cy - 34, 36, 36, "holo_cube", color=(78, 224, 248), speed=1.7)
    place_prop(gold_bust, cx - 284, cy - 178, target_w=46, col_inset=(0.14, 0.42, 0.14, 0.06), kind="gold_bust")
    place_prop(gold_bust, cx + 284, cy - 178, target_w=46, col_inset=(0.14, 0.42, 0.14, 0.06), kind="gold_bust")
    place_swaying_plant(cx - 284, cy + 178, variant="slate", target_w=104)
    place_swaying_plant(cx + 284, cy + 178, variant="cream", target_w=104)

    # ── 5) NW SUITE — CEO EXECUTIVE OFFICE (interior 240..1104, 240..1104) ────
    place_swaying_plant(292, 272, variant="slate", target_w=108)
    place_prop(bookshelf_ceo, 384, 282, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf_ceo, 456, 282, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(gold_bust, 518, 286, target_w=44, col_inset=(0.14, 0.42, 0.14, 0.06), kind="gold_bust")

    place_prop(coat_rack, 836, 280, target_w=38, collision=False, kind="coat_rack")
    place_prop(credenza_globe, 908, 286, target_w=114, col_inset=(0.06, 0.28, 0.06, 0.06), kind="filing_credenza")
    esp_nw = place_prop(espresso_credenza, 1028, 286, target_w=108, col_inset=(0.06, 0.30, 0.06, 0.04), kind="espresso_bar")
    add_anim_uv(esp_nw, 0.10, 0.04, 0.28, 0.24, "coffee_steam", (242, 238, 232), speed=0.90)

    # CEO Executive Desk + Flanking Seating + Assistant Workstation
    place_prop(ceo_desk, 412, 420, target_w=172, col_inset=(0.08, 0.20, 0.08, 0.08), kind="ceo_desk")
    place_prop(brass_lamp, 494, 408, target_w=32, collision=False, kind="brass_lamp")
    place_prop(side_table, 318, 430, target_w=46, collision=False, kind="side_table")
    place_prop(leather_bin, 346, 452, target_w=26, collision=False, kind="leather_bin")
    place_prop(reading_table, 412, 548, target_w=166, col_inset=(0.08, 0.18, 0.08, 0.10), kind="reading_table")

    place_assist_desk(932, 424)
    place_prop(credenza_globe, 932, 540, target_w=114, col_inset=(0.06, 0.28, 0.06, 0.06), kind="filing_credenza", flip_x=True)

    # SW Lounge inside NW Suite (Sofa + Armchairs facing each other!)
    place_prop(sofa_set, 384, 888, target_w=174, col_inset=(0.06, 0.18, 0.06, 0.10), kind="leather_sofa")
    place_prop(armchairs_set, 384, 1004, target_w=186, col_inset=(0.06, 0.22, 0.06, 0.10), kind="armchair_lounge")
    place_prop(brass_lamp, 294, 880, target_w=32, collision=False, kind="brass_lamp")
    place_prop(side_table, 482, 944, target_w=46, collision=False, kind="side_table")

    # SE Award Corner
    em_nw = place_prop(emerald_trophy, 924, 904, target_w=48, col_inset=(0.14, 0.42, 0.14, 0.06), kind="emerald_trophy")
    add_anim_uv(em_nw, 0.16, 0.04, 0.84, 0.56, "crystal_pulse", (52, 238, 138), speed=1.45)
    place_prop(bookshelf_ceo, 924, 1020, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_swaying_plant(1042, 1032, variant="cream", target_w=104)

    # ── 6) NE SUITE — EMERALD CRYSTAL VAULT GALLERY (1968..2832, 240..1104) ──
    place_swaying_plant(2024, 272, variant="slate", target_w=108)
    place_swaying_plant(2776, 272, variant="slate", target_w=108)
    place_swaying_plant(2024, 1032, variant="slate", target_w=108)
    place_swaying_plant(2776, 1032, variant="slate", target_w=108)

    for gx, gy in [(2144, 286), (2224, 286), (2576, 286), (2656, 286)]:
        place_prop(gold_bust, gx, gy, target_w=48, col_inset=(0.14, 0.42, 0.14, 0.06), kind="gold_bust")

    # 5 Glowing Emerald Monoliths in symmetric museum gallery formation!
    for ex, ey, tw, spd in [
        (2400, 650, 64, 1.55),
        (2168, 456, 52, 1.80),
        (2632, 456, 52, 1.35),
        (2168, 844, 52, 1.65),
        (2632, 844, 52, 1.45),
    ]:
        em = place_prop(emerald_trophy, ex, ey, target_w=tw, col_inset=(0.14, 0.42, 0.14, 0.06), kind="emerald_trophy")
        add_anim_uv(em, 0.14, 0.04, 0.86, 0.56, "crystal_pulse", (52, 238, 138), speed=spd)

    place_prop(armchairs_set, 2178, 992, target_w=186, col_inset=(0.06, 0.22, 0.06, 0.10), kind="armchair_lounge")
    place_prop(sofa_set, 2400, 992, target_w=172, col_inset=(0.06, 0.18, 0.06, 0.10), kind="leather_sofa")
    place_prop(cocktail_bar, 2636, 992, target_w=174, col_inset=(0.06, 0.24, 0.06, 0.08), kind="cocktail_bar")
    place_prop(side_table, 2292, 992, target_w=46, collision=False, kind="side_table")

    # ── 7) SW SUITE — COCKTAIL BAR & CIGAR LOUNGE (240..1104, 1968..2832) ────
    place_swaying_plant(292, 2000, variant="slate", target_w=108)
    place_swaying_plant(1048, 2000, variant="cream", target_w=108)
    place_swaying_plant(292, 2776, variant="cream", target_w=108)
    place_swaying_plant(1048, 2776, variant="slate", target_w=108)

    place_prop(cocktail_bar, 424, 2024, target_w=184, col_inset=(0.06, 0.24, 0.06, 0.08), kind="cocktail_bar")
    place_prop(cocktail_bar, 424, 2144, target_w=184, col_inset=(0.06, 0.24, 0.06, 0.08), kind="cocktail_bar", flip_x=True)
    place_prop(coat_rack, 834, 2016, target_w=38, collision=False, kind="coat_rack")
    esp_sw = place_prop(espresso_credenza, 922, 2020, target_w=118, col_inset=(0.06, 0.30, 0.06, 0.04), kind="espresso_bar")
    add_anim_uv(esp_sw, 0.10, 0.04, 0.28, 0.24, "coffee_steam", (242, 238, 232), speed=0.95)
    wc_sw = place_prop(ceo_water_cooler, 1068, 2136, target_w=38, col_inset=(0.14, 0.45, 0.14, 0.05), kind="water_cooler")
    add_anim_uv(wc_sw, 0.20, 0.04, 0.78, 0.34, "water_cooler_bubbles", (110, 210, 245), speed=1.0)
    place_prop(armchairs_set, 924, 2168, target_w=186, col_inset=(0.06, 0.22, 0.06, 0.10), kind="armchair_lounge")

    # Rich Dual Cigar Lounge Seating Clusters
    place_prop(sofa_set, 412, 2612, target_w=176, col_inset=(0.06, 0.18, 0.06, 0.10), kind="leather_sofa")
    place_prop(sofa_set, 412, 2736, target_w=176, col_inset=(0.06, 0.18, 0.06, 0.10), kind="leather_sofa", flip_x=True)
    place_prop(brass_lamp, 316, 2600, target_w=32, collision=False, kind="brass_lamp")
    place_prop(side_table, 512, 2668, target_w=46, collision=False, kind="side_table")
    place_prop(leather_bin, 548, 2688, target_w=26, collision=False, kind="leather_bin")

    place_prop(armchairs_set, 916, 2612, target_w=186, col_inset=(0.06, 0.22, 0.06, 0.10), kind="armchair_lounge")
    place_prop(reading_table, 916, 2732, target_w=166, col_inset=(0.08, 0.18, 0.08, 0.10), kind="reading_table")
    place_prop(brass_lamp, 1016, 2600, target_w=32, collision=False, kind="brass_lamp")

    # ── 8) SE SUITE — BOARD LIBRARY & READING SALON (1968..2832, 1968..2832) ─
    place_swaying_plant(2024, 2000, variant="cream", target_w=108)
    place_swaying_plant(2776, 2776, variant="cream", target_w=108)

    # Full Library Bookcase Wall!
    place_prop(bookshelf_ceo, 2124, 2014, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf_ceo, 2198, 2014, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(credenza_globe, 2600, 2018, target_w=118, col_inset=(0.06, 0.28, 0.06, 0.06), kind="filing_credenza")
    place_prop(bookshelf_ceo, 2696, 2014, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf_ceo, 2768, 2014, target_w=96, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")

    place_assist_desk(2644, 2168, flip_x=True)
    place_prop(brass_lamp, 2556, 2158, target_w=32, collision=False, kind="brass_lamp")
    place_prop(reading_table, 2168, 2176, target_w=166, col_inset=(0.08, 0.18, 0.08, 0.10), kind="reading_table", flip_x=True)
    em_se = place_prop(emerald_trophy, 2052, 2168, target_w=50, col_inset=(0.14, 0.42, 0.14, 0.06), kind="emerald_trophy")
    add_anim_uv(em_se, 0.14, 0.04, 0.86, 0.56, "crystal_pulse", (52, 238, 138), speed=1.65)

    # Reading Salon + Twin Sofas + Bookshelves
    place_prop(reading_table, 2176, 2624, target_w=166, col_inset=(0.08, 0.18, 0.08, 0.10), kind="reading_table")
    place_prop(armchairs_set, 2176, 2748, target_w=186, col_inset=(0.06, 0.22, 0.06, 0.10), kind="armchair_lounge")
    place_prop(gold_bust, 2028, 2728, target_w=46, col_inset=(0.14, 0.42, 0.14, 0.06), kind="gold_bust")
    place_prop(sofa_set, 2634, 2616, target_w=172, col_inset=(0.06, 0.18, 0.06, 0.10), kind="leather_sofa")
    place_prop(credenza_globe, 2634, 2740, target_w=118, col_inset=(0.06, 0.28, 0.06, 0.06), kind="filing_credenza")
    place_prop(side_table, 2536, 2628, target_w=46, collision=False, kind="side_table")
    place_prop(leather_bin, 2504, 2648, target_w=26, collision=False, kind="leather_bin")

    # Corridor swaying marble planters anchored flush against suite exterior glass walls
    place_swaying_plant(392, 1172, variant="slate", target_w=108)
    place_swaying_plant(940, 1172, variant="cream", target_w=108)
    place_swaying_plant(2132, 1172, variant="cream", target_w=108)
    place_swaying_plant(2680, 1172, variant="slate", target_w=108)

    # ── 9) Interactive Destructible Specials (1:1 Human Scale & Wall-Backed!) ──
    b.destructible_slots.append({"x": 1038, "y": 1192, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/ceo_water_cooler.png", "size": 54.0})
    b.destructible_slots.append({"x": 2034, "y": 1194, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/ceo_vip_vending.png", "size": 68.0})
    b.destructible_slots.append({"x": 1038, "y": 2928, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/ceo_vip_vending.png", "size": 68.0})
    b.destructible_slots.append({"x": 2034, "y": 2926, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/ceo_water_cooler.png", "size": 54.0})

    b.player_spawn = (1536, 1020)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 03_ceo WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_03_ceo_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 03_ceo Hybrid-A generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} plants={len(res.get('swaying_plants', []))} "
        f"| anims={len(res['animated_props'])} | flow_unreach={unreach_n} | validation={res['validation']}"
    )

"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 9 (09_cloud).

100% faithful to MMC (3D) Die Cloud (`2026-12-13_09_cloud_holo_walls.jpg` & `2026-12-08_09_cloud.jpg`):
- Deep midnight-indigo cyber circuit-grid decks (`ig_tile_cloud_circuit_v2.png`) with crisp
  cyan (#1cd8f8) & magenta-pink (#e846b2) circuit traces — ZERO gold/yellow!
- Translucent cyan honeycomb/hex-grid hologram walls (`theme='cloud_holo'`) with dark graphite
  posts, magenta energy trim & 16 proximity-triggered cyan/magenta 'cloud_gate' doors
- Flowing embedded Cyan/White/Magenta binary data-stream channels (`cloud_stream_floor`)
  connecting 4 walled Cloud Island Pavilions & the Central Quantum Crystal Core Plaza
  over 16 framed Matrix-Stream Void Chasms
- 14 Klaus-calibrated (34x72 px) MMC-3D signature props:
  - Floating faceted Cyan Quantum Crystal Core with orbiting Magenta rings (`data_core`)
  - Floating Wireframe Cyan Holo-Thunderclouds with crackling lightning (`data_cloud`)
  - Glowing Magenta Plasma Quarantine Tubes (`quarantine_pod`) & Firewall Barriers (`firewall_block`)
  - Dark Graphite Holo-Server Racks (`server_rack_holo`), Drive Carts (`drive_cart`),
    Magenta Firewall Pylons (`firewall_pylon`), Cyber Benches (`binary_bench`),
    Cyan Data Shards (`data_shards`), Upload Pods (`upload_pod`), Kiosks & Admin Consoles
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
from render_lib import ASSETS_DIR, WrapMapBuilder, make_tile_floor_array, rgba

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "09_cloud"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_09_cloud"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_09_cloud"


def _paint_static_bit_stream(
    dd: ImageDraw.ImageDraw,
    x: int,
    y: int,
    w: int,
    h: int,
    axis: str,
    seed: int,
) -> None:
    """Paints a recessed MMC-3D pink-framed cyan/white/magenta binary bit-stream floor channel."""
    rng = random.Random(seed)
    cyan = (46, 224, 248)
    magenta = (234, 72, 180)
    white_c = (218, 248, 255)

    # Dark recessed channel floor + magenta border frame
    dd.rectangle([x, y, x + w - 1, y + h - 1], fill=(5, 10, 22, 232), outline=rgba(magenta, 215), width=2)
    dd.rectangle([x + 3, y + 3, x + w - 4, y + h - 4], outline=rgba(cyan, 110), width=1)

    if axis == "h":
        for row_y in range(y + 8, y + h - 6, 8):
            is_mag = (row_y <= y + 14) or (row_y >= y + h - 16)
            cx = x + 8 + rng.randint(0, 14)
            while cx < x + w - 18:
                seg_w = rng.randint(10, 34)
                col = magenta if is_mag else (white_c if rng.random() < 0.24 else cyan)
                dd.rectangle([cx, row_y, min(x + w - 8, cx + seg_w), row_y + 2], fill=rgba(col, 165))
                cx += seg_w + rng.randint(8, 24)
    else:
        for col_x in range(x + 8, x + w - 6, 8):
            is_mag = (col_x <= x + 14) or (col_x >= x + w - 16)
            cy = y + 8 + rng.randint(0, 14)
            while cy < y + h - 18:
                seg_h = rng.randint(10, 34)
                col = magenta if is_mag else (white_c if rng.random() < 0.24 else cyan)
                dd.rectangle([col_x, cy, col_x + 2, min(y + h - 8, cy + seg_h)], fill=rgba(col, 165))
                cy += seg_h + rng.randint(8, 24)


def build_09_cloud_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("09_cloud", "Die Cloud", "torus", W, H, seed=909, readability_darken=0.94)
    b.texture_filter = "linear"
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Deep Midnight-Void Backdrop + MMC-3D Midnight-Indigo Cyan/Magenta Circuit Decks
    void_arr = make_tile_floor_array(
        W, H, tile_size=128,
        base_color=(5, 9, 20), grout_color=(12, 24, 46),
        seed=909, grout_px=1, noise_amp=1.5, tile_var=1.0, highlight_edge=False,
    )
    b.set_floor_array(void_arr)

    cyan_line = (46, 224, 248)
    magenta_line = (236, 76, 184)
    dd = ImageDraw.Draw(b.decal_img)

    def paint_deck(x: int, y: int, w: int, h: int, seed: int, bright: float = 0.96) -> None:
        deck = build_shuffled_floor(
            w, h, KIT_DIR / "ig_tile_cloud_circuit_v2.png", seed=seed, tile_px=64,
            sat_factor=1.02, bright_factor=bright,
        )
        b.floor_img.paste(deck, (x, y))
        dd.rectangle([x, y, x + w - 1, y + h - 1], outline=(10, 18, 34, 248), width=3)
        dd.rectangle([x + 2, y + 2, x + w - 3, y + h - 3], outline=rgba(cyan_line, 185), width=2)

    def paint_bridge(x: int, y: int, w: int, h: int, axis: str, seed: int) -> None:
        bridge = build_shuffled_floor(
            w, h, KIT_DIR / "ig_tile_cloud_circuit_v2.png", seed=seed, tile_px=64,
            sat_factor=1.06, bright_factor=0.90,
        )
        b.floor_img.paste(bridge, (x, y))
        dd.rectangle([x, y, x + w - 1, y + h - 1], outline=rgba(cyan_line, 215), width=3)
        # Embedded pink-bordered binary data-stream channel down the center of the bridge!
        if axis == "h":
            sy = y + h // 2 - 44
            _paint_static_bit_stream(dd, x + 8, sy, w - 16, 88, "h", seed=seed + 10)
            b.add_animated_prop(x + 12, sy + 6, w - 24, 76, "cloud_stream_floor", color=cyan_line, color2=magenta_line, speed=1.4, extra={"axis": "h"})
        else:
            sx = x + w // 2 - 44
            _paint_static_bit_stream(dd, sx, y + 8, 88, h - 16, "v", seed=seed + 10)
            b.add_animated_prop(sx + 6, y + 12, 76, h - 24, "cloud_stream_floor", color=cyan_line, color2=magenta_line, speed=1.4, extra={"axis": "v"})

    # Continuous Outer Perimeter Catwalk Decks (zero walkable raw-void tiles!)
    paint_deck(36, 36, 1308, 124, seed=921, bright=0.86)
    paint_deck(1728, 36, 1308, 124, seed=922, bright=0.86)
    paint_deck(36, 2912, 1308, 124, seed=923, bright=0.86)
    paint_deck(1728, 2912, 1308, 124, seed=924, bright=0.86)
    paint_deck(36, 160, 124, 1184, seed=925, bright=0.86)
    paint_deck(2912, 160, 124, 1184, seed=926, bright=0.86)
    paint_deck(36, 1728, 124, 1184, seed=927, bright=0.86)
    paint_deck(2912, 1728, 124, 1184, seed=928, bright=0.86)

    # Seamless N<->S and E<->W Wide Data-Stream Bridges (384px wide centered at 1536!)
    paint_bridge(1344, 0, 384, 1024, "v", seed=931)
    paint_bridge(1344, 2048, 384, 1024, "v", seed=932)
    paint_bridge(0, 1344, 1024, 384, "h", seed=933)
    paint_bridge(2048, 1344, 1024, 384, "h", seed=934)

    # Ring Bridges linking the 4 corner island pavilions directly (320px wide)
    paint_bridge(448, 1056, 320, 960, "v", seed=935)
    paint_bridge(2304, 1056, 320, 960, "v", seed=936)
    paint_bridge(1056, 448, 960, 320, "h", seed=937)
    paint_bridge(1056, 2304, 960, 320, "h", seed=938)

    # Clean Architectural Bridge-Crossing Junction Pads (Cyan+Magenta corner brackets, zero crossing borders!)
    for jx, jy, jw, jh, js in [
        (1344, 448, 384, 320, 951),
        (1344, 2304, 384, 320, 952),
        (448, 1344, 320, 384, 953),
        (2304, 1344, 320, 384, 954),
    ]:
        j_deck = build_shuffled_floor(
            jw, jh, KIT_DIR / "ig_tile_cloud_circuit_v2.png", seed=js, tile_px=64,
            sat_factor=1.08, bright_factor=0.94,
        )
        b.floor_img.paste(j_deck, (jx, jy))
        dd.rectangle([jx + 2, jy + 2, jx + jw - 3, jy + jh - 3], fill=(0, 0, 0, 0))
        b_len = 28
        for cx_k, cy_k, dx_k, dy_k in [
            (jx + 16, jy + 16, 1, 1),
            (jx + jw - 16, jy + 16, -1, 1),
            (jx + 16, jy + jh - 16, 1, -1),
            (jx + jw - 16, jy + jh - 16, -1, -1),
        ]:
            dd.line([(cx_k, cy_k), (cx_k + dx_k * b_len, cy_k)], fill=rgba(magenta_line, 225), width=3)
            dd.line([(cx_k, cy_k), (cx_k, cy_k + dy_k * b_len)], fill=rgba(magenta_line, 225), width=3)

    # 4 Large Corner Cloud Pavilions (896x896 at 160..1056 and 2016..2912)
    islands = [(160, 160), (2016, 160), (160, 2016), (2016, 2016)]
    for idx, (ix, iy) in enumerate(islands):
        paint_deck(ix, iy, 896, 896, seed=940 + idx, bright=0.96)
        # Recessed MMC-3D Cyan+Magenta data-stream trim rectangle around each pavilion core!
        sx0, sy0, sw, sh = ix + 244, iy + 244, 408, 408
        dd.rectangle([sx0, sy0, sx0 + sw, sy0 + sh], outline=rgba(magenta_line, 210), width=3)
        dd.rectangle([sx0 + 6, sy0 + 6, sx0 + sw - 6, sy0 + sh - 6], outline=rgba(cyan_line, 155), width=2)
        # Subtle embedded floor stream accents along top/bottom of central pad
        _paint_static_bit_stream(dd, sx0 + 18, sy0 + 14, sw - 36, 32, "h", seed=960 + idx)
        _paint_static_bit_stream(dd, sx0 + 18, sy0 + sh - 46, sw - 36, 32, "h", seed=970 + idx)

    # Central Mainframe Quantum Crystal Core Plaza (1024x1024 at 1024..2048)
    paint_deck(1024, 1024, 1024, 1024, seed=948, bright=1.00)
    cx, cy = 1536, 1536
    # MMC-3D glowing cyan + magenta concentric holo-core rings
    dd.ellipse([cx - 384, cy - 384, cx + 384, cy + 384], outline=rgba(magenta_line, 210), width=4)
    dd.ellipse([cx - 280, cy - 280, cx + 280, cy + 280], outline=rgba(cyan_line, 215), width=4)
    dd.ellipse([cx - 176, cy - 176, cx + 176, cy + 176], outline=rgba(magenta_line, 165), width=2)
    for ang_deg in range(0, 360, 45):
        a = math.radians(ang_deg)
        dd.line(
            [(cx + int(math.cos(a) * 140), cy + int(math.sin(a) * 140)),
             (cx + int(math.cos(a) * 384), cy + int(math.sin(a) * 384))],
            fill=rgba(cyan_line, 155), width=2,
        )
    b.paint_light_pool(cx, cy, 320, 320, (44, 214, 248), peak_alpha=28)
    b.paint_light_pool(cx, cy, 180, 180, (236, 76, 184), peak_alpha=18)

    # ── 2) Translucent Cyan Hex-Hologram Walls (`cloud_holo`), 16 Gates & 16 Void Chasms
    wp = ThemedHybridWallPainter(
        b, KIT_DIR / "ig_tile_cloud_circuit_v2.png", theme="cloud_holo",
        cap_bright=0.84, face_bright=0.72,
    )
    WT = 36

    # Outer Torus void containment walls (wide 384px open wrap bridges, zero doubled seam gates!)
    wp.add_segmented_h(0, W, 0, WT, [(1344, 1728)], kind="glass", add_doors=False)
    wp.add_segmented_h(0, W, H - WT, WT, [(1344, 1728)], kind="glass", add_doors=False)
    wp.add_segmented_v(0, WT, H - WT, WT, [(1344, 1728)], kind="solid", add_doors=False)
    wp.add_segmented_v(W - WT, WT, H - WT, WT, [(1344, 1728)], kind="solid", add_doors=False)

    # 4 Walled Translucent Cyan Hex-Hologram Island Pavilions — 4 proximity 'cloud_gate' doors each (= 16 doors!)
    for idx, (ix, iy) in enumerate(islands):
        iw, ih = 896, 896
        mx, my = ix + iw // 2, iy + ih // 2
        gap = 128
        wp.add_segmented_h(ix, ix + iw, iy, WT, [(mx - gap, mx + gap)], kind="glass", add_doors=True, door_style="cloud_gate")
        wp.add_segmented_h(ix, ix + iw, iy + ih - WT, WT, [(mx - gap, mx + gap)], kind="glass", add_doors=True, door_style="cloud_gate")
        wp.add_segmented_v(ix, iy + WT, iy + ih - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True, door_style="cloud_gate")
        wp.add_segmented_v(ix + iw - WT, iy + WT, iy + ih - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True, door_style="cloud_gate")

    # 16 Abyss Void Chasms framed in Cyan + Magenta with live Matrix-Stream cascades
    void_cutouts = [
        (160, 1056, 288, 288), (160, 1728, 288, 288),
        (2624, 1056, 288, 288), (2624, 1728, 288, 288),
        (1056, 160, 288, 288), (1728, 160, 288, 288),
        (1056, 2624, 288, 288), (1728, 2624, 288, 288),
        (768, 1056, 256, 288), (2048, 1056, 256, 288),
        (768, 1728, 256, 288), (2048, 1728, 256, 288),
        (1056, 768, 288, 256), (1728, 768, 288, 256),
        (1056, 2048, 288, 256), (1728, 2048, 288, 256),
    ]
    for idx_v, (vx, vy, vw, vh) in enumerate(void_cutouts):
        b.low_prop_rects.append({"x": vx, "y": vy, "w": vw, "h": vh, "kind": "void_chasm"})
        dd.rectangle([vx, vy, vx + vw - 1, vy + vh - 1], fill=(4, 7, 16, 242), outline=rgba(magenta_line, 210), width=3)
        dd.rectangle([vx + 5, vy + 5, vx + vw - 6, vy + vh - 6], outline=rgba(cyan_line, 160), width=1)
        m_col = (44, 224, 248) if idx_v % 3 != 0 else (232, 78, 186)
        b.add_animated_prop(vx + 20, vy + 20, vw - 40, vh - 40, "matrix_stream", color=m_col, speed=1.55)

    # ── 3) Extract All 14 Fresh MMC-3D Hybrid-A Cloud Sprites ─────────────────
    def _unmix_holo_glow(spr: Image.Image, v_min: float = 0.0, v_max: float = 1.0, lum_lo: float = 198.0) -> Image.Image:
        """Converts pale white-backed hologram glow regions into true translucent cyan/magenta alpha."""
        import numpy as np
        arr = np.asarray(spr).copy()
        h_s, w_s, _ = arr.shape
        rgb = arr[:, :, :3].astype(np.float32)
        a_orig = arr[:, :, 3].astype(np.float32) / 255.0
        cmin = rgb.min(axis=2)
        cmax = rgb.max(axis=2)
        y0_u, y1_u = int(h_s * v_min), int(h_s * v_max)
        region = np.zeros((h_s, w_s), dtype=bool)
        region[y0_u:y1_u, :] = True
        # Target pale white-mixed glow pixels (high min-channel, modest saturation)
        pale = region & (a_orig > 0.05) & (cmin > lum_lo) & ((cmax - cmin) < 72.0)
        if np.any(pale):
            w_bg = np.clip((cmin - lum_lo) / (255.0 - lum_lo), 0.0, 0.96)
            keep_a = np.clip(1.0 - w_bg * 0.92, 0.04, 1.0)
            for ch in range(3):
                unm = (rgb[:, :, ch] - w_bg * 255.0) / np.maximum(0.18, 1.0 - w_bg)
                rgb[:, :, ch] = np.where(pale, np.clip(unm, 0.0, 255.0), rgb[:, :, ch])
            a_new = np.where(pale, a_orig * keep_a, a_orig)
            arr[:, :, :3] = rgb.astype(np.uint8)
            arr[:, :, 3] = np.clip(a_new * 255.0, 0.0, 255.0).astype(np.uint8)
        return Image.fromarray(arr, mode="RGBA")

    hero_raw = Image.open(KIT_DIR / "ig_props_cloud_v2_hero.png")
    data_core = _unmix_holo_glow(
        clear_enclosed_white_pockets(
            trim_rgba(extract_clean_rgba(hero_raw.crop((290, 28, 520, 370)), 234, 18, 0)),
            thresh=232, sat=16, keep_boxes=((0.30, 0.08, 0.70, 0.60), (0.28, 0.68, 0.72, 0.78)),
        ),
        v_min=0.18, v_max=0.66, lum_lo=210.0,
    )
    data_cloud = _unmix_holo_glow(
        clear_enclosed_white_pockets(
            trim_rgba(extract_clean_rgba(hero_raw.crop((808, 36, 1068, 366)), 234, 18, 0)),
            thresh=232, sat=16, keep_boxes=((0.08, 0.04, 0.92, 0.50), (0.22, 0.74, 0.78, 0.88)),
        ),
        v_min=0.46, v_max=0.76, lum_lo=196.0,
    )
    quarantine_pod = trim_rgba(extract_clean_rgba(hero_raw.crop((318, 404, 492, 728)), 234, 18, 0))
    server_rack_holo = trim_rgba(extract_clean_rgba(hero_raw.crop((842, 398, 1036, 734)), 234, 18, 0))

    node_raw = Image.open(KIT_DIR / "ig_props_cloud_v2_nodes.png")
    drive_cart = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(node_raw.crop((124, 72, 358, 368)), 234, 18, 0)),
        thresh=236, sat=12, keep_boxes=((0.34, 0.0, 0.88, 0.44),),
    )
    firewall_pylon = trim_rgba(extract_clean_rgba(node_raw.crop((608, 58, 736, 368)), 234, 18, 0))
    firewall_block = trim_rgba(extract_clean_rgba(node_raw.crop((950, 86, 1238, 368)), 234, 18, 0))
    data_shards = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(node_raw.crop((154, 440, 330, 690)), 234, 18, 0)),
        thresh=238, sat=10, keep_boxes=((0.10, 0.04, 0.90, 0.80),),
    )
    binary_bench = trim_rgba(extract_clean_rgba(node_raw.crop((526, 426, 818, 702)), 234, 18, 0))
    terminal_kiosk = trim_rgba(extract_clean_rgba(node_raw.crop((1004, 422, 1196, 698)), 234, 18, 0))

    dest_raw = Image.open(KIT_DIR / "ig_props_cloud_v2_dest.png")
    upload_pod = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(dest_raw.crop((362, 56, 556, 368)), 234, 18, 0)),
        thresh=238, sat=10, keep_boxes=((0.12, 0.04, 0.88, 0.36),),
    )
    packet_crate = trim_rgba(extract_clean_rgba(dest_raw.crop((748, 78, 1014, 368)), 234, 18, 0))
    recycle_bin = trim_rgba(extract_clean_rgba(dest_raw.crop((358, 406, 560, 702)), 234, 18, 0))
    admin_console = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(dest_raw.crop((728, 396, 1036, 716)), 234, 18, 0)),
        thresh=236, sat=12, keep_boxes=((0.16, 0.04, 0.88, 0.56),),
    )

    # Save runtime transparent Hybrid-A sprites for interactive destructibles
    packet_crate.save(RUNTIME_HYBRID_DIR / "cloud_circuit_cube.png", optimize=True)
    recycle_bin.save(RUNTIME_HYBRID_DIR / "cloud_gas_capsule.png", optimize=True)

    PROP_SCALE = 0.70  # 1:1 human scale vs playable characters (31x74 px = ~41 px/m)

    def place_prop(
        spr: Image.Image,
        cx_p: int,
        cy_p: int,
        target_w: int,
        collision: bool = True,
        col_inset: tuple[float, float, float, float] = (0.10, 0.24, 0.10, 0.08),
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

    def place_quantum_crystal(cx_p: int, cy_p: int, target_w: int = 166) -> None:
        box = place_prop(data_core, cx_p, cy_p, target_w=target_w, col_inset=(0.12, 0.50, 0.12, 0.06), kind="data_core")
        b.add_animated_prop(
            box[0] - 8, box[1] + int(box[3] * 0.08),
            box[2] + 16, int(box[3] * 0.62),
            "holo_crystal_orbit", color=cyan_line, color2=magenta_line, speed=1.35,
        )
        b.paint_light_pool(cx_p, cy_p + 14, int(box[2] * 1.6), int(box[2] * 1.4), cyan_line, peak_alpha=24)

    def place_holo_cloud(cx_p: int, cy_p: int, target_w: int = 136, flip_x: bool = False) -> None:
        box = place_prop(data_cloud, cx_p, cy_p, target_w=target_w, col_inset=(0.12, 0.56, 0.12, 0.06), kind="data_cloud", flip_x=flip_x)
        b.add_animated_prop(
            box[0] + int(box[2] * 0.14), box[1] + int(box[3] * 0.40),
            int(box[2] * 0.72), int(box[3] * 0.44),
            "holo_cloud_lightning", color=cyan_line, color2=(180, 250, 255), speed=1.6,
        )
        b.paint_light_pool(cx_p, cy_p + 16, int(box[2] * 1.35), int(box[2] * 1.1), cyan_line, peak_alpha=22)

    def place_quarantine_pod(cx_p: int, cy_p: int, target_w: int = 86) -> None:
        box = place_prop(quarantine_pod, cx_p, cy_p, target_w=target_w, col_inset=(0.12, 0.42, 0.12, 0.06), kind="quarantine_pod")
        b.add_animated_prop(
            box[0] + int(box[2] * 0.16), box[1] + int(box[3] * 0.24),
            max(12, int(box[2] * 0.68)), max(14, int(box[3] * 0.48)),
            "crystal_pulse", color=magenta_line, speed=1.5,
        )
        b.paint_light_pool(cx_p, cy_p + 10, int(box[2] * 1.6), int(box[2] * 1.4), magenta_line, peak_alpha=22)

    def place_holo_server(cx_p: int, cy_p: int, target_w: int = 92, flip_x: bool = False) -> None:
        box = place_prop(server_rack_holo, cx_p, cy_p, target_w=target_w, col_inset=(0.10, 0.34, 0.10, 0.06), kind="server_rack_holo", flip_x=flip_x)
        b.add_animated_prop(
            box[0] + int(box[2] * 0.20), box[1] + int(box[3] * 0.26),
            max(10, int(box[2] * 0.44)), max(14, int(box[3] * 0.44)),
            "server_rack_leds_hybrid", color=cyan_line, color2=magenta_line, speed=1.6,
        )

    def place_admin_console(cx_p: int, cy_p: int, target_w: int = 152, flip_x: bool = False) -> None:
        box = place_prop(admin_console, cx_p, cy_p, target_w=target_w, col_inset=(0.08, 0.34, 0.08, 0.08), kind="admin_console", flip_x=flip_x)
        b.add_animated_prop(
            box[0] + int(box[2] * 0.24), box[1] + int(box[3] * 0.12),
            max(14, int(box[2] * 0.52)), max(10, int(box[3] * 0.24)),
            "crash_chart", color=magenta_line, speed=1.7,
        )

    def place_pylon(cx_p: int, cy_p: int, target_w: int = 58) -> None:
        box = place_prop(firewall_pylon, cx_p, cy_p, target_w=target_w, col_inset=(0.18, 0.52, 0.18, 0.08), kind="firewall_pylon")
        b.add_animated_prop(
            box[0] + int(box[2] * 0.16), box[1] + 2,
            max(10, int(box[2] * 0.68)), max(10, int(box[3] * 0.28)),
            "beacon_404", color=magenta_line, speed=1.6,
        )

    # ── 4) CENTRAL MAINFRAME QUANTUM CRYSTAL PLAZA (1024..2048) ──────────────
    place_quantum_crystal(1536, 1528, target_w=172)
    place_holo_cloud(1204, 1208, target_w=138, flip_x=False)
    place_holo_cloud(1824, 1808, target_w=138, flip_x=True)
    place_quarantine_pod(1868, 1208, target_w=88)
    place_quarantine_pod(1204, 1844, target_w=88)

    place_holo_server(1124, 1296, target_w=92, flip_x=False)
    place_holo_server(1964, 1712, target_w=92, flip_x=True)
    place_prop(terminal_kiosk, 1748, 1216, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk")
    place_prop(terminal_kiosk, 1324, 1844, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk", flip_x=True)

    place_pylon(1328, 1132, target_w=54)
    place_pylon(1744, 1132, target_w=54)
    place_pylon(1328, 1940, target_w=54)
    place_pylon(1720, 1952, target_w=54)

    place_prop(data_shards, 1148, 1384, target_w=64, collision=False, kind="data_shards")
    place_prop(data_shards, 1856, 1536, target_w=64, collision=False, kind="data_shards", flip_x=True)
    place_prop(data_shards, 1372, 1268, target_w=60, collision=False, kind="data_shards", flip_x=True)
    place_prop(data_shards, 1700, 1796, target_w=60, collision=False, kind="data_shards")

    # ── 5) ROOM 1 · NW HOLO-CLOUD & LIGHTNING LAB PAVILION (196..1020) ───────
    place_holo_cloud(492, 588, target_w=136, flip_x=False)
    place_holo_cloud(608, 536, target_w=118, flip_x=True)
    place_holo_cloud(724, 588, target_w=136, flip_x=True)

    place_admin_console(304, 288, target_w=154, flip_x=False)
    place_admin_console(432, 288, target_w=154, flip_x=True)
    place_pylon(696, 288, target_w=54)
    place_holo_server(772, 288, target_w=92, flip_x=False)
    place_holo_server(856, 288, target_w=92, flip_x=True)
    place_holo_server(940, 288, target_w=92, flip_x=False)

    place_prop(terminal_kiosk, 280, 764, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk")
    place_prop(drive_cart, 288, 904, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart")
    place_prop(drive_cart, 396, 904, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart", flip_x=True)
    place_pylon(696, 904, target_w=54)
    place_prop(firewall_block, 816, 944, target_w=144, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block")
    place_prop(firewall_block, 936, 944, target_w=144, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block", flip_x=True)
    place_prop(data_shards, 608, 720, target_w=64, collision=False, kind="data_shards")
    place_prop(data_shards, 924, 764, target_w=60, collision=False, kind="data_shards", flip_x=True)

    # ── 6) ROOM 2 · NE MAGENTA FIREWALL & QUARANTINE VAULT (2052..2876, 196..1020)
    place_quarantine_pod(2368, 592, target_w=92)
    place_quarantine_pod(2464, 592, target_w=98)
    place_quarantine_pod(2560, 592, target_w=92)

    place_prop(firewall_block, 2180, 292, target_w=148, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block")
    place_prop(firewall_block, 2312, 292, target_w=148, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block", flip_x=True)
    place_holo_server(2580, 292, target_w=92, flip_x=False)
    place_holo_server(2664, 292, target_w=92, flip_x=True)
    place_holo_server(2748, 292, target_w=92, flip_x=False)
    place_holo_server(2832, 292, target_w=92, flip_x=True)

    place_prop(drive_cart, 2176, 764, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart")
    place_prop(upload_pod, 2172, 904, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod")
    place_prop(upload_pod, 2268, 904, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod", flip_x=True)
    place_pylon(2364, 904, target_w=54)
    place_pylon(2624, 904, target_w=54)
    place_prop(terminal_kiosk, 2728, 904, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk")
    place_prop(terminal_kiosk, 2820, 904, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk", flip_x=True)
    place_prop(data_shards, 2664, 596, target_w=64, collision=False, kind="data_shards")
    place_prop(data_shards, 2268, 596, target_w=60, collision=False, kind="data_shards", flip_x=True)

    # ── 7) ROOM 3 · SW VIRTUAL LOUNGE & TERMINAL DECK (196..1020, 2052..2876) ─
    place_holo_cloud(536, 2404, target_w=138, flip_x=False)
    place_holo_cloud(680, 2404, target_w=138, flip_x=True)
    place_prop(binary_bench, 444, 2556, target_w=118, col_inset=(0.08, 0.30, 0.08, 0.08), kind="binary_bench")
    place_prop(binary_bench, 608, 2556, target_w=118, col_inset=(0.08, 0.30, 0.08, 0.08), kind="binary_bench", flip_x=True)
    place_prop(binary_bench, 772, 2556, target_w=118, col_inset=(0.08, 0.30, 0.08, 0.08), kind="binary_bench")

    place_prop(drive_cart, 288, 2172, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart", flip_x=True)
    place_prop(drive_cart, 396, 2172, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart")
    place_prop(upload_pod, 816, 2172, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod")
    place_prop(upload_pod, 912, 2172, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod", flip_x=True)

    place_prop(terminal_kiosk, 280, 2768, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk", flip_x=True)
    place_prop(terminal_kiosk, 368, 2768, target_w=78, col_inset=(0.12, 0.36, 0.12, 0.08), kind="terminal_kiosk")
    place_pylon(456, 2768, target_w=54)
    place_pylon(676, 2768, target_w=54)
    place_holo_server(764, 2768, target_w=92, flip_x=False)
    place_holo_server(852, 2768, target_w=92, flip_x=True)
    place_holo_server(940, 2768, target_w=92, flip_x=False)
    place_prop(data_shards, 608, 2656, target_w=62, collision=False, kind="data_shards")
    place_prop(data_shards, 288, 2324, target_w=60, collision=False, kind="data_shards", flip_x=True)

    # ── 8) ROOM 4 · SE MAINFRAME CLUSTER & UPLOAD HUB (2052..2876, 2052..2876)
    place_quantum_crystal(2464, 2456, target_w=146)
    place_holo_server(2152, 2172, target_w=92, flip_x=False)
    place_holo_server(2236, 2172, target_w=92, flip_x=True)
    place_holo_server(2320, 2172, target_w=92, flip_x=False)
    place_quarantine_pod(2720, 2176, target_w=88)
    place_quarantine_pod(2812, 2176, target_w=88)

    place_prop(firewall_block, 2176, 2348, target_w=138, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block")
    place_prop(firewall_block, 2752, 2348, target_w=138, col_inset=(0.06, 0.36, 0.06, 0.08), kind="firewall_block", flip_x=True)
    place_prop(upload_pod, 2176, 2600, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod")
    place_prop(upload_pod, 2784, 2600, target_w=84, col_inset=(0.12, 0.36, 0.12, 0.08), kind="upload_pod", flip_x=True)

    place_admin_console(2204, 2772, target_w=154, flip_x=True)
    place_admin_console(2332, 2772, target_w=154, flip_x=False)
    place_prop(drive_cart, 2700, 2772, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart")
    place_prop(drive_cart, 2808, 2772, target_w=108, col_inset=(0.10, 0.34, 0.10, 0.08), kind="drive_cart", flip_x=True)
    place_prop(data_shards, 2600, 2776, target_w=64, collision=False, kind="data_shards", flip_x=True)
    place_prop(data_shards, 2464, 2644, target_w=60, collision=False, kind="data_shards")

    # ── 9) Interactive Destructible Specials (1:1 Player Scale!)
    b.destructible_slots.append({"x": 1136, "y": 1448, "kind": "circuit_cube", "tex": f"{RES_HYBRID_PREFIX}/cloud_circuit_cube.png", "size": 52.0})
    b.destructible_slots.append({"x": 1936, "y": 1448, "kind": "circuit_cube", "tex": f"{RES_HYBRID_PREFIX}/cloud_circuit_cube.png", "size": 52.0})
    b.destructible_slots.append({"x": 1136, "y": 1624, "kind": "recycle_bin", "tex": f"{RES_HYBRID_PREFIX}/cloud_gas_capsule.png", "size": 50.0})
    b.destructible_slots.append({"x": 1936, "y": 1624, "kind": "recycle_bin", "tex": f"{RES_HYBRID_PREFIX}/cloud_gas_capsule.png", "size": 50.0})

    b.player_spawn = (1536, 1240)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 09_cloud WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_09_cloud_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 09_cloud Hybrid-A (MMC-3D v2) generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} anims={len(res['animated_props'])} "
        f"| flow_unreach={unreach_n} | validation={res['validation']}"
    )

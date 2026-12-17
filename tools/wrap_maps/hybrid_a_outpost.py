"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 7 (07_fleshtek_outpost).

100% faithful to MMC (3D) FleshTek Außenstelle (commit 89a3ac6fd / 2026-12-14):
- Saturated crimson organic/Giger flesh walls (`theme='outpost_flesh'`, ribbed crimson crown,
  wet tendon highlights, no flat grey metal cap) + 16 cyan-viewport 'bio_bulkhead' airlocks
- Dual MMC-3D floors: cracked dirty olive-khaki ceramic lab tiles (`ig_tile_outpost_lab_v2.png`)
  and deep saturated crimson muscular flesh-vein tissue (`ig_tile_outpost_flesh_v2.png`)
  layered with bubbly chartreuse-green slime puddles & crimson blood smears
- 5 distinct walled bunker/lab zones:
  1. Central Brood-Mother Hive Chamber (brood_mother altar + 1 calibrated CRT flicker quad!)
  2. NW Cyan Stasis Cylinder & Control Lab Wing (triple glowing cyan stasis tanks + chem shelf)
  3. NE Crimson Infestation Hatchery (flesh-vein floor + triple stasis tanks + egg nests)
  4. SW Quarantine Bunk & Flesh Storage Tile Room (double-tier flesh bunks + toxic drums)
  5. SE Control & Specimen Archive Wing (curved 3-monitor console + specimen jar shelf)
- Live animations: central incubator_pit brood core, 6 bio_stasis_bubble cyan cylinders,
  EXACTLY 1 calibrated crt_flicker quad (preserves 27-quad test invariant!), 6 bio_vein
  corruption-reactive breaches, 3 tentacle_writhe masses, 2 control station server_leds
"""

from __future__ import annotations

import math
import random
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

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
from render_lib import ASSETS_DIR, WrapMapBuilder, rgba

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "07_fleshtek_outpost"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_07_fleshtek_outpost"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_07_fleshtek_outpost"


def _paint_slime_puddle(
    decal_img: Image.Image,
    cx: int,
    cy: int,
    rx: int,
    ry: int,
    seed: int,
    is_blood: bool = False,
) -> None:
    """Paints a comic-inked organic MMC-3D chartreuse-green slime pool or dark crimson blood stain."""
    rng = random.Random(seed)
    pad = max(rx, ry) + 36
    W, H = decal_img.size
    layer = Image.new("RGBA", (pad * 2, pad * 2), (0, 0, 0, 0))
    d = ImageDraw.Draw(layer)
    oc = pad

    if is_blood:
        rim_c = (44, 6, 10, 190)
        outer_c = (86, 14, 18, 186)
        mid_c = (122, 20, 24, 202)
        hi_c = (176, 44, 46, 138)
    else:
        rim_c = (42, 60, 14, 210)
        outer_c = (114, 158, 36, 198)
        mid_c = (172, 220, 56, 214)
        hi_c = (232, 250, 132, 185)

    lobes: list[tuple[int, int, int, int]] = []
    for _ in range(7):
        ox = int(rng.uniform(-rx * 0.44, rx * 0.44))
        oy = int(rng.uniform(-ry * 0.44, ry * 0.44))
        lrx = int(rx * rng.uniform(0.38, 0.72))
        lry = int(ry * rng.uniform(0.38, 0.72))
        lobes.append((ox, oy, lrx, lry))

    # Crisp dark comic-ink outer rim (2px wider than lobes)
    for ox, oy, lrx, lry in lobes:
        d.ellipse([oc + ox - lrx - 2, oc + oy - lry - 2, oc + ox + lrx + 2, oc + oy + lry + 2], fill=rim_c)
    for ox, oy, lrx, lry in lobes:
        d.ellipse([oc + ox - lrx, oc + oy - lry, oc + ox + lrx, oc + oy + lry], fill=outer_c)

    # Brighter translucent inner core
    for _ in range(5):
        ox = int(rng.uniform(-rx * 0.28, rx * 0.28))
        oy = int(rng.uniform(-ry * 0.28, ry * 0.28))
        lrx = int(rx * rng.uniform(0.22, 0.46))
        lry = int(ry * rng.uniform(0.22, 0.46))
        d.ellipse([oc + ox - lrx, oc + oy - lry, oc + ox + lrx, oc + oy + lry], fill=mid_c)

    # Detached comic-inked droplets
    for _ in range(5):
        ang = rng.uniform(0.0, math.tau)
        dist = rng.uniform(0.88, 1.24)
        dx = int(math.cos(ang) * rx * dist)
        dy = int(math.sin(ang) * ry * dist)
        dr = rng.randint(4, 8)
        d.ellipse([oc + dx - dr - 1, oc + dy - dr - 1, oc + dx + dr + 1, oc + dy + dr + 1], fill=rim_c)
        d.ellipse([oc + dx - dr, oc + dy - dr, oc + dx + dr, oc + dy + dr], fill=outer_c)

    if not is_blood:
        for _ in range(7):
            bx = oc + int(rng.uniform(-rx * 0.42, rx * 0.42))
            by = oc + int(rng.uniform(-ry * 0.42, ry * 0.42))
            br = rng.randint(3, 7)
            d.ellipse([bx - br, by - br, bx + br, by + br], fill=hi_c, outline=rim_c, width=1)
            d.point((bx - max(1, br // 3), by - max(1, br // 3)), fill=(248, 255, 210, 228))
    else:
        for _ in range(3):
            bx = oc + int(rng.uniform(-rx * 0.3, rx * 0.3))
            by = oc + int(rng.uniform(-ry * 0.3, ry * 0.3))
            d.ellipse([bx - 6, by - 4, bx + 6, by + 4], fill=hi_c)

    px, py = cx - oc, cy - oc
    if 0 <= px and 0 <= py and px + pad * 2 <= W and py + pad * 2 <= H:
        decal_img.alpha_composite(layer, (px, py))


def _paste_organic_flesh_zone(
    floor_img: Image.Image,
    flesh_src: Image.Image,
    x0: int,
    y0: int,
    w: int,
    h: int,
    seed: int,
    margin: int = 20,
    blob: bool = False,
) -> None:
    """Blends a deep crimson flesh-vein floor zone (full room or irregular creeping organic blob)."""
    rng = random.Random(seed)
    mask = Image.new("L", (w, h), 0)
    md = ImageDraw.Draw(mask)
    if blob:
        # Irregular organic multi-lobe creeping flesh growth (never boxy!)
        cx_b, cy_b = w // 2, h // 2
        for _ in range(11):
            ang = rng.uniform(0.0, math.tau)
            dist = rng.uniform(0.0, 0.30)
            ox = cx_b + int(math.cos(ang) * w * dist)
            oy = cy_b + int(math.sin(ang) * h * dist)
            rx = int(w * rng.uniform(0.18, 0.32))
            ry = int(h * rng.uniform(0.18, 0.32))
            md.ellipse([ox - rx, oy - ry, ox + rx, oy + ry], fill=245)
        mask = mask.filter(ImageFilter.GaussianBlur(radius=6))
    else:
        md.rounded_rectangle([margin, margin, w - margin, h - margin], radius=32, fill=248)
        for sx in range(margin, w - margin, 36):
            r1 = rng.randint(18, 32)
            r2 = rng.randint(18, 32)
            md.ellipse([sx - r1, margin - r1 // 2, sx + r1, margin + r1], fill=245)
            md.ellipse([sx - r2, h - margin - r2, sx + r2, h - margin + r2 // 2], fill=245)
        for sy in range(margin, h - margin, 36):
            r1 = rng.randint(18, 32)
            r2 = rng.randint(18, 32)
            md.ellipse([margin - r1 // 2, sy - r1, margin + r1, sy + r1], fill=245)
            md.ellipse([w - margin - r2, sy - r2, w - margin + r2 // 2, sy + r2], fill=245)
        mask = mask.filter(ImageFilter.GaussianBlur(radius=4))

    crop = flesh_src.crop((x0, y0, x0 + w, y0 + h)).convert("RGBA")
    crop.putalpha(mask)
    floor_img.alpha_composite(crop, (x0, y0))


def build_07_fleshtek_outpost_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("07_fleshtek_outpost", "FleshTek Außenstelle", "torus", W, H, seed=707, readability_darken=0.92)
    b.texture_filter = "linear"
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Dual MMC-3D Floors: Cracked Dirty Olive Lab Tiles + Crimson Flesh Tissue ─
    lab_floor = build_shuffled_floor(
        W, H, KIT_DIR / "ig_tile_outpost_lab_v2.png", seed=707, tile_px=64,
        sat_factor=0.96, bright_factor=0.76,
    )
    b.floor_img = lab_floor.convert("RGBA")

    # Tile the seamless crimson organic flesh tissue across full map size for cropping zones
    flesh_tile = Image.open(KIT_DIR / "ig_tile_outpost_flesh_v2.png").convert("RGB").resize((256, 256), Image.Resampling.LANCZOS)
    flesh_full = Image.new("RGB", (W, H), (56, 12, 16))
    for fy in range(0, H, 256):
        for fx in range(0, W, 256):
            flesh_full.paste(flesh_tile, (fx, fy))
    # Darken slightly for crisp ARPG figure-ground contrast with Klaus & glowing slime
    flesh_floor_tex = ImageEnhance.Brightness(flesh_full).enhance(0.56)

    # Organic crimson flesh-infested floor zones (Central Brood Chamber + NE Hatchery + irregular creeping blobs)
    _paste_organic_flesh_zone(b.floor_img, flesh_floor_tex, 1064, 1064, 944, 944, seed=711, margin=12, blob=False)
    _paste_organic_flesh_zone(b.floor_img, flesh_floor_tex, 2168, 44, 860, 860, seed=712, margin=14, blob=False)
    _paste_organic_flesh_zone(b.floor_img, flesh_floor_tex, 380, 220, 480, 420, seed=713, blob=True)
    _paste_organic_flesh_zone(b.floor_img, flesh_floor_tex, 500, 2560, 400, 400, seed=714, blob=True)
    _paste_organic_flesh_zone(b.floor_img, flesh_floor_tex, 2480, 2520, 480, 440, seed=715, blob=True)

    # ── 2) Bubbly Chartreuse Slime Puddles, Crimson Blood Stains & Floor Drains ─
    slime_pools = [
        # Central Brood Chamber
        (1340, 1480, 96, 68, False),
        (1748, 1596, 102, 72, False),
        (1536, 1780, 88, 58, False),
        (1440, 1340, 68, 52, True),
        (1688, 1380, 64, 48, True),
        # NW Cyan Stasis Lab Wing
        (320, 560, 86, 62, False),
        (680, 420, 74, 54, False),
        (540, 648, 62, 46, True),
        # NE Crimson Infestation Hatchery
        (2380, 360, 98, 70, False),
        (2760, 540, 92, 66, False),
        (2460, 680, 76, 56, False),
        # SW Quarantine Bunk Room
        (468, 2568, 92, 64, False),
        (280, 2640, 66, 48, True),
        (680, 2630, 74, 52, True),
        # SE Control & Specimen Archive Wing
        (2540, 2540, 94, 66, False),
        (2320, 2620, 62, 46, True),
        # Main Open Corridors (clear of vents!)
        (1240, 480, 84, 58, False),
        (1820, 2580, 86, 60, False),
        (388, 1380, 86, 60, False),
        (2710, 1680, 90, 62, False),
    ]
    for idx, (px, py, rx, ry, is_b) in enumerate(slime_pools):
        _paint_slime_puddle(b.decal_img, px, py, rx, ry, seed=730 + idx, is_blood=is_b)
        if not is_b:
            b.paint_light_pool(px, py, rx * 2, ry * 2, (168, 232, 56), peak_alpha=18)

    # Organic floor vents & glowing bio-vein nodes in corridors + chambers
    dd = ImageDraw.Draw(b.decal_img)
    for gx, gy in [(1536, 512), (1536, 2560), (512, 1536), (2560, 1536)]:
        dd.rectangle([gx - 46, gy - 38, gx + 46, gy + 38], fill=(22, 24, 22, 232), outline=(14, 16, 18, 255), width=3)
        for sx in range(gx - 34, gx + 38, 12):
            dd.rectangle([sx, gy - 26, sx + 5, gy + 26], fill=(42, 46, 42, 225))

    # 6 Corruption-reactive bio_vein organic outbreaks (4 flanking central chamber + 2 wings)
    breach_coords = [
        (984, 984), (2088, 984), (984, 2088), (2088, 2088),
        (472, 740), (2600, 2600),
    ]
    for bx, by in breach_coords:
        b.draw_organic_breach(
            bx, by, radius=74,
            vein_col=(186, 32, 42), slime_col=(154, 212, 46),
        )
        b.add_animated_prop(
            bx - 64, by - 64, 128, 128, "bio_vein",
            color=(212, 42, 52), color2=(162, 224, 52), speed=1.35,
        )

    # ── 3) Saturated Crimson Organic/Giger Walls & 16 Cyan-Viewport Bio-Bulkheads
    wp = ThemedHybridWallPainter(
        b, KIT_DIR / "ig_tile_outpost_flesh_v2.png", theme="outpost_flesh",
        cap_bright=0.92, face_bright=0.72,
    )
    WT = 48

    # Outer Torus Organic Perimeter Walls (wide 416px open wrap passages, zero doubled seam doors!)
    wp.add_segmented_h(0, W, 0, WT, [(1328, 1744)], kind="solid", add_doors=False)
    wp.add_segmented_h(0, W, H - WT, WT, [(1328, 1744)], kind="solid", add_doors=False)
    wp.add_segmented_v(0, WT, H - WT, WT, [(1328, 1744)], kind="solid", add_doors=False)
    wp.add_segmented_v(W - WT, WT, H - WT, WT, [(1328, 1744)], kind="solid", add_doors=False)

    # Room 0: Central Brood-Mother Hive Chamber (1024..2048, 1024..2048) — 4 Bio-Bulkheads
    wp.add_segmented_h(1024, 2048, 1024, WT, [(1392, 1680)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_h(1024, 2048, 2000, WT, [(1392, 1680)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(1024, 1072, 2000, WT, [(1392, 1680)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(2000, 1072, 2000, WT, [(1392, 1680)], kind="solid", add_doors=True, door_style="bio_bulkhead")

    # 4 Corner Walled Bunker Zones (0..944 / 2128..3072) — 3 Bio-Bulkheads each (= 12 + 4 = 16 total!)
    WT_I = 44
    # Room 1: NW Stasis & Lab Wing
    wp.add_segmented_h(WT, 944, 900, WT_I, [(216, 408), (616, 808)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(900, WT, 900, WT_I, [(384, 592)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    # Room 2: NE Crimson Infestation Hatchery
    wp.add_segmented_h(2128, W - WT, 900, WT_I, [(2264, 2456), (2664, 2856)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(2128, WT, 900, WT_I, [(384, 592)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    # Room 3: SW Quarantine Bunk & Flesh Storage Room
    wp.add_segmented_h(WT, 944, 2128, WT_I, [(216, 408), (616, 808)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(900, 2172, H - WT, WT_I, [(2480, 2688)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    # Room 4: SE Control & Specimen Archive Wing
    wp.add_segmented_h(2128, W - WT, 2128, WT_I, [(2264, 2456), (2664, 2856)], kind="solid", add_doors=True, door_style="bio_bulkhead")
    wp.add_segmented_v(2128, 2172, H - WT, WT_I, [(2480, 2688)], kind="solid", add_doors=True, door_style="bio_bulkhead")

    # ── 4) Extract All 10 Fresh MMC-3D Hybrid-A Outpost Sprites ───────────────
    core_raw = Image.open(KIT_DIR / "ig_props_outpost_v2_core.png")
    stasis_cluster = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(core_raw.crop((195, 42, 552, 384)), 232, 20, 0)),
        thresh=232, sat=14, keep_boxes=((0.14, 0.14, 0.86, 0.72),),
    )
    brood_mother = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(core_raw.crop((756, 34, 1188, 386)), 232, 20, 0)),
        thresh=230, sat=16,
    )
    control_station = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(core_raw.crop((160, 434, 560, 734)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.06, 0.0, 0.92, 0.56),),
    )
    bunk_flesh_rack = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(core_raw.crop((822, 370, 1138, 734)), 232, 20, 0)),
        thresh=232, sat=16,
    )

    det_raw = Image.open(KIT_DIR / "ig_props_outpost_v2_details.png")
    slime_crate = trim_rgba(extract_clean_rgba(det_raw.crop((112, 78, 380, 362)), 232, 20, 0))
    chem_shelf = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((546, 48, 800, 380)), 232, 20, 0)),
        thresh=232, sat=16,
    )
    infested_bench = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((938, 76, 1256, 370)), 232, 20, 0)),
        thresh=232, sat=16, keep_boxes=((0.24, 0.04, 0.72, 0.44),),
    )
    egg_cluster = trim_rgba(extract_clean_rgba(det_raw.crop((84, 442, 412, 702)), 232, 20, 0))
    flesh_mass = clear_enclosed_white_pockets(
        trim_rgba(extract_clean_rgba(det_raw.crop((496, 474, 850, 698)), 232, 20, 0)),
        thresh=230, sat=16,
    )
    toxic_drums = trim_rgba(extract_clean_rgba(det_raw.crop((960, 432, 1246, 700)), 232, 20, 0))

    # Extract clean runtime Hybrid-A sprites for interactive destructibles
    outpost_bio_bin_dest = trim_rgba(extract_clean_rgba(det_raw.crop((1124, 530, 1246, 700)), 232, 20, 0))
    slime_crate.save(RUNTIME_HYBRID_DIR / "outpost_dna_monitor.png", optimize=True)
    outpost_bio_bin_dest.save(RUNTIME_HYBRID_DIR / "outpost_bio_bin.png", optimize=True)

    PROP_SCALE = 0.66  # 1:1 human scale vs playable characters (31x74 px = ~41 px/m)

    def place_prop(
        spr: Image.Image,
        cx_p: int,
        cy_p: int,
        target_w: int,
        collision: bool = True,
        col_inset: tuple[float, float, float, float] = (0.10, 0.24, 0.10, 0.08),
        kind: str = "prop",
        flip_x: bool = False,
        shadow_offset: tuple[int, int] = (3, 5),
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

    def place_stasis_cluster(cx_p: int, cy_p: int, target_w: int = 212, flip_x: bool = False) -> None:
        box = place_prop(
            stasis_cluster, cx_p, cy_p, target_w=target_w,
            col_inset=(0.10, 0.26, 0.10, 0.08), kind="stasis_tank_cluster", flip_x=flip_x,
        )
        # 3 live bubbling cyan stasis cylinders!
        for u0, v0 in ((0.22, 0.22), (0.44, 0.34), (0.64, 0.22)):
            u_eff = (1.0 - u0 - 0.14) if flip_x else u0
            b.add_animated_prop(
                box[0] + int(box[2] * u_eff), box[1] + int(box[3] * v0),
                max(10, int(box[2] * 0.14)), max(14, int(box[3] * 0.36)),
                "bio_stasis_bubble", color=(48, 232, 224), speed=1.4,
            )
        b.paint_light_pool(cx_p, cy_p + 8, int(box[2] * 1.45), int(box[2] * 1.2), (44, 226, 218), peak_alpha=30)

    def place_control(cx_p: int, cy_p: int, target_w: int = 196, flip_x: bool = False) -> None:
        box = place_prop(
            control_station, cx_p, cy_p, target_w=target_w,
            col_inset=(0.08, 0.24, 0.08, 0.08), kind="control_station", flip_x=flip_x,
        )
        b.add_animated_prop(
            box[0] + int(box[2] * 0.22), box[1] + int(box[3] * 0.16),
            max(16, int(box[2] * 0.56)), 10,
            "server_leds", color=(56, 232, 238), color2=(168, 228, 62), speed=1.9,
        )

    def place_flesh_mass(cx_p: int, cy_p: int, target_w: int = 128, animated: bool = True, flip_x: bool = False) -> None:
        box = place_prop(
            flesh_mass, cx_p, cy_p, target_w=target_w,
            col_inset=(0.14, 0.28, 0.14, 0.10), kind="flesh_mass", flip_x=flip_x,
        )
        if animated:
            b.add_animated_prop(
                box[0] + int(box[2] * 0.16), box[1] + int(box[3] * 0.18),
                int(box[2] * 0.68), int(box[3] * 0.64),
                "tentacle_writhe", color=(188, 34, 44), color2=(198, 234, 72), speed=1.35,
            )

    # ── 5) ROOM 0 · CENTRAL BROOD-MOTHER HIVE CHAMBER (1072..2000) ───────────
    bm_box = place_prop(
        brood_mother, 1536, 1536, target_w=280,
        col_inset=(0.14, 0.24, 0.14, 0.12), kind="brood_mother",
    )
    b.add_animated_prop(
        bm_box[0] + int(bm_box[2] * 0.30), bm_box[1] + int(bm_box[3] * 0.42),
        int(bm_box[2] * 0.40), int(bm_box[3] * 0.34),
        "incubator_pit", color=(158, 228, 52), color2=(218, 250, 128), speed=1.45,
    )
    b.paint_light_pool(1536, 1546, 240, 210, (164, 232, 54), peak_alpha=26)

    # NW Infected CRT Lab Desk — EXACTLY ONE calibrated 'crt_flicker' quad (preserves 27-quad test invariant!)
    crt_box = place_prop(
        infested_bench, 1208, 1212, target_w=162,
        col_inset=(0.08, 0.24, 0.08, 0.08), kind="infested_bench",
    )
    qx0 = crt_box[0] + int(crt_box[2] * 0.46)
    qy0 = crt_box[1] + int(crt_box[3] * 0.12)
    qx1 = crt_box[0] + int(crt_box[2] * 0.64)
    qy1 = crt_box[1] + int(crt_box[3] * 0.34)
    b.add_animated_prop(
        qx0, qy0, qx1 - qx0, qy1 - qy0, "crt_flicker",
        color=(72, 234, 212), speed=2.1,
        extra={"quad": [[qx0, qy0 + 2], [qx1, qy0], [qx1, qy1 - 2], [qx0, qy1]]},
    )
    b.paint_light_pool((qx0 + qx1) // 2, (qy0 + qy1) // 2 + 10, 88, 72, (68, 226, 208), peak_alpha=18)

    # Central Chamber corners & organic hive clutter
    place_prop(chem_shelf, 1148, 1324, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf")
    place_prop(slime_crate, 1872, 1196, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_prop(slime_crate, 1776, 1196, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_flesh_mass(1892, 1316, target_w=128, animated=False, flip_x=True)

    place_prop(slime_crate, 1200, 1868, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_prop(toxic_drums, 1304, 1872, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_flesh_mass(1168, 1744, target_w=128, animated=False)

    place_prop(toxic_drums, 1876, 1864, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_prop(slime_crate, 1768, 1872, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_control(1848, 1748, target_w=192, flip_x=True)

    place_prop(egg_cluster, 1364, 1684, target_w=106, collision=False, kind="egg_cluster")
    place_prop(egg_cluster, 1712, 1404, target_w=102, collision=False, kind="egg_cluster", flip_x=True)
    place_prop(egg_cluster, 1368, 1388, target_w=96, collision=False, kind="egg_cluster", flip_x=True)
    place_prop(egg_cluster, 1704, 1684, target_w=96, collision=False, kind="egg_cluster")

    # ── 6) ROOM 1 · NW CYAN STASIS CYLINDER & LAB WING (48..900, 48..900) ────
    place_stasis_cluster(340, 464, target_w=212, flip_x=False)
    place_stasis_cluster(624, 464, target_w=212, flip_x=True)
    place_prop(chem_shelf, 156, 176, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf")
    place_prop(chem_shelf, 256, 176, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf", flip_x=True)
    place_prop(infested_bench, 476, 176, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="infested_bench", flip_x=True)
    place_control(716, 176, target_w=192, flip_x=False)
    place_prop(toxic_drums, 156, 560, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_prop(slime_crate, 156, 744, target_w=106, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_prop(slime_crate, 256, 748, target_w=106, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_prop(egg_cluster, 512, 748, target_w=104, collision=False, kind="egg_cluster")
    place_prop(egg_cluster, 748, 744, target_w=112, collision=False, kind="egg_cluster", flip_x=True)

    # ── 7) ROOM 2 · NE CRIMSON INFESTATION HATCHERY (2172..3024, 48..900) ────
    place_stasis_cluster(2452, 464, target_w=212, flip_x=True)
    place_stasis_cluster(2736, 464, target_w=212, flip_x=False)
    place_flesh_mass(2288, 184, target_w=134, animated=True)
    place_prop(bunk_flesh_rack, 2588, 184, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="bunk_flesh_rack")
    place_prop(egg_cluster, 2884, 184, target_w=116, collision=False, kind="egg_cluster", flip_x=True)
    place_flesh_mass(2896, 336, target_w=124, animated=False, flip_x=True)
    place_prop(slime_crate, 2292, 748, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_prop(slime_crate, 2392, 748, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_prop(egg_cluster, 2568, 748, target_w=106, collision=False, kind="egg_cluster")
    place_prop(toxic_drums, 2888, 744, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_prop(toxic_drums, 2888, 608, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums", flip_x=True)

    # ── 8) ROOM 3 · SW QUARANTINE BUNK & FLESH STORAGE ROOM (48..900, 2172..3024)
    place_prop(bunk_flesh_rack, 212, 2336, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="bunk_flesh_rack")
    place_prop(bunk_flesh_rack, 468, 2336, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="bunk_flesh_rack", flip_x=True)
    place_prop(bunk_flesh_rack, 724, 2336, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="bunk_flesh_rack")
    place_prop(chem_shelf, 156, 2580, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf")
    place_prop(egg_cluster, 340, 2600, target_w=104, collision=False, kind="egg_cluster")
    place_flesh_mass(748, 2612, target_w=126, animated=False, flip_x=True)
    place_prop(toxic_drums, 184, 2864, target_w=128, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_prop(toxic_drums, 296, 2864, target_w=128, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums", flip_x=True)
    place_prop(slime_crate, 464, 2868, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_prop(slime_crate, 568, 2868, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_flesh_mass(764, 2860, target_w=132, animated=True, flip_x=True)

    # ── 9) ROOM 4 · SE CONTROL & SPECIMEN ARCHIVE WING (2172..3024, 2172..3024)
    place_control(2360, 2336, target_w=192, flip_x=True)
    place_control(2620, 2336, target_w=192, flip_x=False)
    place_prop(chem_shelf, 2876, 2324, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf", flip_x=True)
    place_prop(chem_shelf, 2876, 2480, target_w=114, col_inset=(0.10, 0.28, 0.10, 0.08), kind="chem_shelf")
    place_prop(infested_bench, 2332, 2600, target_w=162, col_inset=(0.08, 0.24, 0.08, 0.08), kind="infested_bench")
    place_prop(egg_cluster, 2620, 2604, target_w=106, collision=False, kind="egg_cluster", flip_x=True)
    place_prop(slime_crate, 2292, 2864, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate")
    place_prop(slime_crate, 2396, 2864, target_w=108, col_inset=(0.08, 0.22, 0.08, 0.08), kind="slime_crate", flip_x=True)
    place_prop(toxic_drums, 2536, 2864, target_w=126, col_inset=(0.10, 0.24, 0.10, 0.08), kind="toxic_drums")
    place_prop(egg_cluster, 2692, 2868, target_w=112, collision=False, kind="egg_cluster")
    place_flesh_mass(2872, 2856, target_w=130, animated=True)

    # ── 10) Interactive Destructible Specials (Corridor Wall-Backed & 1:1 Scale!) ─
    b.destructible_slots.append({"x": 1184, "y": 968, "kind": "bio_bin", "tex": f"{RES_HYBRID_PREFIX}/outpost_bio_bin.png", "size": 48.0})
    b.destructible_slots.append({"x": 1888, "y": 968, "kind": "slime_crate", "tex": f"{RES_HYBRID_PREFIX}/outpost_dna_monitor.png", "size": 54.0})
    b.destructible_slots.append({"x": 1184, "y": 2104, "kind": "slime_crate", "tex": f"{RES_HYBRID_PREFIX}/outpost_dna_monitor.png", "size": 54.0})
    b.destructible_slots.append({"x": 1888, "y": 2104, "kind": "bio_bin", "tex": f"{RES_HYBRID_PREFIX}/outpost_bio_bin.png", "size": 48.0})

    b.player_spawn = (1536, 1216)
    res = b.export()
    unreach_n, unreach_pts = check_wrap_flow_field(res)
    if unreach_n > 0:
        print(f"[WARN] 07_fleshtek_outpost WrapFlowField unreachable cells = {unreach_n}: {unreach_pts[:8]}")
    return res


if __name__ == "__main__":
    res = build_07_fleshtek_outpost_hybrid_a()
    unreach_n, _ = check_wrap_flow_field(res)
    print(
        f"[OK] 07_fleshtek_outpost Hybrid-A (MMC-3D v2) generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} anims={len(res['animated_props'])} "
        f"| flow_unreach={unreach_n} | validation={res['validation']}"
    )

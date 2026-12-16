"""Wrap-around map builders for MMC2D Biomes 6 through 9 (polished pixel-art & exact geometry)."""

from __future__ import annotations

import math
import random
import numpy as np
from PIL import ImageDraw

from render_lib import (
    WrapMapBuilder,
    make_parquet_array,
    make_tile_floor_array,
    make_tiled_noise,
    mul_rgb,
    rgba,
)


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 6 — FLESHTEK LABOR (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_06_fleshtek() -> dict:
    W, H = 3072, 3072
    b = WrapMapBuilder("06_fleshtek", "FleshTek Labor", "torus", W, H, seed=606, readability_darken=0.78)

    lab_arr = make_tile_floor_array(
        W, H, tile_size=64,
        base_color=(156, 168, 174), grout_color=(104, 122, 130),
        seed=606, grout_px=2, noise_amp=3.0, tile_var=3.0,
    )
    b.set_floor_array(lab_arr)

    dd = ImageDraw.Draw(b.decal_img)
    cyan_seam = (68, 218, 232)
    for gx in (1356, 1716):
        dd.line([(gx, 0), (gx, H)], fill=rgba(cyan_seam, 185), width=4)
    for gy in (1356, 1716):
        dd.line([(0, gy), (W, gy)], fill=rgba(cyan_seam, 185), width=4)
    for gx, gy in [(1120, 1120), (1952, 1120), (1120, 1952), (1952, 1952), (1536, 980), (1536, 2092)]:
        dd.rectangle([gx - 38, gy - 30, gx + 38, gy + 30], fill=(72, 82, 88, 235), outline=(42, 48, 54, 255), width=2)
        for sy in range(gy - 22, gy + 24, 8):
            dd.line([(gx - 30, sy), (gx + 30, sy)], fill=(28, 34, 38, 240), width=3)

    lab_wall = dict(cap_color=(106, 118, 124), face_color=(172, 184, 190), trim_color=(206, 218, 222), accent_color=(64, 212, 226), kind="solid", face_height=24)
    lab_glass = dict(cap_color=(96, 124, 134), face_color=(102, 174, 186), trim_color=(168, 214, 224), kind="glass", glass_tint=(92, 182, 198, 175), face_height=26)
    WT = 44

    # Central Observation-Glass Containment Chamber
    b.add_segmented_wall_h(1184, 1888, 1184, WT, [(1408, 1664)], **lab_glass)
    b.add_segmented_wall_h(1184, 1888, 1844, WT, [(1408, 1664)], **lab_glass)
    b.add_segmented_wall_v(1184, 1228, 1844, WT, [(1408, 1664)], **lab_glass)
    b.add_segmented_wall_v(1844, 1228, 1844, WT, [(1408, 1664)], **lab_glass)

    # Giant Central Eyeball Stasis Tank
    cx, cy = 1536, 1536
    b.paint_hazard_stripes(cx - 140, cy - 140, 280, 20)
    b.paint_hazard_stripes(cx - 140, cy + 120, 280, 20)
    b.paint_hazard_stripes(cx - 140, cy - 120, 20, 240)
    b.paint_hazard_stripes(cx + 120, cy - 120, 20, 240)
    pd = ImageDraw.Draw(b.prop_img)
    sd = ImageDraw.Draw(b.shadow_img)
    sd.ellipse([cx - 102, cy - 92, cx + 108, cy + 110], fill=(0, 0, 0, 110))
    pd.ellipse([cx - 96, cy - 96, cx + 96, cy + 96], fill=(64, 78, 86, 255), outline=(36, 44, 50, 255), width=4)
    pd.ellipse([cx - 78, cy - 78, cx + 78, cy + 78], fill=(68, 178, 174, 255), outline=(146, 232, 232, 255), width=3)
    b.low_prop_rects.append({"x": cx - 88, "y": cy - 88, "w": 176, "h": 176, "kind": "eyeball_vat"})
    b.add_animated_prop(cx - 76, cy - 76, 152, 152, "eyeball_vat", color=(76, 238, 224), color2=(198, 52, 58), speed=1.4)
    b.paint_light_pool(cx, cy, 260, 260, (72, 234, 226), peak_alpha=34)

    # 4 Outer Research Lab Wings
    for qx, qy in [(128, 128), (1920, 128), (128, 1920), (1920, 1920)]:
        qw, qh = 1024, 1024
        b.add_segmented_wall_h(qx, qx + qw, qy, WT, [(qx + 384, qx + 640)], **lab_wall)
        b.add_segmented_wall_h(qx, qx + qw, qy + qh - WT, WT, [(qx + 384, qx + 640)], **lab_wall)
        b.add_segmented_wall_v(qx, qy + WT, qy + qh - WT, WT, [(qy + 384, qy + 640)], **lab_wall)
        b.add_segmented_wall_v(qx + qw - WT, qy + WT, qy + qh - WT, WT, [(qy + 384, qy + 640)], **lab_wall)

    for s0, s1 in [(256, 1280), (1792, 2816)]:
        b.add_wall(s0, 0, s1 - s0, 32, **lab_wall)
        b.add_wall(s0, H - 32, s1 - s0, 32, **lab_wall)
        b.add_wall(0, s0, 32, s1 - s0, **lab_wall)
        b.add_wall(W - 32, s0, 32, s1 - s0, **lab_wall)

    # Organic crooked branching bio-breach spots cleanly on open corridor floor (never painting over walls!)
    for bx, by, br in [
        (1064, 1228, 112), (2004, 1228, 122), (1992, 1864, 118),
        (460, 2680, 104), (2640, 2460, 108), (1680, 1740, 92),
    ]:
        b.draw_organic_breach(bx, by, br, vein_col=(154, 36, 44), slime_col=(94, 184, 42))
        b.add_animated_prop(bx - br // 2, by - br // 2, br, br, "bio_vein", color=(196, 46, 56), color2=(116, 232, 58), speed=1.7)

    # Rich authentic MMC2D FleshTek Lab equipment across all 4 lab wings
    # NW Surgical & Centrifuge Wing
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_surgery_table.png", 420, 440, target_size=126)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_centrifuge.png", 880, 340, target_size=102)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_microscope_station.png", 880, 860, target_size=108)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_instrument_tray.png", 380, 880, target_size=88)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_server_tower.png", 320, 280, target_size=96)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_cryo_chamber.png", 640, 920, target_size=108)

    # NE Cryo & Specimen Wing
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_cryo_chamber.png", 2160, 360, target_size=114)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_eyeball_tank.png", 2680, 360, target_size=114)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_surgery_table.png", 2620, 820, target_size=126)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_server_tower.png", 2160, 880, target_size=102)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_centrifuge.png", 2420, 360, target_size=98)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_robot_arm.png", 2720, 580, target_size=102)

    # SW Bio-Analysis Wing
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_slime_whiteboard.png", 380, 2140, target_size=110)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_centrifuge.png", 880, 2160, target_size=104)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_robot_arm.png", 880, 2660, target_size=104)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_pod.png", 400, 2640, target_size=112)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_instrument_tray.png", 640, 2400, target_size=88)

    # SE Monitoring & Containment Wing
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_server.png", 2180, 2160, target_size=104)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_microscope.png", 2680, 2160, target_size=106)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_robot_arm.png", 2660, 2660, target_size=108)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_cryo_chamber.png", 2180, 2660, target_size=114)
    b.paste_mmc_prop("biomes/05_fleshtek_lab/decorations/decoration_lab_eyeball_tank.png", 2420, 2720, target_size=108)

    for lx, ly in [(1536, 480), (1536, 2592), (480, 1536), (2592, 1536)]:
        b.add_animated_prop(lx - 48, ly - 8, 96, 16, "fluorescent_hum", color=(146, 238, 246), speed=1.4)

    b.add_destructible_slot(1280, 960, "water", "res://assets/biomes/05_fleshtek_lab/destructibles/decoration_lab_bio_tank.png")
    b.add_destructible_slot(1792, 2112, "snack", "res://assets/biomes/05_fleshtek_lab/destructibles/decoration_lab_dna_hologram.png")

    b.player_spawn = (1536, 980)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 7 — FLESHTEK AUSSENSTELLE (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_07_fleshtek_outpost() -> dict:
    W, H = 3072, 3072
    b = WrapMapBuilder("07_fleshtek_outpost", "FleshTek Außenstelle", "torus", W, H, seed=707, readability_darken=0.86)

    bunker_arr = make_tile_floor_array(
        W, H, tile_size=80,
        base_color=(82, 86, 74), grout_color=(42, 46, 38),
        seed=707, grout_px=3, noise_amp=6.5, tile_var=5.5,
    )
    # Organic multi-scale ribbed flesh-plate floor invasions
    n_flesh = make_tiled_noise(W, H, seed=708, scale=48, strength=0.7) + make_tiled_noise(W, H, seed=709, scale=16, strength=0.35)
    flesh_mask = n_flesh > 0.48
    yy, xx = np.mgrid[0:H, 0:W]
    rib = ((xx + yy) // 8) % 2 == 0
    flesh_col = np.where(rib[:, :, None], np.array([112, 48, 44]), np.array([76, 30, 28]))
    bunker_arr[:, :, :3] = np.where(flesh_mask[:, :, None], (bunker_arr[:, :, :3] * 0.42 + flesh_col * 0.58).astype(np.uint8), bunker_arr[:, :, :3])
    b.set_floor_array(bunker_arr)

    # Organic jagged cracked-concrete radioactive neon-green sludge fissures (seamless wrap + side forks!)
    dd = ImageDraw.Draw(b.decal_img)
    sludge = (88, 206, 36)
    sludge_hi = (162, 252, 78)
    rng = random.Random(719)

    def draw_jagged_fissure(pts: list[tuple[int, int]]) -> None:
        dd.line(pts, fill=(28, 38, 20, 230), width=18)
        dd.line(pts, fill=rgba(sludge, 210), width=10)
        dd.line(pts, fill=rgba(sludge_hi, 185), width=3)
        # Side fork cracks
        for i in range(2, len(pts) - 2, 3):
            px, py = pts[i]
            ang = rng.uniform(0.0, math.tau)
            fx1 = px + int(math.cos(ang) * rng.randint(48, 92))
            fy1 = py + int(math.sin(ang) * rng.randint(48, 92))
            dd.line([(px, py), (fx1, fy1)], fill=rgba(sludge, 185), width=6)
            dd.line([(px, py), (fx1, fy1)], fill=rgba(sludge_hi, 165), width=2)

    for base_x in (640, 2432):
        pts = [(base_x, 0)]
        for y in range(64, H, 64):
            jitter = int(math.sin(y * 0.015) * 42 + rng.randint(-26, 26))
            pts.append((base_x + jitter, y))
        pts.append((base_x, H))
        draw_jagged_fissure(pts)
    for base_y in (640, 2432):
        pts = [(0, base_y)]
        for x in range(64, W, 64):
            jitter = int(math.sin(x * 0.015) * 42 + rng.randint(-26, 26))
            pts.append((x, base_y + jitter))
        pts.append((W, base_y))
        draw_jagged_fissure(pts)

    # Organic bio-breach pools at intersections & around central pit
    for vx, vy in [(640, 640), (2432, 640), (640, 2432), (2432, 2432), (1180, 1180), (1892, 1892)]:
        b.draw_organic_breach(vx, vy, 118, vein_col=(142, 36, 44), slime_col=(92, 206, 38))
        b.add_animated_prop(vx - 60, vy - 60, 120, 120, "bio_vein", color=(178, 42, 54), color2=(122, 242, 48), speed=1.8)

    for gx, gy in [(1536, 520), (1536, 2552), (520, 1536), (2552, 1536), (1120, 1536), (1952, 1536)]:
        dd.rectangle([gx - 56, gy - 44, gx + 56, gy + 44], fill=(48, 46, 40, 235), outline=(26, 26, 22, 255), width=3)
        for sx in range(gx - 44, gx + 48, 12):
            dd.line([(sx, gy - 36), (sx, gy + 36)], fill=(20, 22, 18, 240), width=4)

    giger_wall = dict(cap_color=(64, 58, 52), face_color=(86, 78, 68), trim_color=(122, 74, 66), ribbed=True, pipe_lines=True, kind="solid", face_height=28)
    WT = 48

    b.add_segmented_wall_h(1024, 2048, 1024, WT, [(1376, 1696)], **giger_wall)
    b.add_segmented_wall_h(1024, 2048, 2000, WT, [(1376, 1696)], **giger_wall)
    b.add_segmented_wall_v(1024, 1072, 2000, WT, [(1376, 1696)], **giger_wall)
    b.add_segmented_wall_v(2000, 1072, 2000, WT, [(1376, 1696)], **giger_wall)

    b.add_segmented_wall_h(0, W, 0, 44, [(1344, 1728)], **giger_wall)
    b.add_segmented_wall_h(0, W, H - 44, 44, [(1344, 1728)], **giger_wall)
    b.add_segmented_wall_v(0, 44, H - 44, 44, [(1344, 1728)], **giger_wall)
    b.add_segmented_wall_v(W - 44, 44, H - 44, 44, [(1344, 1728)], **giger_wall)

    for bx, by in [(768, 768), (2256, 768), (768, 2256), (2256, 2256)]:
        b.add_wall(bx - 96, by - 24, 192, 48, **giger_wall)
        b.add_wall(bx - 24, by - 96, 48, 192, **giger_wall)

    # Central Bubbling Toxic Incubator Pit
    cx, cy = 1536, 1536
    pd = ImageDraw.Draw(b.prop_img)
    sd = ImageDraw.Draw(b.shadow_img)
    sd.ellipse([cx - 196, cy - 190, cx + 202, cy + 204], fill=(0, 0, 0, 130))
    pd.ellipse([cx - 188, cy - 188, cx + 188, cy + 188], fill=(116, 48, 44, 255), outline=(58, 24, 22, 255), width=6)
    pd.ellipse([cx - 154, cy - 154, cx + 154, cy + 154], fill=(34, 62, 24, 255), outline=(146, 72, 62, 255), width=4)
    pd.ellipse([cx - 122, cy - 122, cx + 122, cy + 122], fill=(92, 188, 34, 255))
    b.low_prop_rects.append({"x": cx - 156, "y": cy - 156, "w": 312, "h": 312, "kind": "incubator_pit"})
    b.add_animated_prop(cx - 140, cy - 140, 280, 280, "incubator_pit", color=(138, 248, 56), color2=(212, 255, 118), speed=2.0)
    b.paint_light_pool(cx, cy, 340, 340, (118, 238, 48), peak_alpha=38)

    # Central Quarantine Ring Props
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_chair.png", 1820, 1260, target_size=114)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_surgery_arm.png", 1240, 1800, target_size=112)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_infected_computer.png", 1240, 1260, target_size=102)
    b.add_animated_prop(
        1215, 1228, 37, 33, "crt_flicker", color=(88, 238, 108), speed=2.5,
        extra={"quad": [[1215, 1228], [1252, 1232], [1252, 1261], [1215, 1257]]},
    )
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_toxic_barrel.png", 1840, 1800, target_size=88)

    # Rich Outer Quarantine Chambers
    for tx, ty in [(340, 340), (2732, 2732), (340, 2732), (2732, 340)]:
        b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_cage.png", tx, ty, target_size=130)
        b.add_animated_prop(tx - 70, ty - 50, 140, 100, "tentacle_writhe", color=(166, 38, 52), color2=(214, 72, 82), speed=2.1)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_server.png", 920, 320, target_size=110)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_pod.png", 340, 1020, target_size=110)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_infected_computer.png", 2160, 320, target_size=104)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_mutation_whiteboard.png", 2420, 320, target_size=108)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_brain_growth.png", 2680, 1040, target_size=110)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_cracked_tank.png", 2720, 1960, target_size=112)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_eyeball_pile.png", 360, 2040, target_size=102)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_surgery_table.png", 980, 2680, target_size=118)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_containment_pod.png", 2160, 2720, target_size=114)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_machine.png", 1920, 340, target_size=108)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_container.png", 1120, 340, target_size=104)
    b.paste_mmc_prop("biomes/07_fleshtek_outpost/decorations/decoration_outpost_toxic_barrel.png", 740, 2720, target_size=88)

    b.add_destructible_slot(1220, 920, "water", "res://assets/biomes/07_fleshtek_outpost/destructibles/decoration_outpost_biohazard_bin.png")
    b.add_destructible_slot(1852, 2152, "snack", "res://assets/biomes/07_fleshtek_outpost/destructibles/decoration_outpost_dna_monitor.png")

    b.player_spawn = (1536, 1180)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 8 — FIRMENFITNESSSTUDIO / GYM (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_08_gym() -> dict:
    W, H = 3072, 3072
    b = WrapMapBuilder("08_gym", "Firmenfitnessstudio", "torus", W, H, seed=808, readability_darken=0.88)

    rubber_arr = make_tile_floor_array(
        W, H, tile_size=64,
        base_color=(66, 72, 82), grout_color=(42, 46, 54),
        seed=808, grout_px=2, noise_amp=4.0, tile_var=3.5,
    )
    b.set_floor_array(rubber_arr)

    # NE Boxing & Mat Studio: Warm Wood Parquet (cleanly outside sprint track!)
    b.paint_floor_zone(2048, 128, 896, 832, make_parquet_array(896, 832, seed=811), border_color=(84, 94, 104), border_px=4)
    # Center-East Free-Weights Zone: Brushed Gunmetal Steel Plates
    steel_arr = make_tile_floor_array(896, 640, tile_size=96, base_color=(88, 96, 108), grout_color=(52, 58, 66), seed=812, grout_px=3, noise_amp=4.0)
    b.paint_floor_zone(1856, 1216, 896, 640, steel_arr, border_color=(118, 128, 140), border_px=3)
    # SE Locker Room & Protein Lounge (cleanly outside sprint track!)
    locker_arr = make_tile_floor_array(896, 832, tile_size=64, base_color=(72, 80, 90), grout_color=(46, 52, 60), seed=813)
    b.paint_floor_zone(2048, 2112, 896, 832, locker_arr)

    # Continuous Neon-Magenta & Cyan Indoor Sprint Track — CLEANLY routed around studios, lockers & kettlebell!
    dd = ImageDraw.Draw(b.decal_img)
    track_bg = (42, 46, 56)
    neon_pink = (232, 68, 198)
    neon_cyan = (62, 224, 242)

    def draw_track_band_h(x0: int, x1: int, cy: int, half_w: int = 84) -> None:
        dd.rectangle([x0, cy - half_w, x1, cy + half_w], fill=rgba(track_bg, 240))
        dd.line([(x0, cy - half_w + 4), (x1, cy - half_w + 4)], fill=rgba(neon_cyan, 220), width=5)
        dd.line([(x0, cy + half_w - 4), (x1, cy + half_w - 4)], fill=rgba(neon_cyan, 220), width=5)
        dd.line([(x0, cy - 26), (x1, cy - 26)], fill=rgba(neon_pink, 195), width=4)
        dd.line([(x0, cy + 26), (x1, cy + 26)], fill=rgba(neon_pink, 195), width=4)
        b.add_animated_prop(x0, cy - half_w + 16, x1 - x0, (half_w - 16) * 2, "sprint_track", color=neon_pink, color2=neon_cyan, speed=1.8, extra={"axis": "h"})

    def draw_track_band_v(y0: int, y1: int, cx: int, half_w: int = 84) -> None:
        dd.rectangle([cx - half_w, y0, cx + half_w, y1], fill=rgba(track_bg, 240))
        dd.line([(cx - half_w + 4, y0), (cx - half_w + 4, y1)], fill=rgba(neon_cyan, 220), width=5)
        dd.line([(cx + half_w - 4, y0), (cx + half_w - 4, y1)], fill=rgba(neon_cyan, 220), width=5)
        dd.line([(cx - 26, y0), (cx - 26, y1)], fill=rgba(neon_pink, 195), width=4)
        dd.line([(cx + 26, y0), (cx + 26, y1)], fill=rgba(neon_pink, 195), width=4)
        b.add_animated_prop(cx - half_w + 16, y0, (half_w - 16) * 2, y1 - y0, "sprint_track", color=neon_pink, color2=neon_cyan, speed=1.8, extra={"axis": "v"})

    # Main N<->S and E<->W wrap cross (split cleanly around kx=980 kettlebell!) + West/Center indoor oval track
    draw_track_band_v(0, H, 1536, half_w=84)
    draw_track_band_h(0, 856, 1536, half_w=84)
    draw_track_band_h(1104, W, 1536, half_w=84)
    draw_track_band_h(320, 1536, 384, half_w=68)
    draw_track_band_h(320, 1536, 2688, half_w=68)
    draw_track_band_v(384, 2688, 384, half_w=68)
    # East sprint bypass connecting N/S outside steel zone to NE/SE doors cleanly
    draw_track_band_h(1536, 2860, 1088, half_w=62)
    draw_track_band_h(1536, 2860, 1984, half_w=62)
    draw_track_band_v(1088, 1984, 2860, half_w=62)

    gym_wall = dict(cap_color=(48, 54, 64), face_color=(72, 80, 92), trim_color=(122, 134, 148), accent_color=(232, 68, 198), kind="solid", face_height=24)
    gym_glass = dict(cap_color=(58, 70, 82), face_color=(98, 132, 148), trim_color=(158, 218, 232), kind="glass", glass_tint=(104, 168, 186, 165), face_height=24)
    WT = 40

    b.add_segmented_wall_h(0, W, 0, WT, [(1344, 1728)], **gym_wall)
    b.add_segmented_wall_h(0, W, H - WT, WT, [(1344, 1728)], **gym_wall)
    b.add_segmented_wall_v(0, WT, H - WT, WT, [(1344, 1728)], **gym_wall)
    b.add_segmented_wall_v(W - WT, WT, H - WT, WT, [(1344, 1728)], **gym_wall)

    # Studio glass partitions cleanly framing Boxing Studio (NE) and Locker/Protein Lounge (SE) with wide 260px doors!
    b.add_segmented_wall_h(2048, 2944, 960, 32, [(2340, 2600)], **gym_glass)
    b.add_segmented_wall_v(2048, 128, 960, 32, [(440, 680)], **gym_glass)
    b.add_segmented_wall_h(2048, 2944, 2112, 32, [(2340, 2600)], **gym_wall)
    b.add_segmented_wall_v(2048, 2112, 2944, 32, [(2400, 2640)], **gym_wall)

    # Giant Glowing Neon-Magenta Kettlebell Pedestal Centerpiece
    pd = ImageDraw.Draw(b.prop_img)
    sd = ImageDraw.Draw(b.shadow_img)
    kx, ky = 980, 1536
    sd.ellipse([kx - 122, ky - 114, kx + 128, ky + 128], fill=(0, 0, 0, 118))
    pd.ellipse([kx - 116, ky - 116, kx + 116, ky + 116], fill=(64, 78, 92, 255), outline=(92, 224, 242, 255), width=5)
    pd.ellipse([kx - 84, ky - 84, kx + 84, ky + 84], fill=(42, 48, 58, 255), outline=(236, 76, 208, 255), width=4)
    pd.arc([kx - 46, ky - 78, kx + 46, ky - 8], start=180, end=360, fill=(244, 108, 222, 255), width=14)
    pd.ellipse([kx - 56, ky - 36, kx + 56, ky + 64], fill=(178, 44, 162, 255), outline=(255, 164, 242, 255), width=4)
    b.low_prop_rects.append({"x": kx - 104, "y": ky - 104, "w": 208, "h": 208, "kind": "neon_kettlebell"})
    b.add_animated_prop(kx - 120, ky - 120, 240, 240, "neon_kettlebell", color=(248, 78, 218), color2=(72, 232, 248), speed=1.8)
    b.paint_light_pool(kx, ky, 280, 280, (242, 72, 208), peak_alpha=38)

    # Central Hub Flanking Gym Props (visible right alongside kettlebell + sprint track!)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_dumbbell_rack.png", 1280, 1340, target_size=104)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_bench_press.png", 1280, 1730, target_size=108)

    # Free-Weights Bay (East steel zone)
    for bx in (1980, 2240, 2500):
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_bench_press.png", bx, 1340, target_size=110)
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_dumbbell_rack.png", bx, 1730, target_size=104)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_weight_plates.png", 2660, 1360, target_size=88)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_dumbbell.png", 2660, 1720, target_size=76)

    # Cardio Zone (SW Quadrant)
    for cx_p in (620, 820, 1020):
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_treadmill.png", cx_p, 2040, target_size=102)
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_spinning_bike.png", cx_p, 2300, target_size=98)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_hamster_wheel.png", 1240, 2180, target_size=114)

    # NW Functional Training Bay
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_hamster_wheel.png", 720, 740, target_size=114)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_vr_headset.png", 1120, 760, target_size=96)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_kettlebell.png", 720, 1080, target_size=94)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_yoga_mat.png", 1100, 1080, target_size=98, collision=False)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_skull_poster.png", 180, 960, target_size=88)

    # NE Boxing & Mat Studio (completely clear of track!)
    for px in (2220, 2460, 2700):
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_punching_bag.png", px, 280, target_size=102)
    dd.rounded_rectangle([2440, 480, 2840, 780], radius=12, fill=(56, 114, 168, 225), outline=(92, 168, 218, 240), width=4)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_broken_mirror.png", 2200, 740, target_size=96)

    # SE Locker Room & Glowing Green Protein Shake Bar (completely clear of track!)
    def _draw_protein_bar(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        for sx in range(x + 24, x + w - 36, 48):
            d.rectangle([sx, y + 14, sx + 18, y + 40], fill=(82, 232, 134, 255), outline=(36, 98, 56, 255), width=2)
            d.rectangle([sx + 24, y + 18, sx + 38, y + 40], fill=(238, 86, 198, 255), outline=(96, 36, 82, 255), width=2)

    b.add_low_prop_box(2460, 2240, 400, 78, (64, 92, 76), (42, 62, 52), (76, 238, 128), kind="protein_bar", detail_fn=_draw_protein_bar)
    b.add_animated_prop(2628, 2190, 64, 72, "protein_tank", color=(76, 248, 124), speed=2.2)
    b.paint_light_pool(2660, 2260, 220, 150, (64, 242, 118), peak_alpha=34)
    for lx in (2180, 2400, 2620, 2820):
        b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_lockers.png", lx, 2790, target_size=102)
    b.paste_mmc_prop("biomes/08_gym/decorations/decoration_gym_vending_machine.png", 2180, 2240, target_size=98)

    b.add_destructible_slot(2320, 2240, "water", "res://assets/biomes/08_gym/destructibles/decoration_gym_water_cooler.png")
    b.add_destructible_slot(1800, 960, "snack", "res://assets/biomes/08_gym/destructibles/decoration_gym_protein_shaker.png")

    b.player_spawn = (1536, 1536)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 9 — DIE CLOUD / DATENSTROM (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_09_cloud() -> dict:
    W, H = 3072, 3072
    b = WrapMapBuilder("09_cloud", "Die Cloud", "torus", W, H, seed=909, readability_darken=0.92)

    void_arr = make_tile_floor_array(
        W, H, tile_size=128,
        base_color=(10, 16, 26), grout_color=(16, 30, 44),
        seed=909, grout_px=1, noise_amp=2.0, tile_var=1.5, highlight_edge=False,
    )
    b.set_floor_array(void_arr)

    deck_color = (56, 68, 88)
    deck_grout = (34, 46, 66)
    gold_mesh_c = (152, 108, 42)
    cyan_grid = (58, 214, 236)
    gold_line = (232, 176, 64)

    def paint_deck(x: int, y: int, w: int, h: int, seed: int) -> None:
        arr = make_tile_floor_array(w, h, tile_size=64, base_color=deck_color, grout_color=deck_grout, seed=seed, grout_px=2, noise_amp=3.0)
        b.paint_floor_zone(x, y, w, h, arr, border_color=(112, 140, 168), border_px=4)

    def paint_bridge(x: int, y: int, w: int, h: int, axis: str) -> None:
        arr = make_tile_floor_array(w, h, tile_size=64, base_color=(32, 66, 86), grout_color=(52, 148, 172), seed=920, grout_px=2, noise_amp=2.5)
        b.paint_floor_zone(x, y, w, h, arr, border_color=cyan_grid, border_px=4)
        dd_b = ImageDraw.Draw(b.decal_img)
        if axis == "h":
            dd_b.line([(x, y + 18), (x + w, y + 18)], fill=rgba(gold_line, 210), width=4)
            dd_b.line([(x, y + h - 18), (x + w, y + h - 18)], fill=rgba(gold_line, 210), width=4)
        else:
            dd_b.line([(x + 18, y), (x + 18, y + h)], fill=rgba(gold_line, 210), width=4)
            dd_b.line([(x + w - 18, y), (x + w - 18, y + h)], fill=rgba(gold_line, 210), width=4)
        b.add_animated_prop(x + 12, y + 12, w - 24, h - 24, "data_bridge", color=cyan_grid, color2=gold_line, speed=1.9, extra={"axis": axis})

    # Seamless N<->S and E<->W Wide Data-Stream Bridges (384px wide centered at 1536!)
    # Split cleanly around central plaza (1024..2048) so gold lines stop neatly at the plaza!
    paint_bridge(1344, 0, 384, 1024, "v")
    paint_bridge(1344, 2048, 384, 1024, "v")
    paint_bridge(0, 1344, 1024, 384, "h")
    paint_bridge(2048, 1344, 1024, 384, "h")

    # Ring Bridges linking the 4 corner islands directly (320px wide, cleanly clipped between islands!)
    paint_bridge(448, 1056, 320, 960, "v")
    paint_bridge(2304, 1056, 320, 960, "v")
    paint_bridge(1056, 448, 960, 320, "h")
    paint_bridge(1056, 2304, 960, 320, "h")

    # 4 Large Corner Data Islands (896×896: 160..1056 and 2016..2912)
    islands = [(160, 160), (2016, 160), (160, 2016), (2016, 2016)]
    dd = ImageDraw.Draw(b.decal_img)
    for idx, (ix, iy) in enumerate(islands):
        paint_deck(ix, iy, 896, 896, seed=930 + idx)
        mx0, my0 = ix + 240, iy + 240
        mw, mh = 416, 416
        dd.rectangle([mx0, my0, mx0 + mw, my0 + mh], fill=(32, 24, 18, 225), outline=rgba(gold_line, 225), width=4)
        for d_off in range(-mh, mw, 24):
            x_a = max(mx0, mx0 + d_off)
            y_a = max(my0, my0 - d_off)
            x_b = min(mx0 + mw, mx0 + d_off + mh)
            y_b = min(my0 + mh, my0 + mh - max(0, d_off + mh - mw))
            if x_b > x_a and y_b > y_a:
                dd.line([(x_a, y_a), (x_b, y_b)], fill=rgba(gold_mesh_c, 155), width=2)

    # Central Mainframe Core Plaza (1024×1024 at 1024..2048)
    paint_deck(1024, 1024, 1024, 1024, seed=940)
    cx, cy = 1536, 1536
    dd.ellipse([cx - 380, cy - 380, cx + 380, cy + 380], outline=rgba(gold_line, 215), width=5)
    dd.ellipse([cx - 280, cy - 280, cx + 280, cy + 280], outline=rgba(cyan_grid, 215), width=4)
    for ang_deg in range(0, 360, 45):
        a = math.radians(ang_deg)
        dd.line([(cx + int(math.cos(a) * 140), cy + int(math.sin(a) * 140)), (cx + int(math.cos(a) * 380), cy + int(math.sin(a) * 380))], fill=rgba(gold_line, 195), width=4)

    pd = ImageDraw.Draw(b.prop_img)
    pd.ellipse([cx - 72, cy - 72, cx + 72, cy + 72], fill=(42, 54, 68, 255), outline=rgba(cyan_grid), width=4)
    pd.ellipse([cx - 44, cy - 44, cx + 44, cy + 44], fill=(54, 184, 212, 235), outline=(192, 250, 255, 255), width=3)
    b.low_prop_rects.append({"x": cx - 64, "y": cy - 64, "w": 128, "h": 128, "kind": "mainframe_core"})
    b.add_animated_prop(cx - 84, cy - 84, 168, 168, "holo_cube", color=(78, 242, 255), speed=1.9)
    b.paint_light_pool(cx, cy, 320, 320, (68, 224, 248), peak_alpha=36)

    # Outer void containment walls along map boundary (leaving wide 384px N<->S and E<->W wrap bridges!)
    cloud_wall = dict(cap_color=(42, 52, 66), face_color=(56, 70, 88), trim_color=(72, 206, 228), accent_color=(224, 168, 58), kind="solid", face_height=24)
    WT = 36
    b.add_segmented_wall_h(0, W, 0, WT, [(1344, 1728)], **cloud_wall)
    b.add_segmented_wall_h(0, W, H - WT, WT, [(1344, 1728)], **cloud_wall)
    b.add_segmented_wall_v(0, WT, H - WT, WT, [(1344, 1728)], **cloud_wall)
    b.add_segmented_wall_v(W - WT, WT, H - WT, WT, [(1344, 1728)], **cloud_wall)

    # EXACT abyss void chasms (ZERO overlap with islands 160..1056 / 2016..2912, central plaza 1024..2048, or bridges!)
    void_cutouts = [
        # Outer border chasms
        (160, 1056, 288, 288), (160, 1728, 288, 288),
        (2624, 1056, 288, 288), (2624, 1728, 288, 288),
        (1056, 160, 288, 288), (1728, 160, 288, 288),
        (1056, 2624, 288, 288), (1728, 2624, 288, 288),
        # Inner chasms between ring bridges & central plaza
        (768, 1056, 256, 288), (2048, 1056, 256, 288),
        (768, 1728, 256, 288), (2048, 1728, 256, 288),
        (1056, 768, 288, 256), (1728, 768, 288, 256),
        (1056, 2048, 288, 256), (1728, 2048, 288, 256),
    ]
    for vx, vy, vw, vh in void_cutouts:
        b.low_prop_rects.append({"x": vx, "y": vy, "w": vw, "h": vh, "kind": "void_chasm"})
        dd.rectangle([vx, vy, vx + vw - 1, vy + vh - 1], outline=rgba(gold_line, 195), width=3)
        b.add_animated_prop(vx + 24, vy + 24, vw - 48, vh - 48, "matrix_stream", color=(48, 218, 168), speed=1.6)

    # Rich Baked-in Cloud Props + Live Animations across all 4 islands
    for ix, iy in islands:
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_error404_graph.png", ix + 200, iy + 180, target_size=114)
        b.add_animated_prop(ix + 148, iy + 136, 104, 64, "crash_chart", color=(248, 64, 78), speed=2.4)
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_fan_server.png", ix + 700, iy + 180, target_size=114)
        b.add_animated_prop(ix + 662, iy + 142, 76, 76, "gpu_fan", color=(62, 242, 118), speed=4.2)
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_glass_bin.png", ix + 200, iy + 700, target_size=104)
        b.add_animated_prop(ix + 168, iy + 668, 64, 64, "holo_cube", color=(64, 198, 255), speed=1.7)
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_padlock.png", ix + 700, iy + 700, target_size=108)
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_warning_icon.png", ix + 448, iy + 140, target_size=94)
        b.add_animated_prop(ix + 412, iy + 104, 72, 72, "beacon_404", color=(255, 52, 72), speed=2.8)
        b.paste_mmc_prop("biomes/09_cloud/decorations/cloud_deco_satellite_server.png", ix + 448, iy + 760, target_size=98)

    for bx, by in [(1220, 1220), (1852, 1852)]:
        b.add_animated_prop(bx - 36, by - 36, 72, 72, "beacon_404", color=(255, 52, 72), speed=2.6)

    b.add_destructible_slot(1220, 1852, "water", "res://assets/biomes/09_cloud/decorations/cloud_deco_gas_capsule.png")
    b.add_destructible_slot(1852, 1220, "snack", "res://assets/biomes/09_cloud/decorations/cloud_deco_circuit_cube.png")

    b.player_spawn = (1536, 1240)
    return b.export()

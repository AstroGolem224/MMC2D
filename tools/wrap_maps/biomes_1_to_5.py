"""Wrap-around map builders for MMC2D Biomes 1 through 5 (polished pixel-art & authentic props)."""

from __future__ import annotations

from PIL import ImageDraw

from render_lib import (
    WrapMapBuilder,
    make_carpet_array,
    make_grate_array,
    make_tile_floor_array,
    mul_rgb,
    rgba,
)


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 1 — BÜRO-KOMPLEX (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_01_buero() -> dict:
    from hybrid_a_buero import KIT_DIR, build_01_buero_hybrid_a

    if (KIT_DIR / "prop_cubicle_island_a.png").exists():
        return build_01_buero_hybrid_a()

    W, H = 3072, 3072
    b = WrapMapBuilder("01_buero", "Büro-Komplex", "torus", W, H, seed=101, readability_darken=0.83)

    # Hallway linoleum base across whole map (automatically forms seamless N<->S and E<->W hallways!)
    hall_arr = make_tile_floor_array(
        W, H, tile_size=64,
        base_color=(142, 146, 148), grout_color=(98, 102, 106),
        seed=101, grout_px=2, noise_amp=4.0, tile_var=4.0,
    )
    b.set_floor_array(hall_arr)

    q_nw = (192, 192, 1152, 1152)    # Open-plan cubicle bullpen
    q_ne = (1728, 192, 1152, 1152)   # Glass conference & executive meeting suite
    q_sw = (192, 1728, 1152, 1152)   # Copy / printer & archive wing
    q_se = (1728, 1728, 1152, 1152)  # Break room / coffee kitchen

    b.paint_floor_zone(*q_nw, make_carpet_array(1152, 1152, (80, 76, 112), (70, 66, 98), seed=111))
    b.paint_floor_zone(*q_ne, make_carpet_array(1152, 1152, (88, 74, 102), (78, 64, 90), seed=112))
    b.paint_floor_zone(*q_sw, make_carpet_array(1152, 1152, (76, 82, 88), (66, 72, 78), seed=113))
    b.paint_floor_zone(
        *q_se,
        make_tile_floor_array(
            1152, 1152, tile_size=64,
            base_color=(152, 148, 134), alt_color=(102, 100, 94),
            grout_color=(72, 70, 66), checker=True, seed=114, noise_amp=3.5,
        ),
    )

    # Hallway floor grates & fluorescent ceiling pools
    dd = ImageDraw.Draw(b.decal_img)
    for hx in (96, 1536, 2976):
        for hy in range(192, H, 384):
            b.paint_light_pool(hx, hy, 140, 110, (200, 232, 238), peak_alpha=24)
            b.add_animated_prop(hx - 28, hy - 6, 56, 12, "fluorescent_hum", color=(190, 238, 244), speed=1.1)
    for hy in (96, 1536, 2976):
        for hx in range(384, W, 384):
            b.paint_light_pool(hx, hy, 120, 110, (200, 232, 238), peak_alpha=24)
            dd.rectangle([hx - 18, hy - 14, hx + 18, hy + 14], fill=(56, 62, 66, 210), outline=(36, 40, 44, 230))
            for gy in range(hy - 10, hy + 12, 5):
                dd.line([(hx - 14, gy), (hx + 14, gy)], fill=(30, 34, 38, 220), width=2)

    wall_solid = dict(cap_color=(64, 72, 78), face_color=(112, 122, 126), trim_color=(156, 168, 172), kind="solid", face_height=24)
    wall_glass = dict(cap_color=(62, 76, 84), face_color=(82, 118, 126), trim_color=(138, 164, 170), kind="glass", glass_tint=(74, 134, 142, 195), face_height=24)
    WT = 48

    def build_quadrant_walls(qx: int, qy: int, qw: int, qh: int, glass_north: bool = False, glass_south: bool = False) -> None:
        mx = qx + qw // 2
        my = qy + qh // 2
        gap = 136
        b.add_segmented_wall_h(qx, qx + qw, qy, WT, [(mx - gap, mx + gap)], **(wall_glass if glass_north else wall_solid))
        b.add_segmented_wall_h(qx, qx + qw, qy + qh - WT, WT, [(mx - gap, mx + gap)], **(wall_glass if glass_south else wall_solid))
        b.add_segmented_wall_v(qx, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], **wall_solid)
        b.add_segmented_wall_v(qx + qw - WT, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], **wall_solid)

    build_quadrant_walls(*q_nw, glass_south=True)
    build_quadrant_walls(*q_ne, glass_north=True)
    build_quadrant_walls(*q_sw)
    build_quadrant_walls(*q_se)

    # Outer wrap-seam framing pillars (aligned on N<->S and E<->W edges)
    for seg_x0, seg_x1 in [(384, 1152), (1920, 2688)]:
        b.add_wall(seg_x0, 0, seg_x1 - seg_x0, 32, **wall_solid)
        b.add_wall(seg_x0, H - 32, seg_x1 - seg_x0, 32, **wall_solid)
    for seg_y0, seg_y1 in [(384, 1152), (1920, 2688)]:
        b.add_wall(0, seg_y0, 32, seg_y1 - seg_y0, **wall_solid)
        b.add_wall(W - 32, seg_y0, 32, seg_y1 - seg_y0, **wall_solid)

    # ── NW Quadrant: Open-Plan Cubicle Bullpen using authentic MMC2D desk sprites! ──
    desks = [
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_01.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_02.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_03.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_04.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_05.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_06.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_07.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_08.png",
        "biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_09.png",
    ]
    cubicle_pods = [(460, 460), (960, 460), (460, 960), (960, 960)]
    di = 0
    for cx, cy in cubicle_pods:
        # Low cubicle partition divider between desk pairs
        b.add_low_prop_box(cx - 120, cy - 8, 240, 16, (94, 102, 112), (66, 72, 80), (132, 142, 152), kind="cubicle_divider")
        for dx in (-64, 64):
            b.paste_mmc_prop(desks[di % len(desks)], cx + dx, cy - 52, target_size=108, kind="desk")
            b.add_animated_prop(cx + dx - 16, cy - 68, 32, 16, "crt_flicker", color=(70, 228, 242), speed=2.0 + (di % 3) * 0.3)
            di += 1
            b.paste_mmc_prop(desks[di % len(desks)], cx + dx, cy + 52, target_size=108, kind="desk")
            b.add_animated_prop(cx + dx - 16, cy + 36, 32, 16, "crt_flicker", color=(70, 228, 242), speed=1.8 + (di % 3) * 0.25)
            di += 1
    for px, py in [(284, 284), (1244, 284), (284, 1244), (1244, 1244)]:
        b.paste_mmc_prop("biomes/01_office/decorations/potted_plant.png", px, py, target_size=74, kind="plant")
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_04.png", 520, 290, target_size=82)
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_05.png", 1040, 290, target_size=82)
    b.paste_mmc_prop("biomes/01_office/decorations/new_office_tileset_obj_04.png", 710, 710, target_size=78)

    # ── NE Quadrant: Conference Room ──
    def _draw_conf_table(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        # Wood plank sheen + central speakerphone + scattered laptops/notebooks
        d.rectangle([x + 12, y + 12, x + w - 13, y + h - 22], outline=(146, 100, 68, 255), width=2)
        d.rectangle([x + w // 2 - 22, y + h // 2 - 14, x + w // 2 + 22, y + h // 2 + 8], fill=(38, 44, 52, 255), outline=(102, 118, 128, 255), width=2)
        for px in range(x + 44, x + w - 50, 86):
            d.rectangle([px, y + 20, px + 26, y + 36], fill=(216, 212, 200, 255), outline=(130, 126, 116, 255))
            d.rectangle([px + 12, y + h - 46, px + 38, y + h - 30], fill=(216, 212, 200, 255), outline=(130, 126, 116, 255))

    b.add_low_prop_box(2074, 678, 460, 180, (112, 72, 48), (74, 46, 30), (144, 98, 66), kind="conference_table", detail_fn=_draw_conf_table)
    pd = ImageDraw.Draw(b.prop_img)
    for chx in range(2104, 2504, 72):
        for chy in (636, 866):
            pd.rounded_rectangle([chx, chy, chx + 38, chy + 30], radius=7, fill=(46, 52, 60, 255), outline=(22, 24, 28, 255), width=2)
            pd.line([(chx + 6, chy + 6), (chx + 32, chy + 6)], fill=(78, 86, 98, 255), width=2)
    b.add_low_prop_box(1920, 266, 210, 44, (204, 210, 212), (118, 126, 132), (168, 176, 182), kind="whiteboard")
    b.add_low_prop_box(2470, 266, 210, 44, (44, 56, 66), (30, 38, 46), (86, 148, 160), kind="tv_stand")
    b.add_animated_prop(2482, 272, 186, 22, "crt_flicker", color=(88, 220, 232), speed=1.4)
    for px, py in [(1820, 286), (2786, 286), (1820, 1244), (2786, 1244)]:
        b.paste_mmc_prop("biomes/01_office/decorations/potted_plant.png", px, py, target_size=76, kind="plant")
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_06.png", 2740, 560, target_size=88)
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_07.png", 1860, 980, target_size=88)
    b.paste_mmc_prop(desks[0], 2020, 1140, target_size=104)
    b.paste_mmc_prop(desks[4], 2580, 1140, target_size=104)

    # ── SW Quadrant: Copy / Printer & Archive Room ──
    for idx_r, py in enumerate((2100, 2440)):
        b.paste_mmc_prop("biomes/01_office/decorations/new_office_tileset_obj_05.png", 520, py + 42, target_size=108, kind="copier")
        b.add_animated_prop(504, py + 20, 28, 10, "server_leds", color=(60, 235, 130), color2=(245, 175, 50), speed=2.6)
        b.paste_mmc_prop(desks[(idx_r * 2 + 2) % len(desks)], 760, py + 42, target_size=114, kind="paper_table")
        b.paste_mmc_prop(desks[(idx_r * 2 + 5) % len(desks)], 940, py + 42, target_size=114, kind="paper_table")
    for fx in range(840, 1220, 74):
        b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_04.png", fx, 1848, target_size=82, kind="filing_cabinet")
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_01.png", 340, 1860, target_size=88)
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_02.png", 340, 2720, target_size=88)
    b.paste_mmc_prop("biomes/01_office/decorations/buero_assets_01_obj_08.png", 1140, 2720, target_size=92)
    b.paste_mmc_prop("biomes/01_office/decorations/new_office_tileset_obj_08.png", 520, 1860, target_size=84)
    b.paste_mmc_prop("biomes/01_office/decorations/new_office_tileset_obj_09.png", 640, 2720, target_size=84)

    # ── SE Quadrant: Break Room & Coffee Kitchen ──
    def _draw_coffee_counter(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        # Coffee pot, mugs, sink basin
        d.rectangle([x + 28, y + 12, x + 76, y + 46], fill=(54, 58, 64, 255), outline=(28, 30, 34, 255), width=2)
        d.rectangle([x + 128, y + 10, x + 212, y + 48], fill=(144, 152, 158, 255), outline=(72, 78, 84, 255), width=2)
        d.ellipse([x + 244, y + 18, x + 264, y + 38], fill=(224, 220, 210, 255), outline=(96, 86, 74, 255))
        d.ellipse([x + 276, y + 22, x + 294, y + 40], fill=(224, 220, 210, 255), outline=(96, 86, 74, 255))

    b.add_low_prop_box(1840, 1810, 340, 68, (138, 104, 72), (96, 68, 44), (164, 128, 92), kind="counter", detail_fn=_draw_coffee_counter)
    b.add_low_prop_box(1840, 1878, 68, 180, (138, 104, 72), (96, 68, 44), (164, 128, 92), kind="counter")
    b.add_low_prop_box(1908, 1990, 230, 68, (148, 114, 80), (104, 76, 50), (174, 138, 102), kind="bar_counter")
    # Bar stools south of coffee bar
    for sx in (1944, 2016, 2088):
        pd.ellipse([sx - 16, 2070, sx + 16, 2102], fill=(92, 68, 46, 255), outline=(42, 30, 18, 255), width=2)
    # Round café tables with chairs & coffee cups
    for tcx, tcy in [(2540, 2200), (2160, 2560), (2580, 2580)]:
        sd = ImageDraw.Draw(b.shadow_img)
        sd.ellipse([tcx - 54, tcy - 48, tcx + 58, tcy + 58], fill=(0, 0, 0, 96))
        for cx_off, cy_off in [(-56, 0), (56, 0), (0, -56), (0, 56)]:
            pd.ellipse([tcx + cx_off - 15, tcy + cy_off - 15, tcx + cx_off + 15, tcy + cy_off + 15], fill=(82, 58, 38, 255), outline=(38, 26, 16, 255), width=2)
        pd.ellipse([tcx - 48, tcy - 48, tcx + 48, tcy + 48], fill=(124, 88, 56, 255), outline=(62, 42, 24, 255), width=3)
        pd.ellipse([tcx - 38, tcy - 38, tcx + 38, tcy + 38], outline=(152, 114, 78, 255), width=1)
        pd.ellipse([tcx - 16, tcy - 12, tcx - 4, tcy], fill=(226, 222, 212, 255))
        pd.ellipse([tcx + 8, tcy + 6, tcx + 20, tcy + 18], fill=(226, 222, 212, 255))
        b.low_prop_rects.append({"x": tcx - 44, "y": tcy - 44, "w": 88, "h": 88, "kind": "round_table"})
    b.paste_mmc_prop("biomes/01_office/decorations/potted_plant.png", 2780, 1860, target_size=74, kind="plant")
    b.paste_mmc_prop("biomes/01_office/decorations/potted_plant.png", 1840, 2780, target_size=74, kind="plant")

    # Interactive Destructible Specials
    b.add_destructible_slot(2520, 1860, "water", "res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_03.png")
    b.add_destructible_slot(2610, 1860, "snack", "res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_09.png")
    b.add_destructible_slot(1220, 1460, "water", "res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_03.png")
    b.add_destructible_slot(1850, 1460, "snack", "res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_09.png")

    b.player_spawn = (1536, 1536)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 2 — SERVER-KATAKOMBEN (3072×1152 Tube / X-Wrap)
# ──────────────────────────────────────────────────────────────────────────────
def build_02_server() -> dict:
    from hybrid_a_server import KIT_DIR, build_02_server_hybrid_a

    if (KIT_DIR / "prop_core_switch_pillar.png").exists():
        return build_02_server_hybrid_a()

    W, H = 3072, 1152
    b = WrapMapBuilder("02_server", "Server-Katakomben", "tube", W, H, seed=202, readability_darken=0.86)

    floor_arr = make_tile_floor_array(
        W, H, tile_size=64,
        base_color=(62, 70, 82), grout_color=(36, 42, 50),
        seed=202, grout_px=2, noise_amp=3.5, tile_var=3.5,
    )
    b.set_floor_array(floor_arr)

    grate_h = make_grate_array(W, 64, metal_color=(76, 84, 94), hole_color=(28, 34, 42), rust_tint=None, seed=203)
    b.paint_floor_zone(0, 224, W, 64, grate_h)
    b.paint_floor_zone(0, H - 288, W, 64, grate_h)

    # Glowing recessed fiber-optic channels running seamlessly full width (X-Wrap!)
    dd = ImageDraw.Draw(b.decal_img)
    for cy, col in [(256, (38, 222, 238)), (576, (44, 228, 138)), (896, (218, 72, 228))]:
        dd.rectangle([0, cy - 6, W, cy + 6], fill=(18, 22, 28, 235))
        dd.rectangle([0, cy - 2, W, cy + 2], fill=rgba(mul_rgb(col, 0.55), 220))
        if cy == 576:
            # Split cleanly around central core switch (1464..1608) so animated fiber enters its ports!
            for sx0, sx1 in [(0, 512), (512, 1024), (1024, 1464), (1608, 2048), (2048, 2560), (2560, W)]:
                b.add_animated_prop(sx0, cy - 4, sx1 - sx0, 8, "fiber_channel", color=col, speed=1.5)
        else:
            for sx in range(0, W, 512):
                b.add_animated_prop(sx, cy - 4, 512, 8, "fiber_channel", color=col, speed=1.5)

    for vx in (256, 1152, 1920, 2816):
        dd.rectangle([vx - 5, 256, vx + 5, 896], fill=(18, 22, 28, 230))
        dd.rectangle([vx - 2, 256, vx + 2, 896], fill=(42, 185, 212, 165))

    perim_style = dict(cap_color=(38, 44, 52), face_color=(58, 66, 76), trim_color=(96, 112, 124), kind="perimeter", led_dots=True, face_height=28)
    b.add_wall(0, 0, W, 88, **perim_style)
    b.add_wall(0, H - 80, W, 80, **perim_style)

    srv_wall = dict(cap_color=(42, 48, 56), face_color=(68, 76, 86), trim_color=(108, 124, 136), kind="solid", accent_color=(42, 188, 206), face_height=24)
    srv_glass = dict(cap_color=(42, 58, 66), face_color=(56, 120, 136), trim_color=(110, 220, 238), kind="glass", glass_tint=(48, 152, 178, 175), face_height=24)

    # Central Core-Switch Airlock Hub
    b.add_segmented_wall_h(1248, 1824, 384, 36, [(1424, 1648)], **srv_glass)
    b.add_segmented_wall_h(1248, 1824, 732, 36, [(1424, 1648)], **srv_glass)
    b.add_segmented_wall_v(1248, 420, 732, 36, [(484, 668)], **srv_glass)
    b.add_segmented_wall_v(1788, 420, 732, 36, [(484, 668)], **srv_glass)

    # Core-Switch centerpiece using authentic MMC2D cloud_server + glowing hologram scanline!
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_cloud_server.png", 1536, 576, target_size=120, kind="core_switch")
    b.add_animated_prop(
        1515, 543, 41, 36, "crt_flicker", color=(52, 238, 248), speed=2.4,
        extra={"quad": [[1515, 543], [1556, 543], [1556, 579], [1515, 579]]},
    )
    b.paint_light_pool(1536, 576, 220, 160, (48, 218, 238), peak_alpha=34)

    # Parallel Server Rack Spine Walls + AUTHENTIC MMC2D server rack pixel-art rows!
    rack_sprites = [
        "biomes/02_server_room/decorations/sr_server_rack.png",
        "biomes/02_server_room/decorations/sr_firewall.png",
        "biomes/02_server_room/decorations/sr_dead_server.png",
    ]
    for wx0, wx1 in [(384, 1024), (2048, 2688)]:
        b.add_wall(wx0, 352, wx1 - wx0, 44, **srv_wall)
        b.add_wall(wx0, 756, wx1 - wx0, 44, **srv_wall)
        idx = 0
        for rx in range(wx0 + 54, wx1 - 32, 92):
            b.paste_mmc_prop(rack_sprites[idx % len(rack_sprites)], rx, 442, target_size=84, kind="server_rack")
            b.add_animated_prop(rx - 24, 466, 48, 6, "server_leds", color=(42, 230, 245), color2=(245, 72, 82), speed=2.8)
            b.paste_mmc_prop(rack_sprites[(idx + 1) % len(rack_sprites)], rx, 712, target_size=84, kind="server_rack")
            b.add_animated_prop(rx - 24, 736, 48, 6, "server_leds", color=(52, 238, 148), color2=(245, 72, 82), speed=2.3)
            idx += 1

    # Liquid Cooling Tanks (authentic cooling units + glowing animated liquid vats)
    for tx, col in [(620, (46, 232, 218)), (730, (164, 96, 244)), (2360, (46, 232, 218)), (2470, (164, 96, 244))]:
        b.paste_mmc_prop("biomes/02_server_room/decorations/sr_cooling_unit.png", tx, 148, target_size=88, kind="cooling_tank")
        b.add_animated_prop(tx - 24, 120, 48, 44, "cooling_tank", color=col, speed=1.8)
        b.paint_light_pool(tx, 148, 92, 72, col, peak_alpha=30)

    # Rich perimeter alcove props
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_uptime_sign.png", 1536, 142, target_size=96)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_coffee_server.png", 1830, 144, target_size=86)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_ups_9000.png", 1220, 144, target_size=88)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_crt_monitor.png", 960, 146, target_size=76)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_robo_arm_crate.png", 2100, 146, target_size=82)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_power_box.png", 360, 144, target_size=78)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_tape_drive.png", 960, 1006, target_size=86)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_cooling_unit.png", 2080, 1006, target_size=88)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_tool_cart.png", 2720, 1008, target_size=80)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_floor_hatch.png", 1536, 1004, target_size=78, collision=False)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_broken_hdd.png", 520, 1008, target_size=72)
    b.paste_mmc_prop("biomes/02_server_room/decorations/sr_ups_9000.png", 2420, 1006, target_size=86)

    b.add_destructible_slot(1920, 152, "water", "res://assets/biomes/02_server_room/destructibles/buero_object_hdd.png")
    b.add_destructible_slot(1152, 1006, "snack", "res://assets/biomes/02_server_room/destructibles/unsliced1_v2_asset_09.png")

    b.player_spawn = (1152, 576)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 3 — PENTHOUSE-ETAGE / CEO (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_03_ceo() -> dict:
    from hybrid_a_ceo import KIT_DIR, build_03_ceo_hybrid_a

    if (KIT_DIR / "prop_ceo_boardroom_table.png").exists():
        return build_03_ceo_hybrid_a()

    W, H = 3072, 3072
    b = WrapMapBuilder("03_ceo", "Penthouse-Etage", "torus", W, H, seed=303, readability_darken=0.88)

    marble_arr = make_tile_floor_array(
        W, H, tile_size=96,
        base_color=(54, 48, 46), grout_color=(30, 26, 24),
        seed=303, grout_px=2, noise_amp=4.5, tile_var=5.0,
    )
    b.set_floor_array(marble_arr)

    burgundy = lambda w, h, s: make_carpet_array(w, h, (94, 38, 48), (82, 32, 40), seed=s)
    b.paint_floor_zone(192, 192, 960, 960, burgundy(960, 960, 311), border_color=(184, 142, 62), border_px=4)
    b.paint_floor_zone(192, 1920, 960, 960, burgundy(960, 960, 312), border_color=(184, 142, 62), border_px=4)
    b.paint_floor_zone(1920, 1920, 960, 960, burgundy(960, 960, 313), border_color=(184, 142, 62), border_px=4)
    ne_marble = make_tile_floor_array(960, 960, 64, (64, 58, 52), (38, 32, 28), seed=314, noise_amp=4.0)
    b.paint_floor_zone(1920, 192, 960, 960, ne_marble, border_color=(184, 142, 62), border_px=4)

    dd = ImageDraw.Draw(b.decal_img)
    gold = (196, 152, 66)
    gold_dim = (132, 98, 40)
    for gx in (1396, 1676):
        dd.line([(gx, 0), (gx, H)], fill=rgba(gold, 205), width=4)
        dd.line([(gx + 10, 0), (gx + 10, H)], fill=rgba(gold_dim, 160), width=2)
    for gy in (1396, 1676):
        dd.line([(0, gy), (W, gy)], fill=rgba(gold, 205), width=4)
        dd.line([(0, gy + 10), (W, gy + 10)], fill=rgba(gold_dim, 160), width=2)
    # Keep animated gold_shimmer strictly along the marble corridors (never crossing the central boardroom plaza!)
    for s0, s1, ph in [(0, 1080, 0.0), (1992, H, 2.2)]:
        b.add_animated_prop(1392, s0, 12, s1 - s0, "gold_shimmer", color=(248, 208, 102), speed=0.8, phase=ph)
        b.add_animated_prop(1672, s0, 12, s1 - s0, "gold_shimmer", color=(248, 208, 102), speed=0.8, phase=ph + 3.1)
    for s0, s1, ph in [(0, 1080, 1.5), (1992, W, 4.6)]:
        b.add_animated_prop(s0, 1392, s1 - s0, 12, "gold_shimmer", color=(248, 208, 102), speed=0.8, phase=ph)
        b.add_animated_prop(s0, 1672, s1 - s0, 12, "gold_shimmer", color=(248, 208, 102), speed=0.8, phase=ph + 3.1)

    # Central Circular Boardroom Plaza
    cx, cy = 1536, 1536
    dd.ellipse([cx - 440, cy - 440, cx + 440, cy + 440], fill=(96, 36, 46, 245), outline=rgba(gold, 235), width=8)
    dd.ellipse([cx - 390, cy - 390, cx + 390, cy + 390], outline=rgba(gold, 175), width=3)
    b.paint_light_pool(cx, cy, 420, 420, (238, 186, 98), peak_alpha=24)

    b.add_railing(cx - 380, cy - 260, 140, 18, color=(196, 154, 68))
    b.add_railing(cx + 240, cy - 260, 140, 18, color=(196, 154, 68))
    b.add_railing(cx - 380, cy + 242, 140, 18, color=(196, 154, 68))
    b.add_railing(cx + 240, cy + 242, 140, 18, color=(196, 154, 68))

    # Grand Oval Boardroom Table with Plush Leather Executive Chairs & Holo Projectors
    pd = ImageDraw.Draw(b.prop_img)
    sd = ImageDraw.Draw(b.shadow_img)
    sd.ellipse([cx - 224, cy - 118, cx + 232, cy + 130], fill=(0, 0, 0, 128))
    import math
    for ang_deg in range(0, 360, 36):
        a = math.radians(ang_deg)
        chx = cx + int(math.cos(a) * 218)
        chy = cy + int(math.sin(a) * 116)
        bx = chx + int(math.cos(a) * 9)
        by = chy + int(math.sin(a) * 9)
        sd.ellipse([chx - 20, chy - 18, chx + 22, chy + 22], fill=(0, 0, 0, 90))
        # Outer brass-trimmed backrest + inner stitched leather seat cushion
        pd.ellipse([bx - 16, by - 16, bx + 16, by + 16], fill=(48, 22, 20, 255), outline=(188, 146, 62, 255), width=2)
        pd.ellipse([chx - 16, chy - 16, chx + 16, chy + 16], fill=(82, 42, 34, 255), outline=(34, 16, 14, 255), width=2)
        pd.ellipse([chx - 9, chy - 9, chx + 9, chy + 9], fill=(108, 58, 46, 255))
    pd.ellipse([cx - 204, cy - 102, cx + 204, cy + 102], fill=(116, 70, 42, 255), outline=(204, 160, 72, 255), width=5)
    pd.ellipse([cx - 186, cy - 86, cx + 186, cy + 86], fill=(102, 60, 34, 255), outline=(156, 108, 62, 255), width=2)
    pd.ellipse([cx - 154, cy - 64, cx + 154, cy + 64], outline=(136, 88, 50, 255), width=1)
    # Subtle brass inlays + folders on table surface
    for fx, fy in [(cx - 148, cy - 42), (cx + 124, cy - 42), (cx - 148, cy + 26), (cx + 124, cy + 26)]:
        pd.rectangle([fx, fy, fx + 24, fy + 16], fill=(220, 212, 194, 255), outline=(132, 118, 96, 255), width=1)
    pd.ellipse([cx - 28, cy - 28, cx + 28, cy + 28], fill=(38, 44, 52, 255), outline=(204, 160, 72, 255), width=3)
    pd.ellipse([cx - 14, cy - 14, cx + 14, cy + 14], fill=(64, 192, 214, 255), outline=(168, 240, 252, 255), width=2)
    b.low_prop_rects.append({"x": cx - 196, "y": cy - 92, "w": 392, "h": 184, "kind": "boardroom_table"})
    b.add_animated_prop(cx - 106, cy - 20, 40, 40, "holo_cube", color=(78, 232, 255), speed=2.0)
    b.add_animated_prop(cx + 66, cy - 20, 40, 40, "holo_cube", color=(78, 232, 255), speed=2.0, phase=2.2)

    ceo_wall = dict(cap_color=(46, 38, 34), face_color=(62, 52, 46), trim_color=(196, 154, 68), accent_color=(214, 172, 78), kind="solid", face_height=26)
    ceo_glass = dict(cap_color=(52, 46, 42), face_color=(68, 92, 102), trim_color=(196, 154, 68), kind="glass", glass_tint=(72, 116, 128, 175), face_height=26)
    WT = 48

    for qx, qy in [(192, 192), (1920, 192), (192, 1920), (1920, 1920)]:
        b.add_segmented_wall_h(qx, qx + 960, qy, WT, [(qx + 340, qx + 620)], **ceo_wall)
        b.add_segmented_wall_h(qx, qx + 960, qy + 960 - WT, WT, [(qx + 340, qx + 620)], **ceo_wall)
        b.add_segmented_wall_v(qx, qy + WT, qy + 960 - WT, WT, [(qy + 340, qy + 620)], **ceo_wall)
        b.add_segmented_wall_v(qx + 960 - WT, qy + WT, qy + 960 - WT, WT, [(qy + 340, qy + 620)], **ceo_glass)

    for s0, s1 in [(320, 1216), (1856, 2752)]:
        b.add_wall(s0, 0, s1 - s0, 32, **ceo_wall)
        b.add_wall(s0, H - 32, s1 - s0, 32, **ceo_wall)
        b.add_wall(0, s0, 32, s1 - s0, **ceo_wall)
        b.add_wall(W - 32, s0, 32, s1 - s0, **ceo_wall)

    # Authentic ornate CEO props across all 4 luxury suites!
    # NW Executive Office
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_b_sliced/ceo_props_b_obj_03.png", 660, 480, target_size=148, kind="ceo_desk")
    b.add_animated_prop(
        650, 418, 53, 53, "crt_flicker", color=(78, 228, 212), speed=1.5,
        extra={"quad": [[662, 418], [703, 440], [691, 471], [650, 449]]},
    )
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_03.png", 440, 820, target_size=132, kind="ceo_desk")
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_01.png", 940, 360, target_size=112)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png", 350, 360, target_size=112)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_09.png", 960, 880, target_size=104)

    # NE Trophy & Emerald-Crystal Vault Gallery
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_08.png", 2400, 640, target_size=136, kind="trophy_pedestal")
    b.add_animated_prop(2352, 592, 96, 96, "crystal_pulse", color=(52, 238, 138), speed=1.6)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_04.png", 2140, 370, target_size=108)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_06.png", 2680, 370, target_size=114)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_07.png", 2140, 920, target_size=114)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_08.png", 2680, 920, target_size=114)
    b.add_animated_prop(2636, 876, 88, 88, "crystal_pulse", color=(52, 238, 138), speed=1.9)

    # SW Lounge & Cocktail Bar
    def _draw_bar_details(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        for by in range(y + 24, y + h - 24, 46):
            d.ellipse([x + 22, by, x + 38, by + 16], fill=(198, 156, 68, 255))
            d.rectangle([x + 48, by + 2, x + 64, by + 14], fill=(64, 186, 118, 255))

    b.add_low_prop_box(840, 2440, 88, 290, (112, 72, 42), (76, 48, 28), (198, 156, 68), kind="cocktail_bar", detail_fn=_draw_bar_details)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png", 440, 2180, target_size=128, kind="leather_sofa")
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_06.png", 440, 2340, target_size=102, kind="coffee_table")
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png", 440, 2600, target_size=128, kind="leather_sofa")
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_09.png", 920, 2140, target_size=108)

    # SE Executive Salon
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png", 2180, 2180, target_size=124)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_09.png", 2660, 2180, target_size=112)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_09.png", 2180, 2660, target_size=112)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png", 2660, 2660, target_size=124)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_b_sliced/ceo_props_b_obj_03.png", 2420, 2420, target_size=132)
    b.paste_mmc_prop("biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_07.png", 2420, 2140, target_size=104)

    b.add_destructible_slot(1320, 1080, "water", "res://assets/biomes/03_ceo/destructibles/ceo_props_a_obj_05.png")
    b.add_destructible_slot(1752, 1980, "snack", "res://assets/biomes/03_ceo/destructibles/ceo_props_b_obj_05.png")

    b.player_spawn = (1536, 1020)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 4 — DIE KANTINE (3072×1152 Tube / X-Wrap)
# ──────────────────────────────────────────────────────────────────────────────
def build_04_kantine() -> dict:
    from hybrid_a_kantine import KIT_DIR, build_04_kantine_hybrid_a

    if (KIT_DIR / "prop_kantine_dining_tables.png").exists():
        return build_04_kantine_hybrid_a()

    W, H = 3072, 1152
    b = WrapMapBuilder("04_kantine", "Die Kantine", "tube", W, H, seed=404, readability_darken=0.80)

    dining_arr = make_tile_floor_array(
        W, H, tile_size=64,
        base_color=(122, 162, 154), alt_color=(166, 130, 138),
        grout_color=(78, 84, 82), checker=True, seed=404, noise_amp=4.0, tile_var=4.0,
    )
    b.set_floor_array(dining_arr)

    kitchen_arr = make_tile_floor_array(
        1280, 360, tile_size=48,
        base_color=(64, 68, 72), grout_color=(40, 44, 48),
        seed=405, noise_amp=4.0,
    )
    b.paint_floor_zone(896, 64, 1280, 360, kitchen_arr)

    kant_wall = dict(cap_color=(138, 146, 136), face_color=(172, 178, 166), trim_color=(112, 152, 140), accent_color=(96, 148, 136), tiled_face=True, kind="solid", face_height=26)
    steel_wall = dict(cap_color=(82, 90, 96), face_color=(126, 136, 142), trim_color=(168, 178, 184), kind="solid", face_height=24)

    b.add_wall(0, 0, W, 72, **kant_wall)
    b.add_wall(0, H - 64, W, 64, **kant_wall)

    b.add_segmented_wall_h(896, 2176, 404, 44, [(960, 1184), (1888, 2112)], **steel_wall)
    b.add_segmented_wall_v(896, 72, 404, 36, [(192, 340)], **kant_wall)
    b.add_segmented_wall_v(2140, 72, 404, 36, [(192, 340)], **kant_wall)

    # Dynamic tray renderer sized cleanly to the box width `w` with pixel-art food texture & ladles!
    def _draw_serving_trays(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        tray_cols = [(204, 132, 44), (178, 74, 48), (112, 168, 62), (206, 166, 56), (138, 172, 74), (196, 112, 46)]
        garnish_cols = [(242, 198, 102), (232, 138, 92), (178, 224, 114), (242, 218, 126), (82, 126, 46), (236, 164, 88)]
        n = 6 if w >= 420 else 4
        pad = 16
        gap = 10
        tw = (w - 2 * pad - (n - 1) * gap) // n
        th = max(18, h - 28)
        for i in range(n):
            tx = x + pad + i * (tw + gap)
            ty = y + 10
            fc = tray_cols[i % len(tray_cols)]
            gc = garnish_cols[i % len(garnish_cols)]
            # Stainless steel rim + recessed food pan
            d.rectangle([tx - 2, ty - 2, tx + tw + 2, ty + th + 2], fill=(172, 180, 186, 255), outline=(48, 54, 60, 255), width=2)
            d.rectangle([tx + 2, ty + 2, tx + tw - 2, ty + th - 2], fill=rgba(fc), outline=rgba(mul_rgb(fc, 0.65)), width=1)
            # Chunky pixel-art food garnish & steam/oil sheen
            for k in range(5):
                gx = tx + 8 + ((i * 17 + k * 13) % max(8, tw - 18))
                gy = ty + 6 + ((i * 11 + k * 7) % max(6, th - 14))
                d.rectangle([gx, gy, gx + 5, gy + 4], fill=rgba(gc, 220))
            d.line([(tx + 6, ty + 5), (tx + tw // 2, ty + 5)], fill=(255, 248, 220, 110), width=2)
            # Steel serving ladle resting at angle in alternating trays
            if i % 2 == 0:
                d.line([(tx + tw - 8, ty + 4), (tx + tw - 18, ty + th - 6)], fill=(198, 206, 212, 255), width=3)
                d.ellipse([tx + tw - 22, ty + th - 10, tx + tw - 14, ty + th - 2], fill=(162, 170, 176, 255), outline=(66, 72, 78, 255))

    b.add_low_prop_box(1240, 448, 592, 60, (142, 150, 156), (98, 106, 112), (184, 192, 198), kind="serving_counter", detail_fn=_draw_serving_trays)
    b.add_railing(1224, 526, 210, 14, color=(168, 176, 182))
    b.add_railing(1638, 526, 210, 14, color=(168, 176, 182))

    # Kitchen Bay: Giant bubbling soup cauldrons + authentic ovens, grinders, plate/tray stacks!
    pd = ImageDraw.Draw(b.prop_img)
    for cx, col in [(1030, (118, 204, 62)), (1160, (214, 146, 46))]:
        pd.ellipse([cx - 46, 108, cx + 46, 200], fill=(92, 100, 106, 255), outline=(44, 48, 54, 255), width=3)
        pd.ellipse([cx - 34, 118, cx + 34, 186], fill=rgba(col), outline=(58, 64, 68, 255), width=2)
        b.low_prop_rects.append({"x": cx - 44, "y": 110, "w": 88, "h": 88, "kind": "soup_cauldron"})
        b.add_animated_prop(cx - 34, 118, 68, 68, "soup_cauldron", color=col, speed=2.0)

    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_broken_oven.png", 1360, 142, target_size=108, kind="kitchen_stove")
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_broken_oven.png", 1520, 142, target_size=108, kind="kitchen_stove")
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_meat_grinder.png", 1720, 144, target_size=104, kind="meat_grinder")
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_plate_stack.png", 1880, 144, target_size=82)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_tray_stack.png", 2010, 144, target_size=82)
    # Center kitchen prep islands with dishes
    def _draw_prep(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        for px in range(x + 24, x + w - 30, 56):
            d.ellipse([px, y + 12, px + 28, y + 36], fill=(214, 216, 218, 255), outline=(104, 110, 116, 255), width=2)

    b.add_low_prop_box(1260, 268, 210, 58, (144, 152, 158), (98, 106, 112), (186, 194, 200), kind="prep_island", detail_fn=_draw_prep)
    b.add_low_prop_box(1600, 268, 210, 58, (144, 152, 158), (98, 106, 112), (186, 194, 200), kind="prep_island", detail_fn=_draw_prep)
    b.add_animated_prop(1440, 82, 180, 12, "fluorescent_hum", color=(248, 240, 198), speed=1.3)

    # Central Salad Bar Island (cleanly fitted 4 food trays!)
    b.add_low_prop_box(1376, 696, 320, 82, (112, 148, 144), (74, 102, 98), (178, 218, 214), kind="salad_bar", detail_fn=_draw_serving_trays)

    # South Tray-Return Conveyor Belt Alcove
    b.add_low_prop_box(1344, H - 156, 384, 72, (74, 80, 88), (48, 52, 58), (118, 126, 134), kind="tray_conveyor")
    b.add_animated_prop(1354, H - 146, 364, 50, "conveyor_belt", color=(112, 122, 132), color2=(198, 188, 168), speed=1.8)

    # Authentic MMC2D Cafeteria Dining Tables!
    caf_tables = [
        "biomes/04_cafeteria/decorations/table_cafeteria_teal.png",
        "biomes/04_cafeteria/decorations/table_cafeteria_pink.png",
        "biomes/04_cafeteria/decorations/table_cafeteria_beige.png",
        "biomes/04_cafeteria/decorations/table_cafeteria_grey.png",
    ]
    table_positions = [
        (340, 226), (640, 226), (2420, 226), (2720, 226),
        (340, 680), (740, 680), (2320, 680), (2720, 680),
        (340, 924), (740, 924), (2320, 924), (2720, 924),
    ]
    for idx_t, (tx, ty) in enumerate(table_positions):
        b.paste_mmc_prop(caf_tables[idx_t % len(caf_tables)], tx, ty, target_size=156, col_scale=(0.82, 0.54), kind="dining_table")

    # Authentic MMC2D Cafeteria props
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_soft_serve_machine.png", 660, 444, target_size=82)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_toxic_microwave.png", 2420, 444, target_size=82)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_vending_machine.png", 560, 444, target_size=86)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_cash_register.png", 1180, 466, target_size=68)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_holo_menu_table.png", 2540, 444, target_size=84)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_nutri_waste_barrel.png", 2920, 960, target_size=74)
    b.paste_mmc_prop("biomes/04_cafeteria/decorations/decoration_cafeteria_healthy_choices_sign.png", 160, 960, target_size=78)

    # Organic glossy soup & grease splatter puddles
    for px, py, rx, ry, col, rim in [
        (520, 800, 74, 52, (118, 164, 42), (72, 108, 22)),
        (1140, 790, 82, 56, (178, 122, 34), (112, 74, 18)),
        (1940, 820, 80, 54, (118, 164, 42), (72, 108, 22)),
        (2560, 560, 76, 52, (118, 164, 42), (72, 108, 22)),
        (180, 260, 68, 48, (118, 164, 42), (72, 108, 22)),
    ]:
        b.add_slippery_puddle(px, py, rx, ry, col, rim)

    b.paint_hazard_stripes(0, 464, 24, 224)
    b.paint_hazard_stripes(W - 24, 464, 24, 224)

    b.add_destructible_slot(760, 448, "water", "res://assets/biomes/04_cafeteria/destructibles/decoration_cafeteria_drink_vending_machine.png")
    b.add_destructible_slot(2300, 448, "snack", "res://assets/biomes/04_cafeteria/destructibles/decoration_cafeteria_toxic_cauldron.png")

    b.player_spawn = (1140, 620)
    return b.export()


# ──────────────────────────────────────────────────────────────────────────────
# BIOM 5 — RECYCLING-ANLAGE / DIE PAPIERLOSEN (3072×3072 Torus)
# ──────────────────────────────────────────────────────────────────────────────
def build_05_recycling() -> dict:
    from hybrid_a_recycling import KIT_DIR, build_05_recycling_hybrid_a

    if (KIT_DIR / "prop_recycling_heavy_machines.png").exists():
        return build_05_recycling_hybrid_a()

    W, H = 3072, 3072
    b = WrapMapBuilder("05_recycling", "Recycling-Anlage", "torus", W, H, seed=505, readability_darken=0.86)

    conc_arr = make_tile_floor_array(
        W, H, tile_size=96,
        base_color=(78, 76, 72), grout_color=(44, 42, 40),
        seed=505, grout_px=3, noise_amp=6.5, tile_var=5.5,
    )
    b.set_floor_array(conc_arr)

    grate_h = make_grate_array(1792, 192, seed=511)
    grate_v = make_grate_array(192, 1408, seed=512)
    b.paint_floor_zone(640, 640, 1792, 192, grate_h)
    b.paint_floor_zone(640, 2240, 1792, 192, grate_h)
    b.paint_floor_zone(640, 832, 192, 1408, grate_v)
    b.paint_floor_zone(2240, 832, 192, 1408, grate_v)

    for hx in (1344, 1704):
        b.paint_hazard_stripes(hx, 0, 24, 640)
        b.paint_hazard_stripes(hx, 2432, 24, 640)
    for hy in (1344, 1704):
        b.paint_hazard_stripes(0, hy, 640, 24)
        b.paint_hazard_stripes(2432, hy, 640, 24)
    b.paint_hazard_stripes(616, 616, 1840, 24)
    b.paint_hazard_stripes(616, 2432, 1840, 24)

    rec_wall = dict(cap_color=(56, 60, 64), face_color=(78, 82, 86), trim_color=(114, 118, 120), ribbed=True, kind="solid", face_height=28)
    b.add_segmented_wall_h(0, W, 0, 44, [(1344, 1728)], **rec_wall)
    b.add_segmented_wall_h(0, W, H - 44, 44, [(1344, 1728)], **rec_wall)
    b.add_segmented_wall_v(0, 44, H - 44, 44, [(1344, 1728)], **rec_wall)
    b.add_segmented_wall_v(W - 44, 44, H - 44, 44, [(1344, 1728)], **rec_wall)

    fence_wall = dict(cap_color=(66, 72, 76), face_color=(82, 90, 96), trim_color=(128, 136, 142), kind="glass", glass_tint=(54, 62, 68, 175), face_height=24)
    b.add_wall(2460, 920, 340, 36, **fence_wall)
    b.add_wall(272, 2120, 340, 36, **fence_wall)

    # Central Guarded Shredder Pit with crisp baked metallic rollers underneath animated teeth
    pd = ImageDraw.Draw(b.prop_img)
    cx, cy = 1536, 1536
    b.add_low_prop_box(cx - 150, cy - 150, 300, 300, (44, 46, 50), (28, 30, 34), (168, 134, 38), kind="shredder_pit")
    pd.rectangle([cx - 122, cy - 122, cx + 122, cy + 122], fill=(20, 22, 26, 255), outline=(86, 90, 96, 255), width=4)
    for ry in range(cy - 108, cy + 108, 44):
        pd.rectangle([cx - 116, ry, cx + 116, ry + 30], fill=(74, 78, 84, 255), outline=(34, 36, 40, 255), width=2)
    b.add_animated_prop(cx - 116, cy - 116, 232, 232, "shredder_rollers", color=(136, 142, 150), color2=(66, 70, 76), speed=2.6)
    b.add_railing(cx - 166, cy - 166, 332, 14, color=(184, 146, 38))
    b.add_railing(cx - 166, cy + 152, 332, 14, color=(184, 146, 38))

    # Glowing Amber Incinerator Grate Pits (with crisp baked fire glow + iron grate bars!)
    for ix, iy in [(1040, 1080), (2032, 1992)]:
        b.add_low_prop_box(ix - 84, iy - 84, 168, 168, (54, 42, 34), (36, 28, 22), (186, 106, 36), kind="incinerator")
        pd.rectangle([ix - 66, iy - 66, ix + 66, iy + 66], fill=(214, 102, 26, 255), outline=(120, 56, 22, 255), width=3)
        for gx in range(ix - 54, ix + 60, 18):
            pd.rectangle([gx, iy - 66, gx + 6, iy + 66], fill=(38, 32, 30, 255))
        b.add_animated_prop(ix - 66, iy - 66, 132, 132, "incinerator_glow", color=(248, 138, 36), color2=(255, 212, 82), speed=2.2)
        b.paint_light_pool(ix, iy, 240, 240, (242, 118, 34), peak_alpha=40)

    # Glowing Green E-Waste Circuit Floor Hatches
    dd = ImageDraw.Draw(b.decal_img)
    for hx in (1160, 1912):
        dd.rectangle([hx - 54, cy - 54, hx + 54, cy + 54], fill=(26, 34, 32, 245), outline=(74, 96, 84, 255), width=3)
        dd.rectangle([hx - 24, cy - 24, hx + 24, cy + 24], fill=(42, 164, 92, 240), outline=(104, 242, 152, 255), width=2)
        b.add_animated_prop(hx - 40, cy - 40, 80, 80, "circuit_hatch", color=(56, 242, 132), speed=1.9)
        b.paint_light_pool(hx, cy, 130, 130, (48, 232, 124), peak_alpha=28)

    # Two Industrial Conveyor Belts with baked rollers
    def _draw_belt(d: ImageDraw.ImageDraw, x: int, y: int, w: int, h: int) -> None:
        d.rectangle([x + 10, y + 10, x + w - 10, y + h - 18], fill=(38, 42, 46, 255))
        for rx in range(x + 22, x + w - 18, 28):
            d.line([(rx, y + 12), (rx, y + h - 20)], fill=(76, 82, 88, 255), width=3)

    b.add_low_prop_box(1760, 1020, 340, 82, (62, 68, 74), (42, 46, 50), (112, 118, 124), kind="conveyor", detail_fn=_draw_belt)
    b.add_animated_prop(1772, 1030, 316, 54, "conveyor_belt", color=(102, 112, 122), color2=(178, 162, 122), speed=2.0)
    b.add_low_prop_box(972, 1970, 340, 82, (62, 68, 74), (42, 46, 50), (112, 118, 124), kind="conveyor", detail_fn=_draw_belt)
    b.add_animated_prop(984, 1980, 316, 54, "conveyor_belt", color=(102, 112, 122), color2=(178, 162, 122), speed=-2.0)

    # Rich clusters of authentic MMC2D Recycling Props across all 4 outer industrial bays!
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_paper_shredder.png", 320, 300, target_size=136)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_paper_stack.png", 480, 310, target_size=94)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_newspaper_pile.png", 640, 290, target_size=92)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_oil_drum.png", 980, 280, target_size=82)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_leaking_pipe.png", 260, 680, target_size=96)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_burning_trash_bin.png", 280, 1040, target_size=96)

    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_shopping_cart.png", 2040, 300, target_size=102)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_computer_junk_pile.png", 2420, 310, target_size=126)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_junk_car.png", 2740, 380, target_size=136)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_signal_tower.png", 2780, 740, target_size=112)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_saw_blade.png", 2140, 520, target_size=88)

    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_paper_shredder.png", 340, 2740, target_size=136)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_scrap_robot.png", 860, 2740, target_size=116)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_skull_billboard.png", 340, 2400, target_size=108)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_coffee_machine.png", 1080, 2740, target_size=88)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_oil_drum.png", 520, 2760, target_size=82)

    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_shopping_cart.png", 2520, 2660, target_size=102)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_shopping_cart.png", 2300, 2760, target_size=102, flip_x=True)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_crushed_cube.png", 2720, 2260, target_size=108)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_control_panel.png", 2760, 1840, target_size=102)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_computer_junk_pile.png", 2760, 2680, target_size=122)
    b.paste_mmc_prop("biomes/06_recycling/decorations/decoration_recycling_paper_stack.png", 1980, 2740, target_size=92)

    b.add_destructible_slot(1180, 260, "water", "res://assets/biomes/06_recycling/destructibles/rusted_water_dispenser.png")
    b.add_destructible_slot(1892, 2760, "snack", "res://assets/biomes/06_recycling/destructibles/pl_floor_router.png")

    b.player_spawn = (1536, 980)
    return b.export()

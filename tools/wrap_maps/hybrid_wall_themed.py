"""Themed Hybrid-A Wall Painter & Flow-Field Self-Check shared by Biomes 3, 4, and 5.

Preserves the exact crisp hand-inked 3/4 comic-ink + 2.5D AO wall quality from
`hybrid_a_buero.HybridWallPainter`, while supporting biome-specific material trims:
- `ceo`: dark walnut/slate stone cap, brushed-brass rails & mullions, smoked champagne glass
- `kantine`: honey-oak cap rail, retro altrosa/cream ceramic tiled south face, stainless mullions
- `recycling`: corroded rust-brown corrugated steel cap & face, iron bolts, wire-mesh partitions
"""

from __future__ import annotations

from collections import deque
from pathlib import Path
from typing import Any, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance

from render_lib import WrapMapBuilder


class ThemedHybridWallPainter:
    """Renders biome-authentic Hybrid-A walls, glass/mesh partitions & proximity door thresholds."""

    INK = (22, 26, 33, 255)

    def __init__(
        self,
        builder: WrapMapBuilder,
        wall_tex_path: Path,
        theme: str = "ceo",
        crop_margin: tuple[int, int, int, int] = (0, 0, 0, 0),
        cap_bright: float = 0.90,
        face_bright: float = 0.74,
    ) -> None:
        self.b = builder
        self.theme = theme
        raw = Image.open(wall_tex_path).convert("RGB")
        ml, mt, mr, mb = crop_margin
        if any((ml, mt, mr, mb)):
            raw = raw.crop((ml, mt, raw.width - mr, raw.height - mb))
        tile = raw.resize((512, 256), Image.Resampling.LANCZOS)
        full = Image.new("RGBA", (builder.width, builder.height), (72, 68, 64, 255))
        for y in range(0, builder.height, 256):
            for x in range(0, builder.width, 512):
                full.paste(tile.convert("RGBA"), (x, y))
        self.cap_tex = ImageEnhance.Brightness(full.convert("RGB")).enhance(cap_bright).convert("RGBA")
        self.face_tex = ImageEnhance.Brightness(full.convert("RGB")).enhance(face_bright).convert("RGBA")

        if theme == "ceo":
            self.bevel_hi = (214, 178, 86, 210)
            self.bevel_lo = (48, 36, 22, 215)
            self.inner_trim = (186, 148, 64, 215)
            self.rivet_dark = (52, 38, 20, 255)
            self.rivet_hi = (232, 198, 108, 255)
            self.glass_rgb = (146, 166, 162)
            self.mullion_col = (158, 124, 54, 255)
            self.mullion_hi = (224, 190, 104, 210)
            self.baseboard = (54, 42, 28, 240)
        elif theme == "kantine":
            self.bevel_hi = (212, 174, 118, 195)
            self.bevel_lo = (68, 48, 34, 210)
            self.inner_trim = (128, 88, 56, 205)
            self.rivet_dark = (58, 42, 30, 255)
            self.rivet_hi = (218, 186, 138, 255)
            self.glass_rgb = (164, 188, 182)
            self.mullion_col = (148, 154, 152, 255)
            self.mullion_hi = (212, 218, 216, 210)
            self.baseboard = (98, 68, 46, 240)
        elif theme == "fleshtek":
            self.bevel_hi = (214, 228, 232, 215)
            self.bevel_lo = (62, 74, 80, 215)
            self.inner_trim = (72, 196, 212, 200)
            self.rivet_dark = (46, 56, 62, 255)
            self.rivet_hi = (224, 236, 240, 255)
            self.glass_rgb = (126, 184, 194)
            self.mullion_col = (124, 140, 148, 255)
            self.mullion_hi = (204, 220, 226, 220)
            self.baseboard = (78, 92, 98, 242)
        elif theme == "outpost":
            self.bevel_hi = (136, 98, 84, 195)
            self.bevel_lo = (30, 24, 22, 230)
            self.inner_trim = (132, 54, 50, 215)
            self.rivet_dark = (28, 22, 20, 255)
            self.rivet_hi = (158, 114, 96, 255)
            self.glass_rgb = (92, 132, 90)
            self.mullion_col = (78, 66, 58, 255)
            self.mullion_hi = (136, 112, 96, 205)
            self.baseboard = (48, 36, 32, 246)
        elif theme == "gym":
            self.bevel_hi = (152, 164, 178, 200)
            self.bevel_lo = (26, 30, 38, 225)
            self.inner_trim = (196, 82, 168, 195)
            self.rivet_dark = (24, 28, 34, 255)
            self.rivet_hi = (168, 182, 196, 255)
            self.glass_rgb = (134, 168, 184)
            self.mullion_col = (56, 64, 76, 255)
            self.mullion_hi = (134, 148, 164, 215)
            self.baseboard = (38, 44, 54, 244)
        elif theme == "outpost_flesh":
            self.bevel_hi = (224, 58, 64, 215)
            self.bevel_lo = (44, 8, 12, 240)
            self.inner_trim = (176, 26, 36, 225)
            self.rivet_dark = (34, 6, 10, 255)
            self.rivet_hi = (238, 92, 88, 255)
            self.glass_rgb = (68, 212, 198)
            self.mullion_col = (88, 22, 26, 255)
            self.mullion_hi = (196, 54, 58, 215)
            self.baseboard = (52, 10, 14, 248)
        elif theme == "cloud_holo":
            self.bevel_hi = (56, 224, 248, 225)
            self.bevel_lo = (12, 20, 40, 238)
            self.inner_trim = (232, 72, 178, 220)
            self.rivet_dark = (14, 22, 42, 255)
            self.rivet_hi = (88, 236, 255, 255)
            self.glass_rgb = (36, 192, 228)
            self.mullion_col = (26, 38, 62, 255)
            self.mullion_hi = (76, 226, 248, 225)
            self.baseboard = (18, 28, 50, 248)
        elif theme == "cloud":
            self.bevel_hi = (126, 194, 216, 205)
            self.bevel_lo = (20, 30, 44, 230)
            self.inner_trim = (210, 166, 62, 215)
            self.rivet_dark = (22, 32, 46, 255)
            self.rivet_hi = (232, 196, 98, 255)
            self.glass_rgb = (96, 174, 198)
            self.mullion_col = (68, 88, 110, 255)
            self.mullion_hi = (158, 212, 228, 215)
            self.baseboard = (34, 48, 66, 246)
        else:  # recycling (heavy rust & earthy brown)
            self.bevel_hi = (168, 112, 72, 185)
            self.bevel_lo = (42, 26, 18, 225)
            self.inner_trim = (86, 52, 34, 215)
            self.rivet_dark = (36, 22, 14, 255)
            self.rivet_hi = (182, 118, 72, 255)
            self.glass_rgb = (98, 92, 84)
            self.mullion_col = (94, 58, 38, 255)
            self.mullion_hi = (156, 104, 66, 200)
            self.baseboard = (56, 36, 24, 245)

    def add_wall(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        kind: str = "solid",
        face_height: int = 24,
        glass_south_sheen: bool = True,
    ) -> None:
        if w <= 0 or h <= 0:
            return
        self.b.wall_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": kind})

        # Grounded 2-layer directional AO shadow
        sd = ImageDraw.Draw(self.b.shadow_img)
        sd.rectangle([x + 3, y + h, min(self.b.width, x + w + 14), min(self.b.height, y + h + 18)], fill=(12, 10, 14, 115))
        sd.rectangle([x + w, y + 4, min(self.b.width, x + w + 14), min(self.b.height, y + h + 16)], fill=(12, 10, 14, 88))
        sd.rectangle([x, y + h, min(self.b.width, x + w + 4), min(self.b.height, y + h + 5)], fill=(8, 8, 12, 134))

        fh = min(face_height, max(10, h // 2))
        cap_h = max(8, h - fh)
        is_horiz = w >= h

        # 1) Wall top cap (baked to both wall_base and wall_top so Y-sorting stays seamless)
        cap_crop = self.cap_tex.crop((x, y, x + w, y + cap_h))
        self.b.wall_base_img.paste(cap_crop, (x, y))
        self.b.wall_top_img.paste(cap_crop, (x, y))

        wb = ImageDraw.Draw(self.b.wall_base_img)
        wt = ImageDraw.Draw(self.b.wall_top_img)

        for d in (wb, wt):
            if self.theme == "outpost_flesh":
                # MMC-3D inspired crimson organic/Giger walls: ribbed organic crown with wet crimson vein highlights (no flat metal rivets)
                d.rectangle([x + 2, y + 2, x + w - 3, y + 4], fill=self.bevel_hi)
                d.rectangle([x + 2, y + cap_h - 4, x + w - 3, y + cap_h - 2], fill=self.bevel_lo)
                step_org = 36
                if is_horiz:
                    for sx in range(x + 12, x + w - 12, step_org):
                        d.arc([sx - 10, y + 1, sx + 10, y + cap_h - 2], 190, 350, fill=(232, 68, 74, 185), width=2)
                        d.line([(sx, y + 2), (sx + 4, y + cap_h - 3)], fill=(38, 6, 10, 220), width=2)
                else:
                    for sy in range(y + 12, y + cap_h - 12, step_org):
                        d.arc([x + 1, sy - 10, x + w - 2, sy + 10], 100, 260, fill=(232, 68, 74, 185), width=2)
                        d.line([(x + 2, sy), (x + w - 3, sy + 4)], fill=(38, 6, 10, 220), width=2)
                d.rectangle([x, y, x + w - 1, y + cap_h - 1], outline=(28, 6, 10, 255), width=2)
                continue

            if self.theme == "cloud_holo":
                # MMC-3D translucent cyan-indigo hologram wall cap with crisp cyan/magenta energy rails
                d.rectangle([x, y, x + w - 1, y + cap_h - 1], fill=(12, 24, 46, 232))
                d.rectangle([x + 2, y + 2, x + w - 3, y + 4], fill=self.bevel_hi)
                d.rectangle([x + 2, y + cap_h - 4, x + w - 3, y + cap_h - 2], fill=self.inner_trim)
                step_ch = 96
                if is_horiz:
                    for sx in range(x + step_ch, x + w - 16, step_ch):
                        d.rectangle([sx - 3, y + 1, sx + 3, y + cap_h - 2], fill=(22, 34, 56, 255), outline=self.INK, width=1)
                        d.line([(sx, y + 3), (sx, y + cap_h - 4)], fill=self.bevel_hi, width=1)
                else:
                    for sy in range(y + step_ch, y + cap_h - 16, step_ch):
                        d.rectangle([x + 1, sy - 3, x + w - 2, sy + 3], fill=(22, 34, 56, 255), outline=self.INK, width=1)
                        d.line([(x + 3, sy), (x + w - 4, sy)], fill=self.bevel_hi, width=1)
                d.rectangle([x, y, x + w - 1, y + cap_h - 1], outline=self.INK, width=2)
                continue

            d.rectangle([x + 2, y + 2, x + w - 3, y + 4], fill=self.bevel_hi)
            d.rectangle([x + 2, y + cap_h - 4, x + w - 3, y + cap_h - 2], fill=self.bevel_lo)
            if w >= 16 and cap_h >= 14:
                d.rectangle([x + 5, y + 5, x + w - 6, y + cap_h - 6], outline=self.inner_trim, width=2 if self.theme == "ceo" else 1)
            step = 96
            if is_horiz:
                for sx in range(x + step, x + w - 20, step):
                    d.line([(sx, y + 2), (sx, y + cap_h - 2)], fill=self.INK, width=2)
                    d.line([(sx + 2, y + 3), (sx + 2, y + cap_h - 3)], fill=self.bevel_hi, width=1)
                    if cap_h >= 14:
                        for rx in (sx - 6, sx + 6):
                            for ry in (y + 6, y + cap_h - 7):
                                d.ellipse([rx - 1, ry - 1, rx + 1, ry + 1], fill=self.rivet_dark)
                                d.point((rx - 1, ry - 1), fill=self.rivet_hi)
            else:
                for sy in range(y + step, y + h - 24, step):
                    if sy < y + cap_h - 4:
                        d.line([(x + 2, sy), (x + w - 2, sy)], fill=self.INK, width=2)
                        d.line([(x + 3, sy + 2), (x + w - 3, sy + 2)], fill=self.bevel_hi, width=1)
                        if w >= 20:
                            for ry in (sy - 6, sy + 6):
                                for rx in (x + 7, x + w - 8):
                                    d.ellipse([rx - 1, ry - 1, rx + 1, ry + 1], fill=self.rivet_dark)
                                    d.point((rx - 1, ry - 1), fill=self.rivet_hi)
            d.rectangle([x, y, x + w - 1, y + cap_h - 1], outline=self.INK, width=2)

        # 2) South 3/4 vertical front face
        fy0 = y + cap_h
        fy1 = y + h - 1
        face_h = fy1 - fy0 + 1

        if self.theme == "cloud_holo" and is_horiz and face_h >= 12:
            # MMC-3D translucent cyan hex-grid hologram partition wall with dark posts & magenta energy trim
            pane = Image.new("RGBA", (w, face_h), (0, 0, 0, 0))
            pd = ImageDraw.Draw(pane)
            for row in range(face_h):
                u = row / max(1, face_h - 1)
                pd.line([(0, row), (w - 1, row)], fill=(int(18 + (1.0 - u) * 26), int(124 + (1.0 - u) * 62), int(166 + (1.0 - u) * 58), 214))
            # Crisp subtle honeycomb/hex diagonal lattice
            for gx in range(-face_h, w + face_h, 12):
                pd.line([(gx, 0), (gx + face_h, face_h)], fill=(122, 240, 255, 86), width=1)
                pd.line([(gx + face_h, 0), (gx, face_h)], fill=(122, 240, 255, 72), width=1)
            for gy in range(4, face_h - 3, 6):
                pd.line([(0, gy), (w - 1, gy)], fill=(168, 246, 255, 54), width=1)
            # Top cyan beam + bottom magenta accent strip
            pd.rectangle([0, 0, w - 1, 2], fill=(82, 236, 255, 240))
            pd.rectangle([0, face_h - 4, w - 1, face_h - 2], fill=(236, 76, 184, 232))
            pd.rectangle([0, face_h - 1, w - 1, face_h - 1], fill=self.baseboard)
            for mx in range(0, w, 96):
                m_end = min(w - 1, mx + 6)
                pd.rectangle([mx, 0, m_end, face_h - 1], fill=self.mullion_col, outline=self.INK, width=1)
                pd.line([(mx + 2, 2), (mx + 2, face_h - 3)], fill=self.mullion_hi, width=1)
            pd.rectangle([w - 7, 0, w - 1, face_h - 1], fill=self.mullion_col, outline=self.INK, width=1)
            pd.rectangle([0, 0, w - 1, face_h - 1], outline=self.INK, width=2)
            self.b.wall_base_img.alpha_composite(pane, (x, fy0))
            if glass_south_sheen and y + h + 26 < self.b.height:
                sheen_h = 26
                yy, xx = np.mgrid[0:sheen_h, 0:w]
                fade_y = (1.0 - yy / float(sheen_h)) ** 1.7
                fade_x = np.clip(np.minimum(xx, w - 1 - xx) / 14.0, 0.0, 1.0)
                alpha_s = (fade_y * fade_x * 40.0).astype(np.uint8)
                s_arr = np.zeros((sheen_h, w, 4), dtype=np.uint8)
                s_arr[:, :, 0] = 44
                s_arr[:, :, 1] = 210
                s_arr[:, :, 2] = 242
                s_arr[:, :, 3] = alpha_s
                self.b.decal_img.alpha_composite(Image.fromarray(s_arr, mode="RGBA"), (x, y + h))
        elif kind == "mesh" and is_horiz and face_h >= 12:
            # Industrial rusty wire-mesh fence partition (Biom 5!)
            pane = Image.new("RGBA", (w, face_h), (48, 36, 28, 215))
            pd = ImageDraw.Draw(pane)
            for gx in range(-face_h, w + face_h, 10):
                pd.line([(gx, 0), (gx + face_h, face_h)], fill=(122, 86, 58, 175), width=1)
                pd.line([(gx + face_h, 0), (gx, face_h)], fill=(96, 66, 44, 165), width=1)
            pd.rectangle([0, 0, w - 1, 3], fill=self.mullion_col)
            pd.rectangle([0, face_h - 4, w - 1, face_h - 1], fill=self.baseboard)
            for mx in range(0, w, 64):
                pd.rectangle([mx, 0, min(w - 1, mx + 6), face_h - 1], fill=self.mullion_col, outline=self.INK, width=1)
            pd.rectangle([0, 0, w - 1, face_h - 1], outline=self.INK, width=2)
            self.b.wall_base_img.alpha_composite(pane, (x, fy0))
        elif kind == "glass" and is_horiz and face_h >= 12:
            # Architectural glass partition wall (brass mullions in CEO, steel in Kantine)
            pane = Image.new("RGBA", (w, face_h), (0, 0, 0, 0))
            pd = ImageDraw.Draw(pane)
            gr, gg, gb = self.glass_rgb
            for row in range(face_h):
                u = row / max(1, face_h - 1)
                pd.line([(0, row), (w - 1, row)], fill=(int(gr - u * 22), int(gg - u * 22), int(gb - u * 20), 220))
            for sx in range(8, w - 10, 48):
                pd.line([(sx, face_h - 3), (sx + 16, 2)], fill=(244, 240, 224, 95), width=4)
                pd.line([(sx + 8, face_h - 3), (sx + 20, 2)], fill=(244, 240, 224, 55), width=2)
            pd.rectangle([0, 0, w - 1, 3], fill=self.mullion_col)
            pd.rectangle([0, face_h - 4, w - 1, face_h - 1], fill=self.baseboard)
            for mx in range(0, w, 64):
                m_end = min(w - 1, mx + 6)
                pd.rectangle([mx, 0, m_end, face_h - 1], fill=self.mullion_col, outline=self.INK, width=1)
                pd.line([(mx + 1, 2), (mx + 1, face_h - 3)], fill=self.mullion_hi, width=1)
            pd.rectangle([w - 7, 0, w - 1, face_h - 1], fill=self.mullion_col, outline=self.INK, width=1)
            pd.rectangle([0, 0, w - 1, face_h - 1], outline=self.INK, width=2)
            self.b.wall_base_img.alpha_composite(pane, (x, fy0))

            if glass_south_sheen and y + h + 28 < self.b.height:
                sheen_h = 28
                yy, xx = np.mgrid[0:sheen_h, 0:w]
                fade_y = (1.0 - yy / float(sheen_h)) ** 1.8
                fade_x = np.clip(np.minimum(xx, w - 1 - xx) / 14.0, 0.0, 1.0)
                alpha_s = (fade_y * fade_x * 34.0).astype(np.uint8)
                s_arr = np.zeros((sheen_h, w, 4), dtype=np.uint8)
                s_arr[:, :, 0] = gr
                s_arr[:, :, 1] = gg
                s_arr[:, :, 2] = gb
                s_arr[:, :, 3] = alpha_s
                self.b.decal_img.alpha_composite(Image.fromarray(s_arr, mode="RGBA"), (x, y + h))
        else:
            face_crop = self.face_tex.crop((x, fy0, x + w, fy1 + 1))
            self.b.wall_base_img.paste(face_crop, (x, fy0))
            if self.theme == "kantine" and is_horiz and face_h >= 12:
                # Subtle retro altrosa/cream tile joints on canteen south face
                ts = max(10, face_h // 2)
                for ty in range(fy0 + ts, fy1 - 2, ts):
                    wb.line([(x + 2, ty), (x + w - 2, ty)], fill=(72, 56, 48, 145), width=1)
                for tx in range(x + ts, x + w - 4, ts):
                    wb.line([(tx, fy0 + 2), (tx, fy1 - 3)], fill=(72, 56, 48, 135), width=1)
            elif self.theme == "outpost_flesh":
                # Organic muscular crimson tendon ribs along vertical wall face
                for rx in range(x + 24, x + w - 10, 32):
                    wb.line([(rx, fy0 + 2), (rx + 3, fy1 - 3)], fill=(38, 6, 10, 215), width=2)
                    wb.line([(rx + 2, fy0 + 2), (rx + 5, fy1 - 3)], fill=(214, 54, 62, 165), width=1)
                wb.line([(x + 2, fy0 + 2), (x + w - 3, fy0 + 2)], fill=(224, 64, 68, 180), width=2)
            else:
                for rx in range(x + 64, x + w - 12, 64):
                    wb.line([(rx, fy0 + 2), (rx, fy1 - 3)], fill=(34, 28, 24, 200), width=2)
                    wb.line([(rx + 2, fy0 + 2), (rx + 2, fy1 - 3)], fill=self.bevel_hi, width=1)
            if self.theme == "ceo":
                # Subtle brass kick-strip & chair-rail molding
                wb.line([(x + 2, fy0 + 3), (x + w - 3, fy0 + 3)], fill=self.inner_trim, width=2)
            wb.rectangle([x + 1, fy1 - 4, x + w - 2, fy1 - 1], fill=self.baseboard)
            wb.rectangle([x, fy0, x + w - 1, fy1], outline=self.INK, width=2)

    def add_segmented_h(
        self,
        x0: int,
        x1: int,
        y: int,
        thickness: int,
        gaps: Sequence[tuple[int, int]],
        kind: str = "solid",
        add_doors: bool = True,
        door_style: str = "glass",
        trigger_radius: float = 235.0,
    ) -> None:
        cur = x0
        for gx0, gx1 in sorted(gaps):
            gx0 = max(x0, gx0)
            gx1 = min(x1, gx1)
            if gx0 > cur:
                self.add_wall(cur, y, gx0 - cur, thickness, kind=kind)
            if add_doors and gx1 > gx0:
                self._paint_threshold(gx0, y, gx1 - gx0, thickness, axis="h", door_style=door_style)
                self.b.sliding_doors.append({
                    "x": gx0, "y": y, "w": gx1 - gx0, "h": thickness,
                    "axis": "h", "kind": "glass", "style": door_style,
                    "trigger_radius": trigger_radius,
                })
            cur = max(cur, gx1)
        if x1 > cur:
            self.add_wall(cur, y, x1 - cur, thickness, kind=kind)

    def add_segmented_v(
        self,
        x: int,
        y0: int,
        y1: int,
        thickness: int,
        gaps: Sequence[tuple[int, int]],
        kind: str = "solid",
        add_doors: bool = True,
        door_style: str = "glass",
        trigger_radius: float = 235.0,
    ) -> None:
        cur = y0
        for gy0, gy1 in sorted(gaps):
            gy0 = max(y0, gy0)
            gy1 = min(y1, gy1)
            if gy0 > cur:
                self.add_wall(x, cur, thickness, gy0 - cur, kind=kind)
            if add_doors and gy1 > gy0:
                self._paint_threshold(x, gy0, thickness, gy1 - gy0, axis="v", door_style=door_style)
                self.b.sliding_doors.append({
                    "x": x, "y": gy0, "w": thickness, "h": gy1 - gy0,
                    "axis": "v", "kind": "glass", "style": door_style,
                    "trigger_radius": trigger_radius,
                })
            cur = max(cur, gy1)
        if y1 > cur:
            self.add_wall(x, cur, thickness, y1 - cur, kind=kind)

    def _paint_threshold(self, x: int, y: int, w: int, h: int, axis: str, door_style: str) -> None:
        d = ImageDraw.Draw(self.b.decal_img)
        if door_style == "brass_glass":
            sill, hi = (138, 108, 48, 232), (218, 182, 92, 210)
        elif door_style == "kitchen_steel":
            sill, hi = (128, 134, 132, 232), (194, 200, 198, 210)
        elif door_style == "rust_gate":
            sill, hi = (86, 56, 38, 238), (154, 102, 64, 210)
        elif door_style == "lab_glass":
            sill, hi = (118, 138, 144, 232), (196, 224, 230, 215)
        elif door_style == "bio_bulkhead":
            sill, hi = (64, 58, 56, 240), (62, 216, 194, 220)
        elif door_style == "gym_glass":
            sill, hi = (64, 72, 84, 232), (178, 92, 162, 210)
        elif door_style == "cloud_gate":
            sill, hi = (16, 28, 52, 238), (236, 78, 186, 226)
        else:
            sill, hi = (82, 90, 98, 225), (144, 154, 164, 200)

        if axis == "h":
            d.rectangle([x - 2, y + h - 14, x + w + 1, y + h + 3], fill=sill, outline=self.INK, width=2)
            d.line([(x + 2, y + h - 11), (x + w - 3, y + h - 11)], fill=hi, width=1)
            if door_style in ("rust_gate", "bio_bulkhead"):
                stripe_c = (156, 224, 58, 220) if door_style == "bio_bulkhead" else (204, 152, 38, 215)
                for sx in range(x + 8, x + w - 12, 16):
                    d.rectangle([sx, y + h - 1, min(x + w - 4, sx + 8), y + h + 2], fill=stripe_c)
            elif door_style == "cloud_gate":
                d.line([(x + 4, y + h), (x + w - 5, y + h)], fill=(48, 222, 248, 215), width=2)
        else:
            cx = x + w // 2
            d.rectangle([cx - 8, y - 2, cx + 8, y + h + 1], fill=sill, outline=self.INK, width=2)
            d.line([(cx - 5, y + 2), (cx - 5, y + h - 3)], fill=hi, width=1)


def check_wrap_flow_field(res: dict[str, Any]) -> tuple[int, list[tuple[int, int]]]:
    """Replicates Godot WrapFlowField (32px grid, WALL_MARGIN=18, PROP_MARGIN=16) to catch any unreachable cells."""
    W, H = int(res["width"]), int(res["height"])
    topo = str(res["topology"])
    CELL, WM, PM = 32, 18, 16
    GW, GH = W // CELL, H // CELL
    blocked = [[False] * GW for _ in range(GH)]

    for rects, m in ((res["wall_rects"], WM), (res["low_prop_rects"], PM)):
        for r in rects:
            x0, y0 = r["x"] - m, r["y"] - m
            x1, y1 = r["x"] + r["w"] + m, r["y"] + r["h"] + m
            for cy in range(GH):
                py = cy * CELL + 16
                if y0 <= py <= y1:
                    for cx in range(GW):
                        px = cx * CELL + 16
                        if x0 <= px <= x1:
                            blocked[cy][cx] = True

    sx, sy = int(res["player_spawn"][0]) // CELL, int(res["player_spawn"][1]) // CELL
    vis = [[False] * GW for _ in range(GH)]
    q = deque([(sx, sy)])
    vis[sy][sx] = True
    while q:
        cx, cy = q.popleft()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            nx = (cx + dx) % GW
            ny = cy + dy
            if topo == "torus":
                ny %= GH
            elif ny < 0 or ny >= GH:
                continue
            if not blocked[ny][nx] and not vis[ny][nx]:
                vis[ny][nx] = True
                q.append((nx, ny))

    unreach = [
        (cx * CELL + 16, cy * CELL + 16)
        for cy in range(GH)
        for cx in range(GW)
        if not blocked[cy][cx] and not vis[cy][cx]
    ]
    return len(unreach), unreach


def clear_enclosed_white_pockets(
    spr: Image.Image,
    thresh: int = 234,
    sat: int = 18,
    keep_boxes: Sequence[tuple[float, float, float, float]] = (),
) -> Image.Image:
    """Clears trapped pure-white background pockets inside open-frame cutouts while protecting gauges/paper."""
    arr = np.asarray(spr).copy()
    h, w, _ = arr.shape
    rgb = arr[:, :, :3].astype(np.int16)
    cmin = rgb.min(axis=2)
    cmax = rgb.max(axis=2)
    mask = (arr[:, :, 3] > 24) & (cmin >= thresh) & ((cmax - cmin) <= sat)
    for u0, v0, u1, v1 in keep_boxes:
        x0, y0 = max(0, int(w * u0)), max(0, int(h * v0))
        x1, y1 = min(w, int(w * u1)), min(h, int(h * v1))
        mask[y0:y1, x0:x1] = False
    arr[:, :, 3] = np.where(mask, 0, arr[:, :, 3])

    bg_curr = arr[:, :, 3] < 24
    dil = np.zeros_like(bg_curr)
    dil[1:, :] |= bg_curr[:-1, :]
    dil[:-1, :] |= bg_curr[1:, :]
    dil[:, 1:] |= bg_curr[:, :-1]
    dil[:, :-1] |= bg_curr[:, 1:]
    fringe = dil & (~bg_curr)
    lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
    light_f = fringe & (lum > 140.0) & ((cmax - cmin) < 24)
    f_a = np.clip((244.0 - lum) / 145.0, 0.0, 1.0)
    arr[:, :, 3] = np.where(
        light_f,
        np.minimum(arr[:, :, 3], (f_a * 255.0).astype(np.uint8)),
        arr[:, :, 3],
    )
    return Image.fromarray(arr, mode="RGBA")


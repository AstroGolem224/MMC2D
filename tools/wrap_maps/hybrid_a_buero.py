"""Hybrid-A 'Aus einem Guss' 3072x3072 Torus Wrap-Around Map Builder for Biom 1 (01_buero).

Assembles hand-inked Hybrid-A floor tiles, brushed-steel & frosted-teal glass walls,
freshly generated unified office furniture/props, grounded contact AO shadows, taped floor
cable runs, proximity sliding doors, swaying plant shader layers, and pixel-calibrated
monitor/smoke/copier/water-cooler/coffee animations.
"""

from __future__ import annotations

import math
import random
from collections import deque
from pathlib import Path
from typing import Any, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

from render_lib import ASSETS_DIR, WrapMapBuilder, rgba

KIT_DIR = Path(__file__).resolve().parent / "hybrid_kit" / "01_buero"
RUNTIME_HYBRID_DIR = ASSETS_DIR / "wrap_maps" / "hybrid_01_buero"
RES_HYBRID_PREFIX = "res://assets/wrap_maps/hybrid_01_buero"


# ──────────────────────────────────────────────────────────────────────────────
# CLEAN ALPHA EXTRACTION & GROUNDED AO SHADOW HELPERS
# ──────────────────────────────────────────────────────────────────────────────

def extract_clean_rgba(
    im: Image.Image,
    white_thresh: int = 230,
    sat_thresh: int = 24,
    clear_interior_pure_white: int = 247,
) -> Image.Image:
    """Extracts a hand-inked sprite from a pure #FFFFFF canvas with zero white halo fringe."""
    rgb = np.asarray(im.convert("RGB"), dtype=np.int16)
    h, w, _ = rgb.shape
    cmin = rgb.min(axis=2)
    cmax = rgb.max(axis=2)
    is_bg_cand = (cmin >= white_thresh) & ((cmax - cmin) <= sat_thresh)

    bg = np.zeros((h, w), dtype=bool)
    q: deque[tuple[int, int]] = deque()
    for x in range(w):
        if is_bg_cand[0, x]:
            bg[0, x] = True
            q.append((0, x))
        if is_bg_cand[h - 1, x] and not bg[h - 1, x]:
            bg[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if is_bg_cand[y, 0] and not bg[y, 0]:
            bg[y, 0] = True
            q.append((y, 0))
        if is_bg_cand[y, w - 1] and not bg[y, w - 1]:
            bg[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            ny, nx = cy + dy, cx + dx
            if 0 <= ny < h and 0 <= nx < w and not bg[ny, nx] and is_bg_cand[ny, nx]:
                bg[ny, nx] = True
                q.append((ny, nx))

    if clear_interior_pure_white > 0:
        pure_w = (cmin >= clear_interior_pure_white) & ((cmax - cmin) <= 10)
        bg |= pure_w

    rgba_arr = np.zeros((h, w, 4), dtype=np.uint8)
    rgba_arr[:, :, :3] = rgb.astype(np.uint8)
    rgba_arr[:, :, 3] = np.where(bg, 0, 255).astype(np.uint8)

    # 2-pass de-halo along all transparent borders so dark ink sits crisp on dark carpet
    for _ in range(2):
        bg_curr = rgba_arr[:, :, 3] < 24
        dil = np.zeros_like(bg_curr)
        dil[1:, :] |= bg_curr[:-1, :]
        dil[:-1, :] |= bg_curr[1:, :]
        dil[:, 1:] |= bg_curr[:, :-1]
        dil[:, :-1] |= bg_curr[:, 1:]
        fringe = dil & (~bg_curr)
        lum = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]
        light_f = fringe & (lum > 115.0) & ((cmax - cmin) < 28)
        f_a = np.clip((244.0 - lum) / 145.0, 0.0, 1.0)
        rgba_arr[:, :, 3] = np.where(
            light_f,
            np.minimum(rgba_arr[:, :, 3], (f_a * 255.0).astype(np.uint8)),
            rgba_arr[:, :, 3],
        )
        a_safe = np.maximum(f_a, 0.14)[:, :, None]
        clean_rgb = np.clip(
            (rgb.astype(np.float32) - (1.0 - f_a[:, :, None]) * 255.0) / a_safe, 0, 255
        ).astype(np.uint8)
        for ch in range(3):
            rgba_arr[:, :, ch] = np.where(light_f, clean_rgb[:, :, ch], rgba_arr[:, :, ch])

    return Image.fromarray(rgba_arr, mode="RGBA")


def trim_rgba(im: Image.Image, pad: int = 2) -> Image.Image:
    arr = np.asarray(im)
    ys, xs = np.where(arr[:, :, 3] > 24)
    if len(xs) == 0:
        return im
    return im.crop((
        max(0, int(xs.min()) - pad),
        max(0, int(ys.min()) - pad),
        min(im.width, int(xs.max()) + 1 + pad),
        min(im.height, int(ys.max()) + 1 + pad),
    ))


def make_contact_ao_shadow(
    spr: Image.Image,
    offset: tuple[int, int] = (4, 7),
    soft_alpha: float = 0.44,
    tight_alpha: float = 0.42,
    soft_radius: float = 6.0,
) -> tuple[Image.Image, int, int]:
    """Builds a 2-layer silhouette-grounded Ambient Occlusion + cast floor shadow."""
    pad = int(math.ceil(soft_radius * 2 + max(abs(offset[0]), abs(offset[1])) + 4))
    sw, sh = spr.size
    canvas_w = sw + pad * 2
    canvas_h = sh + pad * 2

    alpha = spr.split()[3]
    # Tight contact occlusion right around legs/edges
    tight = Image.new("L", (canvas_w, canvas_h), 0)
    tight.paste(alpha, (pad + 1, pad + 3))
    tight = tight.filter(ImageFilter.GaussianBlur(radius=1.8))

    # Broader directional cast floor shadow
    soft = Image.new("L", (canvas_w, canvas_h), 0)
    soft.paste(alpha, (pad + offset[0], pad + offset[1]))
    soft = soft.filter(ImageFilter.GaussianBlur(radius=soft_radius))

    t_arr = np.asarray(tight, dtype=np.float32) * tight_alpha
    s_arr = np.asarray(soft, dtype=np.float32) * soft_alpha
    comb = np.clip(t_arr + s_arr * (1.0 - t_arr / 255.0), 0, 210).astype(np.uint8)

    out = np.zeros((canvas_h, canvas_w, 4), dtype=np.uint8)
    out[:, :, 0] = 10
    out[:, :, 1] = 12
    out[:, :, 2] = 20
    out[:, :, 3] = comb
    return Image.fromarray(out, mode="RGBA"), pad, pad


# ──────────────────────────────────────────────────────────────────────────────
# SEAMLESS HAND-INKED FLOOR TILE COMPOSER
# ──────────────────────────────────────────────────────────────────────────────

def _slice_4x4_tiles(path: Path, tile_px: int = 64) -> list[Image.Image]:
    """Slices a 4x4 seamless hand-inked sheet into 16 crisp tile_px x tile_px tiles."""
    sheet = Image.open(path).convert("RGBA")
    cw = sheet.width // 4
    ch = sheet.height // 4
    tiles: list[Image.Image] = []
    for row in range(4):
        for col in range(4):
            sub = sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
            tiles.append(sub.resize((tile_px, tile_px), Image.Resampling.LANCZOS))
    return tiles


def build_shuffled_floor(
    w: int,
    h: int,
    sheet_path: Path,
    seed: int,
    tile_px: int = 64,
    checker_preserve: bool = False,
    rgb_mul: tuple[float, float, float] = (1.0, 1.0, 1.0),
    sat_factor: float = 1.0,
    bright_factor: float = 1.0,
) -> Image.Image:
    """Tiles a region seamlessly with shuffled 64x64 hand-inked tiles (0px Torus wrap seams)."""
    tiles = _slice_4x4_tiles(sheet_path, tile_px)
    if checker_preserve:
        even_tiles = [tiles[r * 4 + c] for r in range(4) for c in range(4) if (r + c) % 2 == 0]
        odd_tiles = [tiles[r * 4 + c] for r in range(4) for c in range(4) if (r + c) % 2 == 1]

    rng = random.Random(seed)
    out = Image.new("RGBA", (w, h), (40, 40, 48, 255))
    nx = (w + tile_px - 1) // tile_px
    ny = (h + tile_px - 1) // tile_px
    for ty in range(ny):
        for tx in range(nx):
            if checker_preserve:
                pool = even_tiles if ((tx + ty) % 2 == 0) else odd_tiles
                t = rng.choice(pool)
            else:
                t = rng.choice(tiles)
            # Deterministic subtle orientation variation (keeps ink grout lines aligned!)
            rot = rng.randint(0, 3)
            if rot == 1:
                t = t.transpose(Image.Transpose.ROTATE_90)
            elif rot == 2:
                t = t.transpose(Image.Transpose.ROTATE_180)
            elif rot == 3:
                t = t.transpose(Image.Transpose.ROTATE_270)
            if rng.random() < 0.5:
                t = t.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            out.paste(t, (tx * tile_px, ty * tile_px))

    if sat_factor != 1.0 or bright_factor != 1.0 or rgb_mul != (1.0, 1.0, 1.0):
        rgb = out.convert("RGB")
        if sat_factor != 1.0:
            rgb = ImageEnhance.Color(rgb).enhance(sat_factor)
        if bright_factor != 1.0:
            rgb = ImageEnhance.Brightness(rgb).enhance(bright_factor)
        if rgb_mul != (1.0, 1.0, 1.0):
            arr = np.asarray(rgb, dtype=np.float32)
            arr[:, :, 0] *= rgb_mul[0]
            arr[:, :, 1] *= rgb_mul[1]
            arr[:, :, 2] *= rgb_mul[2]
            rgb = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), mode="RGB")
        out = Image.merge("RGBA", (*rgb.split(), out.split()[3]))
    return out


# ──────────────────────────────────────────────────────────────────────────────
# HYBRID-A BRUSHED-STEEL & FROSTED-GLASS WALL RENDERER
# ──────────────────────────────────────────────────────────────────────────────

class HybridWallPainter:
    """Renders brushed gunmetal steel walls & frosted teal glass partitions matching Hybrid A."""

    INK = (22, 26, 33, 255)
    RIVET_DARK = (32, 37, 45, 255)
    RIVET_HI = (146, 158, 168, 255)

    def __init__(self, builder: WrapMapBuilder, steel_tex_path: Path) -> None:
        self.b = builder
        steel = Image.open(steel_tex_path).convert("RGB").resize((512, 512), Image.Resampling.LANCZOS)
        # Tile steel surface across full map once so any wall segment samples real brushed steel
        self.steel_full = Image.new("RGBA", (builder.width, builder.height), (96, 106, 114, 255))
        for y in range(0, builder.height, 512):
            for x in range(0, builder.width, 512):
                self.steel_full.paste(steel.convert("RGBA"), (x, y))
        self.steel_cap = ImageEnhance.Brightness(self.steel_full.convert("RGB")).enhance(0.92).convert("RGBA")
        self.steel_face = ImageEnhance.Brightness(self.steel_full.convert("RGB")).enhance(0.76).convert("RGBA")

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

        # Grounded Ambient Occlusion & directional floor shadow (softly blurred in export)
        sd = ImageDraw.Draw(self.b.shadow_img)
        sd.rectangle([x + 3, y + h, min(self.b.width, x + w + 14), min(self.b.height, y + h + 18)], fill=(10, 12, 20, 112))
        sd.rectangle([x + w, y + 4, min(self.b.width, x + w + 14), min(self.b.height, y + h + 16)], fill=(10, 12, 20, 88))
        # Tight dark contact AO hugging base
        sd.rectangle([x, y + h, min(self.b.width, x + w + 4), min(self.b.height, y + h + 5)], fill=(8, 10, 16, 130))

        fh = min(face_height, max(10, h // 2))
        cap_h = max(8, h - fh)
        is_horiz = w >= h

        # 1) Paste brushed-steel cap onto wall_base AND wall_top
        cap_crop = self.steel_cap.crop((x, y, x + w, y + cap_h))
        self.b.wall_base_img.paste(cap_crop, (x, y))
        self.b.wall_top_img.paste(cap_crop, (x, y))

        wb = ImageDraw.Draw(self.b.wall_base_img)
        wt = ImageDraw.Draw(self.b.wall_top_img)

        # Panel seams, bevel highlights, rivets, and crisp ink outline on cap
        for d in (wb, wt):
            # Subtle brushed steel top bevel highlight & bottom lip shadow
            d.rectangle([x + 2, y + 2, x + w - 3, y + 4], fill=(154, 166, 176, 155))
            d.rectangle([x + 2, y + cap_h - 4, x + w - 3, y + cap_h - 2], fill=(44, 50, 58, 180))
            # Inner framed trim rail
            if w >= 16 and cap_h >= 14:
                d.rectangle([x + 5, y + 5, x + w - 6, y + cap_h - 6], outline=(56, 64, 72, 180), width=1)
            # Panel seam joints + rivets
            if is_horiz:
                step = 96
                for sx in range(x + step, x + w - 20, step):
                    d.line([(sx, y + 2), (sx, y + cap_h - 2)], fill=self.INK, width=2)
                    d.line([(sx + 2, y + 3), (sx + 2, y + cap_h - 3)], fill=(150, 162, 172, 130), width=1)
                    if cap_h >= 14:
                        for rx in (sx - 6, sx + 6):
                            for ry in (y + 6, y + cap_h - 7):
                                d.ellipse([rx - 1, ry - 1, rx + 1, ry + 1], fill=self.RIVET_DARK)
                                d.point((rx - 1, ry - 1), fill=self.RIVET_HI)
            else:
                step = 96
                for sy in range(y + step, y + h - 24, step):
                    if sy < y + cap_h - 4:
                        d.line([(x + 2, sy), (x + w - 2, sy)], fill=self.INK, width=2)
                        d.line([(x + 3, sy + 2), (x + w - 3, sy + 2)], fill=(150, 162, 172, 130), width=1)
                        if w >= 20:
                            for ry in (sy - 6, sy + 6):
                                for rx in (x + 7, x + w - 8):
                                    d.ellipse([rx - 1, ry - 1, rx + 1, ry + 1], fill=self.RIVET_DARK)
                                    d.point((rx - 1, ry - 1), fill=self.RIVET_HI)
            d.rectangle([x, y, x + w - 1, y + cap_h - 1], outline=self.INK, width=2)

        # 2) South 3/4 Front Face (frosted-teal glass OR riveted brushed steel)
        fy0 = y + cap_h
        fy1 = y + h - 1
        face_h = fy1 - fy0 + 1
        if kind == "glass" and is_horiz and face_h >= 12:
            # Frosted-teal glass partition wall (matching hybrid_a_ink_forward.png!)
            pane = Image.new("RGBA", (w, face_h), (0, 0, 0, 0))
            pd = ImageDraw.Draw(pane)
            # Soft frosted teal vertical gradient
            for row in range(face_h):
                u = row / max(1, face_h - 1)
                r = int(126 - u * 24)
                g = int(172 - u * 24)
                b_c = int(178 - u * 20)
                pd.line([(0, row), (w - 1, row)], fill=(r, g, b_c, 224))
            # Diagonal frosted specular sheen streaks
            for sx in range(8, w - 10, 48):
                pd.line([(sx, face_h - 3), (sx + 16, 2)], fill=(224, 246, 250, 105), width=4)
                pd.line([(sx + 8, face_h - 3), (sx + 20, 2)], fill=(224, 246, 250, 65), width=2)
            # Top & bottom steel channel frame
            pd.rectangle([0, 0, w - 1, 3], fill=(72, 82, 92, 255))
            pd.rectangle([0, face_h - 4, w - 1, face_h - 1], fill=(58, 66, 74, 255))
            # Riveted vertical steel mullions every 64px
            for mx in range(0, w, 64):
                m_end = min(w - 1, mx + 6)
                pd.rectangle([mx, 0, m_end, face_h - 1], fill=(82, 92, 102, 255), outline=self.INK, width=1)
                pd.line([(mx + 1, 2), (mx + 1, face_h - 3)], fill=(142, 154, 164, 190), width=1)
            pd.rectangle([w - 7, 0, w - 1, face_h - 1], fill=(82, 92, 102, 255), outline=self.INK, width=1)
            pd.rectangle([0, 0, w - 1, face_h - 1], outline=self.INK, width=2)
            self.b.wall_base_img.alpha_composite(pane, (x, fy0))

            # Subtle, dialed-back cool frosted-glass reflection on the hallway floor right south
            if glass_south_sheen and y + h + 30 < self.b.height:
                sheen_h = 30
                yy, xx = np.mgrid[0:sheen_h, 0:w]
                fade_y = (1.0 - yy / float(sheen_h)) ** 1.8
                fade_x = np.clip(np.minimum(xx, w - 1 - xx) / 14.0, 0.0, 1.0)
                alpha_s = (fade_y * fade_x * 42.0).astype(np.uint8)
                s_arr = np.zeros((sheen_h, w, 4), dtype=np.uint8)
                s_arr[:, :, 0] = 112
                s_arr[:, :, 1] = 182
                s_arr[:, :, 2] = 188
                s_arr[:, :, 3] = alpha_s
                self.b.decal_img.alpha_composite(Image.fromarray(s_arr, mode="RGBA"), (x, y + h))
        else:
            # Solid brushed-steel wall face with baseboard trim & vertical panel seams
            face_crop = self.steel_face.crop((x, fy0, x + w, fy1 + 1))
            self.b.wall_base_img.paste(face_crop, (x, fy0))
            for rx in range(x + 64, x + w - 12, 64):
                wb.line([(rx, fy0 + 2), (rx, fy1 - 3)], fill=(38, 44, 52, 210), width=2)
                wb.line([(rx + 2, fy0 + 2), (rx + 2, fy1 - 3)], fill=(134, 146, 156, 120), width=1)
            # Baseboard kick-plate
            wb.rectangle([x + 1, fy1 - 4, x + w - 2, fy1 - 1], fill=(46, 52, 60, 235))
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
                self._paint_door_threshold(gx0, y, gx1 - gx0, thickness, axis="h", door_style=door_style)
                door_entry: dict[str, Any] = {
                    "x": gx0, "y": y, "w": gx1 - gx0, "h": thickness,
                    "axis": "h", "kind": "glass", "trigger_radius": trigger_radius,
                }
                if door_style != "glass":
                    door_entry["style"] = door_style
                self.b.sliding_doors.append(door_entry)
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
                self._paint_door_threshold(x, gy0, thickness, gy1 - gy0, axis="v", door_style=door_style)
                door_entry: dict[str, Any] = {
                    "x": x, "y": gy0, "w": thickness, "h": gy1 - gy0,
                    "axis": "v", "kind": "glass", "trigger_radius": trigger_radius,
                }
                if door_style != "glass":
                    door_entry["style"] = door_style
                self.b.sliding_doors.append(door_entry)
            cur = max(cur, gy1)
        if y1 > cur:
            self.add_wall(x, cur, thickness, y1 - cur, kind=kind)

    def _paint_door_threshold(
        self, x: int, y: int, w: int, h: int, axis: str, door_style: str = "glass"
    ) -> None:
        """Paints a clean brushed-steel (or armored airlock) doorway threshold sill onto the floor decal layer."""
        d = ImageDraw.Draw(self.b.decal_img)
        if axis == "h":
            if door_style == "airlock":
                d.rectangle([x - 2, y + h - 16, x + w + 1, y + h + 5], fill=(58, 66, 76, 240), outline=self.INK, width=2)
                d.line([(x + 2, y + h - 13), (x + w - 3, y + h - 13)], fill=(142, 158, 172, 210), width=1)
                for sx in range(x + 8, x + w - 12, 16):
                    d.rectangle([sx, y + h + 1, min(x + w - 4, sx + 8), y + h + 4], fill=(214, 172, 44, 215))
            else:
                d.rectangle([x, y + h - 12, x + w - 1, y + h + 2], fill=(92, 100, 108, 225), outline=self.INK, width=1)
                d.line([(x + 2, y + h - 10), (x + w - 3, y + h - 10)], fill=(148, 158, 166, 200), width=1)
        else:
            if door_style == "airlock":
                cx = x + w // 2
                d.rectangle([cx - 10, y - 2, cx + 10, y + h + 1], fill=(58, 66, 76, 240), outline=self.INK, width=2)
                d.line([(cx - 8, y + 2), (cx - 8, y + h - 3)], fill=(142, 158, 172, 210), width=1)
                for sy in range(y + 8, y + h - 12, 16):
                    d.rectangle([cx + 6, sy, cx + 9, min(y + h - 4, sy + 8)], fill=(214, 172, 44, 215))
            else:
                d.rectangle([x + w // 2 - 7, y, x + w // 2 + 7, y + h - 1], fill=(92, 100, 108, 225), outline=self.INK, width=1)
                d.line([(x + w // 2 - 5, y + 2), (x + w // 2 - 5, y + h - 3)], fill=(148, 158, 166, 200), width=1)


# ──────────────────────────────────────────────────────────────────────────────
# HAND-INKED FLOOR DECALS (CABLES, VENTS, WEAR MARKS, FOOTPRINTS)
# ──────────────────────────────────────────────────────────────────────────────

def draw_taped_cable_run(
    decal_img: Image.Image,
    points: Sequence[tuple[int, int]],
    n_strands: int = 2,
    tape_indices: Sequence[int] = (1,),
) -> None:
    """Draws hand-inked multi-strand black power cables taped down with gray duct-tape strips."""
    d = ImageDraw.Draw(decal_img)
    pts = list(points)
    # Soft grounded shadow under cable bundle
    for s in range(n_strands):
        off = (s - (n_strands - 1) * 0.5) * 4.5
        spts = [(int(px + off + 2), int(py + off * 0.6 + 3)) for px, py in pts]
        d.line(spts, fill=(10, 12, 20, 75), width=5, joint="curve")
    # Dark ink cable strands + subtle rubber sheen highlight
    for s in range(n_strands):
        off = (s - (n_strands - 1) * 0.5) * 4.5
        cpts = [(int(px + off), int(py + off * 0.6)) for px, py in pts]
        d.line(cpts, fill=(20, 22, 28, 245), width=5, joint="curve")
        d.line(cpts, fill=(58, 62, 70, 245), width=2, joint="curve")
    # Angled gray duct-tape strips pinning cables to carpet
    for idx in tape_indices:
        if 0 <= idx < len(pts) - 1:
            x0, y0 = pts[idx]
            x1, y1 = pts[idx + 1]
            mx, my = (x0 + x1) * 0.5, (y0 + y1) * 0.5
            ang = math.atan2(y1 - y0, x1 - x0) + math.pi * 0.5 + 0.14
            tx, ty = math.cos(ang) * 10.0, math.sin(ang) * 10.0
            nx, ny = -math.sin(ang) * 4.0, math.cos(ang) * 4.0
            poly = [
                (mx - tx - nx, my - ty - ny),
                (mx + tx - nx, my + ty - ny),
                (mx + tx + nx, my + ty + ny),
                (mx - tx + nx, my - ty + ny),
            ]
            d.polygon(poly, fill=(122, 126, 132, 235), outline=(26, 30, 36, 245))


def draw_floor_vent_grate(decal_img: Image.Image, cx: int, cy: int, horizontal: bool = True) -> None:
    """Draws a crisp hand-inked brushed-steel floor air vent grate."""
    d = ImageDraw.Draw(decal_img)
    w, h = (44, 24) if horizontal else (24, 44)
    x0, y0 = cx - w // 2, cy - h // 2
    d.rectangle([x0 - 1, y0 - 1, x0 + w, y0 + h], fill=(16, 20, 26, 120))
    d.rectangle([x0, y0, x0 + w - 1, y0 + h - 1], fill=(88, 96, 104, 240), outline=(24, 28, 34, 250), width=2)
    d.rectangle([x0 + 3, y0 + 3, x0 + w - 4, y0 + h - 4], fill=(32, 36, 42, 245))
    if horizontal:
        for lx in range(x0 + 6, x0 + w - 5, 5):
            d.line([(lx, y0 + 4), (lx, y0 + h - 5)], fill=(98, 106, 114, 235), width=2)
    else:
        for ly in range(y0 + 6, y0 + h - 5, 5):
            d.line([(x0 + 4, ly), (x0 + w - 5, ly)], fill=(98, 106, 114, 235), width=2)


def draw_subtle_scuffs_and_stains(decal_img: Image.Image, rng: random.Random) -> None:
    """Adds restrained corporate grime: faint carpet caster scuffs, coffee rings, dusty shoe prints."""
    d = ImageDraw.Draw(decal_img)
    # Subtle hallway dusty footprints along corridor lanes
    corridor_tracks = [
        [(112, 420), (126, 456), (110, 492), (124, 528)],
        [(1490, 620), (1506, 658), (1492, 694)],
        [(820, 1478), (856, 1492), (892, 1476), (928, 1490)],
        [(2060, 1564), (2096, 1550), (2132, 1566)],
        [(1548, 2240), (1532, 2278), (1546, 2316)],
    ]
    for track in corridor_tracks:
        for i, (fx, fy) in enumerate(track):
            horiz = len(track) > 1 and abs(track[1][0] - track[0][0]) > abs(track[1][1] - track[0][1])
            if horiz:
                d.ellipse([fx - 9, fy - 4, fx + 3, fy + 4], fill=(78, 76, 74, 34))
                d.ellipse([fx + 5, fy - 3, fx + 11, fy + 3], fill=(78, 76, 74, 30))
            else:
                d.ellipse([fx - 4, fy - 9, fx + 4, fy + 3], fill=(78, 76, 74, 34))
                d.ellipse([fx - 3, fy + 5, fx + 3, fy + 11], fill=(78, 76, 74, 30))

    # Faint coffee stains / dark carpet scuffs inside quadrants
    stain_spots = [
        (740, 355), (1120, 745), (340, 820), (960, 1180),
        (2020, 460), (2640, 960), (620, 1980), (1040, 2660),
        (2340, 2060), (2420, 2460),
    ]
    for sx, sy in stain_spots:
        r = rng.randint(10, 18)
        d.ellipse([sx - r, sy - r, sx + r, sy + r], fill=(42, 32, 34, 32))
        d.ellipse([sx - r + 4, sy - r + 3, sx + r - 3, sy + r - 4], fill=(32, 26, 30, 26))


def _slice_8x8_tiles(path: Path, tile_px: int = 32) -> list[Image.Image]:
    """Slices an 8x8 seamless hand-inked ceramic sheet into 64 crisp tile_px x tile_px tiles."""
    sheet = Image.open(path).convert("RGBA")
    cw = sheet.width // 8
    ch = sheet.height // 8
    tiles: list[Image.Image] = []
    for row in range(8):
        for col in range(8):
            sub = sheet.crop((col * cw, row * ch, (col + 1) * cw, (row + 1) * ch))
            tiles.append(sub.resize((tile_px, tile_px), Image.Resampling.LANCZOS))
    return tiles


def build_restroom_tile_floor(w: int, h: int, sheet_path: Path, seed: int, tile_px: int = 32) -> Image.Image:
    """Tiles the enclosed restroom floor with shuffled 32x32 hand-inked ceramic bathroom tiles."""
    tiles = _slice_8x8_tiles(sheet_path, tile_px)
    rng = random.Random(seed)
    out = Image.new("RGBA", (w, h), (96, 114, 118, 255))
    nx = (w + tile_px - 1) // tile_px
    ny = (h + tile_px - 1) // tile_px
    for ty in range(ny):
        for tx in range(nx):
            t = rng.choice(tiles)
            rot = rng.randint(0, 3)
            if rot == 1:
                t = t.transpose(Image.Transpose.ROTATE_90)
            elif rot == 2:
                t = t.transpose(Image.Transpose.ROTATE_180)
            elif rot == 3:
                t = t.transpose(Image.Transpose.ROTATE_270)
            out.paste(t, (tx * tile_px, ty * tile_px))
    return out


def paint_open_lounge_rug(
    floor_img: Image.Image,
    decal_img: Image.Image,
    x: int,
    y: int,
    w: int,
    h: int,
    carpet_sheet: Path,
    seed: int = 199,
) -> None:
    """Inlays a clean open-floor lounge mat/rug for the wall-less SE Coffee Corner."""
    rug = build_shuffled_floor(
        w, h, carpet_sheet, seed=seed, tile_px=64,
        sat_factor=0.55, bright_factor=0.92, rgb_mul=(0.94, 0.96, 1.04),
    )
    floor_img.paste(rug, (x, y))
    d = ImageDraw.Draw(decal_img)
    # Crisp stitched carpet-mat border (NO walls!)
    d.rectangle([x, y, x + w - 1, y + h - 1], outline=(24, 28, 36, 235), width=3)
    d.rectangle([x + 6, y + 6, x + w - 7, y + h - 7], outline=(112, 120, 134, 155), width=1)


# ──────────────────────────────────────────────────────────────────────────────
# MAIN BUILDER — BIOM 1 (01_buero) HYBRID A (HUMAN-SCALE CALIBRATED TO KLAUS!)
# ──────────────────────────────────────────────────────────────────────────────

def build_01_buero_hybrid_a() -> dict[str, Any]:
    W, H = 3072, 3072
    b = WrapMapBuilder("01_buero", "Büro-Komplex", "torus", W, H, seed=101, readability_darken=0.88)
    b.texture_filter = "linear"
    rng = random.Random(101)
    RUNTIME_HYBRID_DIR.mkdir(parents=True, exist_ok=True)

    # ── 1) Seamless 3072x3072 Hand-Inked Hybrid-A Floors ──────────────────────
    hall_img = build_shuffled_floor(
        W, H, KIT_DIR / "tile_hallway_linoleum.png", seed=101, tile_px=64, bright_factor=0.98
    )
    b.floor_img = hall_img

    q_nw = (192, 192, 1152, 1152)     # A: Open-plan office bullpen (rich varied workstations)
    q_ne = (1728, 192, 1152, 1152)    # B: Executive conference & lounge suite (calibrated scale)
    q_sw = (192, 1728, 1152, 1152)    # D: Print, mailroom & archive wing (rich variety)
    # C (SE zone 1728..2880, 1728..2880):
    #   - Enclosed Corporate Restroom / Toilettenraum (640x768) in NE of SE
    #   - Open Coffee Corner WITHOUT own walls right along the Restroom's South exterior wall!
    q_wc = (2240, 1728, 640, 768)

    b.floor_img.paste(
        build_shuffled_floor(1152, 1152, KIT_DIR / "tile_carpet_indigo.png", seed=111, tile_px=64),
        (q_nw[0], q_nw[1]),
    )
    b.floor_img.paste(
        build_shuffled_floor(
            1152, 1152, KIT_DIR / "tile_carpet_indigo.png", seed=112, tile_px=64,
            rgb_mul=(1.08, 0.94, 0.98),
        ),
        (q_ne[0], q_ne[1]),
    )
    b.floor_img.paste(
        build_shuffled_floor(
            1152, 1152, KIT_DIR / "tile_carpet_indigo.png", seed=113, tile_px=64,
            sat_factor=0.32, bright_factor=0.96, rgb_mul=(0.96, 1.00, 1.04),
        ),
        (q_sw[0], q_sw[1]),
    )
    # Enclosed Corporate Restroom ceramic tile floor (2240..2880, 1728..2496)
    b.floor_img.paste(
        build_restroom_tile_floor(q_wc[2], q_wc[3], KIT_DIR / "tile_restroom_ceramic.png", seed=118, tile_px=32),
        (q_wc[0], q_wc[1]),
    )
    # Open Coffee Corner stitched mat directly south of Restroom exterior wall (NO enclosing walls!)
    paint_open_lounge_rug(b.floor_img, b.decal_img, 2240, 2496, 640, 384, KIT_DIR / "tile_carpet_indigo.png", seed=199)

    # ── 2) Subtle Hallway Vents, Scuffs & Restrained Overhead Fluorescent Pools ─
    for hx in (96, 1536, 2976):
        for hy in range(256, H, 512):
            b.paint_light_pool(hx, hy, 120, 86, (206, 232, 238), peak_alpha=15)
            b.add_animated_prop(hx - 28, hy - 8, 56, 16, "hallway_fluorescent", color=(198, 234, 240), speed=0.9)
    for hy in (96, 1536, 2976):
        for hx in range(448, W, 512):
            b.paint_light_pool(hx, hy, 110, 86, (206, 232, 238), peak_alpha=15)
            draw_floor_vent_grate(b.decal_img, hx, hy, horizontal=True)
    for hx, hy in [(152, 680), (152, 2380), (1492, 920), (1580, 2120), (2918, 720), (2918, 2240)]:
        draw_floor_vent_grate(b.decal_img, hx, hy, horizontal=False)
    draw_subtle_scuffs_and_stains(b.decal_img, rng)

    # ── 3) Brushed-Steel & Frosted-Glass Walls + Automatic Sliding Doors ──────
    wp = HybridWallPainter(b, KIT_DIR / "tex_steel_wall.png")
    WT = 48

    def build_quadrant_walls(qx: int, qy: int, qw: int, qh: int, glass_north: bool = False, glass_south: bool = False) -> None:
        mx = qx + qw // 2
        my = qy + qh // 2
        gap = 136
        wp.add_segmented_h(qx, qx + qw, qy, WT, [(mx - gap, mx + gap)], kind=("glass" if glass_north else "solid"), add_doors=True)
        wp.add_segmented_h(qx, qx + qw, qy + qh - WT, WT, [(mx - gap, mx + gap)], kind=("glass" if glass_south else "solid"), add_doors=True)
        wp.add_segmented_v(qx, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True)
        wp.add_segmented_v(qx + qw - WT, qy + WT, qy + qh - WT, WT, [(my - gap, my + gap)], kind="solid", add_doors=True)

    build_quadrant_walls(*q_nw, glass_south=True)
    build_quadrant_walls(*q_ne, glass_north=True, glass_south=True)
    build_quadrant_walls(*q_sw, glass_north=True)

    # Enclosed Corporate Restroom walls (SE: 2240..2880, 1728..2496) with 2 sliding doors (West & East)!
    # South wall stays 100% solid & unbroken so the open Coffee Corner backs cleanly against it!
    wx, wy, ww, wh = q_wc
    wp.add_wall(wx, wy, ww, WT, kind="solid")  # Solid north wall for stalls + sink vanity
    wp.add_wall(wx, wy + wh - WT, ww, WT, kind="solid")  # Solid south wall backing the open Coffee Corner
    wp.add_segmented_v(wx, wy + WT, wy + wh - WT, WT, [(wy + 384, wy + 608)], kind="solid", add_doors=True)  # West restroom door (near coffee corner)
    wp.add_segmented_v(wx + ww - WT, wy + WT, wy + wh - WT, WT, [(wy + 416, wy + 640)], kind="solid", add_doors=True)  # East restroom door (corridor loop)

    # Outer wrap-seam framing walls (aligned seamlessly across N<->S and E<->W edges)
    for seg_x0, seg_x1 in [(384, 1152), (1920, 2688)]:
        wp.add_wall(seg_x0, 0, seg_x1 - seg_x0, 32, kind="solid", face_height=14)
        wp.add_wall(seg_x0, H - 32, seg_x1 - seg_x0, 32, kind="solid", face_height=14)
    for seg_y0, seg_y1 in [(384, 1152), (1920, 2688)]:
        wp.add_wall(0, seg_y0, 32, seg_y1 - seg_y0, kind="solid", face_height=14)
        wp.add_wall(W - 32, seg_y0, 32, seg_y1 - seg_y0, kind="solid", face_height=14)

    # ── 4) Extract All Fresh Hybrid-A Sprites (Zero Old Assets, Zero White Holes!) ──
    # Use clear_interior_pure_white=0 on furniture so white papers, mugs, toilets & sinks stay 100% opaque!
    cub_a = trim_rgba(extract_clean_rgba(Image.open(KIT_DIR / "prop_cubicle_island_a.png"), 230, 24, 0))
    cub_b = trim_rgba(extract_clean_rgba(Image.open(KIT_DIR / "prop_cubicle_island_b.png"), 230, 24, 0))
    conf_tbl = trim_rgba(extract_clean_rgba(Image.open(KIT_DIR / "prop_conference_table.png"), 230, 24, 0))

    kset_raw = Image.open(KIT_DIR / "prop_kitchen_set.png")
    cafe_table = trim_rgba(extract_clean_rgba(kset_raw.crop((112, 572, 536, 964)), 230, 24, 0))
    vending_machine = trim_rgba(extract_clean_rgba(kset_raw.crop((636, 548, 888, 956)), 230, 24, 0))

    kit_raw = Image.open(KIT_DIR / "prop_office_kit.png")
    planter_1 = trim_rgba(extract_clean_rgba(kit_raw.crop((32, 92, 400, 344)), 222, 26, 224))
    planter_2 = trim_rgba(extract_clean_rgba(kit_raw.crop((420, 76, 764, 344)), 222, 26, 224))
    water_cooler = trim_rgba(extract_clean_rgba(kit_raw.crop((820, 56, 964, 368)), 228, 24, 0))
    copier = trim_rgba(extract_clean_rgba(kit_raw.crop((992, 80, 1312, 368)), 230, 24, 0))
    filing_double = trim_rgba(extract_clean_rgba(kit_raw.crop((60, 412, 304, 700)), 228, 24, 0))
    archive_table = trim_rgba(extract_clean_rgba(kit_raw.crop((340, 432, 740, 700)), 230, 24, 0))
    whiteboard = trim_rgba(extract_clean_rgba(kit_raw.crop((764, 432, 1120, 704)), 232, 22, 0))
    trash_bin = trim_rgba(extract_clean_rgba(kit_raw.crop((1156, 544, 1276, 700)), 226, 24, 0))

    # Office Variety Kit (11 distinct props!)
    var_raw = Image.open(KIT_DIR / "prop_office_variety_kit.png")
    desk_2seat = trim_rgba(extract_clean_rgba(var_raw.crop((40, 148, 420, 372)), 230, 24, 0))
    manager_desk = trim_rgba(extract_clean_rgba(var_raw.crop((452, 128, 756, 372)), 230, 24, 0))
    bookshelf = trim_rgba(extract_clean_rgba(var_raw.crop((800, 60, 980, 364)), 230, 24, 0))
    shredder = trim_rgba(extract_clean_rgba(var_raw.crop((1024, 184, 1146, 364)), 230, 24, 0))
    mail_cart = trim_rgba(extract_clean_rgba(var_raw.crop((1142, 192, 1296, 364)), 230, 24, 0))
    lounge_sofa = trim_rgba(extract_clean_rgba(var_raw.crop((56, 464, 404, 700)), 230, 24, 0))
    coffee_bar = trim_rgba(extract_clean_rgba(var_raw.crop((452, 452, 748, 696)), 230, 24, 0))
    coat_rack = trim_rgba(extract_clean_rgba(var_raw.crop((792, 420, 896, 700)), 230, 24, 246))
    floor_lamp = trim_rgba(extract_clean_rgba(var_raw.crop((900, 424, 976, 700)), 230, 24, 0))
    supply_locker = trim_rgba(extract_clean_rgba(var_raw.crop((1040, 412, 1190, 700)), 230, 24, 0))
    archive_boxes = trim_rgba(extract_clean_rgba(var_raw.crop((1186, 556, 1276, 700)), 230, 24, 0))

    # Corporate Restroom Kit + 90-degree Side-Mounted Wall Props!
    wc_raw = Image.open(KIT_DIR / "prop_restroom_kit.png")
    wc_stalls_3 = trim_rgba(extract_clean_rgba(wc_raw.crop((64, 56, 528, 392)), 230, 24, 0))
    # Clear the small enclosed #FFFFFF transom gap above the closed middle stall door (top 32% only -> preserves white toilets below!)
    st_arr = np.asarray(wc_stalls_3).copy()
    st_top = int(st_arr.shape[0] * 0.32)
    top_rgb = st_arr[:st_top, :, :3].astype(np.int16)
    transom_w = (top_rgb.min(axis=2) >= 242) & ((top_rgb.max(axis=2) - top_rgb.min(axis=2)) <= 14)
    st_arr[:st_top, :, 3] = np.where(transom_w, 0, st_arr[:st_top, :, 3])
    wc_stalls_3 = Image.fromarray(st_arr, mode="RGBA")
    wc_vanity_3 = trim_rgba(extract_clean_rgba(wc_raw.crop((572, 112, 972, 368)), 230, 24, 0))
    wet_floor_sign = trim_rgba(extract_clean_rgba(wc_raw.crop((164, 500, 298, 700)), 230, 24, 248))
    mop_bucket = trim_rgba(extract_clean_rgba(wc_raw.crop((294, 428, 440, 704)), 230, 24, 0))
    janitor_cart = trim_rgba(extract_clean_rgba(wc_raw.crop((1052, 444, 1248, 704)), 230, 24, 0))

    # 90-degree side-mounted restroom props (urinals flush to EAST wall; hand-dryer + bin flush to WEST wall!)
    wc_side_raw = Image.open(KIT_DIR / "prop_restroom_side_wall.png")
    wc_urinals_east = trim_rgba(extract_clean_rgba(wc_side_raw.crop((320, 56, 536, 698)), 175, 22, 0))
    wc_dryer_west = trim_rgba(extract_clean_rgba(wc_side_raw.crop((820, 112, 964, 656)), 175, 22, 0))

    # Export runtime transparent Hybrid-A sprites for swaying plants & destructibles!
    planter_1.save(RUNTIME_HYBRID_DIR / "planter_sway_1.png", optimize=True)
    planter_2.save(RUNTIME_HYBRID_DIR / "planter_sway_2.png", optimize=True)
    water_cooler.save(RUNTIME_HYBRID_DIR / "hybrid_water_cooler.png", optimize=True)
    vending_machine.save(RUNTIME_HYBRID_DIR / "hybrid_vending_machine.png", optimize=True)

    PROP_SCALE = 0.68  # Calibrated 1:1 to playable character height (~74px = 1.80m -> ~41px/m)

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
    ) -> tuple[int, int, int, int]:
        """Places a 1:1 human-calibrated Hybrid-A sprite with grounded 2-layer AO shadow."""
        s = spr.transpose(Image.Transpose.FLIP_LEFT_RIGHT) if flip_x else spr
        nw = max(14, int(round(target_w * PROP_SCALE)))
        nh = max(8, int(round(s.height * (nw / max(1, s.width)))))
        resized = s.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx - nw // 2
        y0 = cy - nh // 2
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

    def place_swaying_plant(cx: int, cy: int, variant: int = 1, target_w: int = 114) -> None:
        """Bakes grounded AO shadow + collision, and registers shader-animated swaying planter."""
        spr = planter_1 if variant == 1 else planter_2
        nw = max(24, int(round(target_w * PROP_SCALE)))
        nh = max(16, int(round(spr.height * (nw / max(1, spr.width)))))
        resized = spr.resize((nw, nh), Image.Resampling.LANCZOS)
        x0 = cx - nw // 2
        y0 = cy - nh // 2
        ao, px_pad, py_pad = make_contact_ao_shadow(resized, offset=(2, 4), soft_alpha=0.38, tight_alpha=0.44)
        b._alpha_composite_wrapped(b.shadow_img, ao, x0 - px_pad, y0 - py_pad)
        box_y = int(y0 + nh * 0.56)
        box_h = max(16, int(nh * 0.42))
        b.low_prop_rects.append({"x": x0 + 4, "y": box_y, "w": nw - 8, "h": box_h, "kind": "planter"})
        b.swaying_plants.append({
            "x": x0, "y": y0, "w": nw, "h": nh,
            "tex": f"{RES_HYBRID_PREFIX}/planter_sway_{variant}.png",
            "anchor_y": 0.62 if variant == 1 else 0.65,
            "phase": round(rng.uniform(0.0, math.tau), 3),
            "speed": round(rng.uniform(1.25, 1.65), 3),
            "amp": round(rng.uniform(2.6, 3.4), 2),
        })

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
        aw = max(6, int(round(nw * (u1 - u0))))
        ah = max(6, int(round(nh * (v1 - v0))))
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

    def draw_wall_outlet(ox: int, oy: int) -> None:
        od = ImageDraw.Draw(b.decal_img)
        od.rectangle([ox - 5, oy - 5, ox + 5, oy + 5], fill=(78, 86, 94, 245), outline=(22, 26, 33, 255), width=2)
        od.rectangle([ox - 2, oy - 2, ox + 2, oy + 2], fill=(42, 48, 56, 255))

    def place_cubicle(cx: int, cy: int, is_a: bool, add_crt: bool = True) -> tuple[int, int, int, int]:
        spr = cub_a if is_a else cub_b
        box = place_prop(spr, cx, cy, target_w=252, col_inset=(0.14, 0.14, 0.14, 0.12), kind="cubicle_island")
        if not add_crt:
            return box
        if is_a:
            add_screen_quad(
                box,
                ((0.3333, 0.4959), (0.3889, 0.5246), (0.3889, 0.5697), (0.3333, 0.541)),
                "crt_terminal_hybrid",
                (82, 224, 138),
                speed=1.15,
            )
            add_screen_quad(
                box,
                ((0.5992, 0.5246), (0.6548, 0.4959), (0.6548, 0.541), (0.5992, 0.5697)),
                "crt_terminal_hybrid",
                (74, 212, 228),
                speed=1.05,
            )
        else:
            add_screen_quad(
                box,
                ((0.3254, 0.4727), (0.381, 0.5039), (0.381, 0.5508), (0.3254, 0.5195)),
                "crt_terminal_hybrid",
                (82, 224, 138),
                speed=1.20,
            )
            add_screen_quad(
                box,
                ((0.6071, 0.5), (0.6667, 0.4688), (0.6667, 0.5156), (0.6071, 0.5469)),
                "crt_smoke_glitch",
                (245, 118, 46),
                (255, 206, 74),
                speed=1.1,
            )
        return box

    def place_2seat_desk(cx: int, cy: int, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(desk_2seat, cx, cy, target_w=204, col_inset=(0.06, 0.14, 0.06, 0.10), kind="desk_row")
        if not add_crt:
            return box
        add_screen_quad(
            box,
            ((0.1814, 0.1709), (0.2745, 0.1709), (0.2745, 0.2821), (0.1814, 0.2821)),
            "crt_terminal_hybrid",
            (82, 224, 138),
            speed=1.1,
        )
        add_screen_quad(
            box,
            ((0.6373, 0.1368), (0.7843, 0.1368), (0.7843, 0.2735), (0.6373, 0.2735)),
            "crt_terminal_hybrid",
            (76, 214, 232),
            speed=1.0,
        )
        return box

    def place_manager_desk(cx: int, cy: int, flip_x: bool = False, add_crt: bool = True) -> tuple[int, int, int, int]:
        box = place_prop(manager_desk, cx, cy, target_w=152, col_inset=(0.08, 0.18, 0.08, 0.10), kind="manager_desk", flip_x=flip_x)
        if not add_crt:
            return box
        if not flip_x:
            add_screen_quad(
                box,
                ((0.5066, 0.0661), (0.7105, 0.0661), (0.7105, 0.2066), (0.5066, 0.2066)),
                "crt_terminal_hybrid",
                (78, 218, 236),
                speed=1.05,
            )
        else:
            add_screen_quad(
                box,
                ((0.2763, 0.0661), (0.4803, 0.0661), (0.4803, 0.2066), (0.2763, 0.2066)),
                "crt_terminal_hybrid",
                (78, 218, 236),
                speed=1.05,
            )
        return box

    # ── 5) A · NW QUADRANT — Logically Organized Open-Plan Office Bullpen ──────
    # Power cables run strictly behind desks from wall outlets (never through floor lamps or walkways!)
    draw_wall_outlet(246, 408)
    draw_taped_cable_run(b.decal_img, [(248, 408), (336, 408), (388, 408)], 2, (0,))
    draw_wall_outlet(1290, 444)
    draw_taped_cable_run(b.decal_img, [(1288, 444), (1186, 444), (1096, 444)], 2, (0, 1))
    draw_wall_outlet(1290, 608)
    draw_taped_cable_run(b.decal_img, [(1288, 608), (1186, 608), (1096, 608)], 2, (0, 1))
    draw_wall_outlet(246, 976)
    draw_taped_cable_run(b.decal_img, [(248, 976), (324, 976), (376, 972)], 2, (0,))
    draw_wall_outlet(1290, 980)
    draw_taped_cable_run(b.decal_img, [(1288, 980), (1168, 980), (1080, 980)], 2, (0, 1))

    # NW-Top-Left: Cohesive Manager/Supervisor Corner + Extra File Row
    place_prop(bookshelf, 360, 272, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(filing_double, 424, 276, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")
    place_prop(bookshelf, 488, 272, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(coat_rack, 586, 274, target_w=34, collision=False, kind="coat_rack")
    place_manager_desk(442, 412)
    place_prop(floor_lamp, 514, 404, target_w=24, collision=False, kind="floor_lamp")
    place_prop(trash_bin, 364, 440, target_w=22, collision=False, kind="trash_bin")
    # Extra mid-left workstation row (above west door!)
    place_2seat_desk(452, 560, add_crt=False)
    place_prop(trash_bin, 356, 580, target_w=22, collision=False, kind="trash_bin")
    place_prop(shredder, 548, 562, target_w=38, col_inset=(0.12, 0.30, 0.12, 0.06), kind="shredder")

    # NW-Top-Right: Three aligned 2-Seat Linear Desk Bays + Whiteboard, Bookshelf & Water Cooler
    place_2seat_desk(992, 416)
    place_2seat_desk(992, 548)
    place_2seat_desk(992, 680, add_crt=False)
    place_prop(trash_bin, 898, 438, target_w=22, collision=False, kind="trash_bin")
    place_prop(trash_bin, 1086, 570, target_w=22, collision=False, kind="trash_bin")
    place_prop(trash_bin, 898, 700, target_w=22, collision=False, kind="trash_bin")
    place_prop(whiteboard, 992, 272, target_w=114, col_inset=(0.08, 0.42, 0.08, 0.06), kind="whiteboard")
    place_prop(filing_double, 1082, 276, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")
    wc_nw = place_prop(water_cooler, 1148, 274, target_w=38, col_inset=(0.14, 0.45, 0.14, 0.05), kind="water_cooler")
    add_screen_anim(wc_nw, 0.1316, 0.0667, 0.5789, 0.3556, "water_cooler_bubbles", (110, 210, 245), speed=1.0)

    # NW-West Storage Niche + South-Center Auxiliary Desk
    place_prop(supply_locker, 272, 1086, target_w=56, col_inset=(0.08, 0.34, 0.08, 0.04), kind="supply_locker")
    place_prop(supply_locker, 272, 1152, target_w=56, col_inset=(0.08, 0.34, 0.08, 0.04), kind="supply_locker")
    place_prop(archive_boxes, 320, 1168, target_w=34, collision=False, kind="archive_boxes")
    place_prop(mail_cart, 728, 868, target_w=58, col_inset=(0.12, 0.28, 0.12, 0.06), kind="mail_cart")

    # NW-South: Three calibrated 4-Seat L-Cubicle Islands (keep (960, 980) wayfinding anchor!)
    place_cubicle(492, 976, is_a=False)
    place_cubicle(960, 980, is_a=True)   # Exact wayfinding detour anchor around (960, 980)!
    place_2seat_desk(492, 1164, add_crt=False)
    place_2seat_desk(1004, 1172, add_crt=False)
    place_prop(filing_double, 1144, 1176, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")

    # NW Corner Swaying Planters (SE corner covers (1244, 1258) for wayfinding invariant!)
    place_swaying_plant(284, 256, variant=2, target_w=108)
    place_swaying_plant(1248, 256, variant=1, target_w=108)
    place_swaying_plant(292, 1254, variant=1, target_w=116)
    place_swaying_plant(1244, 1252, variant=2, target_w=116)

    # ── 6) B · NE QUADRANT — Executive Conference & Lounge Suite ─────────────
    draw_wall_outlet(2826, 568)
    draw_taped_cable_run(b.decal_img, [(2824, 568), (2636, 568), (2446, 568)], 2, (0, 1))

    # Calibrated Executive Conference Table + Side Presentation Easel & Refreshment Credenza
    conf_box = place_prop(conf_tbl, 2276, 568, target_w=355, col_inset=(0.12, 0.18, 0.12, 0.12), kind="conference_table")
    add_screen_quad(
        conf_box,
        ((0.6338, 0.4554), (0.6901, 0.4307), (0.6958, 0.4752), (0.6394, 0.5)),
        "crt_terminal_hybrid",
        (82, 216, 236),
        speed=1.1,
    )
    place_prop(coffee_bar, 2756, 464, target_w=136, col_inset=(0.06, 0.28, 0.06, 0.06), kind="coffee_bar", flip_x=True)
    place_prop(bistro_tbl_spr := cafe_table, 1984, 564, target_w=148, col_inset=(0.16, 0.18, 0.16, 0.14), kind="bistro_table")
    place_prop(trash_bin, 2676, 480, target_w=22, collision=False, kind="trash_bin")

    # North Executive Wall: KPI Whiteboards + Bookshelves + Filing Cabinets + Water Cooler
    place_prop(whiteboard, 2046, 272, target_w=114, col_inset=(0.08, 0.42, 0.08, 0.06), kind="whiteboard")
    place_prop(whiteboard, 2152, 272, target_w=114, col_inset=(0.08, 0.42, 0.08, 0.06), kind="whiteboard")
    place_prop(bookshelf, 2480, 274, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf, 2536, 274, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(filing_double, 2598, 278, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")
    wc_ne = place_prop(water_cooler, 2662, 274, target_w=38, col_inset=(0.14, 0.45, 0.14, 0.05), kind="water_cooler")
    add_screen_anim(wc_ne, 0.1316, 0.0667, 0.5789, 0.3556, "water_cooler_bubbles", (110, 210, 245), speed=1.05)

    # SW Executive Lounge Nook (Dual Sofas + Bistro Coffee Table + Lamps + Coat Rack!)
    place_prop(lounge_sofa, 1968, 1020, target_w=168, col_inset=(0.08, 0.18, 0.08, 0.10), kind="lounge_sofa")
    place_prop(lounge_sofa, 1968, 1172, target_w=168, col_inset=(0.08, 0.18, 0.08, 0.10), kind="lounge_sofa", flip_x=True)
    place_prop(cafe_table, 2124, 1096, target_w=148, col_inset=(0.16, 0.18, 0.16, 0.14), kind="bistro_table")
    place_prop(floor_lamp, 1880, 1012, target_w=24, collision=False, kind="floor_lamp")
    place_prop(floor_lamp, 1880, 1164, target_w=24, collision=False, kind="floor_lamp")
    place_prop(coat_rack, 2144, 1244, target_w=34, collision=False, kind="coat_rack")

    # SE Executive Corner Workstations + Library Wall + Trash Bins
    place_manager_desk(2606, 1016, flip_x=True, add_crt=False)
    place_manager_desk(2606, 1148, flip_x=True)
    place_prop(bookshelf, 2748, 1004, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf, 2748, 1108, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(filing_double, 2748, 1184, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")
    place_prop(trash_bin, 2530, 1170, target_w=22, collision=False, kind="trash_bin")
    place_prop(shredder, 2504, 1024, target_w=38, col_inset=(0.12, 0.30, 0.12, 0.06), kind="shredder")

    # NE Corner & Mid Swaying Planters
    place_swaying_plant(1824, 256, variant=1, target_w=110)
    place_swaying_plant(2784, 256, variant=2, target_w=110)
    place_swaying_plant(1824, 1254, variant=2, target_w=116)
    place_swaying_plant(2784, 1254, variant=1, target_w=116)

    # ── 7) D · SW QUADRANT — Print, Mailroom & Archive Wing (Dense Logical Flow!) ─
    draw_wall_outlet(246, 2070)
    draw_taped_cable_run(b.decal_img, [(248, 2070), (288, 2070), (314, 2074)], 2, (0,))
    draw_wall_outlet(246, 2544)
    draw_taped_cable_run(b.decal_img, [(248, 2544), (288, 2544), (314, 2548)], 2, (0,))
    draw_wall_outlet(1290, 2110)
    draw_taped_cable_run(b.decal_img, [(1288, 2110), (1186, 2110), (1114, 2114)], 2, (0, 1))

    # North Archive Library Wall (dense shelving + lockers + coat rack by N door!)
    place_prop(bookshelf, 292, 1814, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(bookshelf, 348, 1814, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
    place_prop(filing_double, 410, 1818, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")
    place_prop(supply_locker, 468, 1814, target_w=56, col_inset=(0.08, 0.34, 0.08, 0.04), kind="supply_locker")
    place_prop(supply_locker, 514, 1814, target_w=56, col_inset=(0.08, 0.34, 0.08, 0.04), kind="supply_locker")
    place_prop(archive_boxes, 556, 1834, target_w=34, collision=False, kind="archive_boxes")
    place_prop(coat_rack, 596, 1816, target_w=34, collision=False, kind="coat_rack")

    for fx_a, is_bk in [(948, False), (1006, True), (1062, True), (1120, False), (1180, True), (1236, False)]:
        if is_bk:
            place_prop(bookshelf, fx_a, 1814, target_w=64, col_inset=(0.06, 0.34, 0.06, 0.04), kind="bookshelf")
        else:
            place_prop(filing_double, fx_a, 1818, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")

    # West Print & Copy Bay (3 Copiers + Shredders + Mail Carts + Archive Sorting Tables!)
    cop1 = place_prop(copier, 326, 2064, target_w=104, col_inset=(0.14, 0.22, 0.14, 0.06), kind="copier")
    add_screen_anim(cop1, 0.43, 0.31, 0.58, 0.38, "copier_scanner", (74, 232, 168), (242, 174, 62), speed=1.15)
    place_prop(shredder, 392, 2074, target_w=38, col_inset=(0.12, 0.30, 0.12, 0.06), kind="shredder")
    place_prop(trash_bin, 424, 2088, target_w=22, collision=False, kind="trash_bin")
    place_prop(archive_table, 512, 2070, target_w=136, col_inset=(0.08, 0.24, 0.08, 0.06), kind="archive_table")
    place_prop(mail_cart, 608, 2076, target_w=58, col_inset=(0.12, 0.28, 0.12, 0.06), kind="mail_cart")

    cop2 = place_prop(copier, 326, 2536, target_w=104, col_inset=(0.14, 0.22, 0.14, 0.06), kind="copier")
    add_screen_anim(cop2, 0.43, 0.31, 0.58, 0.38, "copier_scanner", (74, 232, 168), (242, 174, 62), speed=1.05)
    place_prop(archive_table, 456, 2544, target_w=136, col_inset=(0.08, 0.24, 0.08, 0.06), kind="archive_table")
    place_prop(archive_boxes, 536, 2556, target_w=34, collision=False, kind="archive_boxes")
    cop3 = place_prop(copier, 326, 2672, target_w=104, col_inset=(0.14, 0.22, 0.14, 0.06), kind="copier")
    add_screen_anim(cop3, 0.43, 0.31, 0.58, 0.38, "copier_scanner", (74, 232, 168), (242, 174, 62), speed=1.2)
    place_prop(shredder, 396, 2682, target_w=38, col_inset=(0.12, 0.30, 0.12, 0.06), kind="shredder")
    place_prop(archive_table, 512, 2680, target_w=136, col_inset=(0.08, 0.24, 0.08, 0.06), kind="archive_table", flip_x=True)

    # East Mailroom & Archive Workstations + Extra Sorting Rows + Water Cooler near E entrance
    place_2seat_desk(1016, 2088)
    place_2seat_desk(1016, 2224, add_crt=False)
    place_prop(trash_bin, 924, 2112, target_w=22, collision=False, kind="trash_bin")
    place_prop(archive_table, 896, 2380, target_w=136, col_inset=(0.08, 0.24, 0.08, 0.06), kind="archive_table", flip_x=True)
    place_prop(mail_cart, 988, 2388, target_w=58, col_inset=(0.12, 0.28, 0.12, 0.06), kind="mail_cart")
    place_prop(archive_boxes, 1044, 2402, target_w=34, collision=False, kind="archive_boxes")
    wc_sw = place_prop(water_cooler, 1260, 2496, target_w=38, col_inset=(0.14, 0.45, 0.14, 0.05), kind="water_cooler")
    add_screen_anim(wc_sw, 0.1316, 0.0667, 0.5789, 0.3556, "water_cooler_bubbles", (110, 210, 245), speed=0.95)
    place_manager_desk(1038, 2652)
    place_prop(floor_lamp, 1116, 2642, target_w=24, collision=False, kind="floor_lamp")
    place_prop(filing_double, 1188, 2656, target_w=72, col_inset=(0.06, 0.28, 0.06, 0.04), kind="filing_cabinet")

    # SW Corner Swaying Planters
    place_swaying_plant(292, 2796, variant=1, target_w=116)
    place_swaying_plant(1248, 2796, variant=2, target_w=116)

    # ── 8) C · SE QUADRANT — Enclosed Restroom (NE) + Open Coffee Corner (South) ─
    # 8a) ENCLOSED CORPORATE RESTROOM (interior x=2288..2832, y=1776..2448)
    # North Wall: 3 WC Stalls + 2nd Stall Pair + 3-Basin Sink Vanity (scaled to 1:1 human proportions!)
    place_prop(wc_stalls_3, 2394, 1832, target_w=236, col_inset=(0.04, 0.10, 0.04, 0.08), kind="wc_stalls")
    place_prop(wc_vanity_3, 2740, 1824, target_w=204, col_inset=(0.04, 0.22, 0.02, 0.06), kind="wc_vanity")
    place_prop(wc_vanity_3, 2594, 1824, target_w=204, col_inset=(0.04, 0.22, 0.02, 0.06), kind="wc_vanity")

    # East Restroom Wall (flush against east wall x=2832!): 2 Urinals + Divider
    place_prop(wc_urinals_east, 2816, 1988, target_w=50, col_inset=(0.14, 0.08, 0.04, 0.08), kind="wc_urinals", shadow_offset=(-2, 4))

    # West Restroom Wall (flush against west wall x=2288, right beside west door!): Hand Dryer + Bin
    place_prop(wc_dryer_west, 2300, 2002, target_w=35, col_inset=(0.04, 0.14, 0.12, 0.06), kind="wc_dryer_bin", shadow_offset=(2, 4))

    # South Restroom Wall: Janitor Utility Cart + Supply Locker
    place_prop(janitor_cart, 2520, 2404, target_w=66, col_inset=(0.10, 0.26, 0.10, 0.06), kind="janitor_cart")
    place_prop(supply_locker, 2608, 2404, target_w=56, col_inset=(0.08, 0.34, 0.08, 0.04), kind="supply_locker")

    # Wet Floor Puddle in front of Sink Vanities + Yellow Caution Sign & Mop Bucket
    dd = ImageDraw.Draw(b.decal_img)
    puddle_cx, puddle_cy = 2668, 1962
    dd.ellipse([puddle_cx - 42, puddle_cy - 16, puddle_cx + 30, puddle_cy + 16], fill=(112, 174, 188, 86), outline=(68, 118, 132, 110), width=1)
    dd.ellipse([puddle_cx - 10, puddle_cy - 20, puddle_cx + 44, puddle_cy + 10], fill=(116, 178, 192, 82))
    dd.ellipse([puddle_cx - 28, puddle_cy + 4, puddle_cx + 20, puddle_cy + 22], fill=(116, 178, 192, 74))
    dd.ellipse([puddle_cx - 20, puddle_cy - 8, puddle_cx + 16, puddle_cy + 6], fill=(172, 224, 234, 62))
    b.add_animated_prop(puddle_cx - 38, puddle_cy - 18, 78, 36, "puddle_shimmer", color=(186, 238, 246), speed=1.35)
    place_prop(wet_floor_sign, 2588, 1984, target_w=32, col_inset=(0.16, 0.34, 0.16, 0.08), kind="wet_floor_sign")
    place_prop(mop_bucket, 2624, 2016, target_w=42, col_inset=(0.16, 0.42, 0.16, 0.08), kind="mop_bucket")

    # 8b) OPEN COFFEE CORNER WITHOUT OWN WALLS (x=2240..2880, y=2496..2880)
    cbar_box = place_prop(coffee_bar, 2348, 2544, target_w=136, col_inset=(0.06, 0.28, 0.06, 0.06), kind="coffee_bar")
    add_screen_anim(cbar_box, 0.2279, 0.2212, 0.3235, 0.3097, "coffee_steam", (240, 238, 232), speed=0.95)
    add_screen_quad(
        cbar_box,
        ((0.1912, 0.1239), (0.25, 0.1239), (0.25, 0.1593), (0.1912, 0.1593)),
        "crt_terminal_hybrid",
        (88, 234, 142),
        speed=0.8,
        extra={"no_spill": True},
    )
    place_prop(trash_bin, 2274, 2564, target_w=22, collision=False, kind="trash_bin")
    place_prop(coat_rack, 2692, 2542, target_w=34, collision=False, kind="coat_rack")
    place_swaying_plant(2824, 2536, variant=1, target_w=110)

    # Rich Open Coffee Corner Seating (2 Sofas + 2 Bistro Tables + Lamps!)
    place_prop(lounge_sofa, 2360, 2784, target_w=168, col_inset=(0.08, 0.18, 0.08, 0.10), kind="lounge_sofa")
    place_prop(floor_lamp, 2278, 2776, target_w=24, collision=False, kind="floor_lamp")
    bistro_box = place_prop(cafe_table, 2560, 2784, target_w=148, col_inset=(0.16, 0.18, 0.16, 0.14), kind="bistro_table")
    add_screen_anim(bistro_box, 0.5676, 0.1407, 0.6486, 0.2148, "coffee_steam", (240, 238, 232), speed=0.85)
    place_prop(cafe_table, 2744, 2784, target_w=148, col_inset=(0.16, 0.18, 0.16, 0.14), kind="bistro_table", flip_x=True)
    place_prop(lounge_sofa, 2076, 2784, target_w=168, col_inset=(0.08, 0.18, 0.08, 0.10), kind="lounge_sofa", flip_x=True)
    place_prop(trash_bin, 2836, 2796, target_w=22, collision=False, kind="trash_bin")

    # Central-corridor planters & lobby benches flush against quadrant exterior walls!
    place_swaying_plant(444, 1368, variant=2, target_w=112)
    place_swaying_plant(1080, 1368, variant=1, target_w=112)
    place_swaying_plant(1988, 1368, variant=2, target_w=112)
    place_swaying_plant(2624, 1368, variant=1, target_w=112)
    place_swaying_plant(444, 1696, variant=1, target_w=112)
    place_swaying_plant(1080, 1696, variant=2, target_w=112)

    # ── 9) Interactive Destructible Specials (1:1 Human Scale & Wall-Backed!) ──
    b.destructible_slots.append({"x": 2472, "y": 2544, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/hybrid_water_cooler.png", "size": 54.0})
    b.destructible_slots.append({"x": 2576, "y": 2546, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/hybrid_vending_machine.png", "size": 68.0})
    b.destructible_slots.append({"x": 1224, "y": 1404, "kind": "water", "tex": f"{RES_HYBRID_PREFIX}/hybrid_water_cooler.png", "size": 54.0})
    b.destructible_slots.append({"x": 1852, "y": 1404, "kind": "snack", "tex": f"{RES_HYBRID_PREFIX}/hybrid_vending_machine.png", "size": 68.0})

    b.player_spawn = (1536, 1536)
    return b.export()


if __name__ == "__main__":
    res = build_01_buero_hybrid_a()
    print(
        f"[OK] 01_buero Hybrid-A v4 (1:1 Scale) generated: {res['width']}x{res['height']} {res['topology']} "
        f"| walls={len(res['wall_rects'])} props={len(res['low_prop_rects'])} "
        f"| doors={len(res.get('sliding_doors', []))} plants={len(res.get('swaying_plants', []))} "
        f"| anims={len(res['animated_props'])} | validation={res['validation']}"
    )

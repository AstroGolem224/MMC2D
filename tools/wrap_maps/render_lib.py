"""Shared hi-bit 2D top-down wrap-around map rendering & validation library for MMC2D."""

from __future__ import annotations

import json
import math
import os
import random
from collections import deque
from pathlib import Path
from typing import Any, Callable, Iterable, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageEnhance, ImageFilter

PROJECT_ROOT = Path(__file__).resolve().parents[2] / "meat-machine-cycle"
ASSETS_DIR = PROJECT_ROOT / "assets"
OUT_ASSETS_DIR = ASSETS_DIR / "wrap_maps"
OUT_DATA_DIR = PROJECT_ROOT / "data" / "wrap_maps"

RGBA = tuple[int, int, int, int]
RGB = tuple[int, int, int]


def clamp_u8(v: float) -> int:
    return 0 if v < 0 else (255 if v > 255 else int(v))


def mul_rgb(c: RGB, factor: float) -> RGB:
    return (clamp_u8(c[0] * factor), clamp_u8(c[1] * factor), clamp_u8(c[2] * factor))


def lerp_rgb(a: RGB, b: RGB, t: float) -> RGB:
    t = max(0.0, min(1.0, t))
    return (
        clamp_u8(a[0] + (b[0] - a[0]) * t),
        clamp_u8(a[1] + (b[1] - a[1]) * t),
        clamp_u8(a[2] + (b[2] - a[2]) * t),
    )


def rgba(c: RGB, a: int = 255) -> RGBA:
    return (c[0], c[1], c[2], a)


def make_tiled_noise(w: int, h: int, seed: int, scale: int = 4, strength: float = 1.0) -> np.ndarray:
    """Returns a seamlessly tileable (h, w) float32 noise array in [-strength, +strength]."""
    rng = np.random.default_rng(seed)
    gh = max(2, h // scale)
    gw = max(2, w // scale)
    grid = rng.uniform(-1.0, 1.0, size=(gh, gw)).astype(np.float32)
    # Bilinear/nearest tileable upsample via repeat for crisp hi-bit pixel texture
    arr = np.repeat(np.repeat(grid, scale, axis=0), scale, axis=1)
    if arr.shape[0] != h or arr.shape[1] != w:
        im = Image.fromarray(((arr + 1.0) * 127.5).astype(np.uint8), mode="L").resize(
            (w, h), Image.Resampling.NEAREST
        )
        arr = (np.asarray(im, dtype=np.float32) / 127.5) - 1.0
    return arr * strength


def make_tile_floor_array(
    w: int,
    h: int,
    tile_size: int,
    base_color: RGB,
    grout_color: RGB,
    seed: int = 1,
    alt_color: RGB | None = None,
    checker: bool = False,
    grout_px: int = 2,
    noise_amp: float = 6.0,
    tile_var: float = 5.0,
    highlight_edge: bool = True,
) -> np.ndarray:
    """Generates a seamlessly tileable hi-bit pixel-art tiled floor (h, w, 4) uint8."""
    yy, xx = np.mgrid[0:h, 0:w]
    tx = xx // tile_size
    ty = yy // tile_size
    lx = xx % tile_size
    ly = yy % tile_size

    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[:, :, 3] = 255.0

    if checker and alt_color is not None:
        mask_alt = ((tx + ty) % 2) == 1
        for ch in range(3):
            arr[:, :, ch] = np.where(mask_alt, alt_color[ch], base_color[ch])
    else:
        for ch in range(3):
            arr[:, :, ch] = base_color[ch]

    # Per-tile deterministic slight tonal variation (wraps cleanly when w,h divisible by tile_size)
    rng = np.random.default_rng(seed)
    ntx = max(1, w // tile_size)
    nty = max(1, h // tile_size)
    tile_jitter = rng.uniform(-tile_var, tile_var, size=(nty, ntx)).astype(np.float32)
    per_px_jitter = tile_jitter[ty % nty, tx % ntx]
    for ch in range(3):
        arr[:, :, ch] += per_px_jitter

    # Pixel-art grain (2px texels)
    grain = make_tiled_noise(w, h, seed + 17, scale=2, strength=noise_amp)
    for ch in range(3):
        arr[:, :, ch] += grain

    # Subtle bevel highlight along top/left inside each tile
    if highlight_edge and tile_size >= 16:
        hi = ((lx == grout_px) & (ly >= grout_px)) | ((ly == grout_px) & (lx >= grout_px))
        lo = ((lx == tile_size - 1) & (ly >= grout_px)) | ((ly == tile_size - 1) & (lx >= grout_px))
        for ch in range(3):
            arr[:, :, ch] = np.where(hi, arr[:, :, ch] + 6.0, arr[:, :, ch])
            arr[:, :, ch] = np.where(lo, arr[:, :, ch] - 7.0, arr[:, :, ch])

    # Crisp grout lines
    grout_mask = (lx < grout_px) | (ly < grout_px)
    for ch in range(3):
        arr[:, :, ch] = np.where(grout_mask, grout_color[ch], arr[:, :, ch])

    return np.clip(arr, 0, 255).astype(np.uint8)


def make_carpet_array(
    w: int,
    h: int,
    base_color: RGB,
    weave_color: RGB,
    seed: int = 1,
    tile_size: int = 64,
    noise_amp: float = 5.0,
) -> np.ndarray:
    """Woven corporate carpet texture with subtle 64px carpet-square seams."""
    yy, xx = np.mgrid[0:h, 0:w]
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[:, :, 3] = 255.0
    weave = (((xx // 2) + (yy // 2)) % 2) == 0
    for ch in range(3):
        arr[:, :, ch] = np.where(weave, base_color[ch], weave_color[ch])
    grain = make_tiled_noise(w, h, seed, scale=2, strength=noise_amp)
    for ch in range(3):
        arr[:, :, ch] += grain
    # Subtle carpet-tile seams
    seam = (xx % tile_size == 0) | (yy % tile_size == 0)
    for ch in range(3):
        arr[:, :, ch] = np.where(seam, arr[:, :, ch] * 0.86, arr[:, :, ch])
    return np.clip(arr, 0, 255).astype(np.uint8)


def make_grate_array(
    w: int,
    h: int,
    metal_color: RGB = (62, 66, 70),
    hole_color: RGB = (22, 24, 28),
    rust_tint: RGB | None = (88, 52, 34),
    seed: int = 1,
) -> np.ndarray:
    """Industrial slotted metal grating floor."""
    yy, xx = np.mgrid[0:h, 0:w]
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[:, :, 3] = 255.0
    for ch in range(3):
        arr[:, :, ch] = metal_color[ch]

    # Slotted holes inside 16x16 sub-cells
    lx = xx % 16
    ly = yy % 16
    hole = (lx >= 3) & (lx <= 12) & ((ly % 8) >= 2) & ((ly % 8) <= 5)
    for ch in range(3):
        arr[:, :, ch] = np.where(hole, hole_color[ch], arr[:, :, ch])

    # Riveted 64x64 frame border
    frame = (xx % 64 < 4) | (xx % 64 >= 60) | (yy % 64 < 4) | (yy % 64 >= 60)
    for ch in range(3):
        arr[:, :, ch] = np.where(frame, metal_color[ch] + 10.0, arr[:, :, ch])

    # Optional subtle rust patches
    if rust_tint is not None:
        n = make_tiled_noise(w, h, seed + 91, scale=8, strength=1.0)
        rust = (~hole) & (n > 0.42)
        for ch in range(3):
            arr[:, :, ch] = np.where(rust, arr[:, :, ch] * 0.55 + rust_tint[ch] * 0.45, arr[:, :, ch])

    grain = make_tiled_noise(w, h, seed, scale=2, strength=4.0)
    for ch in range(3):
        arr[:, :, ch] += grain
    return np.clip(arr, 0, 255).astype(np.uint8)


def make_parquet_array(
    w: int,
    h: int,
    c1: RGB = (108, 76, 48),
    c2: RGB = (92, 64, 40),
    seam_c: RGB = (58, 40, 24),
    seed: int = 7,
) -> np.ndarray:
    """Warm alternating herringbone/basketweave wood parquet floor."""
    yy, xx = np.mgrid[0:h, 0:w]
    bx = xx // 64
    by = yy // 64
    lx = xx % 64
    ly = yy % 64
    horiz = ((bx + by) % 2) == 0
    plank = np.where(horiz, ly // 16, lx // 16)
    seam = np.where(horiz, (ly % 16 == 0) | (lx == 0), (lx % 16 == 0) | (ly == 0))
    arr = np.zeros((h, w, 4), dtype=np.float32)
    arr[:, :, 3] = 255.0
    alt = (plank % 2) == 1
    for ch in range(3):
        arr[:, :, ch] = np.where(alt, c2[ch], c1[ch])
    grain = make_tiled_noise(w, h, seed, scale=2, strength=4.5)
    for ch in range(3):
        arr[:, :, ch] += grain
        arr[:, :, ch] = np.where(seam, seam_c[ch], arr[:, :, ch])
    return np.clip(arr, 0, 255).astype(np.uint8)


def _trim_rgba(im: Image.Image, alpha_thresh: int = 12) -> Image.Image:
    im = im.convert("RGBA")
    arr = np.asarray(im)
    mask = arr[:, :, 3] > alpha_thresh
    if not mask.any():
        return im
    ys, xs = np.where(mask)
    return im.crop((int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1))


class WrapMapBuilder:
    """Builds a seamless 2D top-down wrap-around map (base PNG, wall_top PNG, and JSON spec)."""

    def __init__(
        self,
        biome_id: str,
        display_name: str,
        topology: str,
        width: int,
        height: int,
        seed: int = 42,
        readability_darken: float = 0.84,
    ) -> None:
        assert topology in ("torus", "tube")
        self.biome_id = biome_id
        self.display_name = display_name
        self.topology = topology
        self.width = width
        self.height = height
        self.seed = seed
        self.rng = random.Random(seed)
        self.readability_darken = readability_darken

        self.floor_img = Image.new("RGBA", (width, height), (20, 22, 28, 255))
        self.decal_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        self.shadow_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        self.prop_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        self.wall_base_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        self.wall_top_img = Image.new("RGBA", (width, height), (0, 0, 0, 0))

        self.wall_rects: list[dict[str, Any]] = []
        self.low_prop_rects: list[dict[str, Any]] = []
        self.destructible_slots: list[dict[str, Any]] = []
        self.slippery_rects: list[dict[str, Any]] = []
        self.animated_props: list[dict[str, Any]] = []
        self.sliding_doors: list[dict[str, Any]] = []
        self.swaying_plants: list[dict[str, Any]] = []
        self.texture_filter: str = "nearest"
        self.player_spawn: tuple[int, int] = (width // 2, height // 2)
        self._sprite_cache: dict[str, Image.Image] = {}

    # ── Floor helpers ──────────────────────────────────────────────────────────

    def set_floor_array(self, arr: np.ndarray) -> None:
        self.floor_img = Image.fromarray(arr, mode="RGBA")

    def paint_floor_zone(self, x: int, y: int, w: int, h: int, arr: np.ndarray, border_color: RGB | None = None, border_px: int = 0) -> None:
        patch = Image.fromarray(arr, mode="RGBA")
        self.floor_img.paste(patch, (x, y))
        if border_color is not None and border_px > 0:
            d = ImageDraw.Draw(self.floor_img)
            for i in range(border_px):
                d.rectangle([x + i, y + i, x + w - 1 - i, y + h - 1 - i], outline=rgba(border_color))

    def paint_hazard_stripes(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        yellow: RGB = (168, 134, 34),
        dark: RGB = (30, 30, 34),
        stripe_w: int = 10,
        alpha: int = 215,
    ) -> None:
        """Draws worn diagonal hazard warning stripes onto the decal layer."""
        yy, xx = np.mgrid[0:h, 0:w]
        diag = ((xx + yy) // stripe_w) % 2 == 0
        arr = np.zeros((h, w, 4), dtype=np.uint8)
        for ch in range(3):
            arr[:, :, ch] = np.where(diag, yellow[ch], dark[ch])
        arr[:, :, 3] = alpha
        # Slight wear/scuffs
        wear = make_tiled_noise(w, h, self.seed + x * 7 + y * 13, scale=4, strength=1.0)
        arr[:, :, 3] = np.where(wear > 0.65, int(alpha * 0.5), arr[:, :, 3])
        patch = Image.fromarray(arr, mode="RGBA")
        self.decal_img.alpha_composite(patch, (x, y))

    def paint_light_pool(self, cx: int, cy: int, rx: int, ry: int, color: RGB, peak_alpha: int = 34) -> None:
        """Subtle soft baked lighting pool on the floor (wraps across edges!)."""
        patch_w = rx * 2
        patch_h = ry * 2
        yy, xx = np.mgrid[0:patch_h, 0:patch_w]
        nx = (xx - rx) / max(1.0, float(rx))
        ny = (yy - ry) / max(1.0, float(ry))
        d2 = nx * nx + ny * ny
        a = np.clip((1.0 - d2) ** 2, 0.0, 1.0) * peak_alpha
        arr = np.zeros((patch_h, patch_w, 4), dtype=np.uint8)
        arr[:, :, 0] = color[0]
        arr[:, :, 1] = color[1]
        arr[:, :, 2] = color[2]
        arr[:, :, 3] = a.astype(np.uint8)
        patch = Image.fromarray(arr, mode="RGBA")
        self._alpha_composite_wrapped(self.decal_img, patch, cx - rx, cy - ry)

    def _alpha_composite_wrapped(self, target: Image.Image, patch: Image.Image, x: int, y: int) -> None:
        """Composites patch onto target with seamless wrapping on active wrap axes."""
        ox_list = [0]
        oy_list = [0]
        if x < 0:
            ox_list.append(self.width)
        if x + patch.width > self.width:
            ox_list.append(-self.width)
        if self.topology == "torus":
            if y < 0:
                oy_list.append(self.height)
            if y + patch.height > self.height:
                oy_list.append(-self.height)
        for ox in ox_list:
            for oy in oy_list:
                px, py = x + ox, y + oy
                # Clip to target bounds
                sx0 = max(0, -px)
                sy0 = max(0, -py)
                sx1 = min(patch.width, self.width - px)
                sy1 = min(patch.height, self.height - py)
                if sx1 <= sx0 or sy1 <= sy0:
                    continue
                sub = patch.crop((sx0, sy0, sx1, sy1))
                target.alpha_composite(sub, (px + sx0, py + sy0))

    # ── Architectural 3/4 Top-Down Walls ──────────────────────────────────────

    def add_wall(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        cap_color: RGB,
        face_color: RGB,
        trim_color: RGB,
        kind: str = "solid",
        accent_color: RGB | None = None,
        face_height: int = 22,
        glass_tint: RGBA | None = None,
        ribbed: bool = False,
        led_dots: bool = False,
        tiled_face: bool = False,
        pipe_lines: bool = False,
    ) -> None:
        """Draws a crisp 2.5D top-down wall (cap + front face + drop shadow) and registers collision."""
        if w <= 0 or h <= 0:
            return
        self.wall_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": kind})

        # Cast floor shadow south & east of wall
        sh_d = ImageDraw.Draw(self.shadow_img)
        sh_d.rectangle([x + 6, y + h, x + w + 14, min(self.height, y + h + 18)], fill=(0, 0, 0, 95))
        sh_d.rectangle([x + w, y + 6, min(self.width, x + w + 12), min(self.height, y + h + 16)], fill=(0, 0, 0, 72))

        fh = min(face_height, max(8, h // 2))
        cap_h = max(4, h - fh)

        wb = ImageDraw.Draw(self.wall_base_img)
        wt = ImageDraw.Draw(self.wall_top_img)

        # Full solid backing in wall_base so base alone is complete
        dark_outline = mul_rgb(face_color, 0.38)
        cap_hi = mul_rgb(cap_color, 1.24)
        cap_lo = mul_rgb(cap_color, 0.78)
        face_lo = mul_rgb(face_color, 0.72)

        # Top cap (also echoed to wall_top_img for 2.5D walk-behind depth!)
        for draw_target in (wb, wt):
            draw_target.rectangle([x, y, x + w - 1, y + cap_h - 1], fill=rgba(cap_color))
            draw_target.rectangle([x, y, x + w - 1, y + 2], fill=rgba(cap_hi))
            draw_target.rectangle([x, y + cap_h - 3, x + w - 1, y + cap_h - 1], fill=rgba(cap_lo))
            draw_target.rectangle([x, y, x + w - 1, y + cap_h - 1], outline=rgba(dark_outline), width=2)
            # Inner cap trim rail
            if cap_h >= 12 and w >= 12:
                draw_target.rectangle(
                    [x + 4, y + 4, x + w - 5, y + cap_h - 5],
                    outline=rgba(trim_color),
                    width=1,
                )

        # Front face (3/4 south face) on wall_base_img
        fy0 = y + cap_h
        fy1 = y + h - 1
        if kind == "glass" and glass_tint is not None:
            wb.rectangle([x, fy0, x + w - 1, fy1], fill=glass_tint)
            # Vertical mullions every 48 px
            for mx in range(x + 24, x + w - 8, 48):
                wb.rectangle([mx, fy0, mx + 3, fy1], fill=rgba(trim_color))
            # Diagonal glass specular sheen
            for sx in range(x + 10, x + w - 16, 48):
                wb.line([(sx, fy1 - 3), (sx + 10, fy0 + 3)], fill=(220, 250, 255, 110), width=2)
            wb.rectangle([x, fy1 - 3, x + w - 1, fy1], fill=rgba(trim_color))
            wb.rectangle([x, fy0, x + w - 1, fy1], outline=rgba(dark_outline), width=2)
        else:
            wb.rectangle([x, fy0, x + w - 1, fy1], fill=rgba(face_color))
            # Vertical panel joints / ribbing / tiling
            if ribbed:
                for rx in range(x + 4, x + w - 4, 8):
                    wb.line([(rx, fy0 + 2), (rx, fy1 - 2)], fill=rgba(face_lo), width=2)
                    wb.line([(rx + 2, fy0 + 2), (rx + 2, fy1 - 2)], fill=rgba(mul_rgb(face_color, 1.15)), width=1)
            elif tiled_face:
                mid_y = (fy0 + fy1) // 2
                wb.line([(x + 2, mid_y), (x + w - 3, mid_y)], fill=rgba(face_lo), width=1)
                for rx in range(x + 16, x + w - 4, 16):
                    wb.line([(rx, fy0 + 1), (rx, fy1 - 1)], fill=rgba(face_lo), width=1)
            else:
                for rx in range(x + 48, x + w - 12, 48):
                    wb.line([(rx, fy0 + 2), (rx, fy1 - 3)], fill=rgba(face_lo), width=2)

            if pipe_lines and fy1 - fy0 >= 10:
                py = fy0 + (fy1 - fy0) // 2
                wb.line([(x + 2, py), (x + w - 3, py)], fill=rgba(trim_color), width=3)
                wb.line([(x + 2, py - 1), (x + w - 3, py - 1)], fill=rgba(mul_rgb(trim_color, 1.3)), width=1)

            # Accent stripe (e.g. cyan lab strip, gold penthouse molding, neon gym strip)
            if accent_color is not None and fy1 - fy0 >= 8:
                ay = fy0 + 4
                wb.rectangle([x + 2, ay, x + w - 3, ay + 2], fill=rgba(accent_color))

            # LED dots for server perimeter walls
            if led_dots and w >= 32:
                for lx in range(x + 12, x + w - 12, 20):
                    col = (40, 220, 240) if (lx // 20) % 3 != 0 else (240, 80, 90)
                    wb.rectangle([lx, fy0 + 5, lx + 3, fy0 + 7], fill=rgba(col))
                    wb.rectangle([lx + 6, fy0 + 5, lx + 8, fy0 + 7], fill=rgba((50, 230, 120)))

            # Baseboard trim & outline
            wb.rectangle([x, fy1 - 3, x + w - 1, fy1], fill=rgba(face_lo))
            wb.rectangle([x, fy0, x + w - 1, fy1], outline=rgba(dark_outline), width=2)

    def add_segmented_wall_h(
        self,
        x0: int,
        x1: int,
        y: int,
        thickness: int,
        gaps: Sequence[tuple[int, int]],
        **wall_kwargs: Any,
    ) -> None:
        """Draws a horizontal wall from x0 to x1 with doorway gaps [(gx0, gx1), ...]."""
        cur = x0
        for gx0, gx1 in sorted(gaps):
            gx0 = max(x0, gx0)
            gx1 = min(x1, gx1)
            if gx0 > cur:
                self.add_wall(cur, y, gx0 - cur, thickness, **wall_kwargs)
            cur = max(cur, gx1)
        if x1 > cur:
            self.add_wall(cur, y, x1 - cur, thickness, **wall_kwargs)

    def add_segmented_wall_v(
        self,
        x: int,
        y0: int,
        y1: int,
        thickness: int,
        gaps: Sequence[tuple[int, int]],
        **wall_kwargs: Any,
    ) -> None:
        """Draws a vertical wall from y0 to y1 with doorway gaps [(gy0, gy1), ...]."""
        cur = y0
        for gy0, gy1 in sorted(gaps):
            gy0 = max(y0, gy0)
            gy1 = min(y1, gy1)
            if gy0 > cur:
                self.add_wall(x, cur, thickness, gy0 - cur, **wall_kwargs)
            cur = max(cur, gy1)
        if y1 > cur:
            self.add_wall(x, cur, thickness, y1 - cur, **wall_kwargs)

    # ── Low Props (block movement, projectiles fly OVER!) ──────────────────────

    def add_low_prop_box(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        top_color: RGB,
        front_color: RGB,
        trim_color: RGB,
        kind: str = "furniture",
        collision: bool = True,
        detail_fn: Callable[[ImageDraw.ImageDraw, int, int, int, int], None] | None = None,
    ) -> None:
        """Draws a clean hi-bit 3/4 furniture/machinery block and registers low_prop collision."""
        if collision:
            self.low_prop_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": kind})

        # Grounded contact shadow
        sd = ImageDraw.Draw(self.shadow_img)
        sd.rounded_rectangle([x + 3, y + 6, x + w + 7, y + h + 10], radius=5, fill=(0, 0, 0, 96))

        pd = ImageDraw.Draw(self.prop_img)
        fh = max(6, min(14, h // 4))
        outline = mul_rgb(front_color, 0.35)
        pd.rectangle([x, y, x + w - 1, y + h - fh], fill=rgba(top_color))
        pd.rectangle([x, y + h - fh, x + w - 1, y + h - 1], fill=rgba(front_color))
        pd.rectangle([x + 2, y + 2, x + w - 3, y + h - fh - 2], outline=rgba(trim_color), width=1)
        pd.rectangle([x, y, x + w - 1, y + h - 1], outline=rgba(outline), width=2)
        if detail_fn is not None:
            detail_fn(pd, x, y, w, h)

    def add_railing(self, x: int, y: int, w: int, h: int, color: RGB = (165, 140, 72)) -> None:
        """Waist-high railing (blocks movement, projectiles fly over)."""
        self.low_prop_rects.append({"x": x, "y": y, "w": w, "h": h, "kind": "railing"})
        sd = ImageDraw.Draw(self.shadow_img)
        sd.rectangle([x + 2, y + 4, x + w + 4, y + h + 6], fill=(0, 0, 0, 72))
        pd = ImageDraw.Draw(self.prop_img)
        dark = mul_rgb(color, 0.4)
        hi = mul_rgb(color, 1.25)
        pd.rectangle([x, y, x + w - 1, y + h - 1], fill=rgba(color), outline=rgba(dark), width=1)
        pd.line([(x + 1, y + 1), (x + w - 2, y + 1)], fill=rgba(hi), width=1)
        # Posts
        step = 28
        if w >= h:
            for px in range(x, x + w, step):
                pd.rectangle([px, y - 1, min(x + w - 1, px + 4), y + h], fill=rgba(hi), outline=rgba(dark))
        else:
            for py in range(y, y + h, step):
                pd.rectangle([x - 1, py, x + w, min(y + h - 1, py + 4)], fill=rgba(hi), outline=rgba(dark))

    def paste_mmc_prop(
        self,
        rel_asset_path: str,
        cx: int,
        cy: int,
        target_size: int = 72,
        collision: bool = True,
        col_scale: tuple[float, float] = (0.72, 0.56),
        flip_x: bool = False,
        kind: str = "prop",
        tint_darken: float = 0.94,
    ) -> tuple[int, int, int, int] | None:
        """Composites an existing crisp MMC2D biome prop sprite with grounded shadow & low_prop rect."""
        full_path = ASSETS_DIR / rel_asset_path
        if not full_path.exists():
            return None
        key = f"{rel_asset_path}|{target_size}|{flip_x}|{tint_darken:.2f}"
        spr = self._sprite_cache.get(key)
        if spr is None:
            raw = _trim_rgba(Image.open(full_path))
            if flip_x:
                raw = raw.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            rw, rh = raw.size
            scale = float(target_size) / max(1, max(rw, rh))
            nw = max(8, int(round(rw * scale)))
            nh = max(8, int(round(rh * scale)))
            resample = Image.Resampling.LANCZOS if scale < 1.0 else Image.Resampling.NEAREST
            spr = raw.resize((nw, nh), resample)
            if tint_darken < 0.999:
                rgb = ImageEnhance.Brightness(spr.convert("RGB")).enhance(tint_darken)
                spr = Image.merge("RGBA", (*rgb.split(), spr.split()[3]))
            self._sprite_cache[key] = spr

        nw, nh = spr.size
        x0 = cx - nw // 2
        y0 = cy - nh // 2

        # Soft elliptical contact shadow under base of sprite
        sd = ImageDraw.Draw(self.shadow_img)
        sh_w = int(nw * 0.88)
        sh_h = max(10, int(nh * 0.34))
        sd.ellipse(
            [cx - sh_w // 2 + 2, y0 + nh - sh_h + 4, cx + sh_w // 2 + 4, y0 + nh + 6],
            fill=(0, 0, 0, 108),
        )
        self._alpha_composite_wrapped(self.prop_img, spr, x0, y0)

        if collision:
            cw = max(18, int(nw * col_scale[0]))
            ch = max(14, int(nh * col_scale[1]))
            col_x = cx - cw // 2
            col_y = y0 + nh - ch - 2
            self.low_prop_rects.append({"x": col_x, "y": col_y, "w": cw, "h": ch, "kind": kind})
            return (col_x, col_y, cw, ch)
        return (x0, y0, nw, nh)

    def add_destructible_slot(self, x: int, y: int, kind: str, res_tex_path: str) -> None:
        self.destructible_slots.append({"x": x, "y": y, "kind": kind, "tex": res_tex_path})

    def add_slippery_puddle(self, cx: int, cy: int, rx: int, ry: int, color: RGB, rim_color: RGB) -> None:
        """Draws an organic irregular pixel-art splatter puddle and registers a slippery_rect + animation."""
        self.slippery_rects.append({"x": cx - rx, "y": cy - ry, "w": rx * 2, "h": ry * 2})
        dd = ImageDraw.Draw(self.decal_img)
        rng = random.Random(self.seed + cx * 31 + cy * 17)
        blobs = []
        for _ in range(9):
            ang = rng.uniform(0.0, math.tau)
            dist = rng.uniform(0.0, 0.52)
            bx = cx + int(math.cos(ang) * rx * dist)
            by = cy + int(math.sin(ang) * ry * dist)
            brx = int(rx * rng.uniform(0.32, 0.62))
            bry = int(ry * rng.uniform(0.32, 0.62))
            blobs.append((bx, by, brx, bry))
        # Tiny outer splash droplets
        drops = []
        for _ in range(8):
            ang = rng.uniform(0.0, math.tau)
            dist = rng.uniform(0.85, 1.32)
            dx = cx + int(math.cos(ang) * rx * dist)
            dy = cy + int(math.sin(ang) * ry * dist)
            dr = rng.randint(4, 9)
            drops.append((dx, dy, dr))
        for bx, by, brx, bry in blobs:
            dd.ellipse([bx - brx - 3, by - bry - 3, bx + brx + 3, by + bry + 3], fill=rgba(rim_color, 215))
        for dx, dy, dr in drops:
            dd.ellipse([dx - dr - 1, dy - dr - 1, dx + dr + 1, dy + dr + 1], fill=rgba(rim_color, 200))
        for bx, by, brx, bry in blobs:
            dd.ellipse([bx - brx, by - bry, bx + brx, by + bry], fill=rgba(color, 215))
        for dx, dy, dr in drops:
            dd.ellipse([dx - dr, dy - dr, dx + dr, dy + dr], fill=rgba(color, 210))
        # Inner depth & glossy specular blobs
        hi = mul_rgb(color, 1.38)
        for bx, by, brx, bry in blobs[:3]:
            dd.ellipse([bx - brx // 2, by - bry // 2, bx, by], fill=rgba(hi, 155))
        self.add_animated_prop(cx - rx, cy - ry, rx * 2, ry * 2, "puddle_shimmer", color=hi, speed=1.4)

    def draw_organic_breach(self, bx: int, by: int, radius: int, vein_col: RGB = (146, 36, 44), slime_col: RGB = (92, 178, 38)) -> None:
        """Draws organic crooked branching crimson veins + irregular toxic slime pool."""
        dd = ImageDraw.Draw(self.decal_img)
        rng = random.Random(self.seed + bx * 19 + by * 37)
        # Irregular dark crack core + slime splats
        for _ in range(6):
            ox = bx + rng.randint(-radius // 3, radius // 3)
            oy = by + rng.randint(-radius // 3, radius // 3)
            sr = rng.randint(radius // 5, radius // 2)
            dd.ellipse([ox - sr, oy - sr, ox + sr, oy + sr], fill=rgba(mul_rgb(slime_col, 0.6), 195))
            dd.ellipse([ox - int(sr * 0.7), oy - int(sr * 0.7), ox + int(sr * 0.7), oy + int(sr * 0.7)], fill=rgba(slime_col, 200))
        # Crooked multi-segment branching roots
        n_roots = rng.randint(6, 9)
        for i in range(n_roots):
            ang = (i / n_roots) * math.tau + rng.uniform(-0.35, 0.35)
            px, py = float(bx), float(by)
            segs = rng.randint(4, 6)
            step = (radius * rng.uniform(0.75, 1.15)) / segs
            for s in range(segs):
                ang += rng.uniform(-0.48, 0.48)
                nx = px + math.cos(ang) * step
                ny = py + math.sin(ang) * step
                w_px = max(2, int(7 * (1.0 - s / segs)))
                dd.line([(int(px), int(py)), (int(nx), int(ny))], fill=rgba(mul_rgb(vein_col, 0.55), 225), width=w_px + 2)
                dd.line([(int(px), int(py)), (int(nx), int(ny))], fill=rgba(vein_col, 225), width=w_px)
                # Occasional side tendril
                if s in (1, 2) and rng.random() < 0.65:
                    bang = ang + rng.choice([-0.7, 0.7])
                    tx = nx + math.cos(bang) * step * 0.9
                    ty = ny + math.sin(bang) * step * 0.9
                    dd.line([(int(nx), int(ny)), (int(tx), int(ty))], fill=rgba(vein_col, 200), width=max(2, w_px - 2))
                px, py = nx, ny

    def add_animated_prop(
        self,
        x: int,
        y: int,
        w: int,
        h: int,
        kind: str,
        color: RGB = (80, 235, 255),
        color2: RGB | None = None,
        speed: float = 1.0,
        phase: float | None = None,
        extra: dict[str, Any] | None = None,
    ) -> None:
        entry: dict[str, Any] = {
            "x": x,
            "y": y,
            "w": w,
            "h": h,
            "kind": kind,
            "color": [color[0] / 255.0, color[1] / 255.0, color[2] / 255.0],
            "speed": speed,
            "phase": phase if phase is not None else round(self.rng.uniform(0.0, 6.28), 3),
        }
        if color2 is not None:
            entry["color2"] = [color2[0] / 255.0, color2[1] / 255.0, color2[2] / 255.0]
        if extra:
            entry.update(extra)
        self.animated_props.append(entry)

    # ── Validation & Export ────────────────────────────────────────────────────

    def _validate_walkability(self) -> dict[str, Any]:
        cell = 32
        gw = self.width // cell
        gh = self.height // cell
        blocked = np.zeros((gh, gw), dtype=bool)
        pad = 12
        for r in self.wall_rects + self.low_prop_rects:
            x0 = max(0, (r["x"] - pad) // cell)
            y0 = max(0, (r["y"] - pad) // cell)
            x1 = min(gw, (r["x"] + r["w"] + pad + cell - 1) // cell)
            y1 = min(gh, (r["y"] + r["h"] + pad + cell - 1) // cell)
            blocked[y0:y1, x0:x1] = True

        sx = (self.player_spawn[0] // cell) % gw
        sy = (self.player_spawn[1] // cell) % gh
        if blocked[sy, sx]:
            raise RuntimeError(f"[{self.biome_id}] player_spawn {self.player_spawn} is blocked!")

        # BFS across wrap edges
        visited = np.zeros((gh, gw), dtype=bool)
        q: deque[tuple[int, int]] = deque([(sx, sy)])
        visited[sy, sx] = True
        while q:
            cx, cy = q.popleft()
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                nx = (cx + dx) % gw
                ny = cy + dy
                if self.topology == "torus":
                    ny = ny % gh
                elif ny < 0 or ny >= gh:
                    continue
                if not blocked[ny, nx] and not visited[ny, nx]:
                    visited[ny, nx] = True
                    q.append((nx, ny))

        total_open = int((~blocked).sum())
        reachable = int(visited.sum())
        ew_open = int(((~blocked[:, 0]) & (~blocked[:, gw - 1])).sum())
        ns_open = int(((~blocked[0, :]) & (~blocked[gh - 1, :])).sum()) if self.topology == "torus" else 0
        if ew_open == 0:
            raise RuntimeError(f"[{self.biome_id}] no aligned E<->W wrap doorway found!")
        if self.topology == "torus" and ns_open == 0:
            raise RuntimeError(f"[{self.biome_id}] no aligned N<->S wrap doorway found!")

        return {
            "open_pct": round(100.0 * total_open / (gw * gh), 1),
            "reachable_pct": round(100.0 * reachable / max(1, total_open), 1),
            "ew_wrap_cells": ew_open,
            "ns_wrap_cells": ns_open,
        }

    def export(self) -> dict[str, Any]:
        stats = self._validate_walkability()
        OUT_ASSETS_DIR.mkdir(parents=True, exist_ok=True)
        OUT_DATA_DIR.mkdir(parents=True, exist_ok=True)

        # Darken walkable floor ~15-20% for high combat projectile readability
        floor_out = self.floor_img
        if self.readability_darken < 0.999:
            rgb = ImageEnhance.Brightness(floor_out.convert("RGB")).enhance(self.readability_darken)
            floor_out = Image.merge("RGBA", (*rgb.split(), floor_out.split()[3]))

        # Slight blur on cast shadows for grounded look
        soft_shadow = self.shadow_img.filter(ImageFilter.GaussianBlur(radius=2.0))

        # Composite final base layer
        base = floor_out.copy()
        base.alpha_composite(self.decal_img)
        base.alpha_composite(soft_shadow)
        base.alpha_composite(self.prop_img)
        base.alpha_composite(self.wall_base_img)

        base_path = OUT_ASSETS_DIR / f"{self.biome_id}_base.png"
        wall_top_path = OUT_ASSETS_DIR / f"{self.biome_id}_wall_top.png"
        json_path = OUT_DATA_DIR / f"{self.biome_id}.json"

        base.save(base_path, optimize=True)
        self.wall_top_img.save(wall_top_path, optimize=True)

        payload = {
            "id": self.biome_id,
            "name": self.display_name,
            "topology": self.topology,
            "width": self.width,
            "height": self.height,
            "player_spawn": [self.player_spawn[0], self.player_spawn[1]],
            "base_texture": f"res://assets/wrap_maps/{self.biome_id}_base.png",
            "wall_top_texture": f"res://assets/wrap_maps/{self.biome_id}_wall_top.png",
            "wall_rects": self.wall_rects,
            "low_prop_rects": self.low_prop_rects,
            "destructible_slots": self.destructible_slots,
            "slippery_rects": self.slippery_rects,
            "animated_props": self.animated_props,
            "validation": stats,
        }
        if self.texture_filter != "nearest":
            payload["texture_filter"] = self.texture_filter
        if self.sliding_doors:
            payload["sliding_doors"] = self.sliding_doors
        if self.swaying_plants:
            payload["swaying_plants"] = self.swaying_plants
        json_path.write_text(json.dumps(payload, indent=2, ensure_ascii=False), encoding="utf-8")
        return payload

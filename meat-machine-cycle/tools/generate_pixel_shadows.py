#!/usr/bin/env python3
"""Generate 3 resolution-matched hi-bit pixelart contact shadow textures for MMC2D v0.4.

Produces crisp, integer-grid 3-tone stepped pixel ellipses (no Gaussian blur, no
anti-aliasing) in cool midnight-slate tones matching MEAT CORP's cyberpunk biomes:
  - pixel_shadow_sm.png (24x10) : playable characters & small/medium enemies
  - pixel_shadow_md.png (44x16) : wide enemies, elites & mini-bosses
  - pixel_shadow_lg.png (80x28) : large campaign bosses

Usage:
  python3 tools/generate_pixel_shadows.py
"""
from pathlib import Path
from PIL import Image

OUT_DIR = Path(__file__).resolve().parents[1] / "assets" / "vfx" / "shadows"
OUT_DIR.mkdir(parents=True, exist_ok=True)

# Cool midnight-indigo shadow palette (never flat sterile pure black).
# 3 clean pixel-art bands: dark contact core, mid penumbra, crisp 1-texel outer rim.
COL_CORE  = (4,  7, 18, 178)   # ~70% alpha — crisp grounded contact under feet/base
COL_MID   = (7, 12, 28, 114)   # ~45% alpha — stepped pixel penumbra
COL_OUTER = (9, 16, 36,  54)   # ~21% alpha — crisp 1-texel outer contour (no flicker)

TIERS = [
    ("pixel_shadow_sm.png", 24, 10),
    ("pixel_shadow_md.png", 44, 16),
    ("pixel_shadow_lg.png", 80, 28),
]


def build_pixel_shadow(width: int, height: int) -> Image.Image:
    """Build a crisp stepped pixel-art contact ellipse on an integer pixel grid."""
    img = Image.new("RGBA", (width, height), (0, 0, 0, 0))
    px = img.load()

    cx = (width - 1) * 0.5
    cy = (height - 1) * 0.5
    # Leave 1 px transparent safety margin around border so NEAREST UV clamps cleanly
    rx = (width - 2) * 0.5
    ry = (height - 2) * 0.5

    # Subtle directional light bias (top-left overhead industrial lighting ->
    # contact core sits 0.5 texel up-left, outer rim extends slightly down-right)
    core_cx = cx - 0.35
    core_cy = cy - 0.35

    for y in range(height):
        for x in range(width):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            r_outer = (dx * dx + dy * dy) ** 0.5

            cdx = (x - core_cx) / (rx * 0.62)
            cdy = (y - core_cy) / (ry * 0.60)
            r_core = (cdx * cdx + cdy * cdy) ** 0.5

            mdx = (x - (cx - 0.15)) / (rx * 0.85)
            mdy = (y - (cy - 0.15)) / (ry * 0.84)
            r_mid = (mdx * mdx + mdy * mdy) ** 0.5

            if r_core <= 1.0:
                px[x, y] = COL_CORE
            elif r_mid <= 1.0:
                px[x, y] = COL_MID
            elif r_outer <= 1.0:
                px[x, y] = COL_OUTER
            else:
                px[x, y] = (0, 0, 0, 0)

    return img


def main() -> None:
    preview_w = 320
    preview_h = 260
    preview = Image.new("RGBA", (preview_w, preview_h), (48, 52, 60, 255))
    # Draw subtle 16x16 floor grid in preview to evaluate contrast
    ppx = preview.load()
    for y in range(preview_h):
        for x in range(preview_w):
            if x % 32 == 0 or y % 32 == 0:
                ppx[x, y] = (34, 38, 46, 255)
            elif y > preview_h // 2:
                # Bottom half brighter tile/slime tone to test contrast on bright floors too
                ppx[x, y] = (72, 118, 68, 255) if (x % 32 != 0 and y % 32 != 0) else (54, 92, 52, 255)

    y_cur = 20
    for name, w, h in TIERS:
        im = build_pixel_shadow(w, h)
        out_path = OUT_DIR / name
        im.save(out_path)
        print(f"Generated {out_path} ({w}x{h})")
        # Paste 3x NEAREST zoomed onto dark & bright halves of preview
        scale = 3 if w < 60 else 2
        zoomed = im.resize((w * scale, h * scale), Image.NEAREST)
        preview.alpha_composite(zoomed, ((preview_w - zoomed.width) // 2, y_cur))
        preview.alpha_composite(zoomed, ((preview_w - zoomed.width) // 2, y_cur + preview_h // 2))
        y_cur += zoomed.height + 14

    scratch_preview = Path("/home/itiger013/.gemini/antigravity/brain/a91cd268-c0f9-4b74-a97f-20920182bc72/scratch/pixel_shadows_sheet_preview.png")
    scratch_preview.parent.mkdir(parents=True, exist_ok=True)
    preview.save(scratch_preview)
    print(f"Saved zoomed preview: {scratch_preview}")


if __name__ == "__main__":
    main()

#!/usr/bin/env python3
"""Deterministic Hi-Bit 3-direction (7x3) character spritesheet & portrait builder for MMC2D v0.4.

Assembles:
  - Row 0 (South / Front): Col 0 = Idle, Cols 1..6 = 6-frame walk cycle
  - Row 1 (East / Right):  Col 0 = Idle, Cols 1..6 = 6-frame walk cycle (West via flip_h)
  - Row 2 (North / Back):  Col 0 = Idle, Cols 1..6 = 6-frame walk cycle

All 21 frames are chroma-keyed (JPEG-ringing safe), despilled, segmented cleanly via
projection/component bounds, height-normalized to exact native hi-bit pixels (default
74 px body inside 96x96 cell -> scale 1.0 in Godot), foot-baseline anchored (y=90),
and exported with QA contact sheet + animated GIFs.
"""
import argparse
from collections import deque
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont


CELL_W = 96
CELL_H = 96
FOOT_Y = 90  # Ground baseline inside 96x96 cell (6 px bottom breathing room)


def remove_magenta_bg(img: Image.Image) -> Image.Image:
    """Remove solid #FF00FF magenta background with JPEG-ringing despill & border flood-fill."""
    rgba = np.array(img.convert("RGBA"), dtype=np.int32)
    h, w, _ = rgba.shape
    r, g, b = rgba[:, :, 0], rgba[:, :, 1], rgba[:, :, 2]

    # Magenta score: high R and B relative to G
    min_rb = np.minimum(r, b)
    mag_excess = min_rb - g
    dist_ff00ff = np.sqrt((255 - r) ** 2 + g ** 2 + (255 - b) ** 2)

    # Candidate background mask (broad enough to catch JPEG ringing on flat magenta)
    bg_cand = (dist_ff00ff < 125) | ((min_rb > 150) & (mag_excess > 55))

    # Flood-fill from all 4 borders
    visited = np.zeros((h, w), dtype=bool)
    q = deque()
    for x in range(w):
        if bg_cand[0, x]:
            visited[0, x] = True
            q.append((0, x))
        if bg_cand[h - 1, x]:
            visited[h - 1, x] = True
            q.append((h - 1, x))
    for y in range(h):
        if bg_cand[y, 0] and not visited[y, 0]:
            visited[y, 0] = True
            q.append((y, 0))
        if bg_cand[y, w - 1] and not visited[y, w - 1]:
            visited[y, w - 1] = True
            q.append((y, w - 1))

    while q:
        cy, cx = q.popleft()
        for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
            if 0 <= ny < h and 0 <= nx < w and not visited[ny, nx] and bg_cand[ny, nx]:
                visited[ny, nx] = True
                q.append((ny, nx))

    # Also remove enclosed interior pockets that are unmistakably magenta/pink (between legs/arms/cables/white shirts)
    interior_pure_mag = (
        ((dist_ff00ff < 145) & (g < 110) & (min_rb > 140) & (mag_excess > 45))
        | ((min_rb > 175) & (mag_excess > 52) & (np.abs(r - b) < 70))
    )
    bg_mask = visited | interior_pure_mag

    # Dilate bg_mask iteratively to strip multi-pixel JPEG 8x8 block magenta fringe
    def _dilate1(m: np.ndarray) -> np.ndarray:
        d = np.zeros_like(m)
        d[1:, :] |= m[:-1, :]
        d[:-1, :] |= m[1:, :]
        d[:, 1:] |= m[:, :-1]
        d[:, :-1] |= m[:, 1:]
        return d

    for _ in range(3):
        fringe = _dilate1(bg_mask) & (~bg_mask)
        strong_fringe = fringe & (mag_excess > 26) & (min_rb > 105) & (np.abs(r - b) < 85)
        if not np.any(strong_fringe):
            break
        bg_mask |= strong_fringe

    # 6-px raw boundary despill (covers full JPEG 8x8 ringing halo on white sleeves/armor)
    ring = bg_mask.copy()
    for _ in range(6):
        ring = _dilate1(ring)
    despill = (ring & (~bg_mask)) & (mag_excess > 10) & (np.abs(r - b) < 95)

    out = rgba.copy()
    out[bg_mask, 3] = 0
    if np.any(despill):
        g_val = out[despill, 1]
        out[despill, 0] = np.minimum(out[despill, 0], g_val + 6)
        out[despill, 2] = np.minimum(out[despill, 2], g_val + 8)

    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def segment_horizontal_strip(rgba_img: Image.Image, expected_count: int) -> list[Image.Image]:
    """Segment a single horizontal strip into `expected_count` tightly cropped RGBA sprites."""
    arr = np.array(rgba_img)
    alpha = arr[:, :, 3] > 20
    h, w = alpha.shape
    col_counts = alpha.sum(axis=0)

    # Find contiguous X runs where col_counts >= 2
    runs = []
    in_run = False
    start = 0
    for x in range(w):
        if col_counts[x] >= 2 and not in_run:
            in_run = True
            start = x
        elif col_counts[x] < 2 and in_run:
            in_run = False
            if x - start >= 12:
                runs.append([start, x])
    if in_run and w - start >= 12:
        runs.append([start, w])

    # Merge very small gaps (< 10 px) belonging to same sprite (e.g. detached cable/hand)
    merged = []
    for r in runs:
        if merged and r[0] - merged[-1][1] < 10:
            merged[-1][1] = r[1]
        else:
            merged.append(r)

    # If too many small noise fragments, keep top `expected_count` by pixel area
    if len(merged) > expected_count:
        scored = []
        for r in merged:
            area = int(alpha[:, r[0]:r[1]].sum())
            scored.append((area, r))
        scored.sort(key=lambda t: t[0], reverse=True)
        merged = sorted([t[1] for t in scored[:expected_count]], key=lambda r: r[0])

    # If fewer than expected (two sprites touched), split the widest segment at its local minimum
    while len(merged) < expected_count and merged:
        widest_idx = max(range(len(merged)), key=lambda i: merged[i][1] - merged[i][0])
        x0, x1 = merged[widest_idx]
        span = x1 - x0
        if span < 30:
            break
        # Search middle 50% for lowest column density
        s0 = x0 + int(span * 0.25)
        s1 = x0 + int(span * 0.75)
        split_x = s0 + int(np.argmin(col_counts[s0:s1]))
        merged[widest_idx:widest_idx + 1] = [[x0, split_x], [split_x + 1, x1]]

    # Fallback: equal width grid if segmentation still mismatched
    if len(merged) != expected_count:
        cw = w / float(expected_count)
        merged = [[int(round(i * cw)), int(round((i + 1) * cw))] for i in range(expected_count)]

    crops = []
    for x0, x1 in merged:
        sub = rgba_img.crop((x0, 0, x1, h))
        # Remove isolated stray fragments (< 150 px in raw hi-res strip)
        sub = _remove_small_speckles(sub, min_pixels=150)
        bbox = sub.getbbox()
        if bbox:
            sub = sub.crop(bbox)
        crops.append(sub)
    return crops


def _remove_small_speckles(im: Image.Image, min_pixels: int = 20, rel_frac: float = 0.015) -> Image.Image:
    arr = np.array(im)
    mask = arr[:, :, 3] > 20
    h, w = mask.shape
    visited = np.zeros((h, w), dtype=bool)
    comps = []
    for y in range(h):
        for x in range(w):
            if mask[y, x] and not visited[y, x]:
                comp = []
                q = deque([(y, x)])
                visited[y, x] = True
                while q:
                    cy, cx = q.popleft()
                    comp.append((cy, cx))
                    for ny, nx in ((cy - 1, cx), (cy + 1, cx), (cy, cx - 1), (cy, cx + 1)):
                        if 0 <= ny < h and 0 <= nx < w and mask[ny, nx] and not visited[ny, nx]:
                            visited[ny, nx] = True
                            q.append((ny, nx))
                comps.append(comp)
    if not comps:
        return im
    max_len = max(len(c) for c in comps)
    thresh = max(min_pixels, int(max_len * rel_frac))
    for comp in comps:
        if len(comp) < thresh:
            for cy, cx in comp:
                arr[cy, cx, 3] = 0
    return Image.fromarray(arr, "RGBA")


def crisp_resize_sprite(spr: Image.Image, scale: float) -> Image.Image:
    """Downscale a raw hi-res pixel-art sprite to crisp native hi-bit pixels with hard alpha."""
    nw = max(1, int(round(spr.width * scale)))
    nh = max(1, int(round(spr.height * scale)))
    # Premultiply-safe resize: resize RGB and A cleanly, then threshold alpha hard
    # To avoid dark halos on RGB edges, fill transparent pixels with nearest edge color first
    arr = np.array(spr, dtype=np.uint8)
    alpha_orig = arr[:, :, 3]
    # Simple 2-pass dilation of RGB into transparent area so LANCZOS never mixes black/magenta
    rgb = arr[:, :, :3].copy()
    valid = alpha_orig > 128
    for _ in range(3):
        inv = ~valid
        if not np.any(inv):
            break
        for dy, dx in ((-1, 0), (1, 0), (0, -1), (0, 1)):
            src_y0 = max(0, -dy)
            src_y1 = arr.shape[0] - max(0, dy)
            dst_y0 = max(0, dy)
            dst_y1 = arr.shape[0] - max(0, -dy)
            src_x0 = max(0, -dx)
            src_x1 = arr.shape[1] - max(0, dx)
            dst_x0 = max(0, dx)
            dst_x1 = arr.shape[1] - max(0, -dx)
            fill_mask = inv[dst_y0:dst_y1, dst_x0:dst_x1] & valid[src_y0:src_y1, src_x0:src_x1]
            if np.any(fill_mask):
                rgb[dst_y0:dst_y1, dst_x0:dst_x1][fill_mask] = rgb[src_y0:src_y1, src_x0:src_x1][fill_mask]
                valid[dst_y0:dst_y1, dst_x0:dst_x1][fill_mask] = True
                inv[dst_y0:dst_y1, dst_x0:dst_x1][fill_mask] = False

    rgb_im = Image.fromarray(rgb, "RGB").resize((nw, nh), Image.LANCZOS)
    a_im = Image.fromarray(alpha_orig, "L").resize((nw, nh), Image.BILINEAR)
    a_arr = np.array(a_im)
    # Hard pixel-art alpha cutoff (zero blurry semi-transparent edges)
    a_hard = np.where(a_arr >= 120, 255, 0).astype(np.uint8)
    rgb_out = np.array(rgb_im, dtype=np.int32)
    # 1-px native boundary despill (eliminates any faint pink cast on bright white sleeves/armor next to transparent)
    trans = a_hard == 0
    near_trans = np.zeros_like(trans)
    near_trans[1:, :] |= trans[:-1, :]
    near_trans[:-1, :] |= trans[1:, :]
    near_trans[:, 1:] |= trans[:, :-1]
    near_trans[:, :-1] |= trans[:, 1:]
    edge = (~trans) & near_trans
    min_rb = np.minimum(rgb_out[:, :, 0], rgb_out[:, :, 2])
    pink_edge = edge & ((min_rb - rgb_out[:, :, 1]) > 10) & (np.abs(rgb_out[:, :, 0] - rgb_out[:, :, 2]) < 75)
    if np.any(pink_edge):
        gv = rgb_out[pink_edge, 1]
        rgb_out[pink_edge, 0] = np.minimum(rgb_out[pink_edge, 0], gv + 4)
        rgb_out[pink_edge, 2] = np.minimum(rgb_out[pink_edge, 2], gv + 6)
    out = np.dstack([np.clip(rgb_out, 0, 255).astype(np.uint8), a_hard])
    return Image.fromarray(out, "RGBA")


def apply_arena_readability_lift(
    spr: Image.Image,
    gamma: float = 0.86,
    gain: float = 1.12,
    sat_boost: float = 1.18,
) -> Image.Image:
    """Lift dark midtones & neon accents for dark-floor arena readability while keeping #0b0e17 outlines crisp."""
    if abs(gamma - 1.0) < 1e-4 and abs(gain - 1.0) < 1e-4 and abs(sat_boost - 1.0) < 1e-4:
        return spr
    arr = np.array(spr, dtype=np.float32)
    alpha = arr[:, :, 3]
    opaque = alpha > 128
    if not np.any(opaque):
        return spr

    rgb = arr[:, :, :3] / 255.0
    luma = 0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2]

    # Preserve deep dark pixel-art outlines (luma < 0.11 stays dark & sharp)
    lift_w = np.clip((luma - 0.09) / 0.11, 0.0, 1.0)
    # Softly taper gain near pure white so white shirts/plates keep shading contrast
    hi_taper = np.clip((1.05 - luma) / 0.35, 0.25, 1.0)
    eff_gain = 1.0 + (gain - 1.0) * hi_taper
    eff_gamma = 1.0 + (gamma - 1.0) * lift_w

    lifted = np.power(np.clip(rgb, 1e-6, 1.0), eff_gamma[:, :, None]) * (
        1.0 + (eff_gain[:, :, None] - 1.0) * lift_w[:, :, None]
    )
    lifted = np.clip(lifted, 0.0, 1.0)

    # Boost saturation & subtle pop on signature neon accents (orange vents, emerald cables, crimson ties, cyan visors)
    cmax = np.max(lifted, axis=2)
    cmin = np.min(lifted, axis=2)
    chroma = cmax - cmin
    accent_w = np.clip((chroma - 0.12) / 0.18, 0.0, 1.0) * lift_w
    luma_l = 0.299 * lifted[:, :, 0] + 0.587 * lifted[:, :, 1] + 0.114 * lifted[:, :, 2]
    sat_mult = 1.0 + (sat_boost - 1.0) * accent_w[:, :, None]
    lifted = luma_l[:, :, None] + (lifted - luma_l[:, :, None]) * sat_mult
    lifted = lifted * (1.0 + 0.08 * accent_w[:, :, None])
    lifted = np.clip(lifted, 0.0, 1.0)

    out = arr.copy()
    out[opaque, :3] = np.round(lifted[opaque] * 255.0)
    return Image.fromarray(np.clip(out, 0, 255).astype(np.uint8), "RGBA")


def place_in_cell(spr: Image.Image, bob_offset_y: int = 0) -> Image.Image:
    """Place sprite centered horizontally (by center-of-mass X) with feet locked to FOOT_Y."""
    cell = Image.new("RGBA", (CELL_W, CELL_H), (0, 0, 0, 0))
    spr = _remove_small_speckles(spr, min_pixels=5)
    bbox = spr.getbbox()
    if not bbox:
        return cell
    spr = spr.crop(bbox)
    arr = np.array(spr)
    xs = np.where(arr[:, :, 3] > 128)[1]
    com_x = float(np.median(xs)) if xs.size > 0 else spr.width / 2.0
    paste_x = int(round((CELL_W / 2.0) - com_x))
    paste_x = max(1, min(CELL_W - spr.width - 1, paste_x))
    paste_y = FOOT_Y - spr.height + bob_offset_y
    paste_y = max(1, min(CELL_H - spr.height - 1, paste_y))
    cell.alpha_composite(spr, (paste_x, paste_y))
    return cell


def build_portrait(portrait_path: Path, out_path: Path, native_size: int = 128) -> Image.Image:
    im = Image.open(portrait_path).convert("RGBA")
    # Center square crop if slightly non-square
    side = min(im.width, im.height)
    x0 = (im.width - side) // 2
    y0 = (im.height - side) // 2
    im = im.crop((x0, y0, x0 + side, y0 + side))
    # Downsample cleanly to crisp hi-bit native_size (128x128)
    small = im.resize((native_size, native_size), Image.LANCZOS)
    # Clean near-black obsidian bg to uniform #0b0e17 so it blends seamlessly with HUD/UI frames
    arr = np.array(small)
    dist_bg = np.sqrt((arr[:, :, 0].astype(np.int32) - 11) ** 2 + (arr[:, :, 1].astype(np.int32) - 14) ** 2 + (arr[:, :, 2].astype(np.int32) - 23) ** 2)
    arr[dist_bg < 10, :3] = [11, 14, 23]
    out = Image.fromarray(arr, "RGBA")
    out.save(out_path)
    return out


def save_qa_outputs(char_id: str, cells: list[list[Image.Image]], qa_dir: Path, portrait_im: Image.Image | None) -> None:
    qa_dir.mkdir(parents=True, exist_ok=True)
    font = ImageFont.load_default()
    zoom = 3

    # 1) Contact Sheet (7x3 at 3x zoom with labels & baseline guide)
    cw, ch = CELL_W * zoom, CELL_H * zoom
    pad_l, pad_t = 90, 44
    W = pad_l + cw * 7 + 20
    H = pad_t + ch * 3 + 20
    sheet = Image.new("RGBA", (W, H), (14, 20, 32, 255))
    draw = ImageDraw.Draw(sheet)
    draw.text((12, 12), f"{char_id.upper()} — 7x3 HI-BIT SPRITESHEET QA (3x zoom, cell={CELL_W}x{CELL_H}, foot_y={FOOT_Y})", fill=(39, 229, 255, 255), font=font)

    col_labels = ["IDLE (0)", "W1 CON-R", "W2 DWN-R", "W3 PAS-R", "W4 CON-L", "W5 DWN-L", "W6 PAS-L"]
    row_labels = ["ROW 0\nSOUTH", "ROW 1\nEAST", "ROW 2\nNORTH"]

    for c, cl in enumerate(col_labels):
        draw.text((pad_l + c * cw + 12, pad_t - 16), cl, fill=(255, 184, 79, 255), font=font)

    for r in range(3):
        ry = pad_t + r * ch
        draw.text((12, ry + ch // 2 - 14), row_labels[r], fill=(238, 244, 250, 255), font=font)
        # Baseline guide
        by = ry + FOOT_Y * zoom
        draw.line([(pad_l, by), (pad_l + cw * 7, by)], fill=(255, 70, 100, 140), width=1)
        for c in range(7):
            rx = pad_l + c * cw
            draw.rectangle([rx, ry, rx + cw - 1, ry + ch - 1], outline=(40, 58, 78, 255), width=1)
            up = cells[r][c].resize((cw, ch), Image.NEAREST)
            sheet.alpha_composite(up, (rx, ry))

    sheet.save(qa_dir / f"qa_{char_id}_contact.png")

    # 2) Animated GIFs (South, East, West, North — walking Cols 1..6 at 10 FPS)
    dir_specs = [
        ("south", cells[0][1:7], False),
        ("east",  cells[1][1:7], False),
        ("west",  cells[1][1:7], True),
        ("north", cells[2][1:7], False),
    ]
    for dname, frames, flip in dir_specs:
        gif_frames = []
        for idx, fr in enumerate(frames):
            f_use = fr.transpose(Image.FLIP_LEFT_RIGHT) if flip else fr
            bg = Image.new("RGBA", (cw, ch), (22, 30, 44, 255))
            d = ImageDraw.Draw(bg)
            # Subtle ground ellipse preview
            d.ellipse([cw // 2 - 52, FOOT_Y * zoom - 10, cw // 2 + 52, FOOT_Y * zoom + 16], fill=(10, 12, 22, 210))
            bg.alpha_composite(f_use.resize((cw, ch), Image.NEAREST), (0, 0))
            d.text((8, 8), f"{char_id.upper()} {dname.upper()} F{idx + 1}", fill=(255, 184, 79, 255), font=font)
            gif_frames.append(bg.convert("P", palette=Image.ADAPTIVE))
        gif_frames[0].save(
            qa_dir / f"qa_{char_id}_{dname}.gif",
            save_all=True,
            append_images=gif_frames[1:],
            duration=100,
            loop=0,
        )


def parse_order(order_str: str, n: int) -> list[int]:
    if not order_str:
        return list(range(n))
    vals = [int(x.strip()) for x in order_str.split(",") if x.strip() != ""]
    if len(vals) != n:
        raise ValueError(f"Expected {n} indices in order, got {vals}")
    return vals


def main() -> None:
    ap = argparse.ArgumentParser()
    ap.add_argument("--id", required=True)
    ap.add_argument("--turnaround", required=True)
    ap.add_argument("--south", required=True)
    ap.add_argument("--east", required=True)
    ap.add_argument("--north", required=True)
    ap.add_argument("--portrait", required=True)
    ap.add_argument("--out-sheet", required=True)
    ap.add_argument("--out-portrait", required=True)
    ap.add_argument("--qa-dir", required=True)
    ap.add_argument("--target-h", type=float, default=74.0)
    ap.add_argument("--order-south", default="")
    ap.add_argument("--order-east", default="")
    ap.add_argument("--order-north", default="")
    ap.add_argument("--mirror-north-cols", default="")
    ap.add_argument("--lift-gamma", type=float, default=0.86)
    ap.add_argument("--lift-gain", type=float, default=1.12)
    ap.add_argument("--accent-sat", type=float, default=1.18)
    args = ap.parse_args()

    mirror_north = {int(x.strip()) for x in args.mirror_north_cols.split(",") if x.strip() != ""}

    # 1) Segment turnaround (Front=0, East=1, Back=2)
    ta_clean = remove_magenta_bg(Image.open(args.turnaround))
    ta_sprites = segment_horizontal_strip(ta_clean, 3)
    ref_idle_h = float(np.median([s.height for s in ta_sprites]))
    print(f"[{args.id}] Turnaround heights: {[s.height for s in ta_sprites]} -> median={ref_idle_h:.1f}")

    # 2) Segment each 6-frame walk strip
    strip_paths = [
        ("south", args.south, parse_order(args.order_south, 6)),
        ("east",  args.east,  parse_order(args.order_east, 6)),
        ("north", args.north, parse_order(args.order_north, 6)),
    ]

    cells: list[list[Image.Image]] = []
    for row_idx, (dname, spath, order) in enumerate(strip_paths):
        idle_raw = ta_sprites[row_idx]
        idle_scale = args.target_h / float(idle_raw.height)
        idle_resized = apply_arena_readability_lift(
            crisp_resize_sprite(idle_raw, idle_scale),
            gamma=args.lift_gamma,
            gain=args.lift_gain,
            sat_boost=args.accent_sat,
        )
        idle_cell = place_in_cell(idle_resized)

        strip_clean = remove_magenta_bg(Image.open(spath))
        raw_frames = segment_horizontal_strip(strip_clean, 6)
        raw_frames = [raw_frames[i] for i in order]
        if dname == "north" and mirror_north:
            raw_frames = [
                f.transpose(Image.FLIP_LEFT_RIGHT) if idx in mirror_north else f
                for idx, f in enumerate(raw_frames)
            ]
        hs = [f.height for f in raw_frames]
        med_h = float(np.median(hs))
        print(f"[{args.id}] {dname:5s} walk raw heights: {hs} -> median={med_h:.1f}")

        # Keep natural small walk bob while clamping outlier scale drift (> +/-5%)
        base_scale = args.target_h / med_h
        row_cells = [idle_cell]
        for f_raw in raw_frames:
            scaled_h = f_raw.height * base_scale
            # Clamp extreme per-frame height drift to +/- 3 px around target_h
            if scaled_h > args.target_h + 3.0:
                f_scale = (args.target_h + 3.0) / float(f_raw.height)
            elif scaled_h < args.target_h - 3.0:
                f_scale = (args.target_h - 3.0) / float(f_raw.height)
            else:
                f_scale = base_scale
            f_resized = apply_arena_readability_lift(
                crisp_resize_sprite(f_raw, f_scale),
                gamma=args.lift_gamma,
                gain=args.lift_gain,
                sat_boost=args.accent_sat,
            )
            row_cells.append(place_in_cell(f_resized))
        cells.append(row_cells)

    # 3) Assemble 7x3 final spritesheet (672 x 288)
    final_sheet = Image.new("RGBA", (CELL_W * 7, CELL_H * 3), (0, 0, 0, 0))
    for r in range(3):
        for c in range(7):
            final_sheet.alpha_composite(cells[r][c], (c * CELL_W, r * CELL_H))

    out_sheet = Path(args.out_sheet)
    out_sheet.parent.mkdir(parents=True, exist_ok=True)
    final_sheet.save(out_sheet)
    print(f"[{args.id}] Saved 7x3 spritesheet: {out_sheet} ({final_sheet.width}x{final_sheet.height})")

    # 4) Build crisp 128x128 Hi-Bit portrait
    out_portrait = Path(args.out_portrait)
    out_portrait.parent.mkdir(parents=True, exist_ok=True)
    p_im = build_portrait(Path(args.portrait), out_portrait, native_size=128)
    print(f"[{args.id}] Saved portrait: {out_portrait} ({p_im.width}x{p_im.height})")

    # 5) Export QA contact sheet + 4 animated GIFs
    save_qa_outputs(args.id, cells, Path(args.qa_dir), p_im)
    print(f"[{args.id}] Saved QA contact sheet & GIFs to {args.qa_dir}")


if __name__ == "__main__":
    main()

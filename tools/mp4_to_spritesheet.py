#!/usr/bin/env python3
"""MP4-Animation → sauberer Loop als NxN / 256px-Spritesheet (+ GIF-Preview).

Pipeline (siehe MMC-Memo "MP4→Spritesheet-Pipeline"):
  1. Frames via ffmpeg extrahieren.
  2. Hintergrund (flaches Pink) → PURES Magenta #FC00F9 — rand-verbunden (Scanline-Floodfill)
     + Tight-Pass für eingeschlossene Exakt-BG-Taschen. Schützt pinke Sprite-Elemente.
     Es wird NICHT zu Alpha gekeyt; Magenta bleibt, der Nutzer keyt selbst.
  3. Loop: Grundperiode via Autokorrelation (kein Jitter), Start minimiert die Naht.
  4. grid*grid Frames gleichmäßig aus der Periode.
  5. Stabilisierung: Anker explizit positioniert.
       horizontal (--hanchor): corr  = Masken-Kreuzkorrelation auf Referenz (Mechs/symmetrisch)
                               upper = Kopf/Schulter-Schwerpunkt (Humanoide, Runner)
       vertikal  (--vanchor):  bottom = Unterkante/Füße konstant (Walker)
                               center = Körper-Schwerpunkt mittig (Hover/Drohnen)

Nutzung:
  python3 tools/mp4_to_spritesheet.py <video.mp4> --sheet-dir <d> --gif-dir <d> \
      [--grid 3] [--hanchor corr|upper] [--vanchor bottom|center] \
      [--gif-duration 90] [--period N --start N]
"""
from __future__ import annotations
import argparse, subprocess, tempfile
from pathlib import Path
import numpy as np
from PIL import Image, ImageFilter

MAGENTA = (252, 0, 249)          # #FC00F9 — klassisches Chroma-Key-Magenta
KEY_COLOR = MAGENTA              # aktiver Key-Ton; via --keycolor "#RRGGBB" umstellbar
FRAME_PX = 256
MARGIN = 16


# ─────────────────────── Frame-Extraktion ───────────────────────
def extract_frames(mp4: Path, tmp: Path) -> list[np.ndarray]:
    subprocess.run(["ffmpeg", "-v", "error", "-i", str(mp4), "-vsync", "0",
                    str(tmp / "f_%03d.png")], check=True)
    return [np.asarray(Image.open(p).convert("RGB"), dtype=np.uint8)
            for p in sorted(tmp.glob("f_*.png"))]


# ─────────────────────── Hintergrund → Magenta ───────────────────────
def _border_bg_color(frame: np.ndarray) -> np.ndarray:
    h, w, _ = frame.shape
    ring = np.concatenate([
        frame[0:3].reshape(-1, 3), frame[h-3:h].reshape(-1, 3),
        frame[:, 0:3].reshape(-1, 3), frame[:, w-3:w].reshape(-1, 3)])
    return np.median(ring, axis=0)


def _connected_to_border(mask: np.ndarray) -> np.ndarray:
    h, w = mask.shape
    out = np.zeros_like(mask)
    stack: list[tuple[int, int]] = []
    for x in range(w):
        if mask[0, x]:   stack.append((0, x))
        if mask[h-1, x]: stack.append((h-1, x))
    for y in range(h):
        if mask[y, 0]:   stack.append((y, 0))
        if mask[y, w-1]: stack.append((y, w-1))
    while stack:
        y, x = stack.pop()
        if out[y, x] or not mask[y, x]:
            continue
        xl = x
        while xl - 1 >= 0 and mask[y, xl-1] and not out[y, xl-1]:
            xl -= 1
        xr = x
        while xr + 1 < w and mask[y, xr+1] and not out[y, xr+1]:
            xr += 1
        out[y, xl:xr+1] = True
        for ny in (y-1, y+1):
            if 0 <= ny < h:
                seg = mask[ny, xl:xr+1] & ~out[ny, xl:xr+1]
                for idx in np.nonzero(seg)[0]:
                    stack.append((ny, xl + int(idx)))
    return out


def detect_video_key_color(frames: list[np.ndarray]) -> tuple[int, int, int]:
    """Median der Randfarbe über alle Frames — einheitlicher Key-Ton pro Video."""
    bgs = [_border_bg_color(f) for f in frames]
    med = np.median(np.stack(bgs), axis=0)
    return tuple(int(round(c)) for c in med)


def key_background(frame: np.ndarray, tol: float = 72.0, tol_tight: float = 32.0,
                   key_color: tuple[int, int, int] | None = None):
    """Rand-verbundenen BG + eingeschlossene Exakt-BG-Taschen → einheitlicher Key-Ton."""
    kc = key_color if key_color is not None else KEY_COLOR
    bg = _border_bg_color(frame)
    dist = np.sqrt(((frame.astype(np.float32) - bg) ** 2).sum(axis=2))
    bg_region = _connected_to_border(dist < tol)
    bg_region |= (dist < tol_tight)
    out = frame.copy()
    out[bg_region] = kc
    return out, ~bg_region


# ─────────────────────── Loop-Erkennung (Grundperiode) ───────────────────────
def _gray_small(frames):
    return [np.asarray(Image.fromarray(f).convert("L").resize((160, 90)), dtype=np.float32)
            for f in frames]


def find_loop(frames, min_p: int = 10, max_p: int = 60):
    n = len(frames)
    g = _gray_small(frames)
    max_p = min(max_p, n - 4)

    def diff(a, b):
        return float(np.mean((g[a] - g[b]) ** 2))

    scores = {L: float(np.mean([diff(i, i + L) for i in range(0, n - L)]))
              for L in range(min_p, max_p + 1)}
    if not scores:
        return 0, n
    Lbest = min(scores, key=scores.get)
    changed = True
    while changed:
        changed = False
        half = Lbest // 2
        if half >= min_p and scores.get(half, 1e9) <= scores[Lbest] * 1.35:
            Lbest, changed = half, True
    overall = float(np.mean([diff(i, i + 1) for i in range(n - 1)]))
    if scores[Lbest] > overall * 6:
        return 0, n
    s_best, seam_best = 0, 1e18
    for s in range(0, n - Lbest):
        seam = diff(s, s + Lbest)
        if seam < seam_best:
            seam_best, s_best = seam, s
    return s_best, Lbest


def pick_indices(start, period, n, nframes):
    return [(start + int(round(k * period / nframes))) % n for k in range(nframes)]


# ─────────────────────── Stabilisierung + Framing ───────────────────────
def _bbox(mask, min_run: int = 4):
    cols, rows = mask.sum(axis=0), mask.sum(axis=1)
    xs = np.nonzero(cols >= min_run)[0]
    ys = np.nonzero(rows >= min_run)[0]
    if len(xs) == 0 or len(ys) == 0:
        h, w = mask.shape
        return 0, 0, w - 1, h - 1
    return int(xs[0]), int(ys[0]), int(xs[-1]), int(ys[-1])


def _h_anchor_corr(masks, boxes):
    """Horizontale Körpermitte per Masken-Kreuzkorrelation auf Median-Breite-Referenz."""
    widths = [b[2] - b[0] for b in boxes]
    ref_i = int(np.argsort(widths)[len(widths) // 2])
    h, w = masks[0].shape
    sw = 320
    sh = max(1, round(h * sw / w))
    scale = w / sw
    small = [np.asarray(Image.fromarray((m * 255).astype(np.uint8)).resize((sw, sh))) > 127
             for m in masks]
    ref = small[ref_i]
    ref_cx = (boxes[ref_i][0] + boxes[ref_i][2]) / 2.0
    maxdx = int(sw * 0.30)
    centers = []
    for m in small:
        best, best_sc = 0, -1
        for dx in range(-maxdx, maxdx + 1):
            sc = (int((m[:, :sw - dx] & ref[:, dx:]).sum()) if dx >= 0
                  else int((m[:, -dx:] & ref[:, :sw + dx]).sum()))
            if sc > best_sc:
                best_sc, best = sc, dx
        centers.append(int(round(ref_cx - best * scale)))
    return centers


def _h_anchor_upper(masks, boxes, frac: float = 0.38):
    """Horizontaler Anker = Schwerpunkt-x des oberen Körperteils (Kopf/Schultern).

    Bei Lauf-/Schlagposen ist der Rumpf oben am stabilsten; Beine/Arme/Waffen schlagen
    unten/seitlich aus, ohne den Anker zu verziehen → kein Seitwärts-Wackeln.
    """
    xs = np.arange(masks[0].shape[1])
    centers = []
    for m, (x0, y0, x1, y1) in zip(masks, boxes):
        cut = y0 + max(1, int((y1 - y0) * frac))
        cols = m[y0:cut + 1, :].sum(axis=0).astype(np.float64)
        centers.append(int(round((cols * xs).sum() / cols.sum())) if cols.sum()
                       else (x0 + x1) // 2)
    return centers


def _chin_points(masks, boxes):
    """Virtueller Kinn-Punkt je Frame: Hals-Engstelle unter dem Kopf.

    Kopf von oben: Breite steigt (Schädel/Gesicht) → fällt auf ein Minimum (Hals = Kinn-Höhe)
    → steigt wieder (Schultern). Kinn-y = dieses erste Minimum nach dem Kopf-Peak;
    Kinn-x = Schwerpunkt-x der Kopfzeilen darüber. Stabiler Landmark, schwingt nicht mit
    Armen/Waffe/Umhang.
    """
    pts = []
    xs_all = np.arange(masks[0].shape[1])
    for m, (x0, y0, x1, y1) in zip(masks, boxes):
        H = max(6, y1 - y0)
        bot = int(H * 0.30)                       # nur oberer Körper (Kopf→Schulter)
        skull = max(1, int(H * 0.07))             # Schädelspitze überspringen
        w = np.array([float(m[y, x0:x1 + 1].sum()) for y in range(y0, y0 + bot + 1)])
        if len(w) >= 3:
            w = np.convolve(w, np.ones(3) / 3, mode="same")
        grad = np.diff(w)
        seg = grad[skull:]
        chin_off = (skull + int(np.argmax(seg))) if len(seg) else int(H * 0.12)
        chin_y = y0 + chin_off                     # Schulter-Beginn ≈ Kinnhöhe
        # x aus engem Gesichts-Band (Schultern/Arme contaminieren sonst die Mitte)
        face_bot = min(chin_y, y0 + max(2, int(H * 0.09)))
        face = m[y0:face_bot + 1, :]
        cols = face.sum(0).astype(np.float64)
        cx = (int(round((cols * xs_all).sum() / cols.sum()))
              if cols.sum() else (x0 + x1) // 2)
        pts.append((cx, int(chin_y)))
    return pts


def _v_anchors(masks, boxes, mode):
    if mode == "bottom":
        return [y1 for (_, _, _, y1) in boxes]
    ys = np.arange(masks[0].shape[0])          # center: Körper-Schwerpunkt-y
    out = []
    for m, (x0, y0, x1, y1) in zip(masks, boxes):
        rows = m.sum(axis=1).astype(np.float64)
        out.append(int(round((rows * ys).sum() / rows.sum())) if rows.sum()
                   else (y0 + y1) // 2)
    return out


def _centroids(masks):
    out = []
    for msk in masks:
        ys, xs = np.nonzero(msk)
        out.append((float(xs.mean()), float(ys.mean())) if len(xs) else (0.0, 0.0))
    return out


def _alpha_from_mask(mask):
    """Alpha-Kanal: 1px Erosion (killt BG-Fringe) + 1px Feather (weiche Kante)."""
    er = mask.copy()
    for ax, sh in ((0, 1), (0, -1), (1, 1), (1, -1)):
        er &= np.roll(mask, sh, axis=ax)
    im = Image.fromarray((er * 255).astype(np.uint8)).filter(ImageFilter.BoxBlur(1))
    return np.asarray(im, dtype=np.uint8)


def _resize_rgba(rgb, alpha, size):
    """LANCZOS-Resize premultiplied — kein BG-Bleed in halbtransparente Kanten."""
    a01 = alpha.astype(np.float32) / 255.0
    chans = []
    for c in range(3):
        prem = rgb[..., c].astype(np.float32) * a01
        chans.append(np.asarray(Image.fromarray(prem, mode="F").resize(size, Image.LANCZOS)))
    a_r = np.asarray(Image.fromarray(a01, mode="F").resize(size, Image.LANCZOS))
    a_safe = np.maximum(a_r, 1e-4)
    out = np.dstack([np.clip(np.asarray(c) / a_safe, 0, 255) for c in chans]
                    + [np.clip(a_r * 255.0, 0, 255)]).astype(np.uint8)
    return Image.fromarray(out, mode="RGBA")


def build_cells(keyed, masks, grid, hanchor, vanchor, upper_frac=0.38,
                alpha=False, anchors=None, key_color: tuple[int, int, int] | None = None):
    kc = key_color if key_color is not None else KEY_COLOR
    boxes = [_bbox(m) for m in masks]
    if anchors is not None:
        cxs, cys = list(anchors[0]), list(anchors[1])
    elif hanchor == "static" or vanchor == "static":
        cents = _centroids(masks)
        cx_st = int(round(np.median([c[0] for c in cents])))
        cy_st = int(round(np.median([c[1] for c in cents])))
        cxs = [cx_st] * len(masks) if hanchor == "static" else None
        cys = [cy_st] * len(masks) if vanchor == "static" else None
        if cxs is None:
            cxs = _h_anchor_upper(masks, boxes, upper_frac) if hanchor == "upper" \
                else _h_anchor_corr(masks, boxes)
        if cys is None:
            cys = _v_anchors(masks, boxes, vanchor)
        return _render_cells(keyed, masks, boxes, cxs, cys, vanchor, alpha, kc)
    elif hanchor == "chin":
        # EIN repräsentativer Kinn-Punkt (Median) als festes Zentrum für die ganze Animation.
        # Bei stehenden Einheiten ist der Kopf ~ortsfest → Median killt Detektor-Ausreißer
        # (erhobene Waffe auf Kopfhöhe) und jeglichen Jitter; Körper spielt natürlich drumherum.
        chin = _chin_points(masks, boxes)
        cx_med = int(np.median([p[0] for p in chin]))
        cxs = [cx_med] * len(masks)
    elif hanchor == "upper":
        cxs = _h_anchor_upper(masks, boxes, upper_frac)
    else:
        cxs = _h_anchor_corr(masks, boxes)
    if anchors is None:
        cys = _v_anchors(masks, boxes, vanchor)
    return _render_cells(keyed, masks, boxes, cxs, cys, vanchor, alpha, kc)


def _render_cells(keyed, masks, boxes, cxs, cys, vanchor, alpha,
                  key_color: tuple[int, int, int]):
    # gemeinsame Extents relativ zum Anker (cx, cy) — über alle Frames
    L = R = T = B = 0
    for (x0, y0, x1, y1), cx, cy in zip(boxes, cxs, cys):
        L = max(L, cx - x0); R = max(R, x1 - cx)
        T = max(T, cy - y0); B = max(B, y1 - cy)
    L, R, T, B = (int(np.ceil(v)) for v in (L, R, T, B))
    crop_w, crop_h = L + R + 1, T + B + 1
    scale = (FRAME_PX - 2 * MARGIN) / max(crop_w, crop_h)
    tw, th = max(1, round(crop_w * scale)), max(1, round(crop_h * scale))
    # Anker-Zielposition in der Zelle: x immer zentriert; y je nach Modus
    ax_cell = FRAME_PX / 2.0
    ay_cell = (FRAME_PX - MARGIN) if vanchor == "bottom" else FRAME_PX / 2.0
    # Clip-Schutz: Anker bleibt fix, aber Inhalt darf nie aus der Zelle ragen
    px = min(max(round(ax_cell - L * scale), 2), FRAME_PX - 2 - tw)
    py = min(max(round(ay_cell - T * scale), 2), FRAME_PX - 2 - th)

    cells = []
    for frame, mask, cx, cy in zip(keyed, masks, cxs, cys):
        crop = np.full((crop_h, crop_w, 3), key_color, dtype=np.uint8)
        cxL, cyT = cx - L, cy - T
        sx0, sy0 = max(0, cxL), max(0, cyT)
        sx1, sy1 = min(frame.shape[1], cx + R + 1), min(frame.shape[0], cy + B + 1)
        crop[sy0 - cyT:sy1 - cyT, sx0 - cxL:sx1 - cxL] = frame[sy0:sy1, sx0:sx1]
        if alpha:
            a_full = _alpha_from_mask(mask)
            a_crop = np.zeros((crop_h, crop_w), dtype=np.uint8)
            a_crop[sy0 - cyT:sy1 - cyT, sx0 - cxL:sx1 - cxL] = a_full[sy0:sy1, sx0:sx1]
            crop[a_crop == 0] = 0          # BG schwarz statt Magenta — kein Pink-Bleed
            crop_im = _resize_rgba(crop, a_crop, (tw, th))
            cell = Image.new("RGBA", (FRAME_PX, FRAME_PX), (0, 0, 0, 0))
            cell.paste(crop_im, (px, py), crop_im)
        else:
            crop_im = Image.fromarray(crop).resize((tw, th), Image.LANCZOS)
            cell = Image.new("RGB", (FRAME_PX, FRAME_PX), key_color)
            cell.paste(crop_im, (px, py))
        cells.append(cell)
    return cells


# ─────────────────────── Ausgabe ───────────────────────
GIF_BG = (30, 30, 34)   # dunkles Preview-Grau für Alpha-GIFs


def make_sheet(cells, grid, key_color: tuple[int, int, int] | None = None):
    kc = key_color if key_color is not None else KEY_COLOR
    rgba = cells[0].mode == "RGBA"
    sheet = Image.new("RGBA" if rgba else "RGB", (FRAME_PX * grid, FRAME_PX * grid),
                      (0, 0, 0, 0) if rgba else kc)
    for i, c in enumerate(cells):
        r, col = divmod(i, grid)
        sheet.paste(c, (col * FRAME_PX, r * FRAME_PX))
    return sheet


def make_gif(cells, path: Path, duration_ms: int):
    if cells[0].mode == "RGBA":
        flat = []
        for c in cells:
            bg = Image.new("RGB", c.size, GIF_BG)
            bg.paste(c, (0, 0), c)
            flat.append(bg)
        cells = flat
    cells[0].save(path, save_all=True, append_images=cells[1:],
                  loop=0, duration=duration_ms, disposal=2)


def sanitize(stem: str) -> str:
    return stem.lower().replace(" ", "_").replace("-", "_")


def pingpong_indices(start: int, nframes: int) -> list[int]:
    """Ping-Pong: [s, s+1, ..., s+half-1, s+half-2, ..., s+1] mit Länge nframes.
    Naht = diff(frame[s+1], frame[s]) ≈ 1 Inter-Frame-Schritt → ~0."""
    half = nframes // 2 + 1          # 9 für 16-Frame-Grid
    fwd = [start + i for i in range(half)]
    bwd = [start + half - 2 - i for i in range(nframes - half)]
    return fwd + bwd


def process(mp4, sheet_dir, gif_dir, *, grid, hanchor, vanchor, tol,
            gif_duration, period=None, start=None, upper_frac=0.38, alpha=False,
            key_from_border: bool = False, pingpong: bool = False,
            fixed_cx: int | None = None, fixed_cy: int | None = None):
    nframes = grid * grid
    with tempfile.TemporaryDirectory() as td:
        frames = extract_frames(mp4, Path(td))
    n = len(frames)
    if n == 0:
        raise ValueError(f"Keine Frames aus {mp4} extrahiert — Video leer oder nicht lesbar.")
    key_color = detect_video_key_color(frames) if key_from_border else KEY_COLOR
    if pingpong:
        half = nframes // 2 + 1
        if start is None:
            # Bestes Ping-Pong-Fenster: minimale Naht diff(s, s+1)
            if n > half:
                g = [np.asarray(Image.fromarray(f).convert("L").resize((160, 90)),
                                dtype=np.float32) for f in frames]
                best_s, best_d = 0, 1e18
                for s in range(n - half):
                    d = float(np.mean((g[s] - g[s + 1]) ** 2))
                    if d < best_d:
                        best_d, best_s = d, s
                start = best_s
            else:
                start = 0
        raw_idxs = pingpong_indices(start, nframes)
        # Bei kurzen Videos (n < start + half) sauber innerhalb [0, n-1] reflektieren/clampen.
        idxs = [min(max(0, i), n - 1) for i in raw_idxs]
        period = half   # nur für Rückgabe-Info
    else:
        if period is None or start is None:
            s, p = find_loop(frames)
            start = s if start is None else start
            period = p if period is None else period
        idxs = pick_indices(start, period, n, nframes)
    keyed, masks = [], []
    for i in idxs:
        k, m = key_background(frames[i], tol=tol, key_color=key_color)
        keyed.append(k); masks.append(m)
    if hanchor == "static" or vanchor == "static":
        # Drift-Check: bei wanderndem Motiv waere statischer Crop falsch
        cents = _centroids(masks)
        mx = np.median([c[0] for c in cents]); my = np.median([c[1] for c in cents])
        dev = max(max(abs(c[0]-mx), abs(c[1]-my)) for c in cents)
        if dev > 60:
            print(f"  WARNUNG {mp4.name}: Zentroid-Drift {dev:.0f}px — static evtl. ungeeignet")
    if fixed_cx is not None or fixed_cy is not None:
        # Fixer Ankerpunkt — kein Tracking. Fehlende Achse = Videomitte.
        fh, fw = frames[0].shape[:2]
        cx = fixed_cx if fixed_cx is not None else fw // 2
        cy = fixed_cy if fixed_cy is not None else fh // 2
        anchors = ([cx] * len(keyed), [cy] * len(keyed))
        cells = build_cells(keyed, masks, grid, hanchor, vanchor, upper_frac, alpha=alpha,
                            anchors=anchors, key_color=key_color)
    else:
        cells = build_cells(keyed, masks, grid, hanchor, vanchor, upper_frac, alpha=alpha,
                            key_color=key_color)
    name = sanitize(mp4.stem)
    sheet_path = sheet_dir / f"{name}_{grid}x{grid}_256.png"
    make_sheet(cells, grid, key_color=key_color).save(sheet_path)
    gif_path = gif_dir / f"{name}_loop_preview.gif"
    make_gif(cells, gif_path, gif_duration)
    return {"src": mp4.name, "frames": n, "start": start, "period": period,
            "grid": grid, "sheet": sheet_path.name,
            "key_color": key_color, "pingpong": pingpong}


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("videos", nargs="+", type=Path)
    ap.add_argument("--sheet-dir", required=True, type=Path)
    ap.add_argument("--gif-dir", required=True, type=Path)
    ap.add_argument("--grid", type=int, default=3)
    ap.add_argument("--hanchor", choices=["corr", "upper", "chin", "static"], default="corr")
    ap.add_argument("--vanchor", choices=["bottom", "center", "static"], default="bottom")
    ap.add_argument("--keycolor", type=str, default=None,
                    help='Key-Ton als "#RRGGBB" (Default Magenta #FC00F9)')
    ap.add_argument("--key-from-border", action="store_true",
                    help="Key-Ton pro Video aus Median der Randfarbe (statt Magenta/--keycolor)")
    ap.add_argument("--alpha", action="store_true",
                    help="BG zu Alpha keyen (RGBA-Sheet, GIF auf dunklem Preview-Grau)")
    ap.add_argument("--tol", type=float, default=72.0)
    ap.add_argument("--gif-duration", type=int, default=90)
    ap.add_argument("--period", type=int, default=None)
    ap.add_argument("--start", type=int, default=None)
    ap.add_argument("--upper-frac", type=float, default=0.38)
    ap.add_argument("--cx", type=int, default=None,
                    help="Fester horizontaler Ankerpunkt in Videopixeln (kein H-Tracking)")
    ap.add_argument("--cy", type=int, default=None,
                    help="Fester vertikaler Ankerpunkt in Videopixeln (kein V-Tracking)")
    ap.add_argument("--pingpong", action="store_true",
                    help="Ping-Pong-Loop: s..s+half hin, s+half-2..s+1 zurück. "
                         "Naht ≈ 1 Inter-Frame. --start = Fenster-Anfang (auto wenn fehlt).")
    a = ap.parse_args()
    if a.keycolor:
        global KEY_COLOR
        h = a.keycolor.lstrip("#")
        KEY_COLOR = tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
    a.sheet_dir.mkdir(parents=True, exist_ok=True)
    a.gif_dir.mkdir(parents=True, exist_ok=True)
    for v in a.videos:
        info = process(v, a.sheet_dir, a.gif_dir, grid=a.grid, hanchor=a.hanchor,
                       vanchor=a.vanchor, tol=a.tol, gif_duration=a.gif_duration,
                       period=a.period, start=a.start, upper_frac=a.upper_frac,
                       alpha=a.alpha, key_from_border=a.key_from_border,
                       pingpong=a.pingpong, fixed_cx=a.cx, fixed_cy=a.cy)
        kc = info["key_color"]
        khex = f"#{kc[0]:02x}{kc[1]:02x}{kc[2]:02x}"
        pp = " [PINGPONG]" if info.get("pingpong") else ""
        print(f"  {info['src']:46} {info['grid']}x{info['grid']} "
              f"key={khex} period={info['period']:>2} start={info['start']:>2}{pp} -> {info['sheet']}")


if __name__ == "__main__":
    main()

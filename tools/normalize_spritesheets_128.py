#!/usr/bin/env python3
"""Normalisiert Entity-Spritesheets auf max. 128px/Frame und kompensiert die
Ingame-Scale, so dass die On-Screen-Groesse identisch bleibt.

- Frame-weise Extraktion + Premultiplied-Alpha-LANCZOS-Downscale (kein Atlas-Bleeding)
- Laengste Frame-Seite -> 128, Aspect bleibt erhalten
- Original wird nach old_archived/128px_normalize_<DATE>/ kopiert, dann am Originalpfad
  durch die verkleinerte Version ersetzt
- Pro .tscn-Usage: scale = Vector2(old_scale*old_fw/new_fw, old_scale*old_fh/new_fh)

Aufruf:  python3 normalize_spritesheets_128.py [--apply]   (ohne --apply = Dry-Run)
"""
import os, re, sys, glob, shutil
from pathlib import Path
from PIL import Image

ROOT = str(Path(__file__).resolve().parent.parent / "meat-machine-cycle")
ARCHIVE = os.path.join(ROOT, "assets", "old_archived", "128px_normalize_2026-06-01")
APPLY = "--apply" in sys.argv
LIMIT = 128

ext_re  = re.compile(r'\[ext_resource type="Texture2D" path="([^"]+)" id="([^"]+)"\]')
node_re = re.compile(r'^\[node name="([^"]+)" type="([^"]+)"')

def res_to_abs(p):
    return os.path.join(ROOT, p[len("res://"):]) if p.startswith("res://") else p

# ---------- 1. Alle Usages einsammeln (wie der Analyzer) ----------
usages = []  # dict: scene, node, tid, tex, hf, vf, scale_line_idx, scale
for tscn in glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True):
    with open(tscn) as f:
        lines = f.readlines()
    idmap = {}
    for l in lines:
        m = ext_re.search(l)
        if m: idmap[m.group(2)] = m.group(1)
    cur = None; props = {}; cur_start = 0
    def flush(node, props, start):
        tid = props.get("texture")
        if not tid or tid not in idmap: return
        if props.get("hframes") is None: return
        usages.append({
            "scene": tscn, "node": node, "tex": idmap[tid],
            "hf": props["hframes"], "vf": props.get("vframes", 1),
            "scale": props.get("scale"), "scale_idx": props.get("scale_idx"),
            "node_start": start,
        })
    for i, l in enumerate(lines):
        nm = node_re.match(l)
        if nm:
            if cur: flush(cur, props, cur_start)
            cur = nm.group(1); props = {}; cur_start = i; continue
        if cur is None: continue
        m = re.match(r'texture = ExtResource\("([^"]+)"\)', l)
        if m: props["texture"] = m.group(1)
        m = re.match(r'hframes = (\d+)', l)
        if m: props["hframes"] = int(m.group(1))
        m = re.match(r'vframes = (\d+)', l)
        if m: props["vframes"] = int(m.group(1))
        m = re.match(r'scale = Vector2\(([-\d.eE]+), ([-\d.eE]+)\)', l)
        if m: props["scale"] = (float(m.group(1)), float(m.group(2))); props["scale_idx"] = i
    if cur: flush(cur, props, cur_start)

# ---------- 2. Pro Textur gruppieren, oversized filtern ----------
by_tex = {}
for u in usages:
    by_tex.setdefault(u["tex"], []).append(u)

oversized = {}
for tex, us in by_tex.items():
    abspath = res_to_abs(tex)
    if not os.path.exists(abspath): continue
    with Image.open(abspath) as im:
        w, h = im.size
    # Grid-Konsistenz pruefen
    grids = {(u["hf"], u["vf"]) for u in us}
    if len(grids) > 1:
        print(f"!! WARN multi-grid {os.path.basename(tex)}: {grids} -> skip", file=sys.stderr)
        continue
    hf, vf = grids.pop()
    fw, fh = w / hf, h / vf
    if max(fw, fh) <= LIMIT: continue
    oversized[tex] = {"abs": abspath, "w": w, "h": h, "hf": hf, "vf": vf,
                      "fw": fw, "fh": fh, "uses": us}

# ---------- 3. Downscale-Plan berechnen ----------
def plan(meta):
    fw, fh, hf, vf = meta["fw"], meta["fh"], meta["hf"], meta["vf"]
    if fw >= fh:
        new_fw = LIMIT; new_fh = max(1, round(fh * LIMIT / fw))
    else:
        new_fh = LIMIT; new_fw = max(1, round(fw * LIMIT / fh))
    return new_fw, new_fh

# ---------- 4. Bild verkleinern (frame-weise, premult alpha) ----------
def downscale_sheet(meta, new_fw, new_fh):
    src = Image.open(meta["abs"]).convert("RGBA")
    hf, vf = meta["hf"], meta["vf"]
    ofw, ofh = src.width // hf, src.height // vf   # int frame size (Quelle ist exakt teilbar)
    # Quelle kann Restpixel haben falls nicht exakt teilbar -> floor
    out = Image.new("RGBA", (new_fw * hf, new_fh * vf), (0, 0, 0, 0))
    for r in range(vf):
        for c in range(hf):
            box = (c * ofw, r * ofh, c * ofw + ofw, r * ofh + ofh)
            frame = src.crop(box)
            # premultiply
            px = frame.load()
            premul = Image.new("RGBA", frame.size)
            pp = premul.load()
            for y in range(frame.height):
                for x in range(frame.width):
                    rr, gg, bb, aa = px[x, y]
                    pp[x, y] = (rr * aa // 255, gg * aa // 255, bb * aa // 255, aa)
            small = premul.resize((new_fw, new_fh), Image.LANCZOS)
            # unpremultiply
            sp = small.load()
            res = Image.new("RGBA", small.size)
            rp = res.load()
            for y in range(small.height):
                for x in range(small.width):
                    rr, gg, bb, aa = sp[x, y]
                    if aa == 0:
                        rp[x, y] = (0, 0, 0, 0)
                    else:
                        rp[x, y] = (min(255, rr * 255 // aa), min(255, gg * 255 // aa), min(255, bb * 255 // aa), aa)
            out.paste(res, (c * new_fw, r * new_fh))
    return out

# ---------- 5. Ausfuehren ----------
print(f"{'APPLY' if APPLY else 'DRY-RUN'}  |  oversized textures: {len(oversized)}\n")
if APPLY:
    os.makedirs(ARCHIVE, exist_ok=True)

scene_edits = {}  # scene_path -> list of (line_idx, new_line)
for tex, meta in sorted(oversized.items()):
    new_fw, new_fh = plan(meta)
    base = os.path.basename(tex)
    print(f"{base:50} {meta['fw']:.0f}x{meta['fh']:.0f} -> {new_fw}x{new_fh}  ({len(meta['uses'])} usage(s))")
    for u in meta["uses"]:
        if u["scale"] is None or u["scale_idx"] is None:
            print(f"    !! {os.path.relpath(u['scene'],ROOT)}::{u['node']}  KEINE scale-Zeile gefunden -> manuell", file=sys.stderr)
            continue
        osx, osy = u["scale"]
        nsx = osx * meta["fw"] / new_fw
        nsy = osy * meta["fh"] / new_fh
        old_on = (meta["fw"]*osx, meta["fh"]*osy)
        new_on = (new_fw*nsx, new_fh*nsy)
        print(f"    {os.path.basename(u['scene']):42}::{u['node']:14} scale {osx:.4f},{osy:.4f} -> {nsx:.4f},{nsy:.4f}  onscreen {old_on[0]:.0f}x{old_on[1]:.0f}=>{new_on[0]:.0f}x{new_on[1]:.0f}")
        scene_edits.setdefault(u["scene"], []).append(
            (u["scale_idx"], f"scale = Vector2({nsx:.5f}, {nsy:.5f})\n"))
    if APPLY:
        arch = os.path.join(ARCHIVE, base)
        if not os.path.exists(arch):
            shutil.copy2(meta["abs"], arch)
        new_img = downscale_sheet(meta, new_fw, new_fh)
        new_img.save(meta["abs"])

# ---------- 6. Scene-Scales schreiben ----------
if APPLY:
    for scene, edits in scene_edits.items():
        with open(scene) as f:
            lines = f.readlines()
        for idx, newline in edits:
            lines[idx] = newline
        with open(scene, "w") as f:
            f.writelines(lines)
    print(f"\nApplied: {len(oversized)} Texturen verkleinert + archiviert, "
          f"{sum(len(e) for e in scene_edits.values())} scale-Zeilen in {len(scene_edits)} Scenes aktualisiert.")
else:
    print(f"\nDry-Run: {len(oversized)} Texturen, {sum(len(e) for e in scene_edits.values())} scale-Edits geplant.")

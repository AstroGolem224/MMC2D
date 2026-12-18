#!/usr/bin/env python3
"""Analyse aller Sprite2D-Spritesheet-Nutzungen: Frame-Groesse vs. 128px-Limit.

Parst alle .tscn-Dateien, findet Nodes mit texture(ExtResource)+hframes+vframes(+scale),
liest die PNG-Dimensionen und berechnet Frame-Groesse sowie On-Screen-Groesse.
"""
import os, re, sys, glob
from pathlib import Path
from PIL import Image

ROOT = str(Path(__file__).resolve().parent.parent / "meat-machine-cycle")

def res_to_abs(path):
    # res://assets/... -> abs
    if path.startswith("res://"):
        return os.path.join(ROOT, path[len("res://"):])
    return path

png_cache = {}
def png_size(abspath):
    if abspath in png_cache:
        return png_cache[abspath]
    try:
        with Image.open(abspath) as im:
            png_cache[abspath] = im.size
    except Exception as e:
        png_cache[abspath] = None
    return png_cache[abspath]

ext_re   = re.compile(r'\[ext_resource type="Texture2D" path="([^"]+)" id="([^"]+)"\]')
node_re  = re.compile(r'^\[node name="([^"]+)" type="([^"]+)"')
results = []

for tscn in glob.glob(os.path.join(ROOT, "scenes", "**", "*.tscn"), recursive=True):
    with open(tscn) as f:
        lines = f.readlines()
    # id -> texture path
    idmap = {}
    for l in lines:
        m = ext_re.search(l)
        if m:
            idmap[m.group(2)] = m.group(1)
    # walk nodes
    cur = None
    node_props = {}
    def flush(node, props):
        if not props.get("texture"): return
        tid = props["texture"]
        if tid not in idmap: return
        texpath = idmap[tid]
        if "spritesheet" not in texpath.lower() and "sheet" not in texpath.lower() and props.get("hframes") is None:
            return
        hf = props.get("hframes", 1)
        vf = props.get("vframes", 1)
        sc = props.get("scale", 1.0)
        abspath = res_to_abs(texpath)
        size = png_size(abspath)
        if not size: return
        w, h = size
        fw = w / hf
        fh = h / vf
        results.append({
            "scene": os.path.relpath(tscn, ROOT),
            "node": node,
            "tex": texpath,
            "w": w, "h": h, "hf": hf, "vf": vf,
            "fw": fw, "fh": fh, "scale": sc,
            "on_w": fw*sc, "on_h": fh*sc,
        })
    for l in lines:
        nm = node_re.match(l)
        if nm:
            if cur: flush(cur, node_props)
            cur = nm.group(1); node_props = {}
            continue
        if cur is None: continue
        m = re.match(r'texture = ExtResource\("([^"]+)"\)', l)
        if m: node_props["texture"] = m.group(1)
        m = re.match(r'hframes = (\d+)', l)
        if m: node_props["hframes"] = int(m.group(1))
        m = re.match(r'vframes = (\d+)', l)
        if m: node_props["vframes"] = int(m.group(1))
        m = re.match(r'scale = Vector2\(([-\d.eE]+), ([-\d.eE]+)\)', l)
        if m: node_props["scale"] = float(m.group(1))
    if cur: flush(cur, node_props)

# dedupe by (tex,hf,vf) for "needs resize" view, but list all usages
print(f"{'FRAME':>11} {'>128?':<6} {'scale':>8} {'onscreen':>11} {'grid':>6}  tex / scene·node")
results.sort(key=lambda r: -max(r['fw'], r['fh']))
oversized_tex = {}
for r in results:
    big = max(r['fw'], r['fh']) > 128
    flag = "OVER" if big else ""
    print(f"{r['fw']:5.0f}x{r['fh']:<5.0f} {flag:<6} {r['scale']:8.4f} {r['on_w']:4.0f}x{r['on_h']:<4.0f}  {r['hf']}x{r['vf']:<3}  {os.path.basename(r['tex'])}  [{os.path.basename(r['scene'])}·{r['node']}]")
    if big:
        oversized_tex.setdefault((r['tex'], r['hf'], r['vf']), []).append(r)

print("\n=== OVERSIZED TEXTURES (frame > 128px) ===")
for (tex, hf, vf), uses in oversized_tex.items():
    r = uses[0]
    f = 128.0 / max(r['fw'], r['fh'])
    print(f"{os.path.basename(tex):55} frame {r['fw']:.0f}x{r['fh']:.0f} grid {hf}x{vf}  downscale x{f:.4f} -> {r['fw']*f:.0f}x{r['fh']*f:.0f}  ({len(uses)} usage(s))")
print(f"\nTotal usages: {len(results)} | oversized textures: {len(oversized_tex)}")

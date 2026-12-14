"""Generiert die Biom-Uebersicht (biome_overview.html) frisch aus den CSVs.

Quellen:
  - data/enemies.csv, data/bosses.csv   -> Stats, Namen, Behavior, Zone, Membership
  - assets/biomes/<zone>/{tiles,decorations,destructibles}/  -> Asset-Counts (rekursiv)
  - bestehende HTML (--old)             -> pro enemy_id PRESERVIERT:
        * Sprite-Render-Groesse ("75x75")  (sonst aus Scene berechnet, sonst "-")
        * Kategorie (Gegner/Elite/Boss)     (haendische Overrides bleiben erhalten)

Neue Entities (nur in CSV): Kategorie per Heuristik (id enthaelt 'elite' -> Elite,
in bosses.csv -> Boss, sonst Gegner), Sprite aus Scene oder "-".

Re-run nach CSV-Aenderung:
  python tools/generate_biome_overview.py \
      --old ~/Downloads/biome_overview.html \
      --out ~/Downloads/biome_overview.html
"""
from __future__ import annotations
import argparse, csv, html, re
from datetime import date
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DATA = ROOT / "data"
ASSETS = ROOT / "meat-machine-cycle" / "assets" / "biomes"
IMG_EXT = {".png", ".jpg", ".jpeg", ".webp"}

# zone (CSV/Asset-Ordner) -> (Nr, Anzeigename, Farbe, Anchor-Suffix)
BIOMES = {
    "01_office":           ("01", "Büro",             "#5d7491", "01_office"),
    "02_server_room":      ("02", "Server Room",      "#2b8c7a", "02_server_room"),
    "03_ceo":              ("03", "CEO Penthouse",    "#b08a3c", "03_ceo"),
    "04_cafeteria":        ("04", "Kantine",          "#c46a5a", "04_kantine"),
    "05_fleshtek_lab":     ("05", "FleshTek Lab",     "#8a4caf", "05_fleshtek_lab"),
    "06_recycling":        ("06", "Recycling",        "#7b5a3a", "06_recycling"),
    "07_fleshtek_outpost": ("07", "FleshTek Outpost", "#a04c6d", "07_fleshtek_outpost"),
    "08_gym":              ("08", "Gym",              "#3a8ccc", "08_gym"),
    "09_cloud":            ("09", "Cloud",            "#3a3a55", "09_cloud"),
    "shared":              ("—",  "Shared (cross-biome)", "#666", "shared"),
}
ZONE_ORDER = list(BIOMES.keys())
CAT_RANK = {"Gegner": 0, "Elite": 1, "Boss": 2}


def fmt(v):
    """CSV-Zahl -> kompakter String: 600.0->600, 6.4->6.4, leer->0."""
    try:
        f = float(v)
    except (TypeError, ValueError):
        return "0"
    return str(int(f)) if f == int(f) else ("%g" % f)


def esc(s):
    return html.escape(s or "")


# ---------------------------------------------------------------- old-HTML parse
ROW_RE = re.compile(
    r'<span class="tag tag-(?P<cat>\w+)">.*?'
    r'<span class="id">(?P<id>[^<]+)</span>.*?'
    r'<td class="n sprite">(?P<sprite>[^<]+)</td>',
    re.S,
)


def parse_old(path: Path):
    """enemy_id -> {'cat': str, 'sprite': str} aus bestehender HTML."""
    if not path or not path.exists():
        return {}
    text = path.read_text(encoding="utf-8")
    out = {}
    for m in ROW_RE.finditer(text):
        out[m.group("id")] = {"cat": m.group("cat"), "sprite": m.group("sprite").strip()}
    return out


# ------------------------------------------------------------ sprite from scene
_png_cache: dict[str, tuple | None] = {}


def _png_size(rel: str):
    if rel in _png_cache:
        return _png_cache[rel]
    try:
        from PIL import Image
        abs_path = ROOT / "meat-machine-cycle" / rel
        with Image.open(abs_path) as im:
            _png_cache[rel] = im.size
    except Exception:
        _png_cache[rel] = None
    return _png_cache[rel]


def render_from_scene(scene_res: str):
    """Berechnet 'BxH' aus Sprite2D(texture, hframes, vframes, scale) der Scene."""
    if not scene_res or not scene_res.startswith("res://"):
        return None
    scene = ROOT / "meat-machine-cycle" / scene_res[len("res://"):]
    if not scene.exists():
        return None
    try:
        text = scene.read_text(encoding="utf-8")
    except Exception:
        return None
    ext = dict(re.findall(r'\[ext_resource type="Texture2D" path="([^"]+)" id="([^"]+)"\]', text))
    ext = {v: k for k, v in ext.items()}  # id -> path
    best = None
    for block in re.split(r'\n(?=\[node )', text):
        if 'type="Sprite2D"' not in block and 'type="AnimatedSprite2D"' not in block:
            continue
        tm = re.search(r'texture = ExtResource\("([^"]+)"\)', block)
        if not tm or tm.group(1) not in ext:
            continue
        size = _png_size(ext[tm.group(1)][len("res://"):])
        if not size:
            continue
        hf = int((re.search(r'hframes = (\d+)', block) or [0, 1])[1]) if re.search(r'hframes = (\d+)', block) else 1
        vf = int((re.search(r'vframes = (\d+)', block) or [0, 1])[1]) if re.search(r'vframes = (\d+)', block) else 1
        sm = re.search(r'scale = Vector2\(([-\d.]+), ([-\d.]+)\)', block)
        sx, sy = (float(sm.group(1)), float(sm.group(2))) if sm else (1.0, 1.0)
        w = round(size[0] / max(hf, 1) * abs(sx))
        h = round(size[1] / max(vf, 1) * abs(sy))
        cand = (w, h)
        if best is None or w * h > best[0] * best[1]:
            best = cand
    return f"{best[0]}×{best[1]}" if best else None


# ------------------------------------------------------------------- CSV laden
def load_csv(name):
    with (DATA / name).open(encoding="utf-8") as f:
        return list(csv.DictReader(f))


def build_entities(old):
    enemies = load_csv("enemies.csv")
    bosses = load_csv("bosses.csv")
    boss_ids = {r["enemy_id"] for r in bosses}

    def categorize(eid):
        if eid in old:
            return old[eid]["cat"]
        if eid in boss_ids:
            return "Boss"
        if "elite" in eid:
            return "Elite"
        if eid.endswith("_boss"):
            return "Boss"
        return "Gegner"

    def sprite_for(eid, scene_path):
        if eid in old and old[eid]["sprite"]:
            return old[eid]["sprite"]
        return render_from_scene(scene_path) or "—"

    entities = []
    seen = set()
    # Bosse zuerst (gewinnen bei Doppel-Definition enemies+bosses)
    for r in bosses:
        eid = r["enemy_id"]
        seen.add(eid)
        entities.append(_entity(r, "Boss", sprite_for(eid, r.get("scene_path", ""))))
    for r in enemies:
        eid = r["enemy_id"]
        if eid in seen:
            continue
        seen.add(eid)
        entities.append(_entity(r, categorize(eid), sprite_for(eid, r.get("scene_path", ""))))
    return entities


def _entity(r, cat, sprite):
    return {
        "id": r["enemy_id"],
        "name": r["display_name"],
        "zone": r["zone"] if r["zone"] in BIOMES else "shared",
        "behavior": r["behavior_type"],
        "hp": fmt(r["max_health"]),
        "dmg": fmt(r["damage_on_contact"]),
        "spd": fmt(r["move_speed"]),
        "rng": fmt(r["attack_range"]),
        "cd": fmt(r["attack_cooldown"]),
        "xp": fmt(r["experience_value"]),
        "sprite": sprite,
        "cat": cat,
        "_hp": float(r["max_health"] or 0),
    }


# ----------------------------------------------------------------- Asset-Counts
def asset_counts(zone):
    if zone == "shared":
        return (0, 0, 0)
    base = ASSETS / zone
    out = []
    for sub in ("tiles", "decorations", "destructibles"):
        d = base / sub
        n = sum(1 for p in d.rglob("*") if p.is_file() and p.suffix.lower() in IMG_EXT) if d.exists() else 0
        out.append(n)
    return tuple(out)


# ---------------------------------------------------------------------- Render
def render_detail_row(e):
    return (
        f'<tr><td><span class="tag tag-{e["cat"]}">{e["cat"]}</span></td>'
        f'<td>{esc(e["name"])}<br><span class="id">{esc(e["id"])}</span></td>'
        f'<td class="behavior">{esc(e["behavior"])}</td>'
        f'<td class="n">{e["hp"]}</td><td class="n">{e["dmg"]}</td>'
        f'<td class="n">{e["spd"]}</td><td class="n">{e["rng"]}</td>'
        f'<td class="n">{e["cd"]}</td><td class="n">{e["xp"]}</td>'
        f'<td class="n sprite">{esc(e["sprite"])}</td></tr>'
    )


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--old", type=Path, default=None, help="bestehende HTML (Preserve-Quelle)")
    ap.add_argument("--out", type=Path, required=True)
    args = ap.parse_args()

    old = parse_old(args.old)
    entities = build_entities(old)

    by_zone = {z: [] for z in ZONE_ORDER}
    for e in entities:
        by_zone[e["zone"]].append(e)
    for z in by_zone:
        by_zone[z].sort(key=lambda e: (CAT_RANK[e["cat"]], -e["_hp"], e["name"]))

    counts = {z: asset_counts(z) for z in ZONE_ORDER}

    # ---- Summary
    tot = [0] * 7
    summary_rows = []
    for i, z in enumerate(ZONE_ORDER):
        nr, label, color, anchor = BIOMES[z]
        ge = sum(1 for e in by_zone[z] if e["cat"] == "Gegner")
        el = sum(1 for e in by_zone[z] if e["cat"] == "Elite")
        bo = sum(1 for e in by_zone[z] if e["cat"] == "Boss")
        ti, de, ds = counts[z]
        row_total = ge + el + bo + ti + de + ds
        for j, v in enumerate((ge, el, bo, ti, de, ds)):
            tot[j] += v
        tot[6] += row_total
        nrcell = nr if z != "shared" else "—"
        summary_rows.append(
            f'<tr><td><span class="dot" style="background:{color}"></span>{nrcell}</td>'
            f'<td><a href="#b-{anchor}">{esc(label)}</a></td>'
            f'<td class="n">{ge}</td><td class="n">{el}</td><td class="n">{bo}</td>'
            f'<td class="n">{ti}</td><td class="n">{de}</td><td class="n">{ds}</td>'
            f'<td class="n tot">{row_total}</td></tr>'
        )
    summary_rows.append(
        f'<tr class="totals"><td></td><td>Σ Gesamt</td>'
        + "".join(f'<td class="n">{tot[j]}</td>' for j in range(6))
        + f'<td class="n tot">{tot[6]}</td></tr>'
    )

    # ---- Detail-Sektionen
    sections = []
    for z in ZONE_ORDER:
        nr, label, color, anchor = BIOMES[z]
        ents = by_zone[z]
        ge = sum(1 for e in ents if e["cat"] == "Gegner")
        el = sum(1 for e in ents if e["cat"] == "Elite")
        bo = sum(1 for e in ents if e["cat"] == "Boss")
        ti, de, ds = counts[z]
        head_nr = f"Biom {nr} · {esc(label)}" if z != "shared" else f"Biom — · {esc(label)}"
        rows = "".join(render_detail_row(e) for e in ents)
        sections.append(
            f'<section id="b-{anchor}" class="biome"><header style="border-color:{color}">'
            f'<h2><span class="dot" style="background:{color}"></span> {head_nr}</h2>'
            f'<div class="counts"><span class="pill">Gegner: <b>{ge}</b></span>'
            f'<span class="pill">Elites: <b>{el}</b></span>'
            f'<span class="pill">Bosse: <b>{bo}</b></span>'
            f'<span class="pill">Σ Entities: <b>{ge + el + bo}</b></span></div></header>'
            f'<table class="detail"><thead><tr><th>Kat.</th><th>Name / ID</th><th>Behavior</th>'
            f'<th>HP</th><th>DMG</th><th>SPD</th><th>RNG</th><th>CD&nbsp;(s)</th><th>XP</th>'
            f'<th>Sprite&nbsp;(px)</th></tr></thead><tbody>{rows}</tbody></table>'
            f'<div class="assets"><div class="asset-cell"><span class="big">{ti}</span> Tiles</div>'
            f'<div class="asset-cell"><span class="big">{de}</span> Decorations</div>'
            f'<div class="asset-cell"><span class="big">{ds}</span> Destructibles</div></div></section>'
        )

    css = (args.old.read_text(encoding="utf-8") if args.old and args.old.exists() else "")
    css_m = re.search(r"<style>(.*?)</style>", css, re.S)
    style = css_m.group(1) if css_m else ""

    doc = f"""<!DOCTYPE html>
<html lang="de"><head><meta charset="UTF-8">
<title>MMC – Biom-Übersicht</title>
<style>{style}</style>
</head><body>
<h1>MMC – Biom-Übersicht</h1>
<p class="subtitle">Aggregierte Daten aus <code>data/enemies.csv</code>, <code>data/bosses.csv</code>
und den Asset-Ordnern unter <code>meat-machine-cycle/assets/biomes/</code>. Sprite-Größe ist die
gerenderte Pixel-Größe (Frame × Sprite2D.scale). Stand: {date.today():%Y-%m-%d}.</p>

<p class="legend">
<b>Klassifizierung:</b>
<span class="tag tag-Gegner">Gegner</span> = Trash-Mob (Render &lt; 100 px) ·
<span class="tag tag-Elite">Elite</span> = Mid-Tier (Render ≥ 100 px, keine Boss-CSV-Zeile) ·
<span class="tag tag-Boss">Boss</span> = Eintrag in <code>data/bosses.csv</code>.
Behavior-Typen: <code>PATROL_CHASE</code>, <code>RANGED_BURST</code>, <code>TANK_SHIELD</code>,
<code>SUPPORT</code>, <code>SUICIDE</code>. Tiles/Decorations/Destructibles werden rekursiv aus
<code>assets/biomes/&lt;biom&gt;/{{tiles,decorations,destructibles}}/</code> gezählt
(<i>.png/.jpg/.webp</i>).</p>

<h2>Übersicht pro Biom</h2>
<table class="summary"><thead><tr><th>#</th><th>Biom</th><th>Gegner</th><th>Elites</th><th>Bosse</th><th>Tiles</th><th>Decorations</th><th>Destructibles</th><th>Σ</th></tr></thead><tbody>{"".join(summary_rows)}</tbody></table>

<h2>Detail pro Biom</h2>
{"".join(sections)}

</body></html>"""
    args.out.write_text(doc, encoding="utf-8")
    n = len(entities)
    print(f"OK: {n} Entities → {args.out}")
    print(f"Totals: Gegner {tot[0]} · Elites {tot[1]} · Bosse {tot[2]} · "
          f"Tiles {tot[3]} · Deco {tot[4]} · Destr {tot[5]} · Σ {tot[6]}")


if __name__ == "__main__":
    main()

"""Generiert meat-machine-cycle/docs/enemy_overview.html aus enemies.csv + bosses.csv.

Erhaltene Inhalte aus dem bestehenden HTML (per enemy_id):
  - Sprite-Pfade (<img src>)   — sonst keine Sprite-Anzeige fuer die Entity
  - Boss-Phasen/Mechanik-Texte (<ul class="phases">) — sind NICHT in der CSV

Frisch aus den CSVs: Stats, Counts, Biom-Filter, Charts, neue Entities.
Re-run nach CSV-Aenderung:  python tools/generate_enemy_overview.py
"""
from __future__ import annotations
import csv, re, html
from pathlib import Path

ROOT = Path(__file__).parent.parent
DATA = ROOT / "data"
MMC = ROOT / "meat-machine-cycle"
OUT = MMC / "docs" / "enemy_overview.html"
ASSETS = MMC / "assets" / "biomes"

BIOME = {
    "01_office":          ("01 — Office",          "#4a90d9"),
    "02_server_room":     ("02 — Server-Schlauch", "#00bcd4"),
    "03_ceo":             ("03 — CEO Penthouse",   "#f5c518"),
    "04_cafeteria":         ("04 — Kantine",         "#ff7043"),
    "05_fleshtek_lab":    ("05 — FleshTek Lab",    "#66bb6a"),
    "06_recycling":       ("06 — Recycling",       "#90a4ae"),
    "07_fleshtek_outpost":("07 — Outpost",         "#8d6e63"),
    "08_gym":             ("08 — Gym",             "#ab47bc"),
    "09_cloud":           ("09 — Cloud",           "#29b6f6"),
    "shared":             ("Shared",               "#78909c"),
}
BEHAVIOR = {
    "PATROL_CHASE": "⚔️ Melee", "RANGED_BURST": "🎯 Projektil",
    "TANK_SHIELD": "🛡️ Tank", "SUICIDE": "💥 Suizid", "SUPPORT": "💊 Support",
}

def num(v, d=0.0):
    try: return float(v)
    except (TypeError, ValueError): return d
def i(v):
    f = num(v); return int(f)

def parse_preserved(path: Path):
    """id -> sprite_src ; id -> phases_html (aus bestehendem HTML)."""
    sprites, phases = {}, {}
    if not path.exists(): return sprites, phases
    txt = path.read_text(encoding="utf-8")
    for tr in re.findall(r"<tr\b.*?</tr>", txt, re.S):
        cid = re.search(r"<code>([^<]+)</code>", tr)
        if not cid: continue
        eid = cid.group(1).strip()
        src = re.search(r'sprite-cell"><img src="([^"]+)"', tr)
        if src: sprites[eid] = src.group(1)
        ul = re.search(r"(<ul class=\"phases\">.*?</ul>)", tr, re.S)
        if ul: phases[eid] = ul.group(1)
    return sprites, phases

def load_sprite_overrides():
    """Explizite id -> Sprite-Pfad Zuordnungen (data/enemy_sprites.csv). Hoechste Prioritaet.

    Noetig wenn der Sprite nicht id-konform benannt ist oder im 'falschen' Zonenordner
    liegt (z.B. Kantine-Assets unter 04_cafeteria, CSV-Zone 04_cafeteria).
    """
    f = DATA / "enemy_sprites.csv"
    out = {}
    if not f.exists():
        return out
    with open(f, encoding="utf-8") as fh:
        for row in csv.DictReader(fh):
            sp = (row.get("sprite_path") or "").strip()
            eid = (row.get("enemy_id") or "").strip()
            if eid and sp:
                out[eid] = "../" + sp.lstrip("/")
    return out

def build_asset_index():
    """zone -> list[Path] aller Enemy-Sprite-PNGs (kein .import / kein decorations/tiles)."""
    idx = {}
    if not ASSETS.exists():
        return idx
    for p in ASSETS.rglob("*.png"):
        rel = p.relative_to(ASSETS)
        if "enemies" not in rel.parts:
            continue
        idx.setdefault(rel.parts[0], []).append(p)
    return idx

def resolve_sprite(eid, zone, asset_idx):
    """Findet die best passende Sprite-PNG fuer eid im Zone-Assetbaum. None wenn nichts passt."""
    cands = asset_idx.get(zone, [])
    base = eid[:-5] if eid.endswith("_boss") else eid
    def score(p):
        stem, parent = p.stem.lower(), p.parent.name.lower()
        if stem == eid.lower(): return 5
        if parent == eid.lower(): return 4
        if parent == base.lower() or stem == base.lower(): return 3
        if stem.startswith(base.lower()) or parent.startswith(base.lower()): return 2
        return 0
    best = max(cands, key=score, default=None)
    if best is None or score(best) == 0:
        return None
    return "../" + str(best.relative_to(MMC)).replace("\\", "/")

def biome_badge(zone):
    label, col = BIOME.get(zone, (zone, "#78909c"))
    return f'<span class="biome-badge" style="background:{col}22;border:1px solid {col};color:{col}">{label}</span>'

def sprite_cell(eid, name, sprites):
    src = sprites.get(eid)
    if not src:
        return '<td class="sprite-cell"></td>'
    return (f'<td class="sprite-cell"><img src="{src}" alt="{html.escape(name)}" '
            f'class="enemy-sprite" loading="lazy" onerror="this.style.display=\'none\'"></td>')

def load(name):
    with open(DATA / name, encoding="utf-8") as f:
        return list(csv.DictReader(f))

def main():
    enemies = load("enemies.csv")
    bosses = load("bosses.csv")
    sprites, phases = parse_preserved(OUT)

    # Explizite Overrides gewinnen ueber alles (data/enemy_sprites.csv)
    overrides = load_sprite_overrides()
    sprites.update(overrides)

    # Fallback: noch fehlende Sprites aus dem Asset-Baum aufloesen (id -> PNG)
    asset_idx = build_asset_index()
    scanned = 0
    for r in enemies + bosses:
        if r["enemy_id"] not in sprites:
            src = resolve_sprite(r["enemy_id"], r["zone"], asset_idx)
            if src:
                sprites[r["enemy_id"]] = src
                scanned += 1

    # CSS-Block aus bestehendem File wiederverwenden (Look identisch halten)
    old = OUT.read_text(encoding="utf-8") if OUT.exists() else ""
    m = re.search(r"<style>.*?</style>", old, re.S)
    style = m.group(0) if m else "<style></style>"

    zones_present = [z for z in BIOME if any(r["zone"] == z for r in enemies + bosses)]

    def enemy_row(r):
        z = r["zone"]
        return (
            f'    <tr data-biome="{z}">\n'
            f'      {sprite_cell(r["enemy_id"], r["display_name"], sprites)}\n'
            f'      <td><strong>{html.escape(r["display_name"])}</strong><br><code>{r["enemy_id"]}</code></td>\n'
            f'      <td>{biome_badge(z)}</td>\n'
            f'      <td class="num">{i(r["max_health"])}</td>\n'
            f'      <td class="num">{num(r["damage_on_contact"]):g}</td>\n'
            f'      <td class="num">{i(r["move_speed"])}</td>\n'
            f'      <td class="num">{i(r["attack_range"])}</td>\n'
            f'      <td class="num">{num(r["attack_cooldown"]):g}s</td>\n'
            f'      <td class="num">{i(r["experience_value"])}</td>\n'
            f'      <td><span class="behavior-tag">{BEHAVIOR.get(r["behavior_type"],r["behavior_type"])}</span></td>\n'
            f'    </tr>'
        )

    def boss_row(r):
        z = r["zone"]
        ph = phases.get(r["enemy_id"])
        if not ph:
            desc = (r.get("description") or "").strip()
            if desc:
                ph = f'<ul class="phases"><li>{html.escape(desc)}</li></ul>'
            else:
                pc = i(r.get("phase_count") or 1)
                ph = f'<span style="color:var(--text-dim)">{pc} Phase(n) · enrage @{num(r.get("enrage_hp_threshold"),0.3):g}</span>'
        return (
            f'    <tr data-biome="{z}">\n'
            f'      {sprite_cell(r["enemy_id"], r["display_name"], sprites)}\n'
            f'      <td><strong>{html.escape(r["display_name"])}</strong><br><code>{r["enemy_id"]}</code></td>\n'
            f'      <td>{biome_badge(z)}</td>\n'
            f'      <td class="num hp-boss">{i(r["max_health"])}</td>\n'
            f'      <td class="num">{num(r["damage_on_contact"]):g}</td>\n'
            f'      <td class="num">{i(r["move_speed"])}</td>\n'
            f'      <td class="num">{i(r["attack_range"])}</td>\n'
            f'      <td class="num">{num(r["attack_cooldown"]):g}s</td>\n'
            f'      <td><span class="behavior-tag">{BEHAVIOR.get(r["behavior_type"],r["behavior_type"])}</span></td>\n'
            f'      <td>{ph}</td>\n'
            f'    </tr>'
        )

    enemy_rows = "\n".join(enemy_row(r) for r in sorted(enemies, key=lambda r:(r["zone"], r["display_name"])))
    boss_rows = "\n".join(boss_row(r) for r in sorted(bosses, key=lambda r:(r["zone"], r["display_name"])))

    def filter_btns(table):
        b = [f'<button class="filter-btn all active" data-biome="all" onclick="filterTable(\'{table}\',\'all\')">Alle</button>']
        for z in zones_present:
            label, col = BIOME[z]
            b.append(f'<button class="filter-btn" data-biome="{z}" style="border-color:{col};color:{col}" '
                     f'onclick="filterTable(\'{table}\',\'{z}\')">{label}</button>')
        return "".join(b)

    # Charts-Daten
    biome_labels = [BIOME[z][0] for z in zones_present]
    biome_cols = [BIOME[z][1] for z in zones_present]
    enemy_per_biome = [sum(1 for r in enemies if r["zone"] == z) for z in zones_present]
    beh_order = ["SUPPORT","RANGED_BURST","PATROL_CHASE","TANK_SHIELD","SUICIDE"]
    beh_labels = ["Support","Ranged Burst","Melee Chase","Tank/Shield","Suicide"]
    beh_data = [sum(1 for r in enemies if r["behavior_type"] == b) for b in beh_order]
    buckets = [(1,50),(51,100),(101,200),(201,500),(501,1000),(1001,2000),(2001,10**9)]
    bucket_labels = ["1–50","51–100","101–200","201–500","501–1000","1001–2000","2000+"]
    hp_dist = [sum(1 for r in enemies if lo <= num(r["max_health"]) <= hi) for lo,hi in buckets]
    bsorted = sorted(bosses, key=lambda r:-num(r["max_health"]))
    boss_labels = [r["display_name"] for r in bsorted]
    boss_hp = [num(r["max_health"]) for r in bsorted]

    avg_e = round(sum(num(r["max_health"]) for r in enemies)/max(1,len(enemies)))
    avg_b = round(sum(num(r["max_health"]) for r in bosses)/max(1,len(bosses)))
    max_b = int(max((num(r["max_health"]) for r in bosses), default=0))

    import json
    HTML = f"""<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0">
<title>MMC — Gegner & Bosse Übersicht</title>
<script src="https://cdn.jsdelivr.net/npm/chart.js@4.4.0/dist/chart.umd.min.js"></script>
{style}
</head>
<body>

<header>
  <h1>MEAT MACHINE CYCLE — <span>Gegner & Bosse</span></h1>
  <p>Generiert aus data/enemies.csv + data/bosses.csv · {len(enemies)} Gegner · {len(bosses)} Bosse · <code>python tools/generate_enemy_overview.py</code></p>
</header>

<div class="stats-bar">
  <div class="stat-chip"><span class="val">{len(enemies)}</span><span class="lbl">Normale Gegner</span></div>
  <div class="stat-chip"><span class="val">{len(bosses)}</span><span class="lbl">Bosse</span></div>
  <div class="stat-chip"><span class="val">{len(enemies)+len(bosses)}</span><span class="lbl">Gesamt</span></div>
  <div class="stat-chip"><span class="val">{len(zones_present)}</span><span class="lbl">Biome</span></div>
  <div class="stat-chip"><span class="val">{avg_e}</span><span class="lbl">Ø HP Gegner</span></div>
  <div class="stat-chip"><span class="val">{avg_b}</span><span class="lbl">Ø HP Bosse</span></div>
  <div class="stat-chip"><span class="val">{max_b}</span><span class="lbl">Max HP (Boss)</span></div>
</div>

<div class="charts-section">
  <div class="chart-card"><h3>Gegner pro Biom</h3><canvas id="chart-biome"></canvas></div>
  <div class="chart-card"><h3>Normal-Gegner: Verhalten</h3><canvas id="chart-behavior"></canvas></div>
  <div class="chart-card"><h3>HP-Verteilung (Normale Gegner)</h3><canvas id="chart-hp-dist"></canvas></div>
  <div class="chart-card wide"><h3>Boss HP Vergleich</h3><canvas id="chart-boss-hp"></canvas></div>
</div>

<div class="section" id="section-enemies">
  <h2>⚔️ Normale Gegner <span class="count">{len(enemies)}</span></h2>
  <div class="filters" id="filters-enemies"><label>Biom:</label>{filter_btns('enemies')}</div>
  <div class="table-wrap">
    <table id="table-enemies">
      <thead><tr>
        <th>Sprite</th><th>Name / ID</th><th>Biom</th>
        <th class="num">HP</th><th class="num">DMG</th><th class="num">Speed</th>
        <th class="num">Range</th><th class="num">CD</th><th class="num">XP</th><th>Angriff</th>
      </tr></thead>
      <tbody>
{enemy_rows}
      </tbody>
    </table>
  </div>
</div>

<div class="section" id="section-bosses">
  <h2>💀 Bosse <span class="count">{len(bosses)}</span></h2>
  <div class="filters" id="filters-bosses"><label>Biom:</label>{filter_btns('bosses')}</div>
  <div class="table-wrap">
    <table id="table-bosses">
      <thead><tr>
        <th>Sprite</th><th>Name / ID</th><th>Biom</th>
        <th class="num">HP</th><th class="num">DMG</th><th class="num">Speed</th>
        <th class="num">Range</th><th class="num">CD</th><th>Angriff</th><th>Phasen / Mechaniken</th>
      </tr></thead>
      <tbody>
{boss_rows}
      </tbody>
    </table>
  </div>
</div>

<script>
Chart.defaults.borderColor = '#2a3044';
Chart.defaults.font.family = "'Segoe UI', system-ui, sans-serif";
new Chart(document.getElementById('chart-biome'),{{type:'bar',data:{{labels:{json.dumps(biome_labels,ensure_ascii=False)},datasets:[{{label:'Gegner',data:{json.dumps(enemy_per_biome)},backgroundColor:{json.dumps([c+'99' for c in biome_cols])},borderColor:{json.dumps(biome_cols)},borderWidth:1,borderRadius:4}}]}},options:{{responsive:true,maintainAspectRatio:true,plugins:{{legend:{{display:false}}}},scales:{{x:{{ticks:{{font:{{size:10}},maxRotation:45}}}},y:{{beginAtZero:true}}}}}}}});
new Chart(document.getElementById('chart-behavior'),{{type:'doughnut',data:{{labels:{json.dumps(beh_labels,ensure_ascii=False)},datasets:[{{data:{json.dumps(beh_data)},backgroundColor:['#4a90d9cc','#ff7043cc','#90a4aecc','#f5c518cc','#66bb6acc'],borderColor:['#4a90d9','#ff7043','#90a4ae','#f5c518','#66bb6a'],borderWidth:1}}]}},options:{{responsive:true,maintainAspectRatio:true,plugins:{{legend:{{position:'right',labels:{{font:{{size:11}}}}}}}}}}}});
new Chart(document.getElementById('chart-hp-dist'),{{type:'bar',data:{{labels:{json.dumps(bucket_labels,ensure_ascii=False)},datasets:[{{label:'Gegner',data:{json.dumps(hp_dist)},backgroundColor:'#4a90d999',borderColor:'#4a90d9',borderWidth:1,borderRadius:4}}]}},options:{{responsive:true,maintainAspectRatio:true,plugins:{{legend:{{display:false}}}},scales:{{x:{{title:{{display:true,text:'HP Bereich'}}}},y:{{beginAtZero:true,title:{{display:true,text:'Anzahl'}}}}}}}}}});
new Chart(document.getElementById('chart-boss-hp'),{{type:'bar',data:{{labels:{json.dumps(boss_labels,ensure_ascii=False)},datasets:[{{label:'Max HP',data:{json.dumps(boss_hp)},backgroundColor:'#e5393599',borderColor:'#e53935',borderWidth:1,borderRadius:4}}]}},options:{{responsive:true,maintainAspectRatio:true,plugins:{{legend:{{display:false}}}},scales:{{x:{{ticks:{{font:{{size:10}},maxRotation:55}}}},y:{{beginAtZero:true}}}}}}}});
function filterTable(tableId,biome){{
  const table=document.getElementById('table-'+tableId);
  table.querySelectorAll('tbody tr').forEach(row=>{{
    row.classList.toggle('hidden', !(biome==='all'||row.dataset.biome===biome));
  }});
  document.getElementById('filters-'+tableId).querySelectorAll('.filter-btn').forEach(btn=>{{
    btn.classList.toggle('active', btn.dataset.biome===biome);
  }});
}}
</script>
</body>
</html>
"""
    OUT.write_text(HTML, encoding="utf-8")
    e_spr = sum(1 for r in enemies if r['enemy_id'] in sprites)
    b_spr = sum(1 for r in bosses if r['enemy_id'] in sprites)
    print(f"enemy_overview.html: {len(enemies)} Gegner ({e_spr} m. Sprite), {len(bosses)} Bosse ({b_spr} m. Sprite), "
          f"{len(overrides)} Overrides, {scanned} per Asset-Scan, "
          f"{sum(1 for r in bosses if r['enemy_id'] in phases)}/{len(bosses)} Boss-Phasentexte erhalten")

if __name__ == "__main__":
    main()

"""Generiert docs/entities.html aus den drei CSV-Dateien."""
import csv
import html as _html
import math
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
OUTPUT = ROOT / "docs" / "entities.html"

CSV_PATHS = {
    "Characters": DATA_DIR / "characters.csv",
    "Enemies": DATA_DIR / "enemies.csv",
    "Bosses": DATA_DIR / "bosses.csv",
}

ENEMY_COLS = [
    ("display_name", "Name"), ("behavior_type", "Typ"),
    ("max_health", "HP"), ("damage_on_contact", "DMG"),
    ("move_speed", "Speed"), ("attack_range", "Range"),
    ("attack_cooldown", "CD"), ("experience_value", "XP"),
    ("loot_weight", "Loot"),
]
BOSS_COLS = [
    ("display_name", "Name"), ("behavior_type", "Typ"),
    ("max_health", "HP"), ("damage_on_contact", "DMG"),
    ("move_speed", "Speed"), ("attack_range", "Range"),
    ("attack_cooldown", "CD"),
    ("boss_phase", "Phase"), ("phase_count", "Phasen"),
    ("enrage_hp_threshold", "Enrage@"),
    ("enrage_speed_mult", "Rage Spd"), ("enrage_damage_mult", "Rage DMG"),
]
CHAR_COLS = [
    ("character_name", "Name"), ("max_health", "HP"),
    ("movement_speed", "Speed"), ("base_damage", "DMG"),
    ("crit_chance", "Crit%"), ("crit_multiplier", "Crit×"),
    ("dodge_chance", "Dodge%"), ("armor", "Armor"),
    ("passive_ability_id", "Passive"), ("starting_weapon_id", "Waffe"),
]

CHART_STATS = [
    ("max_health", "HP", "#4a9eff"),
    ("damage_on_contact", "DMG", "#ff6b6b"),
    ("move_speed", "Speed", "#4dbb7a"),
]

BEHAVIOR_COLORS = {
    "PATROL_CHASE": "#7acfcf",
    "RANGED_BURST": "#ffaa44",
    "TANK_SHIELD": "#9988ff",
    "SUICIDE": "#ff6666",
    "SUPPORT": "#66cc88",
}

NUMERIC_COLS = {
    "max_health", "damage_on_contact", "move_speed", "attack_range",
    "attack_cooldown", "experience_value", "loot_weight",
    "movement_speed", "base_damage", "crit_chance", "crit_multiplier",
    "dodge_chance", "armor", "enrage_hp_threshold",
    "enrage_speed_mult", "enrage_damage_mult",
}

# ── JS ─────────────────────────────────────────────────────────────────────────

SORT_JS = """
function sortTbody(tbodyId, col) {
    const tbody = document.getElementById(tbodyId);
    if (!tbody) return;
    const rows = Array.from(tbody.rows);
    const asc = tbody.dataset.sortCol == col && tbody.dataset.sortDir != 'asc';
    rows.sort((a, b) => {
        const av = a.cells[col]?.textContent.trim() ?? '';
        const bv = b.cells[col]?.textContent.trim() ?? '';
        const an = parseFloat(av), bn = parseFloat(bv);
        if (!isNaN(an) && !isNaN(bn)) return asc ? an - bn : bn - an;
        return asc ? av.localeCompare(bv) : bv.localeCompare(av);
    });
    rows.forEach(r => tbody.appendChild(r));
    tbody.dataset.sortCol = col;
    tbody.dataset.sortDir = asc ? 'asc' : 'desc';
}

function filterTable(tabId, query) {
    const q = query.toLowerCase();
    document.querySelectorAll('#' + tabId + ' tbody tr').forEach(row => {
        row.style.display = row.textContent.toLowerCase().includes(q) ? '' : 'none';
    });
    document.querySelectorAll('#' + tabId + ' .biome-section').forEach(section => {
        const visible = Array.from(section.querySelectorAll('tbody tr'))
            .some(r => r.style.display !== 'none');
        section.style.display = visible ? '' : 'none';
    });
}

function showTab(name) {
    document.querySelectorAll('.tab-content').forEach(t => t.style.display = 'none');
    document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
    document.getElementById(name).style.display = 'block';
    document.querySelector('[data-tab="' + name + '"]').classList.add('active');
}
"""

# ── CSS ────────────────────────────────────────────────────────────────────────

CSS = """
*, *::before, *::after { box-sizing: border-box; }
body { font-family: 'Courier New', monospace; font-size: 12px; background: #0f0f0f; color: #ccc; margin: 0; padding: 16px; }
h1 { color: #f0a020; margin: 0 0 14px; font-size: 16px; letter-spacing: 1px; }
h2.biome-header {
    color: #f0a020; font-size: 12px; font-weight: bold;
    margin: 28px 0 6px; padding: 5px 10px;
    background: #181818; border-left: 3px solid #f0a020;
    display: flex; align-items: center; gap: 8px;
}
.biome-count { color: #666; font-weight: normal; }
.tabs { display: flex; gap: 6px; margin-bottom: 16px; flex-wrap: wrap; }
.tab-btn {
    padding: 5px 16px; background: #181818; border: 1px solid #333;
    color: #888; cursor: pointer; font-family: inherit; font-size: 12px;
    transition: background 0.1s;
}
.tab-btn:hover { background: #222; color: #ccc; }
.tab-btn.active { background: #f0a020; color: #000; border-color: #f0a020; font-weight: bold; }
.tab-content { display: none; }
.filter-row { margin-bottom: 14px; display: flex; align-items: center; gap: 12px; }
.filter-row input {
    background: #181818; border: 1px solid #333; color: #eee;
    padding: 5px 10px; width: 260px; font-family: inherit; font-size: 12px;
    outline: none;
}
.filter-row input:focus { border-color: #555; }
.filter-info { color: #555; font-size: 11px; }
.biome-chart { overflow-x: auto; padding-bottom: 4px; margin-bottom: 8px; }
.table-scroll { overflow-x: auto; }
table.entity-table { border-collapse: collapse; min-width: max-content; }
table.entity-table th {
    background: #141414; color: #666; padding: 5px 10px;
    text-align: left; cursor: pointer; white-space: nowrap;
    border-bottom: 1px solid #2a2a2a; font-size: 10px;
    font-weight: normal; letter-spacing: 0.8px; text-transform: uppercase;
    user-select: none;
}
table.entity-table th:hover { background: #1e1e1e; color: #aaa; }
table.entity-table td {
    padding: 5px 10px; border-bottom: 1px solid #181818;
    white-space: nowrap; vertical-align: middle;
}
table.entity-table tr:hover td { background: #161616; }
td.entity-name { color: #5aafff; font-weight: bold; }
td.stat-high { color: #4dbb7a; }
td.stat-low { color: #e05050; }
.behavior-tag { font-size: 10px; padding: 1px 6px; border-radius: 2px; background: rgba(255,255,255,0.04); }
.avatar {
    width: 36px; height: 36px; border-radius: 3px;
    display: inline-flex; align-items: center; justify-content: center;
    font-weight: bold; font-size: 14px; flex-shrink: 0;
}
img.portrait {
    display: block; border-radius: 3px; object-fit: contain;
    width: 36px; height: 36px;
}
td.img-cell { padding: 3px 6px; width: 44px; }
"""

# ── Helpers ────────────────────────────────────────────────────────────────────

def read_csv(path: Path) -> tuple[list[str], list[dict]]:
    if not path.exists():
        return [], []
    with open(path, encoding="utf-8") as f:
        reader = csv.DictReader(f)
        rows = list(reader)
        columns = list(reader.fieldnames or (rows[0].keys() if rows else []))
        return columns, rows


def res_to_html(res_path: str) -> str:
    if not res_path or not res_path.startswith("res://"):
        return ""
    return "../meat-machine-cycle/" + res_path[len("res://"):]


def avatar_html(row: dict) -> str:
    name = row.get("display_name", row.get("character_name", "?"))
    hue = sum(ord(c) for c in name) % 360
    letter = _html.escape(name[0].upper()) if name else "?"
    return (f'<div class="avatar" '
            f'style="background:hsl({hue},30%,15%);color:hsl({hue},55%,60%)">'
            f'{letter}</div>')


def portrait_html(row: dict) -> str:
    path = res_to_html(row.get("portrait_path", ""))
    name = row.get("character_name", "?")
    if path:
        return (f'<img class="portrait" src="{path}" '
                f"onerror=\"this.style.display='none'\">")
    return avatar_html(name)


def stat_summary(rows: list[dict], col: str) -> tuple[float, float]:
    vals = []
    for r in rows:
        try:
            v = float(r.get(col, 0) or 0)
            if v > 0:
                vals.append(v)
        except (ValueError, TypeError):
            pass
    if len(vals) < 2:
        return 0.0, 0.0
    mean = sum(vals) / len(vals)
    std = math.sqrt(sum((v - mean) ** 2 for v in vals) / len(vals))
    return mean, std


def fmt_val(val: str, col: str) -> str:
    if val is None or val == "":
        return ""
    try:
        f = float(val)
        if col in ("crit_chance", "dodge_chance", "enrage_hp_threshold"):
            return f"{f * 100:.0f}%"
        if col in ("crit_multiplier", "enrage_speed_mult", "enrage_damage_mult"):
            return f"{f:.2f}×"
        if f == int(f):
            return str(int(f))
        return f"{f:.1f}"
    except (ValueError, TypeError):
        return _html.escape(str(val))


# ── SVG Chart ──────────────────────────────────────────────────────────────────

def make_svg_chart(rows: list[dict]) -> str:
    BAR_W, GAP, GRP = 9, 2, 16
    CH, LH = 90, 52
    ML, MT, LEG = 30, 20, 16

    n = len(rows)
    ns = len(CHART_STATS)
    gw = ns * BAR_W + (ns - 1) * GAP
    tw = ML + n * (gw + GRP) - GRP + 12
    th = LEG + MT + CH + LH

    vals: dict[str, list[float]] = {}
    for col, _, _ in CHART_STATS:
        v = []
        for r in rows:
            try:
                v.append(float(r.get(col, 0) or 0))
            except (ValueError, TypeError):
                v.append(0.0)
        vals[col] = v

    vmax = {col: max(vals[col]) or 1.0 for col, _, _ in CHART_STATS}

    p: list[str] = [
        f'<svg width="{tw}" height="{th}" xmlns="http://www.w3.org/2000/svg">'
    ]

    # Legend
    for i, (col, label, color) in enumerate(CHART_STATS):
        lx = ML + i * 68
        p.append(f'<rect x="{lx}" y="3" width="9" height="9" fill="{color}"/>'
                 f'<text x="{lx+12}" y="11" font-size="9" fill="#aaa" '
                 f'font-family="monospace">{label}</text>')

    cy0 = LEG + MT
    # Grid lines
    for pct in (0, 25, 50, 75, 100):
        y = cy0 + CH - pct / 100 * CH
        lw = "1" if pct > 0 else "1"
        stroke = "#1e1e1e" if pct > 0 else "#333"
        p.append(f'<line x1="{ML}" y1="{y:.1f}" x2="{tw-4}" y2="{y:.1f}" '
                 f'stroke="{stroke}" stroke-width="{lw}"/>')
        if pct in (50, 100):
            p.append(f'<text x="{ML-3}" y="{y+3:.1f}" text-anchor="end" '
                     f'font-size="8" fill="#444" font-family="monospace">{pct}%</text>')

    # Bars + labels
    for ei, row in enumerate(rows):
        xb = ML + ei * (gw + GRP)
        name = row.get("display_name", row.get("enemy_id", "?"))

        for si, (col, label, color) in enumerate(CHART_STATS):
            v = vals[col][ei]
            pct = v / vmax[col]
            bh = max(2.0, pct * CH)
            x = xb + si * (BAR_W + GAP)
            y = cy0 + CH - bh
            p.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{BAR_W}" '
                     f'height="{bh:.1f}" fill="{color}" opacity="0.82">'
                     f'<title>{_html.escape(name)}: {label} = {v:.1f}</title>'
                     f'</rect>')

        lx = xb + gw / 2
        ly = cy0 + CH + 5
        short = (name[:9] + "…") if len(name) > 9 else name
        p.append(f'<text x="{lx:.1f}" y="{ly:.1f}" '
                 f'transform="rotate(40,{lx:.1f},{ly:.1f})" '
                 f'font-size="8" fill="#888" font-family="monospace">'
                 f'{_html.escape(short)}</text>')

    p.append('</svg>')
    return "".join(p)


# ── Table builders ─────────────────────────────────────────────────────────────

def build_entity_rows(rows: list[dict], cols: list[tuple[str, str]],
                      tbody_id: str, sprite_fn) -> str:
    """Build thead+tbody HTML for a list of entity rows."""
    # Outlier stats per numeric column
    col_stats: dict[str, tuple[float, float]] = {}
    for col, _ in cols:
        if col in NUMERIC_COLS:
            mean, std = stat_summary(rows, col)
            if std > 0.5:
                col_stats[col] = (mean, std)

    # Header
    ths = '<th style="width:44px;padding:3px 6px"></th>'
    for i, (col, label) in enumerate(cols):
        ths += f'<th onclick="sortTbody(\'{tbody_id}\', {i + 1})">{label}</th>'

    # Rows
    body = ""
    for row in rows:
        sprite = sprite_fn(row)
        tds = f'<td class="img-cell">{sprite}</td>'

        for col, label in cols:
            raw = row.get(col, "")

            if col in ("display_name", "character_name"):
                tds += f'<td class="entity-name">{_html.escape(raw)}</td>'
                continue

            if col == "behavior_type":
                color = BEHAVIOR_COLORS.get(raw, "#888")
                tds += (f'<td><span class="behavior-tag" style="color:{color}">'
                        f'{_html.escape(raw)}</span></td>')
                continue

            # Outlier coloring
            css = ""
            if col in col_stats:
                try:
                    fv = float(raw or 0)
                    mean, std = col_stats[col]
                    if fv > mean + 1.3 * std:
                        css = ' class="stat-high"'
                    elif 0 < fv < mean - 1.3 * std:
                        css = ' class="stat-low"'
                except (ValueError, TypeError):
                    pass

            tds += f'<td{css}>{fmt_val(raw, col)}</td>'

        body += f'<tr>{tds}</tr>\n'

    return (f'<table class="entity-table">'
            f'<thead><tr>{ths}</tr></thead>'
            f'<tbody id="{tbody_id}">{body}</tbody>'
            f'</table>')


def build_biome_section(tab_id: str, zone: str, rows: list[dict],
                        cols: list[tuple[str, str]]) -> str:
    tbody_id = f"{tab_id}_{zone.replace('/', '_').replace('-', '_')}"

    chart = f'<div class="biome-chart">{make_svg_chart(rows)}</div>' if rows else ""

    table = build_entity_rows(rows, cols, tbody_id, avatar_html)

    return (f'<div class="biome-section">'
            f'<h2 class="biome-header">{_html.escape(zone)} '
            f'<span class="biome-count">({len(rows)})</span></h2>'
            f'{chart}'
            f'<div class="table-scroll">{table}</div>'
            f'</div>\n')


def build_characters_content(rows: list[dict]) -> str:
    tbody_id = "characters_body"
    table = build_entity_rows(rows, CHAR_COLS, tbody_id, portrait_html)
    return (f'<div class="filter-row">'
            f'<input type="text" placeholder="Filter…" '
            f'oninput="filterTable(\'characters\', this.value)">'
            f'<span class="filter-info">{len(rows)} Charaktere</span>'
            f'</div>'
            f'<div class="table-scroll">{table}</div>')


def build_biome_content(tab_id: str, rows: list[dict],
                        cols: list[tuple[str, str]]) -> str:
    zones: dict[str, list[dict]] = defaultdict(list)
    for row in rows:
        zones[row.get("zone", "unknown")].append(row)

    sections = "".join(
        build_biome_section(tab_id, zone, zones[zone], cols)
        for zone in sorted(zones)
    )
    info = f"{len(rows)} Einträge in {len(zones)} Zonen"
    return (f'<div class="filter-row">'
            f'<input type="text" placeholder="Filter…" '
            f'oninput="filterTable(\'{tab_id}\', this.value)">'
            f'<span class="filter-info">{info}</span>'
            f'</div>'
            f'{sections}')


# ── Main ───────────────────────────────────────────────────────────────────────

def generate_html() -> str:
    _, char_rows = read_csv(CSV_PATHS["Characters"])
    _, enemy_rows = read_csv(CSV_PATHS["Enemies"])
    _, boss_rows = read_csv(CSV_PATHS["Bosses"])

    tabs = (
        f'<button class="tab-btn active" data-tab="characters" '
        f'onclick="showTab(\'characters\')">Characters ({len(char_rows)})</button>\n'
        f'<button class="tab-btn" data-tab="enemies" '
        f'onclick="showTab(\'enemies\')">Enemies ({len(enemy_rows)})</button>\n'
        f'<button class="tab-btn" data-tab="bosses" '
        f'onclick="showTab(\'bosses\')">Bosses ({len(boss_rows)})</button>\n'
    )

    char_html = build_characters_content(char_rows)
    enemy_html = build_biome_content("enemies", enemy_rows, ENEMY_COLS)
    boss_html = build_biome_content("bosses", boss_rows, BOSS_COLS)

    return f"""<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>MMC Entity Data</title>
<style>{CSS}</style>
</head>
<body>
<h1>MMC — Entity Data</h1>
<div class="tabs">
{tabs}
</div>
<div class="tab-content" id="characters" style="display:block">{char_html}</div>
<div class="tab-content" id="enemies">{enemy_html}</div>
<div class="tab-content" id="bosses">{boss_html}</div>
<script>{SORT_JS}</script>
</body>
</html>"""


if __name__ == "__main__":
    OUTPUT.parent.mkdir(exist_ok=True)
    html = generate_html()
    OUTPUT.write_text(html, encoding="utf-8")
    print(f"HTML geschrieben: {OUTPUT}")

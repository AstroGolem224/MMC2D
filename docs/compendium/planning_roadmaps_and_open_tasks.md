## Planning, Roadmaps & Open Tasks

### Assets-Folder Restructure — Implementation Plan

<details><summary>Sources</summary>

- `docs/superpowers/plans/2026-04-20-assets-folder-restructure.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Migrate `meat-machine-cycle/assets/` to the biome-zentric structure defined in `docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md`, including the filename-normalization convention from §3.1 of that spec.

**Architecture:** Alle Moves und Renames laufen über das **Godot FileSystem Dock** (Drag→Move, F2→Rename). Godot pflegt `.uid`, `.import` und alle `res://`-Referenzen in `.tscn`/`.tres`/`.gd` automatisch nach. Niemals via Terminal-`mv` oder `sed` auf `res://`-Referenzen.

**Tech Stack:** Godot 4.x Editor (manuelle Move/Rename-Operationen), `godot --headless --check-only` (Verifikation), Python 3 (Rename-Preview-Tool), `git` (granulare Commits pro Block).

**Input-Scope:** 826 Asset-Dateien (exkl. `.import`) in 12 Top-Level-Ordnern plus 7 lose Root-PNGs.

**Execution-Modell:** Weil Godot-Editor-Operationen keine CLI haben, ist der Flow pro Task:
1. Agent/Designer öffnet Godot-Editor (einmal pro Session).
2. Agent erstellt Ziel-Ordner via Terminal (leere Ordner lassen Godot kalt).
3. Designer führt Rename+Move via Godot-FileSystem-Dock aus — Agent gibt exakte Dateilisten.
4. Agent verifiziert (`godot --headless --check-only`, Scene-Smoke-Test).
5. Agent committet.

**WICHTIG:** Jede Task ist so geschnitten, dass sie isoliert committet werden kann. Bei Problemen: `git revert <commit>` — nicht `--hard reset`, weil andere Arbeit parallel laufen kann.

---

#### Shared Reference: Naming-Konvention (aus Spec §3.1)

Vor jedem Move: Dateiname normalisieren.

1. Alles klein
2. Umlaute: `ä→ae`, `ö→oe`, `ü→ue`, `Ä→ae`, `Ö→oe`, `Ü→ue`, `ß→ss`
3. Leerzeichen → `_`
4. Bindestriche → `_`
5. Mehrfach-`_` zu einem `_` kollabieren
6. Nur `[a-z0-9_.]` erlaubt; alles andere → `_`, dann Regel 5 erneut
7. Punkt nur als Extension-Trenner
8. Klammern-Duplikate `(1)`, `(2)` → File geht nach `old_archived/` (statt umbenennen)

#### Shared Reference: Biome-Ordner-Template

Jeder neu angelegte `biomes/<NN_slug>/` bekommt die folgende leere Subordner-Struktur:

```
biomes/<NN_slug>/
├── enemies/
│   ├── trash/
│   └── bosses/
├── tiles/
├── backgrounds/
├── decorations/
├── destructibles/
└── props/portraits/
```

Unterordner pro Enemy/Boss (`enemies/trash/<name>/`, `enemies/bosses/<name>/`) werden erst angelegt, wenn die ersten Files dieses Enemies/Bosses dort einziehen.

#### Shared Reference: Verifikations-Block

Nach jedem Move-Block ausführen:

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | tee /tmp/mmc_check_${TASK}.log
```

**Expected:** Kein Output mit `ERROR:` oder `SCRIPT ERROR:`. Warnings sind ok.
**If fail:** Log öffnen, fehlende `res://`-Pfade identifizieren, in Godot-Editor nachziehen (File-Dialog zeigt rotes Kreuz an betroffenen Scene-Nodes), Scene speichern.

Plus Smoke-Test einer Arena-Szene pro modifiziertem Biom:

```bash
godot --headless --path meat-machine-cycle --scene scenes/arenas/main_<biome>.tscn --quit-after 3 2>&1 | grep -iE "error|failed|missing"
```

**Expected:** Keine Treffer.

---

#### Task 1: Baseline-Snapshot + Worktree-Entscheidung

**Files:**
- Create: `docs/superpowers/plans/artifacts/assets-baseline-2026-04-20.txt`

- [ ] **Step 1: Sicherstellen, dass `git status` in `meat-machine-cycle/assets/` sauber ist**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git status meat-machine-cycle/assets/
```

Expected: `nothing to commit, working tree clean` oder keine Zeilen für `assets/`.
If dirty: Entweder committen oder stashen, bevor die Migration startet.

- [ ] **Step 2: Baseline-Inventar erstellen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
mkdir -p ../docs/superpowers/plans/artifacts
{
  echo "=== Baseline 2026-04-20 ==="
  echo "Total files (excl .import):"
  find assets -type f -not -name '*.import' | wc -l
  echo ""
  echo "=== Files per top-level folder ==="
  for d in assets/*/; do
    name=$(basename "$d")
    count=$(find "$d" -type f -not -name '*.import' | wc -l)
    printf "%-20s %5d\n" "$name" "$count"
  done
  echo ""
  echo "=== Root loose files ==="
  find assets -maxdepth 1 -type f -not -name '*.import'
  echo ""
  echo "=== Full file list ==="
  find assets -type f -not -name '*.import' | sort
} > ../docs/superpowers/plans/artifacts/assets-baseline-2026-04-20.txt
wc -l ../docs/superpowers/plans/artifacts/assets-baseline-2026-04-20.txt
```

Expected: File wird erstellt, mit ~840 Zeilen (826 Dateien + Header).

- [ ] **Step 3: Projekt-Parse-Baseline**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | tee /tmp/mmc_check_baseline.log | tail -20
```

Expected: Kein `ERROR:`-Output. Wenn doch — diese Errors sind PRE-EXISTENT, nicht durch die Migration verursacht; dokumentieren und ignorieren.

- [ ] **Step 4: Worktree-Entscheidung**

Der Designer entscheidet:
- **Option A — direkt auf main**: schnell, pragmatisch; bei `git revert` pro Task aber riskant wenn parallele Arbeit.
- **Option B — im Worktree**: isoliert. Kommando:

```bash
cd /home/itiger013/Dokumente/Github/MMC
git worktree add .worktrees/assets-restructure -b assets-restructure
cd .worktrees/assets-restructure
```

Für diesen Plan: **Option B** empfohlen, weil die Migration >800 Files umfasst und die Designer-Arbeit über mehrere Sessions läuft. Wenn Option A, alle folgenden Pfade ab `MMC/` statt ab `MMC/.worktrees/assets-restructure/` lesen.

- [ ] **Step 5: Commit Baseline-Snapshot**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add docs/superpowers/plans/artifacts/assets-baseline-2026-04-20.txt
git commit -m "chore(assets): baseline snapshot before restructure"
```

---

#### Task 2: Rename-Preview-Tool

**Files:**
- Create: `docs/superpowers/plans/artifacts/rename_preview.py`
- Create: `docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv`

- [ ] **Step 1: Preview-Script schreiben**

Create `docs/superpowers/plans/artifacts/rename_preview.py`:

```python
#!/usr/bin/env python3
"""Deterministic filename-slugifier per Spec §3.1.

Reads all asset files (excl. .import) under meat-machine-cycle/assets/
and writes a TSV with columns: old_relpath, new_filename, dup_flag.
Does NOT move or rename anything — preview only.
"""
import re
import sys
from pathlib import Path

UMLAUT_MAP = str.maketrans({
    "ä": "ae", "ö": "oe", "ü": "ue",
    "Ä": "ae", "Ö": "oe", "Ü": "ue",
    "ß": "ss",
})

DUP_RE = re.compile(r"\s*\(\d+\)")

def slugify(name: str) -> tuple[str, bool]:
    """Apply spec §3.1 rules. Returns (new_name, is_paren_duplicate)."""
    stem, dot, ext = name.rpartition(".")
    if not dot:
        stem, ext = name, ""
    is_dup = bool(DUP_RE.search(stem))
    s = stem.translate(UMLAUT_MAP).lower()
    s = s.replace(" ", "_").replace("-", "_")
    s = re.sub(r"[^a-z0-9_.]", "_", s)
    s = re.sub(r"_+", "_", s).strip("_")
    new = f"{s}.{ext.lower()}" if ext else s
    return new, is_dup

def main():
    assets = Path("meat-machine-cycle/assets")
    if not assets.exists():
        print(f"ERROR: {assets} not found (run from repo root)", file=sys.stderr)
        sys.exit(1)
    rows = []
    for p in sorted(assets.rglob("*")):
        if not p.is_file() or p.suffix == ".import" or p.name == "desktop.ini":
            continue
        rel = p.relative_to(assets)
        new, is_dup = slugify(p.name)
        changed = p.name != new
        rows.append((str(rel), new, "DUP" if is_dup else ("CHANGE" if changed else "keep")))
    print("old_relpath\tnew_filename\tstatus")
    for old, new, status in rows:
        print(f"{old}\t{new}\t{status}")
    # Stats
    total = len(rows)
    changed = sum(1 for _, _, s in rows if s == "CHANGE")
    dup = sum(1 for _, _, s in rows if s == "DUP")
    print(f"\n# Total: {total} | Rename: {changed} | Dup (→old_archived): {dup}", file=sys.stderr)

if __name__ == "__main__":
    main()
```

- [ ] **Step 2: Preview ausführen, Output sichern**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 docs/superpowers/plans/artifacts/rename_preview.py > docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv 2> /tmp/rename_stats.txt
cat /tmp/rename_stats.txt
wc -l docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv
```

Expected: Stats zeigen `Total: ~826 | Rename: ~600+ | Dup: ~10-20`. TSV hat 1 Header-Zeile + 1 Zeile pro File.

- [ ] **Step 3: Preview stichprobenartig prüfen**

```bash
cd /home/itiger013/Dokumente/Github/MMC
grep -E "(DUP|CHANGE)" docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv | head -30
grep DUP docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv
```

Expected: Umlaute korrekt aufgelöst, Leerzeichen → `_`, Bindestriche → `_`, keine Doppel-`_`. DUPs sind tatsächlich Duplikate (z.B. `(1)`-Varianten).

If preview falsch aussieht: Regex in `slugify()` anpassen, zurück zu Step 2.

- [ ] **Step 4: Commit Preview-Tool**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add docs/superpowers/plans/artifacts/rename_preview.py docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv
git commit -m "chore(assets): rename preview tool + snapshot per spec §3.1"
```

---

#### Task 3: Target-Skeleton anlegen

**Files:**
- Create: `meat-machine-cycle/assets/biomes/01_office/enemies/trash/.gitkeep` (und analog für alle 9 Biome + alle Subordner)
- Create: `meat-machine-cycle/assets/characters/{klaus,carmen,dr_fleisch,ingrid,jurgen,kosta,null,roxy,sabine,unit_404}/.gitkeep`
- Create: `meat-machine-cycle/assets/{pickups,vfx,old_archived}/.gitkeep`
- Create: `meat-machine-cycle/assets/music/{menus,bosses}/.gitkeep`
- Create: `meat-machine-cycle/assets/music/biomes/<NN_slug>/.gitkeep` (9×)
- Create: `meat-machine-cycle/assets/sfx/{enemies,weapons,player,pickups,ui}/.gitkeep`
- Create: `meat-machine-cycle/assets/sfx/bosses/<NN_slug>/.gitkeep` (9×)

- [ ] **Step 1: Skeleton-Script ausführen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets

### Biomes
for biome in 01_office 02_server_room 03_ceo 04_cafeteria 05_fleshtek_lab 06_recycling 07_fleshtek_outpost 08_gym 09_cloud; do
  mkdir -p "biomes/$biome/enemies/trash" \
           "biomes/$biome/enemies/bosses" \
           "biomes/$biome/tiles" \
           "biomes/$biome/backgrounds" \
           "biomes/$biome/decorations" \
           "biomes/$biome/destructibles" \
           "biomes/$biome/props/portraits"
  touch "biomes/$biome/.gitkeep"
done

### Characters
for char in klaus carmen dr_fleisch ingrid jurgen kosta null roxy sabine unit_404; do
  mkdir -p "characters/$char"
  touch "characters/$char/.gitkeep"
done

### Top-level globals
mkdir -p pickups vfx old_archived
touch pickups/.gitkeep vfx/.gitkeep old_archived/.gitkeep

### Music
mkdir -p music/menus music/bosses
for biome in 01_office 02_server_room 03_ceo 04_cafeteria 05_fleshtek_lab 06_recycling 07_fleshtek_outpost 08_gym 09_cloud; do
  mkdir -p "music/biomes/$biome"
  touch "music/biomes/$biome/.gitkeep"
done
touch music/menus/.gitkeep music/bosses/.gitkeep

### SFX
mkdir -p sfx/enemies sfx/weapons sfx/player sfx/pickups sfx/ui sfx/bosses
for biome in 01_office 02_server_room 03_ceo 04_cafeteria 05_fleshtek_lab 06_recycling 07_fleshtek_outpost 08_gym 09_cloud; do
  mkdir -p "sfx/bosses/$biome"
  touch "sfx/bosses/$biome/.gitkeep"
done
for d in sfx/enemies sfx/weapons sfx/player sfx/pickups sfx/ui; do touch "$d/.gitkeep"; done
```

- [ ] **Step 2: Skeleton verifizieren**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
find assets/biomes -type d | sort
find assets/characters -type d | sort
find assets -name '.gitkeep' | wc -l
```

Expected: 9 Biome × 8 Subordner = 72 biome-dirs; 10 Char-Subordner; insgesamt ~50 `.gitkeep`-Dateien.

- [ ] **Step 3: Godot-Parse-Check**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|fail" | head
```

Expected: Keine neuen Errors. Godot ignoriert leere Ordner.

- [ ] **Step 4: Commit Skeleton**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add meat-machine-cycle/assets/
git commit -m "feat(assets): target folder skeleton per spec §4"
```

---

#### Task 4: Fonts + Shaders (Low-Risk, nahezu Identity-Moves)

**Files:**
- Rename-in-place (if required): `meat-machine-cycle/assets/fonts/*` und `meat-machine-cycle/assets/shaders/*`

Fonts und Shaders sind bereits top-level, die Struktur ändert sich nicht. Nur die Filename-Normalisierung §3.1 läuft durch.

- [ ] **Step 1: Preview filtern**

```bash
cd /home/itiger013/Dokumente/Github/MMC
grep -E "^fonts/|^shaders/" docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv | grep -v "keep$"
```

Expected: Liste aller Font/Shader-Files mit Rename-Bedarf. Wenn leer: Task ist No-op, zu Step 4 springen.

- [ ] **Step 2: Renames in Godot-Editor ausführen**

Für jede Zeile aus Step 1:
1. Godot-Editor → FileSystem-Dock → File markieren
2. F2 → neuen Namen aus Spalte `new_filename` eintippen → Enter
3. Godot aktualisiert `.uid`, `.import` und alle referenzierenden `.tscn`/`.tres`/`.gd` automatisch

**NIEMALS via Terminal umbenennen** — bricht Referenzen.

- [ ] **Step 3: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
```

Expected: Leer.

- [ ] **Step 4: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): normalize fonts + shaders filenames per §3.1"
```

---

#### Task 5: UI-Assets

**Files:**
- Rename + optional Restructure unter `meat-machine-cycle/assets/ui/`

- [ ] **Step 1: Preview + Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC
grep "^ui/" docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv
ls meat-machine-cycle/assets/ui/
```

- [ ] **Step 2: In Godot alle UI-Files umbenennen (F2 pro File)**

Beispiel-Mappings aus Preview anwenden. Keine Subordner-Änderung.

- [ ] **Step 3: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/ui/main_menu.tscn --quit-after 3 2>&1 | grep -iE "error|missing"
```

Expected: Keine Treffer.

- [ ] **Step 4: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): normalize ui filenames per §3.1"
```

---

#### Task 6: Pickups (Drops + Pickup-Kandidaten zusammenführen)

**Files:**
- Source: `meat-machine-cycle/assets/drops/{Chips.png, Heal_Pickup_Office.png, Heal_Pickup_Office_processed.png}`
- Target: `meat-machine-cycle/assets/pickups/{chips.png, heal_pickup_office.png, heal_pickup_office_processed.png}`

- [ ] **Step 1: Files in Godot via Drag&Drop verschieben**

Für jede Datei:
1. FileSystem-Dock → `assets/drops/Chips.png` markieren
2. Rechtsklick → „Move To..." → `assets/pickups/` wählen
3. OK
4. Danach F2, Namen normalisieren (z.B. `Chips.png` → `chips.png`)

Repeat für alle 3 Files.

- [ ] **Step 2: Leeren `drops/`-Ordner löschen**

```bash
rmdir meat-machine-cycle/assets/drops 2>/dev/null || ls meat-machine-cycle/assets/drops/
```

Expected: `drops/` ist weg. Falls nicht leer, verbleibende Files auditieren.

- [ ] **Step 3: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
grep -rl "assets/drops/" scripts scenes 2>/dev/null
```

Expected: Keine Check-Errors. Keine verwaisten `assets/drops/`-Referenzen.

- [ ] **Step 4: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): merge drops into pickups + normalize names"
```

---

#### Task 7: Weapons-Asset-Ordner

**Files:**
- Rename in place: `meat-machine-cycle/assets/weapons/*` (60 Files)

Weapons bleiben top-level (nicht biome-gebunden), nur Rename.

- [ ] **Step 1: Preview**

```bash
cd /home/itiger013/Dokumente/Github/MMC
grep "^weapons/" docs/superpowers/plans/artifacts/rename_preview-2026-04-20.tsv | head -30
```

- [ ] **Step 2: Renames in Godot (F2 pro File)**

Weapons-Asset-Files haben viele deutsche Namen mit Umlauten. Preview sorgfältig prüfen, dann seriell F2.

- [ ] **Step 3: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
```

- [ ] **Step 4: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): normalize weapons filenames per §3.1"
```

---

#### Task 8: Characters (+ sliced_assets-Character-Slices aufsaugen)

**Files:**
- Source: `meat-machine-cycle/assets/characters/*.png` (44 Files, flach)
- Source: `meat-machine-cycle/assets/sliced_assets/<char>/` (sliced spritesheets per char)
- Target: `meat-machine-cycle/assets/characters/<name>/` (bereits als Skeleton angelegt)

- [ ] **Step 1: Character-File-Zuordnung erstellen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/characters
ls -1 *.png 2>/dev/null | sort
```

Erwartete Gruppen (nach Filename-Prefix):
- `Klaus*` → `klaus/`
- `Carmen*` → `carmen/`
- `Dr_Fleisch*`, `Dr. Fleisch*`, `dr_fleisch*` → `dr_fleisch/`
- `Ingrid*` → `ingrid/`
- `Juergen*`, `Jurgen*` → `jurgen/` (Umlaut-aufgelöst → `juergen/`? Siehe §3.1 — Slug ist aber `jurgen` laut Spec, weil Kanon „jurgen" nennt. **Entscheidung:** Ordner heißt `jurgen/` wie im Spec-Kanon. File-Namen werden aber aus Filename abgeleitet → `Juergen.png` → `juergen.png` — wandert in `jurgen/` Ordner. Leichte Inkonsistenz Ordner-vs-File, akzeptiert.)
- `Kosta*` → `kosta/`
- `Null*` → `null/`
- `Roxy*` → `roxy/`
- `Sabine*` → `sabine/`
- `Unit-404*`, `Unit_404*`, `unit_404*` → `unit_404/`
- `Mikrowelle*` → **NICHT** Character, gehört in `weapons/` → aus Character-Flow rausziehen, in Task 7 reinschieben oder hier als Sonderfall behandeln.

- [ ] **Step 2: In Godot Files char-by-char verschieben + renamen**

Pro Character:
1. Alle zugehörigen Files im FileSystem-Dock selektieren (Strg+Click)
2. Rechtsklick → „Move To..." → `assets/characters/<char>/`
3. Im Ziel-Ordner: F2 pro File, Name auf `[a-z0-9_.]` normalisieren

**Beispiel Klaus:**
- `Klaus-32x32-pixel-art-character-in-a-three-quarter-vie-256px-36.png` → `klaus_32x32_pixel_art_character_in_a_three_quarter_vie_256px_36.png` → move to `characters/klaus/`
- `Klaus-gen-6ef68a3e-bac4-42ee-9ae5-fafdef8a5e0f.png` → `klaus_gen_6ef68a3e_bac4_42ee_9ae5_fafdef8a5e0f.png` → move (oder direkt `old_archived/` wenn nur Dev-Artefakt)
- `Klaus_v2.png`, `Klaus_v2b.png`, `Klaus_Spritesheet5x4.png`, `Klaus_v2_animation_Spritesheet.png`, `klaus_v2b_code.txt` → alle nach `characters/klaus/`

- [ ] **Step 3: sliced_assets char-slices mitnehmen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/sliced_assets
ls -d */ 2>/dev/null
```

Von den subfolders sind **Character-bezogen**:
- `buero/` (falls Klaus-/Companion-Slices drin) → prüfen, ggf. verteilen
- sonst eher Biome/Tile-bezogen (buero/serverroom/fleshtek/gym/Kantine/cloud/recycling)

Für Character-Slices: in Godot-Editor in den zugehörigen `characters/<name>/` verschieben (ggf. Subordner `characters/<name>/slices/` neu anlegen, falls Anzahl >10).

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
### Character-Select-Screen smoke-test
godot --headless --path . --scene scenes/ui/character_select_new.tscn --quit-after 3 2>&1 | grep -iE "error|missing"
### Player-Szene
godot --headless --path . --scene scenes/characters/player.tscn --quit-after 3 2>&1 | grep -iE "error|missing"
```

Expected: Leer.

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate characters to per-char subfolders + normalize"
```

---

#### Task 9: Biome 01_office Migration

**Files:**
- Source: `assets/enemies/` (Office-Enemies + -Bosses, ca. 15-20 Files)
- Source: `assets/bosses/1_buero/` (3 Files: CEO_Mech_Boss3, Department_Head_Boss2, PrinterJam_Boss1)
- Source: `assets/tiles/Office/`, `assets/tiles/Office1.png`, `assets/tiles/Office2.png`, `assets/tiles/carpet_floor*.jpg`
- Source: `assets/sliced_assets/buero/`, `assets/sliced_assets/clean/` (falls Office-tile-slices)
- Source: Root-loose: `assets/Office.png`
- Target: `assets/biomes/01_office/`

- [ ] **Step 1: Source-Inventar für 01_office erstellen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
{
  echo "=== Enemies (flach in assets/enemies) — Office-Kandidaten ==="
  ls enemies/ | grep -iE "corpo|cubicle|patch|spambot|firewall|floating_excel|hopper|printer|abteilungs|performance|hr_manager|clipboard|healbot|compliance"
  echo ""
  echo "=== Bosses ==="
  ls bosses/1_buero/
  echo ""
  echo "=== Tiles ==="
  ls tiles/Office/ 2>/dev/null
  ls tiles/Office*.png tiles/carpet_floor*.jpg 2>/dev/null
  echo ""
  echo "=== Sliced ==="
  ls sliced_assets/buero/ 2>/dev/null | head -20
  echo ""
  echo "=== Root loose ==="
  ls Office.png Motivational_Poster.png 2>/dev/null
} > /tmp/office_inventory.txt
cat /tmp/office_inventory.txt
```

- [ ] **Step 2: In Godot per Enemy einen Zielordner anlegen und Files reinziehen**

Pro Office-Enemy:

| Zielordner | Source-Files |
|---|---|
| `biomes/01_office/enemies/trash/corpo_drone/` | `corpo-drone.png`, `corpo-drone_Spritesheet6x6.png` |
| `biomes/01_office/enemies/trash/cubicle_drone/` | `Cubicle Drone - Melee Rusher.png`, `Cubicle Drone - Melee Rusher_Spritesheet6x6.png` |
| `biomes/01_office/enemies/trash/spam_bot/` | `Spambot.png`, `Spambot_Spritesheet.png`, `Spambot_Projectile.png` |
| `biomes/01_office/enemies/trash/patch_tuesday/` | `Patch Tuesday-Suicide Runner.png`, `Patch Tuesday-Suicide Runner_Spritesheet.png`, `Patch Tuesday-Suicide Runner_Explosion.png` |
| `biomes/01_office/enemies/trash/firewall/` | `Firewall.png`, `Firewall_Spritesheet6x6.png` |
| `biomes/01_office/enemies/trash/floating_excel/` | `floating_excel.png`, `floating_excel2.png` |
| `biomes/01_office/enemies/trash/hopper_zecke/` | `hopper_zecke.png` |
| `biomes/01_office/enemies/trash/clipboard_karen/` | `Cliboard_Karen.png`, `Cliboard_Karen_Spritesheet.png` (Tippfehler bleibt per §8) |
| `biomes/01_office/enemies/trash/performance_reviewer/` | (prüfen ob eigene Assets oder Reuse) |
| `biomes/01_office/enemies/trash/healbot/` | `healbot.png`, `healbot_MkII.png`, `healbot_MkII_Spritesheet6x6.png` |
| `biomes/01_office/enemies/trash/compliance_officer/` | (prüfen — ggf. aus Spritesheet-Bank) |
| `biomes/01_office/enemies/bosses/abteilungsleiter/` | `Der Abteilungsleiter - Mini Boss.png`, `_Spritesheet6x6.png`, `Department_Head_Boss2.png` |
| `biomes/01_office/enemies/bosses/printer_jam/` | `Printer Jam - Mini Boss.png`, `Printer Jam - Mini Boss_Projectile.png`, `PrinterJam_Boss1.png` |

Vorgehen pro Enemy/Boss:
1. Ziel-Subordner in Godot-FileSystem-Dock erstellen (Rechtsklick → New Folder)
2. Source-Files selektieren (Strg+Click), Rechtsklick → Move To → Zielordner
3. Im Zielordner jedes File via F2 zu `[a-z0-9_.]` normalisieren

- [ ] **Step 3: Tiles + Backgrounds für 01_office**

| Zielordner | Source-Files |
|---|---|
| `biomes/01_office/tiles/` | `tiles/Office/*`, `tiles/Office1.png`, `tiles/Office2.png`, `tiles/carpet_floor*.jpg` |
| `biomes/01_office/backgrounds/` | Root-loose `Office.png` |
| `biomes/01_office/decorations/` | `Motivational_Poster.png` (wenn im Office eingesetzt) |

- [ ] **Step 4: sliced_assets/buero + /clean/ für 01_office-Tiles**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls sliced_assets/buero/
ls sliced_assets/clean/
```

`buero/` → Office-Slices → in `biomes/01_office/tiles/slices/` oder thematisch passend einsortieren.
`clean/` → wenn unklar, in `old_archived/` parken.

- [ ] **Step 5: Verifikation Office-Arena**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/arenas/main.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

Expected: Keine neuen Fehler. Wenn Fehler in ehemals-Office-referenzierender Scene: in Godot öffnen, Ressource neu linken, speichern.

- [ ] **Step 6: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate 01_office biome to biomes/01_office/*"
```

---

#### Task 10: Biome 02_server_room Migration

Gleiches Vorgehen wie Task 9, mit folgenden Quellen:

- Source: `assets/enemies/` — Kandidaten mit Prefix `sr_` oder Server-Thema (z.B. `Boss_v2.png`, `Boss_v2_spritesheet.png` als Mini-Boss der Server-Katakomben? Mapping prüfen)
- Source: `assets/bosses/2_server_catacombs/`
- Source: `assets/tiles/Server_Room/`, Root-loose `Server_Floor.png`
- Source: `assets/sliced_assets/serverroom/`

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
{
  echo "=== Bosses ==="; ls bosses/2_server_catacombs/
  echo "=== Tiles ==="; ls tiles/Server_Room/ 2>/dev/null
  echo "=== Sliced ==="; ls sliced_assets/serverroom/ 2>/dev/null
  echo "=== Root ==="; ls Server_Floor.png 2>/dev/null
} > /tmp/sr_inventory.txt
cat /tmp/sr_inventory.txt
grep -E "sr_|server" ../scenes/enemies/02_server_room/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u > /tmp/sr_refs.txt
cat /tmp/sr_refs.txt
```

Die Referenz-Liste `/tmp/sr_refs.txt` zeigt, welche Asset-Files in 02_server_room-Szenen verwendet werden — nutze die als Source-of-Truth.

- [ ] **Step 2: Pro Enemy/Boss in 02_server_room-Szenen-Liste Ordner anlegen und Files migrieren**

Für jeden `sr_*.tscn`-Eintrag aus `scenes/enemies/02_server_room/`: Subordner `biomes/02_server_room/enemies/trash/<name>/` oder `enemies/bosses/<name>/` in Godot erstellen, zugehörige `.png`/`_Spritesheet.png` reinschieben.

Bosses: `boss_v2.tscn`, `mainframe_cluster_boss.tscn`, `server_kuehl_boss.tscn`, `server_redundanz_boss.tscn`, `server_relais_boss.tscn` → `biomes/02_server_room/enemies/bosses/<boss>/`

Trash: alle `sr_*.tscn`-Gegner → `biomes/02_server_room/enemies/trash/<name>/`

- [ ] **Step 3: Tiles + Backgrounds**

`tiles/Server_Room/*` → `biomes/02_server_room/tiles/`
`Server_Floor.png` (Root) → `biomes/02_server_room/backgrounds/`
`sliced_assets/serverroom/*` → `biomes/02_server_room/tiles/slices/`

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/arenas/main_server_biome.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
godot --headless --path . --scene scenes/arenas/main_server_room.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate 02_server_room biome to biomes/02_server_room/*"
```

---

#### Task 11: Biome 03_ceo Migration

Gleiche Methode. Quellen:

- Source: `assets/enemies/` — alle `ceo_*`, `CEO_Mech*`, `Corpo_Agent*`, `hr_council_*`
- Source: `assets/bosses/3_CEO_penthouse/`
- Source: `assets/tiles/CEO/`, `assets/tiles/Penthouse/`, Root-loose `CEO-Floor.png`
- Source: `assets/sliced_assets/CEO-Floor/`

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls bosses/3_CEO_penthouse/ tiles/CEO/ tiles/Penthouse/ 2>/dev/null
ls enemies/ | grep -iE "^CEO|Corpo_Agent|hr_council|reorg"
grep -E "ceo_|hr_council|reorg|merger|board" ../scenes/enemies/03_ceo/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2: Pro Enemy/Boss migrieren** (analog Task 9, Step 2)

Bosses aus `scenes/enemies/03_ceo/`: `board_member_construct_boss`, `ceo_mech`, `merger_megalith_boss`, `reorg_committee_boss`, `hr_tribunal`

- [ ] **Step 3: Tiles + Backgrounds**

`tiles/CEO/*`, `tiles/Penthouse/*`, `Penthouse_all.png` → `biomes/03_ceo/tiles/`
`CEO-Floor.png`, `CEO_Floor.png`, `CEO_Floor2.png` → `biomes/03_ceo/backgrounds/`
`sliced_assets/CEO-Floor/*` → `biomes/03_ceo/tiles/slices/`

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/arenas/main_ceo_arena.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate 03_ceo biome to biomes/03_ceo/*"
```

---

#### Task 12: Biome 04_cafeteria Migration

Quellen (nach Rename: `kantine → cafeteria`):

- Source: `assets/enemies/` — Kandidaten mit Prefix `kantine_` (oder thematisch: Koch, Tablett, Suppe, Pfuetze, Reinigung)
- Source: `assets/bosses/5_kantine/`
- Source: `assets/tiles/Kantine/`
- Source: `assets/sliced_assets/Kantine/`

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls bosses/5_kantine/ tiles/Kantine/ 2>/dev/null
grep -E "kantine_" ../scenes/enemies/04_cafeteria/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2: Pro Enemy/Boss migrieren nach `biomes/04_cafeteria/`**

Bosses (aus `scenes/enemies/04_cafeteria/`): `kantine_suppentopf_boss`, `kantine_chefkoch` (Mini-Boss), `der_chefkoch_boss`

- [ ] **Step 3: Tiles**

`tiles/Kantine/*` → `biomes/04_cafeteria/tiles/`
`sliced_assets/Kantine/*` → `biomes/04_cafeteria/tiles/slices/`

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/arenas/main_kantine.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate 04_cafeteria biome (renamed from kantine)"
```

---

#### Task 13: Biome 05_fleshtek_lab Migration

Quellen (umbenannt aus `fleshtek` → `fleshtek_lab`):

- Source: `assets/enemies/` — `ft_*`, Fleisch/Fleischwolf-Themen
- Source: `assets/bosses/6_fleshtek_lab/`
- Source: `assets/tiles/FleshTek/`
- Source: `assets/sliced_assets/fleshtek/`

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls bosses/6_fleshtek_lab/ tiles/FleshTek/ 2>/dev/null
ls enemies/ | grep -iE "Fleisch|ft_"
grep -E "ft_|fleisch" ../scenes/enemies/05_fleshtek_lab/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2: Pro Enemy/Boss migrieren → `biomes/05_fleshtek_lab/`**

- [ ] **Step 3: Tiles**

`tiles/FleshTek/*` → `biomes/05_fleshtek_lab/tiles/`
`sliced_assets/fleshtek/*` → `biomes/05_fleshtek_lab/tiles/slices/`
`tiles/Lab1.png` → `biomes/05_fleshtek_lab/backgrounds/`

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
godot --headless --path . --scene scenes/arenas/main_fleshtek.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): migrate 05_fleshtek_lab biome"
```

---

#### Task 14: Biome 06_recycling Migration

Quellen:

- Source: `assets/enemies/` — `pl_*` (Plünderer), `flickmacher`, `schrottgolem`, `aktenvernichter`
- Source: `assets/bosses/4_recycling/`
- Source: `assets/tiles/recycling/`
- Source: `assets/sliced_assets/recycling/`, `sliced_assets/rusted/`, `sliced_assets/rotted/` (wenn Recycling-Tiles)

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls bosses/4_recycling/ tiles/recycling/ sliced_assets/recycling/ 2>/dev/null
grep -E "pl_" ../scenes/enemies/06_recycling/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2–5:** Analog Task 9. Commit-Message: `chore(assets): migrate 06_recycling biome`.

Arena-Smoke: `main_recycling.tscn`.

---

#### Task 15: Biome 07_fleshtek_outpost Migration

Quellen:

- Source: `assets/bosses/7_fleshtek_outpost/`
- Source: `assets/tiles/fleshtek_outpost/`
- Source: Enemies → **keine eigene** `scenes/enemies/07_*` (Outpost teilt sich Enemies mit 05_fleshtek_lab). Skelett-Ordner bleiben leer oder werden mit spezifischen Outpost-Enemies gefüllt falls vorhanden.

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls bosses/7_fleshtek_outpost/ tiles/fleshtek_outpost/ 2>/dev/null
```

- [ ] **Step 2–5:** Analog Task 9. Commit-Message: `chore(assets): migrate 07_fleshtek_outpost biome`.

Arena-Smoke: `main_fleshtek_outpost.tscn`.

---

#### Task 16: Biome 08_gym Migration

Quellen:

- Source: `assets/enemies/gym/` (eigener Unterordner!), plus flache `gym_*`, `gy_*`
- Source: `assets/bosses/8_gym/`
- Source: `assets/tiles/gym/`
- Source: `assets/sliced_assets/gym/`

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls enemies/gym/ bosses/8_gym/ tiles/gym/ sliced_assets/gym/ 2>/dev/null
grep -E "gym_|gy_" ../scenes/enemies/08_gym/*.tscn | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2–5:** Analog Task 9. Commit-Message: `chore(assets): migrate 08_gym biome`.

Arena-Smoke: `main_gym.tscn`.

---

#### Task 17: Biome 09_cloud Migration

Quellen:

- Source: Keine eigenen `assets/bosses/9_cloud/`-Files — Cloud ist neu. Asset-Material kommt aus `assets/tiles/cloud/` und `assets/sliced_assets/cloud/`.
- Source: Scene-Enemies aus `scenes/enemies/09_cloud/` — Assets ggf. shared mit server_room.

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls tiles/cloud/ sliced_assets/cloud/ 2>/dev/null
ls ../scenes/enemies/09_cloud/ 2>/dev/null
grep -E "cloud|server_cloud" ../scenes/enemies/09_cloud/*.tscn 2>/dev/null | grep -oE "res://assets/[^\"]+" | sort -u
```

- [ ] **Step 2–5:** Analog Task 9. Commit-Message: `chore(assets): migrate 09_cloud biome`.

Arena-Smoke: `main_cloud.tscn`.

---

#### Task 18: Music-Split (menus / biomes / bosses)

**Files:**
- Source: `assets/music/*.mp3` (28 Files)
- Target: `assets/music/{menus,biomes/<NN>,bosses}/`

Weil Track-Themen beim Listenwissen nicht aus Dateinamen alleine ableitbar sind, braucht dieser Task **Designer-Input** oder `MusicManager.gd`-Konfiguration als Source-of-Truth.

- [ ] **Step 1: Verwendungs-Mapping aus Code extrahieren**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
grep -rn "assets/music/" scripts/core/music_manager.gd scripts/ scenes/ 2>/dev/null > /tmp/music_refs.txt
cat /tmp/music_refs.txt | head -50
```

Das zeigt welche MP3s von welcher Stelle referenziert werden — Zuordnung oft daraus ableitbar (z.B. `MusicManager` bindet Track an Biome-Enum).

- [ ] **Step 2: Mapping-Tabelle schreiben (initial-Vorschlag, Designer bestätigt)**

Vorschlags-Zuordnung (basierend auf Filenames):

| File | Ziel |
|---|---|
| `ClawMachineGames - MMC OST Track  0 - MMC Title Track.mp3` | `music/menus/` |
| `ClawMachineGames - MMC OST Track  9 - Main_Menu.mp3` | `music/menus/` |
| `MMC OST - Death.mp3` | `music/menus/` |
| `MMC Ost - Unit404_1(AIisLove)_CREDITS.mp3` | `music/menus/` (Credits) |
| `MMC - OST - Carpet Floor2.mp3` | `music/biomes/01_office/` |
| `MMC OST - Industrial.mp3` + `Industrial (1).mp3` | `music/biomes/02_server_room/` (Duplikat → archive) |
| `MMC OST - Techno.mp3` + `(1).mp3` | `music/biomes/03_ceo/` (Duplikat → archive) |
| `MMC OST - Metal.mp3` + `(1).mp3` | `music/biomes/08_gym/` (Duplikat → archive) |
| `MMC OST - unsetteling.mp3` + `(1).mp3` + `unsettleing.mp3` | `music/biomes/05_fleshtek_lab/` (Duplikate + Typo → archive keep one) |
| `MMC OST - Straaaaange.mp3` | `music/biomes/05_fleshtek_lab/` oder `09_cloud/` (Designer) |
| `ClawMachineGames - MMC OST Track 1-4` | biome-spezifisch, Designer zuordnen |
| `ClawMachineGames - MMC OST Track 7/8 - Chrome Cathedral.mp3` | `music/biomes/03_ceo/` |
| `ClawMachineGames - MMC OST Track  8- Boss Process_ Access Denied.mp3` | `music/bosses/` |
| `MMC OST - Boss Fight 3.mp3` | `music/bosses/` |
| `MMC OST - Long Boss Fight.mp3` | `music/bosses/` |
| `ClawMachineGames - MMC OST Track 6 - Neon Boss Protocol 2.mp3` | `music/bosses/` |
| `MMC Ost - AIisLove_new_best.mp3` | `music/menus/` (Unit_404-Intro) oder Designer |
| `EDM1.mp3`, `kpop1.mp3` | `old_archived/` wenn Dev-Stubs — sonst Designer |

- [ ] **Step 3: In Godot pro File: F2 (rename) + Drag→Move**

Für jede Zeile oben: File in FileSystem-Dock markieren, F2 zum Normalisieren (per §3.1), dann Drag in Zielordner.

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
### Smoke-test: Main-Menu lädt Title-Music
godot --headless --path . --scene scenes/ui/main_menu.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): split music into menus/biomes/bosses"
```

---

#### Task 19: SFX-Split

**Files:**
- Source: `assets/sfx/*.mp3` (108 Files)
- Target: `assets/sfx/{bosses/<NN>,enemies,weapons,player,pickups,ui}/`

Mapping-Regel nach Filename-Prefix:

| Prefix-Pattern | Ziel |
|---|---|
| `boss_ceo_*` | `sfx/bosses/03_ceo/` |
| `boss_fleisch_*`, `boss_fleshtek_*` | `sfx/bosses/05_fleshtek_lab/` |
| `boss_gym_*` | `sfx/bosses/08_gym/` |
| `boss_printer_jam_*`, `boss_abteilungsleiter_*` | `sfx/bosses/01_office/` |
| `boss_server_*`, `boss_mainframe_*`, `boss_kuehl_*` | `sfx/bosses/02_server_room/` |
| `boss_cafeteria_*`, `boss_suppentopf_*`, `boss_chefkoch_*` | `sfx/bosses/04_cafeteria/` |
| `boss_recycling_*`, `boss_schrottgolem_*`, `boss_aktenvernichter_*` | `sfx/bosses/06_recycling/` |
| `boss_cloud_*` | `sfx/bosses/09_cloud/` |
| `hit_*`, `enemy_death_*`, `spawn_*` | `sfx/enemies/` |
| `weapon_*`, `Biohazard_Gun_*`, `projectile_*`, `*_shot.mp3` | `sfx/weapons/` |
| `player_*`, `footstep_*`, `hurt_*` | `sfx/player/` |
| `pickup_*`, `xp_gem_*`, `heal_*` | `sfx/pickups/` |
| `ui_*`, `click_*`, `hover_*`, `confirm_*`, `menu_*` | `sfx/ui/` |

- [ ] **Step 1: Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
ls sfx/ | sort > /tmp/sfx_all.txt
cat /tmp/sfx_all.txt | head -40
```

- [ ] **Step 2: Per Pattern in Godot verschieben + umbenennen**

Vorgehen: Pro Pattern alle Matches selektieren, „Move To..." → Ziel, dann im Ziel normalisieren.

- [ ] **Step 3: Verbleibende unzuordenbare Files**

Was nach den Patterns übrig bleibt, einzeln Designer durchgehen. Unklares → `old_archived/`.

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
### SfxManager referenziert viele Pfade
grep -oE "res://assets/sfx/[a-z_0-9]+.mp3" scripts/core/sfx_manager.gd | head
godot --headless --path . --scene scenes/arenas/main.tscn --quit-after 3 2>&1 | grep -iE "error|missing" | head
```

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): split sfx into category + biome-boss subfolders"
```

---

#### Task 20: Restliches Cleanup + `old_archived/` Befüllung

**Files:**
- Ziel: `meat-machine-cycle/assets/old_archived/`

Was bleibt als Kandidat für Archiv:

- Alle `*_old.png` / `*_old_*.png` Files (z.B. `Spambot_old.png`, `Firewall_old.png`, `Spambot_Spritesheet_old.png`)
- Alle Klammern-Duplikate `(1)`, `(2)` (siehe Preview-DUP-Spalte)
- `gen-*.png` mit UUID-Prefix (Generator-Dev-Artefakte)
- `Boss_v2*.png` wenn durch neuere Versionen ersetzt (Designer-Call)
- `sliced_assets/output/`, `sliced_assets/clean/`, `sliced_assets/rotted/`, `sliced_assets/rusted/` wenn nicht in Biome eingebettet

- [ ] **Step 1: Kandidaten-Liste erstellen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
{
  echo "=== *_old.* Files ==="
  find . -type f -iname '*_old*.png' -not -name '*.import'
  echo ""
  echo "=== Klammern-Duplikate ==="
  find . -type f -iname '*(*).*' -not -name '*.import'
  echo ""
  echo "=== gen-UUID ==="
  find . -type f -iname 'gen-*.png' -not -name '*.import'
  echo ""
  echo "=== Verbleibende sliced_assets-Orphans ==="
  find sliced_assets -type f -not -name '*.import' 2>/dev/null
} > /tmp/archive_candidates.txt
cat /tmp/archive_candidates.txt
```

- [ ] **Step 2: In Godot alle Kandidaten in `old_archived/` verschieben**

Selektieren, Rechtsklick → Move To → `assets/old_archived/`. KEIN Rename (Filename bleibt wie war, damit Herkunft erkennbar).

- [ ] **Step 3: Leere Ordner löschen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets
### Alte Top-Level-Ordner, die jetzt leer sein sollten:
for d in bosses drops enemies/gym enemies sliced_assets/buero sliced_assets/CEO-Floor sliced_assets/cloud sliced_assets/fleshtek sliced_assets/gym sliced_assets/Kantine sliced_assets/serverroom sliced_assets/recycling sliced_assets; do
  if [ -d "$d" ] && [ -z "$(ls -A "$d" 2>/dev/null)" ]; then
    rmdir "$d" && echo "rmdir $d"
  fi
done
### tiles nur wenn leer:
for d in tiles/Beach tiles/CEO tiles/cloud tiles/FleshTek tiles/fleshtek_outpost tiles/gym tiles/Kantine tiles/Office tiles/Parking_Lot tiles/Penthouse tiles/recycling tiles/Server_Room tiles/Tech tiles; do
  if [ -d "$d" ] && [ -z "$(ls -A "$d" 2>/dev/null)" ]; then
    rmdir "$d" && echo "rmdir $d"
  fi
done
ls
```

Expected: Top-Level-Liste nur noch `biomes/ characters/ fonts/ music/ old_archived/ pickups/ sfx/ shaders/ ui/ vfx/ weapons/`, plus ggf. `desktop.ini`.

- [ ] **Step 4: Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | grep -iE "error|failed|missing" | head
grep -rn "assets/enemies/\|assets/bosses/\|assets/drops/\|assets/sliced_assets/" scripts scenes 2>/dev/null | head
```

Expected: Keine verwaisten Referenzen auf die gelöschten Top-Ordner.

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add -A meat-machine-cycle/
git commit -m "chore(assets): archive deprecated/duplicate files + remove empty legacy folders"
```

---

#### Task 21: Designer-README

**Files:**
- Create: `meat-machine-cycle/assets/README.md`

- [ ] **Step 1: README schreiben**

Create `meat-machine-cycle/assets/README.md`:

```markdown
### assets/ — Ablage-Guide

Kurz-Referenz für Designer. Vollständige Spec: `docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md`.

#### Naming-Regel (pflicht für jede neue Datei)

1. Alles klein
2. Umlaute auflösen: `ä→ae`, `ö→oe`, `ü→ue`, `ß→ss`
3. Leerzeichen und Bindestriche → `_`
4. Mehrfach-`_` zu einem kollabieren
5. Nur `[a-z0-9_.]` (Punkt nur als Extension-Trenner)
6. `(1)`/`(2)`-Duplikate → `old_archived/`

**Rename immer via Godot-Editor F2**, niemals via Terminal-`mv`.

#### Wohin gehört die Datei?

0. Filename normalisieren (siehe oben).
1. **Audio?**
   - Musik → `music/{menus|biomes/<NN>|bosses}/`
   - SFX → `sfx/{bosses/<NN>|enemies|weapons|player|pickups|ui}/`
2. **Biom-spezifisch?** → `biomes/<NN_slug>/...`
   - Trash-Gegner → `enemies/trash/<name>/`
   - Boss/Mini-Boss → `enemies/bosses/<name>/`
   - Tilemap-Tile → `tiles/`
   - Vollbild-Hintergrund → `backgrounds/`
   - Welt-Prop statisch → `decorations/`
   - Welt-Prop zerstörbar → `destructibles/`
   - Boss-/Biom-Icon (UI) → `props/portraits/`
3. **Spielcharakter** (Player/Companion) → `characters/<name>/`
4. **Waffe** → `weapons/`
5. **Pickup** (XP-Gem, Heal, Coin) → `pickups/`
6. **VFX** (Splatter, Smoke, Impact) → `vfx/`
7. **UI** (Icon, Logo, Poster) → `ui/`
8. **Font/Shader** → `fonts/` / `shaders/`
9. **Unklar** → `old_archived/` + Tech-Lead informieren.

#### Biome-Kanon

| Slug | Anzeigename |
|------|-------------|
| `01_office` | Büro |
| `02_server_room` | Server-Katakomben |
| `03_ceo` | CEO-Penthouse |
| `04_cafeteria` | Cafeteria |
| `05_fleshtek_lab` | Fleshtek-Lab |
| `06_recycling` | Recycling-Anlage |
| `07_fleshtek_outpost` | Fleshtek-Außenposten |
| `08_gym` | Gym |
| `09_cloud` | Cloud |
```

- [ ] **Step 2: Commit**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add meat-machine-cycle/assets/README.md
git commit -m "docs(assets): add designer placement guide"
```

---

#### Task 22: Full Verification + Abschluss

**Files:** read-only

- [ ] **Step 1: Full-Project-Parse**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --headless --check-only 2>&1 | tee /tmp/mmc_check_final.log
```

Expected: Keine Zeilen mit `ERROR:` oder `SCRIPT ERROR:`. Vergleiche mit `/tmp/mmc_check_baseline.log` aus Task 1 — Differenz sollte 0 sein oder neue Warnings nur durch gemoved-aber-nicht-genutzte Pfade.

- [ ] **Step 2: Alle Arena-Smokes**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
for scene in scenes/arenas/main.tscn scenes/arenas/main_server_biome.tscn scenes/arenas/main_server_room.tscn scenes/arenas/main_ceo_arena.tscn scenes/arenas/main_kantine.tscn scenes/arenas/main_fleshtek.tscn scenes/arenas/main_fleshtek_outpost.tscn scenes/arenas/main_recycling.tscn scenes/arenas/main_gym.tscn scenes/arenas/main_cloud.tscn; do
  echo "=== $scene ==="
  godot --headless --path . --scene "$scene" --quit-after 3 2>&1 | grep -iE "error|missing|failed" | head -5 || true
done
```

Expected: Keine Treffer pro Szene.

- [ ] **Step 3: Post-Migration-Inventar**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
{
  echo "=== Post-Migration 2026-04-20 ==="
  echo "Total files (excl .import):"
  find assets -type f -not -name '*.import' | wc -l
  echo ""
  echo "=== Files per top-level folder ==="
  for d in assets/*/; do
    name=$(basename "$d")
    count=$(find "$d" -type f -not -name '*.import' | wc -l)
    printf "%-20s %5d\n" "$name" "$count"
  done
  echo ""
  echo "=== Files in old_archived ==="
  find assets/old_archived -type f -not -name '*.import' | wc -l
} > ../docs/superpowers/plans/artifacts/assets-post-migration-2026-04-20.txt
cat ../docs/superpowers/plans/artifacts/assets-post-migration-2026-04-20.txt
```

Expected: `biomes/`, `characters/`, `music/`, `sfx/`, `weapons/`, `pickups/`, `vfx/`, `ui/`, `fonts/`, `shaders/`, `old_archived/`. Total ~826 (minus desktop.ini), davon ein guter Teil in `old_archived/`.

- [ ] **Step 4: Commit + Merge**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git add docs/superpowers/plans/artifacts/assets-post-migration-2026-04-20.txt
git commit -m "chore(assets): post-migration inventory snapshot"
```

**Wenn Worktree genutzt wurde (Task 1 Option B):**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git checkout main
git merge --no-ff assets-restructure -m "Merge assets folder restructure"
git worktree remove .worktrees/assets-restructure
git branch -d assets-restructure
```

- [ ] **Step 5: Design-Spec als umgesetzt markieren**

```bash
cd /home/itiger013/Dokumente/Github/MMC
### Edit header of spec to add "**Implemented:** 2026-MM-DD (PR #X)"
```

Spec-Header in `docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md` aktualisieren — ersetze `**Status:** Approved (Brainstorming)` durch `**Status:** Implemented <date>`.

```bash
git add docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md
git commit -m "docs(specs): mark assets restructure as implemented"
```

---

#### Gesamtübersicht der Tasks

| # | Task | Erwartete Dauer | Risk |
|---|------|------|------|
| 1 | Baseline + Worktree | 10 min | low |
| 2 | Rename-Preview-Tool | 15 min | low |
| 3 | Target-Skeleton | 10 min | low |
| 4 | Fonts + Shaders | 15 min | low |
| 5 | UI | 20 min | low |
| 6 | Pickups | 10 min | low |
| 7 | Weapons | 30 min | medium |
| 8 | Characters | 45 min | medium |
| 9 | 01_office | 45 min | medium |
| 10 | 02_server_room | 45 min | medium |
| 11 | 03_ceo | 45 min | medium |
| 12 | 04_cafeteria | 30 min | medium |
| 13 | 05_fleshtek_lab | 40 min | medium |
| 14 | 06_recycling | 30 min | medium |
| 15 | 07_fleshtek_outpost | 15 min | low |
| 16 | 08_gym | 40 min | medium |
| 17 | 09_cloud | 20 min | medium |
| 18 | Music-Split | 30 min | low |
| 19 | SFX-Split | 45 min | medium |
| 20 | old_archived + Cleanup | 30 min | low |
| 21 | Designer-README | 10 min | low |
| 22 | Final-Verify + Merge | 15 min | low |
|   | **Gesamt** | **~9 h** | |

Die Task-Reihenfolge ist bewusst gewählt:
- Low-Risk-Tasks (Fonts/Shaders/UI/Pickups) zuerst als „Einschwingen" mit der Methode.
- Characters vor Biomen, damit die Character-Slices aus sliced_assets/ sortiert sind, bevor die Biom-Tasks auf die Reste von sliced_assets/ zugreifen.
- Biome 1–9 in Reihenfolge, damit der Designer Rhythmus reinbekommt.
- Audio (Music, SFX) nach den Biomen, weil biome-ID-basiert sortiert.
- Cleanup + README ganz zum Schluss.

### Biome Dashboard Implementation Plan

<details><summary>Sources</summary>

- `docs/superpowers/plans/2026-04-19-biome-dashboard.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Godot 4.6 EditorPlugin that shows a Master/Detail dashboard per biome arena, combining read-only scraped data from `*_arena_main.gd` + boss doc-comments with editable sidecar `.tres` metadata for tagging (L1) and pool assignment (L2).

**Architecture:** EditorPlugin registers a Main-Screen tab; a `BiomeRepository` aggregates a `Scraper` (regex over `.gd` files), a `BossDocParser` (parses `##`-blocks), and a `SidecarLoader` (ResourceSaver/Loader over `.tres`) into `BiomeView`s consumed by per-section UI nodes. All writes go into sidecar `.tres` files under `res://data/biome_dashboard/`; game code is untouched except for a small `WaveArenaMain._apply_biome_data()` helper that feeds `MusicManager` per biome.

**Tech Stack:** Godot 4.6 (GDScript, `@tool`), `EditorPlugin`, `EditorInterface`, `ResourceSaver`/`ResourceLoader`, plain-assert test runner via `godot --headless --script`.

**Source spec:** `docs/superpowers/specs/2026-04-19-biome-dashboard-design.md`

**Scope reminder (from spec):**
- MVP = dashboard-side L1 tagging + L2 assignment (storage) + soundtrack wired into `MusicManager`.
- L2 game-side enemy-spawn-pool consumption is **explicitly v1.1**, NOT this plan.
- L3 (creating new enemies/objects from dashboard) is **out of scope**.

---

#### Conventions

- Godot project root: `meat-machine-cycle/`. `res://` paths map into that directory.
- All plugin work lives under `meat-machine-cycle/addons/biome_dashboard/`.
- All sidecar `.tres` live under `meat-machine-cycle/data/biome_dashboard/`.
- Test scripts live under `meat-machine-cycle/tests/biome_dashboard/`.
- Every GDScript file starts with a `##` doc-comment describing purpose + dependencies (match existing project style).
- Commit cadence: one commit per task at minimum. Commit messages use the project's Conventional-Commit style (`feat:`, `fix:`, `test:`, `refactor:`, `docs:`).
- Test runner: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd` → prints `PASS N / FAIL M` and exits with non-zero on any failure.
- Scraper/parser tasks use **TDD**: failing test → minimal implementation → green test → refactor if needed → commit.
- UI tasks use **smoke-test-driven**: manually open Godot editor after each task, verify the new behavior, commit.

---

#### File Structure (target end state)

```
meat-machine-cycle/
├── addons/biome_dashboard/
│   ├── plugin.cfg
│   ├── plugin.gd
│   ├── data/
│   │   ├── biome_repository.gd
│   │   ├── arena_main_scraper.gd
│   │   ├── boss_doc_parser.gd
│   │   ├── sidecar_loader.gd
│   │   └── resources/
│   │       ├── biome_data.gd
│   │       ├── enemy_metadata.gd
│   │       ├── boss_metadata.gd
│   │       └── object_metadata.gd
│   └── ui/
│       ├── biome_dashboard.tscn
│       ├── biome_dashboard.gd
│       ├── biome_list_panel.gd
│       ├── biome_detail_panel.gd
│       ├── section_base.gd
│       ├── sections/
│       │   ├── header_section.gd
│       │   ├── bosses_section.gd
│       │   ├── enemies_section.gd
│       │   ├── decorations_section.gd
│       │   ├── destructibles_section.gd
│       │   ├── floor_section.gd
│       │   └── soundtrack_section.gd
│       ├── pickers/
│       │   └── asset_picker.gd        # one dialog class reused for enemies/objects/tracks
│       └── modals/
│           └── metadata_edit_modal.gd # one modal class handles enemy/boss/object edits
├── data/biome_dashboard/
│   ├── biomes/*.tres
│   ├── enemies/*.tres
│   ├── bosses/*.tres
│   └── objects/*.tres
└── tests/biome_dashboard/
    ├── run_tests.gd
    ├── test_arena_main_scraper.gd
    ├── test_boss_doc_parser.gd
    ├── test_sidecar_loader.gd
    ├── test_biome_repository.gd
    └── fixtures/
        ├── sample_arena_main.gd
        └── sample_boss.gd
```

Game-side touches:
- `meat-machine-cycle/scripts/rooms/wave_arena_main.gd` — new `_apply_biome_data()` helper
- `meat-machine-cycle/scripts/rooms/<each>_arena_main.gd` (9 files) — one-line call

---

#### Task 1: Plugin Scaffold + Test Runner

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/plugin.cfg`
- Create: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/run_tests.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_smoke.gd` (dummy, deleted in Task 3)

- [ ] **Step 1: Create `plugin.cfg`**

```ini
[plugin]

name="Biome Dashboard"
description="Master/Detail dashboard for biome arenas. Shows bosses, enemies, decorations, destructibles, soundtrack, floor — editable via sidecar .tres."
author="MMC"
version="1.0.0"
script="plugin.gd"
```

- [ ] **Step 2: Create minimal `plugin.gd`**

```gdscript
#### Biome Dashboard — EditorPlugin entry.
#### Registers the Main-Screen tab. UI is added in Task 7.
@tool
extends EditorPlugin


func _enter_tree() -> void:
    pass


func _exit_tree() -> void:
    pass
```

- [ ] **Step 3: Create test runner `tests/biome_dashboard/run_tests.gd`**

```gdscript
#### Biome Dashboard test runner. Runs all test_*.gd scripts in this directory.
#### Invoke with: godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
extends SceneTree


const TEST_DIR := "res://tests/biome_dashboard/"


func _init() -> void:
    var files := _list_test_files(TEST_DIR)
    var total_passed := 0
    var total_failed := 0
    var failures: Array[String] = []

    for path in files:
        var script: GDScript = load(path)
        if script == null:
            push_error("Could not load %s" % path)
            continue
        var suite: Object = script.new()
        if not suite.has_method("run"):
            continue
        var result: Dictionary = suite.run()
        total_passed += int(result.get("passed", 0))
        total_failed += int(result.get("failed", 0))
        for f in result.get("failures", []):
            failures.append("[%s] %s" % [path.get_file(), f])

    print("---")
    print("PASS %d / FAIL %d" % [total_passed, total_failed])
    for f in failures:
        print("  FAIL: %s" % f)

    quit(1 if total_failed > 0 else 0)


func _list_test_files(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.begins_with("test_") and entry.ends_with(".gd"):
            out.append(dir_path + entry)
        entry = da.get_next()
    da.list_dir_end()
    return out
```

- [ ] **Step 4: Create smoke test `tests/biome_dashboard/test_smoke.gd`**

```gdscript
#### Smoke test — verifies the runner executes a test class.
extends RefCounted


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0
    if 1 + 1 == 2:
        passed += 1
    else:
        failures.append("arithmetic broken: 1+1 != 2")
    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 5: Run the test suite and verify it passes**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: exit 0, output contains `PASS 1 / FAIL 0`.

- [ ] **Step 6: Check plugin syntax**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only addons/biome_dashboard/plugin.gd
```
Expected: no errors.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/plugin.cfg \
        meat-machine-cycle/addons/biome_dashboard/plugin.gd \
        meat-machine-cycle/tests/biome_dashboard/run_tests.gd \
        meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
git commit -m "feat(biome_dashboard): plugin scaffold + test runner"
```

---

#### Task 2: Resource Classes

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/biome_data.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/enemy_metadata.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/boss_metadata.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/object_metadata.gd`

- [ ] **Step 1: Create `BiomeData` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/biome_data.gd`
```gdscript
#### BiomeData — editable sidecar for a single biome arena.
#### Scraped fields (MAX_ENEMIES etc.) live in the in-memory BiomeView, not here.
@tool
class_name BiomeData
extends Resource

@export var id: StringName
@export var display_name: String
@export var arena_main_script: String
@export var tier: String = "medium"           # easy | medium | hard | boss-only
@export_multiline var description: String
@export var tags: PackedStringArray

@export_group("Enemy Pool Overrides (v1.1 will apply at runtime)")
@export var extra_enemy_ids: PackedStringArray
@export var disabled_enemy_ids: PackedStringArray

@export_group("Decoration Pool Overrides")
@export var extra_decoration_ids: PackedStringArray
@export var disabled_decoration_ids: PackedStringArray

@export_group("Destructible Pool Overrides")
@export var extra_destructible_ids: PackedStringArray
@export var disabled_destructible_ids: PackedStringArray

@export_group("Soundtrack")
@export var arena_tracks: Array[AudioStream] = []
@export var boss_tracks: Array[AudioStream] = []

@export_group("Notes")
@export_multiline var notes: String
```

- [ ] **Step 2: Create `EnemyMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/enemy_metadata.gd`
```gdscript
#### EnemyMetadata — editable tags for a single enemy class.
#### Faction (HUMAN/ROBOT/MIX) is NOT stored here — it lives in enemy_base.gd::enemy_category.
@tool
class_name EnemyMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String

@export_enum("melee", "ranged", "summoner", "support", "hazard", "mixed") var combat_type: int = 0
@export_enum("small", "medium", "large", "boss-sized") var size_class: int = 1
@export_enum("trash", "elite", "mini-boss") var difficulty_tier: int = 0

@export var tags: PackedStringArray
@export_multiline var notes: String
```

- [ ] **Step 3: Create `BossMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/boss_metadata.gd`
```gdscript
#### BossMetadata — editable tags for a single boss class.
#### Phase description is NOT stored — rendered live from the class-level ## doc comment.
@tool
class_name BossMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String
@export_enum("normal", "elite", "hauptboss", "final") var boss_tier: int = 2
@export var role_tags: PackedStringArray
@export_multiline var designer_notes: String
```

- [ ] **Step 4: Create `ObjectMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/object_metadata.gd`
```gdscript
#### ObjectMetadata — editable tags for a decoration PNG or destructible scene.
@tool
class_name ObjectMetadata
extends Resource

@export var id: StringName                  # decoration: filename-without-ext; destructible: class_name
@export_enum("decoration", "destructible") var kind: int = 0
@export var asset_path: String
@export_enum("small", "medium", "large") var size_class: int = 1
@export var tags: PackedStringArray
@export var home_biomes: PackedStringArray  # seeded from source folder at first scan
@export_multiline var notes: String
```

- [ ] **Step 5: Syntax check all four files**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only \
  addons/biome_dashboard/data/resources/biome_data.gd \
  addons/biome_dashboard/data/resources/enemy_metadata.gd \
  addons/biome_dashboard/data/resources/boss_metadata.gd \
  addons/biome_dashboard/data/resources/object_metadata.gd
```
Expected: no errors.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/resources/
git commit -m "feat(biome_dashboard): add BiomeData / EnemyMetadata / BossMetadata / ObjectMetadata resources"
```

---

#### Task 3: SidecarLoader (save/load `.tres`) — TDD

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd`
- Delete: `meat-machine-cycle/tests/biome_dashboard/test_smoke.gd` (no longer needed)

- [ ] **Step 1: Delete the smoke test**

```bash
rm meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd`
```gdscript
#### Tests for SidecarLoader — covers save, load, ensure (auto-create), list_dir.
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")

const TMP := "res://tests/biome_dashboard/_tmp/"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    _ensure_tmp()

    # save+load round trip
    var bd := BiomeData.new()
    bd.id = &"test_biome"
    bd.display_name = "Test Biome"
    bd.tier = "hard"
    bd.tags = PackedStringArray(["alpha", "beta"])

    var path := TMP + "test_biome.tres"
    var ok := SidecarLoader.save(bd, path)
    if not ok:
        failures.append("save returned false")
    else:
        passed += 1

    var loaded: BiomeData = SidecarLoader.load(path)
    if loaded == null:
        failures.append("load returned null")
    elif loaded.display_name == "Test Biome" and loaded.tier == "hard" and loaded.tags.size() == 2:
        passed += 1
    else:
        failures.append("round-trip data mismatch")

    # ensure() creates if absent
    var ensure_path := TMP + "ensured.tres"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(ensure_path))
    var ensured: BiomeData = SidecarLoader.ensure(ensure_path, BiomeData)
    if ensured == null:
        failures.append("ensure returned null")
    elif FileAccess.file_exists(ensure_path):
        passed += 1
    else:
        failures.append("ensure did not write file")

    # list_dir returns the two files
    var paths := SidecarLoader.list_dir(TMP)
    if paths.size() >= 2:
        passed += 1
    else:
        failures.append("list_dir returned %d, expected >= 2" % paths.size())

    _clean_tmp()
    return {"passed": passed, "failed": failures.size(), "failures": failures}


func _ensure_tmp() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))


func _clean_tmp() -> void:
    var da := DirAccess.open(TMP)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            da.remove(entry)
        entry = da.get_next()
    da.list_dir_end()
```

- [ ] **Step 3: Run test → expect FAIL ("Cannot open" or similar)**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: failures (the loader doesn't exist yet).

- [ ] **Step 4: Implement `SidecarLoader`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd`
```gdscript
#### SidecarLoader — save/load/ensure for sidecar .tres resources.
#### Auto-creates parent directories. Never touches .gd files.
@tool
class_name BiomeDashboardSidecarLoader
extends RefCounted


#### Save a resource to `path`. Auto-creates parent dirs. Returns true on success.
static func save(resource: Resource, path: String) -> bool:
    _ensure_parent_dir(path)
    var err := ResourceSaver.save(resource, path)
    return err == OK


#### Load a resource from `path`. Returns null if file missing or parse failed.
static func load(path: String) -> Resource:
    if not ResourceLoader.exists(path):
        return null
    return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)


#### If `path` exists, load it. Otherwise create a new instance of `script` and save it.
static func ensure(path: String, script: Script) -> Resource:
    if ResourceLoader.exists(path):
        return load(path)
    var res: Resource = script.new()
    save(res, path)
    return res


#### List every .tres file in `dir_path` (non-recursive). Returns absolute res:// paths.
static func list_dir(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            out.append(dir_path.path_join(entry))
        entry = da.get_next()
    da.list_dir_end()
    return out


static func _ensure_parent_dir(path: String) -> void:
    var parent := path.get_base_dir()
    if parent == "":
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent))
```

- [ ] **Step 5: Re-run test → expect PASS**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: `PASS 4 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd \
        meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd
git rm meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
git commit -m "feat(biome_dashboard): SidecarLoader with save/load/ensure/list_dir"
```

---

#### Task 4: ArenaMainScraper — TDD

Scrapes `*_arena_main.gd` for: MAX_ENEMIES, SPAWN_DISTANCE_MIN/MAX, WAVE_DURATION, ENEMY_SCENES dict keys, boss-scene const names.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt`

- [ ] **Step 1: Create the fixture**

Path: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt`

The `.gd.txt` extension stops Godot from trying to parse this as a real script (scene paths inside don't exist). The scraper opens files via `FileAccess`, so any extension works.
```gdscript
#### Sample arena-main for scraper tests. Not loaded at runtime.
extends Node

const WAVE_DURATION: float = 180.0
const MAX_ENEMIES: int = 45
const SPAWN_DISTANCE_MIN: float = 380.0
const SPAWN_DISTANCE_MAX: float = 560.0

const ENEMY_SCENES: Dictionary = {
    "hr_manager":         preload("res://scenes/enemies/01_ceo/hr_manager.tscn"),
    "compliance_officer": preload("res://scenes/enemies/01_ceo/compliance_officer.tscn"),
}

const _CEO_BOSS_SCENE: PackedScene = preload("res://scenes/enemies/01_ceo/ceo_mech.tscn")
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd`
```gdscript
#### Tests for ArenaMainScraper — regex extraction of arena-main constants.
extends RefCounted

const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")

const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_arena_main.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = ArenaMainScraper.scrape(FIXTURE)

    if result.get("max_enemies", 0) == 45: passed += 1
    else: failures.append("max_enemies mismatch: %s" % result.get("max_enemies"))

    if abs(float(result.get("wave_duration", 0.0)) - 180.0) < 0.001: passed += 1
    else: failures.append("wave_duration mismatch: %s" % result.get("wave_duration"))

    if abs(float(result.get("spawn_distance_min", 0.0)) - 380.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_min mismatch: %s" % result.get("spawn_distance_min"))

    if abs(float(result.get("spawn_distance_max", 0.0)) - 560.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_max mismatch: %s" % result.get("spawn_distance_max"))

    var enemy_keys: Array = result.get("enemy_scene_keys", [])
    if enemy_keys.has("hr_manager") and enemy_keys.has("compliance_officer") and enemy_keys.size() == 2:
        passed += 1
    else:
        failures.append("enemy_scene_keys mismatch: %s" % str(enemy_keys))

    var boss_paths: Array = result.get("boss_scene_paths", [])
    if boss_paths.size() == 1 and String(boss_paths[0]).ends_with("ceo_mech.tscn"):
        passed += 1
    else:
        failures.append("boss_scene_paths mismatch: %s" % str(boss_paths))

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 3: Run test → expect FAIL**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: "ArenaMainScraper not found" errors.

- [ ] **Step 4: Implement `ArenaMainScraper`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd`
```gdscript
#### ArenaMainScraper — extracts constants from a *_arena_main.gd source file via regex.
#### Tolerant: missing constants return defaults, never crash.
#### Output shape: { max_enemies, wave_duration, spawn_distance_min, spawn_distance_max,
#### enemy_scene_keys: Array[String], boss_scene_paths: Array[String] }
@tool
class_name ArenaMainScraper
extends RefCounted


static func scrape(script_path: String) -> Dictionary:
    var src := _read(script_path)
    return {
        "max_enemies":        _scrape_int(src, "MAX_ENEMIES", 0),
        "wave_duration":      _scrape_float(src, "WAVE_DURATION", 0.0),
        "spawn_distance_min": _scrape_float(src, "SPAWN_DISTANCE_MIN", 0.0),
        "spawn_distance_max": _scrape_float(src, "SPAWN_DISTANCE_MAX", 0.0),
        "enemy_scene_keys":   _scrape_enemy_scene_keys(src),
        "boss_scene_paths":   _scrape_boss_scene_paths(src),
    }


static func _read(path: String) -> String:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return ""
    return f.get_as_text()


static func _scrape_int(src: String, name: String, fallback: int) -> int:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*int\\s*=\\s*(-?\\d+)" % name)
    var m := re.search(src)
    return fallback if m == null else int(m.get_string(1))


static func _scrape_float(src: String, name: String, fallback: float) -> float:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*float\\s*=\\s*(-?\\d+\\.?\\d*)" % name)
    var m := re.search(src)
    return fallback if m == null else float(m.get_string(1))


static func _scrape_enemy_scene_keys(src: String) -> Array[String]:
    var out: Array[String] = []
    var block_re := RegEx.new()
    block_re.compile("ENEMY_SCENES\\s*:?\\s*Dictionary?\\s*=\\s*\\{([\\s\\S]*?)\\}")
    var m := block_re.search(src)
    if m == null:
        return out
    var body := m.get_string(1)
    var key_re := RegEx.new()
    key_re.compile('"([^"]+)"\\s*:')
    for km in key_re.search_all(body):
        out.append(km.get_string(1))
    return out


static func _scrape_boss_scene_paths(src: String) -> Array[String]:
    var out: Array[String] = []
    var re := RegEx.new()
    # Match boss-ish consts: any const that preloads a .tscn and has BOSS or _SCENE in the name
    re.compile('const\\s+[A-Z_0-9]*(?:BOSS|_SCENE)[A-Z_0-9]*\\s*(?::\\s*PackedScene)?\\s*:?=?\\s*preload\\(\\s*"([^"]+\\.tscn)"\\s*\\)')
    for m in re.search_all(src):
        out.append(m.get_string(1))
    return out
```

- [ ] **Step 5: Re-run test → expect PASS**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: `PASS 10 / FAIL 0` (4 from SidecarLoader + 6 from ArenaMainScraper).

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd \
        meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd \
        meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt
git commit -m "feat(biome_dashboard): ArenaMainScraper extracts constants via regex"
```

---

#### Task 5: BossDocParser — TDD

Parses the class-level `##` doc comment (before `class_name` / `extends`) into structured phase entries.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt`

- [ ] **Step 1: Create the fixture**

Path: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt`

Same `.gd.txt` trick as Task 4 — avoids Godot auto-parsing a file whose only purpose is regex fodder.
```gdscript
#### sample_boss.gd
#### Sample Boss — fixture for BossDocParser tests.
#### A two-line description explaining what this boss does in theory.
#### ## Phase 1 (>50% HP): Chase + fireball every 2s.
#### Phase 2 (50-25% HP): Summons adds, speeds up.
#### Phase 3 (<25% HP): Enrage, radial burst.
extends Node

const SPEED_P1: float = 100.0
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd`
```gdscript
#### Tests for BossDocParser — extracts description + phases from class-level ## comment.
extends RefCounted

const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_boss.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = BossDocParser.parse(FIXTURE)

    # description: joined non-phase lines (first block up to first "Phase " line)
    var desc: String = result.get("description", "")
    if desc.find("Sample Boss") >= 0 and desc.find("two-line description") >= 0:
        passed += 1
    else:
        failures.append("description mismatch: %s" % desc)

    var phases: Array = result.get("phases", [])
    if phases.size() == 3:
        passed += 1
    else:
        failures.append("expected 3 phases, got %d" % phases.size())

    if phases.size() >= 1:
        var p1: Dictionary = phases[0]
        if String(p1.get("label", "")) == "Phase 1" \
           and String(p1.get("condition", "")).find(">50% HP") >= 0 \
           and String(p1.get("body", "")).find("Chase") >= 0:
            passed += 1
        else:
            failures.append("phase 1 parsed wrong: %s" % str(p1))

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 3: Run test → expect FAIL**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: parser missing errors.

- [ ] **Step 4: Implement `BossDocParser`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd`
```gdscript
#### BossDocParser — reads the class-level ## doc comment of a boss .gd file.
#### Splits into: a free-text `description` (everything before the first "Phase ..." line),
#### and `phases: Array[Dictionary]` with { label, condition, body }.
@tool
class_name BossDocParser
extends RefCounted


static func parse(script_path: String) -> Dictionary:
    var lines := _read_doc_lines(script_path)
    var description_parts: Array[String] = []
    var phases: Array[Dictionary] = []

    var phase_re := RegEx.new()
    # Matches: "Phase 1 (>50% HP): Chase + fireball every 2s."
    #           label ↑          condition ↑ body ↑
    phase_re.compile("^(Phase\\s+\\d+)\\s*\\(([^)]+)\\)\\s*:\\s*(.*)$")

    for raw_line in lines:
        var line := raw_line.strip_edges()
        if line.is_empty():
            continue
        var m := phase_re.search(line)
        if m == null:
            if phases.is_empty():
                description_parts.append(line)
        else:
            phases.append({
                "label": m.get_string(1),
                "condition": m.get_string(2),
                "body": m.get_string(3),
            })

    return {
        "description": "\n".join(description_parts),
        "phases": phases,
    }


static func _read_doc_lines(path: String) -> Array[String]:
    var out: Array[String] = []
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return out
    while not f.eof_reached():
        var line := f.get_line()
        if line.begins_with("##"):
            # Strip the leading ## (one or two chars) and optional single space
            var stripped := line.substr(2)
            if stripped.begins_with(" "):
                stripped = stripped.substr(1)
            out.append(stripped)
        elif line.strip_edges().is_empty():
            # blank line within doc block is fine, keep going
            if not out.is_empty():
                out.append("")
            continue
        else:
            # First non-comment, non-blank line ends the doc block
            break
    return out
```

- [ ] **Step 5: Re-run test → expect PASS**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 13 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd \
        meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd \
        meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt
git commit -m "feat(biome_dashboard): BossDocParser extracts description + phases from ## block"
```

---

#### Task 6: BiomeRepository (aggregator + auto-scaffold) — TDD

Combines scraper + parser + sidecar loader. Discovers all arenas, bosses, enemies, decorations, destructibles. Produces merged `BiomeView`s. Auto-creates missing sidecar files with defaults on first scan.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd`

- [ ] **Step 1: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd`
```gdscript
#### Tests for BiomeRepository — runs `refresh()` against the real project and asserts
#### invariants (9 biomes found, auto-scaffold creates sidecar files).
extends RefCounted

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var repo := BiomeRepository.new()
    repo.refresh()

    if repo.biomes.size() == 9:
        passed += 1
    else:
        failures.append("expected 9 biomes, got %d (%s)" % [repo.biomes.size(), str(repo.biome_ids())])

    var ceo: Dictionary = repo.get_biome(&"ceo")
    if ceo.is_empty():
        failures.append("ceo biome not found")
    else:
        if String(ceo.get("arena_main_script", "")).ends_with("ceo_arena_main.gd"):
            passed += 1
        else:
            failures.append("ceo.arena_main_script unexpected: %s" % ceo.get("arena_main_script"))
        if ceo.get("scraped", {}).has("max_enemies"):
            passed += 1
        else:
            failures.append("ceo has no scraped.max_enemies key")

    # auto-scaffold creates BiomeData for every biome
    var bd_path := "res://data/biome_dashboard/biomes/ceo.tres"
    if FileAccess.file_exists(bd_path):
        passed += 1
    else:
        failures.append("BiomeData for ceo was not auto-created at %s" % bd_path)

    # enemy catalog populated
    if repo.enemy_catalog.size() > 5:
        passed += 1
    else:
        failures.append("enemy catalog too small (%d)" % repo.enemy_catalog.size())

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 2: Run test → expect FAIL**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `BiomeRepository not found`.

- [ ] **Step 3: Implement `BiomeRepository`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd`
```gdscript
#### BiomeRepository — single aggregator for dashboard data.
#### Scans arena-main scripts, bosses, enemies, decorations, destructibles.
#### Merges scraped data with sidecar .tres. Auto-creates sidecar defaults.
@tool
class_name BiomeRepository
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")
const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")
const EnemyMetadata := preload("res://addons/biome_dashboard/data/resources/enemy_metadata.gd")
const BossMetadata := preload("res://addons/biome_dashboard/data/resources/boss_metadata.gd")
const ObjectMetadata := preload("res://addons/biome_dashboard/data/resources/object_metadata.gd")

const ARENAS_DIR := "res://scripts/rooms/"
const ENEMIES_DIR := "res://scripts/enemies/"
const ASSETS_DECOR_ROOT := "res://assets/sliced_assets/"
const SIDECAR_ROOT := "res://data/biome_dashboard/"

#### biomes: Array[Dictionary] — each merged BiomeView
var biomes: Array[Dictionary] = []

#### enemy_catalog: Dictionary[String, Dictionary] — keyed by class/filename
var enemy_catalog: Dictionary = {}
var boss_catalog: Dictionary = {}
var decoration_catalog: Dictionary = {}
var destructible_catalog: Dictionary = {}


func biome_ids() -> Array:
    return biomes.map(func(b): return b.get("id", ""))


func get_biome(id: StringName) -> Dictionary:
    for b in biomes:
        if b.get("id") == id:
            return b
    return {}


func refresh() -> void:
    _ensure_sidecar_dirs()
    _refresh_enemy_catalog()
    _refresh_boss_catalog()
    _refresh_decoration_catalog()
    _refresh_destructible_catalog()
    _refresh_biomes()


func _ensure_sidecar_dirs() -> void:
    for sub in ["biomes", "enemies", "bosses", "objects"]:
        DirAccess.make_dir_recursive_absolute(
            ProjectSettings.globalize_path(SIDECAR_ROOT + sub))


func _refresh_biomes() -> void:
    biomes.clear()
    var da := DirAccess.open(ARENAS_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with("_arena_main.gd"):
            var id_str := entry.replace("_arena_main.gd", "")
            var id: StringName = StringName(id_str)
            biomes.append(_build_biome_view(id, ARENAS_DIR + entry))
        entry = da.get_next()
    da.list_dir_end()
    biomes.sort_custom(func(a, b): return String(a.id) < String(b.id))


func _build_biome_view(id: StringName, script_path: String) -> Dictionary:
    var scraped: Dictionary = ArenaMainScraper.scrape(script_path)
    var sidecar_path := SIDECAR_ROOT + "biomes/%s.tres" % id
    var bd: BiomeData = SidecarLoader.ensure(sidecar_path, BiomeData) as BiomeData
    if String(bd.id) == "":
        bd.id = id
        bd.display_name = String(id).capitalize() + " Arena"
        bd.arena_main_script = script_path
        SidecarLoader.save(bd, sidecar_path)

    return {
        "id": id,
        "display_name": bd.display_name,
        "arena_main_script": script_path,
        "data": bd,
        "scraped": scraped,
        "boss_scene_paths": scraped.get("boss_scene_paths", []),
        "enemy_scene_keys": scraped.get("enemy_scene_keys", []),
    }


func _refresh_enemy_catalog() -> void:
    enemy_catalog.clear()
    var da := DirAccess.open(ENEMIES_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".gd") and not entry.ends_with("_boss.gd"):
            if _is_enemy_script(ENEMIES_DIR + entry):
                var key := entry.replace(".gd", "")
                enemy_catalog[key] = _ensure_enemy_metadata(key, ENEMIES_DIR + entry)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_boss_catalog() -> void:
    boss_catalog.clear()
    var da := DirAccess.open(ENEMIES_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with("_boss.gd"):
            var key := entry.replace(".gd", "")
            boss_catalog[key] = _ensure_boss_metadata(key, ENEMIES_DIR + entry)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_decoration_catalog() -> void:
    decoration_catalog.clear()
    var da := DirAccess.open(ASSETS_DECOR_ROOT)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if da.current_is_dir() and not entry.begins_with("."):
            var objects_dir := ASSETS_DECOR_ROOT + entry + "/objects/"
            _harvest_decorations(objects_dir, entry)
        entry = da.get_next()
    da.list_dir_end()


func _harvest_decorations(dir_path: String, biome_hint: String) -> void:
    var da := DirAccess.open(dir_path)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".png"):
            var id := entry.replace(".png", "")
            decoration_catalog[id] = _ensure_object_metadata(id, dir_path + entry, 0, biome_hint)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_destructible_catalog() -> void:
    destructible_catalog.clear()
    # Scan scripts/rooms/ for scripts extending DestructibleDecoration
    var da := DirAccess.open("res://scripts/rooms/")
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".gd"):
            var path := "res://scripts/rooms/" + entry
            if _extends_destructible(path):
                var key := entry.replace(".gd", "")
                destructible_catalog[key] = _ensure_object_metadata(key, path, 1, "")
        entry = da.get_next()
    da.list_dir_end()


func _is_enemy_script(path: String) -> bool:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    var head := f.get_as_text().substr(0, 800)
    return head.find("extends EnemyBase") >= 0


func _extends_destructible(path: String) -> bool:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    return f.get_as_text().substr(0, 600).find("extends DestructibleDecoration") >= 0


func _ensure_enemy_metadata(key: String, script_path: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "enemies/%s.tres" % key
    var md: EnemyMetadata = SidecarLoader.ensure(tres_path, EnemyMetadata) as EnemyMetadata
    if String(md.script_path) == "":
        md.class_name_ref = StringName(key)
        md.script_path = script_path
        md.scene_path = _guess_scene_path(script_path)
        SidecarLoader.save(md, tres_path)
    return {"key": key, "script_path": script_path, "metadata": md}


func _ensure_boss_metadata(key: String, script_path: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "bosses/%s.tres" % key
    var md: BossMetadata = SidecarLoader.ensure(tres_path, BossMetadata) as BossMetadata
    if String(md.script_path) == "":
        md.class_name_ref = StringName(key)
        md.script_path = script_path
        md.scene_path = _guess_scene_path(script_path)
        SidecarLoader.save(md, tres_path)
    var doc: Dictionary = BossDocParser.parse(script_path)
    return {"key": key, "script_path": script_path, "metadata": md, "doc": doc}


func _ensure_object_metadata(id: String, asset_path: String, kind: int, biome_hint: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "objects/%s.tres" % id
    var md: ObjectMetadata = SidecarLoader.ensure(tres_path, ObjectMetadata) as ObjectMetadata
    if String(md.asset_path) == "":
        md.id = StringName(id)
        md.asset_path = asset_path
        md.kind = kind
        if biome_hint != "":
            md.home_biomes = PackedStringArray([biome_hint])
        SidecarLoader.save(md, tres_path)
    return {"id": id, "asset_path": asset_path, "metadata": md}


#### Given a script path, guess the scene path (same dir, same basename, .tscn ext).
static func _guess_scene_path(script_path: String) -> String:
    var base := script_path.get_base_dir()
    var name := script_path.get_file().replace(".gd", "")
    var guess := base + "/" + name + ".tscn"
    # Some enemies live in scenes/enemies/<biome>/... — try a search if not found
    if ResourceLoader.exists(guess):
        return guess
    # Fallback: search scenes/enemies/ tree
    return _find_scene_by_name("res://scenes/enemies/", name)


static func _find_scene_by_name(root: String, name: String) -> String:
    var da := DirAccess.open(root)
    if da == null:
        return ""
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if da.current_is_dir() and not entry.begins_with("."):
            var found := _find_scene_by_name(root + entry + "/", name)
            if found != "":
                da.list_dir_end()
                return found
        elif entry == name + ".tscn":
            da.list_dir_end()
            return root + entry
        entry = da.get_next()
    da.list_dir_end()
    return ""
```

- [ ] **Step 4: Re-run test → expect PASS**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0` (13 from prior tasks + 5 from repository).

- [ ] **Step 5: Verify sidecar files were created**

Run:
```bash
ls meat-machine-cycle/data/biome_dashboard/biomes/ | head -20
ls meat-machine-cycle/data/biome_dashboard/enemies/ | wc -l
```
Expected: 9 `.tres` files in `biomes/`, many in `enemies/`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd \
        meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd \
        meat-machine-cycle/data/biome_dashboard/
git commit -m "feat(biome_dashboard): BiomeRepository aggregator with auto-scaffold"
```

---

#### Task 7: EditorPlugin Main-Screen Registration

Turn the plugin into an actual main-screen tab. No content yet — just an empty Control that appears in the top toolbar.

**Files:**
- Modify: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`

- [ ] **Step 1: Create the dashboard scene script**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Phase 1: empty shell. List + detail panels are added in Task 8/9.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository


func _ready() -> void:
    repository = BiomeRepository.new()
    repository.refresh()
    _debug_print_biomes()


func _debug_print_biomes() -> void:
    print("[BiomeDashboard] Loaded %d biomes: %s" % [
        repository.biomes.size(),
        str(repository.biome_ids()),
    ])
```

- [ ] **Step 2: Create the dashboard scene file (hand-authored .tscn)**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=2 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Placeholder" type="Label" parent="."]
layout_mode = 0
offset_left = 16.0
offset_top = 16.0
offset_right = 300.0
offset_bottom = 48.0
text = "Biome Dashboard — loading..."
```

- [ ] **Step 3: Update `plugin.gd` to register as main-screen**

Path: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
```gdscript
#### Biome Dashboard — EditorPlugin entry.
#### Registers a Main-Screen tab with the dashboard UI.
@tool
extends EditorPlugin

const DASHBOARD_SCENE := preload("res://addons/biome_dashboard/ui/biome_dashboard.tscn")

var _dashboard: Control


func _enter_tree() -> void:
    _dashboard = DASHBOARD_SCENE.instantiate()
    EditorInterface.get_editor_main_screen().add_child(_dashboard)
    _dashboard.hide()


func _exit_tree() -> void:
    if _dashboard != null:
        _dashboard.queue_free()
        _dashboard = null


func _has_main_screen() -> bool:
    return true


func _make_visible(visible: bool) -> void:
    if _dashboard != null:
        _dashboard.visible = visible


func _get_plugin_name() -> String:
    return "Biome Dashboard"


func _get_plugin_icon() -> Texture2D:
    return EditorInterface.get_base_control().get_theme_icon("Node", "EditorIcons")
```

- [ ] **Step 4: Syntax-check**

Run: `godot --headless --path meat-machine-cycle --check-only addons/biome_dashboard/`
Expected: no errors.

- [ ] **Step 5: Enable plugin in editor and verify manually**

1. Open Godot editor on `meat-machine-cycle/project.godot`.
2. Project → Project Settings → Plugins → enable "Biome Dashboard".
3. Top toolbar should now show "Biome Dashboard" alongside 2D, 3D, Script, AssetLib.
4. Click the tab — expect "Biome Dashboard — loading..." label.
5. Open Output panel — expect `[BiomeDashboard] Loaded 9 biomes: [...]`.

- [ ] **Step 6: Run headless tests to confirm no regression**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0`.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/
git commit -m "feat(biome_dashboard): register as Main-Screen editor tab"
```

---

#### Task 8: BiomeListPanel (sidebar)

Populates a left-side ItemList with 9 biomes, emits `biome_selected(id)` on click.

**Files:**
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn` (add HSplitContainer)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_list_panel.gd`

- [ ] **Step 1: Create `biome_list_panel.gd`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_list_panel.gd`
```gdscript
#### BiomeListPanel — left sidebar. Shows 9 biomes, emits selection on click.
@tool
class_name BiomeListPanel
extends VBoxContainer

signal biome_selected(biome_id: StringName)

const TIER_COLORS := {
    "easy": Color(0.4, 0.8, 0.4),
    "medium": Color(0.9, 0.7, 0.3),
    "hard": Color(0.9, 0.4, 0.3),
    "boss-only": Color(0.85, 0.3, 0.3),
}

var _list: ItemList
var _refresh_btn: Button
var _biome_ids: Array[StringName] = []


func _ready() -> void:
    _build()


func _build() -> void:
    var header := Label.new()
    header.text = "Biomes"
    header.add_theme_font_size_override("font_size", 14)
    add_child(header)

    _list = ItemList.new()
    _list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _list.item_selected.connect(_on_item_selected)
    add_child(_list)

    _refresh_btn = Button.new()
    _refresh_btn.text = "⟳ Refresh"
    _refresh_btn.pressed.connect(_on_refresh_pressed)
    add_child(_refresh_btn)


func populate(biomes: Array[Dictionary]) -> void:
    _list.clear()
    _biome_ids.clear()
    for b in biomes:
        var tier: String = b.get("data").tier if b.get("data") != null else "medium"
        var color: Color = TIER_COLORS.get(tier, Color.WHITE)
        var label := "%s  [%s]" % [b.get("display_name", "Unknown"), tier]
        _list.add_item(label)
        _list.set_item_custom_fg_color(_list.item_count - 1, color)
        _biome_ids.append(b.get("id"))


func _on_item_selected(idx: int) -> void:
    if idx < 0 or idx >= _biome_ids.size():
        return
    biome_selected.emit(_biome_ids[idx])


func _on_refresh_pressed() -> void:
    # Handled by parent dashboard
    get_parent().get_parent().request_refresh()
```

- [ ] **Step 2: Replace `biome_dashboard.tscn` with split layout**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=3 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_list_panel.gd" id="2_list"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Split" type="HSplitContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
split_offset = 240

[node name="BiomeListPanel" type="VBoxContainer" parent="Split"]
custom_minimum_size = Vector2(200, 0)
layout_mode = 2
script = ExtResource("2_list")

[node name="DetailPanel" type="PanelContainer" parent="Split"]
layout_mode = 2
size_flags_horizontal = 3

[node name="DetailPlaceholder" type="Label" parent="Split/DetailPanel"]
layout_mode = 2
text = "Select a biome from the list"
```

- [ ] **Step 3: Update `biome_dashboard.gd` to wire the list**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Wires list → detail selection.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository

@onready var _list: BiomeListPanel = $Split/BiomeListPanel
@onready var _detail_placeholder: Label = $Split/DetailPanel/DetailPlaceholder


func _ready() -> void:
    repository = BiomeRepository.new()
    _list.biome_selected.connect(_on_biome_selected)
    request_refresh()


func request_refresh() -> void:
    repository.refresh()
    _list.populate(repository.biomes)
    print("[BiomeDashboard] %d biomes loaded." % repository.biomes.size())


func _on_biome_selected(id: StringName) -> void:
    _detail_placeholder.text = "Selected: %s" % id
```

- [ ] **Step 4: Smoke test in editor**

1. Reload Godot editor (File → Reload All / or restart).
2. Click Biome Dashboard tab.
3. Expect: 9 biomes listed in sidebar (ceo, cloud, fleshtek, fleshtek_outpost, gym, kantine, recycling, server_biome, wave).
4. Click CEO → placeholder updates to "Selected: ceo".
5. Click `⟳ Refresh` → output log shows `[BiomeDashboard] 9 biomes loaded.`

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/
git commit -m "feat(biome_dashboard): BiomeListPanel sidebar with 9 biomes"
```

---

#### Task 9: BiomeDetailPanel + SectionBase + HeaderSection

Replaces the placeholder in the detail pane with a ScrollContainer + VBox that holds section instances. Introduces `SectionBase` as a common parent, and implements the first section (`HeaderSection`) to establish the pattern.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/section_base.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/header_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`

- [ ] **Step 1: Create `SectionBase`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/section_base.gd`
```gdscript
#### SectionBase — parent class for every detail section.
#### Every section gets a BiomeView dict and rebuilds itself on `set_biome(view)`.
@tool
class_name BiomeDashboardSectionBase
extends PanelContainer

var view: Dictionary = {}


func set_biome(v: Dictionary) -> void:
    view = v
    _rebuild()


func _rebuild() -> void:
    push_error("SectionBase._rebuild not overridden in %s" % get_script().resource_path)
```

- [ ] **Step 2: Create `HeaderSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/header_section.gd`
```gdscript
#### HeaderSection — name, tier, arena-type, metrics, description, tags.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var bd = view.get("data")
    var scraped: Dictionary = view.get("scraped", {})

    var name_lbl := Label.new()
    name_lbl.text = bd.display_name if bd else String(view.get("id", ""))
    name_lbl.add_theme_font_size_override("font_size", 22)
    _vbox.add_child(name_lbl)

    var sub := Label.new()
    sub.text = "Tier: %s   ·   Script: %s" % [
        (bd.tier if bd else "?"),
        String(view.get("arena_main_script", "")).get_file(),
    ]
    sub.modulate = Color(0.75, 0.78, 0.82)
    _vbox.add_child(sub)

    var metrics := Label.new()
    metrics.text = "MAX_ENEMIES: %s  ·  SPAWN: %s–%s  ·  WAVE_DURATION: %ss" % [
        scraped.get("max_enemies", "?"),
        scraped.get("spawn_distance_min", "?"),
        scraped.get("spawn_distance_max", "?"),
        scraped.get("wave_duration", "?"),
    ]
    metrics.modulate = Color(0.6, 0.65, 0.7)
    _vbox.add_child(metrics)

    if bd and bd.description != "":
        var desc := Label.new()
        desc.text = bd.description
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _vbox.add_child(desc)

    if bd and bd.tags.size() > 0:
        var tag_line := Label.new()
        tag_line.text = "Tags: " + ", ".join(bd.tags)
        tag_line.modulate = Color(0.55, 0.8, 1.0)
        _vbox.add_child(tag_line)
```

- [ ] **Step 3: Create `BiomeDetailPanel`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
#### BiomeDetailPanel — right pane. Hosts section instances inside a ScrollContainer.
#### Sections are added one-per-task. Task 9 ships with HeaderSection.
@tool
class_name BiomeDetailPanel
extends ScrollContainer

const HeaderSection := preload("res://addons/biome_dashboard/ui/sections/header_section.gd")

var _vbox: VBoxContainer
var _sections: Array = []


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.add_theme_constant_override("separation", 12)
    add_child(_vbox)
    _build_sections()


func _build_sections() -> void:
    _sections.clear()
    for script in [HeaderSection]:
        var section = script.new()
        section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vbox.add_child(section)
        _sections.append(section)


func show_biome(view: Dictionary) -> void:
    for section in _sections:
        section.set_biome(view)


func clear() -> void:
    for section in _sections:
        section.set_biome({})
```

- [ ] **Step 4: Update the scene — replace placeholder with DetailPanel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=4 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_list_panel.gd" id="2_list"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_detail_panel.gd" id="3_detail"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Split" type="HSplitContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
split_offset = 240

[node name="BiomeListPanel" type="VBoxContainer" parent="Split"]
custom_minimum_size = Vector2(200, 0)
layout_mode = 2
script = ExtResource("2_list")

[node name="BiomeDetailPanel" type="ScrollContainer" parent="Split"]
layout_mode = 2
size_flags_horizontal = 3
script = ExtResource("3_detail")
```

- [ ] **Step 5: Update `biome_dashboard.gd` to wire detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Wires list → detail selection.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository

@onready var _list: BiomeListPanel = $Split/BiomeListPanel
@onready var _detail: BiomeDetailPanel = $Split/BiomeDetailPanel


func _ready() -> void:
    repository = BiomeRepository.new()
    _list.biome_selected.connect(_on_biome_selected)
    request_refresh()


func request_refresh() -> void:
    repository.refresh()
    _list.populate(repository.biomes)
    _detail.clear()
    print("[BiomeDashboard] %d biomes loaded." % repository.biomes.size())


func _on_biome_selected(id: StringName) -> void:
    var view := repository.get_biome(id)
    if view.is_empty():
        _detail.clear()
        return
    _detail.show_biome(view)
```

- [ ] **Step 6: Smoke test**

1. Reload Godot editor, open Biome Dashboard tab.
2. Click CEO — right side shows: name, tier, script-file name, metrics row.
3. Click another biome — header updates.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/
git commit -m "feat(biome_dashboard): detail panel + SectionBase + HeaderSection"
```

---

#### Task 10: BossesSection

Card per boss with role-tag badges, parsed phase-description block, expandable "Technical Constants".

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `BossesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
```gdscript
#### BossesSection — one card per boss discovered in the biome's arena-main script.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 8)
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "⚔ Bosses"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var boss_paths: Array = view.get("boss_scene_paths", [])
    if boss_paths.is_empty():
        var empty := Label.new()
        empty.text = "(no boss scenes referenced in arena-main)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    for scene_path in boss_paths:
        _vbox.add_child(_build_boss_card(scene_path))


func _build_boss_card(scene_path: String) -> Control:
    var card := PanelContainer.new()
    var inner := VBoxContainer.new()
    inner.add_theme_constant_override("separation", 4)
    card.add_child(inner)

    # Infer the script path: same dir + basename + .gd
    var script_path := scene_path.replace(".tscn", ".gd")
    var boss_key := script_path.get_file().replace(".gd", "")

    var title := Label.new()
    title.text = boss_key.capitalize()
    title.add_theme_font_size_override("font_size", 16)
    inner.add_child(title)

    var link := LinkButton.new()
    link.text = script_path.get_file() + "  ↗"
    link.pressed.connect(func():
        EditorInterface.edit_script(load(script_path))
        EditorInterface.set_main_screen_editor("Script"))
    inner.add_child(link)

    # Parse doc block
    var doc: Dictionary = BossDocParser.parse(script_path) if ResourceLoader.exists(script_path) else {}
    if doc.has("description") and String(doc["description"]) != "":
        var desc := Label.new()
        desc.text = doc["description"]
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.modulate = Color(0.85, 0.87, 0.9)
        inner.add_child(desc)

    var phases: Array = doc.get("phases", [])
    for p in phases:
        var phase_label := Label.new()
        phase_label.text = "%s (%s): %s" % [p.get("label"), p.get("condition"), p.get("body")]
        phase_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        phase_label.modulate = Color(1.0, 0.7, 0.4)
        inner.add_child(phase_label)

    return card


const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
```

- [ ] **Step 2: Register in `biome_detail_panel.gd`**

Modify the `_build_sections()` loop:
Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd` — replace the section-list line:
```gdscript
const HeaderSection := preload("res://addons/biome_dashboard/ui/sections/header_section.gd")
const BossesSection := preload("res://addons/biome_dashboard/ui/sections/bosses_section.gd")
```
And:
```gdscript
func _build_sections() -> void:
    _sections.clear()
    for script in [HeaderSection, BossesSection]:
        var section = script.new()
        section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vbox.add_child(section)
        _sections.append(section)
```

- [ ] **Step 3: Smoke test**

1. Reload editor, open Dashboard, click CEO.
2. Expect: boss card shows `ceo_mech` with link, description + phases if the boss `.gd` has a doc-block.
3. Click the `↗` link → editor jumps to the boss script.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): BossesSection with parsed doc-block + script links"
```

---

#### Task 11: EnemiesSection

Table showing enemies in the biome's `ENEMY_SCENES` + `extra_enemy_ids` minus `disabled_enemy_ids`. Each row has combat-type color badge, size, tier, tags.

Edit-modal wiring comes in Task 17; `+ assign` button wired in Task 16.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `EnemiesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
```gdscript
#### EnemiesSection — table of enemies assigned to this biome.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const COMBAT_COLORS := {
    0: Color(0.3, 0.6, 1.0),   # melee
    1: Color(1.0, 0.6, 0.3),   # ranged
    2: Color(0.8, 0.4, 1.0),   # summoner
    3: Color(0.8, 0.4, 1.0),   # support
    4: Color(1.0, 0.3, 0.3),   # hazard
    5: Color(0.7, 0.7, 0.7),   # mixed
}
const COMBAT_LABELS := ["melee", "ranged", "summoner", "support", "hazard", "mixed"]
const SIZE_LABELS := ["small", "medium", "large", "boss-sized"]
const TIER_LABELS := ["trash", "elite", "mini-boss"]

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 2)
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "👥 Enemies"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var ids := _resolve_enemy_ids()
    if ids.is_empty():
        var empty := Label.new()
        empty.text = "(no enemies)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    var header_row := _build_row(["ENEMY", "COMBAT", "SIZE", "TIER", "TAGS"], Color(0.5, 0.5, 0.55))
    _vbox.add_child(header_row)

    for id in ids:
        _vbox.add_child(_build_enemy_row(id))


func _resolve_enemy_ids() -> Array[String]:
    var bd = view.get("data")
    var from_code: Array = view.get("enemy_scene_keys", [])
    var merged: Array[String] = []
    for k in from_code:
        merged.append(String(k))
    if bd:
        for x in bd.extra_enemy_ids:
            if not merged.has(String(x)):
                merged.append(String(x))
        var disabled := []
        for d in bd.disabled_enemy_ids:
            disabled.append(String(d))
        merged = merged.filter(func(e): return not disabled.has(e))
    return merged


func _build_enemy_row(id: String) -> Control:
    var md := _lookup_metadata(id)
    var combat := int(md.combat_type) if md else 0
    var size_i := int(md.size_class) if md else 1
    var tier := int(md.difficulty_tier) if md else 0
    var tags := md.tags if md else PackedStringArray()

    var row := HBoxContainer.new()
    row.add_child(_cell_text(id, Color.WHITE, 200))
    row.add_child(_cell_text(COMBAT_LABELS[combat], COMBAT_COLORS[combat], 90))
    row.add_child(_cell_text(SIZE_LABELS[size_i], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(TIER_LABELS[tier], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(", ".join(tags), Color(0.5, 0.55, 0.65), 300))
    return row


func _build_row(texts: Array, color: Color) -> Control:
    var row := HBoxContainer.new()
    for t in texts:
        row.add_child(_cell_text(String(t), color, 90 if t != texts[0] else 200))
    return row


func _cell_text(text: String, color: Color, min_w: int) -> Control:
    var lbl := Label.new()
    lbl.text = text
    lbl.modulate = color
    lbl.custom_minimum_size.x = min_w
    return lbl


func _lookup_metadata(id: String):
    # Find the dashboard to reach the repository (parent → detail panel → dashboard root)
    var root := _find_dashboard_root()
    if root == null:
        return null
    var cat: Dictionary = root.repository.enemy_catalog
    if cat.has(id):
        return cat[id].get("metadata")
    return null


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
Add at top:
```gdscript
const EnemiesSection := preload("res://addons/biome_dashboard/ui/sections/enemies_section.gd")
```
And update the sections loop:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click CEO.
2. Expect: table with columns `ENEMY / COMBAT / SIZE / TIER / TAGS`, populated from CEO's `ENEMY_SCENES` dict.
3. All entries default to `melee / medium / trash / (empty tags)` until edited.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): EnemiesSection table with combat-type color coding"
```

---

#### Task 12: DecorationsSection

Thumbnail grid of PNG decorations, size-class badge per tile.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `DecorationsSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
```gdscript
#### DecorationsSection — thumbnail grid of PNG decorations assigned to this biome.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const SIZE_LABELS := ["S", "M", "L"]

var _vbox: VBoxContainer
var _grid: GridContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)

    var heading := Label.new()
    heading.text = "🪴 Decorations"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    _grid = GridContainer.new()
    _grid.columns = 6
    _grid.add_theme_constant_override("h_separation", 6)
    _grid.add_theme_constant_override("v_separation", 6)
    _vbox.add_child(_grid)


func _rebuild() -> void:
    for c in _grid.get_children():
        c.queue_free()

    var ids := _resolve_decoration_ids()
    if ids.is_empty():
        var empty := Label.new()
        empty.text = "(none)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _grid.add_child(empty)
        return

    for id in ids:
        _grid.add_child(_build_tile(id))


func _resolve_decoration_ids() -> Array[String]:
    # Derive biome id → look up decorations whose home_biomes includes it
    var biome_id := String(view.get("id", ""))
    var root := _find_dashboard_root()
    if root == null:
        return []
    var cat: Dictionary = root.repository.decoration_catalog

    var bd = view.get("data")
    var result: Array[String] = []
    for key in cat.keys():
        var md = cat[key].get("metadata")
        if md and Array(md.home_biomes).has(biome_id):
            result.append(String(key))
    if bd:
        for x in bd.extra_decoration_ids:
            if not result.has(String(x)):
                result.append(String(x))
        var disabled := []
        for d in bd.disabled_decoration_ids:
            disabled.append(String(d))
        result = result.filter(func(e): return not disabled.has(e))
    return result


func _build_tile(id: String) -> Control:
    var root := _find_dashboard_root()
    var cat: Dictionary = root.repository.decoration_catalog
    var md = cat.get(id, {}).get("metadata")
    var path: String = md.asset_path if md else ""

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(96, 96)
    var v := VBoxContainer.new()
    panel.add_child(v)

    if path != "" and ResourceLoader.exists(path):
        var tex: Texture2D = load(path)
        var rect := TextureRect.new()
        rect.texture = tex
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        rect.custom_minimum_size = Vector2(72, 72)
        v.add_child(rect)
    else:
        var placeholder := Label.new()
        placeholder.text = "?"
        v.add_child(placeholder)

    var badge := Label.new()
    var sz := int(md.size_class) if md else 1
    badge.text = "%s · %s" % [id.substr(0, 10), SIZE_LABELS[sz]]
    badge.add_theme_font_size_override("font_size", 9)
    badge.modulate = Color(0.6, 0.6, 0.6)
    v.add_child(badge)

    return panel


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
Add preload + include in loop:
```gdscript
const DecorationsSection := preload("res://addons/biome_dashboard/ui/sections/decorations_section.gd")
```
Update:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection, DecorationsSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click CEO.
2. Expect grid of thumbnails (PNGs from `assets/sliced_assets/<biome>/objects/` if they exist).
3. Empty state for biomes with no decorations.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): DecorationsSection thumbnail grid"
```

---

#### Task 13: DestructiblesSection + FloorSection

Destructibles: a compact list with name + scene link. HP/Drops come from `@export` on scene root — out of scope to auto-scrape cleanly; we show a placeholder and link.

Floor: floor-class name + link to `<biome>_floor.gd`.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `DestructiblesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
```gdscript
#### DestructiblesSection — list of scenes whose root extends DestructibleDecoration.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "💥 Destructibles"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var root := _find_dashboard_root()
    if root == null:
        return
    var bd = view.get("data")
    var cat: Dictionary = root.repository.destructible_catalog
    var items: Array[String] = []
    for k in cat.keys():
        items.append(String(k))
    if bd:
        for x in bd.extra_destructible_ids:
            if not items.has(String(x)):
                items.append(String(x))
        var disabled := []
        for d in bd.disabled_destructible_ids:
            disabled.append(String(d))
        items = items.filter(func(e): return not disabled.has(e))

    if items.is_empty():
        var empty := Label.new()
        empty.text = "(none)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    for id in items:
        var md = cat.get(id, {}).get("metadata")
        var path: String = md.asset_path if md else ""
        var row := HBoxContainer.new()
        var name_lbl := Label.new()
        name_lbl.text = id
        name_lbl.custom_minimum_size.x = 220
        row.add_child(name_lbl)
        if path != "":
            var link := LinkButton.new()
            link.text = path.get_file() + "  ↗"
            link.pressed.connect(func():
                EditorInterface.edit_script(load(path))
                EditorInterface.set_main_screen_editor("Script"))
            row.add_child(link)
        _vbox.add_child(row)


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Implement `FloorSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd`
```gdscript
#### FloorSection — shows the Floor class name referenced by _create_floor()
#### and a link to the corresponding *_floor.gd script.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "🟦 Floor / Tiles"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var biome_id := String(view.get("id", ""))
    # Guess path: scripts/rooms/<id>_floor.gd
    var floor_script := "res://scripts/rooms/%s_floor.gd" % biome_id
    if not ResourceLoader.exists(floor_script):
        var info := Label.new()
        info.text = "No floor script at %s" % floor_script.get_file()
        info.modulate = Color(0.55, 0.55, 0.55)
        _vbox.add_child(info)
        return

    var class_label := Label.new()
    class_label.text = "Script: %s" % floor_script.get_file()
    _vbox.add_child(class_label)

    var link := LinkButton.new()
    link.text = "Open %s ↗" % floor_script.get_file()
    link.pressed.connect(func():
        EditorInterface.edit_script(load(floor_script))
        EditorInterface.set_main_screen_editor("Script"))
    _vbox.add_child(link)
```

- [ ] **Step 3: Register both in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
const DestructiblesSection := preload("res://addons/biome_dashboard/ui/sections/destructibles_section.gd")
const FloorSection := preload("res://addons/biome_dashboard/ui/sections/floor_section.gd")
```
Update:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection,
               DecorationsSection, DestructiblesSection, FloorSection]:
```

- [ ] **Step 4: Smoke test**

1. Reload editor, click CEO, then Gym.
2. Expect `💥 Destructibles` list (may be small or empty — OK).
3. Expect `🟦 Floor / Tiles` with link to the respective `*_floor.gd`.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): DestructiblesSection + FloorSection"
```

---

#### Task 14: SoundtrackSection

Two side-by-side panels (arena tracks, boss tracks). Each track row: ▶ · name · length · ✕ · ≡ (reorder). `+ add track` button. In-editor audio preview player.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `SoundtrackSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd`
```gdscript
#### SoundtrackSection — two lists: arena tracks, boss tracks.
#### Previews use a local AudioStreamPlayer (editor-side only).
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

var _vbox: VBoxContainer
var _preview_player: AudioStreamPlayer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)

    _preview_player = AudioStreamPlayer.new()
    add_child(_preview_player)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "🎵 Soundtrack"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var bd = view.get("data")
    if bd == null:
        return

    var split := HBoxContainer.new()
    split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.add_child(split)

    split.add_child(_build_track_column("Arena Tracks", bd, "arena_tracks"))
    split.add_child(_build_track_column("Boss Tracks", bd, "boss_tracks"))


func _build_track_column(title: String, bd, prop_name: String) -> Control:
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    var title_lbl := Label.new()
    title_lbl.text = "%s (%d)" % [title, bd.get(prop_name).size()]
    col.add_child(title_lbl)

    var tracks: Array = bd.get(prop_name)
    for i in range(tracks.size()):
        col.add_child(_build_track_row(bd, prop_name, i, tracks[i]))

    var add_btn := Button.new()
    add_btn.text = "+ add track"
    add_btn.pressed.connect(func(): _open_add_dialog(bd, prop_name))
    col.add_child(add_btn)

    return col


func _build_track_row(bd, prop_name: String, idx: int, stream: AudioStream) -> Control:
    var row := HBoxContainer.new()
    var play_btn := Button.new()
    play_btn.text = "▶"
    play_btn.custom_minimum_size = Vector2(32, 0)
    play_btn.pressed.connect(func(): _play_preview(stream))
    row.add_child(play_btn)

    var name_lbl := Label.new()
    var path := _stream_path(stream)
    name_lbl.text = _shorten(path.get_file())
    name_lbl.custom_minimum_size.x = 200
    row.add_child(name_lbl)

    var len_lbl := Label.new()
    len_lbl.text = "%.0fs" % (stream.get_length() if stream else 0.0)
    len_lbl.custom_minimum_size.x = 48
    row.add_child(len_lbl)

    var del_btn := Button.new()
    del_btn.text = "✕"
    del_btn.pressed.connect(func(): _remove_track(bd, prop_name, idx))
    row.add_child(del_btn)

    var up_btn := Button.new()
    up_btn.text = "↑"
    up_btn.disabled = idx == 0
    up_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx - 1))
    row.add_child(up_btn)

    var down_btn := Button.new()
    down_btn.text = "↓"
    down_btn.disabled = idx >= bd.get(prop_name).size() - 1
    down_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx + 1))
    row.add_child(down_btn)

    return row


func _shorten(fname: String) -> String:
    var stripped := fname.replace("ClawMachineGames - ", "").replace("MMC OST - ", "").replace(".mp3", "")
    if stripped.length() > 40:
        stripped = stripped.substr(0, 37) + "…"
    return stripped


func _stream_path(stream: AudioStream) -> String:
    return stream.resource_path if stream else ""


func _play_preview(stream: AudioStream) -> void:
    _preview_player.stop()
    _preview_player.stream = stream
    _preview_player.play()


func _remove_track(bd, prop_name: String, idx: int) -> void:
    var arr: Array = bd.get(prop_name)
    arr.remove_at(idx)
    bd.set(prop_name, arr)
    _persist(bd)
    _rebuild()


func _reorder(bd, prop_name: String, from_idx: int, to_idx: int) -> void:
    var arr: Array = bd.get(prop_name)
    if to_idx < 0 or to_idx >= arr.size():
        return
    var tmp = arr[from_idx]
    arr[from_idx] = arr[to_idx]
    arr[to_idx] = tmp
    bd.set(prop_name, arr)
    _persist(bd)
    _rebuild()


func _open_add_dialog(bd, prop_name: String) -> void:
    var dlg := EditorFileDialog.new()
    dlg.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILES
    dlg.access = EditorFileDialog.ACCESS_RESOURCES
    dlg.current_dir = "res://assets/music/"
    dlg.filters = PackedStringArray(["*.mp3 ; MP3", "*.ogg ; OGG", "*.wav ; WAV"])
    dlg.files_selected.connect(func(paths: PackedStringArray):
        var arr: Array = bd.get(prop_name)
        for p in paths:
            var s: AudioStream = load(p)
            if s != null:
                arr.append(s)
        bd.set(prop_name, arr)
        _persist(bd)
        _rebuild()
        dlg.queue_free())
    dlg.canceled.connect(func(): dlg.queue_free())
    EditorInterface.get_base_control().add_child(dlg)
    dlg.popup_centered_ratio(0.7)


func _persist(bd) -> void:
    SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
const SoundtrackSection := preload("res://addons/biome_dashboard/ui/sections/soundtrack_section.gd")
```
Update sections loop — insert SoundtrackSection between Destructibles and Floor:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection,
               DecorationsSection, DestructiblesSection,
               SoundtrackSection, FloorSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click Gym.
2. Expect `🎵 Soundtrack` section with two columns, empty to start.
3. Click `+ add track` under Arena Tracks → file picker opens in `res://assets/music/`.
4. Select 2 mp3s → they appear in the list with name + length.
5. Click ▶ on one → audio plays in editor.
6. Click ✕ → row removed.
7. Use ↑/↓ → order changes.
8. Close and reopen editor — tracks persist.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): SoundtrackSection with preview + add/remove/reorder"
```

---

#### Task 15: Asset Picker (reusable dialog)

One `AssetPicker` class that drives `+ assign enemy`, `+ assign decoration`, and `+ assign destructible`. Enables L2 assignment in the EnemiesSection / DecorationsSection / DestructiblesSection by adding handler buttons.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/pickers/asset_picker.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd` (add button + wire)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd` (add button + wire)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd` (add button + wire)

- [ ] **Step 1: Implement `AssetPicker`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/pickers/asset_picker.gd`
```gdscript
#### AssetPicker — generic single-select dialog for enemies/decorations/destructibles.
#### Emits `asset_selected(id: String)` when user picks one.
@tool
class_name BiomeDashboardAssetPicker
extends AcceptDialog

signal asset_selected(id: String)

var _candidates: Array[String] = []
var _filter_edit: LineEdit
var _list: ItemList


func _ready() -> void:
    title = "Select asset"
    min_size = Vector2(400, 420)

    var v := VBoxContainer.new()
    add_child(v)

    _filter_edit = LineEdit.new()
    _filter_edit.placeholder_text = "Search…"
    _filter_edit.text_changed.connect(_on_filter_changed)
    v.add_child(_filter_edit)

    _list = ItemList.new()
    _list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _list.item_activated.connect(_on_item_activated)
    v.add_child(_list)

    get_ok_button().pressed.connect(_on_ok)


func set_candidates(ids: Array[String]) -> void:
    _candidates = ids
    _refresh_list("")


func _refresh_list(filter: String) -> void:
    _list.clear()
    var needle := filter.to_lower()
    for id in _candidates:
        if needle == "" or id.to_lower().find(needle) >= 0:
            _list.add_item(id)


func _on_filter_changed(text: String) -> void:
    _refresh_list(text)


func _on_item_activated(idx: int) -> void:
    asset_selected.emit(_list.get_item_text(idx))
    hide()


func _on_ok() -> void:
    var sel := _list.get_selected_items()
    if sel.size() > 0:
        asset_selected.emit(_list.get_item_text(sel[0]))
```

- [ ] **Step 2: Wire `+ assign` in `EnemiesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
Add preload and extend `_rebuild()` to put a `+ assign` button above the table:
```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

In `_rebuild()`, BEFORE the `for id in ids:` loop, insert:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign enemy"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

And add these handlers at the bottom of the script:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var existing := _resolve_enemy_ids()
    var all: Array[String] = []
    for k in root.repository.enemy_catalog.keys():
        var s := String(k)
        if not existing.has(s):
            all.append(s)
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_enemy_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_enemy_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_enemy_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_enemy_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 3: Wire `+ assign` in `DecorationsSection`**

Apply the same pattern to `decorations_section.gd`. Above the grid in `_rebuild()`, add a button row with `+ assign decoration`. On click, show picker with all decorations not already in this biome. On select, append to `bd.extra_decoration_ids`, save, rebuild.

Key code additions in `decorations_section.gd` (add to imports and inside `_ready` add a button above the grid; wire handler analogous to enemies section above).

```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

Add in `_ready()` BEFORE `_grid = GridContainer.new()`:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign decoration"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

Handlers at bottom:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var existing := _resolve_decoration_ids()
    var all: Array[String] = []
    for k in root.repository.decoration_catalog.keys():
        var s := String(k)
        if not existing.has(s):
            all.append(s)
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_deco_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_deco_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_decoration_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_decoration_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 4: Wire `+ assign` in `DestructiblesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
Same pattern — add preloads, button in `_rebuild()` after heading, handlers at bottom:

```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

Insert in `_rebuild()` right after the `heading` label is added:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign destructible"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

At bottom:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var bd = view.get("data")
    var existing_arr: Array[String] = []
    var cat: Dictionary = root.repository.destructible_catalog
    for k in cat.keys():
        existing_arr.append(String(k))
    if bd:
        for x in bd.extra_destructible_ids:
            if not existing_arr.has(String(x)):
                existing_arr.append(String(x))
    var all: Array[String] = []
    for k in cat.keys():
        if not existing_arr.has(String(k)):
            all.append(String(k))
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_destructible_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_destructible_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_destructible_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_destructible_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 5: Smoke test**

1. Reload editor, click CEO.
2. Click `+ assign enemy` → picker with all non-CEO enemies opens.
3. Search for `gy_`, double-click `gy_cardio_zombie`.
4. Zombie appears in CEO's enemy list.
5. Restart editor → persistent.
6. Repeat for decorations and destructibles.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/pickers/ \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd
git commit -m "feat(biome_dashboard): AssetPicker + assign for enemies/decorations/destructibles"
```

---

#### Task 16: Metadata Edit Modal (generic)

One reusable modal that handles editing `EnemyMetadata`, `BossMetadata`, and `ObjectMetadata`. Sections wire `⋯` / card-click to open it.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/modals/metadata_edit_modal.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`

- [ ] **Step 1: Implement `MetadataEditModal`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/modals/metadata_edit_modal.gd`
```gdscript
#### MetadataEditModal — generic editor for any sidecar Resource with @export properties.
#### Auto-introspects the resource and renders appropriate controls per property type.
@tool
class_name BiomeDashboardMetadataEditModal
extends AcceptDialog

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

signal saved(resource: Resource)

var _resource: Resource
var _save_path: String
var _vbox: VBoxContainer
var _fields: Dictionary = {}  # prop_name -> Control


func _ready() -> void:
    title = "Edit Metadata"
    min_size = Vector2(480, 420)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(460, 380)
    add_child(scroll)
    _vbox = VBoxContainer.new()
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(_vbox)
    get_ok_button().pressed.connect(_on_save)


func configure(resource: Resource, save_path: String) -> void:
    _resource = resource
    _save_path = save_path
    _build_fields()


func _build_fields() -> void:
    for c in _vbox.get_children():
        c.queue_free()
    _fields.clear()

    for prop in _resource.get_property_list():
        if prop.usage & PROPERTY_USAGE_EDITOR == 0:
            continue
        if prop.name.begins_with("_") or prop.name in ["resource_local_to_scene", "resource_name", "resource_path", "script"]:
            continue
        _vbox.add_child(_build_field(prop))


func _build_field(prop: Dictionary) -> Control:
    var row := HBoxContainer.new()
    var lbl := Label.new()
    lbl.text = prop.name
    lbl.custom_minimum_size.x = 140
    row.add_child(lbl)

    var value = _resource.get(prop.name)
    var control: Control

    match prop.type:
        TYPE_STRING, TYPE_STRING_NAME:
            var edit := LineEdit.new()
            edit.text = String(value)
            edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            control = edit
        TYPE_INT:
            if prop.hint == PROPERTY_HINT_ENUM:
                var opt := OptionButton.new()
                var options := String(prop.hint_string).split(",")
                for o in options:
                    opt.add_item(o)
                opt.selected = int(value)
                control = opt
            else:
                var spin := SpinBox.new()
                spin.value = int(value)
                control = spin
        TYPE_PACKED_STRING_ARRAY:
            var edit := LineEdit.new()
            edit.text = ", ".join(value)
            edit.placeholder_text = "comma-separated"
            edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            control = edit
        _:
            var lbl2 := Label.new()
            lbl2.text = "(%s — read-only)" % type_string(prop.type)
            control = lbl2

    row.add_child(control)
    _fields[prop.name] = control
    return row


func _on_save() -> void:
    for prop_name in _fields.keys():
        var ctrl = _fields[prop_name]
        var prop_type := typeof(_resource.get(prop_name))
        if ctrl is LineEdit:
            if prop_type == TYPE_PACKED_STRING_ARRAY:
                var parts = (ctrl as LineEdit).text.split(",", false)
                var trimmed := PackedStringArray()
                for p in parts:
                    var t := String(p).strip_edges()
                    if t != "":
                        trimmed.append(t)
                _resource.set(prop_name, trimmed)
            elif prop_type == TYPE_STRING_NAME:
                _resource.set(prop_name, StringName((ctrl as LineEdit).text))
            else:
                _resource.set(prop_name, (ctrl as LineEdit).text)
        elif ctrl is OptionButton:
            _resource.set(prop_name, (ctrl as OptionButton).selected)
        elif ctrl is SpinBox:
            _resource.set(prop_name, int((ctrl as SpinBox).value))
    SidecarLoader.save(_resource, _save_path)
    saved.emit(_resource)
```

- [ ] **Step 2: Wire in `EnemiesSection`** — clickable row opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

Modify `_build_enemy_row()` to make the row clickable via `gui_input`:
Replace the function body with:
```gdscript
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_STOP
    row.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_enemy_row_clicked(id))

    row.add_child(_cell_text(id, Color.WHITE, 200))
    row.add_child(_cell_text(COMBAT_LABELS[combat], COMBAT_COLORS[combat], 90))
    row.add_child(_cell_text(SIZE_LABELS[size_i], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(TIER_LABELS[tier], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(", ".join(tags), Color(0.5, 0.55, 0.65), 300))
    return row
```

Add handler at bottom:
```gdscript
func _on_enemy_row_clicked(id: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.enemy_catalog.get(id, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/enemies/%s.tres" % id)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()
```

- [ ] **Step 3: Wire in `BossesSection`** — clickable card opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

In `_build_boss_card()`, add an "Edit Metadata" button below the phase labels:
```gdscript
    var edit_btn := Button.new()
    edit_btn.text = "Edit Metadata"
    edit_btn.pressed.connect(func(): _open_edit_modal(boss_key))
    inner.add_child(edit_btn)
```

Handler:
```gdscript
func _open_edit_modal(boss_key: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.boss_catalog.get(boss_key, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/bosses/%s.tres" % boss_key)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 4: Wire in `DecorationsSection`** — clickable tile opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

In `_build_tile()`, keep `PanelContainer` (so children layout correctly) but make it clickable with `gui_input`:
```gdscript
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(96, 96)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _open_edit_modal(id))
```

Handler at bottom:
```gdscript
func _open_edit_modal(id: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.decoration_catalog.get(id, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/objects/%s.tres" % id)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()
```

- [ ] **Step 5: Smoke test**

1. Reload editor, click CEO.
2. Click an enemy row → modal opens with combat / size / tier / tags fields.
3. Change combat to `ranged`, tags to `fast, elite`. Click OK.
4. Table now shows updated row (orange `ranged` color, tag text).
5. Restart editor — persists.
6. Same for a boss card and a decoration tile.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/modals/ \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd
git commit -m "feat(biome_dashboard): generic MetadataEditModal + wire into enemies/bosses/decorations"
```

---

#### Task 17: Game Integration — `WaveArenaMain._apply_biome_data()`

Adds a helper to the base class that loads the biome's `BiomeData.tres` and assigns `arena_tracks` / `boss_tracks` to `MusicManager`. Each of the 9 arena-main subclasses gains a one-line call in `_ready()`.

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`
- Modify: 9 × `meat-machine-cycle/scripts/rooms/*_arena_main.gd`

- [ ] **Step 1: Add helper to `WaveArenaMain`**

Path: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`
Find the `## ─── Subklasse-Hooks ───` line. Immediately above it, insert:
```gdscript
#### Load BiomeData sidecar for this arena and push tracks to MusicManager.
#### Subklassen sollten das in _ready() aufrufen, bevor sie ihr eigenes Setup machen.
func _apply_biome_data(biome_id: StringName) -> void:
    var path := "res://data/biome_dashboard/biomes/%s.tres" % String(biome_id)
    if not ResourceLoader.exists(path):
        push_warning("[WaveArenaMain] BiomeData missing for %s — MusicManager not configured." % biome_id)
        return
    var bd = ResourceLoader.load(path)
    if bd == null:
        return
    MusicManager.arena_tracks = bd.arena_tracks.duplicate()
    MusicManager.boss_tracks = bd.boss_tracks.duplicate()
```

- [ ] **Step 2: Add one-line call to each `*_arena_main.gd`**

For each of the following files, find the `_ready()` function (or add one that calls `super._ready()` if none exists) and insert `_apply_biome_data(&"<biome_id>")` as its first line. The biome_id matches the filename prefix.

Files and biome_ids:
- `ceo_arena_main.gd`           → `&"ceo"`
- `cloud_arena_main.gd`         → `&"cloud"`
- `fleshtek_arena_main.gd`      → `&"fleshtek"`
- `fleshtek_outpost_arena_main.gd` → `&"fleshtek_outpost"`
- `gym_arena_main.gd`           → `&"gym"`
- `kantine_arena_main.gd`       → `&"kantine"`
- `recycling_arena_main.gd`     → `&"recycling"`
- `server_biome_arena_main.gd`  → `&"server_biome"`
- `wave_arena_main.gd` — **SKIP** (parent class, no biome)

For each file, the pattern is:
```gdscript
func _ready() -> void:
    _apply_biome_data(&"<biome_id>")
    super._ready()
    # existing code below...
```

If the file does NOT override `_ready()`, override it:
```gdscript
func _ready() -> void:
    _apply_biome_data(&"<biome_id>")
    super._ready()
```

- [ ] **Step 3: Test the music plumbing manually**

1. Open Godot editor, run Biome Dashboard.
2. Click Gym → Soundtrack → add 1 arena track + 1 boss track, save.
3. Close dashboard, run the game, enter Gym arena.
4. Expect arena music plays (background). Once the first boss spawns, expect the boss track crossfades in (already wired via existing `MusicManager.play_boss()` calls in the arena).
5. Check Output log — no "BiomeData missing" warnings for Gym.

- [ ] **Step 4: Syntax check the full project**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only scripts/rooms/
```
Expected: no errors.

- [ ] **Step 5: Re-run all tests**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/wave_arena_main.gd \
        meat-machine-cycle/scripts/rooms/ceo_arena_main.gd \
        meat-machine-cycle/scripts/rooms/cloud_arena_main.gd \
        meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd \
        meat-machine-cycle/scripts/rooms/fleshtek_outpost_arena_main.gd \
        meat-machine-cycle/scripts/rooms/gym_arena_main.gd \
        meat-machine-cycle/scripts/rooms/kantine_arena_main.gd \
        meat-machine-cycle/scripts/rooms/recycling_arena_main.gd \
        meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd
git commit -m "feat(biome_dashboard): WaveArenaMain._apply_biome_data pushes tracks to MusicManager"
```

---

#### Acceptance Criteria (mirrors spec §9)

After Task 17, verify by hand:

1. ✅ Plugin installs and enables cleanly.
2. ✅ "Biome Dashboard" appears as a Main-Screen tab.
3. ✅ All 9 biomes render in sidebar with name + tier.
4. ✅ Selecting a biome renders header + bosses + enemies + decorations + destructibles + soundtrack + floor sections.
5. ✅ L1 tagging works for enemies / bosses / objects; survives editor restart.
6. ✅ L2 assign works (extras appear; stored in sidecar); disabled-list works on the dashboard. Game-side spawn-pool consumption is explicit v1.1 per spec.
7. ✅ Soundtrack: add, reorder, preview, remove, persist, and `MusicManager` gets tracks at runtime.
8. ✅ Every `.gd` / `.tscn` link opens in the editor.
9. ✅ `godot --headless --check-only addons/biome_dashboard/` passes.
10. ✅ Test runner: `PASS 18 / FAIL 0`.

---

#### Known Follow-Ups (v1.1)

- Consume `extra_enemy_ids` / `disabled_enemy_ids` in `WaveArenaMain._spawn_enemy()` so the L2 assignment actually spawns enemies in-game.
- Consume `extra_decoration_ids` / `disabled_decoration_ids` in `ArenaRoomDecorator`.
- Tag-based filter & free-text search on the enemies table.
- Thumbnail for `<biome>_floor.gd` atlas preview when detectable.

### expansion plan v1.0

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/expansion_plan_v1.0.md`

</details>

﻿# MEAT MACHINE CYCLE — Expansion Plan

> **Version:** 1.0
> **Stand:** 2026-03-06
> **Status:** Planung (nicht MVP-Scope)
> **Bezug:** GDD v2.1 — Ergänzung für Post-MVP und Content-Erweiterungen

---

#### Inhaltsverzeichnis

1. [Weltexpansion — Neue Biome](#1-weltexpansion--neue-biome)
2. [Neue Event-Räume](#2-neue-event-räume)
3. [Neue Safe-Zone-NPCs](#3-neue-safe-zone-npcs)
4. [Neue Charaktere](#4-neue-charaktere)
5. [Upgrade-System — Erweiterungen & Review](#5-upgrade-system--erweiterungen--review)
6. [Powerup-Icons — Asset-Strategie](#6-powerup-icons--asset-strategie)
7. [Implementierungs-Priorität](#7-implementierungs-priorität)

---

#### 1. Weltexpansion — Neue Biome

Die 4 MVP-Biome (Büro-Komplex → Server-Katakomben → Penthouse-Etage → Recycling-Anlage) erzählen eine vollständige Story. Post-MVP-Erweiterungen bauen darauf auf.

##### Biom 5 — "Die Außenstelle"

> *"Niemand hat seit 3 Jahren nach der Außenstelle gesehen. Aus gutem Grund."*

**Setting:** Verlassene MeatCorp-Außenstelle. FleshTek-Implantate ohne Wartung, organisch-technische Fusion, Verfall.
**Ästhetik:** FleshTek-Grün, Neon-Organisch, Kabelsalat, pulsierendes Fleisch an Wänden.
**Thema:** Was passiert, wenn billige Implantate zu lange ohne Wartung laufen — und anfangen, eigene Interessen zu entwickeln?

**Neue Gegner-Typen:**

| Gegner | Typ | Mechanik |
|--------|-----|----------|
| **Autonomer Arm** | Melee-Rusher | Abgetrennter Implantat-Arm, kriecht. Stirbt bei Tod des Körpers nicht mit. |
| **Biomasse-Blob** | Tank | Absorbiert die ersten 2 Treffer vollständig. Dann verwundbar. |
| **Revisions-Loop** | Support | Reanimiert einen toten Gegner pro Raum (1× pro Kampf). |

**Boss — "Der Betriebsrat":**

> *"Diese Kündigung entspricht nicht dem Tarifvertrag. Wir stimmen ab."*

- **Mechanik:** Kollektiv-Organismus aus 5 fusionierten Ex-Angestellten. Jedes "Mitglied" ist ein separater HP-Pool.
- **Kern-Regel:** Alle 5 Mitglieder müssen innerhalb von 15s getötet werden — sonst stimmt der Betriebsrat ab und reanimiert alle mit 40% HP.
- **Phase 2 (3 tot):** Überlebende fusionieren zu einem schnelleren, größeren Gegner.
- **Phase 3 (1 übrig):** Hält eine Rede. 5s Invulnerabilität. Spawnt 3 Autonome Arme.

---

##### Biom 6 — "Die Cloud" (NG+-Exklusiv)

> *"Du hast den Cycle übernommen. Herzlichen Glückwunsch. Jetzt lernst du, was das bedeutet."*

**Unlock:** Nur nach Ending "Den Cycle übernehmen" (GDD Sektion 10, Boss 4).
**Setting:** Physisch-abstrakter Server-Farm-Bunker. "Der Server" residiert hier. Keine Wände — nur Daten-Constructs und schwebende Plattformen.
**Thema:** NG+ Meta-Reflexion. Das Spiel weiß, dass es ein Spiel ist.

**Besondere Mechanik:** Der Spieler hat alle Meta-Upgrades aus vorherigen Runs. Schwierigkeit skaliert auf `boss_hp × 2.0`.

**Boss — "Dein Rekord":**

- Ghost-Boss = der eigene beste Run als Gegner. Kopiert den Charakter, die Upgrades, die Bewegungsmuster.
- Wenn kein Rekord vorhanden: Standardisierter "Durchschnitts-Spieler"-Ghost.
- Bei Sieg: True Ending.

---

#### 2. Neue Event-Räume

Passen alle in die bestehenden 4 MVP-Biome. Sortiert nach Implementierungsaufwand.

##### Formular 27B/6 (niedrig — Biom 1–2)

> *"Ohne ausgefülltes Formular darf ich Sie nicht durchlassen. Paragraph 3, Unterpunkt 7b."*

**Ablauf:** 3 Multiple-Choice-Fragen in Corporate-Speak. Jede Frage hat 1 richtige und 2 falsche Antworten.

| Ergebnis | Alle 3 richtig | 2 richtig | 1 richtig | 0 richtig |
|----------|---------------|-----------|-----------|-----------|
| Belohnung | Heal 30% HP | Heal 10% HP | Nichts | -15 Scrap "Bearbeitungsgebühr" |

**Implementierungsaufwand:** Gering. Nur Dialog-System + 3 vordefinierte Fragen.

---

##### Whistleblower (mittel — Biom 2–3)

> *"Ich weiß, wer Sie sind. Ich weiß auch, wo die Notausgänge sind. Und ich bin... verhandelbar."*

**Ablauf:** Gegner bietet an, für dich zu kämpfen.
**Kosten:** 20 Scrap.
**Bedingungen:** Ally kämpft 15s aktiv. Nach 15s Verrat: Ally greift den Spieler an (50% HP verbleibend, volles Damage).

**Design-Ziel:** Erzeugt Tension. "Vertraue ich dem NPC?" + Timing-Entscheidung.

---

##### Betriebsausflug (niedrig — alle Biome)

> *"Heute fällt ausnahmsweise kein Produktivitätszwang an. Anwesenheit ist natürlich trotzdem verpflichtend."*

**Ablauf:** Alle Gegner im Raum "tanzen" für 5s (keine Angriffe, verlangsamt). Danach normaler Kampf.
**Designziel:** Gibt dem Spieler einen sicheren Ramp-up. Humoristisch.

---

##### Gehaltsverhandlung (mittel — Biom 2–4)

> *"Wir haben Ihren Antrag auf Gehaltserhöhung geprüft. Wir haben einen Gegenvorschlag."*

**Ablauf:** Wette.
- Zahle X Scrap (skaliert: Biom 1 = 10, Biom 4 = 40).
- Kämpfe allein gegen 1 Elite (kein Fallback, kein Escape).
- Sieg: 3× Scrap zurück + Rare-Upgrade-Drop.
- Niederlage: Scrap weg, normaler Tod möglich.

---

##### Die Papierlose (selten — Biom 3–4)

> *"Ich existiere laut System nicht. Das bedeutet, ich darf auch nicht erschossen werden. Buchstäblich."*

**Ablauf:** Untergrund-Kontakt aus "Recycling"-Fraktion gibt immer ein GLITCH-Upgrade (mindestens EPIC).
**Kosten:** Nächster Shop-Raum in diesem Biom kostet +50%.
**Erscheinungsrate:** 10% in Räumen 5–8.

---

#### 3. Neue Safe-Zone-NPCs

Bestehende Safe Zones sind funktional aber leer. Drei NPCs die Story + mechanischen Mehrwert bringen.

##### Hanna aus der Buchhaltung

> *"Ich rechne das kurz nach. ...Nein, das ergibt keinen Sinn. Aber ich schreib's trotzdem auf."*

**Funktion:** Tauscht Scrap gegen Upgrade-Rerolls.
**Rate:** 10 Scrap = 1 Reroll bei der nächsten Upgrade-Selection.
**Limit:** Max 3 Rerolls pro Run.

---

##### Der Papierlose #7

> *"(flüstert) Ich kann Ihnen sagen, was als nächstes kommt. Für einen fairen Preis."*

**Funktion:** Informant. Zeigt einen Boss-Angriff oder eine Boss-Mechanik als Text-Beschreibung.
**Kosten:** 15 Scrap.
**Wert:** Crucial für erste Runs, wertlos für Veteranen — natürliches Power-Scaling.

---

##### Der Kiosk-Automat

> *"Snacks. Schmerzmittel. Granaten. MeatCorp™ versorgt Sie ganzheitlich."*

**Funktion:** Verkauft Single-Use-Items.

| Item | Kosten | Effekt |
|------|--------|--------|
| Büro-Granate | 8 Scrap | AoE-Explosion, 40 Damage, 100px Radius |
| Einweg-Schild | 12 Scrap | Absorbiert nächste 3 Treffer |
| Koffein-Injektion | 5 Scrap | +50% Move Speed für 30s |
| Überstunden-Pille | 15 Scrap | +40% Damage für 1 Raum |

---

#### 4. Neue Charaktere

##### Design-Prinzip

Bestehende Chars decken ab: Allrounder (Klaus), Chaos (Roxy), Glass Cannon (Unit-404), Tank (Dr. Fleisch). Neue Chars füllen andere Spielstile.

---

##### Char 5 — Ingrid, Die Teamleiterin

**Unlock:** 10 Runs abschließen (egal ob Sieg oder Tod)

> *"Hat nie einen Gegner getroffen. Aber ihre Untergebenen haben es getan. Das zählt doch, oder?"*

| Stat | Wert |
|------|------|
| HP | 70 |
| Move Speed | 310 px/s |
| Base Damage | 6 |
| Crit Chance | 8% |
| Crit Multiplier | 1.5× |
| Armor | 3 |
| Dodge Chance | 5% |

**Startwaffe:** "Meeting-Protokoll"
Beschwört alle 4s einen Cubicle-Drone als Ally (max 2 gleichzeitig). Drone stirbt nach 15s oder bei Raumwechsel.

**Passive — "Delegation":**
- Ingrid selbst: -30% Damage
- Alle Allies: +50% Damage
- Jeder Kill eines Allies: Ingrid +1 HP

**Playstyle:** Minion-Master. Upgrade-Wahl beeinflusst Ally-Stats.
**Bevorzugte Tags:** FLESH (Ally-Sustain), CHROME (Ally-Schilde)
**Synergiert mit:** FLESH 3er-Synergie (Ally-Kills triggern Heal), VOLT Kabellose Übertragung

**Warum ins Spiel:** Einziger Char mit Ally-Mechaniken. Komplett anderer Spielrhythmus — positionieren, schützen, delegieren.

---

##### Char 6 — Kosta, Der Praktikant

**Unlock:** 3 verschiedene Charaktere gespielt

> *"Unbezahltes Praktikum. 'Wertvolle Erfahrung.' Er hat noch nicht gecheckt, dass die Waffe scharf ist."*

| Stat | Wert |
|------|------|
| HP | 90 |
| Move Speed | 320 px/s |
| Base Damage | 12 |
| Crit Chance | 15% |
| Crit Multiplier | 2.0× |
| Armor | 1 |
| Dodge Chance | 10% |

**Startwaffe:** Improvised Pen-Knife (Melee, hohes Damage, kurze Range)

**Passive — "Unwissenheit schützt":**
- Status-Effekte auf Kosta dauern 40% kürzer
- Boss-Telegraph-Indikatoren (Aufleuchten vor Angriffen) sind für Kosta unsichtbar

**Playstyle:** High-Risk Reflex-Check. Belohnt Spieler die Boss-Patterns auswendig kennen. Schlechte Wahl für Anfänger.
**Bevorzugte Tags:** NERVE, GLITCH
**Synergiert mit:** GLITCH "Glass Cannon Chip" (er stirbt eh schnell), NERVE Speed-Build

**Warum ins Spiel:** "Speedrun-Char" für Veteranen. Perfekte Satire — naiv und gefährlich.

---

#### 5. Upgrade-System — Erweiterungen & Review

##### Review bestehender 5 Upgrades

| Upgrade | Tag | Implementierungsstatus | Problem |
|---------|-----|----------------------|---------|
| Biohazard Spitter | FLESH | Stub — nur +5 HP | Heal-on-walk-over fehlt, braucht effect_script |
| Koffein-Implantat | NERVE | Teilweise — Speed ok | -10% Accuracy nicht implementiert |
| Discount-Panzerung | CHROME | Teilweise — Armor ok | "5% Chance abfällt"-Malus fehlt |
| Rage-Compiler | NERVE | Stub — flacher Bonus | Per-Kill-Stacking fehlt |
| Spam-Filter | VOLT | Stub — leere stats {} | Projektil-Ignoranz komplett nicht implementiert |

**Schlussfolgerung:** Die `effect_script`-Pipeline ist die Voraussetzung für alle Spezialeffekte. Ohne sie sind 4 von 5 Upgrades funktional unvollständig.

---

##### Neue Upgrades — vollständiger Katalog

###### FLESH (fehlende 2)

| Name | Effekt | Flavor | Rarity |
|------|--------|--------|--------|
| **Redundante Organe** | Erster Kill pro Raum: +5 HP | *"MeatCorp™ empfiehlt: immer Backup-Nieren mitführen."* | COMMON |
| **Burnout-Protokoll** | Unter 25% HP: Kills heilen 8 HP | *"Wenn man eh nix zu verlieren hat."* | RARE |

###### CHROME (fehlende 2)

| Name | Effekt | Flavor | Rarity |
|------|--------|--------|--------|
| **Amortisierte Verluste** | Jeder Treffer erhalten: +2 Armor für 5s (max 3 stacks) | *"Schmerz ist ein lernbarer Prozess."* | COMMON |
| **Bürokratie-Schild** | 1×/Raum: tödlicher Hit → Block + 3s Stun Angreifer | *"Antrag auf Schadenszufügung abgelehnt."* | RARE |

*(Terms & Conditions bereits in GDD dokumentiert — nur implementieren)*

###### NERVE (fehlende 2)

| Name | Effekt | Flavor | Rarity |
|------|--------|--------|--------|
| **Überstunden-Adrenalin** | Nach jedem Raum-Clear: +5% Move Speed für 30s | *"Der 14. Kaffee heute."* | COMMON |
| **Präzisionsklinge** | +20% Crit Chance, Crit knockbackt Gegner | *"Kalkuliertes Risiko, Formular 12a."* | RARE |

*(Rubber Duck Debugging bereits in GDD — nur implementieren)*

###### VOLT (fehlende 2)

| Name | Effekt | Flavor | Rarity |
|------|--------|--------|--------|
| **Kondensatorkern** | Jeder 5. Angriff automatisch "Overclocked"-Status | *"Aufgeladen. Geladen. Zu geladen."* | COMMON |
| **Überlastungsschutz** | 3+ Gegner in 100px: +25% AoE-Damage | *"Sicherung raus, Schaden rein."* | RARE |

*(Kabellose Übertragung bereits in GDD — nur implementieren)*

###### GLITCH — Kompletter Pool (0 implementiert → 4 nötig)

| Name | Effekt | Flavor | Rarity |
|------|--------|--------|--------|
| **404 Not Found** | Jeder 4. Hit: 0 Damage ODER 4× Damage (50/50) | *"Verhalten wie dokumentiert."* | COMMON |
| **Stack Overflow** | 10. Kill im Raum: alle Gegner nehmen 50 Damage | *"Exception unhandled. Gegner unhandled."* | RARE |
| **Random Access Memory** | Bei Upgrade-Auswahl: +1 zufälliges Bonus-Upgrade | *"malloc succeeded. Somehow."* | EPIC |
| **Corrupted Save** | +80% Damage. 10% Chance/Raum: alle Upgrades 3s deaktiviert | *"Backup? Was ist ein Backup?"* | CURSED |

*(Alle 4 sind Neu-Implementierungen, da kein GLITCH-Upgrade im Code existiert)*

---

#### 6. Powerup-Icons — Asset-Strategie

##### Placeholder-Strategie (sofort umsetzbar)

Farbige Rechtecke nach Tag-Farbe. Keine Assets nötig, visuell konsistent:

| Tag | Farbe |
|-----|-------|
| FLESH | `#CC2222` (Rot) |
| CHROME | `#AAAAAA` (Silber) |
| NERVE | `#CCCC22` (Gelb) |
| VOLT | `#22CCCC` (Cyan) |
| GLITCH | `#CC22CC` (Magenta) |
| CURSED | `#220000` (Dunkelrot) |

##### Icon-Asset-Quellen (nach Phase)

**Phase 1 — Entwicklung:** Kenney.nl (CC0, kostenlos) als Basis. [kenney.nl/assets](https://kenney.nl/assets)

**Phase 2 — Alpha (15+ Upgrades):** Icon-Pack auf itch.io (~5–15€). Suchbegriff: "32x32 cyberpunk rpg icons" oder "pixel item icons roguelike".
Empfohlene Creators: Szadi Art, Cainos, Foozle (alle auf itch.io präsent).

**Phase 3 — Pre-Release:** Eigene Icons in Aseprite nach MMC-Palette (Lospec: [lospec.com/palette-list](https://lospec.com/palette-list)), oder Pixel-Art-Freelancer (~50–200€ für 30–50 Icons).

##### Icon-Spezifikationen für Aseprite

```
Größe:    32×32 px (konsistent mit Sprites)
Format:   PNG mit Transparenz
Stil:     Flat Icon, 3–4 Farben pro Icon, schwarze Outline (1px)
Palette:  MMC-Neon auf dunklem Grund
```

---

#### 7. Implementierungs-Priorität

| Prio | Task | Warum | Abhängigkeit |
|------|------|-------|-------------|
| **1** | Effect-Script-Pipeline in upgrade_manager.gd | Voraussetzung für alle Spezialeffekte | — |
| **2** | GLITCH-Pool (3 Upgrades: 404 Not Found, Stack Overflow, RAM) | Synergien komplett unspielbar ohne GLITCH | Pipeline |
| **3** | Restliche GDD-Upgrades vervollständigen (Biohazard fix, Rage-Compiler fix) | Bestehende Stubs reparieren | Pipeline |
| **4** | Tag-Farb-Placeholder für Upgrade-Icons | 0 Aufwand, visuell massiv besser | — |
| **5** | Ingrid (Char 5) implementieren | Neue Spielmechanik, frischer Content | — |
| **6** | Event-Raum "Formular 27B/6" | Bester Humor-Moment, wenig Code-Aufwand | Event-Room-System |
| **7** | Safe-Zone NPCs (3 Typen) | Story + mechanischer Mehrwert | Safe Zone vorhanden |
| **8** | Kosta (Char 6) | Veteran-Char, kein Rush | Ingrid zuerst |
| **9** | Biom 5 "Die Außenstelle" | Post-MVP, großer Aufwand | Alle 4 Biome stabil |
| **10** | Biom 6 "Die Cloud" (NG+) | Post-MVP, nach True Ending | Biom 5 + NG+-System |

### MMC Open Tasks — Prioritätenliste

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/MMC_Open_Tasks_2026-04-08.md`

</details>

**Stand:** 2026-04-08  
**Offen:** 211 Tasks (von 353 gesamt, 141 Done)  
**Session heute geschlossen:** 21 Tasks (12 Improvements + 9 Duplikate)

---

#### Legende

| Symbol | Aufwand | Bedeutung |
|--------|---------|-----------|
| 🟢 | easy | < 30 min, 1–5 Zeilen, lokale Änderung |
| 🟡 | mittel | 30–90 min, 1–2 Dateien, Tracing nötig |
| 🔴 | hoch | > 90 min, Architektur, mehrere Dateien |

---

#### TOP 10 — Sofort angehen

| # | ID | Titel | Aufwand | Kategorie | Implementierung |
|---|-----|-------|---------|-----------|-----------------|
| 1 | `421f2d5b` | `health_component.gd`: `set_hp_from_fraction` clamps min auf 1 HP statt 0 | 🟢 easy | BUG-CRIT | `maxi(1, ...)` → `maxi(0, ...)` in `set_hp_from_fraction()`; Ripple-Effekt prüfen ob `<= 0` checks downstream existieren |
| 2 | `1a6b7ecb` | `settings_manager.gd`: Resolution-Index Off-by-one → Array-OOB-Crash | 🟢 easy | BUG-CRIT | Bounds-Check vor Array-Zugriff: `index = clamp(index, 0, resolutions.size()-1)` |
| 3 | `9b3f3abe` | `kantine_bewertungs_bot`: `minf/maxf` vertauscht — bufft Spieler statt Feinde | 🟢 easy | BUG-CRIT | `minf(stat, cap)` ↔ `maxf(stat, floor)` swap; 1-Liner-Fix |
| 4 | `c9b1ef60` | `usb_granate_projectile`: Double-explode-Crash (kein Re-entry-Guard) | 🟢 easy | BUG-CRIT | `var _exploded := false` Flag in `_on_body_entered()`; `if _exploded: return` |
| 5 | `5dbfffed` | `ft_debugger`: Revive-Mechanik totes Code (Signal nicht verbunden) | 🟢 easy | BUG-CRIT | In `_ready()`: `health_component.died.connect(_on_revive)` o.ä. Signal korrekt connecten |
| 6 | `66294237` | `DamageNumber` zeigt Schaden ×100 statt echtem Wert | 🟢 easy | BUG-CRIT | Suche nach `* 100` oder `/ 0.01` in `damage_number.gd`; Skalierungsfaktor entfernen |
| 7 | `e07d31c2` | `enemy_base._flash_white` crasht wenn Sprite null | 🟢 easy | BUG-HIGH | `if not _sprite or not is_instance_valid(_sprite): return` als Guard |
| 8 | `ad6fa216` | `pause_menu`: Restart crasht wenn `selected_biome_scene` leer | 🟢 easy | BUG-HIGH | `if not selected_biome_scene or selected_biome_scene.is_empty(): return` |
| 9 | `319dff03` | Dash permanent deaktiviert — Core-Movement broken | 🟡 mittel | BUG-HIGH | `dash_enabled` Flag tracen: Wer setzt es auf `false` und resettet es nie? Suche `dash_enabled = false` im Codebase |
| 10 | `b34fd106` | `magnet_area`: Group-Scan alle 0.15s statt `area_entered`-Signal | 🟢 easy | PERF-HIGH | `_process`/`_timer` durch `Area2D.area_entered` + `area_exited` Signals ersetzen; lokale Liste pflegen |

---

#### Tier A — Crashes & Game-Breaking (nach Top 10)

| ID | Titel | Aufwand | Impl-Vorschlag |
|----|-------|---------|----------------|
| `886bb2c2` | `ceo_mech.gd`: Null-Deref wenn Projectile-Preload fehlschlägt | 🟢 easy | `if not _projectile_scene: push_error(...); return` vor Instantiate |
| `c1e2c805` | `ds_integritaet`: Inkonsistentes Shield-Damage-Math-Modell | 🟡 mittel | Klären: additive oder multiplikative Reduktion? Einheitlich auf `damage * (1.0 - shield_pct)` |
| `5e86f8fa` | `projectile.gd`: Deferred Zone-Spawn kann lautlos fehlschlagen | 🟢 easy | Nach `call_deferred` ein `is_instance_valid` Check; oder `await get_tree().process_frame` + sync spawn |
| `1df8b95c` | `StatusEffectComponent._exit_tree()` truncated — Boni nie cleaned up | 🟡 mittel | `_exit_tree()` vervollständigen: alle aktiven `_active`-Effekte revertieren (speed, damage mult etc.) |
| `704c0f34` | `DsIntegritaet._on_died()` truncated — Shield-Removal incomplete | 🟢 easy | `_on_died()` vervollständigen: Shield-Node aus Tree entfernen, Signal disconnecten |
| `5e8d0711` | `main.gd` bootstrap ignoriert selected character + magnet | 🟡 mittel | Bootstrap-Flow prüfen: `GameManager.selected_character` wird nach Scene-Wechsel nicht übertragen |
| `879bae8d` | Wave-Arena: RunManager nicht initialisiert bei Startup | 🟡 mittel | In `wave_arena_main._ready()`: `RunManager.start_run()` o.ä. Guard hinzufügen |
| `197291e7` | `death_screen`: Golden Parachute Null-Deref auf RunManager | 🟢 easy | `if RunManager and RunManager.get("golden_parachute_active"):` Guard |

---

#### Tier B — BUG-HIGH (Funktional broken, kein Crash)

| ID | Titel | Aufwand | Impl-Vorschlag |
|----|-------|---------|----------------|
| `276eacba` | Arena-Transitions: XP aus Wave-Arenas geht verloren | 🟡 mittel | XP-State vor Transition sichern; `RunManager.pending_xp` oder ähnliches persistieren |
| `c9957878` | Kiosk-Buff-Items verändern Player-Stats nie | 🟡 mittel | Kiosk-Item-Handler: `player.apply_buff(item)` tatsächlich aufrufen; Signal-Chain prüfen |
| `41e0611e` | Restored Upgrades verlieren Unlock-Progression-State | 🟡 mittel | Bei Restore: `upgrade.unlocked = true` setzen; MetaProgression-Check bypassen für restore |
| `b98d42eb` | `status_effect_component`: Tween-Memory-Leak bei confused/glitch | 🟢 easy | Wie P-4 fix: `_confused_tween.kill()` vor jedem neuen Tween; Ref in Member-Var halten |
| `b9a2ae27` | Multiple Weapons: Unsafe type casts ohne Null-Checks | 🟢 easy | Alle `as WeaponXyz` ohne Guard → `if target is WeaponXyz:` vorher prüfen |
| `e20c2bf9` | `projectile.gd`: Pierce-Hit-Liste ohne `is_instance_valid` | 🟢 easy | `for node in _hit_list: if not is_instance_valid(node): _hit_list.erase(node)` |
| `b55e5144` | `run_manager`: `GameManager.selected_character` ohne Null-Check | 🟢 easy | `if GameManager and GameManager.selected_character:` Guard |
| `e0930de1` | `hud_controller`: `enemy.enemy_data` ohne Null-Check | 🟢 easy | `if enemy and enemy.get("enemy_data"):` Guard |
| `8a6d3aca` | `run_manager.gd`: Signals nie disconnected — Memory-Leak | 🟡 mittel | `_exit_tree()` ergänzen: alle `EventBus.*` Signal-Connections disconnecten |
| `b7732bbe` | `ceo_mech.gd`: Laser-Beams orphaned wenn Boss mid-telegraph stirbt | 🟡 mittel | In Boss-Death-Handler: alle aktiven Laser-Nodes `queue_free()` |
| `d0fee20e` | `hr_tribunal_boss.gd`: Unvalidierter Type-Cast zu TribunalMember | 🟢 easy | `if node is TribunalMember:` Check vor Cast |
| `dd0c186e` | `BiohazardSpitterEffect` feuert doppelt bei Enemy-Kill | 🟢 easy | Re-entry Flag; oder Signal-Connection-Guard mit `is_connected()` |
| `75b513c2` | `UniqueSystemMalfunction` feuert Overclocked-Explosions doppelt | 🟢 easy | Gleicher Ansatz wie `dd0c186e` |
| `9268833a` | `kantine_koch`: Super-Call mit falschem Parameter-Signature | 🟢 easy | `super(...)` Call-Signature mit Parent-Class abgleichen |
| `b48283d0` | `biome_select_controller`: Biome-Bild/Label-Mismatch | 🟡 mittel | Index-Zuordnung prüfen; Biome-Array-Order vs. Bild-Array-Order synchronisieren |
| `394fc5de` | Arena-Enemy-HP-Multiplier wird nach Spawn überschrieben | 🟡 mittel | HP-Scaling nach `add_child()` setzen, nicht davor; oder in `enemy._ready()` nochmal applyen |
| `414e4053` | `arena_main`: Enemy-Cap überschießt bei cached counts | 🟡 mittel | Cache invalidieren wenn Enemy stirbt; `EnemyQueryCache` für live-Count nutzen |

---

#### Tier C — Performance

| ID | Titel | Aufwand | Impl-Vorschlag |
|----|-------|---------|----------------|
| `02e679a4` | `room_decorator.gd`: 86% Density → 300+ Decos/Room | 🟡 mittel | `density` auf 0.4–0.5 cappen; oder LOD: nur sichtbare Tiles dekorieren |
| `53d1583d` | `SteamManager._process` läuft auch ohne Steam | 🟢 easy | `if not Steam.isInit(): set_process(false); return` in `_ready()` |
| `e4088466` | `EnemySpriteStatic._process` läuft jede Frame für Sprite-Flip | 🟢 easy | Flip nur bei Velocity-Änderung: Signal oder `move_direction` compare |
| `5aad397e` | `AllyDrone._update_target` scannt Enemies jede Frame | 🟡 mittel | Timer (0.2s) + `EnemyQueryCache` nutzen statt direktem Group-Scan |
| `14736b25` | Per-Frame-Alloc in `ft_revisions_loop.gd` | 🟢 easy | Analog zu weapon_base P-1: Array cachen, nicht jede Frame neu allocieren |
| `489d86b6` | `main.gd`: `get_node_or_null` in `_process` | 🟢 easy | `@onready var _hud := $HUD` oder in `_ready()` cachen; nie in `_process` |
| `2eeb4b78` | `arena_main`: HUD-Node-Ref nicht gecacht | 🟢 easy | `@onready var _hud` statt `find_child("HUD")` jede Iteration |
| `60fcf083` | `weapon_base.gd`: `_process` statt `_physics_process` | 🟡 mittel | Prüfen was in `_process` liegt und ob es in `_physics_process` gehört |
| `abbefbe8` | `EnemyQueryCache` Invalidierung fehlt | 🟡 mittel | Cache-Invalidierung bei Room-Wechsel / Enemy-Group-Changed Signal |

---

#### Tier D — UX-HIGH (Sichtbar, kein Crash)

| ID | Titel | Aufwand | Impl-Vorschlag |
|----|-------|---------|----------------|
| `41021283` | Button-Press-SFX fehlt auf allen Menu-Screens | 🟡 mittel | Zentraler `MenuSFX` Autoload; in `BaseButton.pressed` Signal global connecten |
| `d04474b6` | Kein Audio-Feedback auf Menu-Hover/Press | 🟡 mittel | Wie oben; `hover_sound` + `press_sound` in Button-Stylesheet |
| `df15e8dd` | Locked-Biome/Character-Click still rejected — kein Feedback | 🟢 easy | Bei locked click: kurzer Screen-Shake + "LOCKED"-Flash-Label |
| `a3a7cb05` | Kein HUD-Indikator für Player-Statuseffekte | 🔴 hoch | Player-StatusEffectComponent abfragen; HUD-Strip mit Icon+Duration-Bar bauen (analog enemy icons) |
| `9092c0ab` | Keine Gamepad-Prompts in irgendeinem UI-Screen | 🔴 hoch | `GamepadManager.input_method_changed` Signal → alle UI-Screens Icon-Swaps machen |
| `319dff03` | Dash permanent disabled | 🟡 mittel | Trace `dash_enabled` Lifecycle; wahrscheinlich in `_on_upgrade_collected` falsch gesetzt |
| `42e26761` | Upgrade-Selection ohne Audio-Feedback | 🟢 easy | `AudioStreamPlayer` in Upgrade-Card; `hover_sound.play()` in Hover-Handler |
| `edf34c17` | Death-Screen-Buttons unklar | 🟢 easy | Button-Labels zu "ERNEUT ANTRETEN" / "AUFGEBEN" präzisieren |
| `de72e032` | PauseMenu: Resume vs Quit visuell nicht unterscheidbar | 🟢 easy | Resume = primärer CTA (hell, groß), Quit = sekundär (grau, klein) |
| `80a54b05` | Boss-Bar: kein Entry-Animation | 🟢 easy | `create_tween()` in `_build_boss_bar()`: Scale-In von 0→1 + Slide von oben |

---

#### Tier E — Code-Qualität / Refactoring (Kein Bug, aber tech debt)

| ID | Titel | Aufwand | Impl-Vorschlag |
|----|-------|---------|----------------|
| `a7ffba72` | Signal-Leaks in `main.gd _ready()` | 🟢 easy | `is_connected()` Guards vor allen `EventBus.*connect()` calls |
| `e7d5ada6` | `upgrade_collected` Signal-Leak | 🟢 easy | In `_exit_tree()` disconnecten |
| `0b266ab2` | `character_controller.gd`: `upgrade_collected` nie disconnected | 🟢 easy | `_exit_tree()` ergänzen |
| `f93203cd` | `UpgradeManager.setup`: Duplicate-Connections möglich | 🟢 easy | `is_connected()` Guard |
| `15f349b3` | Color-Constants in 5+ UI-Dateien dupliziert | 🟡 mittel | Zentrales `UIColors` Resource oder Autoload; alle Files auf gemeinsame Quelle umstellen |
| `0968ca3a` | `RARITY_COLORS` in buff_panel + upgrade_selection dupliziert | 🟢 easy | Eine Quelle (z.B. `UpgradeData.RARITY_COLORS`); beide Files importieren |
| `97bdbe84` | `CHARACTERS`-Array hardcoded in mehreren Controllern | 🔴 hoch | `CharacterRegistry` Resource anlegen; alle Controller darauf zeigen lassen |
| `bf12a175` | HUD-Key-Hints hardcoded (`SHIFT/SPACE/Q`) | 🟡 mittel | `InputMap.action_get_events("dash")[0]` etc. zur Laufzeit lesen |
| `02f17b67` | Fehlendes `@onready` in `ceo_arena_main.gd` | 🟢 easy | `var _xyz` → `@onready var _xyz = $Path` |
| `92c3b37f` | Fehlendes `@onready` in `upgrade_selection_controller.gd` | 🟢 easy | Analog |
| `41070dc8` | Fehlendes `@onready` in `hit_overlay_vfx.gd` | 🟢 easy | Analog |
| `7570f106` | Potentielle Division by Zero in `weapon_base.gd` | 🟢 easy | `if fire_rate > 0.0:` Guard vor Divisor |
| `bf8ae7b6` | Boss-HP-Multiplier Skalierungsproblem | 🟡 mittel | Wann wird Multiplier angewendet? Vor oder nach `set_max_hp()`? Reihenfolge fixieren |
| `2455eec1` | Decorations werden bei Redraw neu gewürfelt | 🟡 mittel | Seed-basiertes RNG pro Room nutzen; `RandomNumberGenerator` mit Room-ID seeden |

---

#### Tier F — Content / Assets (Art-Abhängig)

Diese Tasks blockieren auf externe Deliverables (Sprites, Audio). Nicht in Code-Sessions angehen.

| Kategorie | Anzahl | Tasks |
|-----------|--------|-------|
| Biom 5 Art/Audio | 6 | `a152e610`, `80605fa1`, `0b024e44`, `656eed07`, `5a391ac4`, `27e9596a` |
| Biom 6 Art/VFX/Impl | 12 | `79f68469`–`9525547d` |
| Biom 7 Sprites/VFX/Impl/Audio | 18 | `1185b835`–`915bcd91` |
| Audio Vollabdeckung | 2 | `001c4b29`, `ac828fb0` |
| Steam / Marketing | 3 | `ee257a63`, `32d97a61`, `557f7c57` |

---

#### Tier G — Gameplay-Features (Design-Entscheidung nötig)

| ID | Titel | Aufwand | Notiz |
|----|-------|---------|-------|
| `41cd8a77` | Multiple Endings | 🔴 hoch | Design-Doc needed first |
| `e04f2d90` | NG+ System | 🔴 hoch | Nach Ending-Implementation |
| `29a4f558` | Schwarzmarkt-Shop | 🔴 hoch | Feature-Scope klären |
| `880c7f2d` | Lore Terminal Hub | 🔴 hoch | Content-Abhängig |
| `3af4b245` | Victory Screen Flow (5s Delay) | 🟡 mittel | `get_tree().create_timer(5.0)` + State-Machine anpassen |

---

#### Zusammenfassung nach Aufwand

| Aufwand | Anzahl Tasks (Tier A–D) |
|---------|-------------------------|
| 🟢 easy (< 30 min) | ~45 Tasks |
| 🟡 mittel (30–90 min) | ~25 Tasks |
| 🔴 hoch (> 90 min) | ~10 Tasks |

**Empfehlung für nächste Session:**  
Tier A komplett (8 Tasks = ~3h), dann `b98d42eb` + `b9a2ae27` + `e20c2bf9` als Quick-Sweep (alle easy, BUG-HIGH).  
Danach UX-Tier: `de72e032` + `42e26761` + `edf34c17` + `80a54b05` als UI-Polishing-Block.

### MMC — Level-Flow Implementierungsplan v1.0

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/level_flow_implementation_plan_v1.0.md`

</details>

> **Stand:** 2026-03-15
> **Bezug:** GDD §24, task-088 bis task-095
> **Autor:** Forge
> **Status:** Planung abgeschlossen — bereit zur Implementierung

---

#### Inhaltsverzeichnis

1. [Ziel & Scope](#1-ziel--scope)
2. [Ist-Zustand Analyse](#2-ist-zustand-analyse)
3. [Architektur-Entscheidungen](#3-architektur-entscheidungen)
4. [Modul-Übersicht](#4-modul-übersicht)
5. [Phase 1 — Foundation](#5-phase-1--foundation)
6. [Phase 2 — Flow-Wiring](#6-phase-2--flow-wiring)
7. [Phase 3 — Content](#7-phase-3--content)
8. [Phase 4 — Integration & Test](#8-phase-4--integration--test)
9. [Datei-Index](#9-datei-index)
10. [Abhängigkeitsgraph](#10-abhängigkeitsgraph)

---

#### 1. Ziel & Scope

##### Was wird implementiert

Den vollständigen **Schlauch-Run-Flow** aus GDD §24:

```
Run-Start → Arena 1 (Büro) → VictoryScreen [Inter-Arena]
→ EventRoom (Formular 27B/6) → Arena 2 (Server-Katakomben)
→ VictoryScreen [Final] → UnlockShop → Hauptmenü
```

##### Was NICHT in diesem Plan ist

- Arena 3 (Penthouse) — TBD, Slot reserviert
- Safe-Zone NPCs (task-017)
- Passives-System (task-076)
- Weitere Event-Räume (Whistleblower, Betriebsausflug etc.)
- Sprite-Fixes Ingrid/Dr. Fleisch (task-091, parallel)

---

#### 2. Ist-Zustand Analyse

##### Aktueller Flow (vor Implementierung)

```
Run-Start → main.tscn
  → DungeonGenerator: 4 Biome à 10 Räume
  → Nach Biom 4: _on_victory()
  → change_scene_to_file("victory_screen.tscn")
  → Retry → main.tscn (frischer Run)
```

##### Kritische Lücken

| Problem | Datei | Zeile |
|---------|-------|-------|
| `_show_event()` leer | `main.gd` | 199 |
| `_show_shop()` leer | `main.gd` | 196 |
| Kein `arena_index` | `run_manager.gd` | — |
| Kein `EVENT_ROOM` GameState | `game_manager.gd` | — |
| Kein `arena_complete` Signal | `event_bus.gd` | — |
| VictoryScreen ohne "Weiter"-Pfad | `victory_screen_controller.gd` | 60–70 |
| Player-State geht bei Scene-Change verloren | `main.gd` → `victory_screen.tscn` | — |

##### Was bereits funktioniert (nicht anfassen)

- `RunManager` als Autoload — Werte persistieren über Scene-Changes
- `GameManager.selected_character` — Charakter-Auswahl persistiert
- `DungeonGenerator` — unveraendert, wird pro Arena aufgerufen
- `RoomManager` — unveraendert
- Upgrade-Pipeline (`UpgradeManager`, `EventBus.upgrade_collected`)
- DeathScreen-Flow
- MetaProgression / MeatCoins

---

#### 3. Architektur-Entscheidungen

##### A. Kein neuer Autoload

**Entscheidung:** Kein `RunData`-Singleton, kein `ArenaSequencer`-Node.
**Grund:** RunManager ist bereits Autoload und persistiert über Scene-Changes.
Alle neuen Felder kommen direkt in RunManager.

##### B. Player-State-Persistenz via RunManager

**Entscheidung:** RunManager speichert `hp_fraction_on_exit` + `applied_upgrade_ids`.
Main.gd jeder Arena liest diese Werte in `_ready()` und stellt den Zustand wieder her.

**Flow:**
```
Arena 1 complete
  → RunManager.save_player_state(player)      # HP-Fraktion + Upgrade-IDs speichern
  → change_scene("victory_screen.tscn")
  [VictoryScreen: RunManager.advance_arena()]
  → change_scene("event_room.tscn")
  [EventRoom complete]
  → change_scene("main_server_room.tscn")     # Arena 2
  → main_server_room.gd._ready()
    → RunManager.arena_index == 1 → _restore_player_state()
```

##### C. VictoryScreen: ein Script, zwei Modi

**Entscheidung:** Kein separater Inter-Arena-Screen. Bestehende `victory_screen.tscn` bekommt
einen zweiten Modus via `RunManager.is_final_arena()`.

**Inter-Arena-Modus:** Stats + "Weiter zu Arena 2"-Button, keine MeatCoins.
**Final-Modus:** Stats + MeatCoins + Retry + Menu (unveraendert).

##### D. Server Room Arena als neue Haupt-Szene

**Entscheidung:** `main_server_room.tscn` + `server_room_main.gd` — mirrors die Struktur von
`main.tscn` + `main.gd`, aber mit horizontalem Kamera-Setup und Schlauch-Grenzen.
Kein Fork von main.gd — eigene Klasse die nur die Unterschiede implementiert.

##### E. Arena-Sequenz hardcoded in RunManager

```gdscript
const ARENA_SEQUENCE: Array[String] = [
    "res://scenes/main.tscn",                 # 0: Büro-Komplex
    "res://scenes/main_server_room.tscn",     # 1: Server-Katakomben
]
const EVENT_ROOM_SCENE: String = "res://scenes/rooms/event_room.tscn"
const FINAL_ARENA_INDEX: int = 1
```

Erweiterbar: für Arena 3 einfach Index 2 hinzufügen und `FINAL_ARENA_INDEX = 2`.

---

#### 4. Modul-Übersicht

| # | Modul | Task | Phase | Dateien |
|---|-------|------|-------|---------|
| M1 | RunManager Extension | task-092 | 1 | `run_manager.gd` |
| M2 | EventBus + GameState Extension | task-092 | 1 | `event_bus.gd`, `game_manager.gd` |
| M3 | main.gd Refactor | task-093 | 2 | `main.gd` |
| M4 | VictoryScreen Refactor | task-094 | 2 | `victory_screen_controller.gd`, `victory_screen.tscn` |
| M5 | EventRoom + Formular 27B/6 | task-089 | 3 | `event_room.tscn`, `event_room_controller.gd` |
| M6 | Server Room Arena | task-090 | 3 | `main_server_room.tscn`, `server_room_main.gd`, `server_room_floor.gd` |
| M7 | Integration Test | task-095 | 4 | — |

---

#### 5. Phase 1 — Foundation

##### M1: RunManager Extension (`scripts/core/run_manager.gd`)

**Neue Konstanten:**
```gdscript
const ARENA_SEQUENCE: Array[String] = [
    "res://scenes/main.tscn",
    "res://scenes/main_server_room.tscn",
]
const EVENT_ROOM_SCENE: String = "res://scenes/rooms/event_room.tscn"
const FINAL_ARENA_INDEX: int = 1
```

**Neue Variablen:**
```gdscript
var arena_index: int = 0
var hp_fraction_on_exit: float = 1.0
var applied_upgrade_ids: Array[StringName] = []
```

**Neue Methoden:**
```gdscript
func is_final_arena() -> bool:
    return arena_index >= FINAL_ARENA_INDEX

func get_next_arena_scene() -> String:
    var next := arena_index + 1
    if next < ARENA_SEQUENCE.size():
        return ARENA_SEQUENCE[next]
    return ARENA_SEQUENCE[FINAL_ARENA_INDEX]

func advance_arena() -> void:
    arena_index += 1
    biomes_completed = 0         # Biom-Zähler für neue Arena zurücksetzen
    current_room_index = 0

func save_player_state(player: Node) -> void:
    # HP-Fraktion speichern
    var hc: Node = player.get_node_or_null("HealthComponent")
    if hc and hc.has_method("get_hp_fraction"):
        hp_fraction_on_exit = hc.get_hp_fraction()
    else:
        hp_fraction_on_exit = 1.0

func record_upgrade(upgrade_id: StringName) -> void:
    if not applied_upgrade_ids.has(upgrade_id):
        applied_upgrade_ids.append(upgrade_id)
```

**Änderung in `start_run()`:**
```gdscript
func start_run() -> void:
    # ...bestehender Code...
    arena_index = 0
    hp_fraction_on_exit = 1.0
    applied_upgrade_ids.clear()
```

**Neue Signal-Verbindung in `_ready()`:**
```gdscript
if EventBus:
    EventBus.upgrade_collected.connect(_on_upgrade_collected)

func _on_upgrade_collected(upgrade_data: Resource) -> void:
    if upgrade_data.has_method("get") and upgrade_data.get("upgrade_id"):
        record_upgrade(upgrade_data.upgrade_id)
```

---

##### M2: EventBus + GameState Extension

**`scripts/core/event_bus.gd` — neue Signale:**
```gdscript
### ---- Level Flow ----
@warning_ignore("unused_signal")
signal arena_complete(arena_index: int)
@warning_ignore("unused_signal")
signal event_room_complete()
```

**`scripts/core/game_manager.gd` — GameState erweitern:**
```gdscript
enum GameState {
    MAIN_MENU,
    RUN_ACTIVE,
    UPGRADE_SELECTION,
    SHOP,
    BOSS_INTRO,
    DEAD,
    VICTORY,
    EVENT_ROOM,       # NEU
    BETWEEN_ARENAS,   # NEU
}
```

---

#### 6. Phase 2 — Flow-Wiring

##### M3: main.gd Refactor (`scripts/main.gd`)

**Änderung in `_ready()`:**
```gdscript
func _ready() -> void:
    # ...bestehender Code...
    if RunManager and RunManager.arena_index > 0:
        call_deferred("_restore_player_state")
```

**Änderung in `_on_biome_complete()`:**
```gdscript
func _on_biome_complete() -> void:
    _biome_index += 1
    if RunManager:
        RunManager.biomes_completed += 1

    if _biome_index >= 4:
        # Arena-Ende erreicht
        if RunManager and not RunManager.is_final_arena():
            _on_arena_complete()
        else:
            _on_victory()
        return

    _current_room_index = 0
    _biome_rooms = DungeonGenerator.generate_biome(_biome_index)
    _heal_player_partial()
    call_deferred("_start_room", 0)
```

**Neue Methode `_on_arena_complete()`:**
```gdscript
func _on_arena_complete() -> void:
    if RunManager:
        RunManager.save_player_state(player)
    if GameManager:
        GameManager.set_state(GameManager.GameState.BETWEEN_ARENAS)
    if EventBus:
        EventBus.arena_complete.emit(RunManager.arena_index if RunManager else 0)
    await get_tree().create_timer(2.0).timeout
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")
```

**Neue Methode `_restore_player_state()`:**
```gdscript
func _restore_player_state() -> void:
    if not RunManager or RunManager.arena_index == 0:
        return
    # HP wiederherstellen
    var hc: Node = player.get_node_or_null("HealthComponent")
    if hc and hc.has_method("set_hp_fraction"):
        hc.set_hp_fraction(RunManager.hp_fraction_on_exit)
    # Upgrades re-applyen
    if _upgrade_manager and RunManager.applied_upgrade_ids.size() > 0:
        _upgrade_manager.reapply_upgrades(RunManager.applied_upgrade_ids)
```

**Hinweis:** `HealthComponent` braucht `get_hp_fraction()` und `set_hp_fraction()` Methoden.
`UpgradeManager` braucht `reapply_upgrades(ids: Array[StringName])` Methode.

---

##### M4: VictoryScreen Refactor

**`scripts/ui/victory_screen_controller.gd`:**

```gdscript
@onready var btn_weiter: Button = $VBoxContainer/BtnWeiter
@onready var btn_retry: Button = $VBoxContainer/BtnRetry
@onready var btn_menu: Button = $VBoxContainer/BtnMenu
@onready var arena_label: Label = $VBoxContainer/ArenaLabel

func _ready() -> void:
    var is_final := true
    if RunManager:
        is_final = RunManager.is_final_arena()

    if is_final:
        _setup_final_mode()
    else:
        _setup_inter_arena_mode()

func _setup_inter_arena_mode() -> void:
    # Stats anzeigen (Räume + Kills + Zeit, KEINE MeatCoins)
    _display_stats()
    arena_label.text = "Naechste Station: " + _get_next_arena_name()
    btn_weiter.visible = true
    btn_retry.visible = false
    btn_menu.visible = false

func _setup_final_mode() -> void:
    # Bestehende Logik: Stats + MeatCoins + Streak
    _display_stats()
    _calculate_and_award_meatcoins()
    btn_weiter.visible = false
    btn_retry.visible = true
    btn_menu.visible = true

func _get_next_arena_name() -> String:
    match RunManager.arena_index:
        0: return "Server-Katakomben"
        1: return "Penthouse-Etage"
        _: return "Unbekannte Zone"

func _on_weiter_pressed() -> void:
    if RunManager:
        RunManager.advance_arena()
    get_tree().change_scene_to_file(RunManager.EVENT_ROOM_SCENE)
```

**`scenes/ui/victory_screen.tscn` — Änderungen:**
- Button "Weiter" (BtnWeiter) hinzufügen
- ArenaLabel hinzufügen
- BtnRetry und BtnMenu bleiben, werden per Code ein/ausgeblendet

---

#### 7. Phase 3 — Content

##### M5: EventRoom + Formular 27B/6 (task-089)

**Neue Dateien:**
```
scenes/rooms/event_room.tscn
scripts/rooms/event_room_controller.gd
```

**`event_room_controller.gd` — Struktur:**

```gdscript
extends Control

const QUESTIONS: Array[Dictionary] = [
    {
        "text": "Paragraph 3, Unterpunkt 7b verlangt die Einreichung von Formular 27B/6 in:",
        "answers": ["Dreifacher Ausfertigung", "Einfacher Ausfertigung", "Digital per E-Mail"],
        "correct": 0
    },
    {
        "text": "Bei Ueberstunden ueber 10h/Woche ist verpflichtend einzureichen:",
        "answers": ["Antrag auf Ueberstundengenehmigung (Form. 14a)", "Nichts — Ueberstunden sind selbstverstaendlich", "Kuendigungsschreiben"],
        "correct": 0
    },
    {
        "text": "Der korrekte Dienstweg fuer Beschwerden ueber Vorgesetzte lautet:",
        "answers": ["Direkt beim Vorgesetzten", "Beim Vorgesetzten des Vorgesetzten des Vorgesetzten", "HR-Abteilung Formular 99c"],
        "correct": 1
    },
]

var _correct_count: int = 0
var _current_question: int = 0

func _ready() -> void:
    if GameManager:
        GameManager.set_state(GameManager.GameState.EVENT_ROOM)
    _show_question(_current_question)

func _on_answer_pressed(answer_index: int) -> void:
    var q := QUESTIONS[_current_question]
    if answer_index == q["correct"]:
        _correct_count += 1
    _current_question += 1
    if _current_question >= QUESTIONS.size():
        _show_result()
    else:
        _show_question(_current_question)

func _show_result() -> void:
    var reward_text := ""
    match _correct_count:
        3:
            _heal_player(0.30)
            reward_text = "3/3 korrekt — Heilung 30%% HP genehmigt."
        2:
            _heal_player(0.10)
            reward_text = "2/3 korrekt — Heilung 10%% HP genehmigt."
        1:
            reward_text = "1/3 korrekt — Antrag abgelehnt. Keine Wirkung."
        0:
            _deduct_scrap(15)
            reward_text = "0/3 korrekt — Bearbeitungsgebuehr: 15 Scrap abgezogen."
    _show_result_screen(reward_text)

func _heal_player(fraction: float) -> void:
    # RunManager.hp_fraction_on_exit anpassen (Spieler ist gerade nicht in Szene)
    RunManager.hp_fraction_on_exit = clampf(
        RunManager.hp_fraction_on_exit + fraction, 0.0, 1.0
    )

func _deduct_scrap(amount: int) -> void:
    if EventBus:
        EventBus.scrap_gained.emit(-amount)

func _on_weiter_pressed() -> void:
    if EventBus:
        EventBus.event_room_complete.emit()
    var next := RunManager.get_next_arena_scene() if RunManager else "res://scenes/main.tscn"
    get_tree().change_scene_to_file(next)
```

**UI-Layout (`event_room.tscn`):**
```
Control (EventRoomController.gd)
  └── CenterContainer
        └── VBoxContainer
              ├── TitleLabel        "Formular 27B/6"
              ├── FlavorLabel       "Ohne ausgefuelltes Formular..."
              ├── QuestionLabel
              ├── HBoxContainer (Antwort-Buttons)
              │     ├── BtnA
              │     ├── BtnB
              │     └── BtnC
              ├── ResultLabel       (hidden bis Result)
              └── BtnWeiter         (hidden bis Result)
```

**Font:** Iceland-Regular.ttf (Standard MMC-Font)
**Style:** Dark overlay auf schwarzem Hintergrund, Neon-Grün für Buttons

---

##### M6: Server Room Arena (task-090)

**Neue Dateien:**
```
scenes/main_server_room.tscn
scripts/rooms/server_room_main.gd
scripts/rooms/server_room_floor.gd     (optional — oder infinite_floor.gd wiederverwenden)
```

**Kamera-Setup (`main_server_room.tscn`):**
```
Camera2D:
  zoom = Vector2(2.2, 2.2)
  limit_top    = -16          # Fest — Spielfeld-Oberkante
  limit_bottom = 616          # Fest — Spielfeld-Unterkante  (600px Spielhöhe bei 2.2x)
  limit_left   = -100000      # Frei scrollend
  limit_right  = 100000       # Frei scrollend
```

**Berechnung Spielfeld-Höhe:**
- Viewport: 1920×1080 Standard
- Bei Zoom 2.2: sichtbarer Bereich = 1920/2.2 × 1080/2.2 ≈ 873×491 px
- Spielfeld-Höhe = 491px → limit_top = -16, limit_bottom = 491+16 = 507
- **Hinweis:** Exakte Werte in Godot messen — abhängig von Viewport-Größe-Einstellungen

**Kollisions-Grenzen:**
```
StaticBody2D (WallTop)
  CollisionShape2D: RectangleShape2D
    size = Vector2(200000, 32)    # sehr breit — player scrollt horizontal
    position = Vector2(0, -24)    # oberhalb des Spielfelds

StaticBody2D (WallBottom)
  CollisionShape2D: RectangleShape2D
    size = Vector2(200000, 32)
    position = Vector2(0, 524)    # unterhalb des Spielfelds
```

**Dekorations-Sprites (Server-Racks):**
- `Sprite2D` Nodes entlang der Grenzen, repeating
- Texture: Placeholder (ColorRect grau) bis Asset vorhanden
- collision_layer = 1, collision_mask = 0 (nur passiv)

**Gegner-Spawn-Pattern:**
```gdscript
### Spawn-Points links und rechts außerhalb des sichtbaren Bereichs
### Sichtbarer Bereich: player.global_position ± 500px horizontal
func _get_spawn_position() -> Vector2:
    var player_x := player.global_position.x
    var side := 1 if randi() % 2 == 0 else -1
    return Vector2(
        player_x + side * randf_range(520, 600),
        randf_range(50, 450)    # innerhalb der Wände
    )
```

**`server_room_main.gd` — Struktur:**
```gdscript
extends Node2D

var _wave_timer: float = 0.0
var _wave_duration: float = 120.0   # 2 Minuten Welle
var _enemies_spawned: int = 0
var _spawn_interval: float = 3.0
var _spawn_timer: float = 0.0

func _ready() -> void:
    if RunManager:
        RunManager.start_run()  # NEIN — run läuft bereits
        # Stattdessen: Biom-Reset für neue Arena
        RunManager.current_room_index = 0
    _restore_player_state_if_needed()
    _start_wave()

func _process(delta: float) -> void:
    _wave_timer += delta
    _spawn_timer += delta
    if _spawn_timer >= _spawn_interval:
        _spawn_timer = 0.0
        _spawn_enemy()
    if _wave_timer >= _wave_duration:
        _on_wave_complete()

func _on_wave_complete() -> void:
    # Server-Raum abgeschlossen → Victory
    if RunManager:
        RunManager.save_player_state(player)
    await get_tree().create_timer(2.0).timeout
    get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")
```

---

#### 8. Phase 4 — Integration & Test

##### Test-Checkliste (task-095)

| # | Szenario | Erwartet | Bestanden |
|---|----------|----------|-----------|
| 1 | Arena 1 (4 Biome) abschliessen | VictoryScreen Inter-Arena-Modus | ☐ |
| 2 | VictoryScreen zeigt "Weiter zu Server-Katakomben" | Button sichtbar, Retry hidden | ☐ |
| 3 | "Weiter" drücken | EventRoom lädt | ☐ |
| 4 | Formular 3/3 richtig | HP +30% (clamped auf Max) | ☐ |
| 5 | Formular 0/3 richtig | -15 Scrap angezeigt | ☐ |
| 6 | EventRoom "Weiter" | Server-Room-Arena lädt | ☐ |
| 7 | Spieler-HP korrekt übertragen | HP-Balken zeigt gespeicherten Wert | ☐ |
| 8 | Upgrades aus Arena 1 aktiv | Upgrade-Icons im HUD sichtbar | ☐ |
| 9 | Server-Room: Spieler kann nicht über Wände | StaticBody2D blockiert | ☐ |
| 10 | Server-Room: Kamera scrollt horizontal | limit_top/bottom fest, links/rechts frei | ☐ |
| 11 | Server-Room: Gegner spawnen von Seiten | Außerhalb sichtbarem Bereich | ☐ |
| 12 | Server-Room Wave complete | VictoryScreen FINAL-Modus | ☐ |
| 13 | FINAL VictoryScreen: MeatCoins berechnet | Formel korrekt | ☐ |
| 14 | Tod in Arena 2 | DeathScreen, kein State-Leak | ☐ |
| 15 | Retry nach Tod | Frischer Run, arena_index = 0 | ☐ |

##### Bekannte Edge Cases

- **Pause im EventRoom**: GameState = EVENT_ROOM → Pause-Menü muss reagieren
- **Schneller Tod nach Arena-Complete**: await-Timer nicht unterbrechen
- **UpgradeManager re-apply**: Doppel-Anwendung von Upgrades verhindern
- **HP-Fraktion > 1.0**: Durch Event-Room-Heal möglich → clamp in HealthComponent

---

#### 9. Datei-Index

##### Geänderte Dateien

| Datei | Änderung | Modul |
|-------|----------|-------|
| `scripts/core/run_manager.gd` | Arena-Sequenz, arena_index, save/restore | M1 |
| `scripts/core/event_bus.gd` | `arena_complete`, `event_room_complete` | M2 |
| `scripts/core/game_manager.gd` | `EVENT_ROOM`, `BETWEEN_ARENAS` States | M2 |
| `scripts/main.gd` | _on_biome_complete, _on_arena_complete, _restore | M3 |
| `scripts/ui/victory_screen_controller.gd` | Inter-Arena vs Final Modus | M4 |
| `scenes/ui/victory_screen.tscn` | BtnWeiter, ArenaLabel | M4 |
| `scripts/components/health_component.gd` | get_hp_fraction(), set_hp_fraction() | M3 |

##### Neue Dateien

| Datei | Inhalt | Modul |
|-------|--------|-------|
| `scenes/rooms/event_room.tscn` | Formular 27B/6 UI | M5 |
| `scripts/rooms/event_room_controller.gd` | Fragen-Logik, Belohnungen | M5 |
| `scenes/main_server_room.tscn` | Server-Raum-Arena Szene | M6 |
| `scripts/rooms/server_room_main.gd` | Wave-Logic, Spawn, Camera | M6 |

---

#### 10. Abhängigkeitsgraph

```mermaid
flowchart TD
    M1["M1: RunManager Extension\ntask-092"]
    M2["M2: EventBus + GameState\ntask-092"]
    M3["M3: main.gd Refactor\ntask-093"]
    M4["M4: VictoryScreen\ntask-094"]
    M5["M5: EventRoom\ntask-089"]
    M6["M6: Server-Room Arena\ntask-090"]
    M7["M7: Integration Test\ntask-095"]

    M1 --> M3
    M1 --> M4
    M2 --> M3
    M2 --> M5
    M3 --> M7
    M4 --> M7
    M5 --> M7
    M6 --> M7
```

##### Implementierungs-Reihenfolge

```
Tag 1: M1 + M2        (Foundation — keine Gameplay-Auswirkung)
Tag 2: M3 + M4        (Flow-Wiring — Arena-Übergang testbar)
Tag 3: M5             (EventRoom Content)
Tag 4: M6             (Server-Room Arena)
Tag 5: M7             (Integration Test + Bugfixes)
```

---

#### Anhang: HealthComponent — Benötigte Methoden

Aktueller Stand von `health_component.gd` muss erweitert werden:

```gdscript
func get_hp_fraction() -> float:
    return current_hp / max_hp

func set_hp_fraction(fraction: float) -> void:
    current_hp = clampf(fraction * max_hp, 1.0, max_hp)
    # kein heal-Signal emittieren (stille Wiederherstellung)
```

---

*Dokument automatisch generiert von Forge — 2026-03-15*

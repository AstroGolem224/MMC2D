# Fix Circular Dependency + Falsche Scene-Pfade

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Zwei Runtime-Blocker beseitigen: falsche Preload-Pfade für `ceo_mech` + `hopper_zecke`, und zirkuläre Resource-Abhängigkeit zwischen `*_data.tres` und `*.tscn` Dateien.

**Architecture:** Falsche Pfade sind einfache String-Fixes in zwei GDScript-Dateien. Die zirkuläre Abhängigkeit wird gebrochen indem `EnemyData.scene: PackedScene` zu `scene_path: String` geändert wird — kein eager loading durch Godot, kein Deadlock. Ein einmaliges Python-Migrationsskript patcht alle 57 betroffenen `.tres` Dateien. Die Pipeline wird angepasst damit neue `.tres`-Generierungen korrekt sind.

**Tech Stack:** GDScript (Godot 4), Python 3 (Pipeline-Tools), `.tres` Textformat

---

## Betroffene Dateien

| Datei | Änderung |
|-------|----------|
| `meat-machine-cycle/scripts/arena_main.gd` | 2 falsche Preload-Pfade korrigieren |
| `meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd` | 1 falschen Preload-Pfad korrigieren |
| `meat-machine-cycle/resources/enemy_data.gd` | `scene: PackedScene` → `scene_path: String` |
| `meat-machine-cycle/scripts/enemies/ft_revisions_loop.gd` | `enemy_data.scene` → `load(enemy_data.scene_path)` |
| `tools/import_entity_data.py` | Pipeline schreibt `scene_path` statt `scene = ExtResource(...)` |
| `tools/migrate_scene_to_path.py` | **Neues Skript** — einmalige .tres Migration |
| 57× `resources/enemies/*_data.tres` + `resources/bosses/*_data.tres` | via Migrationsskript gepatcht |

---

## Task 1: Falsche Preload-Pfade fixen

**Files:**
- Modify: `meat-machine-cycle/scripts/arena_main.gd:13,20`
- Modify: `meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd:18`

**Kontext:** `ceo_mech.tscn` liegt in `01_office/`, wird aber aus `03_ceo/` geladen. `hopper_zecke.tscn` liegt in `05_fleshtek_lab/`, wird aber aus `01_office/` geladen — in zwei Dateien.

- [ ] **Schritt 1: arena_main.gd patchen**

In `meat-machine-cycle/scripts/arena_main.gd` Zeile 13 und 20 ändern:

```gdscript
# Zeile 13 — war: preload("res://scenes/enemies/03_ceo/ceo_mech.tscn")
"ceo_mech": preload("res://scenes/enemies/01_office/ceo_mech.tscn"),
# Zeile 20 — war: preload("res://scenes/enemies/01_office/hopper_zecke.tscn")
"hopper_zecke": preload("res://scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn"),
```

- [ ] **Schritt 2: fleshtek_arena_main.gd patchen**

In `meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd` Zeile 18:

```gdscript
# war: preload("res://scenes/enemies/01_office/hopper_zecke.tscn")
"hopper_zecke": preload("res://scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn"),
```

- [ ] **Schritt 3: Prüfen — Godot öffnen, kein Preload-Error für ceo_mech + hopper_zecke**

Erwartetes Ergebnis: `Parse Error: Preload file ... does not exist` für diese zwei Scenes verschwindet.

- [ ] **Schritt 4: Commit**

```bash
git add meat-machine-cycle/scripts/arena_main.gd \
        meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd
git commit -m "fix: falsche Preload-Pfade ceo_mech + hopper_zecke korrigiert"
```

---

## Task 2: EnemyData.scene Typ ändern

**Files:**
- Modify: `meat-machine-cycle/resources/enemy_data.gd:25`

**Kontext:** `@export var scene: PackedScene` veranlasst Godot beim `.tres`-Load, die referenzierte `.tscn` sofort zu laden (eager). Da die `.tscn` ihrerseits das `.tres` als `enemy_data` lädt, entsteht ein Deadlock. Typ `String` verursacht kein Laden.

- [ ] **Schritt 1: Typ ändern**

In `meat-machine-cycle/resources/enemy_data.gd` Zeile 25:

```gdscript
# war:
@export var scene: PackedScene
# neu:
@export var scene_path: String
```

Der Kommentar in Zeile 3 anpassen:

```gdscript
## scene_path verweist auf den Pfad der tatsächlichen Szene; wird per load() bei Bedarf instantiiert.
```

- [ ] **Schritt 2: Godot neu laden — erwartet viele Fehler in ft_revisions_loop.gd (folgt in Task 3)**

Dieser Schritt erzeugt bewusst Folgefehler im nächsten Task. Noch kein Commit.

---

## Task 3: ft_revisions_loop.gd anpassen

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/ft_revisions_loop.gd:91,99`

**Kontext:** `ft_revisions_loop` nutzt `enemy_data.scene` (PackedScene) für das Reanimate-Feature. Mit `scene_path: String` muss `load()` explizit aufgerufen werden. `load()` ist hier akzeptabel — wird nur beim Boss-Ability-Trigger aufgerufen, nicht im Hot-Path.

- [ ] **Schritt 1: _on_enemy_killed anpassen**

`meat-machine-cycle/scripts/enemies/ft_revisions_loop.gd`:

```gdscript
# Zeile 91 — war:
if not eb.enemy_data or not eb.enemy_data.scene:
# neu:
if not eb.enemy_data or eb.enemy_data.scene_path.is_empty():

# Zeile 99 — war:
"scene": eb.enemy_data.scene,
# neu:
"scene": load(eb.enemy_data.scene_path) as PackedScene,
```

`_trigger_reanimate` (Zeile 111 ff.) bleibt unverändert — `_best_candidate.get("scene", null)` liefert bereits die geladene PackedScene.

- [ ] **Schritt 2: Commit (Tasks 2+3 zusammen)**

```bash
git add meat-machine-cycle/resources/enemy_data.gd \
        meat-machine-cycle/scripts/enemies/ft_revisions_loop.gd
git commit -m "refactor: EnemyData.scene PackedScene → scene_path String (circular dep fix)"
```

---

## Task 4: Migrationsskript für bestehende .tres Dateien

**Files:**
- Create: `tools/migrate_scene_to_path.py`

**Kontext:** 57 bestehende `.tres` Dateien haben:
```
[ext_resource type="PackedScene" path="res://scenes/..." id="2_scene"]
...
scene = ExtResource("2_scene")
```
Das muss werden:
```
scene_path = "res://scenes/..."
```
Die `load_steps`-Zahl im Header muss um 1 dekrementiert werden. Der `proj_id` ändert sich NICHT (bleibt `3_proj`) um andere Referenzen nicht zu beschädigen.

- [ ] **Schritt 1: Skript erstellen**

```python
#!/usr/bin/env python3
"""Einmalige Migration: scene = ExtResource("2_scene") → scene_path = "..." in .tres Dateien."""
import re
import sys
from pathlib import Path

TRES_DIRS = [
    Path("meat-machine-cycle/resources/enemies"),
    Path("meat-machine-cycle/resources/bosses"),
]

EXT_RESOURCE_RE = re.compile(
    r'\[ext_resource type="PackedScene" path="([^"]+)" id="2_scene"\]\n'
)
SCENE_REF_RE = re.compile(r'^scene = ExtResource\("2_scene"\)$', re.MULTILINE)
LOAD_STEPS_RE = re.compile(r'(load_steps=)(\d+)')


def migrate_file(path: Path, dry_run: bool) -> bool:
    text = path.read_text(encoding="utf-8")

    m = EXT_RESOURCE_RE.search(text)
    if not m:
        return False  # nicht betroffen

    scene_path = m.group(1)

    # ext_resource Zeile entfernen
    new_text = EXT_RESOURCE_RE.sub("", text)
    # scene = ExtResource(...) → scene_path = "..."
    new_text = SCENE_REF_RE.sub(f'scene_path = "{scene_path}"', new_text)
    # load_steps dekrementieren
    def decrement(match):
        return match.group(1) + str(int(match.group(2)) - 1)
    new_text = LOAD_STEPS_RE.sub(decrement, new_text, count=1)

    if dry_run:
        print(f"[DRY] {path}: scene_path = \"{scene_path}\"")
        return True

    path.write_text(new_text, encoding="utf-8")
    print(f"[OK]  {path}")
    return True


def main():
    dry_run = "--dry-run" in sys.argv
    changed = 0
    for d in TRES_DIRS:
        for f in sorted(d.rglob("*.tres")):
            if migrate_file(f, dry_run):
                changed += 1
    print(f"\n{'[DRY] ' if dry_run else ''}Geändert: {changed} Dateien")


if __name__ == "__main__":
    main()
```

- [ ] **Schritt 2: Dry-Run ausführen und Ausgabe prüfen**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 tools/migrate_scene_to_path.py --dry-run
```

Erwartete Ausgabe: 57 Zeilen mit `[DRY] meat-machine-cycle/resources/...`.

- [ ] **Schritt 3: Migration ausführen**

```bash
python3 tools/migrate_scene_to_path.py
```

Erwartete Ausgabe: `Geändert: 57 Dateien`

- [ ] **Schritt 4: Stichprobe prüfen**

```bash
head -25 meat-machine-cycle/resources/enemies/09_cloud/ds_datenpaket_data.tres
```

Erwartetes Ergebnis:
```
[gd_resource type="Resource" script_class="EnemyData" load_steps=3 format=3]   ← war 4

[ext_resource type="Script" uid="..." path="..." id="1_script"]
[ext_resource type="PackedScene" path="..." id="3_proj"]   ← falls vorhanden, bleibt

[resource]
...
scene_path = "res://scenes/enemies/09_cloud/ds_datenpaket.tscn"   ← war ExtResource
```

- [ ] **Schritt 5: Commit**

```bash
git add tools/migrate_scene_to_path.py meat-machine-cycle/resources/
git commit -m "fix: .tres Migration scene ExtResource → scene_path String (57 Dateien)"
```

---

## Task 5: Pipeline anpassen

**Files:**
- Modify: `tools/import_entity_data.py:133-174`

**Kontext:** Die Pipeline generiert beim CSV-Import neue `.tres` Dateien. Ohne Fix würde jede Neu-Generierung die zirkuläre Abhängigkeit wieder einführen.

- [ ] **Schritt 1: generate_enemy_tres anpassen**

In `tools/import_entity_data.py` den Bereich um Zeilen 133–175 anpassen:

```python
    load_steps = 2
    scene_ref = "null"        # wird nicht mehr als ExtResource gebraucht
    proj_ref = "null"
    proj_id = "2_proj"        # proj ist jetzt immer id 2 wenn keine scene-ExtResource

    # scene_path als String — KEIN ext_resource mehr, kein Deadlock
    # (EnemyData.scene_path ist String, nicht PackedScene)

    if proj_path:
        load_steps += 1
        ext_lines.append(f'[ext_resource type="PackedScene" path="{proj_path}" id="{proj_id}"]')
        proj_ref = f'ExtResource("{proj_id}")'
```

Und weiter unten Zeile 174:

```python
    # war: lines.append(f'scene = {scene_ref}')
    if scene_path:
        lines.append(f'scene_path = "{scene_path}"')
    lines.append(f'projectile_scene = {proj_ref}')
```

- [ ] **Schritt 2: Pipeline-Test ausführen**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 -m pytest tools/tests/test_import.py -v
```

Erwartetes Ergebnis: alle Tests grün. Falls Tests `scene = ExtResource` prüfen → Tests ebenfalls auf `scene_path` umstellen.

- [ ] **Schritt 3: Commit**

```bash
git add tools/import_entity_data.py
git commit -m "fix(pipeline): scene_path String statt PackedScene ExtResource generieren"
```

---

## Task 6: Verifikation

- [ ] **Schritt 1: Godot öffnen, Output-Log prüfen**

Erwartetes Ergebnis: Keine `Parse Error: .` oder `Parse Error: Busy` Fehler mehr für `*_data.tres` und zugehörige `.tscn` Dateien.

- [ ] **Schritt 2: Ein Biom starten (z.B. Office)**

`biome_select_controller.gd:679 @ _on_start_pressed()` darf keine Resource-Load-Fehler für `fleischwolf_ki_boss_data.tres`, `ds_datenpaket_data.tres` etc. mehr werfen.

- [ ] **Schritt 3: Verbleibende bekannte Fehler dokumentieren (out of scope)**

Diese Fehler sind unabhängig und im separaten Kontext zu lösen:
- `hr_council_*.png` deleted → `.tscn` Szenen brauchen neue Sprites
- `printer_jam_data.tres` fehlt → noch zu generieren
- `kantine_enemies_3_grid_04.png` deleted → Sprite ersetzen
- Integer-Division Warnings in GDScript

---

## Abhängigkeiten zwischen Tasks

```
Task 1 (Pfade)     → unabhängig, zuerst
Task 2 (Typ)       → muss vor Task 3 kommen
Task 3 (GDScript)  → nach Task 2
Task 4 (Migration) → nach Task 2+3 (sonst Godot-Fehler beim Reload)
Task 5 (Pipeline)  → unabhängig, kann parallel zu 1-4
Task 6 (Verif.)    → zuletzt
```

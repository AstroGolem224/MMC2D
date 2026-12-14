# Entity Data Pipeline Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** CSV-Dateien als einzige Quelle der Wahrheit für Characters, Enemies und Bosse — Python-Tooling generiert daraus `.tres`-Dateien; HTML-Viewer für Übersicht.

**Architecture:** Drei CSVs (`data/characters.csv`, `data/enemies.csv`, `data/bosses.csv`) werden von `tools/import_entity_data.py` in `.tres`-Ressourcen konvertiert. Ein einmaliges Migrations-Script (`export_entity_data.py`) liest bestehende `.tres` und schreibt die initialen CSVs. `BossData` ist eine neue GDScript-Klasse die `EnemyData` erweitert.

**Tech Stack:** Python 3.10+, Stdlib only (csv, pathlib, re, uuid), GDScript 4, Godot 4.x `.tres`-Format

---

## File Map

| Aktion | Pfad | Zweck |
|--------|------|-------|
| Erstellen | `meat-machine-cycle/resources/boss_data.gd` | BossData-Klasse (extends EnemyData) |
| Ändern | `meat-machine-cycle/resources/enemy_data.gd` | Behavior-Param-Felder ergänzen |
| Ändern | `meat-machine-cycle/scripts/core/character_data.gd` | Static factory methods entfernen |
| Erstellen | `tools/export_entity_data.py` | Einmalige Migration: .tres → CSV |
| Erstellen | `tools/import_entity_data.py` | Haupt-Workflow: CSV → .tres |
| Erstellen | `tools/generate_html.py` | CSV → statischer HTML-Viewer |
| Erstellen | `tools/tests/test_export.py` | Tests für export script |
| Erstellen | `tools/tests/test_import.py` | Tests für import script |
| Erstellen | `tools/tests/test_html.py` | Tests für HTML generator |
| Generiert | `data/characters.csv` | Charakter-Daten (Source of Truth) |
| Generiert | `data/enemies.csv` | Gegner-Daten (Source of Truth) |
| Generiert | `data/bosses.csv` | Boss-Daten (Source of Truth) |
| Generiert | `docs/entities.html` | HTML-Viewer |

---

## Task 1: BossData GDScript-Klasse erstellen

**Files:**
- Create: `meat-machine-cycle/resources/boss_data.gd`
- Modify: `meat-machine-cycle/resources/enemy_data.gd`

- [ ] **Schritt 1: boss_data.gd erstellen**

```gdscript
@tool
## Boss-spezifische Erweiterung von EnemyData. Phasen, Enrage-Threshold, Abilities.
class_name BossData
extends EnemyData

@export_group("Boss")
@export var boss_phase: int = 1
@export var phase_count: int = 1
@export var enrage_hp_threshold: float = 0.3
@export var enrage_speed_mult: float = 1.5
@export var enrage_damage_mult: float = 1.5
@export var special_ability_ids: Array[String] = []
@export var intro_dialog_id: String = ""
@export var death_dialog_id: String = ""
```

Speichern unter: `meat-machine-cycle/resources/boss_data.gd`

- [ ] **Schritt 2: Behavior-Params zu enemy_data.gd ergänzen**

Aktuelle Datei: `meat-machine-cycle/resources/enemy_data.gd`

Nach der Zeile `@export var projectile_scene: PackedScene` einfügen:

```gdscript
@export_group("Behavior Params")
@export var heal_amount: float = 0.0
@export var heal_radius: float = 0.0
@export var heal_cooldown: float = 0.0
@export var burst_count: int = 0
@export var projectile_speed: float = 0.0
@export var shield_hp: float = 0.0
@export var suicide_radius: float = 0.0
@export var suicide_damage: float = 0.0
```

- [ ] **Schritt 3: Godot öffnen und verifizieren**

Godot starten, Projekt öffnen. Prüfen:
- `boss_data.gd` erscheint im FileSystem
- Kein Parse-Error in der Script-Konsole
- Eine der bestehenden Boss-.tres (z.B. `resources/enemies/03_ceo/board_member_construct_boss_data.tres`) lässt sich im Inspector öffnen — die neuen Behavior-Param-Felder sind dort noch nicht gesetzt, das ist korrekt

- [ ] **Schritt 4: Commit**

```bash
git add meat-machine-cycle/resources/boss_data.gd meat-machine-cycle/resources/enemy_data.gd
git commit -m "feat(data): BossData class + EnemyData behavior params"
```

---

## Task 2: CharacterData static factory methods entfernen

**Files:**
- Modify: `meat-machine-cycle/scripts/core/character_data.gd`

Kein Code außerhalb von `character_data.gd` ruft diese Methoden auf (überprüft via grep — 0 externe Treffer). Die `.tres`-Dateien sind die einzige Definition.

- [ ] **Schritt 1: Alle static func create_* entfernen**

In `meat-machine-cycle/scripts/core/character_data.gd` alles ab der Zeile `## Static character creation helpers` bis zum Dateiende löschen. Die verbleibende Datei endet nach den `@export`-Feldern.

Das Ergebnis der Datei endet mit:

```gdscript
@export var passive_damage_mult: float = 1.0
@export var passive_luck: float = 0.0
@export var passive_xp_mult: float = 1.0
```

- [ ] **Schritt 2: Godot öffnen und verifizieren**

Godot starten. Prüfen:
- Kein Script-Error in der Ausgabe
- Character-Selection lädt ohne Fehler (eine bestehende .tres wie `Klaus` öffnen → Inspector zeigt alle Felder)

- [ ] **Schritt 3: Commit**

```bash
git add meat-machine-cycle/scripts/core/character_data.gd
git commit -m "refactor(data): CharacterData static factory methods entfernen"
```

---

## Task 3: export_entity_data.py (TDD)

**Files:**
- Create: `tools/tests/__init__.py`
- Create: `tools/tests/test_export.py`
- Create: `tools/export_entity_data.py`

- [ ] **Schritt 1: Test-Verzeichnis anlegen**

```bash
mkdir -p tools/tests
touch tools/tests/__init__.py
```

- [ ] **Schritt 2: Failing tests schreiben**

`tools/tests/test_export.py`:

```python
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from export_entity_data import parse_tres, tres_to_enemy_row, tres_to_character_row

ROOT = Path(__file__).parent.parent.parent
CLIP_KAREN = ROOT / "meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres"
PRINTER_JAM = ROOT / "meat-machine-cycle/resources/enemies/01_office/printer_jam_data.tres"
BOARD_BOSS = ROOT / "meat-machine-cycle/resources/enemies/03_ceo/board_member_construct_boss_data.tres"
DR_FLEISCH = ROOT / "meat-machine-cycle/resources/characters/dr_fleisch_data.tres"
NULL_CHAR = ROOT / "meat-machine-cycle/resources/characters/null_data.tres"


def test_parse_enemy_id():
    data = parse_tres(CLIP_KAREN)
    assert data["enemy_id"] == '&"clipboard_karen"'


def test_parse_display_name():
    data = parse_tres(CLIP_KAREN)
    assert data["display_name"] == '"Clipboard Karen"'


def test_parse_behavior_type():
    data = parse_tres(CLIP_KAREN)
    assert data["behavior_type"] == "4"


def test_parse_uid_present_for_character():
    data = parse_tres(DR_FLEISCH)
    assert data["_uid"] == "uid://cnq1wvysqmj0m"


def test_parse_uid_absent_for_enemy():
    data = parse_tres(CLIP_KAREN)
    assert data["_uid"] is None


def test_parse_portrait_ext_resource():
    data = parse_tres(NULL_CHAR)
    assert data["_ext_resources"].get("2_portrait") == "res://assets/characters/null/null_profile.png"


def test_parse_projectile_ext_resource():
    data = parse_tres(PRINTER_JAM)
    assert data["_ext_resources"].get("2_proj") == "res://scenes/weapons/printer_jam_projectile.tscn"


def test_tres_to_enemy_row_basic_fields():
    data = parse_tres(CLIP_KAREN)
    row = tres_to_enemy_row(data, zone="01_office")
    assert row["enemy_id"] == "clipboard_karen"
    assert row["display_name"] == "Clipboard Karen"
    assert row["behavior_type"] == "SUPPORT"
    assert row["max_health"] == "44.0"
    assert row["zone"] == "01_office"


def test_tres_to_enemy_row_projectile_path():
    data = parse_tres(PRINTER_JAM)
    row = tres_to_enemy_row(data, zone="01_office")
    assert row["projectile_scene_path"] == "res://scenes/weapons/printer_jam_projectile.tscn"


def test_tres_to_character_row_basic_fields():
    data = parse_tres(DR_FLEISCH)
    row = tres_to_character_row(data)
    assert row["character_id"] == "dr_fleisch"
    assert row["character_name"] == "Dr. Fleisch"
    assert row["max_health"] == "110"
    assert row["portrait_path"] == "res://assets/characters/dr_fleisch/dr_fleisch_profile.png"


def test_tres_to_character_row_flavor_text_stripped():
    data = parse_tres(DR_FLEISCH)
    row = tres_to_character_row(data)
    assert not row["flavor_text"].startswith('"')


def test_boss_detection_by_filename():
    assert "boss" in BOARD_BOSS.stem
```

- [ ] **Schritt 3: Tests ausführen — müssen FAIL**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python -m pytest tools/tests/test_export.py -v 2>&1 | head -20
```

Erwartetes Ergebnis: `ModuleNotFoundError: No module named 'export_entity_data'`

- [ ] **Schritt 4: export_entity_data.py implementieren**

`tools/export_entity_data.py`:

```python
"""Einmalige Migration: liest .tres-Dateien und schreibt characters/enemies/bosses.csv."""
import csv
import re
from pathlib import Path

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
RESOURCES = ROOT / "meat-machine-cycle" / "resources"

BEHAVIOR_INT_TO_NAME = {
    "0": "PATROL_CHASE", "1": "RANGED_BURST", "2": "TANK_SHIELD",
    "3": "SUICIDE", "4": "SUPPORT",
}

CHARACTER_COLUMNS = [
    "character_id", "character_name", "portrait_path",
    "max_health", "movement_speed", "base_damage", "pickup_radius",
    "crit_chance", "crit_multiplier", "dodge_chance", "armor",
    "passive_damage_mult", "passive_luck", "passive_xp_mult",
    "passive_ability_id", "starting_weapon_id", "preferred_tags",
    "is_unlocked", "unlock_requirement", "scene_path",
    "spritesheet_path", "card_sprite_path",
    "sprite_hframes", "sprite_vframes", "sprite_total_frames",
    "description", "flavor_text",
]

ENEMY_COLUMNS = [
    "enemy_id", "display_name", "zone", "behavior_type",
    "max_health", "damage_on_contact", "move_speed",
    "attack_range", "attack_cooldown", "experience_value", "loot_weight",
    "scene_path", "projectile_scene_path",
    "heal_amount", "heal_radius", "heal_cooldown",
    "burst_count", "projectile_speed",
    "shield_hp",
    "suicide_radius", "suicide_damage",
]

BOSS_COLUMNS = ENEMY_COLUMNS + [
    "boss_phase", "phase_count",
    "enrage_hp_threshold", "enrage_speed_mult", "enrage_damage_mult",
    "special_ability_ids", "intro_dialog_id", "death_dialog_id",
]


def parse_tres(path: Path) -> dict:
    content = path.read_text(encoding="utf-8")
    lines = content.split("\n")
    result: dict = {}

    header = lines[0]
    m = re.search(r'uid="([^"]+)"', header)
    result["_uid"] = m.group(1) if m else None
    m = re.search(r'script_class="([^"]+)"', header)
    result["_script_class"] = m.group(1) if m else None

    ext_res: dict[str, str] = {}
    for line in lines:
        # Try both attribute orderings
        m = re.search(r'\[ext_resource[^\]]*path="([^"]+)"[^\]]*id="([^"]+)"', line)
        if m:
            ext_res[m.group(2)] = m.group(1)
    result["_ext_resources"] = ext_res

    in_resource = False
    for line in lines:
        stripped = line.strip()
        if stripped == "[resource]":
            in_resource = True
            continue
        if in_resource and stripped.startswith("[") and stripped != "[resource]":
            break
        if in_resource and " = " in stripped:
            key, value = stripped.split(" = ", 1)
            result[key.strip()] = value.strip()

    return result


def strip_quotes(v: str) -> str:
    if v.startswith('"') and v.endswith('"'):
        return v[1:-1]
    return v


def strip_string_name(v: str) -> str:
    if v.startswith('&"') and v.endswith('"'):
        return v[2:-1]
    return strip_quotes(v)


def parse_array(v: str) -> str:
    v = v.strip("[]").strip()
    if not v:
        return ""
    items = [x.strip().strip('"') for x in v.split(",") if x.strip()]
    return "|".join(items)


def tres_to_enemy_row(data: dict, zone: str) -> dict:
    ext = data.get("_ext_resources", {})
    row: dict[str, str] = {
        "enemy_id": strip_string_name(data.get("enemy_id", "")),
        "display_name": strip_quotes(data.get("display_name", "")),
        "zone": zone,
        "behavior_type": BEHAVIOR_INT_TO_NAME.get(data.get("behavior_type", "0"), "PATROL_CHASE"),
        "max_health": data.get("max_health", "0.0"),
        "damage_on_contact": data.get("damage_on_contact", "0.0"),
        "move_speed": data.get("move_speed", "0.0"),
        "attack_range": data.get("attack_range", "0.0"),
        "attack_cooldown": data.get("attack_cooldown", "0.0"),
        "experience_value": data.get("experience_value", "0"),
        "loot_weight": data.get("loot_weight", "0.0"),
        "scene_path": ext.get("2_scene", ""),
        "projectile_scene_path": ext.get("2_proj", ""),
    }
    for param in ["heal_amount", "heal_radius", "heal_cooldown", "burst_count",
                  "projectile_speed", "shield_hp", "suicide_radius", "suicide_damage"]:
        row[param] = data.get(param, "")
    return row


def tres_to_character_row(data: dict) -> dict:
    ext = data.get("_ext_resources", {})
    return {
        "character_id": strip_quotes(data.get("character_id", "")),
        "character_name": strip_quotes(data.get("character_name", "")),
        "portrait_path": ext.get("2_portrait", ""),
        "max_health": data.get("max_health", "100"),
        "movement_speed": data.get("movement_speed", "100"),
        "base_damage": data.get("base_damage", "10"),
        "pickup_radius": data.get("pickup_radius", "50"),
        "crit_chance": data.get("crit_chance", "0.1"),
        "crit_multiplier": data.get("crit_multiplier", "1.5"),
        "dodge_chance": data.get("dodge_chance", "0.0"),
        "armor": data.get("armor", "5.0"),
        "passive_damage_mult": data.get("passive_damage_mult", "1.0"),
        "passive_luck": data.get("passive_luck", "0.0"),
        "passive_xp_mult": data.get("passive_xp_mult", "1.0"),
        "passive_ability_id": strip_quotes(data.get("passive_ability_id", "")),
        "starting_weapon_id": strip_quotes(data.get("starting_weapon_id", "")),
        "preferred_tags": parse_array(data.get("preferred_tags", "[]")),
        "is_unlocked": data.get("is_unlocked", "false"),
        "unlock_requirement": strip_quotes(data.get("unlock_requirement", "")),
        "scene_path": strip_quotes(data.get("scene_path", "")),
        "spritesheet_path": strip_quotes(data.get("spritesheet_path", "")),
        "card_sprite_path": strip_quotes(data.get("card_sprite_path", "")),
        "sprite_hframes": data.get("sprite_hframes", "4"),
        "sprite_vframes": data.get("sprite_vframes", "4"),
        "sprite_total_frames": data.get("sprite_total_frames", "0"),
        "description": strip_quotes(data.get("description", "")),
        "flavor_text": strip_quotes(data.get("flavor_text", "")),
    }


def export_all() -> None:
    DATA_DIR.mkdir(exist_ok=True)

    # Characters
    char_rows = []
    for tres_path in sorted((RESOURCES / "characters").glob("*_data.tres")):
        data = parse_tres(tres_path)
        char_rows.append(tres_to_character_row(data))

    with open(DATA_DIR / "characters.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=CHARACTER_COLUMNS)
        writer.writeheader()
        writer.writerows(char_rows)
    print(f"Exported {len(char_rows)} characters")

    # Enemies and Bosses
    enemy_rows, boss_rows = [], []
    for tres_path in sorted((RESOURCES / "enemies").rglob("*_data.tres")):
        zone = tres_path.parent.name
        data = parse_tres(tres_path)
        is_boss = "boss" in tres_path.stem
        row = tres_to_enemy_row(data, zone)
        if is_boss:
            for col in ["boss_phase", "phase_count", "enrage_hp_threshold",
                        "enrage_speed_mult", "enrage_damage_mult",
                        "special_ability_ids", "intro_dialog_id", "death_dialog_id"]:
                row[col] = data.get(col, "")
            boss_rows.append(row)
        else:
            enemy_rows.append(row)

    with open(DATA_DIR / "enemies.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=ENEMY_COLUMNS)
        writer.writeheader()
        writer.writerows(enemy_rows)
    print(f"Exported {len(enemy_rows)} enemies")

    with open(DATA_DIR / "bosses.csv", "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=BOSS_COLUMNS)
        writer.writeheader()
        writer.writerows(boss_rows)
    print(f"Exported {len(boss_rows)} bosses")


if __name__ == "__main__":
    export_all()
```

- [ ] **Schritt 5: Tests ausführen — müssen PASS**

```bash
python -m pytest tools/tests/test_export.py -v
```

Erwartetes Ergebnis: alle Tests grün

- [ ] **Schritt 6: Commit**

```bash
git add tools/export_entity_data.py tools/tests/
git commit -m "feat(tools): export_entity_data.py + Tests"
```

---

## Task 4: Initiale CSVs generieren (Migration)

**Files:**
- Generate: `data/characters.csv`, `data/enemies.csv`, `data/bosses.csv`

- [ ] **Schritt 1: Export ausführen**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python tools/export_entity_data.py
```

Erwartetes Ergebnis:
```
Exported 13 characters
Exported 122 enemies
Exported 12 bosses
```

- [ ] **Schritt 2: CSVs verifizieren**

```bash
head -3 data/characters.csv
head -3 data/enemies.csv
head -3 data/bosses.csv
```

Prüfen: Spaltenheader korrekt, erste Zeilen enthalten echte Werte, keine leeren `enemy_id`-Felder.

```bash
python -c "
import csv
for f in ['data/characters.csv', 'data/enemies.csv', 'data/bosses.csv']:
    rows = list(csv.DictReader(open(f)))
    empty = [r for r in rows if not r.get('character_id', r.get('enemy_id','x'))]
    print(f'{f}: {len(rows)} rows, {len(empty)} with missing id')
"
```

Erwartetes Ergebnis: 0 rows with missing id in allen drei Dateien.

- [ ] **Schritt 3: Commit**

```bash
mkdir -p data
git add data/characters.csv data/enemies.csv data/bosses.csv
git commit -m "data: initiale CSVs aus bestehenden .tres exportiert"
```

---

## Task 5: import_entity_data.py (TDD)

**Files:**
- Create: `tools/tests/test_import.py`
- Create: `tools/import_entity_data.py`

- [ ] **Schritt 1: Failing tests schreiben**

`tools/tests/test_import.py`:

```python
import csv
import sys
import tempfile
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from import_entity_data import (
    fmt_float, fmt_bool, fmt_int_array, fmt_string_array,
    read_uid, generate_character_tres, generate_enemy_tres,
)

ROOT = Path(__file__).parent.parent.parent


def test_fmt_float_integer_value():
    assert fmt_float("44") == "44.0"


def test_fmt_float_decimal_value():
    assert fmt_float("6.4") == "6.4"


def test_fmt_bool_true_variants():
    assert fmt_bool("true") == "true"
    assert fmt_bool("True") == "true"
    assert fmt_bool("1") == "true"


def test_fmt_bool_false():
    assert fmt_bool("false") == "false"
    assert fmt_bool("0") == "false"


def test_fmt_int_array_pipe_separated():
    assert fmt_int_array("1|2|3") == "[1, 2, 3]"


def test_fmt_int_array_empty():
    assert fmt_int_array("") == "[]"


def test_fmt_string_array_pipe_separated():
    assert fmt_string_array("slam|phase_transition") == '["slam", "phase_transition"]'


def test_fmt_string_array_empty():
    assert fmt_string_array("") == "[]"


def test_read_uid_from_existing_file():
    char_path = ROOT / "meat-machine-cycle/resources/characters/dr_fleisch_data.tres"
    assert read_uid(char_path) == "uid://cnq1wvysqmj0m"


def test_read_uid_returns_none_when_absent():
    enemy_path = ROOT / "meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres"
    assert read_uid(enemy_path) is None


def test_read_uid_returns_none_for_missing_file():
    assert read_uid(Path("/tmp/nonexistent_file.tres")) is None


def test_generate_enemy_tres_contains_enemy_id():
    row = {
        "enemy_id": "test_enemy", "display_name": "Test Enemy", "behavior_type": "PATROL_CHASE",
        "max_health": "50", "damage_on_contact": "10", "move_speed": "80",
        "attack_range": "150", "attack_cooldown": "1.0", "experience_value": "5",
        "loot_weight": "1.0", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert 'enemy_id = &"test_enemy"' in content
    assert 'script_class="EnemyData"' in content
    assert "behavior_type = 0" in content


def test_generate_enemy_tres_support_behavior():
    row = {
        "enemy_id": "healer", "display_name": "Healer", "behavior_type": "SUPPORT",
        "max_health": "44", "damage_on_contact": "6", "move_speed": "100",
        "attack_range": "200", "attack_cooldown": "3", "experience_value": "10",
        "loot_weight": "0.6", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "5.0", "heal_radius": "150", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert "behavior_type = 4" in content
    assert "heal_amount = 5.0" in content
    assert "heal_radius = 150.0" in content


def test_generate_enemy_tres_preserves_uid():
    row = {
        "enemy_id": "e", "display_name": "E", "behavior_type": "PATROL_CHASE",
        "max_health": "10", "damage_on_contact": "1", "move_speed": "80",
        "attack_range": "100", "attack_cooldown": "1", "experience_value": "1",
        "loot_weight": "1", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid="uid://testuid123", is_boss=False)
    assert 'uid="uid://testuid123"' in content


def test_generate_boss_tres_contains_boss_fields():
    row = {
        "enemy_id": "test_boss", "display_name": "Test Boss", "behavior_type": "PATROL_CHASE",
        "max_health": "1000", "damage_on_contact": "30", "move_speed": "80",
        "attack_range": "200", "attack_cooldown": "2", "experience_value": "200",
        "loot_weight": "0", "scene_path": "", "projectile_scene_path": "",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
        "boss_phase": "1", "phase_count": "3",
        "enrage_hp_threshold": "0.3", "enrage_speed_mult": "1.5", "enrage_damage_mult": "2.0",
        "special_ability_ids": "slam|charge", "intro_dialog_id": "", "death_dialog_id": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=True)
    assert 'script_class="BossData"' in content
    assert "boss_phase = 1" in content
    assert "phase_count = 3" in content
    assert '["slam", "charge"]' in content


def test_generate_enemy_tres_with_projectile_scene():
    row = {
        "enemy_id": "ranged", "display_name": "Ranged", "behavior_type": "RANGED_BURST",
        "max_health": "100", "damage_on_contact": "5", "move_speed": "0",
        "attack_range": "400", "attack_cooldown": "2", "experience_value": "15",
        "loot_weight": "1", "scene_path": "",
        "projectile_scene_path": "res://scenes/weapons/bullet.tscn",
        "heal_amount": "", "heal_radius": "", "heal_cooldown": "",
        "burst_count": "", "projectile_speed": "", "shield_hp": "",
        "suicide_radius": "", "suicide_damage": "",
    }
    content = generate_enemy_tres(row, uid=None, is_boss=False)
    assert 'path="res://scenes/weapons/bullet.tscn"' in content
    assert 'projectile_scene = ExtResource("2_proj")' in content


def test_orphan_detection(tmp_path):
    from import_entity_data import find_orphaned_tres
    tres_dir = tmp_path / "enemies" / "01_office"
    tres_dir.mkdir(parents=True)
    (tres_dir / "known_data.tres").write_text("")
    (tres_dir / "orphan_data.tres").write_text("")
    known_ids = {"known"}
    orphans = find_orphaned_tres(tmp_path / "enemies", known_ids)
    assert any("orphan_data.tres" in str(o) for o in orphans)
    assert not any("known_data.tres" in str(o) for o in orphans)
```

- [ ] **Schritt 2: Tests ausführen — müssen FAIL**

```bash
python -m pytest tools/tests/test_import.py -v 2>&1 | head -10
```

Erwartetes Ergebnis: `ModuleNotFoundError: No module named 'import_entity_data'`

- [ ] **Schritt 3: import_entity_data.py implementieren**

`tools/import_entity_data.py`:

```python
"""Haupt-Workflow: liest characters/enemies/bosses.csv und schreibt .tres-Dateien."""
import csv
import re
from pathlib import Path
from typing import Optional

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
RESOURCES = ROOT / "meat-machine-cycle" / "resources"

ENEMY_SCRIPT_UID = "uid://cm5rqsro73jvu"
ENEMY_SCRIPT_PATH = "res://resources/enemy_data.gd"
BOSS_SCRIPT_PATH = "res://resources/boss_data.gd"
CHARACTER_SCRIPT_PATH = "res://scripts/core/character_data.gd"

BEHAVIOR_TYPE_MAP = {
    "PATROL_CHASE": 0, "RANGED_BURST": 1, "TANK_SHIELD": 2,
    "SUICIDE": 3, "SUPPORT": 4,
}


def read_uid(path: Path) -> Optional[str]:
    if not path.exists():
        return None
    first_line = path.read_text(encoding="utf-8").split("\n")[0]
    m = re.search(r'uid="([^"]+)"', first_line)
    return m.group(1) if m else None


def fmt_float(v: str) -> str:
    if not v or v.strip() == "":
        return "0.0"
    f = float(v)
    return f"{f:.1f}" if f == int(f) else str(f)


def fmt_bool(v: str) -> str:
    return "true" if v.strip().lower() in ("true", "1", "yes") else "false"


def fmt_int_array(v: str) -> str:
    if not v.strip():
        return "[]"
    items = [x.strip() for x in v.split("|") if x.strip()]
    return f"[{', '.join(items)}]"


def fmt_string_array(v: str) -> str:
    if not v.strip():
        return "[]"
    items = [f'"{x.strip()}"' for x in v.split("|") if x.strip()]
    return f"[{', '.join(items)}]"


def generate_character_tres(row: dict, uid: Optional[str]) -> str:
    uid_part = f' uid="{uid}"' if uid else ""
    portrait = row.get("portrait_path", "").strip()
    if portrait:
        load_steps = 3
        ext_block = (
            f'[ext_resource type="Script" path="{CHARACTER_SCRIPT_PATH}" id="1_script"]\n'
            f'[ext_resource type="Texture2D" path="{portrait}" id="2_portrait"]'
        )
        portrait_ref = 'ExtResource("2_portrait")'
    else:
        load_steps = 2
        ext_block = f'[ext_resource type="Script" path="{CHARACTER_SCRIPT_PATH}" id="1_script"]'
        portrait_ref = "null"

    lines = [
        f'[gd_resource type="Resource" script_class="CharacterData" load_steps={load_steps} format=3{uid_part}]',
        "", ext_block, "", "[resource]",
        'script = ExtResource("1_script")',
        f'character_name = "{row["character_name"]}"',
        f'character_id = "{row["character_id"]}"',
        f'max_health = {int(float(row["max_health"]))}',
        f'movement_speed = {int(float(row["movement_speed"]))}',
        f'base_damage = {int(float(row["base_damage"]))}',
        f'pickup_radius = {int(float(row["pickup_radius"]))}',
        f'crit_chance = {fmt_float(row.get("crit_chance", "0.1"))}',
        f'crit_multiplier = {fmt_float(row.get("crit_multiplier", "1.5"))}',
        f'dodge_chance = {fmt_float(row.get("dodge_chance", "0.0"))}',
        f'armor = {fmt_float(row.get("armor", "5.0"))}',
        f'portrait_texture = {portrait_ref}',
        f'passive_damage_mult = {fmt_float(row.get("passive_damage_mult", "1.0"))}',
        f'passive_luck = {fmt_float(row.get("passive_luck", "0.0"))}',
        f'passive_xp_mult = {fmt_float(row.get("passive_xp_mult", "1.0"))}',
        f'description = "{row.get("description", "")}"',
        f'flavor_text = "{row.get("flavor_text", "")}"',
        f'unlock_requirement = "{row.get("unlock_requirement", "")}"',
        f'is_unlocked = {fmt_bool(row.get("is_unlocked", "false"))}',
        f'scene_path = "{row.get("scene_path", "")}"',
        f'passive_ability_id = "{row.get("passive_ability_id", "")}"',
        f'starting_weapon_id = "{row.get("starting_weapon_id", "")}"',
        f'spritesheet_path = "{row.get("spritesheet_path", "")}"',
        f'card_sprite_path = "{row.get("card_sprite_path", "")}"',
        f'sprite_hframes = {int(float(row.get("sprite_hframes", "4")))}',
        f'sprite_vframes = {int(float(row.get("sprite_vframes", "4")))}',
        f'sprite_total_frames = {int(float(row.get("sprite_total_frames", "0")))}',
        f'preferred_tags = {fmt_int_array(row.get("preferred_tags", ""))}',
    ]
    return "\n".join(lines) + "\n"


def generate_enemy_tres(row: dict, uid: Optional[str], is_boss: bool = False) -> str:
    uid_part = f' uid="{uid}"' if uid else ""
    script_class = "BossData" if is_boss else "EnemyData"
    script_path = BOSS_SCRIPT_PATH if is_boss else ENEMY_SCRIPT_PATH

    scene_path = row.get("scene_path", "").strip()
    proj_path = row.get("projectile_scene_path", "").strip()

    ext_lines = []
    if is_boss:
        ext_lines.append(f'[ext_resource type="Script" path="{script_path}" id="1_script"]')
    else:
        ext_lines.append(
            f'[ext_resource type="Script" uid="{ENEMY_SCRIPT_UID}" path="{script_path}" id="1_script"]'
        )

    load_steps = 2
    scene_ref = "null"
    proj_ref = "null"
    proj_id = "2_proj"

    if scene_path:
        load_steps += 1
        ext_lines.append(f'[ext_resource type="PackedScene" path="{scene_path}" id="2_scene"]')
        scene_ref = 'ExtResource("2_scene")'
        proj_id = "3_proj"

    if proj_path:
        load_steps += 1
        ext_lines.append(f'[ext_resource type="PackedScene" path="{proj_path}" id="{proj_id}"]')
        proj_ref = f'ExtResource("{proj_id}")'

    behavior_int = BEHAVIOR_TYPE_MAP.get(row.get("behavior_type", "PATROL_CHASE"), 0)

    lines = [
        f'[gd_resource type="Resource" script_class="{script_class}" load_steps={load_steps} format=3{uid_part}]',
        "", "\n".join(ext_lines), "", "[resource]",
        'script = ExtResource("1_script")',
        f'enemy_id = &"{row["enemy_id"]}"',
        f'display_name = "{row["display_name"]}"',
        f'behavior_type = {behavior_int}',
        f'max_health = {fmt_float(row["max_health"])}',
        f'damage_on_contact = {fmt_float(row["damage_on_contact"])}',
        f'move_speed = {fmt_float(row["move_speed"])}',
        f'attack_range = {fmt_float(row["attack_range"])}',
        f'attack_cooldown = {fmt_float(row["attack_cooldown"])}',
        f'experience_value = {int(float(row["experience_value"]))}',
        f'loot_weight = {fmt_float(row["loot_weight"])}',
    ]

    # Optionale Behavior-Params (nur wenn != 0)
    int_params = {"burst_count"}
    for param in ["heal_amount", "heal_radius", "heal_cooldown", "burst_count",
                  "projectile_speed", "shield_hp", "suicide_radius", "suicide_damage"]:
        val = row.get(param, "").strip()
        if val and float(val) != 0.0:
            lines.append(f'{param} = {int(float(val)) if param in int_params else fmt_float(val)}')

    lines.append(f'scene = {scene_ref}')
    lines.append(f'projectile_scene = {proj_ref}')

    if is_boss:
        lines.extend([
            f'boss_phase = {int(float(row.get("boss_phase", "1")))}',
            f'phase_count = {int(float(row.get("phase_count", "1")))}',
            f'enrage_hp_threshold = {fmt_float(row.get("enrage_hp_threshold", "0.3"))}',
            f'enrage_speed_mult = {fmt_float(row.get("enrage_speed_mult", "1.5"))}',
            f'enrage_damage_mult = {fmt_float(row.get("enrage_damage_mult", "1.5"))}',
            f'special_ability_ids = {fmt_string_array(row.get("special_ability_ids", ""))}',
            f'intro_dialog_id = "{row.get("intro_dialog_id", "")}"',
            f'death_dialog_id = "{row.get("death_dialog_id", "")}"',
        ])

    return "\n".join(lines) + "\n"


def find_orphaned_tres(enemies_dir: Path, known_ids: set) -> list[Path]:
    orphans = []
    for tres_path in enemies_dir.rglob("*_data.tres"):
        stem = tres_path.stem.replace("_data", "").replace("_boss", "")
        # Normalize: strip trailing _boss suffix variants
        candidate = re.sub(r"_boss$", "", stem)
        if candidate not in known_ids and stem not in known_ids:
            orphans.append(tres_path)
    return orphans


def import_characters() -> None:
    dest = RESOURCES / "characters"
    with open(DATA_DIR / "characters.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        cid = row["character_id"]
        path = dest / f"{cid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_character_tres(row, uid), encoding="utf-8")
    print(f"Imported {len(rows)} characters")


def import_enemies() -> None:
    dest_root = RESOURCES / "enemies"
    written_ids = set()
    with open(DATA_DIR / "enemies.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        eid = row["enemy_id"]
        zone = row.get("zone", "01_office")
        dest = dest_root / zone
        dest.mkdir(parents=True, exist_ok=True)
        path = dest / f"{eid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_enemy_tres(row, uid, is_boss=False), encoding="utf-8")
        written_ids.add(eid)
    orphans = find_orphaned_tres(dest_root, written_ids)
    print(f"Imported {len(rows)} enemies")
    if orphans:
        print("Nicht referenzierte .tres (möglicherweise umbenannt):")
        for o in orphans:
            print(f"  {o.relative_to(ROOT)}")


def import_bosses() -> None:
    dest_root = RESOURCES / "bosses"
    with open(DATA_DIR / "bosses.csv", encoding="utf-8") as f:
        rows = list(csv.DictReader(f))
    for row in rows:
        bid = row["enemy_id"]
        zone = row.get("zone", "01_office")
        dest = dest_root / zone
        dest.mkdir(parents=True, exist_ok=True)
        path = dest / f"{bid}_data.tres"
        uid = read_uid(path)
        path.write_text(generate_enemy_tres(row, uid, is_boss=True), encoding="utf-8")
    print(f"Imported {len(rows)} bosses")


if __name__ == "__main__":
    import_characters()
    import_enemies()
    import_bosses()
```

- [ ] **Schritt 4: Tests ausführen — müssen PASS**

```bash
python -m pytest tools/tests/test_import.py -v
```

Erwartetes Ergebnis: alle Tests grün

- [ ] **Schritt 5: Commit**

```bash
git add tools/import_entity_data.py tools/tests/test_import.py
git commit -m "feat(tools): import_entity_data.py + Tests"
```

---

## Task 6: Import-Round-Trip verifizieren

**Files:**
- Generate: `meat-machine-cycle/resources/characters/*.tres` (regeneriert)
- Generate: `meat-machine-cycle/resources/enemies/**/*.tres` (regeneriert)
- Generate: `meat-machine-cycle/resources/bosses/**/*.tres` (neu, aus bosses.csv)

- [ ] **Schritt 1: Import ausführen**

```bash
python tools/import_entity_data.py
```

Erwartetes Ergebnis:
```
Imported 13 characters
Imported 122 enemies
Imported 12 bosses
```
(Keine Orphan-Warnungen)

- [ ] **Schritt 2: git diff prüfen (Characters)**

```bash
git diff --stat meat-machine-cycle/resources/characters/
```

Erwartetes Ergebnis: wenige oder keine Änderungen. Kleinere Diffs sind OK (z.B. Formatierung von `1.5` vs `1.50`). Kritisch: alle `character_id` und `character_name` müssen übereinstimmen.

```bash
git diff meat-machine-cycle/resources/characters/ | grep "^[-+]" | grep -v "^---\|^+++" | head -30
```

Auf inhaltliche Abweichungen prüfen. Falls Felder fehlen oder falsch sind: import_entity_data.py debuggen und erneut ausführen.

- [ ] **Schritt 3: Neue Boss-.tres verifizieren**

```bash
cat meat-machine-cycle/resources/bosses/03_ceo/board_member_construct_boss_data.tres
```

Erwartetes Ergebnis: `.tres` mit `script_class="BossData"`, alle Felder gesetzt.

- [ ] **Schritt 4: Godot öffnen und Scan abwarten**

Godot Projekt öffnen. Warten bis das FileSystem alle neuen `.tres` scannt. Prüfen:
- Keine roten Import-Fehler im FileSystem-Panel
- Bestehende Enemy-Referenzen in Szenen noch valide (Inspector eines Level-Nodes öffnen)

- [ ] **Schritt 5: Alle geänderten .tres committen**

```bash
git add meat-machine-cycle/resources/
git commit -m "data: .tres-Dateien via import_entity_data.py regeneriert + Boss-.tres neu"
```

---

## Task 7: generate_html.py (TDD)

**Files:**
- Create: `tools/tests/test_html.py`
- Create: `tools/generate_html.py`

- [ ] **Schritt 1: Failing tests schreiben**

`tools/tests/test_html.py`:

```python
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent.parent))

from generate_html import generate_html, CSV_PATHS


def test_html_contains_three_tabs():
    html = generate_html()
    assert html.count('data-tab=') >= 3


def test_html_contains_characters_tab():
    html = generate_html()
    assert "Characters" in html


def test_html_contains_enemies_tab():
    html = generate_html()
    assert "Enemies" in html


def test_html_contains_bosses_tab():
    html = generate_html()
    assert "Bosses" in html


def test_html_contains_character_id():
    html = generate_html()
    assert "dr_fleisch" in html


def test_html_contains_enemy_id():
    html = generate_html()
    assert "clipboard_karen" in html


def test_html_filter_input_present():
    html = generate_html()
    assert '<input' in html
    assert 'filter' in html.lower()


def test_html_sortable_header():
    html = generate_html()
    assert "sortable" in html or "onclick" in html


def test_html_output_is_valid_structure():
    html = generate_html()
    assert html.strip().startswith("<!DOCTYPE html>")
    assert "</html>" in html
```

- [ ] **Schritt 2: Tests ausführen — müssen FAIL**

```bash
python -m pytest tools/tests/test_html.py -v 2>&1 | head -10
```

Erwartetes Ergebnis: `ModuleNotFoundError: No module named 'generate_html'`

- [ ] **Schritt 3: generate_html.py implementieren**

`tools/generate_html.py`:

```python
"""Generiert docs/entities.html aus den drei CSV-Dateien."""
import csv
from pathlib import Path

ROOT = Path(__file__).parent.parent
DATA_DIR = ROOT / "data"
OUTPUT = ROOT / "docs" / "entities.html"

CSV_PATHS = {
    "Characters": DATA_DIR / "characters.csv",
    "Enemies": DATA_DIR / "enemies.csv",
    "Bosses": DATA_DIR / "bosses.csv",
}

SORT_JS = """
function sortTable(tabId, col) {
    const tbody = document.querySelector('#' + tabId + ' tbody');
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
}

function showTab(name) {
    document.querySelectorAll('.tab-content').forEach(t => t.style.display = 'none');
    document.querySelectorAll('.tab-btn').forEach(b => b.classList.remove('active'));
    document.getElementById(name).style.display = 'block';
    document.querySelector('[data-tab="' + name + '"]').classList.add('active');
}
"""

CSS = """
body { font-family: monospace; font-size: 13px; background: #1a1a1a; color: #e0e0e0; margin: 0; padding: 16px; }
h1 { color: #f0a020; }
.tabs { display: flex; gap: 8px; margin-bottom: 16px; }
.tab-btn { padding: 6px 14px; background: #2a2a2a; border: 1px solid #444; color: #ccc; cursor: pointer; }
.tab-btn.active { background: #f0a020; color: #000; border-color: #f0a020; }
.tab-content { display: none; }
.filter-row { margin-bottom: 8px; }
.filter-row input { background: #2a2a2a; border: 1px solid #555; color: #eee; padding: 4px 8px; width: 300px; }
table { border-collapse: collapse; width: 100%; }
th { background: #2a2a2a; padding: 6px 8px; text-align: left; cursor: pointer; white-space: nowrap; border-bottom: 2px solid #555; }
th:hover { background: #3a3a3a; }
td { padding: 4px 8px; border-bottom: 1px solid #2a2a2a; white-space: nowrap; }
tr:hover td { background: #252525; }
"""


def read_csv(path: Path) -> tuple[list[str], list[dict]]:
    if not path.exists():
        return [], []
    with open(path, encoding="utf-8") as f:
        reader = csv.DictReader(f)
        rows = list(reader)
        return list(reader.fieldnames or (rows[0].keys() if rows else [])), rows


def build_table(tab_id: str, columns: list[str], rows: list[dict]) -> str:
    header_cells = "".join(
        f'<th class="sortable" onclick="sortTable(\'{tab_id}\', {i})">{col}</th>'
        for i, col in enumerate(columns)
    )
    body_rows = ""
    for row in rows:
        cells = "".join(f'<td>{row.get(col, "")}</td>' for col in columns)
        body_rows += f"<tr>{cells}</tr>\n"
    return f"""
<div class="filter-row">
  <input type="text" placeholder="Filter..." oninput="filterTable('{tab_id}', this.value)">
  <span style="color:#888; margin-left:8px">{len(rows)} rows</span>
</div>
<table>
  <thead><tr>{header_cells}</tr></thead>
  <tbody>{body_rows}</tbody>
</table>"""


def generate_html() -> str:
    tabs_html = ""
    content_html = ""
    first = True
    for tab_name, csv_path in CSV_PATHS.items():
        tab_id = tab_name.lower()
        columns, rows = read_csv(csv_path)
        active = "active" if first else ""
        display = "block" if first else "none"
        first = False
        tabs_html += f'<button class="tab-btn {active}" data-tab="{tab_id}" onclick="showTab(\'{tab_id}\')">{tab_name} ({len(rows)})</button>\n'
        table_html = build_table(tab_id, columns, rows)
        content_html += f'<div class="tab-content" id="{tab_id}" style="display:{display}">{table_html}</div>\n'

    return f"""<!DOCTYPE html>
<html lang="de">
<head>
<meta charset="UTF-8">
<title>MMC Entity Data</title>
<style>{CSS}</style>
</head>
<body>
<h1>MMC — Entity Data</h1>
<div class="tabs">
{tabs_html}
</div>
{content_html}
<script>{SORT_JS}</script>
</body>
</html>"""


if __name__ == "__main__":
    OUTPUT.parent.mkdir(exist_ok=True)
    html = generate_html()
    OUTPUT.write_text(html, encoding="utf-8")
    print(f"HTML geschrieben: {OUTPUT}")
```

- [ ] **Schritt 4: Tests ausführen — müssen PASS**

```bash
python -m pytest tools/tests/test_html.py -v
```

Erwartetes Ergebnis: alle Tests grün

- [ ] **Schritt 5: HTML generieren und im Browser öffnen**

```bash
python tools/generate_html.py
xdg-open docs/entities.html
```

Prüfen: Drei Tabs, alle Entities sichtbar, Filter und Sortierung funktionieren.

- [ ] **Schritt 6: Commit**

```bash
git add tools/generate_html.py tools/tests/test_html.py docs/entities.html
git commit -m "feat(tools): generate_html.py + Tests"
```

---

## Task 8: End-to-End Smoke-Test

Verifiziert den gesamten Workflow: CSV editieren → import → .tres geändert.

- [ ] **Schritt 1: Clipboard Karen in CSV editieren**

In `data/enemies.csv` die Zeile für `clipboard_karen` suchen und `max_health` von `44.0` auf `50.0` ändern.

- [ ] **Schritt 2: Import ausführen**

```bash
python tools/import_entity_data.py
```

- [ ] **Schritt 3: Änderung in .tres verifizieren**

```bash
git diff meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres
```

Erwartetes Ergebnis:
```diff
-max_health = 44.0
+max_health = 50.0
```

- [ ] **Schritt 4: Zurücksetzen**

```bash
git checkout data/enemies.csv meat-machine-cycle/resources/enemies/01_office/clipboard_karen_data.tres
```

- [ ] **Schritt 5: Alle Tests ausführen**

```bash
python -m pytest tools/tests/ -v
```

Erwartetes Ergebnis: alle Tests grün

- [ ] **Schritt 6: HTML final generieren und committen**

```bash
python tools/generate_html.py
git add docs/entities.html
git commit -m "docs: entities.html final generiert"
```

---

## Nutzung danach

```bash
# Entities bearbeiten:
# 1. data/characters.csv, data/enemies.csv oder data/bosses.csv öffnen
# 2. Zeile editieren (beliebiger CSV-Editor oder Google Sheets → Export)
python tools/import_entity_data.py    # .tres regenerieren
python tools/generate_html.py         # Viewer aktualisieren (optional)
git add data/ meat-machine-cycle/resources/
git commit -m "data: <was wurde geändert>"
```

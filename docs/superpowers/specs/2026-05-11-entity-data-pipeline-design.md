# Entity Data Pipeline — Design Spec
**Datum:** 2026-05-11  
**Projekt:** Meat Machine Cycle (MMC)  
**Status:** Approved

---

## Ziel

Ein einheitliches, tabellenbasiertes System zum Definieren und Pflegen von Characters, Enemies und Bossen. CSV-Dateien sind die Quelle der Wahrheit; Python-Tooling generiert daraus `.tres`-Ressourcen für Godot. Ein HTML-Viewer ermöglicht Übersicht und Balancing-Review.

---

## Verzeichnisstruktur

```
MMC/
├── data/
│   ├── characters.csv
│   ├── enemies.csv
│   └── bosses.csv
│
├── tools/
│   ├── export_entity_data.py      # einmalig: .tres → CSV Migration
│   ├── import_entity_data.py      # CSV → .tres (Haupt-Workflow)
│   └── generate_html.py           # CSV → statischer HTML-Viewer
│
├── docs/
│   └── entities.html              # generierter Viewer
│
└── meat-machine-cycle/
    ├── scripts/core/
    │   └── character_data.gd      # Cleanup: static create_*() entfernt
    └── resources/
        ├── enemy_data.gd          # erweitert um Behavior-Params
        ├── boss_data.gd           # NEU: extends EnemyData
        ├── characters/            # .tres (regeneriert)
        ├── enemies/               # .tres (regeneriert)
        └── bosses/                # NEU: .tres für Bosse
            └── <zone>/
```

---

## Datenfluss

```
CSV bearbeiten
    → python tools/import_entity_data.py  → .tres werden neu geschrieben
    → python tools/generate_html.py       → docs/entities.html
```

Beide Artefakte (CSV + .tres) werden ins Repo eingecheckt. CSV ist kanonisch; .tres sind generierte Artefakte, bleiben aber versioniert damit Godot Referenzen nicht verliert.

---

## CSV-Spalten

### `data/characters.csv`

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| character_id | string | Eindeutiger Bezeichner |
| character_name | string | Anzeigename |
| max_health | int | |
| movement_speed | int | |
| base_damage | int | |
| pickup_radius | int | |
| crit_chance | float | 0.0–1.0 |
| crit_multiplier | float | |
| dodge_chance | float | 0.0–1.0 |
| armor | float | |
| passive_damage_mult | float | Default 1.0 |
| passive_luck | float | Default 0.0 |
| passive_xp_mult | float | Default 1.0 |
| passive_ability_id | string | ID des passiven Ability-Scripts |
| starting_weapon_id | string | |
| preferred_tags | string | Pipe-separated Ints: `"0\|2"` |
| is_unlocked | bool | |
| unlock_requirement | string | Leer = von Anfang an freigeschaltet |
| scene_path | string | `res://scenes/characters/...` |
| spritesheet_path | string | |
| card_sprite_path | string | |
| sprite_hframes | int | |
| sprite_vframes | int | |
| sprite_total_frames | int | 0 = auto |
| description | string | Kurzbeschreibung |
| flavor_text | string | |

### `data/enemies.csv`

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| enemy_id | string | Eindeutiger Bezeichner |
| display_name | string | |
| zone | string | z.B. `01_office`, `08_gym` — bestimmt Zielordner |
| behavior_type | string | `PATROL_CHASE`, `RANGED_BURST`, `TANK_SHIELD`, `SUICIDE`, `SUPPORT` |
| max_health | float | |
| damage_on_contact | float | |
| move_speed | float | |
| attack_range | float | |
| attack_cooldown | float | |
| experience_value | int | |
| loot_weight | float | |
| scene_path | string | optional |
| projectile_scene_path | string | optional |
| **Behavior-spezifisch (leer = ignoriert):** | | |
| heal_amount | float | SUPPORT |
| heal_radius | float | SUPPORT |
| heal_cooldown | float | SUPPORT |
| burst_count | int | RANGED_BURST |
| projectile_speed | float | RANGED_BURST |
| shield_hp | float | TANK_SHIELD |
| suicide_radius | float | SUICIDE |
| suicide_damage | float | SUICIDE |

### `data/bosses.csv`

Alle Spalten aus `enemies.csv` plus:

| Spalte | Typ | Beschreibung |
|--------|-----|--------------|
| boss_phase | int | 1, 2 oder 3 |
| phase_count | int | Gesamtzahl der Phasen |
| enrage_hp_threshold | float | HP-Prozent bei dem Enrage triggert (z.B. 0.3) |
| enrage_speed_mult | float | Geschwindigkeits-Multiplikator im Enrage |
| enrage_damage_mult | float | Schadens-Multiplikator im Enrage |
| special_ability_ids | string | Pipe-separated: `"slam_attack\|phase_transition"` |
| intro_dialog_id | string | optional |
| death_dialog_id | string | optional |

---

## GDScript-Änderungen

### `boss_data.gd` (neu)

```gdscript
@tool
class_name BossData
extends EnemyData

@export var boss_phase: int = 1
@export var phase_count: int = 1
@export var enrage_hp_threshold: float = 0.3
@export var enrage_speed_mult: float = 1.5
@export var enrage_damage_mult: float = 1.5
@export var special_ability_ids: Array[String] = []
@export var intro_dialog_id: String = ""
@export var death_dialog_id: String = ""
```

### `enemy_data.gd` — Erweiterung

Die neuen Behavior-Param-Felder werden als optionale `@export`-Variablen ergänzt (alle Default 0.0). Das bestehende `BehaviorType`-Enum bleibt unverändert.

### `character_data.gd` — Cleanup

Alle `static func create_*()` Methoden werden entfernt. Die `.tres`-Dateien sind ab sofort die einzige Definition. Code der bisher `CharacterData.create_xyz()` aufruft, wird auf direkte Resource-Loads umgestellt.

---

## Python-Tooling

### `tools/export_entity_data.py`

- Einmalige Migration
- Liest `.tres` aus `resources/characters/`, `resources/enemies/`
- Erkennt Bosse via Dateinamen-Suffix `_boss_`
- Leitet `zone`-Spalte aus dem Unterordnernamen ab (z.B. `resources/enemies/01_office/` → `zone = "01_office"`)
- Output: die drei CSV-Dateien unter `data/`

### `tools/import_entity_data.py`

- Liest `data/characters.csv`, `data/enemies.csv`, `data/bosses.csv`
- Pro Zeile: schreibt `.tres` in den korrekten Zielordner
- **UID-Handling:** liest vorhandene UID aus existierender `.tres` und schreibt sie zurück → keine Godot-Referenzfehler. Neue Einträge bekommen eine frische UUID.
- Fehler bei ungültigem `behavior_type` oder fehlendem `enemy_id`
- **Umbenennung:** Wird eine `enemy_id` in der CSV geändert, bleibt die alte `.tres`-Datei als Leiche liegen. Das Script gibt am Ende eine Liste aller nicht-referenzierten `.tres`-Dateien aus (zur manuellen Bereinigung).
- Bosse → `resources/bosses/<zone>/`
- Enemies → `resources/enemies/<zone>/`
- Characters → `resources/characters/`

### `tools/generate_html.py`

- Liest die drei CSVs
- Generiert `docs/entities.html`
- Drei Tabs: Characters / Enemies / Bosses
- Sortierbare Spalten (reines JS)
- Filterfeld (z.B. `behavior_type = SUPPORT`)

### Nutzung

```bash
# Einmalig: bestehende .tres → CSV
python tools/export_entity_data.py

# Nach CSV-Änderungen:
python tools/import_entity_data.py

# HTML-Viewer aktualisieren:
python tools/generate_html.py
```

---

## Nicht im Scope

- Godot EditorPlugin / UI im Editor
- Google Sheets API-Integration
- Runtime-Loading aus CSV (Godot lädt weiterhin .tres)
- Makefile-Automatisierung (kann später ergänzt werden)
- Balancing-Versionierung / Diff-Tooling

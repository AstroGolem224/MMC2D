# 01_office — Entity Overhaul

**Stand:** 2026-05-11 — **ABGESCHLOSSEN**

---

## Ergebnis

**10 Trash-Enemies + 3 Bosse** im Office-Biom. Alle Diskrepanzen behoben.

### Trash-Enemies (10 aktiv in enemies.csv)
clipboard_karen, compliance_officer, corpo_agent, corpo_drone, cubicle_drone,
firewall, hr_manager, patch_tuesday, performance_reviewer, spam_bot

> `hopper_zecke` → verschoben nach 05_fleshtek_lab (siehe `docs/05_fleshtek_entities_overhaul.md`).

Zusätzlich als schwächere Vorstufe ihrer Boss-Formen:
- `abteilungsleiter` (240 HP) — Trash-Spawn
- `printer_jam` (1600 HP) + `printer_jam_small` (400 HP) — Trash-Spawns

### Bosse (3, Zone 01_office in bosses.csv)

| Boss | entity_id | HP | Phasen | Enrage |
|---|---|---|---|---|
| Der Abteilungsleiter (Boss) | abteilungsleiter_boss | 480 | 2 | 40% |
| Printer Jam (Boss) | printer_jam_boss | 1600 | 2 | 50% |
| CEO-Mech | ceo_mech_boss | 800 | 1 | 30% |

---

## Durchgeführte Änderungen

| Datei | Aktion |
|---|---|
| `data/enemies.csv` | `printer_jam` Duplikat → `printer_jam_small` umbenannt; `ceo_mech` (Zone 03_ceo) entfernt |
| `data/bosses.csv` | 3 neue Zeilen: abteilungsleiter_boss, printer_jam_boss, ceo_mech_boss (Zone 01_office) |
| `resources/bosses/01_office/` | Neu angelegt — 3 BossData-.tres generiert via import_entity_data.py |
| `scenes/enemies/01_office/ceo_mech.tscn` | Von `scenes/enemies/03_ceo/` hierher verschoben |
| `ceo_mech.tscn` ext_resource | `resources/enemies/03_ceo/ceo_mech_data.tres` → `resources/bosses/01_office/ceo_mech_boss_data.tres` |
| `ceo_mech.tscn` Sprites | Placeholder (boss_v2 + printer_jam) → `assets/biomes/01_office/enemies/bosses/ceo_mech/ceo_mech_spritesheet_6x6.png` |
| `assets/.../healbot_mkii/` | Gelöscht (kein Enemy implementiert) |
| `resources/enemies/03_ceo/ceo_mech_data.tres` | Gelöscht (Orphan) |
| `tools/tests/test_export.py` | 2 stale Assertions auf printer_jam_projectile.tscn aktualisiert |
| `docs/entities.html` | Regeneriert — Bosses-Tab: 15 Einträge, 01_office-Sektion (3) |

## Tests
38/38 grün (`python -m pytest tools/tests/ -v`)

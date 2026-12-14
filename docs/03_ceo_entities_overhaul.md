# 03_ceo — Entity Overhaul

**Stand:** 2026-05-11 — **ABGESCHLOSSEN**

---

## Ergebnis

**17 Trash-Enemies + 3 Bosse** im CEO-Biom. Alle Diskrepanzen behoben.

### Trash-Enemies (17 aktiv in enemies.csv)

ceo_acquisition_ace, ceo_boardroom_bouncer, ceo_bodyguard,
ceo_corporate_espion, ceo_exec_assistant, ceo_golden_handshake, ceo_hr_inquisitor,
ceo_kapitalblock, ceo_legal_droid, ceo_lobbyist, ceo_luxury_drone,
ceo_portfolio, ceo_profit_prophet, ceo_pr_proton,
ceo_quarterly_reviewer, ceo_shareholder, ceo_tax_evader

**Hinweis ceo_kapitalblock:** `enemy_category = 1` (Mini-Boss-Kategorie) — intentional, bleibt in enemies.csv.

### Bosse (3, Zone 03_ceo in bosses.csv)

| Boss | entity_id | HP | Phasen | Enrage |
|---|---|---|---|---|
| Board-Member Construct | board_member_construct_boss | 4800 | — | — |
| Merger-Megalith | merger_megalith_boss | 18000 | — | — |
| Reorg-Committee | reorg_committee_boss | 5400 | — | — |

---

## Durchgeführte Änderungen

| Datei | Aktion |
|---|---|
| `scenes/enemies/03_ceo/*.tscn` (19 Trash) | Sprite-Pfade: `tiles/slices/` → `enemies/trash/` (Mass-Replace) |
| `scenes/enemies/03_ceo/board_member_construct_boss.tscn` | ext_resource: `resources/enemies/03_ceo/` → `resources/bosses/03_ceo/` |
| `scenes/enemies/03_ceo/merger_megalith_boss.tscn` | ext_resource: `resources/enemies/03_ceo/` → `resources/bosses/03_ceo/` |
| `scenes/enemies/03_ceo/reorg_committee_boss.tscn` | ext_resource: `resources/enemies/03_ceo/` → `resources/bosses/03_ceo/` |
| `data/bosses.csv` | HP-Werte aus Szenen übernommen (4800/18000/5400); scene_path für alle 3 Bosse eingetragen |
| `resources/enemies/03_ceo/` | 3 Orphan-Boss-.tres gelöscht: board_member_construct_boss, merger_megalith_boss, reorg_committee_boss |
| `data/enemies.csv` | ceo_merger_megalith entfernt (doppelter Trash-Eintrag zum Boss) |
| `resources/enemies/03_ceo/` | ceo_merger_megalith_data.tres gelöscht |
| `scenes/enemies/03_ceo/` | ceo_merger_megalith.tscn gelöscht |
| `docs/entities.html` | Regeneriert — Bosses-Tab: 18 Einträge, 03_ceo-Sektion (3) |

## Tests

38/38 grün (`python -m pytest tools/tests/ -v`)

---

## Offene Punkte (Future Work)

- **Boss-Phasen**: Phase-Count und Enrage-Threshold für alle 3 CEO-Bosse fehlen in bosses.csv (Skript-Analyse nötig).
- **hr_tribunal.tscn**: Composite-Boss-Szene (instanziiert hr_manager + compliance_officer + performance_reviewer aus 01_office). Skript `hr_tribunal_boss.gd` existiert. Nicht in CSV — intentional belassen bis Implementierung feststeht.
- **Spritesheet-Einbindung**: Spritesheets `ceo_enemies1_grid_05_spritesheet6x6.png`, `ceo_enemies1_grid_09_spritesheet6x6.png`, `ceo_enemies2_grid_07_spritesheet6x6.png`, `sprite_max_px_36_spritesheet6x6.png` liegen in `enemies/trash/`, werden aber von keiner Szene als AnimatedSprite2D genutzt.
- **ceo_merger_megalith.tscn**: Nutzt gleichen Sprite wie ceo_kapitalblock (`ceo_enemies2_grid_06.png`) — möglicherweise falsches Sprite für den Trash-Gegner.

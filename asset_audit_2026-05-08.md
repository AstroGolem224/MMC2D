# MMC Asset Audit — 2026-05-08

> **Status**: Phase 2 abgeschlossen (Dry-Run). KEINE Dateien wurden bewegt.
> **Branch**: `chore/asset-audit-2026-05-08`
> **Backup-Ziel** (außerhalb Repo): `/home/itiger013/Dokumente/BACKUP_MMC/2026-05-08/`
> **PMTool-Epic-ID**: `6c0c734c-4da8-4b7f-bf06-61d98d03257b`

## TL;DR

| Metrik | Wert |
|---|---|
| Gesamt-Dateien | **5417** |
| Gesamt-Größe   | **1556.4 MiB** |
| Davon im Godot-Projekt (`meat-machine-cycle/`) | 4881 |
| Davon vom Reference-Graph erreicht           | **2931** |
| Tote Kandidaten gesamt                        | **2475** |
| Potenzielle Einsparung                        | **895.45 MiB** |

### Konfidenz-Verteilung

| Welle | Beschreibung | Dateien | Größe |
|---|---|---:|---:|
| **A** | high-confidence Godot-Asset, kein Sidecar | 1081 | 690.98 MiB |
| **B** | high-confidence Godot-Asset, mit `.import`/`.uid`-Sidecar | 810 | 0.74 MiB |
| **C** | medium-confidence Godot (z. B. `.png~`-Editor-Backups, `_old`-Suffix) | 51 | 59.93 MiB |
| **D-1** | high-confidence Repo-Root (außerhalb Godot-Projekt) | 322 | 139.74 MiB |
| **D-2** | medium-confidence Repo-Root | 189 | 3.57 MiB |
| **D-3** | low-confidence Repo-Root (manuelle Review) | 22 | 0.49 MiB |

## Methodik

**Reference-Graph-Konstruktion**:

1. **Wurzeln** aus `meat-machine-cycle/project.godot` extrahiert:
   - `run/main_scene` (1)
   - `config/icon` (1)
   - `[autoload]`-Einträge (21)
   - `[editor_plugins]` aktivierte Plugins (2)
   - `default_bus_layout.tres`
   - `export_presets.cfg` (alle `res://`-Strings)
   - `addons/*/plugin.cfg` Manifeste

2. **BFS-Edges**:
   - `[ext_resource path="res://…"]` und `uid="uid://…"` in `.tscn`/`.tres`
   - `preload(...)`, `load(...)`, `ResourceLoader.{load,exists}(...)` in `.gd`
   - `#include "res://…"` in `.gdshader`
   - **`class_name X`-Mapping** (kritisch für Godot-4-Globale): jedes `.gd` mit `class_name` ist erreichbar, sobald sein Klassen-Name im Reachable-Code auftaucht
   - **Templated Verzeichnisse** (z. B. `"res://data/biome_dashboard/biomes/%s.tres"`): direkte Kinder werden als reachable markiert (non-recursive)

3. **UID-Resolution**: 475 `uid://`-Mappings über `.uid`-Sidecars und `.tscn`/`.tres`-Header.

4. **Sidecar-Erweiterung**: Wenn `foo.png` reachable ist, sind auch `foo.png.import` und `foo.png.uid` reachable.

5. **Confidence-Scoring**:
   - **high**: Datei nirgends statisch referenziert, nicht in Whitelist, kein dynamisches Laden plausibel
   - **medium**: Pfad enthält Markers wie `_old`, `_backup`, `wip`, `unused`, `tmp`, `~`, `legacy`, `deprecated`
   - **low**: dynamisch geladene Pfade möglich (Repo-Root-Files mit unklarem Status)

6. **Whitelist** (niemals als unused gemeldet): `project.godot`, `export_presets.cfg`, `icon.svg`, `default_bus_layout.tres`, `.gitignore`, `.gitattributes`, `.editorconfig`, alle Dateien unter `.git/`, `.godot/`, `.github/`, `.cursor/`.

**Bekannte Limitierungen**:
- Vollständig dynamische Loads wie `load(some_var)` ohne erkennbares Pattern können false-positives verursachen. Mit `class_name`-Resolution ist die Trefferquote hoch, aber Welle-A-Kandidaten in `assets/{biomes,characters,ui,weapons,music}` brauchen Stichproben-Review vor dem Verschieben.
- Alle `.png~`-Backup-Files vom Editor sind aktuell als **medium** klassifiziert (siehe Welle C); sie sind technisch verschiebbar, aber fallen in Confidence-Stufe 2.

---

## Welle A — high-confidence, ohne Sidecars (1081 Dateien, 690.98 MiB)

### A-1 · `assets/old_archived/` (385 Dateien, 388.52 MiB)

Klar archivierte Asset-Sammlung. Sehr sichere Welle.

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/assets/old_archived/assets_objects_rusted.png` | 8.91 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/fleischwolf_ki/fleischwolf_ki_spritesheet6x6.png` | 8.87 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/assets_clean_rusted_rotten_1.png` | 8.79 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/assets_clean_rusted_rotten_2.png` | 8.77 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/fleischwolf_ki/fleischwolf_ki_2_spritesheet6x6.png` | 8.43 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/penthouse_all.png` | 6.96 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/Gemini_Generated_Image_ihi5qmihi5qmihi5.png` | 6.63 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/tech_floor2.png` | 6.55 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/new_office_tileset.png` | 6.47 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/beach1_2.png` | 6.44 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/slices/kantine_floor_tiles.png` | 6.37 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/tech_floor.png` | 6.31 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/parking_lot_new.png` | 6.12 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/paperless_tiles_01.png` | 5.95 MiB | no reference found in graph |
| `meat-machine-cycle/assets/old_archived/paperless_tiles_02.png` | 5.91 MiB | no reference found in graph |
| _… 370 weitere_ | | |

### A-2 · `.spritesheets/{backup.2,fixed,originals}` (15 Dateien, 25.00 MiB)

Versteckter `.spritesheets/`-Ordner mit explizit benannten Backup-Subdirs.

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/.spritesheets/backup.2/A-side-profile-8-bit-pixel-art-sprite-of-a-bloated-256px-36 (1).png` | 2.73 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/fixed/Spambot.png` | 2.28 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/Spambot.png` | 2.27 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/originals/Spambot.png` | 2.17 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/fixed/A-side-profile-8-bit-pixel-art-sprite-of-a-bloated-256px-36.png` | 1.96 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/originals/A-side-profile-8-bit-pixel-art-sprite-of-a-bloated-256px-36.png` | 1.91 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/A-side-profile-8-bit-pixel-art-sprite-of-a-bloated-256px-36.png` | 1.84 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/fixed/corpo-drone.png` | 1.60 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/corpo-drone.png` | 1.59 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/fixed/healbot.png` | 1.58 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/healbot.png` | 1.58 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/originals/corpo-drone.png` | 1.55 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/originals/healbot.png` | 1.53 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/gen-dd66957f-bde1-4abc-a9d7-b6128c1bb938.png` | 0.38 MiB | no reference found in graph |
| `meat-machine-cycle/.spritesheets/backup.2/boss1.png` | 0.03 MiB | no reference found in graph |

### A-3 · `docs/{Archive01,ARCHIVED}` (68 Dateien, 0.76 MiB)

Archivierte Dokumentation.

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/docs/Archive01/game_design_document_v2.0.md` | 0.11 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/entity_bible 1.md` | 0.08 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/entity_bible.md` | 0.08 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/formatted_files.md` | 0.04 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/mmc_full_audit_2026-03-31.md` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/mmc-nightly-review-2026-03-23.md` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/ARCHIVED/immovable_objects.md` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/ARCHIVED/MMC_Background_Enhancement_Plan.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/mmc-nightly-review-2026-03-30.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Archive01/GDDv3.md` | 0.01 MiB | no reference found in graph |
| _… 58 weitere_ | | |

### A-4 · `assets/` (außerhalb von old_archived/) (506 Dateien, 276.16 MiB)

⚠️ **Vorsicht**: Diese Welle braucht kritische Review, weil sie potenziell aktive Game-Assets enthalten könnte. Die meisten Treffer sind:
- `gemini_generated_image_*.png` (KI-Test-Bilder ohne Referenz)
- Mehrfach-Versionen von Charakter-Spritesheets (`*_spritesheet5x5.png` vs `_spritesheet6x6.png`)
- Alte Title-Backgrounds, Menu-Backgrounds
- Alte Waffen-Visuals

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/assets/characters/dr_fleisch/dr_fleisch_spritesheet5x5.png` | 10.81 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/dr_fleisch/dr_fleisch_der_bio_hacker_spritesheet.png` | 10.06 MiB | no reference found in graph |
| `meat-machine-cycle/assets/biomes/03_ceo/enemies/trash/ceo_mech/ceo_mech_spritesheet6x6.png` | 9.21 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/unit_404/unit_404_spritesheet6x6.png` | 7.93 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/gemini_generated_image_c22tcac22tcac22t.png` | 7.26 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/gemini_generated_image_yhhm8ayhhm8ayhhm.png` | 7.25 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/kosta/kosta_der_praktikant_spritesheet6x6.png` | 7.05 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/gemini_generated_image_oyz41qoyz41qoyz4.png` | 6.71 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/title_bg.png` | 6.54 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/gemini_generated_image_q3dja5q3dja5q3dj.png` | 6.52 MiB | no reference found in graph |
| `meat-machine-cycle/assets/biomes/03_ceo/tiles/ceo_floor.png` | 6.31 MiB | no reference found in graph |
| `meat-machine-cycle/assets/biomes/03_ceo/tiles/ceo_floor2.png` | 6.26 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/ingrid/ingrid_spritesheet5x5.png` | 5.82 MiB | no reference found in graph |
| `meat-machine-cycle/assets/biomes/01_office/enemies/trash/patch_tuesday/patch_tuesday_suicide_runner_explosion.png` | 5.78 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/null/null_spritesheet6x6.png` | 5.47 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/klaus/klaus_v2b.png` | 5.47 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/klaus/klaus_v2_animation_spritesheet.png` | 5.24 MiB | no reference found in graph |
| `meat-machine-cycle/assets/biomes/01_office/enemies/trash/floating_excel/floating_excel2.png` | 5.13 MiB | no reference found in graph |
| `meat-machine-cycle/assets/ui/menu_background_02.png` | 4.88 MiB | no reference found in graph |
| `meat-machine-cycle/assets/weapons/mikrowelle_spritesheet6x6.png` | 4.80 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/sabine/sabine_comp_spriteheet6x6.png` | 4.66 MiB | no reference found in graph |
| `meat-machine-cycle/assets/vfx/nebel2.png` | 4.54 MiB | no reference found in graph |
| `meat-machine-cycle/assets/pickups/heal_pickup_office.png` | 4.40 MiB | no reference found in graph |
| `meat-machine-cycle/assets/music/menus/mmc_ost_unit404_1_aiislove_credits.mp3` | 4.33 MiB | no reference found in graph |
| `meat-machine-cycle/assets/characters/carmen/carmen_spritesheet6x6_2.png` | 3.72 MiB | no reference found in graph |
| _… 481 weitere_ | | |

### A-5 · Restliche Treffer (107 Dateien, 0.55 MiB)

Skripte, Scenes und sonstige Dateien außerhalb der oben gruppierten Bereiche.

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/scripts/ui/options_menu_controller.gd` | 0.05 MiB | no reference found in graph |
| `meat-machine-cycle/docs/_audit_inventory_2026-04-07_full.txt` | 0.05 MiB | no reference found in graph |
| `meat-machine-cycle/docs/plans/2026-05-02-e01-meta-progression-save-schema-helpers.md` | 0.04 MiB | no reference found in graph |
| `meat-machine-cycle/scripts/ui/hud_controller.gd` | 0.04 MiB | no reference found in graph |
| `meat-machine-cycle/docs/nanobana_objects_walls.json` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/Bosses_per_Level.xlsx` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/BugReport_2026-04-27.md` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/improvementplan.md` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/_audit_inventory_2026-04-07.txt` | 0.03 MiB | no reference found in graph |
| `meat-machine-cycle/docs/superpowers/plans/2026-05-02-automatische-heftmaschine-plan.md` | 0.02 MiB | no reference found in graph |
| `meat-machine-cycle/char_select/MMCCharSelect.tscn` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/char_select/MMCCharSelect.gd` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/docs/mmc-nightly-review-2026-03-25.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/docs/superpowers/specs/2026-05-02-automatische-heftmaschine-design.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/char_select/README.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/shaders/README.md` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/tests/glitch_404_regressions.py` | 0.01 MiB | no reference found in graph |
| `meat-machine-cycle/scripts/ui/enemy_danger_indicator.gd` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/docs/gameplay_balancing.md` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/docs/superpowers/plans/2026-04-24-hud-character-portraits.md` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/options/mmc_options_theme.tres` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/tests/bug_report_regressions.py` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/ui/cyber/CyberButton.gd` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/scripts/ui/buff_panel.gd` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/test_background_enhancement.gd` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/options/README.md` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/hud/README.md` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/generate_boss_sfx.js` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/generate_sfx.js` | 0.00 MiB | no reference found in graph |
| `meat-machine-cycle/generate_hit_sfx.js` | 0.00 MiB | no reference found in graph |
| _… 77 weitere_ | | |

---

## Welle B — Sidecars (810 Dateien, 0.74 MiB)

`.import` und `.uid` zu allen Welle-A-Dateien. Werden zusammen mit der Hauptdatei verschoben (paarweise). Größenanteil minimal, aber wichtig für saubere Godot-Imports.

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/assets/characters/klaus/klaus_32x32_pixel_art_character_in_a_three_quarter_vie_256px_36.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/01_office/enemies/trash/patch_tuesday/patch_tuesday_suicide_runner_explosion.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/old_archived/klaus_gen_6ef68a3e_bac4_42ee_9ae5_fafdef8a5e0f.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/02_server_room/enemies/bosses/ChatGPT Image 27. Apr. 2026, 21_07_58.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/04_cafeteria/decorations/ChatGPT Image 27. Apr. 2026, 13_24_11.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/06_recycling/decorations/ChatGPT Image 27. Apr. 2026, 12_03_51.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/06_recycling/decorations/ChatGPT Image 27. Apr. 2026, 12_14_48.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/01_office/enemies/bosses/printer_jam/printer_jam_mini_boss_projectile.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/01_office/enemies/bosses/abteilungsleiter/der_abteilungsleiter_mini_boss.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| `meat-machine-cycle/assets/biomes/03_ceo/enemies/bosses/board_member_construct/board_member_construct_frame1.png.import` | 0.00 MiB | sidecar; main file also unreachable |
| _… 800 weitere_ | | |

---

## Welle C — medium-confidence Godot (51 Dateien, 59.93 MiB)

Hauptsächlich `.png~`-Editor-Backups (typisch für GIMP/Krita). Im Reference-Graph nirgendwo referenziert. **Bedarf manueller Bestätigung**, weil `~`-Suffix als Heuristik klassifiziert wurde, nicht als „nirgends erreichbar".

| Path | Size | Reason |
|---|---|---|
| `meat-machine-cycle/assets/old_archived/firewall_spritesheet_old.png` | 8.57 MiB | suspicious marker in path (assets/old_archived/firewall_spritesheet_old.png) |
| `meat-machine-cycle/assets/old_archived/slices/server_room_props_c.png~` | 6.71 MiB | suspicious marker in path (assets/old_archived/slices/server_room_props_c.png~) |
| `meat-machine-cycle/assets/old_archived/office1.png~` | 6.35 MiB | suspicious marker in path (assets/old_archived/office1.png~) |
| `meat-machine-cycle/assets/old_archived/unknown/gym_enemies_02_backup.png` | 6.14 MiB | suspicious marker in path (assets/old_archived/unknown/gym_enemies_02_backup.png) |
| `meat-machine-cycle/assets/old_archived/ceo_enemies1_grid_09_spritesheet6x6_old.png` | 5.98 MiB | suspicious marker in path (assets/old_archived/ceo_enemies1_grid_09_spritesheet6x6_old.png) |
| `meat-machine-cycle/assets/biomes/07_fleshtek_outpost/tiles/outpost_tile_cleanish.png~` | 3.42 MiB | suspicious marker in path (assets/biomes/07_fleshtek_outpost/tiles/outpost_tile_cleanish.png~) |
| `meat-machine-cycle/assets/biomes/03_ceo/tiles/slices/ceo_props_b.png~` | 3.30 MiB | suspicious marker in path (assets/biomes/03_ceo/tiles/slices/ceo_props_b.png~) |
| `meat-machine-cycle/assets/old_archived/slices/prop_01_sliced/prop_01_obj_01.png~` | 2.99 MiB | suspicious marker in path (assets/old_archived/slices/prop_01_sliced/prop_01_obj_01.png~) |
| `meat-machine-cycle/assets/old_archived/slices/buero_assets_01.png~` | 2.77 MiB | suspicious marker in path (assets/old_archived/slices/buero_assets_01.png~) |
| `meat-machine-cycle/assets/old_archived/spambot_spritesheet_old.png` | 2.16 MiB | suspicious marker in path (assets/old_archived/spambot_spritesheet_old.png) |
| `meat-machine-cycle/assets/biomes/02_server_room/enemies/bosses/mainframe_cluster/mainframe_boss1.png~` | 0.83 MiB | suspicious marker in path (assets/biomes/02_server_room/enemies/bosses/mainframe_cluster/mainframe_boss1.png~) |
| `meat-machine-cycle/assets/old_archived/new_office_tileset_obj_02.png~` | 0.67 MiB | suspicious marker in path (assets/old_archived/new_office_tileset_obj_02.png~) |
| `meat-machine-cycle/assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_07.png~` | 0.60 MiB | suspicious marker in path (assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_07.png~) |
| `meat-machine-cycle/assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_08.png~` | 0.53 MiB | suspicious marker in path (assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_08.png~) |
| `meat-machine-cycle/assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c2.png~` | 0.48 MiB | suspicious marker in path (assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c2.png~) |
| `meat-machine-cycle/assets/biomes/01_office/tiles/new_office_tileset_obj_01.png~` | 0.46 MiB | suspicious marker in path (assets/biomes/01_office/tiles/new_office_tileset_obj_01.png~) |
| `meat-machine-cycle/assets/old_archived/slices/prop_01_sliced/prop_01_obj_02.png~` | 0.46 MiB | suspicious marker in path (assets/old_archived/slices/prop_01_sliced/prop_01_obj_02.png~) |
| `meat-machine-cycle/assets/old_archived/slices/buero_assets_01_sliced/buero_assets_01_obj_08.png~` | 0.44 MiB | suspicious marker in path (assets/old_archived/slices/buero_assets_01_sliced/buero_assets_01_obj_08.png~) |
| `meat-machine-cycle/assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c0.png~` | 0.40 MiB | suspicious marker in path (assets/biomes/02_server_room/decorations/Serverwall/server_room_props_c_r0_c0.png~) |
| `meat-machine-cycle/assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_09.png~` | 0.38 MiB | suspicious marker in path (assets/old_archived/new_office_tileset_sliced/new_office_tileset_obj_09.png~) |
| _… 31 weitere_ | | |

---

## Welle D — Repo-Root (außerhalb `meat-machine-cycle/`)

Diese Dateien liegen außerhalb des Godot-Projekts und beeinflussen den Build-Output **nicht**. Sie sind aber Teil des Repos und vergrößern Clone-Zeit, Disk-Usage etc.

### D-1 · high-confidence Repo-Root (322 Dateien, 139.74 MiB)

Hauptsächlich der **`backup/`-Ordner im Repo-Root** (321 Dateien, 139.74 MiB). Das ist ein versehentlich eingecheckter Backup-Ordner und gehört eindeutig nicht ins Production-Repo.

| Path | Size | Reason |
|---|---|---|
| `backup/MMC_Backgroundvideo2.mp4` | 16.34 MiB | in repo-root backup/ folder |
| `backup/MMC_Backgroundvideo1.mp4` | 14.52 MiB | in repo-root backup/ folder |
| `backup/Gemini_Generated_Image_xlvfxpxlvfxpxlvf.png` | 9.02 MiB | in repo-root backup/ folder |
| `backup/Ground_mint1_rotten.png` | 8.25 MiB | in repo-root backup/ folder |
| `backup/Ground_mint1_rotten_rusted.png` | 8.21 MiB | in repo-root backup/ folder |
| `backup/Ground_mint1.png` | 8.15 MiB | in repo-root backup/ folder |
| `backup/Ground_rusted.png` | 8.09 MiB | in repo-root backup/ folder |
| `backup/Ground_rusted2.png` | 7.56 MiB | in repo-root backup/ folder |
| `backup/Ground_rusted_main.png` | 7.46 MiB | in repo-root backup/ folder |
| `backup/Ground1.png` | 7.07 MiB | in repo-root backup/ folder |
| `backup/healbot_MkII.zip` | 5.57 MiB | in repo-root backup/ folder |
| `backup/Klaus_v2.zip` | 5.41 MiB | in repo-root backup/ folder |
| `backup/Boss_v2.zip` | 4.75 MiB | in repo-root backup/ folder |
| `backup/Corpo Agent.zip` | 4.44 MiB | in repo-root backup/ folder |
| `backup/Title_animation1.mp4` | 1.94 MiB | in repo-root backup/ folder |
| _… 307 weitere_ | | |

### D-2 · medium-confidence Repo-Root (189 Dateien, 3.57 MiB)

Tooling-Skripte, Audit-Outputs, Docs außerhalb von `docs/`. **Manuelle Review pro Datei nötig** — manche dieser Tools sind Dev-Workflow-relevant.

| Path | Size | Reason |
|---|---|---|
| `Master_Compendium.md` | 1.41 MiB | repo-root file (outside Godot project) |
| `docs-archive/docx_extract/word/styles.xml` | 0.33 MiB | in docs-archive/ — likely outdated |
| `docs-archive/docs/mmc_audit_file_list_stage1.md` | 0.14 MiB | in docs-archive/ — likely outdated |
| `improvementplan.md` | 0.11 MiB | repo-root file (outside Godot project) |
| `docs-archive/docs/superpowers/plans/2026-04-19-biome-dashboard.md` | 0.10 MiB | in docs-archive/ — likely outdated |
| `docs-archive/meat-machine-cycle/docs/entity_bible_v2.0.md` | 0.09 MiB | in docs-archive/ — likely outdated |
| `docs-archive/meat-machine-cycle/MMC_Full_Overview.md` | 0.08 MiB | in docs-archive/ — likely outdated |
| `docs-archive/docx_extract/word/document.xml` | 0.08 MiB | in docs-archive/ — likely outdated |
| `audit_results.txt` | 0.07 MiB | repo-root file (outside Godot project) |
| `docs-archive/docs/superpowers/plans/artifacts/migration_preview-2026-04-20.md` | 0.07 MiB | in docs-archive/ — likely outdated |
| `file_list.txt` | 0.06 MiB | repo-root file (outside Godot project) |
| `docs-archive/meat-machine-cycle/.claude/MMC-KOMPENDIUM.md` | 0.05 MiB | in docs-archive/ — likely outdated |
| `docs-archive/docs/superpowers/plans/2026-04-20-assets-folder-restructure.md` | 0.05 MiB | in docs-archive/ — likely outdated |
| `docs-archive/meat-machine-cycle/upgrade_implementation.md` | 0.04 MiB | in docs-archive/ — likely outdated |
| `docs-archive/docs/superpowers/plans/2026-04-20-sprite-size-audit.md` | 0.04 MiB | in docs-archive/ — likely outdated |
| `docs-archive/GAME_DESIGN.zip` | 0.04 MiB | in docs-archive/ — likely outdated |
| `docs-archive/meat-machine-cycle/docs/superpowers/plans/2026-04-14-bug-sweep-nightly-review.md` | 0.03 MiB | in docs-archive/ — likely outdated |
| `docs-archive/steps_to_completion.md` | 0.03 MiB | in docs-archive/ — likely outdated |
| `docs-archive/meat-machine-cycle/docs/MASTER_GDD.md` | 0.03 MiB | in docs-archive/ — likely outdated |
| `docs-archive/upgrade_implementation.md` | 0.03 MiB | in docs-archive/ — likely outdated |
| _… 169 weitere_ | | |

### D-3 · low-confidence Repo-Root (22 Dateien, 0.49 MiB)

`docs/`-Files. Standardmäßig **behalten**, nur nach expliziter Einzelfreigabe verschieben.

| Path | Size | Reason |
|---|---|---|
| `docs/superpowers/plans/artifacts/migration_manifest.tsv` | 0.14 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/migration_preview-2026-04-20.tsv` | 0.09 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/assets-baseline-2026-04-20.txt` | 0.04 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/migration_preview.py` | 0.03 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv` | 0.03 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/2026-04-29-full-localization.md` | 0.03 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_catalog.tsv` | 0.03 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/migration_executor.py` | 0.02 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/2026-04-28-upgrade-effect-fixes.md` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/2026-04-28-upgrade-card-art.md` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/2026-04-30-language-cycler.md` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/specs/2026-04-28-upgrade-card-art-design.md` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/specs/2026-05-04-shop-reimplementation-design.md` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_catalog.py` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_size_baker.py` | 0.01 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/specs/2026-04-30-language-cycler-design.md` | 0.00 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py` | 0.00 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml` | 0.00 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_reference_table.yaml` | 0.00 MiB | in docs/ — keep unless explicitly marked |
| `docs/superpowers/plans/artifacts/sprite_categories.yaml` | 0.00 MiB | in docs/ — keep unless explicitly marked |
| _… 2 weitere_ | | |

---

## Verdächtige Funde

### Editor-Plugin-Sidecars (`data/biome_dashboard/`)
✅ Korrekt als reachable erkannt (über `"res://data/biome_dashboard/{biomes,bosses,enemies,objects}/%s.tres"`-Pattern). Nicht im Audit als unused gemeldet.

### Class-Name-Pattern
✅ 262 `class_name`-Globals registriert, alle erreichbaren werden korrekt verfolgt (z. B. `ArenaBootstrap`, `WeaponData`, `CharacterData`).

### Tests
- `tests/biome_dashboard/test_*.gd` (4 Dateien) — möglicherweise von einem Test-Runner ge-loadet, nicht direkt im Production-Code. Aktuell als **high godot** markiert. **Empfehlung**: vor Welle A einzeln freigeben.
- `tests/hud/test_character_portraits.gd` (1) — gleiche Logik.

### Dev-Tools
- `scripts/dev/sprite_size_audit_controller.gd` und `scenes/dev/sprite_size_audit.tscn` — Editor-Workflow-Tools. Aktuell als unused markiert. **Empfehlung**: behalten, NICHT verschieben.

### Secrets / Hardcoded Tokens
**Keine Funde** im Stichproben-Scan über Asset-Dateien. (Detail-Scan über alle Top-100-Größenkandidaten geprüft.)

---

## Vorgeschlagene Move-Wellen — Reihenfolge

| Welle | Was | Empfehlung |
|---|---|---|
| **A-1** | `assets/old_archived/` | ✅ sicher — sofort freigeben (388 MiB Einsparung) |
| **A-2** | `.spritesheets/{backup.2,fixed,originals}` | ✅ sicher — sofort freigeben (25 MiB) |
| **A-3** | `docs/{Archive01,ARCHIVED}` | ✅ sicher — sofort freigeben (0.75 MiB) |
| **A-4** | `assets/{biomes,characters,ui,weapons,music,sfx,vfx,pickups,fonts}` | ⚠️ kritische Stichprobenprüfung pro Subdir, dann freigeben |
| **A-5** | Restliche Skripte/Scenes | ⚠️ einzeln prüfen — `tests/` und `scripts/dev/` ausnehmen |
| **B**   | Sidecars `.import`/`.uid` | mit der jeweiligen Hauptdatei mitnehmen |
| **C**   | `.png~` Editor-Backups | nach A-1..A-5; einfacher zu prüfen wenn Reachable klarer ist |
| **D-1** | Repo-`backup/`-Ordner | ✅ sicher — eigentlich gar nie ins Repo gehört (140 MiB) |
| **D-2** | Repo-Root-Tooling | manuelle Review |
| **D-3** | `docs/` (low) | nur Einzelfreigabe |

## Anhänge

- `[asset_index.tsv](.audit/2026-05-08/asset_index.tsv)` — vollständiger Datei-Index (5417 Zeilen)
- `[reachable.tsv](.audit/2026-05-08/reachable.tsv)` — alle erreichbaren Pfade (für Cross-Check)
- `[unused_candidates.tsv](.audit/2026-05-08/unused_candidates.tsv)` — alle Kandidaten als TSV
- `[waves.json](.audit/2026-05-08/waves.json)` — strukturierte Wellen-Daten
- `[roots.tsv](.audit/2026-05-08/roots.tsv)` — Wurzeln des Reference-Graphs
- `[summary.json](.audit/2026-05-08/summary.json)` — Maschinen-lesbare Statistiken


## Reviews, Audits & Status History

### sprite report 2026-03-30

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/sprite_report_2026-03-30.md`

</details>

﻿# MMC Sprite & Boss Report — 2026-03-30

---

#### 1. Boss-Status aller Arenen

| Arena | Biom | Boss(se) | Script | Scene | Sprite | Status |
|-------|------|----------|--------|-------|--------|--------|
| Buero | 01 | (via Kampagne) | - | - | - | Teil von arena_main |
| Server Room | 02 | Boss V2 | boss_v2 (EnemyBase) | boss_v2.tscn | Boss_v2_spritesheet.png | OK |
| CEO Penthouse | 03 | CEO Mech + HR Tribunal + Fleischwolf-KI | Alle vorhanden | Alle vorhanden | Alle vorhanden | OK |
| Kantine | 04 | Der Chefkoch | der_chefkoch_boss.gd | der_chefkoch_boss.tscn | Spambot_Spritesheet (Platzhalter) | SPRITE FEHLT |
| FleshTek | 05 | Betriebsrat | betriebsrat_boss.gd | betriebsrat_boss.tscn | Spambot_Spritesheet (Platzhalter) | SPRITE FEHLT |
| recycling | 06 | Schrottgolem + Aktenvernichter | Beide vorhanden | Beide vorhanden | Platzhalter (pl_schrottsammler/ausgestossener) | SPRITES FEHLEN |
| Server Biome | 07 | Der Server | der_server_boss.gd | der_server_boss.tscn | Enemies1_grid_04.png | OK |
| Gym | 08 | Betriebspruefer + Fitnessinstruktor + AGO | Alle vorhanden | Alle vorhanden | Sprites vorhanden (nicht verknuepft) | WIRING FEHLT |
| Cloud | 09 | Der Server (wiederverwendet) | der_server_boss.gd | der_server_boss.tscn | Enemies1_grid_04.png | OK |

---

#### 2. Fehlende Sprites — KRITISCH (muessen erstellt werden)

| Was | Zweck | Nano Banana Prompt |
|-----|-------|-------------------|
| pl_schrottgolem_boss.png | recycling Mini-Boss | Siehe Abschnitt 6.1 |
| pl_aktenvernichter_boss.png | recycling Haupt-Boss | Siehe Abschnitt 6.1 |
| der_chefkoch_boss.png (dediziert) | Kantine Boss (nutzt aktuell Spambot-Sprite) | Sprite existiert in paperless/sliced/ — falscher Ort |

---

#### 3. Sprites vorhanden aber NICHT verknuepft in .tscn

Diese Sprites liegen auf der Platte, werden aber von keiner Scene referenziert:

##### 3.1 Gym (assets/sliced_assets/gym/sliced/)

| Sprite | Zugehoeriges Scene | Problem |
|--------|-------------------|---------|
| gym_betriebspruefer.png | gym_betriebspruefer.tscn | Scene referenziert kein Sprite |
| gym_personal_trainer.png | gym_personal_trainer.tscn | Scene referenziert kein Sprite |
| gym_protein_shaker.png | gym_protein_shaker.tscn | Scene referenziert kein Sprite |
| gym_kpi_monster.png | gym_kpi_monster.tscn | Scene referenziert kein Sprite |
| gym_spinning_klasse.png | gym_spinning_klasse.tscn | Scene referenziert kein Sprite |
| gym_fitnessinstruktor.png | - | Nicht zugeordnet |
| gym_aktionaer.png | - | AGO Sub-Boss Sprite, nicht zugeordnet |
| der_fitnessinstruktor_boss.png | der_fitnessinstruktor_boss.tscn | Scene referenziert kein Sprite |
| die_ago_boss.png | die_ago_boss.tscn | Scene referenziert kein Sprite |

##### 3.2 FleshTek (assets/sliced_assets/fleshtek/sliced/)

| Sprite | Zugehoeriges Scene | Problem |
|--------|-------------------|---------|
| ft_autonomer_arm.png | ft_autonomer_arm.tscn | Scene referenziert kein Sprite |
| ft_biomasse_blob.png | ft_biomasse_blob.tscn | Scene referenziert kein Sprite |
| ft_debugger.png | ft_debugger.tscn | Scene referenziert kein Sprite |
| ft_projektmanager.png | ft_projektmanager.tscn | Scene referenziert kein Sprite |
| ft_revisions_loop.png | ft_revisions_loop.tscn | Scene referenziert kein Sprite |
| ft_betriebsrat_fusion.png | ft_betriebsrat_fusion.tscn | Scene referenziert kein Sprite |
| ft_betriebsrat_member_a.png | - | Boss-Komponente |
| ft_betriebsrat_member_b.png | - | Boss-Komponente |
| ft_betriebsrat_member_c.png | - | Boss-Komponente |

##### 3.3 Cloud (assets/sliced_assets/cloud/sliced/)

| Sprite | Scene | Problem |
|--------|-------|---------|
| der_server_boss_p1.png | - | Boss Phase-1 Sprite, nicht zugeordnet |
| der_server_boss_p3.png | - | Boss Phase-3 Sprite, nicht zugeordnet |
| ds_datenpaket.png | ds_datenpaket.tscn | Nutzt Spambot_Spritesheet statt eigenem Sprite |
| ds_integritaet.png | ds_integritaet.tscn | Nutzt healbot_MkII_Spritesheet statt eigenem |
| ds_korrumpiert.png | ds_korrumpiert.tscn | Nutzt Cubicle_Drone_Spritesheet statt eigenem |

---

#### 4. Scenes ohne jegliches Sprite-Asset (17 Stueck)

| Scene | Typ | Prioritaet |
|-------|-----|-----------|
| der_fitnessinstruktor_boss | Boss | HOCH — Sprite vorhanden, nur nicht verknuepft |
| die_ago_boss | Boss | HOCH — Sprite vorhanden, nur nicht verknuepft |
| gym_betriebspruefer | Mini-Boss | HOCH — Sprite vorhanden, nur nicht verknuepft |
| gym_personal_trainer | Named Enemy | MITTEL |
| gym_protein_shaker | Named Enemy | MITTEL |
| gym_kpi_monster | Named Enemy | MITTEL |
| gym_spinning_klasse | Named Enemy | MITTEL |
| gym_perf_zone | Gym Enemy | MITTEL |
| ft_autonomer_arm | FleshTek Enemy | MITTEL |
| ft_biomasse_blob | FleshTek Enemy | MITTEL |
| ft_debugger | FleshTek Enemy | MITTEL |
| ft_projektmanager | FleshTek Enemy | MITTEL |
| ft_revisions_loop | FleshTek Enemy | MITTEL |
| ft_betriebsrat_fusion | FleshTek Boss | MITTEL |
| hr_tribunal | Komposit-Boss | NIEDRIG — nutzt hr_manager/compliance/reviewer Instanzen |
| kantine_pfuetze | Kantine Effekt | NIEDRIG — evtl. prozedural |
| ally_drone | Alliierter | NIEDRIG |

---

#### 5. SFX-Status

| Kategorie | Status | Fehlend |
|-----------|--------|---------|
| Waffen-Sounds | OK (30+) | - |
| Player-Hit | OK (11 Chars) | - |
| Enemy-Death | OK | - |
| Boss SFX CEO/FleshTek/Server | OK | - |
| Gym Boss SFX | FEHLT | boss_gym_spawn, boss_gym_phase2, boss_gym_slam, gym_enemy_death |
| recycling SFX | FEHLT | pl_boss_spawn, pl_boss_slam, pl_boss_shred, pl_enemy_death |
| Cloud SFX | FEHLT | cloud_boss_spawn, cloud_glitch_sfx |
| Kantine Boss SFX | FEHLT | chefkoch_tagesmenü, chefkoch_rage |
| Pickup SFX | OK | - |
| UI SFX | OK | - |

---

#### 6. Nano Banana Prompts (fehlende Sprites)

##### 6.1 recycling Bosse (2 Sprites, 1 Sheet)

```
Pixel art sprite sheet, 2048x1024px, 2 columns x 1 row grid, transparent background
(pure magenta #F705F9 background for chroma key removal), isometric top-down perspective,
dark underground/basement setting, rusty orange-brown lighting, each sprite centered in
its 1024x1024 cell.

Characters (left to right):
1. DER SCHROTTGOLEM: Massive humanoid golem assembled from office junk — broken
   monitors, keyboard keys, bent filing cabinet plates, tangled cables for sinew.
   Glowing orange eyes behind a cracked CRT monitor head. Heavy, imposing posture.
   Rust and grease stains. ~140px tall at game scale.

2. DER AKTENVERNICHTER: Industrial paper shredder mutated into a walking nightmare.
   Toothy shredder maw as stomach, arms made of document rollers, paper confetti
   trailing from joints. Red warning lights on shoulders. Business tie stuck in the
   teeth. Aggressive forward-leaning stance. ~110px tall at game scale.

Style: 16-bit pixel art, MMC game aesthetic, same style as existing pl_ausgestossener.png
and pl_schrottsammler.png sprites. No anti-aliasing. Clean pixel outlines. Dark,
industrial recycling basement aesthetic.
```

##### 6.2 Der Chefkoch (Kantine Boss, 1 Sprite)

Sprite existiert bereits unter `assets/sliced_assets/recycling/sliced/der_chefkoch_boss.png` — muss nach `assets/sliced_assets/Kantine/sliced/` verschoben und in `der_chefkoch_boss.tscn` verknuepft werden.

##### 6.3 Gym Boss SFX (ElevenLabs)

| SFX | Beschreibung |
|-----|-------------|
| boss_gym_spawn | Power-up Gym-Intercom-Jingle, verzerrt, Hantelplatten klirren |
| boss_gym_phase2 | Laufband-Alarm + Protein-Shaker-Explosion |
| boss_gym_slam | Schwere Langhantel-Drop + Boden-Impact-Reverb |
| gym_enemy_death | Kurzer erschoepfter Seufzer + Sportgeraet-Crash |

##### 6.4 recycling Boss SFX (ElevenLabs)

| SFX | Beschreibung |
|-----|-------------|
| pl_boss_spawn | Metallisches Knarzen + rostige Ketten + Schrott-Kollaps |
| pl_boss_slam | Schwerer Boden-Aufprall + Beton-Riss + Staub |
| pl_boss_shred | Papier-Schredder-Motor + Reiss-Geraeusch + Metall-Kreischen |
| pl_enemy_death | Metallisches Klappern + Schrott-Fall + Echo |

---

#### 7. Zusammenfassung nach Prioritaet

##### KRITISCH (Spielfunktion betroffen)
1. 9 Gym-Scenes (Named + Bosse) ohne Sprite-Verknuepfung in .tscn
2. 6 FleshTek-Scenes ohne Sprite-Verknuepfung in .tscn
3. 3 DS-Gegner (Cloud/Server) nutzen falsche Sprites

##### HOCH (Visuelle Qualitaet)
4. 2 recycling-Boss-Sprites muessen erstellt werden
5. Der Chefkoch Boss-Sprite umziehen (paperless → kantine)
6. Gym/recycling/Cloud Boss SFX erstellen

##### MITTEL (Polish)
7. Ungenutzte Sprites aufraeumen (62 Dateien)
8. Kantine-Pfuetze implementieren
9. Ally-Drone Sprite

##### NIEDRIG
10. Buero-Arena Entscheidung (Assets vorhanden, kein arena_main.gd)

### Assets Migration Preview — 2026-04-20

<details><summary>Sources</summary>

- `docs/superpowers/plans/artifacts/migration_preview-2026-04-20.md`

</details>

**Scope:** meat-machine-cycle/assets/ — 815 files classified.
**Spec:** docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md
**Full TSV:** migration_preview-2026-04-20.tsv

#### Summary

| Confidence | Count |
|------------|-------|
| CERTAIN    | 518   |
| PROPOSED   | 117   |
| MANUAL     | 130   |
| ARCHIVE    | 50    |
| **Total**  | 815   |

#### By Target Top-Level

| Target | Count | Example |
|--------|-------|---------|
| biomes/01_office/ | 81 | Motivational_Poster.png -> biomes/01_office/decorations/motivational_poster.png |
| biomes/02_server_room/ | 39 | Server_Floor.png -> biomes/02_server_room/backgrounds/server_floor.png |
| biomes/03_ceo/ | 54 | CEO-Floor.png -> biomes/03_ceo/backgrounds/ceo_floor.png |
| biomes/04_cafeteria/ | 43 | bosses/5_kantine/Chefkoch_Boss1.png -> biomes/04_cafeteria/enemies/bosses/der_chefkoch/chefkoch_boss1.png |
| biomes/05_fleshtek_lab/ | 33 | bosses/6_fleshtek_lab/CWO_Boss2.png -> biomes/05_fleshtek_lab/enemies/bosses/chief_wellbeing_officer/cwo_boss2.png |
| biomes/06_recycling/ | 42 | bosses/4_recycling/aktenvernichter_Boss3.png -> biomes/06_recycling/enemies/bosses/pl_aktenvernichter/aktenvernichter_boss3.png |
| biomes/07_fleshtek_outpost/ | 7 | bosses/7_fleshtek_outpost/chief_biologist_Boss2.png -> biomes/07_fleshtek_outpost/enemies/bosses/chef_biologin/chief_biologist_boss2.png |
| biomes/08_gym/ | 66 | bosses/8_gym/fitness_instructor_Boss1.png -> biomes/08_gym/enemies/bosses/der_fitnessinstruktor/fitness_instructor_boss1.png |
| biomes/09_cloud/ | 15 | sliced_assets/cloud/sliced/der_server_boss_p1.png -> biomes/09_cloud/tiles/slices/der_server_boss_p1.png |
| biomes/shared/ | 0 | (empty) |
| characters/ | 41 | characters/Carmen.png -> characters/carmen/carmen.png |
| weapons/ | 61 | characters/Mikrowelle.png -> weapons/mikrowelle.png |
| pickups/ | 3 | drops/Chips.png -> pickups/chips.png |
| vfx/ | 4 | nebel1.png -> vfx/nebel1.png |
| ui/ | 31 | ui/Formular_Options_Background.png -> ui/formular_options_background.png |
| fonts/ | 26 | fonts/BarlowCondensed-ExtraBold.woff2 -> fonts/barlowcondensed_extrabold.woff2 |
| shaders/ | 8 | shaders/card_glitch.gdshader -> shaders/card_glitch.gdshader |
| music/ | 24 | music/ClawMachineGames - MMC OST Track  0 - MMC Title Track.mp3 -> music/menus/clawmachinegames_mmc_ost_track_0_mmc_title_track.mp3 |
| sfx/ | 108 | sfx/Biohazard_Gun_sound.mp3 -> sfx/weapons/biohazard_gun_sound.mp3 |
| old_archived/ | 129 | characters/Klaus-gen-6ef68a3e-bac4-42ee-9ae5-fafdef8a5e0f.png -> old_archived/klaus_gen_6ef68a3e_bac4_42ee_9ae5_fafdef8a5e0f.png |

#### MANUAL Review Required (130)

- `enemies/gym/gym_enemies_01.png` -> `biomes/08_gym/enemies/trash/unknown/gym_enemies_01.png` — rule:enemies_gym_no_match
- `enemies/gym/gym_enemies_01b.png` -> `biomes/08_gym/enemies/trash/unknown/gym_enemies_01b.png` — rule:enemies_gym_no_match
- `enemies/gym/gym_enemies_02.png` -> `biomes/08_gym/enemies/trash/unknown/gym_enemies_02.png` — rule:enemies_gym_no_match
- `enemies/gym/gym_enemies_02_backup.png` -> `biomes/08_gym/enemies/trash/unknown/gym_enemies_02_backup.png` — rule:enemies_gym_no_match
- `sfx/Explosion1.wav` -> `sfx/enemies/explosion1.wav` — rule:sfx_unmatched
- `sfx/Microwave Sound.mp3` -> `sfx/enemies/microwave_sound.mp3` — rule:sfx_unmatched
- `sfx/Splatter_Machine.png` -> `sfx/enemies/splatter_machine.png` — rule:sfx_unmatched
- `sfx/Splatter_Meat.png` -> `sfx/enemies/splatter_meat.png` — rule:sfx_unmatched
- `sfx/Splatter_green.png` -> `sfx/enemies/splatter_green.png` — rule:sfx_unmatched
- `sfx/Staubsauger_3000_sound.mp3` -> `sfx/enemies/staubsauger_3000_sound.mp3` — rule:sfx_unmatched
- `sfx/Toast.wav` -> `sfx/enemies/toast.wav` — rule:sfx_unmatched
- `sfx/boss_tribunal_down.mp3` -> `sfx/bosses/01_office/boss_tribunal_down.mp3` — rule:sfx_boss_unmatched
- `sfx/boss_tribunal_revive.mp3` -> `sfx/bosses/01_office/boss_tribunal_revive.mp3` — rule:sfx_boss_unmatched
- `sfx/boss_tribunal_shield.mp3` -> `sfx/bosses/01_office/boss_tribunal_shield.mp3` — rule:sfx_boss_unmatched
- `sfx/explosion.wav` -> `sfx/enemies/explosion.wav` — rule:sfx_unmatched
- `sfx/levelup.wav` -> `sfx/enemies/levelup.wav` — rule:sfx_unmatched
- `sfx/powerful_explosion.mp3` -> `sfx/enemies/powerful_explosion.mp3` — rule:sfx_unmatched
- `sfx/sci-fi_laser_pew.mp3` -> `sfx/enemies/sci_fi_laser_pew.mp3` — rule:sfx_unmatched
- `sfx/sfx_1772789134662.mp3` -> `sfx/enemies/sfx_1772789134662.mp3` — rule:sfx_unmatched
- `sfx/shoot_aktenkoffer.mp3` -> `sfx/enemies/shoot_aktenkoffer.mp3` — rule:sfx_unmatched
- `sfx/shoot_biohazard.mp3` -> `sfx/enemies/shoot_biohazard.mp3` — rule:sfx_unmatched
- `sfx/shoot_co2_feuerloescher.mp3` -> `sfx/enemies/shoot_co2_feuerloescher.mp3` — rule:sfx_unmatched
- `sfx/shoot_flammenwerfer.mp3` -> `sfx/enemies/shoot_flammenwerfer.mp3` — rule:sfx_unmatched
- `sfx/shoot_gas9.mp3` -> `sfx/enemies/shoot_gas9.mp3` — rule:sfx_unmatched
- `sfx/shoot_heftklammer.mp3` -> `sfx/enemies/shoot_heftklammer.mp3` — rule:sfx_unmatched
- `sfx/shoot_kabelpeitsche.mp3` -> `sfx/enemies/shoot_kabelpeitsche.mp3` — rule:sfx_unmatched
- `sfx/shoot_kettensaege.mp3` -> `sfx/enemies/shoot_kettensaege.mp3` — rule:sfx_unmatched
- `sfx/shoot_locher.mp3` -> `sfx/enemies/shoot_locher.mp3` — rule:sfx_unmatched
- `sfx/shoot_meeting_protokoll.mp3` -> `sfx/enemies/shoot_meeting_protokoll.mp3` — rule:sfx_unmatched
- `sfx/shoot_megaphon.mp3` -> `sfx/enemies/shoot_megaphon.mp3` — rule:sfx_unmatched
- `sfx/shoot_mikrowelle.mp3` -> `sfx/enemies/shoot_mikrowelle.mp3` — rule:sfx_unmatched
- `sfx/shoot_pager_bombe.wav` -> `sfx/enemies/shoot_pager_bombe.wav` — rule:sfx_unmatched
- `sfx/shoot_papier_shuriken.mp3` -> `sfx/enemies/shoot_papier_shuriken.mp3` — rule:sfx_unmatched
- `sfx/shoot_ping.mp3` -> `sfx/enemies/shoot_ping.mp3` — rule:sfx_unmatched
- `sfx/shoot_powerpoint.mp3` -> `sfx/enemies/shoot_powerpoint.mp3` — rule:sfx_unmatched
- `sfx/shoot_pp_burst.mp3` -> `sfx/enemies/shoot_pp_burst.mp3` — rule:sfx_unmatched
- `sfx/shoot_pp_click.mp3` -> `sfx/enemies/shoot_pp_click.mp3` — rule:sfx_unmatched
- `sfx/shoot_pp_glitch.mp3` -> `sfx/enemies/shoot_pp_glitch.mp3` — rule:sfx_unmatched
- `sfx/shoot_pp_pierce.mp3` -> `sfx/enemies/shoot_pp_pierce.mp3` — rule:sfx_unmatched
- `sfx/shoot_pp_wumm.mp3` -> `sfx/enemies/shoot_pp_wumm.mp3` — rule:sfx_unmatched
- `sfx/shoot_redacted.mp3` -> `sfx/enemies/shoot_redacted.mp3` — rule:sfx_unmatched
- `sfx/shoot_schluessel.mp3` -> `sfx/enemies/shoot_schluessel.mp3` — rule:sfx_unmatched
- `sfx/shoot_staubsauger.mp3` -> `sfx/enemies/shoot_staubsauger.mp3` — rule:sfx_unmatched
- `sfx/shoot_tabelle.mp3` -> `sfx/enemies/shoot_tabelle.mp3` — rule:sfx_unmatched
- `sfx/shoot_taschenmesser.mp3` -> `sfx/enemies/shoot_taschenmesser.mp3` — rule:sfx_unmatched
- `sfx/shoot_toaster.wav` -> `sfx/enemies/shoot_toaster.wav` — rule:sfx_unmatched
- `sfx/shoot_toaster_2.wav` -> `sfx/enemies/shoot_toaster_2.wav` — rule:sfx_unmatched
- `sfx/shoot_toaster_arm.mp3` -> `sfx/enemies/shoot_toaster_arm.mp3` — rule:sfx_unmatched
- `sfx/shoot_usb_granate.mp3` -> `sfx/enemies/shoot_usb_granate.mp3` — rule:sfx_unmatched
- `sfx/shoot_violation.mp3` -> `sfx/enemies/shoot_violation.mp3` — rule:sfx_unmatched
- `sfx/shoot_wischmopp.mp3` -> `sfx/enemies/shoot_wischmopp.mp3` — rule:sfx_unmatched
- `sliced_assets/Assets_Objects_rusted.png` -> `old_archived/assets_objects_rusted.png` — rule:sliced_flat_unclassified
- `sliced_assets/Assets_clean_rusted_rotten_1.png` -> `old_archived/assets_clean_rusted_rotten_1.png` — rule:sliced_flat_unclassified
- `sliced_assets/Assets_clean_rusted_rotten_2.png` -> `old_archived/assets_clean_rusted_rotten_2.png` — rule:sliced_flat_unclassified
- `sliced_assets/Walls.png` -> `old_archived/walls.png` — rule:sliced_flat_unclassified
- `sliced_assets/clean/chair.png` -> `old_archived/chair.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/clutter.png` -> `old_archived/clutter.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/computer_desk.png` -> `old_archived/computer_desk.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/desk.png` -> `old_archived/desk.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/potted_plant.png` -> `old_archived/potted_plant.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/trash_can.png` -> `old_archived/trash_can.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/clean/water_dispenser.png` -> `old_archived/water_dispenser.png` — rule:sliced_subdir_manual:clean
- `sliced_assets/output/buero_object_aktenschrank.png` -> `old_archived/buero_object_aktenschrank.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_buerostuhl.png` -> `old_archived/buero_object_buerostuhl.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_hdd.png` -> `old_archived/buero_object_hdd.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_muelleimer.png` -> `old_archived/buero_object_muelleimer.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_pflanze.png` -> `old_archived/buero_object_pflanze.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_placeholder.png` -> `old_archived/buero_object_placeholder.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_schreibtisch.png` -> `old_archived/buero_object_schreibtisch.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_trennwand.png` -> `old_archived/buero_object_trennwand.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/buero_object_whiteboard.png` -> `old_archived/buero_object_whiteboard.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_01.png` -> `old_archived/unsliced1_rotated_v2_asset_01.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_02.png` -> `old_archived/unsliced1_rotated_v2_asset_02.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_03.png` -> `old_archived/unsliced1_rotated_v2_asset_03.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_04.png` -> `old_archived/unsliced1_rotated_v2_asset_04.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_05.png` -> `old_archived/unsliced1_rotated_v2_asset_05.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_06.png` -> `old_archived/unsliced1_rotated_v2_asset_06.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_07.png` -> `old_archived/unsliced1_rotated_v2_asset_07.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_08.png` -> `old_archived/unsliced1_rotated_v2_asset_08.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_09.png` -> `old_archived/unsliced1_rotated_v2_asset_09.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_10.png` -> `old_archived/unsliced1_rotated_v2_asset_10.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_11.png` -> `old_archived/unsliced1_rotated_v2_asset_11.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_12.png` -> `old_archived/unsliced1_rotated_v2_asset_12.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_13.png` -> `old_archived/unsliced1_rotated_v2_asset_13.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_14.png` -> `old_archived/unsliced1_rotated_v2_asset_14.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_rotated_v2_asset_15.png` -> `old_archived/unsliced1_rotated_v2_asset_15.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_01.png` -> `old_archived/unsliced1_v2_asset_01.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_02.png` -> `old_archived/unsliced1_v2_asset_02.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_03.png` -> `old_archived/unsliced1_v2_asset_03.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_04.png` -> `old_archived/unsliced1_v2_asset_04.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_05.png` -> `old_archived/unsliced1_v2_asset_05.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_06.png` -> `old_archived/unsliced1_v2_asset_06.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_07.png` -> `old_archived/unsliced1_v2_asset_07.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_08.png` -> `old_archived/unsliced1_v2_asset_08.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_09.png` -> `old_archived/unsliced1_v2_asset_09.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_10.png` -> `old_archived/unsliced1_v2_asset_10.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_11.png` -> `old_archived/unsliced1_v2_asset_11.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_12.png` -> `old_archived/unsliced1_v2_asset_12.png` — rule:sliced_subdir_manual:output
- `sliced_assets/output/unsliced1_v2_asset_13.png` -> `old_archived/unsliced1_v2_asset_13.png` — rule:sliced_subdir_manual:output
- `sliced_assets/rotted/chair.png` -> `old_archived/chair.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/clutter.png` -> `old_archived/clutter.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/computer_desk.png` -> `old_archived/computer_desk.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/desk.png` -> `old_archived/desk.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/garbage/rotted_asset_05.png` -> `old_archived/rotted_asset_05.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/garbage/rotted_asset_06.png` -> `old_archived/rotted_asset_06.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/garbage/rotted_asset_10.png` -> `old_archived/rotted_asset_10.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/garbage/rotted_asset_11.png` -> `old_archived/rotted_asset_11.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/garbage/rotted_asset_12.png` -> `old_archived/rotted_asset_12.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/potted_plant.png` -> `old_archived/potted_plant.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/trash_can.png` -> `old_archived/trash_can.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rotted/water_dispenser.png` -> `old_archived/water_dispenser.png` — rule:sliced_subdir_manual:rotted
- `sliced_assets/rusted/chair.png` -> `old_archived/chair.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/clutter.png` -> `old_archived/clutter.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/computer_desk.png` -> `old_archived/computer_desk.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/desk.png` -> `old_archived/desk.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_04.png` -> `old_archived/rusted_asset_04.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_07.png` -> `old_archived/rusted_asset_07.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_08.png` -> `old_archived/rusted_asset_08.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_10.png` -> `old_archived/rusted_asset_10.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_12.png` -> `old_archived/rusted_asset_12.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/garbage/rusted_asset_13.png` -> `old_archived/rusted_asset_13.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/potted_plant.png` -> `old_archived/potted_plant.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/trash_can.png` -> `old_archived/trash_can.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/rusted/water_dispenser.png` -> `old_archived/water_dispenser.png` — rule:sliced_subdir_manual:rusted
- `sliced_assets/unsliced1.png` -> `old_archived/unsliced1.png` — rule:sliced_flat_unclassified
- `sliced_assets/unsliced1_rotated.png` -> `old_archived/unsliced1_rotated.png` — rule:sliced_flat_unclassified
- `tiles/Ground_mint1_rotten_tile.png` -> `old_archived/ground_mint1_rotten_tile.png` — rule:tiles_flat_generic
- `tiles/Ground_mint1_tile.png` -> `old_archived/ground_mint1_tile.png` — rule:tiles_flat_generic
- `tiles/Ground_rusted_main_tile.png` -> `old_archived/ground_rusted_main_tile.png` — rule:tiles_flat_generic
- `tiles/Ground_rusty1.png` -> `old_archived/ground_rusty1.png` — rule:tiles_flat_generic

#### ARCHIVE Candidates (50)

- `characters/Klaus-gen-6ef68a3e-bac4-42ee-9ae5-fafdef8a5e0f.png` -> `old_archived/klaus_gen_6ef68a3e_bac4_42ee_9ae5_fafdef8a5e0f.png` — rule:archive_override
- `enemies/Firewall_Spritesheet_old.png` -> `old_archived/firewall_spritesheet_old.png` — rule:archive_override
- `enemies/Firewall_old.png` -> `old_archived/firewall_old.png` — rule:archive_override
- `enemies/Spambot_Spritesheet_old.png` -> `old_archived/spambot_spritesheet_old.png` — rule:archive_override
- `enemies/Spambot_old.png` -> `old_archived/spambot_old.png` — rule:archive_override
- `enemies/gen-dd66957f-bde1-4abc-a9d7-b6128c1bb938.png` -> `old_archived/gen_dd66957f_bde1_4abc_a9d7_b6128c1bb938.png` — rule:archive_override
- `music/MMC OST - Industrial (1).mp3` -> `old_archived/mmc_ost_industrial_1.mp3` — rule:archive_override
- `music/MMC OST - Metal (1).mp3` -> `old_archived/mmc_ost_metal_1.mp3` — rule:archive_override
- `music/MMC OST - Techno (1).mp3` -> `old_archived/mmc_ost_techno_1.mp3` — rule:archive_override
- `music/MMC OST - unsetteling (1).mp3` -> `old_archived/mmc_ost_unsetteling_1.mp3` — rule:archive_override
- `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_09_Spritesheet6x6_old.png` -> `old_archived/ceo_enemies1_grid_09_spritesheet6x6_old.png` — rule:archive_override
- `tiles/Beach/Beach1 (1).png` -> `old_archived/beach1_1.png` — rule:archive_override
- `tiles/Beach/Beach1 (3).png` -> `old_archived/beach1_3.png` — rule:archive_override
- `tiles/Beach/Beach1 (4).png` -> `old_archived/beach1_4.png` — rule:archive_override
- `tiles/Beach/Beach1 (5).png` -> `old_archived/beach1_5.png` — rule:archive_override
- `tiles/Beach/Beach1 (6).png` -> `old_archived/beach1_6.png` — rule:archive_override
- `tiles/Beach/Beach1 (7).png` -> `old_archived/beach1_7.png` — rule:archive_override
- `tiles/Beach/Beach1 (8).png` -> `old_archived/beach1_8.png` — rule:archive_override
- `tiles/Beach/Beach1 (9).png` -> `old_archived/beach1_9.png` — rule:archive_override
- `tiles/Beach1 (2).png` -> `old_archived/beach1_2.png` — rule:archive_override
- `tiles/Parking_Lot/Parking_Lot1_0.png` -> `old_archived/parking_lot1_0.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_1.png` -> `old_archived/parking_lot1_1.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_2.png` -> `old_archived/parking_lot1_2.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_3.png` -> `old_archived/parking_lot1_3.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_4.png` -> `old_archived/parking_lot1_4.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_5.png` -> `old_archived/parking_lot1_5.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_6.png` -> `old_archived/parking_lot1_6.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot1_7.png` -> `old_archived/parking_lot1_7.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_0.png` -> `old_archived/parking_lot_new_0.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_1.png` -> `old_archived/parking_lot_new_1.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_2.png` -> `old_archived/parking_lot_new_2.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_3.png` -> `old_archived/parking_lot_new_3.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_4.png` -> `old_archived/parking_lot_new_4.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_5.png` -> `old_archived/parking_lot_new_5.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_6.png` -> `old_archived/parking_lot_new_6.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot/Parking_Lot_new_7.png` -> `old_archived/parking_lot_new_7.png` — rule:tiles_subdir_archived:Parking_Lot
- `tiles/Parking_Lot1.png` -> `old_archived/parking_lot1.png` — rule:tiles_flat_archived
- `tiles/Parking_Lot_new.png` -> `old_archived/parking_lot_new.png` — rule:tiles_flat_archived
- `tiles/Tech/Tech_Floor2_6.png` -> `old_archived/tech_floor2_6.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_0.png` -> `old_archived/tech_floor_0.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_1.png` -> `old_archived/tech_floor_1.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_2.png` -> `old_archived/tech_floor_2.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_3.png` -> `old_archived/tech_floor_3.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_4.png` -> `old_archived/tech_floor_4.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_5.png` -> `old_archived/tech_floor_5.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_6.png` -> `old_archived/tech_floor_6.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech/Tech_Floor_7.png` -> `old_archived/tech_floor_7.png` — rule:tiles_subdir_archived:Tech
- `tiles/Tech_Floor.png` -> `old_archived/tech_floor.png` — rule:tiles_flat_archived
- `tiles/Tech_Floor2.png` -> `old_archived/tech_floor2.png` — rule:tiles_flat_archived
- `weapons/Flammenwerfer_Kaffeekanne_old.png` -> `old_archived/flammenwerfer_kaffeekanne_old.png` — rule:archive_override

#### Detailed Per-Biome Listings

##### biomes/01_office/ (81)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `Office.png` | `biomes/01_office/backgrounds/office.png` | CERTAIN |
| `Motivational_Poster.png` | `biomes/01_office/decorations/motivational_poster.png` | CERTAIN |
| `bosses/1_buero/Department_Head_Boss2.png` | `biomes/01_office/enemies/bosses/abteilungsleiter/department_head_boss2.png` | CERTAIN |
| `enemies/Der Abteilungsleiter - Mini Boss.png` | `biomes/01_office/enemies/bosses/abteilungsleiter/der_abteilungsleiter_mini_boss.png` | PROPOSED |
| `enemies/Der Abteilungsleiter - Mini Boss_Spritesheet6x6.png` | `biomes/01_office/enemies/bosses/abteilungsleiter/der_abteilungsleiter_mini_boss_spritesheet6x6.png` | PROPOSED |
| `bosses/1_buero/CEO_Mech_Boss3.png` | `biomes/01_office/enemies/bosses/ceo_mech/ceo_mech_boss3.png` | CERTAIN |
| `enemies/boss1.png` | `biomes/01_office/enemies/bosses/printer_jam/boss1.png` | PROPOSED |
| `enemies/boss1_spritesheet.png` | `biomes/01_office/enemies/bosses/printer_jam/boss1_spritesheet.png` | PROPOSED |
| `enemies/boss1_Spritesheet_2nd_stage.png` | `biomes/01_office/enemies/bosses/printer_jam/boss1_spritesheet_2nd_stage.png` | PROPOSED |
| `enemies/Printer Jam - Mini Boss.png` | `biomes/01_office/enemies/bosses/printer_jam/printer_jam_mini_boss.png` | PROPOSED |
| `enemies/Printer Jam - Mini Boss_Projectile.png` | `biomes/01_office/enemies/bosses/printer_jam/printer_jam_mini_boss_projectile.png` | PROPOSED |
| `bosses/1_buero/PrinterJam_Boss1.png` | `biomes/01_office/enemies/bosses/printer_jam/printerjam_boss1.png` | CERTAIN |
| `enemies/Cliboard_Karen.png` | `biomes/01_office/enemies/trash/clipboard_karen/cliboard_karen.png` | PROPOSED |
| `enemies/Cliboard_Karen_Spritesheet.png` | `biomes/01_office/enemies/trash/clipboard_karen/cliboard_karen_spritesheet.png` | PROPOSED |
| `enemies/Corpo_Agent.png` | `biomes/01_office/enemies/trash/corpo_agent/corpo_agent.png` | PROPOSED |
| `enemies/Corpo_Agent_Spritesheet.png` | `biomes/01_office/enemies/trash/corpo_agent/corpo_agent_spritesheet.png` | PROPOSED |
| `enemies/corpo-drone.png` | `biomes/01_office/enemies/trash/corpo_drone/corpo_drone.png` | PROPOSED |
| `enemies/corpo-drone_Spritesheet6x6.png` | `biomes/01_office/enemies/trash/corpo_drone/corpo_drone_spritesheet6x6.png` | PROPOSED |
| `enemies/Cubicle Drone - Melee Rusher.png` | `biomes/01_office/enemies/trash/cubicle_drone/cubicle_drone_melee_rusher.png` | PROPOSED |
| `enemies/Cubicle Drone - Melee Rusher_Spritesheet6x6.png` | `biomes/01_office/enemies/trash/cubicle_drone/cubicle_drone_melee_rusher_spritesheet6x6.png` | PROPOSED |
| `enemies/Firewall.png` | `biomes/01_office/enemies/trash/firewall/firewall.png` | PROPOSED |
| `enemies/Firewall_Spritesheet6x6.png` | `biomes/01_office/enemies/trash/firewall/firewall_spritesheet6x6.png` | PROPOSED |
| `enemies/floating_excel.png` | `biomes/01_office/enemies/trash/floating_excel/floating_excel.png` | PROPOSED |
| `enemies/floating_excel2.png` | `biomes/01_office/enemies/trash/floating_excel/floating_excel2.png` | PROPOSED |
| `enemies/healbot.png` | `biomes/01_office/enemies/trash/healbot_mkii/healbot.png` | PROPOSED |
| `enemies/healbot_MkII.png` | `biomes/01_office/enemies/trash/healbot_mkii/healbot_mkii.png` | PROPOSED |
| `enemies/healbot_MkII_Spritesheet6x6.png` | `biomes/01_office/enemies/trash/healbot_mkii/healbot_mkii_spritesheet6x6.png` | PROPOSED |
| `enemies/hopper_zecke.png` | `biomes/01_office/enemies/trash/hopper_zecke/hopper_zecke.png` | PROPOSED |
| `enemies/Patch Tuesday-Suicide Runner.png` | `biomes/01_office/enemies/trash/patch_tuesday/patch_tuesday_suicide_runner.png` | PROPOSED |
| `enemies/Patch Tuesday-Suicide Runner_Explosion.png` | `biomes/01_office/enemies/trash/patch_tuesday/patch_tuesday_suicide_runner_explosion.png` | PROPOSED |
| `enemies/Patch Tuesday-Suicide Runner_Spritesheet.png` | `biomes/01_office/enemies/trash/patch_tuesday/patch_tuesday_suicide_runner_spritesheet.png` | PROPOSED |
| `enemies/Spambot.png` | `biomes/01_office/enemies/trash/spam_bot/spambot.png` | PROPOSED |
| `enemies/Spambot_Projectile.png` | `biomes/01_office/enemies/trash/spam_bot/spambot_projectile.png` | PROPOSED |
| `enemies/Spambot_Spritesheet.png` | `biomes/01_office/enemies/trash/spam_bot/spambot_spritesheet.png` | PROPOSED |
| `tiles/carpet_floor1.jpg` | `biomes/01_office/tiles/carpet_floor1.jpg` | PROPOSED |
| `tiles/carpet_floor2.jpg` | `biomes/01_office/tiles/carpet_floor2.jpg` | PROPOSED |
| `tiles/carpet_floor4.jpg` | `biomes/01_office/tiles/carpet_floor4.jpg` | PROPOSED |
| `tiles/carpet_floor6.jpg` | `biomes/01_office/tiles/carpet_floor6.jpg` | PROPOSED |
| `tiles/carpet_floor8.jpg` | `biomes/01_office/tiles/carpet_floor8.jpg` | PROPOSED |
| `tiles/Floor10.jpg` | `biomes/01_office/tiles/floor10.jpg` | PROPOSED |
| `tiles/Floor9.jpg` | `biomes/01_office/tiles/floor9.jpg` | PROPOSED |
| `tiles/Office/new_office_tileset.png` | `biomes/01_office/tiles/new_office_tileset.png` | CERTAIN |
| `tiles/Office1.png` | `biomes/01_office/tiles/office1.png` | PROPOSED |
| `tiles/Office/Office1_0.png` | `biomes/01_office/tiles/office1_0.png` | CERTAIN |
| `tiles/Office/Office1_1.png` | `biomes/01_office/tiles/office1_1.png` | CERTAIN |
| `tiles/Office/Office1_2.png` | `biomes/01_office/tiles/office1_2.png` | CERTAIN |
| `tiles/Office/Office1_3.png` | `biomes/01_office/tiles/office1_3.png` | CERTAIN |
| `tiles/Office/Office1_4.png` | `biomes/01_office/tiles/office1_4.png` | CERTAIN |
| `tiles/Office/Office1_5.png` | `biomes/01_office/tiles/office1_5.png` | CERTAIN |
| `tiles/Office/Office1_6.png` | `biomes/01_office/tiles/office1_6.png` | CERTAIN |
| `tiles/Office/Office1_7.png` | `biomes/01_office/tiles/office1_7.png` | CERTAIN |
| `tiles/Office2.png` | `biomes/01_office/tiles/office2.png` | PROPOSED |
| `tiles/Office/Office2_0.png` | `biomes/01_office/tiles/office2_0.png` | CERTAIN |
| `tiles/Office/Office2_1.png` | `biomes/01_office/tiles/office2_1.png` | CERTAIN |
| `tiles/Office/Office2_2.png` | `biomes/01_office/tiles/office2_2.png` | CERTAIN |
| `tiles/Office/Office2_3.png` | `biomes/01_office/tiles/office2_3.png` | CERTAIN |
| `tiles/Office/Office2_4.png` | `biomes/01_office/tiles/office2_4.png` | CERTAIN |
| `tiles/Office/Office2_5.png` | `biomes/01_office/tiles/office2_5.png` | CERTAIN |
| `tiles/Office/Office2_6.png` | `biomes/01_office/tiles/office2_6.png` | CERTAIN |
| `tiles/Office/Office2_7.png` | `biomes/01_office/tiles/office2_7.png` | CERTAIN |
| `sliced_assets/buero/Buero_Assets_01.png` | `biomes/01_office/tiles/slices/buero_assets_01.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_aktenschrank.png` | `biomes/01_office/tiles/slices/buero_object_aktenschrank.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_buerostuhl.png` | `biomes/01_office/tiles/slices/buero_object_buerostuhl.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_hdd.png` | `biomes/01_office/tiles/slices/buero_object_hdd.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_muelleimer.png` | `biomes/01_office/tiles/slices/buero_object_muelleimer.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_pflanze.png` | `biomes/01_office/tiles/slices/buero_object_pflanze.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_placeholder.png` | `biomes/01_office/tiles/slices/buero_object_placeholder.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_schreibtisch.png` | `biomes/01_office/tiles/slices/buero_object_schreibtisch.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_trennwand.png` | `biomes/01_office/tiles/slices/buero_object_trennwand.png` | CERTAIN |
| `sliced_assets/buero/sliced/buero_object_whiteboard.png` | `biomes/01_office/tiles/slices/buero_object_whiteboard.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_alert.png` | `biomes/01_office/tiles/slices/desk_alert.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_cluttered.png` | `biomes/01_office/tiles/slices/desk_cluttered.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_dual_monitor.png` | `biomes/01_office/tiles/slices/desk_dual_monitor.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_empty.png` | `biomes/01_office/tiles/slices/desk_empty.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_error.png` | `biomes/01_office/tiles/slices/desk_error.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_meatcorp.png` | `biomes/01_office/tiles/slices/desk_meatcorp.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_multi_screen.png` | `biomes/01_office/tiles/slices/desk_multi_screen.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_retro_pc.png` | `biomes/01_office/tiles/slices/desk_retro_pc.png` | CERTAIN |
| `sliced_assets/buero/desks/desk_rusty.png` | `biomes/01_office/tiles/slices/desk_rusty.png` | CERTAIN |
| `sliced_assets/buero/schreibtische1.png` | `biomes/01_office/tiles/slices/schreibtische1.png` | CERTAIN |
| `sliced_assets/buero/schreibtische2.png` | `biomes/01_office/tiles/slices/schreibtische2.png` | CERTAIN |

##### biomes/02_server_room/ (39)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `Server_Floor.png` | `biomes/02_server_room/backgrounds/server_floor.png` | CERTAIN |
| `bosses/2_server_catacombs/Mainframe_Boss1.png` | `biomes/02_server_room/enemies/bosses/mainframe_cluster/mainframe_boss1.png` | CERTAIN |
| `enemies/Boss_v2.png` | `biomes/02_server_room/enemies/trash/boss_v2/boss_v2.png` | PROPOSED |
| `enemies/Boss_v2_spritesheet.png` | `biomes/02_server_room/enemies/trash/boss_v2/boss_v2_spritesheet.png` | PROPOSED |
| `tiles/Server_Room2.png` | `biomes/02_server_room/tiles/server_room2.png` | PROPOSED |
| `tiles/Server_Room/Server_Room2_1.png` | `biomes/02_server_room/tiles/server_room2_1.png` | CERTAIN |
| `tiles/Server_Room/Server_Room2_3.png` | `biomes/02_server_room/tiles/server_room2_3.png` | CERTAIN |
| `tiles/Server_Room/Server_Room2_Edge1.png` | `biomes/02_server_room/tiles/server_room2_edge1.png` | CERTAIN |
| `tiles/Server_Room/Server_Room2_Edge2.png` | `biomes/02_server_room/tiles/server_room2_edge2.png` | CERTAIN |
| `tiles/Server_Room/server_room_new_tiles.png` | `biomes/02_server_room/tiles/server_room_new_tiles.png` | CERTAIN |
| `tiles/Server_Room/Server_Room_Tiles0.png` | `biomes/02_server_room/tiles/server_room_tiles0.png` | CERTAIN |
| `tiles/Server_Room/Server_Room_Tiles1.png` | `biomes/02_server_room/tiles/server_room_tiles1.png` | CERTAIN |
| `tiles/Server_Room/Server_Room_Tiles2.png` | `biomes/02_server_room/tiles/server_room_tiles2.png` | CERTAIN |
| `tiles/Server_Room_Tiles_all.png` | `biomes/02_server_room/tiles/server_room_tiles_all.png` | PROPOSED |
| `tiles/Server_Room/Server_Room_Tiles_all_3.png` | `biomes/02_server_room/tiles/server_room_tiles_all_3.png` | CERTAIN |
| `tiles/Server_Room/Server_Room_Tiles_all_5.png` | `biomes/02_server_room/tiles/server_room_tiles_all_5.png` | CERTAIN |
| `tiles/Server_Room/Server_Room_Tiles_all_6.png` | `biomes/02_server_room/tiles/server_room_tiles_all_6.png` | CERTAIN |
| `sliced_assets/serverroom/Enemies1.png` | `biomes/02_server_room/tiles/slices/enemies1.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_01.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_01.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_02.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_02.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_03.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_03.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_04.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_04.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_05.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_05.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_06.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_06.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_07.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_07.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_08.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_08.png` | CERTAIN |
| `sliced_assets/serverroom/sliced/Enemies1_grid_09.png` | `biomes/02_server_room/tiles/slices/enemies1_grid_09.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props/prop_01.png` | `biomes/02_server_room/tiles/slices/prop_01.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_01.png` | `biomes/02_server_room/tiles/slices/prop_c_01.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_02.png` | `biomes/02_server_room/tiles/slices/prop_c_02.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_03.png` | `biomes/02_server_room/tiles/slices/prop_c_03.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_04.png` | `biomes/02_server_room/tiles/slices/prop_c_04.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_05.png` | `biomes/02_server_room/tiles/slices/prop_c_05.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_06.png` | `biomes/02_server_room/tiles/slices/prop_c_06.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_07.png` | `biomes/02_server_room/tiles/slices/prop_c_07.png` | CERTAIN |
| `sliced_assets/serverroom/sliced_props_c/prop_c_08.png` | `biomes/02_server_room/tiles/slices/prop_c_08.png` | CERTAIN |
| `sliced_assets/serverroom/server_room_props_a.png` | `biomes/02_server_room/tiles/slices/server_room_props_a.png` | CERTAIN |
| `sliced_assets/serverroom/server_room_props_b.png` | `biomes/02_server_room/tiles/slices/server_room_props_b.png` | CERTAIN |
| `sliced_assets/serverroom/server_room_props_c.png` | `biomes/02_server_room/tiles/slices/server_room_props_c.png` | CERTAIN |

##### biomes/03_ceo/ (54)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `CEO-Floor.png` | `biomes/03_ceo/backgrounds/ceo_floor.png` | CERTAIN |
| `bosses/3_CEO_penthouse/Board_Member_Construct_Boss2.png` | `biomes/03_ceo/enemies/bosses/board_member_construct/board_member_construct_boss2.png` | CERTAIN |
| `bosses/3_CEO_penthouse/Board_Member_Construct_Frame1.png` | `biomes/03_ceo/enemies/bosses/board_member_construct/board_member_construct_frame1.png` | CERTAIN |
| `bosses/3_CEO_penthouse/Merger_Megalith_Boss1.png` | `biomes/03_ceo/enemies/bosses/merger_megalith/merger_megalith_boss1.png` | CERTAIN |
| `bosses/3_CEO_penthouse/Reorg_Committee_Boss3.png` | `biomes/03_ceo/enemies/bosses/reorg_committee/reorg_committee_boss3.png` | CERTAIN |
| `enemies/CEO_Mech.png` | `biomes/03_ceo/enemies/trash/ceo_mech/ceo_mech.png` | PROPOSED |
| `enemies/CEO_Mech_Spritesheet6x6.png` | `biomes/03_ceo/enemies/trash/ceo_mech/ceo_mech_spritesheet6x6.png` | PROPOSED |
| `enemies/hr-council-1_Spritesheet6x6.png` | `biomes/03_ceo/enemies/trash/hr_council_1/hr_council_1_spritesheet6x6.png` | PROPOSED |
| `enemies/hr-council-2_Spritesheet6x6.png` | `biomes/03_ceo/enemies/trash/hr_council_2/hr_council_2_spritesheet6x6.png` | PROPOSED |
| `enemies/hr-council-3_Spritesheet6x6.png` | `biomes/03_ceo/enemies/trash/hr_council_3/hr_council_3_spritesheet6x6.png` | PROPOSED |
| `tiles/CEO_Floor.png` | `biomes/03_ceo/tiles/ceo_floor.png` | PROPOSED |
| `tiles/CEO_Floor2.png` | `biomes/03_ceo/tiles/ceo_floor2.png` | PROPOSED |
| `tiles/CEO/CEO_Floor2_0.png` | `biomes/03_ceo/tiles/ceo_floor2_0.png` | CERTAIN |
| `tiles/CEO/CEO_Floor2_3.png` | `biomes/03_ceo/tiles/ceo_floor2_3.png` | CERTAIN |
| `tiles/CEO/CEO_Floor2_4.png` | `biomes/03_ceo/tiles/ceo_floor2_4.png` | CERTAIN |
| `tiles/CEO/CEO_Floor2_5.png` | `biomes/03_ceo/tiles/ceo_floor2_5.png` | CERTAIN |
| `tiles/CEO/CEO_Floor2_6.png` | `biomes/03_ceo/tiles/ceo_floor2_6.png` | CERTAIN |
| `tiles/CEO/CEO_Floor_1.png` | `biomes/03_ceo/tiles/ceo_floor_1.png` | CERTAIN |
| `tiles/CEO/CEO_Floor_2.png` | `biomes/03_ceo/tiles/ceo_floor_2.png` | CERTAIN |
| `tiles/Penthouse_all.png` | `biomes/03_ceo/tiles/penthouse_all.png` | PROPOSED |
| `tiles/Penthouse/Penthouse_all_0.png` | `biomes/03_ceo/tiles/penthouse_all_0.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_1.png` | `biomes/03_ceo/tiles/penthouse_all_1.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_2.png` | `biomes/03_ceo/tiles/penthouse_all_2.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_3.png` | `biomes/03_ceo/tiles/penthouse_all_3.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_4.png` | `biomes/03_ceo/tiles/penthouse_all_4.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_5.png` | `biomes/03_ceo/tiles/penthouse_all_5.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_6.png` | `biomes/03_ceo/tiles/penthouse_all_6.png` | CERTAIN |
| `tiles/Penthouse/Penthouse_all_7.png` | `biomes/03_ceo/tiles/penthouse_all_7.png` | CERTAIN |
| `sliced_assets/CEO-Floor/CEO_Enemies1.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_01.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_01.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_02.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_02.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_03.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_03.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_04.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_04.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_05.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_05.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_05_Spritesheet6x6.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_05_spritesheet6x6.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_06.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_06.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_07.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_07.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_08.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_08.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_09.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_09.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies1_grid_09_Spritesheet6x6.png` | `biomes/03_ceo/tiles/slices/ceo_enemies1_grid_09_spritesheet6x6.png` | CERTAIN |
| `sliced_assets/CEO-Floor/CEO_Enemies2.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_01.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_01.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_02.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_02.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_03.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_03.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_04.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_04.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_05.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_05.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_06.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_06.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_07.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_07.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_07_Spritesheet6x6.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_07_spritesheet6x6.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_08.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_08.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/CEO_Enemies2_grid_09.png` | `biomes/03_ceo/tiles/slices/ceo_enemies2_grid_09.png` | CERTAIN |
| `sliced_assets/CEO-Floor/ceo_props_a.png` | `biomes/03_ceo/tiles/slices/ceo_props_a.png` | CERTAIN |
| `sliced_assets/CEO-Floor/ceo_props_b.png` | `biomes/03_ceo/tiles/slices/ceo_props_b.png` | CERTAIN |
| `sliced_assets/CEO-Floor/sliced/sprite-max-px-36_Spritesheet6x6.png` | `biomes/03_ceo/tiles/slices/sprite_max_px_36_spritesheet6x6.png` | CERTAIN |

##### biomes/04_cafeteria/ (43)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `bosses/5_kantine/Chefkoch_Boss1.png` | `biomes/04_cafeteria/enemies/bosses/der_chefkoch/chefkoch_boss1.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_1.png` | `biomes/04_cafeteria/tiles/kantine_floor_1.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_2.png` | `biomes/04_cafeteria/tiles/kantine_floor_2.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_3.png` | `biomes/04_cafeteria/tiles/kantine_floor_3.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_4.png` | `biomes/04_cafeteria/tiles/kantine_floor_4.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_5.png` | `biomes/04_cafeteria/tiles/kantine_floor_5.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_6.png` | `biomes/04_cafeteria/tiles/kantine_floor_6.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_7.png` | `biomes/04_cafeteria/tiles/kantine_floor_7.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_8.png` | `biomes/04_cafeteria/tiles/kantine_floor_8.png` | CERTAIN |
| `tiles/Kantine/kantine_floor_9.png` | `biomes/04_cafeteria/tiles/kantine_floor_9.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Assets_01.png` | `biomes/04_cafeteria/tiles/slices/kantine_assets_01.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Enemies_1.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_1.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Enemies_2.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_01.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_01.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_02.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_02.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_03.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_03.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_04.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_04.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_05.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_05.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_06.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_06.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_07.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_07.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_08.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_08.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_2_grid_09.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_2_grid_09.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Enemies_3.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_01.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_01.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_02.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_02.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_03.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_03.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_04.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_04.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_05.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_05.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_06.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_06.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_07.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_07.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_08.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_08.png` | CERTAIN |
| `sliced_assets/Kantine/sliced/Kantine_Enemies_3_grid_09.png` | `biomes/04_cafeteria/tiles/slices/kantine_enemies_3_grid_09.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Floor_Tiles.png` | `biomes/04_cafeteria/tiles/slices/kantine_floor_tiles.png` | CERTAIN |
| `sliced_assets/Kantine/Kantine_Floor_Tiles_aufteilung.png` | `biomes/04_cafeteria/tiles/slices/kantine_floor_tiles_aufteilung.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_kasse.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_kasse.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_mikrowelle.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_mikrowelle.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_mikrowelle_gross.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_mikrowelle_gross.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_nass_schild.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_nass_schild.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_ofen_kaputt.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_ofen_kaputt.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_suppentopf.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_suppentopf.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_tablett.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_tablett.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_tellerstapel.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_tellerstapel.png` | CERTAIN |
| `sliced_assets/Kantine/objects/kantine_object_tisch.png` | `biomes/04_cafeteria/tiles/slices/kantine_object_tisch.png` | CERTAIN |

##### biomes/05_fleshtek_lab/ (33)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `bosses/6_fleshtek_lab/agile_transformation_Boss3.png` | `biomes/05_fleshtek_lab/enemies/bosses/agile_transformation/agile_transformation_boss3.png` | CERTAIN |
| `bosses/6_fleshtek_lab/CWO_Boss2.png` | `biomes/05_fleshtek_lab/enemies/bosses/chief_wellbeing_officer/cwo_boss2.png` | CERTAIN |
| `bosses/6_fleshtek_lab/der_betriebsrat__Boss1.png` | `biomes/05_fleshtek_lab/enemies/bosses/der_betriebsrat/der_betriebsrat_boss1.png` | CERTAIN |
| `enemies/Fleischwolf_KI_2_Spritesheet6x6.png` | `biomes/05_fleshtek_lab/enemies/trash/fleischwolf_ki/fleischwolf_ki_2_spritesheet6x6.png` | PROPOSED |
| `enemies/Fleischwolf_KI_Spritesheet6x6.png` | `biomes/05_fleshtek_lab/enemies/trash/fleischwolf_ki/fleischwolf_ki_spritesheet6x6.png` | PROPOSED |
| `tiles/FleshTek/FleshTek_Enemies_1.png` | `biomes/05_fleshtek_lab/tiles/fleshtek_enemies_1.png` | CERTAIN |
| `tiles/Lab1.png` | `biomes/05_fleshtek_lab/tiles/lab1.png` | PROPOSED |
| `tiles/FleshTek/Lab1_0.png` | `biomes/05_fleshtek_lab/tiles/lab1_0.png` | CERTAIN |
| `tiles/FleshTek/Lab1_1.png` | `biomes/05_fleshtek_lab/tiles/lab1_1.png` | CERTAIN |
| `tiles/FleshTek/Lab1_2.png` | `biomes/05_fleshtek_lab/tiles/lab1_2.png` | CERTAIN |
| `tiles/FleshTek/Lab1_3.png` | `biomes/05_fleshtek_lab/tiles/lab1_3.png` | CERTAIN |
| `tiles/FleshTek/Lab1_4.png` | `biomes/05_fleshtek_lab/tiles/lab1_4.png` | CERTAIN |
| `tiles/FleshTek/Lab1_5.png` | `biomes/05_fleshtek_lab/tiles/lab1_5.png` | CERTAIN |
| `tiles/FleshTek/Lab1_6.png` | `biomes/05_fleshtek_lab/tiles/lab1_6.png` | CERTAIN |
| `sliced_assets/fleshtek/FleshTek_Objects_01.png` | `biomes/05_fleshtek_lab/tiles/slices/fleshtek_objects_01.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_autonomer_arm.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_autonomer_arm.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_betriebsrat_fusion.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_betriebsrat_fusion.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_betriebsrat_member_a.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_betriebsrat_member_a.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_betriebsrat_member_b.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_betriebsrat_member_b.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_betriebsrat_member_c.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_betriebsrat_member_c.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_biomasse_blob.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_biomasse_blob.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_debugger.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_debugger.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_biohazard_barrel.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_biohazard_barrel.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_blood_machine.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_blood_machine.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_centrifuge.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_centrifuge.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_desk_organizer.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_desk_organizer.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_dna_extractor.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_dna_extractor.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_flesh_vat.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_flesh_vat.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_memo_board.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_memo_board.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_specimen_jar.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_specimen_jar.png` | CERTAIN |
| `sliced_assets/fleshtek/objects/ft_object_terminal.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_object_terminal.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_projektmanager.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_projektmanager.png` | CERTAIN |
| `sliced_assets/fleshtek/sliced/ft_revisions_loop.png` | `biomes/05_fleshtek_lab/tiles/slices/ft_revisions_loop.png` | CERTAIN |

##### biomes/06_recycling/ (42)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `bosses/4_recycling/fleischwolf_ki_Boss1.png` | `biomes/06_recycling/enemies/bosses/fleischwolf_ki/fleischwolf_ki_boss1.png` | CERTAIN |
| `bosses/4_recycling/aktenvernichter_Boss3.png` | `biomes/06_recycling/enemies/bosses/pl_aktenvernichter/aktenvernichter_boss3.png` | CERTAIN |
| `bosses/4_recycling/schrottgolem_Boss2.png` | `biomes/06_recycling/enemies/bosses/pl_schrottgolem/schrottgolem_boss2.png` | CERTAIN |
| `tiles/recycling/Paperless_Enemies_01.png` | `biomes/06_recycling/tiles/paperless_enemies_01.png` | CERTAIN |
| `tiles/recycling/Paperless_Tiles_01.png` | `biomes/06_recycling/tiles/paperless_tiles_01.png` | CERTAIN |
| `tiles/recycling/Paperless_Tiles_02.png` | `biomes/06_recycling/tiles/paperless_tiles_02.png` | CERTAIN |
| `tiles/recycling/sliced/pt1_12.png` | `biomes/06_recycling/tiles/pt1_12.png` | CERTAIN |
| `tiles/recycling/sliced/pt1_21.png` | `biomes/06_recycling/tiles/pt1_21.png` | CERTAIN |
| `tiles/recycling/sliced/pt1_23.png` | `biomes/06_recycling/tiles/pt1_23.png` | CERTAIN |
| `tiles/recycling/sliced/pt1_31.png` | `biomes/06_recycling/tiles/pt1_31.png` | CERTAIN |
| `tiles/recycling/sliced/pt1_32.png` | `biomes/06_recycling/tiles/pt1_32.png` | CERTAIN |
| `tiles/recycling/sliced/pt2_21.png` | `biomes/06_recycling/tiles/pt2_21.png` | CERTAIN |
| `tiles/recycling/sliced/pt2_31.png` | `biomes/06_recycling/tiles/pt2_31.png` | CERTAIN |
| `sliced_assets/recycling/sliced/der_chefkoch_boss.png` | `biomes/06_recycling/tiles/slices/der_chefkoch_boss.png` | CERTAIN |
| `sliced_assets/recycling/Objects_Paperless_01.png` | `biomes/06_recycling/tiles/slices/objects_paperless_01.png` | CERTAIN |
| `sliced_assets/recycling/sliced/pl_ausgestossener.png` | `biomes/06_recycling/tiles/slices/pl_ausgestossener.png` | CERTAIN |
| `sliced_assets/recycling/sliced/pl_flickmacher.png` | `biomes/06_recycling/tiles/slices/pl_flickmacher.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_concrete.png` | `biomes/06_recycling/tiles/slices/pl_floor_concrete.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_cracks_sparks.png` | `biomes/06_recycling/tiles/slices/pl_floor_cracks_sparks.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_desk.png` | `biomes/06_recycling/tiles/slices/pl_floor_desk.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_graffiti.png` | `biomes/06_recycling/tiles/slices/pl_floor_graffiti.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_papers.png` | `biomes/06_recycling/tiles/slices/pl_floor_papers.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_pipe_wall.png` | `biomes/06_recycling/tiles/slices/pl_floor_pipe_wall.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_pipes.png` | `biomes/06_recycling/tiles/slices/pl_floor_pipes.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_router.png` | `biomes/06_recycling/tiles/slices/pl_floor_router.png` | CERTAIN |
| `sliced_assets/recycling/tiles/pl_floor_workbench.png` | `biomes/06_recycling/tiles/slices/pl_floor_workbench.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_03.png` | `biomes/06_recycling/tiles/slices/pl_object_03.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_04.png` | `biomes/06_recycling/tiles/slices/pl_object_04.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_05.png` | `biomes/06_recycling/tiles/slices/pl_object_05.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_06.png` | `biomes/06_recycling/tiles/slices/pl_object_06.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_07.png` | `biomes/06_recycling/tiles/slices/pl_object_07.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_08.png` | `biomes/06_recycling/tiles/slices/pl_object_08.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_09.png` | `biomes/06_recycling/tiles/slices/pl_object_09.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_heal_drop.png` | `biomes/06_recycling/tiles/slices/pl_object_heal_drop.png` | CERTAIN |
| `sliced_assets/recycling/objects/pl_object_xp_drop.png` | `biomes/06_recycling/tiles/slices/pl_object_xp_drop.png` | CERTAIN |
| `sliced_assets/recycling/sliced/pl_schrottsammler.png` | `biomes/06_recycling/tiles/slices/pl_schrottsammler.png` | CERTAIN |
| `sliced_assets/recycling/objects/pt1_13.png` | `biomes/06_recycling/tiles/slices/pt1_13.png` | CERTAIN |
| `sliced_assets/recycling/objects/pt1_22.png` | `biomes/06_recycling/tiles/slices/pt1_22.png` | CERTAIN |
| `sliced_assets/recycling/objects/pt1_33.png` | `biomes/06_recycling/tiles/slices/pt1_33.png` | CERTAIN |
| `tiles/recycling/sliced/Tile_Main_01.png` | `biomes/06_recycling/tiles/tile_main_01.png` | CERTAIN |
| `tiles/recycling/sliced/Tile_Main_02.png` | `biomes/06_recycling/tiles/tile_main_02.png` | CERTAIN |
| `tiles/recycling/sliced/Tile_Main_03.png` | `biomes/06_recycling/tiles/tile_main_03.png` | CERTAIN |

##### biomes/07_fleshtek_outpost/ (7)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `bosses/7_fleshtek_outpost/chief_biologist_Boss2.png` | `biomes/07_fleshtek_outpost/enemies/bosses/chef_biologin/chief_biologist_boss2.png` | CERTAIN |
| `bosses/7_fleshtek_outpost/incubator_Boss3.png` | `biomes/07_fleshtek_outpost/enemies/bosses/inkubator/incubator_boss3.png` | CERTAIN |
| `bosses/7_fleshtek_outpost/rnd_prototyp_Boss1.png` | `biomes/07_fleshtek_outpost/enemies/bosses/rnd_prototyp/rnd_prototyp_boss1.png` | CERTAIN |
| `tiles/fleshtek_outpost/Outpost_tiles.png` | `biomes/07_fleshtek_outpost/tiles/outpost_tiles.png` | CERTAIN |
| `tiles/fleshtek_outpost/Outpost_tiles1.png` | `biomes/07_fleshtek_outpost/tiles/outpost_tiles1.png` | CERTAIN |
| `tiles/fleshtek_outpost/Outpost_tiles2.png` | `biomes/07_fleshtek_outpost/tiles/outpost_tiles2.png` | CERTAIN |
| `tiles/fleshtek_outpost/Outpost_tiles3.png` | `biomes/07_fleshtek_outpost/tiles/outpost_tiles3.png` | CERTAIN |

##### biomes/08_gym/ (66)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `bosses/8_gym/fitness_instructor_Boss1.png` | `biomes/08_gym/enemies/bosses/der_fitnessinstruktor/fitness_instructor_boss1.png` | CERTAIN |
| `bosses/8_gym/spinning_class_Boss2.png` | `biomes/08_gym/enemies/bosses/die_ago/spinning_class_boss2.png` | CERTAIN |
| `bosses/8_gym/weight_lifter_Boss3a.png` | `biomes/08_gym/enemies/bosses/gewichtheber/weight_lifter_boss3a.png` | CERTAIN |
| `enemies/gym/gym_enemies_01.png` | `biomes/08_gym/enemies/trash/unknown/gym_enemies_01.png` | MANUAL |
| `enemies/gym/gym_enemies_01b.png` | `biomes/08_gym/enemies/trash/unknown/gym_enemies_01b.png` | MANUAL |
| `enemies/gym/gym_enemies_02.png` | `biomes/08_gym/enemies/trash/unknown/gym_enemies_02.png` | MANUAL |
| `enemies/gym/gym_enemies_02_backup.png` | `biomes/08_gym/enemies/trash/unknown/gym_enemies_02_backup.png` | MANUAL |
| `tiles/gym/Gym_Tileset1.png` | `biomes/08_gym/tiles/gym_tileset1.png` | CERTAIN |
| `tiles/gym/Gym_Tileset2.png` | `biomes/08_gym/tiles/gym_tileset2.png` | CERTAIN |
| `sliced_assets/gym/sliced/der_fitnessinstruktor_boss.png` | `biomes/08_gym/tiles/slices/der_fitnessinstruktor_boss.png` | CERTAIN |
| `sliced_assets/gym/sliced/die_ago_boss.png` | `biomes/08_gym/tiles/slices/die_ago_boss.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_cardio_zombie.png` | `biomes/08_gym/tiles/slices/gy_cardio_zombie.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_crossfit_fanatic.png` | `biomes/08_gym/tiles/slices/gy_crossfit_fanatic.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_dumbbell_tosser.png` | `biomes/08_gym/tiles/slices/gy_dumbbell_tosser.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_lockerroom_brute.png` | `biomes/08_gym/tiles/slices/gy_lockerroom_brute.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_mirror_clone.png` | `biomes/08_gym/tiles/slices/gy_mirror_clone.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_reception_drone.png` | `biomes/08_gym/tiles/slices/gy_reception_drone.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_sauna_ghost.png` | `biomes/08_gym/tiles/slices/gy_sauna_ghost.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_supplement_seller.png` | `biomes/08_gym/tiles/slices/gy_supplement_seller.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_towel_whipper.png` | `biomes/08_gym/tiles/slices/gy_towel_whipper.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_treadmill_victim.png` | `biomes/08_gym/tiles/slices/gy_treadmill_victim.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_weight_lifter.png` | `biomes/08_gym/tiles/slices/gy_weight_lifter.png` | CERTAIN |
| `sliced_assets/gym/sliced/gy_yoga_weirdo.png` | `biomes/08_gym/tiles/slices/gy_yoga_weirdo.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_broken_glass.png` | `biomes/08_gym/tiles/slices/gym1_broken_glass.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_chrome.png` | `biomes/08_gym/tiles/slices/gym1_chrome.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_cyberflex.png` | `biomes/08_gym/tiles/slices/gym1_cyberflex.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_dirt.png` | `biomes/08_gym/tiles/slices/gym1_dirt.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_kettlebell.png` | `biomes/08_gym/tiles/slices/gym1_kettlebell.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_motto.png` | `biomes/08_gym/tiles/slices/gym1_motto.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_protein_dispenser.png` | `biomes/08_gym/tiles/slices/gym1_protein_dispenser.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_spinning_bike.png` | `biomes/08_gym/tiles/slices/gym1_spinning_bike.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym1_treadmill.png` | `biomes/08_gym/tiles/slices/gym1_treadmill.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_chrome.png` | `biomes/08_gym/tiles/slices/gym2_chrome.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_dark_plain_1.png` | `biomes/08_gym/tiles/slices/gym2_dark_plain_1.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_dark_plain_2.png` | `biomes/08_gym/tiles/slices/gym2_dark_plain_2.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_dark_plain_3.png` | `biomes/08_gym/tiles/slices/gym2_dark_plain_3.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_dark_plain_4.png` | `biomes/08_gym/tiles/slices/gym2_dark_plain_4.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_main.png` | `biomes/08_gym/tiles/slices/gym2_main.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_mirror_crack.png` | `biomes/08_gym/tiles/slices/gym2_mirror_crack.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_panel.png` | `biomes/08_gym/tiles/slices/gym2_panel.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym2_strength_icon.png` | `biomes/08_gym/tiles/slices/gym2_strength_icon.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_aktionaer.png` | `biomes/08_gym/tiles/slices/gym_aktionaer.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_betriebspruefer.png` | `biomes/08_gym/tiles/slices/gym_betriebspruefer.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_fitnessinstruktor.png` | `biomes/08_gym/tiles/slices/gym_fitnessinstruktor.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_border.png` | `biomes/08_gym/tiles/slices/gym_floor_border.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_chrome.png` | `biomes/08_gym/tiles/slices/gym_floor_chrome.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_dark_1.png` | `biomes/08_gym/tiles/slices/gym_floor_dark_1.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_dark_2.png` | `biomes/08_gym/tiles/slices/gym_floor_dark_2.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_dark_3.png` | `biomes/08_gym/tiles/slices/gym_floor_dark_3.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_dark_4.png` | `biomes/08_gym/tiles/slices/gym_floor_dark_4.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_dark_5.png` | `biomes/08_gym/tiles/slices/gym_floor_dark_5.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_mirror_crack.png` | `biomes/08_gym/tiles/slices/gym_floor_mirror_crack.png` | CERTAIN |
| `sliced_assets/gym/tiles/gym_floor_strength_icon.png` | `biomes/08_gym/tiles/slices/gym_floor_strength_icon.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_kpi_monster.png` | `biomes/08_gym/tiles/slices/gym_kpi_monster.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_object_kettlebell.png` | `biomes/08_gym/tiles/slices/gym_object_kettlebell.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_object_protein_dispenser.png` | `biomes/08_gym/tiles/slices/gym_object_protein_dispenser.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_object_spinning_bike.png` | `biomes/08_gym/tiles/slices/gym_object_spinning_bike.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_object_treadmill.png` | `biomes/08_gym/tiles/slices/gym_object_treadmill.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_personal_trainer.png` | `biomes/08_gym/tiles/slices/gym_personal_trainer.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_protein_shaker.png` | `biomes/08_gym/tiles/slices/gym_protein_shaker.png` | CERTAIN |
| `sliced_assets/gym/sliced/gym_spinning_klasse.png` | `biomes/08_gym/tiles/slices/gym_spinning_klasse.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_tile_decal_nopain.png` | `biomes/08_gym/tiles/slices/gym_tile_decal_nopain.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_tile_logo_floor.png` | `biomes/08_gym/tiles/slices/gym_tile_logo_floor.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_tile_mirror_broken.png` | `biomes/08_gym/tiles/slices/gym_tile_mirror_broken.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_tile_mirror_pristine.png` | `biomes/08_gym/tiles/slices/gym_tile_mirror_pristine.png` | CERTAIN |
| `sliced_assets/gym/objects/gym_tile_sweat_floor.png` | `biomes/08_gym/tiles/slices/gym_tile_sweat_floor.png` | CERTAIN |

##### biomes/09_cloud/ (15)

| old_relpath | new_relpath | confidence |
|-------------|-------------|------------|
| `tiles/cloud/Cloud_Tiles1.png` | `biomes/09_cloud/tiles/cloud_tiles1.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_404.png` | `biomes/09_cloud/tiles/slices/cloud_floor_404.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_circuit.png` | `biomes/09_cloud/tiles/slices/cloud_floor_circuit.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_corrupted.png` | `biomes/09_cloud/tiles/slices/cloud_floor_corrupted.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_cyan_grid.png` | `biomes/09_cloud/tiles/slices/cloud_floor_cyan_grid.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_datastream.png` | `biomes/09_cloud/tiles/slices/cloud_floor_datastream.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_glitch_error.png` | `biomes/09_cloud/tiles/slices/cloud_floor_glitch_error.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_hexcode.png` | `biomes/09_cloud/tiles/slices/cloud_floor_hexcode.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_floor_void_cubes.png` | `biomes/09_cloud/tiles/slices/cloud_floor_void_cubes.png` | CERTAIN |
| `sliced_assets/cloud/tiles/cloud_object_server_node.png` | `biomes/09_cloud/tiles/slices/cloud_object_server_node.png` | CERTAIN |
| `sliced_assets/cloud/sliced/der_server_boss_p1.png` | `biomes/09_cloud/tiles/slices/der_server_boss_p1.png` | CERTAIN |
| `sliced_assets/cloud/sliced/der_server_boss_p3.png` | `biomes/09_cloud/tiles/slices/der_server_boss_p3.png` | CERTAIN |
| `sliced_assets/cloud/sliced/ds_datenpaket.png` | `biomes/09_cloud/tiles/slices/ds_datenpaket.png` | CERTAIN |
| `sliced_assets/cloud/sliced/ds_integritaet.png` | `biomes/09_cloud/tiles/slices/ds_integritaet.png` | CERTAIN |
| `sliced_assets/cloud/sliced/ds_korrumpiert.png` | `biomes/09_cloud/tiles/slices/ds_korrumpiert.png` | CERTAIN |

### Bug Report — Meat Machine Cycle (MMC)

<details><summary>Sources</summary>

- `bugreport_mmc_2026-04-11.md`

</details>

**Date:** 2026-04-11  
**Scope:** `meat-machine-cycle/` (Godot 4.6, GDScript)

#### AUDIT CONTEXT (filled from repository)

| Field | Value |
|--------|--------|
| App name | Meat-Machine-Cycle (`project.godot` `config/name`) |
| Platform | Godot 4.6 — desktop exports (Windows/Linux in `export_presets.cfg`); mobile/APK not configured in reviewed presets |
| Primary language | GDScript |
| App category | Top-down action roguelike / arena-run (biomes, upgrades, meta progression, optional Steam) |
| Target release | internal/portable/apk (caller) — repo targets portable desktop builds primarily |
| Known critical bugs (Phase 0) | none listed |
| Key user flows | all flows equally (caller) |

---

#### Phase 0 — Known critical bugs

None listed in context; no separate Phase-0-only bugs.

---

#### Confirmed bugs (code review + `godot --check-only` before/after fix)

##### [BUG-1] Autoload `MetaProgression` script failed to compile (leaderboard lambda)

**Severity:** Critical  
**Screen / Module:** Project boot — any scene relying on autoloads  
**File:** `meat-machine-cycle/scripts/core/meta_progression.gd` (lines 805–813, pre-fix)

**Root cause:** `_queue_leaderboard_upload` defined a lambda stored in `var on_ready := func(...)`. Inside that lambda, `on_ready` was referenced before the variable binding was visible to the parser, producing `Identifier "on_ready" not declared in the current scope`. That prevented `meta_progression.gd` from compiling, which cascaded into dependent scripts (`run_manager.gd`, `upgrade_manager.gd`, etc.) and blocked autoload instantiation.

**Reproduction:** Run `godot --headless --path meat-machine-cycle --check-only` (or open project in editor) with unfixed file; observe parse errors at lines 809–810.

**Fix:** Pre-declare a `Callable` (e.g. `lb_ready_cb`), then assign the lambda so the body can call `is_connected` / `disconnect` on the same callable. (Applied in workspace during this audit.)

**Test:** Re-run `--check-only` or load project; no parse errors from `meta_progression.gd`. Trigger `submit_highscores_to_steam` with Steam enabled and verify leaderboard callback disconnects after upload.

---

##### [BUG-2] EVENT room can soft-lock if event pool is empty

**Severity:** High  
**Screen / Module:** In-run EVENT room  
**File:** `meat-machine-cycle/scripts/main.gd` (lines 523–525)

**Root cause:** `_show_event()` returns immediately when `_event_pool.is_empty()`. EVENT rooms are “manual” completion (`RoomManager.complete_room()`). No UI and no `complete_room()` call runs, so `room_cleared` never fires and progression stops.

**Reproduction:** Remove or break `res://data/event_pool.json`, or have `_load_event_pool()` fail / leave `_event_pool` empty; enter an EVENT node on the run map.

**Fix:** On empty pool, show a minimal fallback modal (or `push_error` + auto `room_manager.complete_room()` after delay). Example: after `if _event_pool.is_empty():`, call `room_manager.complete_room()` or spawn a placeholder event.

**Test:** Empty pool → enter EVENT → run advances or user sees explicit fallback.

---

##### [BUG-3] `EventBus.room_entered.emit` without null guard (inconsistent with rest of file)

**Severity:** Low  
**Screen / Module:** Run map path — room start after node select  
**File:** `meat-machine-cycle/scripts/main.gd` (line 354)

**Root cause:** Elsewhere `main.gd` uses `if EventBus:` before emit; `_start_room_type` emits unconditionally. If `EventBus` autoload were disabled in tests or a stripped build, this line would error.

**Fix:** Wrap in `if EventBus: EventBus.room_entered.emit(...)`.

**Test:** Run with EventBus disabled in a test scene (if applicable) or static review consistency.

---

##### [BUG-4] `EventBus.player_stats_changed.emit` without guard in upgrade sync path

**Severity:** Low  
**Screen / Module:** Player after mid-run upgrade affecting HP  
**File:** `meat-machine-cycle/scripts/characters/character_controller.gd` (line 256)

**Root cause:** `_on_upgrade_applied` emits `EventBus.player_stats_changed` without `if EventBus:` while adjacent methods guard. Same autoload-disabled edge case as BUG-3.

**Fix:** `if EventBus: EventBus.player_stats_changed.emit(_stats_dict())`.

**Test:** Same as BUG-3.

---

##### [BUG-5] Event JSON entries assumed well-formed (missing keys → runtime errors)

**Severity:** Medium  
**Screen / Module:** EVENT modal  
**File:** `meat-machine-cycle/scripts/main.gd` (lines 533–564, 578–593)

**Root cause:** `_show_event` uses `event["title"]`, `event["flavor"]`, `event["choices"]` without validating types/keys. Malformed `event_pool.json` (or future hotfix data) can cause errors when iterating choices or in `_apply_event_effects` (`match fx["type"]`).

**Fix:** Validate each dict (required keys, `choices is Array`, each choice has `text` / `effects`). Skip invalid entries or fall back to BUG-2 behavior.

**Test:** Corrupt one event object in JSON; ensure no crash, optional logged warning.

---

#### Summary

| ID | Severity | Title |
|----|----------|--------|
| BUG-1 | Critical | MetaProgression lambda compile failure *(fixed during audit)* |
| BUG-2 | High | Empty event pool soft-lock |
| BUG-3 | Low | Unguarded `EventBus.room_entered` in `_start_room_type` |
| BUG-4 | Low | Unguarded `EventBus.player_stats_changed` in `_on_upgrade_applied` |
| BUG-5 | Medium | Unvalidated `event_pool.json` schema |

**Total documented:** 5 bugs (1 critical, fixed in code).

### Bug Report — Meat-Machine-Cycle (MMC)

<details><summary>Sources</summary>

- `meat-machine-cycle/bugreport_mmc_2026-04-12.md`

</details>

**Date:** 2026-04-12
**Version:** 0.1.0 (Godot 4.6, GL Compatibility)
**Auditor:** Production Readiness Audit

---

#### SOURCE MANIFEST
- **Architecture:** Event-driven Autoload singletons (17 autoloads), EventBus signal hub
- **Language:** GDScript 4.x
- **UI framework:** Godot built-in (programmatic UI — most screens built in code, not .tscn)
- **DI:** Autoload singletons (EventBus, GameManager, RunManager, MetaProgression, etc.)
- **Navigation:** `get_tree().change_scene_to_file()` between screens
- **Database/persistence:** ConfigFile (`user://meta_progression.save`, `user://settings.cfg`)
- **Network layer:** Steam SDK (GodotSteam wrapper via SteamManager)
- **External services:** Steam (achievements, leaderboards, cloud saves, rich presence)
- **Key screens:** TitleScreen, MainMenu, CharacterSelect, BiomeSelect, UnlockShop, ArenaMain, Main (campaign), DeathScreen, VictoryScreen, PauseMenu, OptionsMenu, RunMap, HUD
- **Key state holders:** GameManager (game state/pause), RunManager (per-run stats/arena sequence), MetaProgression (persistent progression/save), UpgradeManager (in-run upgrades), XPManager (XP/leveling), SettingsManager (user settings)

---

#### Bugs

##### [BUG-1] Enemy HP multiplier from DungeonGenerator never applied

**Severity:** High
**Screen / Module:** Campaign mode (main.gd) — enemy spawning
**File:** `scripts/main.gd` (line 187–221)
**Root cause:** `DungeonGenerator.get_enemy_config()` returns an `hp_mult` value based on biome/room scaling (line 117 of dungeon_generator.gd), but `_spawn_enemies_for_room()` in main.gd never reads or applies it. The `hp_mult` is calculated but discarded. Campaign enemies have flat base HP regardless of room progression. Arena mode (arena_main.gd) handles this via `RunManager.enemy_hp_multiplier`, but campaign mode does not.
**Reproduction:** Play campaign mode. Notice enemies in room 8 of biome 3 have the same HP as enemies in room 1 of biome 0.
**Fix:** In `main.gd._spawn_enemies_for_room()`, after instantiating the enemy, apply `config["hp_mult"]`:
```gdscript
var hp_mult: float = config["hp_mult"]
if hp_mult != 1.0:
    var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
    if hc:
        hc.set_max_hp(roundi(hc.max_hp * hp_mult), true)
```
**Test:** Verify enemy HP increases in later rooms via the Operative tab in the options menu or debug print.

---

##### [BUG-2] Shop room is a non-functional placeholder

**Severity:** High
**Screen / Module:** Campaign run — shop room
**File:** `scripts/main.gd` (lines 499–521)
**Root cause:** `_show_shop()` displays a hardcoded "shop befindet sich im aufbau" (shop under construction) message with a "weiter" button. No actual shop functionality exists — no items, no scrap spending. The scrap economy (RunManager.scrap, scrap_gained signal) exists but has no outlet.
**Reproduction:** Play campaign. Encounter a shop room. See only placeholder text.
**Fix:** Implement shop UI with purchasable items (upgrades, healing, weapons) using `RunManager.scrap` as currency. Until then, replace shop rooms with events or combat rooms in `dungeon_generator.gd` to avoid player confusion.
**Test:** Encounter a shop room and verify items are available for purchase with scrap.

---

##### [BUG-3] Hurt state never transitioned to — dead code

**Severity:** Medium
**Screen / Module:** Player character — state machine
**File:** `scripts/characters/states/hurt.gd` (entire file), `scripts/characters/character_controller.gd` (line 166)
**Root cause:** `CharacterController._on_hit_received()` applies knockback and invincibility directly but never calls `state_machine._transition_to("Hurt", data)`. The Hurt state exists with proper stun logic (0.15s block + knockback) but is never entered. The player continues in Idle/Run during damage, which means the designed stun-on-hit feedback is missing.
**Reproduction:** Get hit by an enemy. Observe the player can still move immediately (no stun frame).
**Fix:** Either integrate Hurt state by calling the state machine transition from `_on_hit_received`, or remove the dead Hurt state to reduce confusion.
**Test:** Get hit, verify 0.15s movement stun occurs.

---

##### [BUG-4] Engine.time_scale conflict between hit-freeze and scene transition timers

**Severity:** Medium
**Screen / Module:** Screen shake / death sequence
**File:** `scripts/systems/screen_shake.gd` (lines 37–41, 85–99), `scripts/main.gd` (line 683–684)
**Root cause:** `hit_freeze()` and `_on_player_died_slow()` set `Engine.time_scale` to 0.05 and 0.12 respectively. After player death, `main.gd._on_player_died()` uses `get_tree().create_timer(1.5, true, false, true)` — the 4th arg `true` means process_always, which is correct. However, `_on_arena_complete()` at line 400 uses `get_tree().create_timer(2.0).timeout` without `process_always`, meaning it respects time_scale. If the player kills the final boss while a hit-freeze is active, the 2.0s timer takes ~40s real time.
**Reproduction:** Kill a boss while screen-shake hit-freeze is active. The victory transition timer becomes extremely slow.
**Fix:** Change `_on_arena_complete()` timer to `get_tree().create_timer(2.0, true, false, true)` (process_always). Same for `_on_victory()` at line 704.
**Test:** Kill final boss during active combat. Victory screen should appear within ~2 seconds.

---

##### [BUG-5] Music track list duplicated in 3 locations

**Severity:** Medium
**Screen / Module:** Music system
**File:** `scripts/main.gd` (lines 116–136), `scripts/arena_main.gd` (lines 195–221), `scripts/ui/options_menu_controller.gd` (lines ~1050–1060)
**Root cause:** The identical 19-track arena music array and 4-track boss array are hardcoded in three separate files. Adding, removing, or renaming a track requires edits in all three locations. The options menu has an even shorter fallback list (8 tracks). This is a maintenance hazard and has already drifted (options menu has 8 tracks vs. 19 in the arena scripts).
**Reproduction:** Compare the preload arrays in all three files — they're different lengths.
**Fix:** Move track lists to MusicManager as `const` or `static var` arrays. All three files should read from `MusicManager.arena_tracks` after it's populated once.
**Test:** Verify music plays correctly in arena, campaign, and options menu track selector.

---

##### [BUG-6] Difficulty setting has no gameplay effect

**Severity:** Medium
**Screen / Module:** Settings / Gameplay
**File:** `scripts/core/settings_manager.gd` (lines 12–14, 72–73)
**Root cause:** `DIFFICULTY_MULT` is defined (0.75, 1.0, 1.25, 1.5) and `get_difficulty_mult()` exists, but no system in the codebase ever calls `get_difficulty_mult()`. Enemy HP, damage, spawn rates — none are modified by difficulty. The setting is purely cosmetic.
**Reproduction:** Set difficulty to INSANE. Play. Notice no difference from EASY.
**Fix:** Apply `SettingsManager.get_difficulty_mult()` to `RunManager.enemy_hp_multiplier` and `RunManager.enemy_damage_multiplier` in `start_run()`.
**Test:** Set difficulty to INSANE. Verify enemies have 1.5x HP and deal 1.5x damage.

---

##### [BUG-7] RoomManager emit_signal uses Godot 3 pattern

**Severity:** Low
**Screen / Module:** Room clearing
**File:** `scripts/rooms/room_manager.gd` (line 37)
**Root cause:** `call_deferred("emit_signal", "room_cleared")` is a Godot 3 string-based signal emission. In Godot 4, `emit_signal("room_cleared")` still works but bypasses type safety. The correct Godot 4 pattern is `room_cleared.emit.call_deferred()` or `(func(): room_cleared.emit()).call_deferred()`.
**Reproduction:** Technically works, but shows a pattern incompatible with Godot 4 best practices.
**Fix:** Replace with `room_cleared.emit.call_deferred()`.
**Test:** Enter a non-combat room. Verify room_cleared signal fires and progression continues.

---

##### [BUG-8] Arena intro label doesn't parent to UI consistently

**Severity:** Low
**Screen / Module:** Arena mode — wave announcements
**File:** `scripts/arena_main.gd` (lines 416–420)
**Root cause:** `_show_label()` tries to add labels to `get_node_or_null("UI")`. If UI node doesn't exist (which shouldn't happen but could in scene variants), labels are added as children of the arena Node2D, meaning they'll move with the camera/world instead of staying fixed on screen.
**Reproduction:** Only manifests if the UI CanvasLayer is missing from the scene tree.
**Fix:** Use `get_node_or_null("UI") as CanvasLayer` with an explicit fallback to create a temporary CanvasLayer if missing.
**Test:** Verify wave announcements display correctly in all arena types.

---

##### [BUG-9] Player can become permanently stuck if upgrade selection UI fails

**Severity:** Medium
**Screen / Module:** Upgrade selection flow
**File:** `scripts/main.gd` (lines 291–304)
**Root cause:** `_offer_upgrade_choice()` emits `upgrade_choice_offered` with choices. If the upgrade selection UI (connected via EventBus) fails to load or the player somehow dismisses it without selecting, the game never calls `_advance_to_next_room()`. There's no timeout or fallback — the game hangs waiting for `advance_room_requested` signal that never comes.
**Reproduction:** Would require a UI failure or edge case where all 3 upgrade choices are invalid.
**Fix:** Add a watchdog timer (e.g., 30s) that auto-advances if no upgrade is selected. Or ensure the UI always provides a "skip" option.
**Test:** Verify upgrade selection always resolves. Add a skip button to the upgrade UI.

---

##### [BUG-10] Resolution index off-by-one allows out-of-range access

**Severity:** Low
**Screen / Module:** Settings — resolution
**File:** `scripts/core/settings_manager.gd` (line 122)
**Root cause:** `set_resolution(index)` clamps to `RESOLUTIONS.size()` (4), not `RESOLUTIONS.size() - 1` (3). Index 4 means "fullscreen" by convention (line 255), which works but only because `_apply_resolution()` explicitly checks `>= RESOLUTIONS.size()`. The intent is correct but the code is fragile — a future change to `_apply_resolution()` could break fullscreen.
**Reproduction:** Set resolution to fullscreen. Works, but code path is unintuitive.
**Fix:** Use an explicit `FULLSCREEN_INDEX` const instead of overloading the array size as a sentinel.
**Test:** Toggle between windowed resolutions and fullscreen. Verify all work.

---

##### [BUG-11] Death screen NCPF calculation doesn't account for endless mode bonus

**Severity:** Low
**Screen / Module:** Death screen — rewards
**File:** `scripts/ui/death_screen_controller.gd` (lines 33–37)
**Root cause:** NCPF formula is `50 + kills * 0.1` for normal deaths, or `RunManager.scrap` for golden parachute. Endless mode waves survived (`stats.get("endless_waves", 0)`) are tracked but don't boost rewards. A player surviving 20 endless waves gets the same NCPF as someone dying in wave 1.
**Reproduction:** Play arena mode, survive 10+ endless waves, die. Compare NCPF to dying immediately after the last boss.
**Fix:** Add an endless wave bonus: `ncpfs += stats.get("endless_waves", 0) * 25`
**Test:** Die in endless mode. Verify NCPF scales with waves survived.

---

##### [BUG-12] UpgradeManager cleanup_effects() never called

**Severity:** Medium
**Screen / Module:** Upgrade effect lifecycle
**File:** `scripts/upgrades/upgrade_manager.gd` (lines 741–745)
**Root cause:** `cleanup_effects()` exists to clean up active upgrade effects when a run ends, but no code in the codebase calls it. When the scene changes (death/victory), the UpgradeManager is freed by the scene tree, but effect scripts that hold external references (tweens, timers, EventBus connections) aren't cleanly disconnected. This could cause orphaned signal connections across runs.
**Reproduction:** Complete a run with multiple active upgrade effects. Start a new run. Check for stale EventBus connections.
**Fix:** Call `_upgrade_manager.cleanup_effects()` in `_on_player_died()` and `_on_victory()` before scene change.
**Test:** Complete multiple runs. Verify no stale effects carry over.

---

##### [BUG-13] GameManager.quit_to_main_menu() doesn't actually change scene

**Severity:** Low
**Screen / Module:** Pause menu / quit flow
**File:** `scripts/core/game_manager.gd` (lines 62–66)
**Root cause:** `quit_to_main_menu()` sets state and unpauses, but the scene change is commented out with "Wird von UI/Menu getriggert". If a caller expects this method to handle the full quit flow, the scene won't change.
**Reproduction:** Call `GameManager.quit_to_main_menu()` directly. State changes but scene doesn't.
**Fix:** Either implement the scene change in the method, or rename to `prepare_quit_to_main_menu()` to signal that the caller must handle the scene change.
**Test:** Quit from pause menu. Verify return to main menu.

---

##### [BUG-14] EnemyQueryCache returns stale data during same physics frame if enemies are freed

**Severity:** Low
**Screen / Module:** Enemy targeting — weapons
**File:** `scripts/core/enemy_query_cache.gd` (lines 14–19)
**Root cause:** The cache is invalidated only on frame change or explicit `invalidate()` call. If an enemy dies mid-frame (between two weapon's `_physics_process` calls in the same frame), the second weapon still sees the dead enemy in the cache. `is_instance_valid()` checks in weapon_base.gd mitigate this, but the pattern is fragile.
**Reproduction:** High fire-rate weapons targeting the same enemy. Projectiles may be aimed at a just-freed node.
**Fix:** Already mitigated by `is_instance_valid()` checks. Acceptable for production. Consider calling `invalidate()` in the `_on_enemy_killed` handler.
**Test:** Kill enemies rapidly with multiple weapons. Verify no errors in output log.

### mmc audit file list stage1

<details><summary>Sources</summary>

- `docs/mmc_audit_file_list_stage1.md`

</details>

��. \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ C O D E - R E V I E W - 2 0 2 6 - 0 3 - 1 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ C O D E - R E V I E W - 2 0 2 6 - 0 3 - 1 8 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ C O D E - R E V I E W - 2 0 2 6 - 0 3 - 1 9 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 0 9 - 0 9 - 4 2 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 0 9 - 1 6 - 3 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 0 - 2 3 - 5 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 1 - 2 3 - 0 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 2 - 0 7 - 0 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 6 - 2 0 - 2 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 6 - 2 1 - 4 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 6 - 2 2 - 4 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 1 9 - 2 0 - 5 9 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 0 - 1 5 - 0 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 0 - 1 5 - 4 2 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 0 - 1 6 - 3 8 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 0 - 1 8 - 3 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 2 - 1 4 - 4 4 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 2 3 - 0 9 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 3 0 - 1 9 - 4 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ M M C - K O M P E N D I U M . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . c l a u d e \ S E S S I O N - P L A N - 2 0 2 6 - 0 3 - 2 2 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ A e o g o P i x e l l a t e d - R e g u l a r . t t f - 8 d 1 e 4 e c f 4 2 6 7 e d 1 f 2 3 3 c e 8 b 3 c 8 9 5 0 6 a 9 . f o n t d a t a - f o l d i n g - 9 2 0 5 9 d 9 f 3 e c 6 8 d 3 5 7 e 0 5 2 1 1 7 b 1 8 0 e 3 2 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ a r e n a _ m a i n . t s c n - f o l d i n g - 2 c 8 d 9 6 0 9 3 4 7 3 8 6 3 a a 2 6 9 8 a f 2 5 e 0 c 8 b 6 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ a r e n a _ r o o m . t s c n - f o l d i n g - 2 2 6 1 f 5 9 7 c e 3 1 3 6 4 8 3 f 3 4 e c 9 7 8 3 2 f 4 8 6 f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ B a r l o w C o n d e n s e d - E x t r a B o l d . w o f f 2 - 8 5 b f 0 c 2 7 a 3 1 4 a 7 e e b 4 9 f 4 c 8 7 d 8 9 9 8 b d 6 . f o n t d a t a - f o l d i n g - a 6 d 5 6 1 a 5 f 3 f 1 9 6 2 7 6 f 3 8 c a c c 4 e f 7 3 d b a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ B i o h a z a r d _ G u n _ s o u n d . m p 3 - 9 1 f 1 4 a 0 d d f b 0 3 2 2 5 4 c a d a 7 6 6 f 3 a 4 e 9 6 6 . m p 3 s t r - f o l d i n g - 3 2 d b 7 9 a c 6 8 b 7 9 4 9 5 2 9 a 9 3 3 8 d 1 0 0 6 e b b c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ d r o n e s . m p 3 - 6 9 3 9 b d 3 a 7 6 d 1 e 7 b 6 d 7 5 1 1 e 8 2 2 a 5 e 7 8 e b . m p 3 s t r - f o l d i n g - 3 7 4 5 f 6 4 e 7 5 7 7 8 4 f 2 6 0 0 1 5 f d 1 e d d 4 6 2 e c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ l a s e r . m p 3 - e d 9 e 2 a b e 9 0 8 a 8 b 5 5 a 8 b 8 8 2 2 0 5 d 3 4 a 3 1 5 . m p 3 s t r - f o l d i n g - b 2 0 4 8 a 2 2 f 3 8 b 1 4 6 e e 9 f c 3 5 3 e 9 a 4 2 d d 8 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ p h a s e 2 . m p 3 - 6 d 9 d 4 7 1 d 2 f 8 8 1 c e 5 d e 2 5 a 3 7 b 4 b a b c 6 a 8 . m p 3 s t r - f o l d i n g - b 5 9 1 f 2 4 6 9 9 f 1 5 4 7 3 4 9 3 f 7 d a 3 5 5 5 6 f 8 7 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ p h a s e 3 . m p 3 - 0 a 1 8 8 4 6 9 6 e 7 8 4 9 5 9 5 b 0 5 0 b a a 1 c b 7 0 b e a . m p 3 s t r - f o l d i n g - 8 7 6 3 7 e b 8 1 4 c 8 a f e b 4 7 d 8 4 0 a 9 4 8 7 4 d 8 d 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ s a l v o . m p 3 - a 2 a 0 0 0 4 4 b d 2 1 2 6 8 5 4 d 7 6 8 1 e 7 3 a 2 e 3 b a b . m p 3 s t r - f o l d i n g - a c f d 2 d e 8 b d 5 7 b 5 2 1 b 7 4 b 4 2 3 f b 6 9 b 9 a 8 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ s l a m . m p 3 - 8 3 2 6 c 1 b 9 5 8 6 5 b 9 0 7 2 0 c d 7 3 3 1 9 7 7 c 4 8 b f . m p 3 s t r - f o l d i n g - 5 e 3 8 3 f 4 b b 9 5 b 1 7 d 7 c b 3 6 a 5 2 2 c 5 0 5 e 0 1 f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ c e o _ s p a w n . m p 3 - 1 0 6 4 c f c d 6 9 f 5 9 2 9 b 1 d f 3 3 2 7 b 7 7 8 f 5 5 b 9 . m p 3 s t r - f o l d i n g - b c 9 7 f d d e 2 9 7 3 6 9 0 4 8 7 c c 8 8 1 c b 2 c d 8 7 e 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ p h a s e 2 . m p 3 - 7 4 2 e f 2 b e 7 f f 9 9 f 3 7 3 6 4 7 0 5 4 b 8 7 d 4 c 4 7 6 . m p 3 s t r - f o l d i n g - e 5 3 f 4 a a 0 e 5 b c d 2 f e 1 d 7 3 c 6 a 0 7 9 e d 3 9 9 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ p h a s e 3 . m p 3 - 0 a f 2 a d 5 6 e 3 8 7 0 b b 7 f 7 b d a 8 3 0 9 d 4 c 6 f 9 3 . m p 3 s t r - f o l d i n g - 9 2 b 3 3 6 f b 1 2 6 9 a 0 f e 4 0 9 3 e d 8 b 9 8 6 b 9 d c 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ r i n g . m p 3 - 2 a a b 7 5 3 e a 3 6 a e d 1 1 a 7 2 6 6 c 6 2 9 e a 3 2 5 a a . m p 3 s t r - f o l d i n g - 0 9 4 e b 5 3 4 2 0 4 6 1 0 8 b d 2 6 4 f a e 7 8 f b c 4 7 0 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ s a l v e . m p 3 - f 4 3 a 4 8 c 0 4 4 5 e 0 4 e 0 0 f e a 1 9 7 7 d 8 7 5 7 f 5 a . m p 3 s t r - f o l d i n g - 4 c 1 4 1 9 6 d 1 0 2 8 9 5 7 4 a d 0 2 c a b 3 b 5 b 8 a 0 3 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ s p a w n . m p 3 - 4 a 4 2 0 4 b c 1 6 7 a 9 e 5 2 1 a d e f f 6 3 4 9 8 b 4 a b f . m p 3 s t r - f o l d i n g - 7 5 3 d 6 4 a e 6 2 7 c 9 4 3 7 8 c a f 7 7 0 a 6 c c b a 0 8 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ s p a w n _ e n e m y . m p 3 - e f 9 a e 0 8 5 2 c 1 4 f 4 3 3 d 3 e 1 f 5 b 4 2 e 5 5 5 3 4 d . m p 3 s t r - f o l d i n g - 3 7 6 4 d b 6 f d e f 0 5 4 7 5 e 7 5 a a 5 c 3 e 1 3 d 0 3 6 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ f l e i s c h _ u e b e r l a s t . m p 3 - b c d 1 b 1 0 f 9 5 3 1 e f c 3 f d d 3 8 c b e 2 8 3 3 c b 0 7 . m p 3 s t r - f o l d i n g - 0 e d 1 a 3 f 6 b 4 2 3 8 9 b f f 0 9 a 9 8 9 1 2 0 5 4 6 8 6 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ i n d i c a t o r . g d - f o l d i n g - a c 1 4 b 5 7 6 3 6 3 f 1 0 3 f d a 1 f a 7 0 e 6 e 9 1 b 3 e c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ p h a s e 2 . m p 3 - 3 9 f 8 d 9 b 0 b 6 5 3 1 2 0 1 0 b e 8 6 6 b 6 d a d f 5 a 4 2 . m p 3 s t r - f o l d i n g - f 5 8 5 0 9 a d 3 3 3 7 e 9 7 1 8 9 e 6 a e 6 3 8 5 3 2 4 0 a f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ p h a s e 3 . m p 3 - 9 2 6 2 6 9 3 1 e a b 0 5 a c 4 3 7 9 c 8 8 2 4 f c 0 1 e 3 3 e . m p 3 s t r - f o l d i n g - 7 3 8 b 3 d 5 4 0 b 9 f d f c d 0 0 c 1 8 0 8 9 8 f 1 b b 5 1 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ r i n g . m p 3 - 0 7 7 f 7 c 2 e 3 6 f e 6 b d 5 a d f 5 0 1 7 6 c b 6 e 0 b 8 b . m p 3 s t r - f o l d i n g - c 6 f 4 8 6 4 9 1 1 8 d d 4 5 9 c f 5 3 9 e 3 7 4 a 3 0 2 0 5 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ s a l v o . m p 3 - 7 0 9 e 2 4 8 5 4 e 2 b 9 e 1 7 5 a b e 7 4 f 6 8 8 4 8 f 9 9 b . m p 3 s t r - f o l d i n g - b b d 3 e 3 4 8 a 2 a 0 a 3 6 a b b 7 4 c 0 2 5 8 d a 7 f 6 3 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ s p a w n . m p 3 - 8 3 f 5 3 c b 5 f e 3 b 8 4 e d 4 8 9 3 f a a 5 9 d f 4 1 6 d 8 . m p 3 s t r - f o l d i n g - 9 6 b 2 f f c 8 5 f 1 6 1 4 3 e b d 6 5 9 0 b a d 5 a 7 6 4 6 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ t e l e p o r t . m p 3 - e 8 1 d 2 f 1 d 9 1 2 1 7 b 3 c 6 f c 4 a 9 8 5 b 4 7 5 1 9 e e . m p 3 s t r - f o l d i n g - 7 b d 1 7 c f 9 d 6 d 6 f 0 f 6 9 b 6 8 c 9 9 7 a 1 0 a 9 e 3 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ s e r v e r _ u e b e r l a s t . m p 3 - 8 3 4 d 0 6 e d d 8 4 5 d 3 2 1 9 4 e 9 2 e 7 7 2 d 5 c 9 b 8 d . m p 3 s t r - f o l d i n g - 8 c 1 4 0 0 6 8 8 0 a 7 4 b 2 b 4 2 2 e 7 a c e 3 1 f 0 a e c 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ t r i b u n a l _ d o w n . m p 3 - b 0 8 c 6 3 e b 1 0 2 0 e a 6 b 0 2 7 6 c 3 2 4 1 6 5 3 b b f d . m p 3 s t r - f o l d i n g - c 6 3 6 3 b d 6 c b 9 0 2 9 1 e b 8 1 2 1 f e e 9 8 0 6 a f 3 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ t r i b u n a l _ r e v i v e . m p 3 - 0 f d 0 a f 1 1 b 5 c 1 4 3 9 d 6 4 d 2 a 6 8 d 2 0 7 d 4 8 9 d . m p 3 s t r - f o l d i n g - a 4 e c d 2 b f b 0 1 b 3 d 1 3 b 5 e 0 1 4 6 e 7 8 5 a 7 2 8 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ b o s s _ t r i b u n a l _ s h i e l d . m p 3 - 4 c 8 8 9 2 e a 9 d e c 0 2 6 9 2 8 d 7 9 8 1 1 a a 4 3 3 d 3 c . m p 3 s t r - f o l d i n g - 2 f 3 7 e 9 0 7 3 1 9 c 4 9 e 2 0 f 3 a a 2 2 4 6 f 3 2 b 5 d 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k     0   -   M M C   T i t l e   T r a c k . m p 3 - 5 b 4 e 7 3 2 0 d 1 2 f 4 c f 8 e 7 d a 1 e b 8 2 b 8 5 a 0 9 d . m p 3 s t r - f o l d i n g - a b d 4 c 8 a 8 2 f 5 9 d 1 9 c 8 4 4 1 a 2 d c 6 e a e 4 3 8 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k     8 -   B o s s   P r o c e s s _   A c c e s s   D e n i e d . m p 3 - 2 6 4 6 9 7 b 5 0 f 0 9 7 d f c d 9 1 d 7 f 1 0 2 b 9 c e 5 9 e . m p 3 s t r - f o l d i n g - 8 7 e 0 9 1 3 c 6 a 0 0 8 c 2 0 4 e f a b 4 c a 5 a 8 7 9 3 9 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k     9   -   M a i n _ M e n u . m p 3 - d e b 7 d f 5 5 1 3 6 4 d 4 4 3 8 c f 9 a b 9 a a 4 e a 6 3 9 1 . m p 3 s t r - f o l d i n g - 1 1 2 5 7 d a a f e 5 8 0 3 4 c d c a d d b f 5 4 5 0 2 3 6 5 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   1   -   N e o n   F a u l t l i n e . m p 3 - 4 3 b a a 5 d 6 e f 3 4 9 0 b c a f d 3 1 b 9 3 9 5 0 7 4 a 8 4 . m p 3 s t r - f o l d i n g - 4 4 5 f 1 5 3 2 1 5 a 0 8 f 2 d 0 f 3 3 7 e 8 b d 3 6 8 c e 1 d . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   2   -   N e o n   F a u l t l i n e   2 . m p 3 - 6 a 3 e 1 9 f 5 b d f 4 1 0 d 4 3 f b 5 3 0 1 3 b 5 a 7 d 1 0 4 . m p 3 s t r - f o l d i n g - 4 d d b 4 f 6 e 4 1 a 5 7 5 5 f 5 c 1 a c 1 1 f a 2 4 f c 1 7 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   3   C h r o m e   B l o o d   P r o t o c o l . m p 3 - 0 4 e 7 a 5 7 2 b 6 6 0 8 e 4 7 d 5 9 e 7 a 6 0 5 b 0 e d 4 8 c . m p 3 s t r - f o l d i n g - 9 d 3 3 0 e f 0 5 7 5 6 5 6 1 d 3 2 1 6 8 0 a 6 a 1 9 8 e 9 7 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   4   -   C h r o m e   B l o o d   P r o t o c o l   2 . m p 3 - d 3 1 5 5 5 2 e a 7 3 7 7 9 e 6 b 1 0 8 f 1 5 2 2 8 d 0 7 7 2 f . m p 3 s t r - f o l d i n g - f 0 a e f 2 0 6 0 6 9 e f a 5 9 4 d a f f d a 8 a c 5 3 6 9 1 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   6   -   N e o n   B o s s   P r o t o c o l   2 . m p 3 - b c 0 4 7 1 4 9 1 d 7 8 a 6 5 1 0 2 7 8 8 a 1 9 d 3 b e 4 a d 0 . m p 3 s t r - f o l d i n g - a e 5 6 c 8 a 4 f 7 e 5 3 1 5 7 7 b 9 6 b 3 7 7 4 6 6 4 1 0 3 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   7   -   C h r o m e   C a t h e d r a l . m p 3 - 9 6 2 d 7 d d 3 8 1 6 8 7 a 9 0 9 8 8 3 4 8 2 1 a b 8 f 9 4 4 e . m p 3 s t r - f o l d i n g - a 2 6 3 2 4 1 5 6 9 d 7 6 5 2 3 d d 8 a 8 b e 7 2 e a 7 5 9 4 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ C l a w M a c h i n e G a m e s   -   M M C   O S T   T r a c k   8   -   C h r o m e   C a t h e d r a l . m p 3 - c 9 5 a b 6 3 b 9 3 7 c e 7 2 8 6 9 b 0 1 f 9 4 6 9 8 4 e 2 7 1 . m p 3 s t r - f o l d i n g - d 8 9 8 6 6 5 a d 1 0 7 3 2 3 8 8 2 1 2 4 a b d 5 2 3 b 7 b 4 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c l i c k _ 1 . m p 3 - 7 b b 1 3 c b b 3 2 6 7 4 1 f 5 7 6 3 7 e a f 4 b 3 b 7 b 4 9 1 . m p 3 s t r - f o l d i n g - d 6 a 8 8 5 c 3 d 6 6 b 2 6 5 8 4 7 a b c b 6 6 d 8 0 b f a 0 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c l i c k _ 2 . m p 3 - 4 8 5 f f 9 8 9 9 3 8 e a 6 9 f 2 f 2 a 7 a e 1 b 8 d 2 9 a d 8 . m p 3 s t r - f o l d i n g - d e d a 2 1 a 9 a d 4 9 f 4 6 5 3 7 a 0 1 e 5 4 1 3 9 2 d d a f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c o r p o _ a g e n t _ d a t a . t r e s - f o l d i n g - e 9 5 8 6 3 1 f a 9 f b d f 1 2 b 1 1 d 5 5 f e 8 4 4 6 5 f 3 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c r y s t a l   c o l l e c t i o n . m p 3 - 0 6 c 3 e a a b 7 2 4 b 0 9 3 d e 7 9 4 4 e 1 c a 5 7 d 9 1 9 7 . m p 3 s t r - f o l d i n g - 3 0 2 3 5 8 d 6 f 1 6 5 6 0 7 f b 4 0 9 3 0 8 2 7 2 4 c f 6 0 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c r y s t a l   d r o p . m p 3 - 7 2 f 4 e a 7 9 5 c 0 1 1 c 9 5 b b 5 9 1 6 c 5 2 c e 1 c a e 9 . m p 3 s t r - f o l d i n g - 2 b a b e 4 0 5 d e 3 a 1 c 1 1 1 4 1 7 a b 7 c 9 3 d a 7 8 c 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c r y s t a l 3 . m p 3 - 3 d 8 6 9 a e a a 2 3 7 a a 0 8 f 4 3 1 b 9 2 a 5 d 3 f 7 9 6 d . m p 3 s t r - f o l d i n g - 5 5 8 4 5 f c 9 6 2 5 9 6 4 e a 3 5 7 1 7 e 9 1 6 6 f 8 3 e 4 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c r y s t a l _ n o t _ s o _ s u b t l e . m p 3 - d 4 7 3 2 9 7 0 0 1 3 4 4 0 6 0 b e 6 3 7 1 9 b e 3 3 e 5 5 c 6 . m p 3 s t r - f o l d i n g - 7 f 9 0 f 0 b 4 5 5 5 7 a 7 6 3 e 7 a b c 6 d 5 a c f 6 1 0 c 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ c r y s t a l _ s u b t l e . m p 3 - e f e b a 3 e 9 e d 4 f b 1 8 1 a 7 0 6 b 2 6 d 3 a f e e 5 0 5 . m p 3 s t r - f o l d i n g - 9 a 4 0 3 3 7 c 0 a 5 f 3 8 2 7 3 1 a 3 2 b 0 5 9 6 d 0 9 4 d 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ d a s h . w a v - c e 1 4 2 c a 5 3 5 3 6 8 5 0 6 3 9 0 a b c 6 3 1 f 4 a 1 3 c 7 . s a m p l e - f o l d i n g - 0 8 c 0 4 3 c 1 1 1 5 7 c 5 7 4 a 4 f c b f 5 7 a 2 c 2 f e 4 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ E a t e r - R e g u l a r . t t f - d 7 3 f e 0 c 6 c 4 0 e d 9 c e 4 c c 0 b d 8 b e d c 8 4 f e 8 . f o n t d a t a - f o l d i n g - 7 7 c a 4 2 1 f 6 b 8 a 3 e c 7 e 1 6 1 6 0 a 0 a 2 7 0 c e f f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ e d i t o r _ l a y o u t . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ e d i t o r _ s c r i p t _ d o c _ c a c h e . r e s - f o l d i n g - a 7 d e 5 7 3 9 0 d 6 e 7 8 6 9 8 4 c a 2 0 c 7 0 a 8 3 1 1 2 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ E D M 1 . m p 3 - 0 a 0 f 2 6 b a 5 c d c d b 9 7 2 7 7 0 4 c 7 7 5 0 0 2 e 9 b 6 . m p 3 s t r - f o l d i n g - 1 a 4 c 8 9 c c 7 8 1 4 1 5 1 f c 1 6 a b e 1 f 3 0 a 9 4 a d e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ e n e m y _ b a s e . g d - f o l d i n g - a b 9 6 4 f 0 e 6 a 9 9 0 c e 0 3 5 2 a e b a 3 a c 8 3 2 5 f 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ e n e m y _ d e a t h . w a v - 4 3 4 6 a 2 2 0 6 a a d 8 5 d c b 5 a 1 e 0 b c a 0 b f f 6 6 8 . s a m p l e - f o l d i n g - 8 9 a 4 c 1 1 3 5 6 e e a 9 a 5 e 5 0 2 9 d f 5 b a b 9 8 e b 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ e x p l o s i o n . w a v - e 1 f 3 5 b 1 a 1 d c 4 b f 2 5 a 2 3 a 1 f 2 2 f 1 6 7 3 b e 5 . s a m p l e - f o l d i n g - 7 a a a 5 c 8 c 7 2 a 6 4 d b 2 b b 9 c f 4 a d 9 a e b a e b 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ E x p l o s i o n 1 . w a v - 9 2 4 d 8 7 8 8 d b 8 6 4 8 4 5 f 0 a 8 3 a 6 7 5 2 e 6 e 6 c 3 . s a m p l e - f o l d i n g - d 1 1 0 a 0 7 9 3 a 8 f 4 6 f 3 f c 7 f f 2 2 d d 9 3 5 a b 6 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ F l a v o r s - R e g u l a r . t t f - d d 0 8 a 2 1 8 d 3 4 5 e 5 9 9 3 f 8 5 1 2 0 f d 9 0 c c a 4 b . f o n t d a t a - f o l d i n g - a d 7 e 4 2 d e 9 1 5 6 9 d 6 6 e 7 a 8 5 b c 1 5 6 b a d 9 7 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e n o s - B o l d . t t f - 3 e 9 e b 7 2 f 1 a 5 2 a 0 3 9 b 7 d d 5 a c 1 0 6 1 c e 4 5 c . f o n t d a t a - f o l d i n g - 4 4 b 2 6 f d 3 a 1 7 e 7 2 b f 1 1 1 7 f 5 0 4 d 0 a a 6 a 3 d . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e n o s - I t a l i c . t t f - 6 d b 9 2 b a 9 f 0 2 e 4 c 2 b 1 6 e 2 e 3 5 1 3 9 3 a 1 3 7 d . f o n t d a t a - f o l d i n g - 1 0 f 2 a 4 3 4 6 1 5 e 8 f a 8 d 9 4 9 6 1 f 7 5 2 8 6 4 e 1 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e n o s - R e g u l a r . t t f - 8 f 5 b 6 f d 1 b 5 1 3 5 4 8 9 e 3 8 b 8 c 8 6 5 1 b a c c d 7 . f o n t d a t a - f o l d i n g - c 0 2 c b 2 c a 0 0 b c 5 d 8 9 5 f c d 8 b 0 2 d e 0 c a 9 4 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e n o s - S e m i B o l d . t t f - 0 b 7 d 2 b 5 e e 2 b 2 5 c 4 f e f e 8 1 4 2 a b 4 e 1 c c 6 7 . f o n t d a t a - f o l d i n g - 2 9 2 7 0 4 4 c e d 7 4 d d f 5 c 7 7 4 f c f 3 a a d 8 4 2 1 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e o - I t a l i c . t t f - 5 e 0 2 0 b 2 7 0 2 0 9 e b d 8 c 4 8 4 c 4 6 f 4 0 0 8 b 9 1 0 . f o n t d a t a - f o l d i n g - 6 d 8 e 1 a b c c a 9 9 e 0 6 b 1 d 2 4 f 9 6 2 7 f 7 7 7 c 8 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ G e o - R e g u l a r . t t f - 0 f 0 5 7 f f 8 7 c 2 c 9 7 9 9 e 8 7 6 7 b 0 7 f 6 8 d 9 1 d a . f o n t d a t a - f o l d i n g - 8 c 5 3 b e b c c 5 7 4 a a 4 e 5 6 9 8 9 0 9 0 3 8 9 0 5 c f 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ e n e m y . w a v - b 8 d f a e a 3 f 2 c 9 a f 7 7 a c 7 4 d 1 0 8 0 2 a 2 9 a 9 9 . s a m p l e - f o l d i n g - 5 3 c 9 c c 0 7 0 3 f 6 d 8 2 4 0 e 7 d a 1 d 6 1 c 4 a 9 d 2 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r . w a v - 2 f 0 3 e 7 7 d c a 5 6 e 3 a b 9 5 0 4 e 6 c a 1 5 e a 7 0 b 8 . s a m p l e - f o l d i n g - d 6 5 f c 1 d c 9 9 c 9 f f b 4 e 1 6 d 1 9 5 6 1 a 6 b 1 7 4 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ c a r m e n . m p 3 - f 0 e 2 d 7 7 8 3 6 f b a e e d e 8 e 7 1 2 8 1 d b 5 4 9 4 a 5 . m p 3 s t r - f o l d i n g - 1 4 2 1 e 7 e d a 9 8 d 0 c b b d 1 c f 0 4 6 3 2 c 0 3 9 f 0 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ d r _ f l e i s c h . m p 3 - a 2 b 5 d b 5 b 6 d 9 0 7 c 3 8 3 5 7 4 7 1 6 9 5 3 4 2 1 3 d 2 . m p 3 s t r - f o l d i n g - a 8 f b d b 9 c c e 9 7 b 7 0 a 8 2 4 e a f 6 c 0 d 8 0 d 8 e a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ i n g r i d . m p 3 - 5 e 0 4 e 6 d a b b c a 1 f 0 0 4 a 2 1 e c f 9 3 4 5 a 0 e d 6 . m p 3 s t r - f o l d i n g - 9 2 e 0 3 2 d d a 6 f 9 e 6 f 6 e d 5 3 c 6 7 1 7 8 d 1 0 d 2 b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ j u r g e n . m p 3 - f 3 e e 2 7 8 f 3 9 2 7 0 f 8 5 8 7 c 7 f 1 7 5 c d d b 9 1 a 3 . m p 3 s t r - f o l d i n g - 9 0 f b c b f 0 0 f e 7 4 a 1 6 2 4 8 2 7 f 8 f 4 8 3 a 3 6 c 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ k l a u s . m p 3 - 6 0 b 4 2 2 5 b d 7 c 6 e d c b 0 6 b a e 4 8 5 8 4 d b b e 2 6 . m p 3 s t r - f o l d i n g - 9 3 3 0 8 a c 5 b c 5 b 4 1 7 2 3 5 a 8 e 3 c a 7 8 9 2 9 7 d f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ k o s t a . m p 3 - 9 5 6 f 2 2 d 2 9 f c 8 8 f 3 2 8 b 2 a 7 6 f 6 4 5 8 7 4 6 e 6 . m p 3 s t r - f o l d i n g - 9 3 1 3 d 2 2 8 9 a 2 5 8 2 1 2 d a a c c 3 c f 4 6 0 2 5 e 0 b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ n u l l . m p 3 - 6 0 d e b d 7 3 5 8 a 8 3 d d d 3 5 f 5 6 e 4 d 5 a 6 2 d 9 8 e . m p 3 s t r - f o l d i n g - 3 3 5 5 3 8 3 d 3 9 8 8 1 8 3 c e 0 a a e 7 0 7 f 7 9 c 2 5 a 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ r o x y . m p 3 - 8 6 2 2 a c 3 7 3 8 a 0 1 a e 8 1 4 e 5 e 3 2 d 7 4 1 3 b c 2 5 . m p 3 s t r - f o l d i n g - c d b 4 8 1 1 3 4 5 c 2 7 8 a 1 6 2 8 d 8 8 7 7 c b d 9 7 b a 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ s a b i n e . m p 3 - 9 5 d a c 6 3 f 2 8 6 6 5 f 7 8 3 7 6 3 0 7 1 4 c f c 3 0 e 3 9 . m p 3 s t r - f o l d i n g - 0 7 f 8 0 c 5 b e 8 2 7 c 2 8 5 1 c a 9 b d e 5 7 8 8 b 4 2 6 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ h i t _ p l a y e r _ u n i t _ 4 0 4 . m p 3 - c 1 e 4 2 a 2 9 c b 6 c a 2 0 1 2 e 9 7 2 e a 2 8 d e 3 3 c 1 4 . m p 3 s t r - f o l d i n g - a c e 6 8 6 7 d 6 2 6 a c 0 3 0 6 3 3 d f 7 1 2 c 4 5 c f d f 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ I c e l a n d - R e g u l a r . t t f - c 8 4 9 5 2 c 1 6 1 a 3 8 6 9 d 2 6 3 2 e a d 1 2 d 3 5 f 0 4 8 . f o n t d a t a - f o l d i n g - 0 1 3 3 2 6 1 5 b 6 6 4 c 3 9 4 e 2 0 7 2 f 7 e 9 c 4 c c 3 5 b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ J e t B r a i n s M o n o - R e g u l a r . w o f f 2 - 6 6 5 1 c 3 4 9 7 2 4 6 a d a 5 4 2 9 7 7 6 a 6 c b 7 b 0 7 d d . f o n t d a t a - f o l d i n g - 9 e 0 1 0 3 a 9 a 0 2 f 1 3 e 0 b 5 7 a 9 0 d 3 7 5 2 8 3 2 e 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ k p o p 1 . m p 3 - 4 f 1 a e b 3 8 f 7 1 c 8 c f 8 5 6 7 6 c 2 8 d e 3 e 6 b 1 2 2 . m p 3 s t r - f o l d i n g - 4 4 0 8 5 c 2 1 b 4 c a e 4 5 b 3 2 8 0 2 3 3 c 9 9 0 d b 4 3 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ L a c q u e r - R e g u l a r . t t f - 5 5 b 4 5 9 2 0 3 7 a 5 d d a 4 a b e b c 6 b 3 e 2 e d 3 6 2 b . f o n t d a t a - f o l d i n g - 4 e e a c 8 6 c 5 4 1 8 4 a b 1 f c 3 7 9 3 5 6 c 1 7 7 0 1 5 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ l e v e l u p . w a v - 5 3 7 e 0 3 e d 3 2 f 1 7 9 9 8 7 f 5 3 d 0 3 9 e 3 3 b 3 8 6 b . s a m p l e - f o l d i n g - 4 0 c 9 b 2 d d 3 4 5 8 4 f b 8 4 7 6 d 8 4 3 a a 1 e e 0 a 9 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ m a i n . t s c n - f o l d i n g - 3 a d 5 c 1 5 c 4 f 3 2 5 0 d a 0 c c 7 c 1 a f 1 7 7 0 d 8 5 f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ m a i n _ m e n u . t s c n - e d i t s t a t e - 7 9 d d 3 a b 5 3 0 f c 0 a e d 4 f 9 b a 2 1 f 0 9 a b 2 e f d . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ m a i n _ m e n u . t s c n - f o l d i n g - 7 9 d d 3 a b 5 3 0 f c 0 a e d 4 f 9 b a 2 1 f 0 9 a b 2 e f d . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ m e n u _ c o n f i r m . w a v - c 0 a 8 d 2 c 2 3 3 1 0 7 a 3 e 2 8 b 8 f 8 9 e a f b 9 7 0 0 4 . s a m p l e - f o l d i n g - 4 3 f f d b 7 5 4 8 2 3 7 b 9 f 0 3 1 6 5 d c 8 9 c 4 4 7 e 0 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ m e n u _ s e l e c t . w a v - 7 2 c a 7 6 1 8 f 7 9 b f c 2 e d 2 c d 3 e f 4 a f 0 1 8 7 a d . s a m p l e - f o l d i n g - 4 7 b e 5 f 8 6 4 8 0 3 a 8 9 8 5 9 a 3 d 8 e 3 3 d 7 e 0 7 2 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M i c r o w a v e   S o u n d . m p 3 - f 6 e e 3 c d c a 3 5 d 1 f 6 0 e e b d 4 c c d 2 c f f 9 9 b c . m p 3 s t r - f o l d i n g - 7 7 6 a 7 d 0 2 0 7 1 5 e b a e 4 6 e c 4 0 4 3 9 6 4 a 2 9 f b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   -   O S T   -   C a r p e t   F l o o r 2 . m p 3 - 6 2 b 0 5 c f a 4 2 4 f d c c 5 9 b 6 b e 4 a 7 a 9 2 8 b 5 e e . m p 3 s t r - f o l d i n g - 3 9 4 3 1 2 0 4 8 d 6 6 1 8 f 3 f 2 4 2 7 1 d 9 c a 3 f 4 c f 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O s t   -   A I i s L o v e _ n e w _ b e s t . m p 3 - a 0 a 6 d 4 a 4 1 7 3 5 e b 1 f e c 0 4 2 c 6 0 e 5 8 b 5 f f 8 . m p 3 s t r - f o l d i n g - 9 b 7 e f 7 e 0 2 0 3 a e 6 5 9 d 3 f 3 c a 7 d b a 4 a 2 4 b c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   B o s s   F i g h t   3 . m p 3 - 5 d c 4 c d a 8 f 7 4 9 9 a 7 5 5 8 4 4 f 5 2 b 8 9 9 7 f 4 d a . m p 3 s t r - f o l d i n g - f f 6 2 6 5 5 e d d 0 0 4 8 7 b 2 c 0 9 e 7 a 5 9 5 7 4 0 5 1 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   D e a t h . m p 3 - 5 5 8 c 6 b b 5 a a 0 4 2 8 1 4 f d 7 c 8 1 8 6 1 0 b 6 5 4 e 9 . m p 3 s t r - f o l d i n g - 6 1 d f 5 8 b f 7 6 4 5 8 7 f a b 9 1 d 4 4 6 d 3 f 1 4 0 4 c 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   I n d u s t r i a l   ( 1 ) . m p 3 - 3 6 a 0 f 2 3 5 a e 9 2 b 5 0 4 6 c f c d 2 3 a 9 c 9 d 7 3 8 2 . m p 3 s t r - f o l d i n g - 1 8 b 8 c 1 6 a f b 4 9 d a e 9 3 4 9 b 0 3 d c 3 4 e 3 8 0 2 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   I n d u s t r i a l . m p 3 - b 2 e 0 4 f 5 8 3 2 b 3 4 7 8 6 2 1 e f c f 2 d e 3 5 5 1 f d d . m p 3 s t r - f o l d i n g - 3 0 2 0 3 d 5 4 9 1 4 8 b 9 2 8 0 7 e c 3 1 0 a f 4 e 1 c 3 2 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   L o n g   B o s s   F i g h t . m p 3 - 1 2 3 b 8 a 7 6 1 c 9 e b 6 0 4 e 4 f 3 e a 3 4 e 4 a c 3 2 4 e . m p 3 s t r - f o l d i n g - 8 2 0 6 a e b c f 5 2 9 0 c 0 3 c b 2 7 0 d f 8 0 f 9 b 4 1 c 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   M e t a l   ( 1 ) . m p 3 - a 9 5 3 c e e 8 6 7 b 0 8 7 a d 5 8 5 4 c 6 4 3 a a a 4 a 4 a 8 . m p 3 s t r - f o l d i n g - f 4 c 3 1 c 7 4 6 0 8 d 7 2 8 0 6 1 2 a c 7 6 4 2 7 6 c 9 a 8 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   M e t a l . m p 3 - 5 e f 7 9 d 3 5 0 1 c 1 2 0 c 0 0 6 6 5 0 4 1 5 7 4 d 8 f a d 1 . m p 3 s t r - f o l d i n g - 3 b e 1 6 8 1 6 8 c b 8 0 8 3 d b 0 3 5 c 8 d 2 1 f c 8 b c 9 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   S t r a a a a a n g e . m p 3 - 4 4 a 4 c 3 b 7 4 d c 5 b d 3 d 9 f 8 1 3 4 5 6 0 b 4 5 c f 1 0 . m p 3 s t r - f o l d i n g - b 4 0 1 e a 6 4 d a 8 8 4 7 1 3 b 3 4 1 9 d 9 5 2 f d 5 7 d f 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   T e c h n o   ( 1 ) . m p 3 - f f c 5 5 d e 7 9 0 b 9 b 7 1 5 1 1 c 2 a 7 7 c 2 3 c c a 1 5 4 . m p 3 s t r - f o l d i n g - a e 4 1 1 1 2 d 3 1 c f 2 d c e 7 b 1 5 0 7 6 6 3 e c 3 d 7 3 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   T e c h n o . m p 3 - 7 c 6 f a 0 9 f d 4 a 5 8 1 8 5 c 5 d 3 9 e 1 8 e 8 c e 3 d 8 a . m p 3 s t r - f o l d i n g - a 8 5 e 4 1 c c 8 c 4 d 1 f b 9 d 4 b b 2 e d a 3 3 0 b 6 1 d a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O s t   -   U n i t 4 0 4 _ 1 ( A I i s L o v e ) _ C R E D I T S . m p 3 - 5 1 9 1 1 8 2 f e f a c a 1 0 e 0 c 1 0 a 2 e a d a 1 0 e 3 d 8 . m p 3 s t r - f o l d i n g - e a 5 2 b f 7 2 6 6 b b 9 4 7 b 0 f b 2 f 6 a 4 f 5 f b 5 9 2 6 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   u n s e t t e l i n g   ( 1 ) . m p 3 - 7 9 b b 0 b 8 3 5 5 6 0 8 8 2 5 d 9 3 0 c f b 3 7 3 3 1 4 3 7 2 . m p 3 s t r - f o l d i n g - 3 0 c d b c 9 5 e f f 0 8 b a a 8 e 1 a 1 c e b a a 3 1 e 4 6 d . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   u n s e t t e l i n g . m p 3 - c 7 e 8 6 4 7 e b 8 f d b 2 8 b 8 c 0 6 6 6 3 8 8 5 f 2 8 c b 5 . m p 3 s t r - f o l d i n g - 3 8 e c f 6 1 6 1 8 0 3 0 e c 8 c 5 e b a c 4 c f b 2 1 2 d a 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ M M C   O S T   -   u n s e t t l e i n g . m p 3 - d f 3 b 4 b f 4 f 7 2 6 2 1 4 9 c 6 d 8 f e 4 4 e e 5 6 8 2 f 4 . m p 3 s t r - f o l d i n g - 3 7 e c a 7 c a d 8 6 2 d 4 a 7 3 7 a 8 c 3 1 5 d 4 5 c 8 9 c a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ O r b i t r o n - B o l d . w o f f 2 - 9 2 b 6 5 7 d a 3 b 5 8 1 3 f c 7 6 7 a 5 f 3 5 7 0 5 e 4 6 c 4 . f o n t d a t a - f o l d i n g - 1 4 2 c c 1 3 0 4 2 3 3 b e 2 e c c 5 1 5 a a 9 7 1 7 3 5 a 6 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ P a s s e r o O n e - R e g u l a r . t t f - c d 1 d 0 a 6 2 c 7 7 6 3 c d a 6 b b f 9 8 c d 0 6 9 d e 0 9 e . f o n t d a t a - f o l d i n g - 6 1 c c 1 0 4 9 6 0 b a f 1 e 5 5 d 5 3 3 3 c b 2 0 9 f c 5 6 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ h e a l t h . m p 3 - c 6 c c 5 c b 0 8 1 2 3 7 8 5 e 4 b 6 f 3 f 4 5 e 5 c d 2 d 6 1 . m p 3 s t r - f o l d i n g - 7 0 7 3 4 b 2 e d 6 3 8 5 1 9 0 e 7 1 8 2 6 5 1 5 a 4 f 9 8 4 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ h e a l t h . w a v - b f 4 6 a 1 1 9 0 f 4 f 2 b c 0 3 7 7 a 6 1 3 d 7 6 1 0 4 d b d . s a m p l e - f o l d i n g - 7 2 f 0 5 9 1 1 d 2 b 5 1 8 8 0 9 b 1 d f d b 0 d 5 b 0 4 b 3 e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ s e e d - 1 3 3 7 _ h i g h - q u a l i t y - i t e m - p i c k u p - s o u n d - e f f e c t - r e w a r d i n g _ 2 0 2 6 0 3 1 0 T 1 7 5 1 1 1 Z _ 1 3 3 7 . o g g - 9 8 0 8 a f f 6 4 f 7 1 2 6 d a 6 c f e 6 0 7 e f 2 6 2 c 1 6 b . o g g v o r b i s s t r - f o l d i n g - 1 7 6 f f 8 5 3 5 6 3 1 3 c 2 9 3 6 7 b 2 b d c 4 0 8 b 1 7 8 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ s e e d - 1 3 3 7 _ h i g h - q u a l i t y - i t e m - p i c k u p - s o u n d - e f f e c t - r e w a r d i n g _ 2 0 2 6 0 3 1 0 T 1 7 5 1 1 1 Z _ 1 3 3 7 . w a v - b f 4 4 2 7 f 8 9 c e 1 8 f c e 6 1 1 2 7 b b 0 2 0 3 4 9 4 1 0 . s a m p l e - f o l d i n g - c 3 a 2 6 3 7 f 2 5 a 6 2 f a b 3 0 d 3 d 3 5 a 0 e 3 f 5 8 8 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ s e e d - 1 3 3 7 _ h i g h - q u a l i t y - i t e m - p i c k u p - s o u n d - e f f e c t - r e w a r d i n g _ 2 0 2 6 0 3 1 0 T 1 7 5 1 1 1 Z _ 1 3 3 7 . w a v - f 4 f e 5 7 1 8 a 0 b 7 6 0 8 c 2 c 6 f c 8 7 b 9 7 c b 3 1 5 8 . s a m p l e - f o l d i n g - 6 0 c a e 1 9 4 0 2 d 1 a 7 f f d 7 0 7 1 9 4 9 d d b 9 8 0 3 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p i c k u p _ x p . w a v - 8 8 5 7 d c 3 4 a e 8 d 1 f 1 2 9 d e 7 4 0 e 4 2 7 6 5 4 e e 2 . s a m p l e - f o l d i n g - 6 6 1 9 f 1 1 a b 0 0 f c f 3 c a 3 d 3 f b e e 3 f 5 6 b f 7 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p l a y e r _ d e a t h . w a v - a 4 0 3 b b d f 8 e 3 b 9 7 c 7 9 e e 3 f 3 8 6 6 5 2 e d b 1 7 . s a m p l e - f o l d i n g - 2 d 1 2 8 b d 0 d b c 8 6 4 e 2 1 9 3 8 8 c a e b 4 5 5 a a 0 b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p o w e r f u l _ e x p l o s i o n . m p 3 - 2 b 2 5 f 4 2 1 b c 1 a 0 3 6 a d a f 9 d 6 9 7 1 5 8 8 0 7 6 e . m p 3 s t r - f o l d i n g - 6 5 6 6 0 4 6 b 0 2 4 5 a 9 b 0 f e 5 e 3 c 6 a 0 4 4 6 e b 5 b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ p r o j e c t _ m e t a d a t a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ R u b i k I s o - R e g u l a r . t t f - b 7 b f 9 9 7 6 f 5 f 4 3 b 0 4 6 8 8 5 4 3 8 f 2 c f 3 6 2 a f . f o n t d a t a - f o l d i n g - 5 6 5 1 b c 4 a e d 5 c 2 7 1 b e a e 8 5 7 f 4 d 2 1 d 4 6 9 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s c i - f i _ l a s e r _ p e w . m p 3 - 8 0 c d 5 1 1 6 3 0 a b 8 c 6 8 f c 2 8 9 0 3 6 0 8 8 f e c 9 0 . m p 3 s t r - f o l d i n g - e d 9 f 6 9 4 3 6 e 2 5 e 6 e 3 5 f 6 1 d 4 7 8 a d 6 c 6 c 2 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s c i - f i _ l a s e r _ s h o t 1 . m p 3 - 5 8 b 8 e 7 5 f f 9 8 3 0 d 5 5 6 9 f 2 0 e e 5 7 8 c 9 7 6 9 b . m p 3 s t r - f o l d i n g - 1 6 9 8 7 c b b d 0 f 6 4 f d 4 f 9 2 1 c d a b 1 6 f c 1 3 0 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s c r i p t _ e d i t o r _ c a c h e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s f x _ 1 7 7 2 7 8 9 1 3 4 6 6 2 . m p 3 - 6 0 4 8 e 4 5 6 6 4 6 f 0 4 7 0 0 8 3 e 0 0 b a f 9 8 4 c c 0 e . m p 3 s t r - f o l d i n g - 3 f b d 0 5 4 2 5 8 1 5 2 7 e 9 7 6 5 9 7 2 6 5 6 5 4 2 3 a 1 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ a k t e n k o f f e r . m p 3 - b d e 4 d 8 7 0 1 d 5 c 8 2 1 e e 6 a d a f b 8 4 2 8 4 7 e 1 3 . m p 3 s t r - f o l d i n g - 9 0 d 5 e e e 1 3 f f 7 4 0 d 5 7 f 9 f b 1 0 5 a c 5 8 b 8 e 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ b i o h a z a r d . m p 3 - c d 5 c d 4 4 6 3 a f 7 0 e 1 7 1 9 4 3 9 2 b 9 0 4 4 f 6 c e b . m p 3 s t r - f o l d i n g - 5 3 f 6 1 8 e 2 8 b 6 a 3 9 1 4 6 1 4 b 8 c 3 c 2 1 0 4 9 6 3 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ c o 2 _ f e u e r l o e s c h e r . m p 3 - a e 1 6 6 d e c 7 a c c f 1 b 5 3 9 0 0 7 5 8 1 6 4 7 8 b 4 2 8 . m p 3 s t r - f o l d i n g - a 2 1 5 7 8 e 8 a 4 c b a 3 a e e 6 e e 4 0 6 f 0 a 5 1 0 6 2 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ f l a m m e n w e r f e r . m p 3 - e 6 a 2 c a 2 7 6 8 d 4 e c 8 2 7 4 7 0 5 1 d 1 f 7 c 2 0 9 a d . m p 3 s t r - f o l d i n g - e f c f 4 c f e 6 9 9 1 d 8 4 f 2 c 7 c a a 4 3 1 e b 1 f c 4 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ g a s 9 . m p 3 - f c a f 7 1 1 6 3 7 8 8 6 8 4 4 a 1 a 9 8 0 2 7 5 e 6 f e 1 b 1 . m p 3 s t r - f o l d i n g - 2 3 1 2 6 0 1 7 f 8 6 8 7 6 2 7 d c f c 3 3 f 1 4 a 3 9 2 c 8 e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ h e f t k l a m m e r . m p 3 - 4 2 0 d 3 7 b 5 b a 8 0 4 4 f 5 a 7 a 8 9 c 4 6 8 a 8 0 2 c a c . m p 3 s t r - f o l d i n g - b 0 0 f c 5 e f 3 4 9 1 c f e 6 7 a 9 0 3 7 d 5 1 1 1 4 7 6 3 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ k a b e l p e i t s c h e . m p 3 - 3 8 6 5 d e 1 4 0 1 a 2 c 8 f 5 2 c b 7 9 f e d 7 2 3 a 4 5 4 b . m p 3 s t r - f o l d i n g - 2 1 d e 2 1 0 8 8 7 c 2 c d d e e 4 6 6 7 f f a 9 a 1 f f a d b . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ k e t t e n s a e g e . m p 3 - 4 a 4 5 a 4 f a c 4 1 c e b 6 d d 3 8 9 2 1 a 6 1 b 2 7 d 1 c 8 . m p 3 s t r - f o l d i n g - 3 a f 3 6 9 7 c 9 4 5 c 3 5 c 1 7 2 6 e 8 7 b 1 9 3 b e d b 9 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ l o c h e r . m p 3 - e a d 8 e 5 5 2 9 2 c 0 4 5 3 6 b 1 e 2 a a c f 0 b 9 8 1 6 1 4 . m p 3 s t r - f o l d i n g - 8 e c 3 f 6 f 6 3 8 3 3 2 b f 5 b 4 e f b 7 2 a 8 6 d 7 8 d 2 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ m e e t i n g _ p r o t o k o l l . m p 3 - 8 a 9 9 2 2 1 8 2 8 7 b d 0 d b 2 0 e a 8 3 2 c 3 6 9 5 2 8 4 9 . m p 3 s t r - f o l d i n g - 0 1 f 9 3 0 a 5 6 5 1 e c 4 7 9 5 5 b d 7 1 4 e e b b 5 4 6 a 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ m e g a p h o n . m p 3 - b 8 9 7 6 8 4 8 9 3 a a 1 d 1 9 3 4 f 6 7 6 a 4 2 b 2 7 5 b c 1 . m p 3 s t r - f o l d i n g - c 7 1 f a 9 1 e 8 5 1 d 6 8 d 7 8 5 9 6 1 e c a 3 0 d 6 6 8 d e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ m i k r o w e l l e . m p 3 - 6 3 b 8 0 e a 2 0 1 b c 0 e e f 7 1 8 3 7 2 b 0 f d 1 d 2 c 6 4 . m p 3 s t r - f o l d i n g - b 5 6 6 0 3 3 f 8 c 3 4 5 f 1 d 8 5 c b 3 2 b 2 d d f 9 9 6 2 e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p a g e r _ b o m b e . m p 3 - 5 f 8 5 5 a b 9 9 f a a 2 2 5 6 7 6 d 1 f 4 a 9 0 e f a 3 e e 0 . m p 3 s t r - f o l d i n g - e c 3 d 4 2 e b b 4 0 7 8 8 5 4 a a f e 7 5 0 c 5 f b 3 4 7 8 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p a p i e r _ s h u r i k e n . m p 3 - c 5 0 e c 1 d 0 a 3 6 b 3 4 7 1 2 6 7 c 2 d 6 1 d 8 f 5 a b f c . m p 3 s t r - f o l d i n g - 2 c e f 1 f 3 1 a b 8 8 d 9 4 e d 9 7 f e a 0 1 a 5 4 2 3 5 e e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p i n g . m p 3 - 4 8 a 7 b 3 b 7 1 b d 8 f b 3 2 c b 8 9 9 a b a b 1 4 f e 2 c 9 . m p 3 s t r - f o l d i n g - f f d 7 b f 2 7 e b c f 9 e b 8 9 6 d 8 d 3 6 b 4 0 9 3 5 d 7 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p o w e r p o i n t . m p 3 - f 4 c 8 3 3 c b e 6 3 9 3 d d b 6 2 f 0 1 4 1 9 5 4 d a d 1 b 0 . m p 3 s t r - f o l d i n g - 2 e 8 1 d f a 3 1 a 4 6 d 2 e f 4 5 4 c 3 4 4 b 0 e 1 5 d 2 b a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p p _ b u r s t . m p 3 - 3 1 4 e 4 f 1 c b 1 8 1 f 8 f 1 3 e 7 8 3 3 1 a 2 7 5 1 f 0 b 3 . m p 3 s t r - f o l d i n g - 4 a 6 6 4 e 2 c 8 3 9 a f 0 1 3 7 f 9 0 c 0 7 b 0 2 5 2 d 8 8 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p p _ c l i c k . m p 3 - 6 f a e 1 6 e b f 8 b 3 d a 0 0 9 0 0 4 9 b f 8 9 e c c d d 9 7 . m p 3 s t r - f o l d i n g - 8 7 1 d 4 1 3 8 8 3 1 b 1 a c 4 a 8 7 3 b 0 7 a 1 2 c e 3 0 e c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p p _ g l i t c h . m p 3 - e f 9 6 2 3 d 2 4 9 f 2 d 0 9 e 2 1 7 9 6 5 7 2 b 3 0 a f d 9 a . m p 3 s t r - f o l d i n g - e 4 c 6 e a 0 0 f 3 1 b 3 e d 8 4 2 2 b a 4 3 c b 0 3 9 a e 9 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p p _ p i e r c e . m p 3 - 8 f 7 2 6 2 b 0 a 4 a 1 6 a 3 d e 4 9 3 c a 8 f e f c e c e 0 7 . m p 3 s t r - f o l d i n g - 7 9 e 0 8 4 7 f e c f 2 4 d 8 3 4 d 4 f b f 5 2 1 d 0 5 3 a 5 e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ p p _ w u m m . m p 3 - 8 3 a a 2 8 d a 5 b e 4 9 1 c b 4 b 5 8 1 1 2 b f b a f f 5 2 8 . m p 3 s t r - f o l d i n g - 9 4 5 4 8 2 9 b f f 4 f 0 e 9 7 c 5 3 f f 3 5 7 8 6 3 7 d 2 2 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ r e d a c t e d . m p 3 - b 0 2 7 5 b c 5 5 c e b c b e 0 4 5 8 6 c 5 5 7 5 2 d b f a 4 6 . m p 3 s t r - f o l d i n g - 6 1 7 f 4 0 a 4 e 6 6 e 8 f 7 1 e 2 e c f 8 1 0 f 4 6 e 9 d 0 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ s c h l u e s s e l . m p 3 - 8 7 c 4 4 a 4 4 7 d 2 d c 1 0 a 9 8 2 6 a f a f e 9 3 b a 1 0 a . m p 3 s t r - f o l d i n g - a e a 9 2 c e 0 b 5 6 8 1 b f 1 0 8 2 8 4 e 7 5 5 e b a 0 4 0 e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ s t a u b s a u g e r . m p 3 - 0 2 7 f f 1 4 2 e 8 8 6 3 7 3 d 3 4 f e 3 b 4 8 a 1 a e f 7 2 1 . m p 3 s t r - f o l d i n g - 0 4 5 c 9 b 5 f 6 6 6 0 9 0 8 5 c 9 e c d b 7 a 8 9 e 3 8 c 8 8 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ t a b e l l e . m p 3 - 7 7 3 e b d 9 6 2 e 9 7 5 e c 7 e 5 7 f b d 5 0 1 a 5 d a 9 f 4 . m p 3 s t r - f o l d i n g - 6 d b 5 e c e e f 3 c 5 9 a b b b 1 c e a 7 9 9 d a b 7 9 5 a 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ t a s c h e n m e s s e r . m p 3 - 9 5 4 e a e 8 6 b 9 7 7 7 0 c 6 3 8 6 c 9 b b d 6 4 3 b 4 e e e . m p 3 s t r - f o l d i n g - 7 a 7 1 4 7 e 3 b e a e 0 5 9 f d f d 3 c c f d f a 9 e 3 8 5 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ t o a s t e r . w a v - 9 c 4 b a 8 b 7 5 6 b 3 e e 0 0 3 f 8 4 2 c 4 f c 2 e e 8 e a 9 . s a m p l e - f o l d i n g - d 2 0 6 8 5 c 0 6 0 a 4 2 7 d 8 0 b 2 6 f 7 3 4 c 7 4 d 5 d 7 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ t o a s t e r _ 2 . w a v - 4 3 6 2 1 f a d 0 4 e 9 f c 1 3 a d f 4 4 d e 0 c 2 6 6 7 3 9 7 . s a m p l e - f o l d i n g - a 1 7 e 8 5 3 7 6 e 9 f 0 c b 5 5 7 3 2 5 4 a f e 4 5 9 0 6 3 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ t o a s t e r _ a r m . m p 3 - 9 f f 8 7 d 0 7 0 e 6 f a 1 3 c c e b 9 2 c c 0 d f e 7 0 8 4 6 . m p 3 s t r - f o l d i n g - 2 3 2 6 b e e 1 1 6 2 a 4 9 c 0 c 3 b 1 6 3 f 7 a c 2 d e e 9 a . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ u s b _ g r a n a t e . m p 3 - 3 6 1 1 e 3 6 6 8 1 d 4 0 f c 8 6 0 4 a 1 c 0 a 9 8 8 8 2 d d 9 . m p 3 s t r - f o l d i n g - c 9 8 9 8 4 a 3 3 d 9 5 6 b d 6 f f d a b d b 8 9 0 0 0 6 6 4 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ v i o l a t i o n . m p 3 - 2 f 1 c e 7 5 2 d a 6 0 1 1 a 2 3 1 6 3 7 b 8 b 7 1 7 2 6 d 1 a . m p 3 s t r - f o l d i n g - e 4 3 9 f 8 0 6 c 1 2 5 3 a b 0 d d f 4 9 d c 2 4 0 1 d e 5 e 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s h o o t _ w i s c h m o p p . m p 3 - 3 3 3 2 4 9 9 0 a 9 1 9 5 c c 7 0 6 4 a 7 7 f 8 1 3 9 7 f 8 8 c . m p 3 s t r - f o l d i n g - 5 4 4 c b b 6 8 0 c 1 0 b 3 8 a 4 7 a 3 1 a b 0 0 9 c b 5 8 0 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ S i l k s c r e e n - B o l d . t t f - c 5 b f e 2 0 6 a 7 f 2 6 b 7 a 8 2 6 f 1 4 4 a f b f e 2 7 4 7 . f o n t d a t a - f o l d i n g - e a 8 9 a 4 2 f 9 4 4 0 1 8 a b f 8 6 8 c 8 4 f 2 d 7 e 3 0 3 9 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ S i l k s c r e e n - R e g u l a r . t t f - 0 0 8 8 f 2 0 0 f 2 f 1 c 0 2 c 3 7 1 9 6 2 c b 8 d 2 7 7 3 3 3 . f o n t d a t a - f o l d i n g - 6 6 3 d 9 1 1 b 9 e 8 0 c 3 e 6 7 4 5 e 0 5 b d 6 6 4 f a 6 1 f . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s m a l l _ i t e m _ p i c k u p _ c h i m e , _ 8 - b i t _ s t y l e , _ c y . m p 3 - 0 2 0 f 2 4 9 a f a 6 9 2 0 e 1 3 3 0 f 4 a e 2 9 2 5 6 b 1 6 0 . m p 3 s t r - f o l d i n g - e e 0 5 6 4 8 8 d e 1 c 6 1 1 5 a 1 f 7 b c 8 1 0 0 f 2 5 e a 7 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s m a l l _ i t e m _ p i c k u p _ c h i m e , _ c y b e r p u n k . m p 3 - 3 2 0 4 9 8 5 9 8 e 9 d 5 6 4 f b 9 0 b 9 c c 6 8 9 b a d b 3 4 . m p 3 s t r - f o l d i n g - 2 6 3 6 d d a 2 3 1 a 1 2 3 5 e e 4 1 f 9 f b 4 e b 7 7 d 2 a c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ s m a l l _ i t e m _ p i c k u p _ c h i m e _ g o l d . m p 3 - b 1 8 8 d c 0 9 8 d a 2 b 9 0 f 7 4 f 3 8 5 d b 9 8 a f b c 2 f . m p 3 s t r - f o l d i n g - 6 e b 6 e 7 4 f c e 3 6 a 1 1 d 0 0 2 3 e d 3 6 4 0 6 1 3 d 8 4 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ S t a u b s a u g e r _ 3 0 0 0 _ s o u n d . m p 3 - 9 8 d f 8 c b 8 9 2 2 c 5 9 d 5 5 f f 6 7 e 1 5 b 3 4 7 1 0 0 7 . m p 3 s t r - f o l d i n g - e 7 8 8 0 2 a f d a 0 c 8 8 d 2 2 e c 3 c 6 d 2 d 0 4 e 2 4 3 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ T o a s t . w a v - 0 8 f d a 2 8 d f 9 b 1 3 3 5 8 0 e e c 8 9 f 8 4 0 c 0 f 3 3 0 . s a m p l e - f o l d i n g - 2 4 0 d f c 2 8 7 f 5 6 2 9 c 4 1 6 3 0 5 f 8 c 4 d b f f 2 2 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 2 6 3 6 2 2 6 1 4 _ g l a s s e s - c l i n k i n g _ 2 0 2 6 0 3 1 0 T 1 7 1 9 0 1 Z _ 1 2 6 3 6 2 2 6 1 4 . o g g - 6 1 e 3 6 4 e 2 c 7 7 4 f b 3 e 7 c f c d 7 b c c c f a a a 4 3 . o g g v o r b i s s t r - f o l d i n g - 9 1 a 3 7 0 d d 6 e 4 1 e a 8 3 f c 6 7 e 0 5 c 7 d 1 c 6 f 9 c . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 2 6 3 6 2 2 6 1 4 _ g l a s s e s - c l i n k i n g _ 2 0 2 6 0 3 1 0 T 1 7 1 9 0 1 Z _ 1 2 6 3 6 2 2 6 1 4 . w a v - 8 8 1 4 d d e 7 8 3 a 8 d f 3 f c 1 7 c 4 a a 8 7 9 3 e 8 e 3 b . s a m p l e - f o l d i n g - a 5 1 a f 8 6 2 2 a c 8 d 5 9 5 6 b 1 e c 1 6 8 b 3 7 d d b 9 3 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 2 6 3 6 2 2 6 1 4 _ g l a s s e s - c l i n k i n g _ 2 0 2 6 0 3 1 0 T 1 7 1 9 0 1 Z _ 1 2 6 3 6 2 2 6 1 4 . w a v - a 5 6 c 1 9 f f e a e c f 9 e 5 0 0 a d 7 6 b d 8 6 9 a c e 4 1 . s a m p l e - f o l d i n g - 5 5 7 1 1 a d 0 7 a f 2 a c 9 9 b 2 e 2 6 b e 9 5 1 d 1 1 9 5 2 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 7 1 7 3 0 6 5 7 9 _ h i g h - q u a l i t y - u s e r - i n t e r f a c e - s o u n d - e f f e c t - c l e a n - t _ 2 0 2 6 0 3 0 9 T 1 6 0 8 0 2 Z _ 1 7 1 7 3 0 6 5 7 9 . o g g - 2 3 7 c d 8 c 1 9 9 d 4 4 d 3 f 5 2 2 f 0 a 1 8 6 d f 0 d c 1 c . o g g v o r b i s s t r - f o l d i n g - 8 6 a 4 2 0 6 b d a 3 7 3 f 0 9 6 f 7 5 6 b e 1 e e 2 a c 0 d 5 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 7 1 7 3 0 6 5 7 9 _ h i g h - q u a l i t y - u s e r - i n t e r f a c e - s o u n d - e f f e c t - c l e a n - t _ 2 0 2 6 0 3 0 9 T 1 6 0 8 0 2 Z _ 1 7 1 7 3 0 6 5 7 9 . w a v - 1 1 7 4 4 1 7 5 3 3 8 5 7 b c a f e 1 9 6 0 e e 5 1 b 3 e 4 e d . s a m p l e - f o l d i n g - 0 0 c 6 1 1 b e 9 5 c 4 7 d b 4 4 4 5 a 4 e 9 0 b 9 a 4 d b 1 0 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ e d i t o r \ u i _ s e e d - 1 7 1 7 3 0 6 5 7 9 _ h i g h - q u a l i t y - u s e r - i n t e r f a c e - s o u n d - e f f e c t - c l e a n - t _ 2 0 2 6 0 3 0 9 T 1 6 0 8 0 2 Z _ 1 7 1 7 3 0 6 5 7 9 . w a v - a a 4 a a 6 3 e c 4 0 0 6 f 0 8 f 6 8 6 b 9 6 c c 6 3 8 9 0 b 8 . s a m p l e - f o l d i n g - 2 1 5 3 3 5 8 a e 1 7 1 b 5 d 3 4 2 d 8 2 6 0 5 6 b a 8 b 9 d 1 . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ g l o b a l _ s c r i p t _ c l a s s _ c a c h e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ . g o d o t \ s c e n e _ g r o u p s _ c a c h e . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ a d d o n s \ g d s c r i p t _ t e s t _ a g e n t \ a g e n t _ d o c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ a d d o n s \ g d s c r i p t _ t e s t _ a g e n t \ p l u g i n . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ a d d o n s \ g d s c r i p t _ t e s t _ a g e n t \ p l u g i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ a d d o n s \ g d s c r i p t _ t e s t _ a g e n t \ R E A D M E . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ c e o - f l o o r - p a t t e r n - s y s t e m . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ d a i l y - r e v i e w - 2 0 2 6 - 0 3 - 1 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ i m m o v a b l e _ o b j e c t s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ M M C _ B a c k g r o u n d _ B u g _ A n a l y s i s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ M M C _ B a c k g r o u n d _ E n h a n c e m e n t _ P l a n . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ M M C _ G D D _ B a c k g r o u n d _ S y s t e m _ U p d a t e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ M M C _ S p r i n t _ 3 _ P l a n . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ M M C _ V i s u a l _ F i x _ P l a n _ S p r i n t . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ r o o m _ d e c o r a t o r _ i n t e g r a t i o n . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ s p r i n t - 3 - s t a t u s - u p d a t e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ S p r i n t _ 3 _ P l a n . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ A R C H I V E D \ S p r i n t _ 3 _ S t a t u s _ U p d a t e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ a s s e t _ s u m m a r y . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ c o r p o r a t e _ b e n e f i t s _ u n l o c k _ s y s t e m . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e n d l o s m o d u s _ a r c h i t e k t u r . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e n t i t y _ b i b l e   1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e n t i t y _ b i b l e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e n t i t y _ b i b l e _ a p p e n d i x 0 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e n t i t y _ b i b l e _ v 2 . 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ e x p a n s i o n _ p l a n _ v 1 . 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ c h a r a c t e r _ m m c _ d e r _ b e t r i e b s p r u e f e r _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ c h a r a c t e r _ m m c _ d e r _ b e t r i e b s r a t _ 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ c h a r a c t e r _ m m c _ d e r _ c h e f k o c h _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ c h a r a c t e r _ m m c _ d e r _ f i t n e s s i n s t r u k t o r _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ c h a r a c t e r _ m m c _ d i e _ a g o _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d a s _ k p i _ m o n s t e r _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ a u t o n o m e _ a r m _ 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ b e w e r t u n g s _ b o t _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ b i o m a s s e _ b l o b _ 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ k a n t i n e n _ k o c h _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ p e r s o n a l _ t r a i n e r _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ p r o t e i n _ s h a k e r _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d e r _ r e v i s i o n s _ l o o p _ 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d i e _ r e i n i g u n g s k r a f t _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ c r e a t e _ n p c _ d i e _ s p i n n i n g _ k l a s s e _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ i m p r o v e _ p r o m p t _ m m c _ c o d e _ r e v i e w _ u x _ a u d i t _ 2 0 2 6 - 0 3 - 3 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ i m p r o v e _ p r o m p t _ p r o j e c t _ a u d i t _ p h a s e _ p l a n _ 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ i m p r o v e _ p r o m p t _ s o f t w a r e _ a r c h i t e c t u r e _ d o c u m e n t _ 2 0 2 6 - 0 3 - 2 4 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ f a b r i c _ i m p r o v e _ p r o m p t _ s t e p s _ t o _ c o m p l e t i o n _ 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ G a m e   a r c h i t e c t . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ g a m e _ d e s i g n _ d o c u m e n t _ v 2 . 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ G D D v 3 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ G i t H u b _ G r u n d l a g e n . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ I M P L E M E N T A T I O N _ S T A T U S . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ k n o w l e d g e _ s o u r c e s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ l e v e l _ f l o w _ i m p l e m e n t a t i o n _ p l a n _ v 1 . 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ M A S T E R _ G D D . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ M e a t _ M a c h i n e _ C y c l e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ M M C   D o k u 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ M M C   G D D _ v 4 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 3 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 4 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 5 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 6 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 8 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 2 9 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c - n i g h t l y - r e v i e w - 2 0 2 6 - 0 3 - 3 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ m m c _ f u l l _ a u d i t _ 2 0 2 6 - 0 3 - 3 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ M M C _ S p r i t e s h e e t _ G u i d e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ n a n o b a n a _ p r o m p t s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ n e w _ e n e m i e s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ s p r i t e _ r e p o r t _ 2 0 2 6 - 0 3 - 3 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ U I _ d e s i g n _ g u i d e . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ u n i q u e _ u p g r a d e s _ s y s t e m . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d o c s \ v f x - a u d i t . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ c a r m e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ d r _ f l e i s c h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ i n g r i d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ j u r g e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ k l a u s _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ k o s t a _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ n u l l _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ r o x y _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ s a b i n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ c h a r a c t e r s \ u n i t _ 4 0 4 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ a b t e i l u n g s l e i t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ c l i p b o a r d _ k a r e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o m p l i a n c e _ o f f i c e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o r p o _ a g e n t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o r p o _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ c u b i c l e _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ f i r e w a l l _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ f l o a t i n g _ e x c e l _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ h e a l b o t _ m k i i _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ h o p p e r _ z e c k e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ h r _ m a n a g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ p a t c h _ t u e s d a y _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ p e r f o r m a n c e _ r e v i e w e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ p r i n t e r _ j a m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 1 _ o f f i c e \ s p a m _ b o t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ b o s s _ v 2 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ b i t _ s i p h o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ b u s _ p i r a t e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ d a t a _ w r a i t h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ g a r b a g e _ c o l l e c t o r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ i o _ w a r d e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ j a n i t o r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k a b e l a r m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k a b e l m a n n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k e r n e l _ c r a s h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ l o g i c _ b o m b _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ p a c k e t _ s n i f f e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s e r v e r _ k o p f _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s p i d e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s t a c k _ o v e r f l o w _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ u p d a t e _ r u n n e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ a c q u i s i t i o n _ a c e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o a r d r o o m _ b o u n c e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o a r d _ m e m b e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o d y g u a r d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ c o r p o r a t e _ e s p i o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ e x e c _ a s s i s t a n t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ g o l d e n _ h a n d s h a k e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ h r _ i n q u i s i t o r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ k e l l n e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l e g a l _ d r o i d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l o b b y i s t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l u x u r y _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e c h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e g a f o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e r g e r _ m e g a l i t h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p o r t f o l i o _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p r o f i t _ p r o p h e t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p r _ p r o t o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ q u a r t e r l y _ r e v i e w e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ s c h i l d _ t r a e g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ s h a r e h o l d e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ t a x _ e v a d e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ z i g a r r e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 1 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 2 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 3 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ b e w e r t u n g s _ b o t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ c h e f k o c h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ k o c h _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ r e i n i g u n g s k r a f t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ t a b l e t t _ t r a e g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b e n t o _ b o t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b u r n o u t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b u t c h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c h a i n s a w _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c h e f _ a u t o m a t o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c o n d i m e n t _ c r u s a d e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ d i s h _ w a s h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ d u m b w a i t e r _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ f o r k _ f i e n d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ f r e e z e r _ g h o s t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ k i t c h e n _ m a s c o t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m a i l _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m e a t _ g r i n d e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m i c r o w a v e _ m i m i c _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ n a p k i n _ n i m b l e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ n u t r i e n t _ e n f o r c e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ p e s t _ b o t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s a l a d _ t o s s e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s c h i l d _ t r o o p e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s l i c e r _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s p o o n _ s t r i k e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s t e a m _ s p e c t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ v e n d i n g _ v a n g u a r d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ z o m b i e _ c h e f _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ b e t r i e b s r a t _ m e m b e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ a u t o n o m e r _ a r m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ b e t r i e b s r a t _ f u s i o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ b i o m a s s e _ b l o b _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ d e b u g g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ p r o j e k t m a n a g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ r e v i s i o n s _ l o o p _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ g r o s s _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ k l e i n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ m i t t e l _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ a k t e n v e r n i c h t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ a u s g e s t o s s e n e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ f l i c k m a c h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ s c h r o t t g o l e m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ s c h r o t t s a m m l e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 3 1 - 1 5 - 1 9 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ a k t i o n a e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ b e t r i e b s p r u e f e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ f i t n e s s i n s t r u k t o r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ k p i _ m o n s t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ p e r s o n a l _ t r a i n e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ p r o t e i n _ s h a k e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ s p i n n i n g _ k l a s s e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ c a r d i o _ z o m b i e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ c r o s s f i t _ f a n a t i c _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ d u m b b e l l _ t o s s e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ l o c k e r r o o m _ b r u t e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ m i r r o r _ c l o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ r e c e p t i o n _ d r o n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ s a u n a _ g h o s t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ s u p p l e m e n t _ s e l l e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ t o w e l _ w h i p p e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ t r e a d m i l l _ v i c t i m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ w e i g h t _ l i f t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 8 _ g y m \ g y _ y o g a _ w e i r d o _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ d a t e n p a k e t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ i n t e g r i t a e t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ k o r r u m p i e r t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ s h a r e d \ d e r _ s e r v e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m i e s \ s h a r e d \ f l e i s c h w o l f _ k i _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ b l e e d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ b u r n i n g _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ c o n f u s e d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ c o r r u p t e d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ f r o z e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ m a r k e d _ s t a t u s . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ o v e r c l o c k e d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ s i l e n c e d _ s t a t u s . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ s l o w e d _ s t a t u s . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ t o x i c _ b i o h a z a r d . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ t o x i c _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t s \ w e a k e n e d _ s t a t u s . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ a k t e n k o f f e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ b i o h a z a r d _ s p i t t e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ b u r o _ t a c k e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ c o 2 _ f e u e r l o e s c h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ d a u e r _ p r a e s e n t a t i o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ g a s 9 _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ k a b e l _ p e i t s c h e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ k a f f e e k a n n e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ k e t t e n s a e g e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ l o c h e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ l o c h e r _ s h o t g u n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ m e e t i n g _ p r o t o k o l l _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ m e g a p h o n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ m i k r o w e l l e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ p a g e r _ b o m b e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ p a p i e r _ s h u r i k e n _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ p i n g _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ p o w e r p o i n t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ r e d a c t e d _ f i l e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ s c h l u e s s e l b a n d _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ s p r e a d s h e e t _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ s t a p l e r p i s t o l e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ s t a u b s a u g e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ t a s c h e n m e s s e r _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ t o a s t e r _ a r m _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ u s b _ g r a n a t e _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n s \ w i s c h m o p p _ d a t a . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ e n e m y _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ s t a t u s _ e f f e c t _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ u p g r a d e _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ r e s o u r c e s \ w e a p o n _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ . c l a u d e \ H A N D O V E R - 2 0 2 6 - 0 3 - 3 1 - 0 8 - 2 0 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ a r e n a _ m a i n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ c e o _ a r e n a . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ c l o u d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ f l e s h t e k . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ g y m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ k a n t i n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ p a p i e r l o s e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ s e r v e r _ b i o m e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ a r e n a s \ m a i n _ s e r v e r _ r o o m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ c a r m e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ d r _ f l e i s c h . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ i n g r i d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ j u r g e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ k o s t a . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ n u l l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ p l a y e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ r o x y . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ s a b i n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ c h a r a c t e r s \ u n i t _ 4 0 4 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ a b t e i l u n g s l e i t e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ c l i p b o a r d _ k a r e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o m p l i a n c e _ o f f i c e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o r p o _ a g e n t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ c o r p o _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ c u b i c l e _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ f i r e w a l l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ f l o a t i n g _ e x c e l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ h e a l b o t _ m k i i . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ h o p p e r _ z e c k e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ h r _ m a n a g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ p a t c h _ t u e s d a y . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ p e r f o r m a n c e _ r e v i e w e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ p r i n t e r _ j a m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 1 _ o f f i c e \ s p a m _ b o t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ b o s s _ v 2 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ b i t _ s i p h o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ b u s _ p i r a t e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ d a t a _ w r a i t h . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ g a r b a g e _ c o l l e c t o r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ i o _ w a r d e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ j a n i t o r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k a b e l a r m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k a b e l m a n n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ k e r n e l _ c r a s h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ l o g i c _ b o m b . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ p a c k e t _ s n i f f e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s e r v e r _ k o p f . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s p i d e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ s t a c k _ o v e r f l o w . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 2 _ s e r v e r _ r o o m \ s r _ u p d a t e _ r u n n e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ a c q u i s i t i o n _ a c e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o a r d r o o m _ b o u n c e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o a r d _ m e m b e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ b o d y g u a r d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ c o r p o r a t e _ e s p i o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ e x e c _ a s s i s t a n t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ g o l d e n _ h a n d s h a k e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ h r _ i n q u i s i t o r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ k e l l n e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l e g a l _ d r o i d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l o b b y i s t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ l u x u r y _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e c h . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e g a f o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ m e r g e r _ m e g a l i t h . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p o r t f o l i o . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p r o f i t _ p r o p h e t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ p r _ p r o t o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ q u a r t e r l y _ r e v i e w e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ s c h i l d _ t r a e g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ s h a r e h o l d e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ t a x _ e v a d e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ c e o _ z i g a r r e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 1 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 2 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ h r _ c o u n c i l _ 3 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 3 _ c e o \ h r _ t r i b u n a l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ d e r _ c h e f k o c h _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ b e w e r t u n g s _ b o t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ k o c h . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ p f u e t z e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ r e i n i g u n g s k r a f t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k a n t i n e _ t a b l e t t _ t r a e g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b e n t o _ b o t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b u r n o u t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ b u t c h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c h a i n s a w . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c h e f _ a u t o m a t o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ c o n d i m e n t _ c r u s a d e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ d i s h _ w a s h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ d u m b w a i t e r _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ f o r k _ f i e n d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ f r e e z e r _ g h o s t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ k i t c h e n _ m a s c o t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m a i l _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m e a t _ g r i n d e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ m i c r o w a v e _ m i m i c . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ n a p k i n _ n i m b l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ n u t r i e n t _ e n f o r c e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ p e s t _ b o t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s a l a d _ t o s s e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s c h i l d _ t r o o p e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s l i c e r _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s p o o n _ s t r i k e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ s t e a m _ s p e c t e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ v e n d i n g _ v a n g u a r d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 4 _ k a n t i n e \ k t _ z o m b i e _ c h e f . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ b e t r i e b s r a t _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ a u t o n o m e r _ a r m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ b e t r i e b s r a t _ f u s i o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ b i o m a s s e _ b l o b . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ d e b u g g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ p r o j e k t m a n a g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ r e v i s i o n s _ l o o p . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ g r o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ k l e i n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 5 _ f l e s h t e k \ f t _ u m s t r u k t u r i e r u n g _ m i t t e l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ a k t e n v e r n i c h t e r _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ a u s g e s t o s s e n e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ f l i c k m a c h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ s c h r o t t g o l e m _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 6 _ p a p i e r l o s e n \ p l _ s c h r o t t s a m m l e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ d e r _ f i t n e s s i n s t r u k t o r _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ d i e _ a g o _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ b e t r i e b s p r u e f e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ k p i _ m o n s t e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ p e r f _ z o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ p e r s o n a l _ t r a i n e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ p r o t e i n _ s h a k e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y m _ s p i n n i n g _ k l a s s e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ c a r d i o _ z o m b i e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ c r o s s f i t _ f a n a t i c . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ d u m b b e l l _ t o s s e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ l o c k e r r o o m _ b r u t e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ m i r r o r _ c l o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ r e c e p t i o n _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ s a u n a _ g h o s t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ s u p p l e m e n t _ s e l l e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ t o w e l _ w h i p p e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ t r e a d m i l l _ v i c t i m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ w e i g h t _ l i f t e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 8 _ g y m \ g y _ y o g a _ w e i r d o . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ d a t e n p a k e t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ i n t e g r i t a e t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ 0 9 _ c l o u d \ d s _ k o r r u m p i e r t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ s h a r e d \ a l l y _ d r o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ s h a r e d \ d e r _ s e r v e r _ b o s s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ e n e m i e s \ s h a r e d \ f l e i s c h w o l f _ k i . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ p a s s i v e s \ j u r g e n _ t r a p . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ p i c k u p s \ r e d a c t e d _ f i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ p i c k u p s \ x p _ g e m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ r o o m s \ a r e n a _ r o o m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ r o o m s \ c o m b a t _ r o o m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ r o o m s \ e v e n t _ r o o m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ b i o m e _ s e l e c t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ c h a r a c t e r _ s e l e c t _ n e w . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ d e a t h _ s c r e e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ h u d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ m a i n _ m e n u . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ p a u s e _ m e n u . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ t i t l e _ s c r e e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ u n l o c k _ s h o p . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ u p g r a d e _ s e l e c t i o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ u i \ v i c t o r y _ s c r e e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ d e a t h _ e x p l o s i o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ d e a t h _ s p l a t t e r _ m a c h i n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ d e a t h _ s p l a t t e r _ m e a t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ d e a t h _ s p l a t t e r _ m i x . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ g r o u n d _ s m o k e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ h i t _ o v e r l a y _ v f x . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ i m p a c t _ v f x . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ v f x \ w i s c h m o p p _ s w e e p . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ a c i d _ p o o l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ a k t e n k o f f e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b i o h a z a r d _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b i o h a z a r d _ p u d d l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b i o h a z a r d _ s p i t t e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b i o h a z a r d _ z o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b o s s _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b u r n i n g _ g r o u n d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b u r o _ t a c k e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ b u r o _ t a c k e r _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ c o 2 _ f e u e r l o e s c h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ c o m p l i a n c e _ m e g a p h o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ d a u e r _ p r a e s e n t a t i o n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ d e r _ l o c h e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ d e r _ w i s c h m o p p . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ e n e m y _ b i o h a z a r d _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ e n e m y _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ f r o z e n _ g r o u n d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ g a s 9 . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ g a s 9 _ c l o u d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ g a s 9 _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ i m p r o v i s i e r t e s _ t a s c h e n m e s s e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ k a b e l _ p e i t s c h e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ k a b e l _ p e i t s c h e _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ k a f f e e k a n n e _ f l a m m e n w e r f e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ k e t t e n s a e g e n _ r e g e n s c h i r m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ l o c h e r _ s h o t g u n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ l o c h e r _ s h o t g u n _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ m e e t i n g _ p r o t o k o l l . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ m i k r o w e l l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ m i k r o w e l l e _ z o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p a g e r _ b o m b e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p a g e r _ b o m b e _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p a g e r _ s l o w _ z o n e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p a p i e r _ s h u r i k e n . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p i n g . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p i n g _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p o w e r p o i n t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p o w e r p o i n t _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p r i n t e r _ j a m _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ r e d a c t e d _ f i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ r e d a c t e d _ f i l e _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s c h l u e s s e l b a n d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s c h l u e s s e l b a n d _ d e s _ r u i n s . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s h u r i k e n _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s p a m b o t _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s p r e a d s h e e t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s t a p l e r p i s t o l e _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s t a u b s a u g e r . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ s t a u b s a u g e r _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ t o a s t e r _ a r m . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ t o a s t _ s p r e a d s h e e t . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ u s b _ g r a n a t e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c e n e s \ w e a p o n s \ u s b _ g r a n a t e _ p r o j e c t i l e . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ a t t a c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ d a s h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ d e a d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ h u r t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ i d l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ s t a t e s \ r u n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ c h a r a c t e r _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ c h a r a c t e r _ s t a t s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c h a r a c t e r s \ p l a y e r _ s p r i t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ b l o b _ s h a d o w . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ h e a l t h _ c o m p o n e n t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ h i t b o x . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ h u r t b o x . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ s t a t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ s t a t e _ m a c h i n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o m p o n e n t s \ s t a t u s _ e f f e c t _ c o m p o n e n t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ a c h i e v e m e n t _ t r a c k e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ a r e n a _ b o o t s t r a p . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ c h a r a c t e r _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ e n e m y _ q u e r y _ c a c h e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ e v e n t _ b u s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ g a m e p a d _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ g a m e _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ l o c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ m e t a _ p r o g r e s s i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ m u s i c _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ r u n _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ s e t t i n g s _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ s f x _ c o n n e c t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ s f x _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ s t e a m _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ t e l e m e t r y . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ c o r e \ u i _ t h e m e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ a i _ b e h a v i o r s \ p a t r o l _ c h a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ a i _ b e h a v i o r s \ r a n g e d _ a t t a c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ a i _ b e h a v i o r s \ s u i c i d e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ b o s s _ a t t a c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ b o s s _ i d l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ a t t a c k _ m e l e e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ a t t a c k _ r a n g e d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ a t t a c k _ s t a t i o n a r y . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ c h a r g e _ a t t a c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ c h a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ d e a d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ i d l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ s u i c i d e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ s u p p o r t _ h e a l . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ e n e m y _ t a n k _ c h a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ s t a t e s \ p e r f o r m a n c e _ r e v i e w e r _ a t t a c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ a l l y _ d r o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ b e t r i e b s r a t _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ b e t r i e b s r a t _ m e m b e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ c e o _ m e c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ c o m p l i a n c e _ o f f i c e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d e r _ c h e f k o c h _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d e r _ f i t n e s s i n s t r u k t o r _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d e r _ s e r v e r _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d i e _ a g o _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d s _ d a t e n p a k e t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d s _ i n t e g r i t a e t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ d s _ k o r r u m p i e r t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ e n e m y _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ e n e m y _ s p r i t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ e n e m y _ s p r i t e _ s t a t i c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f l e i s c h w o l f _ k i . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ a u t o n o m e r _ a r m . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ b e t r i e b s r a t _ f u s i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ b i o m a s s e _ b l o b . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ d e b u g g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ p r o j e k t m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ r e v i s i o n s _ l o o p . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ f t _ u m s t r u k t u r i e r u n g . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ a k t i o n a e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ b e t r i e b s p r u e f e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ f i t n e s s i n s t r u k t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ k p i _ m o n s t e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ p e r f _ z o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ p e r s o n a l _ t r a i n e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ p r o t e i n _ s h a k e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y m _ s p i n n i n g _ k l a s s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ c a r d i o _ z o m b i e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ c r o s s f i t _ f a n a t i c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ d u m b b e l l _ t o s s e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ l o c k e r r o o m _ b r u t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ m i r r o r _ c l o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ r e c e p t i o n _ d r o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ s a u n a _ g h o s t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ s u p p l e m e n t _ s e l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ t o w e l _ w h i p p e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ t r e a d m i l l _ v i c t i m . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ w e i g h t _ l i f t e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ g y _ y o g a _ w e i r d o . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ h r _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ h r _ t r i b u n a l _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ b e w e r t u n g s _ b o t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ c h e f k o c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ k o c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ p f u e t z e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ r e i n i g u n g s k r a f t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ s u p p e n t e r r i n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ k a n t i n e _ t a b l e t t _ t r a e g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p e r f o r m a n c e _ r e v i e w e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p l _ a k t e n v e r n i c h t e r _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p l _ a u s g e s t o s s e n e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p l _ f l i c k m a c h e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p l _ s c h r o t t g o l e m _ b o s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ p l _ s c h r o t t s a m m l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ e n e m i e s \ t r i b u n a l _ m e m b e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ n p c s \ h a n n a _ n p c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ n p c s \ k i o s k _ n p c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ n p c s \ n p c _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ n p c s \ p a p i e r l o s e _ n p c . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ j u r g e n _ t r a p . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ 4 0 4 _ e r r o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ b e a m t e n _ m e n t a l i t a e t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ c l a s s i f i e d _ i n t e l . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ d a t e n e x f i l t r a t i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ d e l e g a t i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ d i y _ i m p l a n t a t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ e f f e c t _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ g e b a e u d e m a n a g e m e n t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ o r g a n i s c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ p r a k t i k a n t e n _ g l u e c k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p a s s i v e s \ p a s s i v e _ r e g u l a t o r i s c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p i c k u p s \ h e a l t h _ p i c k u p . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p i c k u p s \ m a g n e t _ a r e a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p i c k u p s \ r e d a c t e d _ f i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p i c k u p s \ x p _ g e m . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ p i c k u p s \ x p _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ a r e n a _ r o o m _ d e c o r a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ c e o _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ c e o _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ c l o u d _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ c l o u d _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ d e s t r u c t i b l e _ d e c o r a t i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ d u n g e o n _ g e n e r a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ e v e n t _ r o o m _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ f l e s h t e k _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ f l e s h t e k _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ g y m _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ g y m _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ i n f i n i t e _ a r e n a _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ i n f i n i t e _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ k a n t i n e _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ k a n t i n e _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ p a p i e r l o s e n _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ p a p i e r l o s e n _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ r o o m _ d e c o r a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ r o o m _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ r o o m _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ r u n _ m a p _ d a t a . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ s e r v e r _ b i o m e _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ s e r v e r _ b i o m e _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ s e r v e r _ r o o m _ f l o o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ s e r v e r _ r o o m _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ r o o m s \ w a v e _ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ s y s t e m s \ d a m a g e _ c a l c u l a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ s y s t e m s \ s c r e e n _ s h a k e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ t o o l s \ h e a d l e s s _ t e s t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ t o o l s \ R E A D M E _ T E S T _ A G E N T . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ b i o m e _ s e l e c t _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ b o s s _ i n d i c a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ b u f f _ p a n e l . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ c h a r a c t e r _ s e l e c t _ n e w _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ c r e d i t s _ s c r e e n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ d a m a g e _ n u m b e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ d e a t h _ s c r e e n _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ e n e m y _ d a n g e r _ i n d i c a t o r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ f i r s t _ r u n _ o v e r l a y . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ h u d _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ h u d _ p i l l _ b a r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ m a i n _ m e n u _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ o p t i o n s _ m e n u _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ p a u s e _ m e n u _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ r u n _ m a p _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ t i t l e _ s c r e e n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ u n l o c k _ s h o p _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ u p g r a d e _ s e l e c t i o n _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u i \ v i c t o r y _ s c r e e n _ c o n t r o l l e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ b i o h a z a r d _ s p i t t e r _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ d i s c o u n t _ p a n z e r u n g _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ g l a s s _ c a n n o n _ c h i p _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ g l i t c h _ 4 0 4 _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ k o f f e i n _ i m p l a n t a t _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ m u l t i s h o t _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ o n _ k i l l _ h e a l _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ p i e r c e _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ p r o j e c t i l e _ s i z e _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ r a g e _ c o m p i l e r _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ s p a m _ f i l t e r _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ s p l i t _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ s t a c k _ o v e r f l o w _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ a k t e _ x 7 . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ c y b e r _ o r g a n i k . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ g o l d e n _ p a r a c h u t e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ h o s t i l e _ t a k e o v e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ k a f f e e f a s s _ e x z e s s . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ n d a _ b r e a c h . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ n e u r a l _ i n t e r f a c e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ p r e c i s i o n _ e n g i n e e r i n g . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ r o o t k i t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ s c h w a r z m a r k t _ g a r a n t i e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ s y s t e m _ m a l f u n c t i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ u n p a i d _ o v e r t i m e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ u n i q u e _ v i r a l _ c o d e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ e f f e c t s \ y o l o _ p r o t o c o l _ e f f e c t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ u p g r a d e _ e f f e c t _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ u p g r a d e s \ u p g r a d e _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ d e a t h _ e x p l o s i o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ d e a t h _ s p l a t t e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ g r o u n d _ s m o k e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ h i t _ o v e r l a y _ v f x . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ i m p a c t _ v f x . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ v f x \ w i s c h m o p p _ s w e e p . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ a c i d _ p o o l . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ a k t e n k o f f e r _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ a o e _ z o n e _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ b i o h a z a r d _ p u d d l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ b i o h a z a r d _ z o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ b u r n i n g _ g r o u n d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ b u r o _ t a c k e r _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ c o 2 _ f e u e r l o e s c h e r _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ f r o z e n _ g r o u n d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ g a s 9 _ c l o u d . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ g a s 9 _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ g a s 9 _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ k a b e l _ p e i t s c h e _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ k a b e l _ p e i t s c h e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ k a f f e e k a n n e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ k e t t e n s a e g e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ l o c h e r _ s h o t g u n _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ l o c h e r _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ m e e t i n g _ p r o t o k o l l _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ m e g a p h o n _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ m i k r o w e l l e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ m i k r o w e l l e _ z o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p a g e r _ b o m b e _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p a g e r _ b o m b e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p a g e r _ s l o w _ z o n e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p a p i e r _ s h u r i k e n _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p i n g _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p i n g _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p o w e r p o i n t _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p r e s e n t a t i o n _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ r e d a c t e d _ f i l e _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ r e d a c t e d _ f i l e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ s c h l u e s s e l b a n d _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ s h u r i k e n _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ s p r e a d s h e e t _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ s t a p l e r p i s t o l e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ t a s c h e n m e s s e r _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ u s b _ g r a n a t e _ p r o j e c t i l e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ u s b _ g r a n a t e _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ w e a p o n _ b a s e . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ w e a p o n _ m a n a g e r . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ w e a p o n s \ w i s c h m o p p _ w e a p o n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ a r e n a _ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s c r i p t s \ m a i n . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s t e a m \ R E A D M E . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s t e a m \ S E T U P . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ s t e a m \ s t o r e - c o p y . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ d e f a u l t _ b u s _ l a y o u t . t r e s 
 
 . \ m e a t - m a c h i n e - c y c l e \ E F F E C T _ S C R I P T _ S Y S T E M _ T E S T . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ e x p o r t _ p r e s e t s . c f g 
 
 . \ m e a t - m a c h i n e - c y c l e \ f i x e s _ 1 _ 2 0 2 6 - 0 3 - 0 7 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 3 - 3 0 _ 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 3 - 3 1 _ 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 3 - 3 1 _ 2 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 3 - 3 1 _ 3 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 3 - 3 1 _ 4 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ i m p r o v e m e n t s _ 2 0 2 6 - 0 4 - 0 1 _ 1 . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ M M C _ F u l l _ O v e r v i e w . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ M M C _ N o t e b o o k L M _ B r i e f i n g . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ n o d e _ 2 d . t s c n 
 
 . \ m e a t - m a c h i n e - c y c l e \ p r o j e c t . g o d o t 
 
 . \ m e a t - m a c h i n e - c y c l e \ P R O J E C T _ S T R U C T U R E . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ P r o m p t s . m d 
 
 . \ m e a t - m a c h i n e - c y c l e \ t e s t _ b a c k g r o u n d _ e n h a n c e m e n t . g d 
 
 . \ m e a t - m a c h i n e - c y c l e \ T O D O S . m d 
 
 

### MMC Bug Sweep + Nightly Review 2026-04-13 — Implementation Plan

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/superpowers/plans/2026-04-14-bug-sweep-nightly-review.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Fix all Tier-1 progression bugs, Tier-2 crash/leak bugs, and implement all 4 nightly-review correctness recommendations + 2 quick wins.

**Architecture:** Targeted surgical fixes — each task touches 1–2 files max. No refactors beyond what is specified. All changes verified with `godot --headless --check-only` after each task.

**Tech Stack:** Godot 4.x, GDScript. No external libs. Syntax check: `godot --headless --check-only path/to/file.gd`

---

#### Prioritization Summary

```
TIER 1 — Progression/Critical (Tasks 1–6)
TIER 2 — BUG-HIGH Crash/Leak (Tasks 7–13)
TIER 3 — Nightly Review Correctness (Tasks 14–16)
TIER 4 — Nightly Review Performance (Tasks 17–20)
TIER 5 — Quick Wins (Tasks 21–26)
```

---

#### TIER 1 — Critical / Progression-Breaking

---

##### Task 1: [BUG-CRIT] ds_integritaet — Shield math consistency

**PM Task ID:** `c1e2c805-2937-48bf-802f-a6082756ee63`

**Files:**
- Modify: `meat-machine-cycle/scripts/upgrades/effects/ds_integritaet.gd`

**Problem:** Line ~35 uses multiplicative model for damage reduction but `remove` uses `min()`, causing inconsistency when shield is removed mid-run.

- [ ] **Step 1: Read the file**

```bash
### Read scripts/upgrades/effects/ds_integritaet.gd fully
```

- [ ] **Step 2: Locate the damage reduction and removal logic**

Find the `apply()` and `remove()` functions. Identify the math model used (multiplicative vs additive) in `apply()`, then check `remove()` uses the inverse of the same model.

- [ ] **Step 3: Fix the removal math to mirror apply**

If `apply()` does: `stats.damage_reduction = 1.0 - (1.0 - stats.damage_reduction) * (1.0 - shield_value)`
Then `remove()` must do: `stats.damage_reduction = 1.0 - (1.0 - stats.damage_reduction) / (1.0 - shield_value)`

If `apply()` uses additive: `stats.damage_reduction += shield_value`
Then `remove()` must do: `stats.damage_reduction -= shield_value`

Pick the model that matches `apply()` — never mix models.

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/upgrades/effects/ds_integritaet.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/upgrades/effects/ds_integritaet.gd
git commit -m "fix: ds_integritaet shield removal uses same math model as apply"
```

---

##### Task 2: [Bugfix] main.gd bootstrap ignores selected character and magnet

**PM Task ID:** `5e8d0711-6b4a-4a0f-8c9b-a7b46b325c8f`

**Files:**
- Modify: `meat-machine-cycle/scripts/main.gd`

**Problem:** `scripts/main.gd` does not call `ArenaBootstrap.apply_character_data()` or `ArenaBootstrap.apply_magnet_data()`, so the selected character's stats and starting magnet are silently ignored on run start.

- [ ] **Step 1: Read main.gd — focus on _ready() and the bootstrap sequence**

```bash
### Read scripts/main.gd
```

- [ ] **Step 2: Read ArenaBootstrap to find the correct call signatures**

```bash
### Glob for ArenaBootstrap — likely scripts/core/arena_bootstrap.gd
### Read it to find apply_character_data() and apply_magnet_data() signatures
```

- [ ] **Step 3: Add the missing calls after the existing bootstrap sequence**

In `_ready()` or the appropriate initialization function, after any existing `ArenaBootstrap` calls, add:

```gdscript
ArenaBootstrap.apply_character_data()
ArenaBootstrap.apply_magnet_data()
```

Exact placement depends on what you find in Step 1. They must run after `GameManager` and `RunManager` are initialized but before the first arena scene is loaded.

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/main.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/main.gd
git commit -m "fix: main.gd bootstrap applies character and magnet data on run start"
```

---

##### Task 3: [Bugfix] kiosk_npc buff items never touch player stats

**PM Task ID:** `c9957878-4245-41bc-88c7-1e168819df43`

**Files:**
- Modify: `meat-machine-cycle/scripts/npcs/kiosk_npc.gd`

**Problem:** `_apply_buff()` calls `player.get_node_or_null("CharacterStats")` but the stats node may live at a different path. The stats are never applied.

- [ ] **Step 1: Read kiosk_npc.gd — focus on _apply_buff() or equivalent**

```bash
### Read meat-machine-cycle/scripts/npcs/kiosk_npc.gd
```

- [ ] **Step 2: Find the actual stats node path on the player**

```bash
### Grep for "CharacterStats" across all scripts to find the canonical get path
grep -r "CharacterStats" meat-machine-cycle/scripts/ --include="*.gd" -l
```

- [ ] **Step 3: Fix the node path or use the canonical accessor**

Option A — fix the path if it's just wrong:
```gdscript
var stats = player.get_node_or_null("Stats")  # or whatever the real path is
```

Option B — use a method if player exposes stats directly:
```gdscript
var stats = player.get_stats()  # if such a method exists
```

Always guard: `if stats == null: return`

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/npcs/kiosk_npc.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/npcs/kiosk_npc.gd
git commit -m "fix: kiosk_npc buff items now correctly apply to player stats node"
```

---

##### Task 4: [Bugfix] wave_arena_main — RunManager not initialized on direct start

**PM Task ID:** `879bae8d-2706-43a2-9934-121221b394ac`

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`

**Problem:** When a wave arena starts without a prior main-menu flow (e.g. direct scene load), `RunManager.start_run()` is never called, so all run-state-dependent logic starts in undefined state.

- [ ] **Step 1: Read wave_arena_main.gd**

```bash
### Read meat-machine-cycle/scripts/rooms/wave_arena_main.gd
```

- [ ] **Step 2: Find where other arena mains call RunManager.start_run()**

```bash
grep -r "start_run" meat-machine-cycle/scripts/ --include="*.gd"
```

- [ ] **Step 3: Add the guarded call in _ready()**

Add to `_ready()`, before any wave logic, guarded against double-init:

```gdscript
if not RunManager.is_run_active():
    RunManager.start_run()
```

Check if `RunManager` exposes `is_run_active()` or equivalent. If not, guard on a state variable. Read RunManager first.

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/rooms/wave_arena_main.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/wave_arena_main.gd
git commit -m "fix: wave_arena_main initializes RunManager when started without prior flow"
```

---

##### Task 5: [Bugfix] arena transitions drop XP from wave arenas

**PM Task ID:** `276eacba-5353-47e4-90d7-dd3dcfd19feb`

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`

**Problem:** `wave_arena_main.gd` does not persist `RunManager.xp_level` / `xp_current` before transition, so XP earned in the wave arena is lost on scene change.

- [ ] **Step 1: Read wave_arena_main.gd — find the transition/completion logic**

Look for `scene_transition`, `change_scene`, or `emit_signal("arena_complete")` calls.

- [ ] **Step 2: Read RunManager to find the XP persistence API**

```bash
grep -n "xp" meat-machine-cycle/scripts/core/run_manager.gd | head -30
```

- [ ] **Step 3: Before the scene transition, persist XP**

In the arena completion handler, before transitioning:

```gdscript
RunManager.persist_xp()  # if such a method exists
### OR directly:
RunManager.xp_level = _current_xp_level
RunManager.xp_current = _current_xp
```

Use the pattern consistent with how other arenas handle this (check `ceo_arena_main.gd` as reference).

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/rooms/wave_arena_main.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/wave_arena_main.gd
git commit -m "fix: wave_arena_main persists XP before arena transition"
```

---

##### Task 6: [Bugfix] restore_upgrades — pity streak not restored

**PM Task ID:** `41e0611e-9875-4c64-b229-23dca670708e` / Nightly Review §5

**Files:**
- Modify: `meat-machine-cycle/scripts/upgrades/upgrade_manager.gd`

**Problem:** `restore_upgrades()` restores `_total_upgrade_count` and `_preferred_upgrade_count` but not `_common_streak`, so arena transitions reset the pity weighting curve.

- [ ] **Step 1: Read upgrade_manager.gd lines 683–710**

```bash
### Read meat-machine-cycle/scripts/upgrades/upgrade_manager.gd offset=680 limit=40
```

- [ ] **Step 2: Apply the nightly review fix**

Replace the `restore_upgrades()` body to rebuild `_common_streak` from the restored sequence:

```gdscript
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
    _common_streak = 0
    for uid in upgrade_ids:
        var restored_ud: UpgradeData = null
        # ... existing per-uid logic unchanged ...
        if restored_ud and restored_ud.rarity == UpgradeData.Rarity.COMMON:
            _common_streak += 1
        else:
            _common_streak = 0
    _check_synergies()
    _check_dual_tag_synergies()
    _check_unique_unlock()
```

Keep all existing per-uid logic inside the loop. Only add the `_common_streak` reset before the loop and the increment/reset inside it.

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/upgrades/upgrade_manager.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/upgrades/upgrade_manager.gd
git commit -m "fix: restore_upgrades rebuilds _common_streak to preserve pity weighting after arena transition"
```

---

#### TIER 2 — BUG-HIGH: Crash / Leak Fixes

---

##### Task 7: [BUG-HIGH] hud_controller — enemy_data null crash

**PM Task ID:** `e0930de1-04fc-4728-9ede-0ef699cb5da6`

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/hud_controller.gd`

**Problem:** Line ~388–390 accesses `enemy.enemy_data` directly. If an enemy lacks this property the game crashes.

- [ ] **Step 1: Read hud_controller.gd lines 383–400**

- [ ] **Step 2: Add null guard**

```gdscript
### Before:
var data = enemy.enemy_data
### After:
if not enemy.get("enemy_data"):
    return
var data = enemy.enemy_data
```

Or use `get()` with a fallback:
```gdscript
var data = enemy.get("enemy_data")
if data == null:
    return
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/ui/hud_controller.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/ui/hud_controller.gd
git commit -m "fix: hud_controller guards enemy_data access against null"
```

---

##### Task 8: [BUG-HIGH] projectile.gd — Pierce hit list freed instance crash

**PM Task ID:** `e20c2bf9-184a-44cd-a8be-85f4e330582b`

**Files:**
- Modify: `meat-machine-cycle/scripts/weapons/projectile.gd` (or equivalent projectile script)

**Problem:** Lines ~117–143 iterate `_hit_entities` (hurtbox refs) without `is_instance_valid()` check. Freed hurtboxes cause crashes.

- [ ] **Step 1: Read projectile.gd lines 110–150**

```bash
### Glob for projectile.gd — likely scripts/weapons/projectile.gd
```

- [ ] **Step 2: Add is_instance_valid() guard in the hit loop**

Find the loop iterating `_hit_entities` or similar. Wrap body:

```gdscript
for entity in _hit_entities:
    if not is_instance_valid(entity):
        continue
    # ... existing logic ...
```

Also purge freed refs from the list periodically:
```gdscript
_hit_entities = _hit_entities.filter(func(e): return is_instance_valid(e))
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/weapons/projectile.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/weapons/projectile.gd
git commit -m "fix: projectile pierce hit list filters freed hurtbox refs with is_instance_valid"
```

---

##### Task 9: [BUG-HIGH] status_effect_component — tween memory leak on reapply

**PM Task ID:** `b98d42eb-c59c-48a5-be4d-a24a294c6f2d`

**Files:**
- Modify: `meat-machine-cycle/scripts/components/status_effect_component.gd`

**Problem:** Lines 257–273: glitch/confused state creates new Tweens on reapply without killing the old one. Tweens stack and leak.

- [ ] **Step 1: Read status_effect_component.gd lines 250–280**

- [ ] **Step 2: Store tween reference and kill before creating new**

Find the tween creation for glitch/confused state. Replace:

```gdscript
### Before — somewhere creates Tween without storing
var tween = create_tween()
tween.tween_property(...)

### After — store in member variable, kill first
if _glitch_tween and _glitch_tween.is_valid():
    _glitch_tween.kill()
_glitch_tween = create_tween()
_glitch_tween.tween_property(...)
```

Add `var _glitch_tween: Tween` at the top of the class.

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/components/status_effect_component.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/components/status_effect_component.gd
git commit -m "fix: status_effect_component kills existing glitch tween before creating new one"
```

---

##### Task 10: [LEAK-HIGH] ceo_mech — laser beams orphaned on death

**PM Task ID:** `b7732bbe-bd4f-45e9-853a-07b0b05cb143`

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/03_ceo/ceo_mech.gd` (or `scenes/enemies/03_ceo/ceo_mech.gd`)

**Problem:** Lines ~207–233: `Line2D` laser beams created during telegraph phase are not freed when the boss dies mid-telegraph.

- [ ] **Step 1: Read ceo_mech.gd lines 200–250**

- [ ] **Step 2: Track beams in a member array, free on death**

```gdscript
var _active_beams: Array[Line2D] = []

### When creating a beam:
var beam := Line2D.new()
add_child(beam)
_active_beams.append(beam)

### In _exit_tree() or death handler:
func _exit_tree() -> void:
    for beam in _active_beams:
        if is_instance_valid(beam):
            beam.queue_free()
    _active_beams.clear()
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/enemies/03_ceo/ceo_mech.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/03_ceo/ceo_mech.gd
git commit -m "fix: ceo_mech frees orphaned laser beams on death via _active_beams tracker"
```

---

##### Task 11: [BUG-HIGH] run_manager — null check for selected_character + signal leak

**PM Task IDs:** `b55e5144-2cd8-45ed-b92b-90a357208b1e`, `8a6d3aca-00f7-4f98-9e70-1aa2b6a9a4ad`

**Files:**
- Modify: `meat-machine-cycle/scripts/core/run_manager.gd`

**Problem A:** Line ~138: `GameManager.selected_character` used without null check — crashes when no character selected.
**Problem B:** Lines ~86–99: EventBus signals connected in `_ready()` without disconnect in `_exit_tree()`.

- [ ] **Step 1: Read run_manager.gd lines 80–145**

- [ ] **Step 2: Add null guard for selected_character**

```gdscript
### Before:
var char_data = GameManager.selected_character.data
### After:
if GameManager.selected_character == null:
    push_error("RunManager: no character selected")
    return
var char_data = GameManager.selected_character.data
```

- [ ] **Step 3: Add _exit_tree() signal disconnects**

```gdscript
func _exit_tree() -> void:
    # Mirror every connect() from _ready():
    if EventBus.player_died.is_connected(_on_player_died):
        EventBus.player_died.disconnect(_on_player_died)
    # ... repeat for each connected signal ...
```

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/core/run_manager.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/core/run_manager.gd
git commit -m "fix: run_manager guards selected_character null + disconnects EventBus signals on exit"
```

---

##### Task 12: [BUG-HIGH] hr_tribunal_boss — unvalidated TribunalMember cast

**PM Task ID:** `d0fee20e-97a3-4f9b-8591-df804a732b30`

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/01_office/hr_tribunal_boss.gd` (check actual path)

**Problem:** Line ~94: cast to `TribunalMember` is not validated before accessing `_in_dead_state`. If the node is not a `TribunalMember`, this crashes.

- [ ] **Step 1: Read hr_tribunal_boss.gd around line 90–100**

```bash
### Glob for hr_tribunal_boss.gd
```

- [ ] **Step 2: Add is-check before cast**

```gdscript
### Before:
var member := node as TribunalMember
member._in_dead_state  # crashes if member is null

### After:
if not node is TribunalMember:
    continue
var member := node as TribunalMember
if not is_instance_valid(member):
    continue
### now safe to access member._in_dead_state
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/enemies/01_office/hr_tribunal_boss.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/01_office/hr_tribunal_boss.gd
git commit -m "fix: hr_tribunal_boss validates TribunalMember type before cast"
```

---

##### Task 13: [BUG] BiohazardSpitter + UniqueSystemMalfunction double-fire

**PM Task IDs:** `dd0c186e-9d8f-4d64-9431-2c082219aab7`, `75b513c2-a488-4ef6-af4a-27f0c9edb2a7`

**Files:**
- Modify: `meat-machine-cycle/scripts/upgrades/effects/biohazard_spitter_effect.gd`
- Modify: `meat-machine-cycle/scripts/upgrades/effects/unique_system_malfunction.gd` (check names)

**Problem:** Both effects connect to `EventBus.enemy_killed` AND receive forwarded calls from `UpgradeManager`, causing double-fire on every kill.

- [ ] **Step 1: Find both effect files**

```bash
find meat-machine-cycle/scripts -name "*biohazard*" -o -name "*spitter*" -o -name "*malfunction*" | head -10
```

- [ ] **Step 2: Read both files — find the double connection**

One of the connections is redundant. Identify which signal path is canonical (direct EventBus vs UpgradeManager forwarding). Remove the duplicate.

- [ ] **Step 3: Remove the redundant connect**

Keep only one of:
```gdscript
### Option A — keep direct EventBus connection, remove UpgradeManager forwarding
EventBus.enemy_killed.connect(_on_enemy_killed)

### Option B — keep UpgradeManager forwarding, remove direct EventBus connection
### (remove the EventBus.enemy_killed.connect line)
```

Be consistent with how other upgrade effects handle this — grep for the pattern.

- [ ] **Step 4: Syntax check both files**

```bash
godot --headless --check-only <path_to_biohazard_spitter>.gd
godot --headless --check-only <path_to_malfunction>.gd
```

- [ ] **Step 5: Commit**

```bash
git add <both files>
git commit -m "fix: BiohazardSpitter and UniqueSystemMalfunction remove duplicate enemy_killed connection"
```

---

#### TIER 3 — Nightly Review Correctness

---

##### Task 14: ScreenShakeSystem — stop clobbering Engine.time_scale

**Nightly Review §1 | PM Task ID:** `09c55e99-712c-42f0-be39-3bc90ec1bcc5`

**Files:**
- Modify: `meat-machine-cycle/scripts/systems/screen_shake.gd`

**Problem:** `hit_freeze()` can overwrite `Engine.time_scale` that another system set during the freeze window. On restore it writes back the stale `_previous_time_scale`.

- [ ] **Step 1: Read screen_shake.gd lines 40–100**

- [ ] **Step 2: Apply nightly review fix exactly**

Add `_applied_time_scale` member variable. Modify `hit_freeze()` and the restore path in `_process()`:

```gdscript
var _applied_time_scale: float = 1.0

func hit_freeze(duration_ms: int = 80) -> void:
    _freeze_end_ms = maxi(_freeze_end_ms, Time.get_ticks_msec() + duration_ms)
    if not _owned_time_scale:
        _previous_time_scale = Engine.time_scale
    _owned_time_scale = true
    _applied_time_scale = minf(_previous_time_scale, 0.05)
    Engine.time_scale = _applied_time_scale

### In _process(), replace the restore block:
if _owned_time_scale and now >= _freeze_end_ms and now >= _death_slow_end_ms:
    if is_equal_approx(Engine.time_scale, _applied_time_scale):
        Engine.time_scale = _previous_time_scale
    _owned_time_scale = false
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/systems/screen_shake.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/systems/screen_shake.gd
git commit -m "fix: ScreenShakeSystem only restores time_scale if it still owns the current value"
```

---

##### Task 15: EnemyQueryCache — invalidate on enemy_killed signal

**Nightly Review §4 | PM Task IDs:** `f5c01b8a-0ffb-4275-ad13-11312fed87df`, `abbefbe8-53e4-4179-99d8-65a5b4fec2ea`

**Files:**
- Modify: `meat-machine-cycle/scripts/core/enemy_query_cache.gd`

**Problem:** Cache only invalidates on explicit `spawn/cleanup` paths. Same-frame `queue_free()` leaves stale data visible until next frame.

- [ ] **Step 1: Read enemy_query_cache.gd**

- [ ] **Step 2: Apply nightly review fix**

Add EventBus connection in `_ready()`:

```gdscript
func _ready() -> void:
    if EventBus and not EventBus.enemy_killed.is_connected(_on_enemy_killed):
        EventBus.enemy_killed.connect(_on_enemy_killed)

func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
    invalidate()
```

Confirm the `enemy_killed` signal signature in `EventBus` matches `(Node, Vector2)` — adjust parameters if different.

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/core/enemy_query_cache.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/core/enemy_query_cache.gd
git commit -m "fix: EnemyQueryCache auto-invalidates on enemy_killed signal"
```

---

##### Task 16: Board-Member Construct Boss — divide clone HP fix

**PM Task ID:** `ae9d0d38-aaad-4b70-b17d-c30ba95cb0ff`

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/03_ceo/board_member_construct_boss.gd`

**Problem:** `_divide()` sets clone HP from the current max HP of the boss instead of dividing it. Clones end up with full HP.

- [ ] **Step 1: Read board_member_construct_boss.gd — find _divide()**

- [ ] **Step 2: Fix HP calculation**

```gdscript
### Before (buggy — clones inherit full HP):
clone.max_health = max_health
clone.health = max_health

### After — divide HP among clones:
var clone_count: int = _get_clone_count()  # however many clones are spawned
clone.max_health = max_health / clone_count
clone.health = health / clone_count  # proportional to current, not max
```

Read the function to get exact variable names before editing.

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/enemies/03_ceo/board_member_construct_boss.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/03_ceo/board_member_construct_boss.gd
git commit -m "fix: board_member_construct divide() splits HP across clones instead of copying boss HP"
```

---

#### TIER 4 — Nightly Review Performance

---

##### Task 17: WeaponBase — remove per-weapon per-frame enemy snapshot

**Nightly Review §2 | PM Task ID:** `60fcf083-807a-4594-8ec0-5bd49b8a79a9`

**Files:**
- Modify: `meat-machine-cycle/scripts/weapons/weapon_base.gd`
- Modify: `meat-machine-cycle/scripts/core/enemy_query_cache.gd`

**Problem:** Each weapon clears and rebuilds `_enemies_snapshot_cache` every physics frame. With 6 weapons and 90 enemies, this runs 6× per frame.

- [ ] **Step 1: Read weapon_base.gd lines 30–45**

- [ ] **Step 2: Check if EnemyQueryCache exposes get_enemy_nodes_2d()**

```bash
grep -n "get_enemy_nodes_2d\|Node2D" meat-machine-cycle/scripts/core/enemy_query_cache.gd
```

- [ ] **Step 3A: If get_enemy_nodes_2d() doesn't exist — add it to EnemyQueryCache**

```gdscript
var _cache_2d: Array[Node2D] = []
var _cache_2d_frame: int = -1

func get_enemy_nodes_2d() -> Array[Node2D]:
    var frame := Engine.get_physics_frames()
    if frame != _cache_2d_frame:
        _cache_2d_frame = frame
        _cache_2d.clear()
        for e in get_enemies():
            if is_instance_valid(e) and e is Node2D:
                _cache_2d.append(e as Node2D)
    return _cache_2d
```

- [ ] **Step 3B: Replace the per-weapon snapshot in weapon_base.gd**

```gdscript
### Remove the _physics_process enemy rebuild block entirely.
### Replace calls to _enemies_snapshot_cache with:
func _snapshot_enemies() -> Array[Node2D]:
    return EnemyQueryCache.get_enemy_nodes_2d()
```

Update all usages of `_enemies_snapshot_cache` in weapon_base to call `_snapshot_enemies()` instead.

- [ ] **Step 4: Syntax check both files**

```bash
godot --headless --check-only meat-machine-cycle/scripts/weapons/weapon_base.gd
godot --headless --check-only meat-machine-cycle/scripts/core/enemy_query_cache.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/weapons/weapon_base.gd meat-machine-cycle/scripts/core/enemy_query_cache.gd
git commit -m "perf: weapon_base reads shared Node2D enemy snapshot from EnemyQueryCache instead of per-weapon rebuild"
```

---

##### Task 18: DecorationQueryCache — shared per-frame decoration scan

**Nightly Review §3**

**Files:**
- Modify: `meat-machine-cycle/scripts/core/decoration_query_cache.gd` (create if missing)
- Modify: `meat-machine-cycle/scripts/weapons/weapon_base.gd`

**Problem:** Each weapon owns its own decoration frame-cache. 6 weapons = 6 group scans per frame when no enemies are present.

- [ ] **Step 1: Check if decoration_query_cache.gd exists**

```bash
find meat-machine-cycle/scripts -name "*decoration*cache*"
```

- [ ] **Step 2: Create or update decoration_query_cache.gd as an autoload**

```gdscript
extends Node

var _cache: Array[Node2D] = []
var _last_frame: int = -1

func get_decorations() -> Array[Node2D]:
    var frame := Engine.get_physics_frames()
    if frame != _last_frame:
        _last_frame = frame
        _cache.clear()
        for d in get_tree().get_nodes_in_group("decoration"):
            if is_instance_valid(d) and d is Node2D:
                _cache.append(d as Node2D)
    return _cache

func invalidate() -> void:
    _last_frame = -1
```

Register as autoload `DecorationQueryCache` in `project.godot` if not already present.

- [ ] **Step 3: Update weapon_base.gd decoration scan (lines ~124–130)**

```gdscript
### Remove the per-weapon frame-cache block entirely.
### Replace with:
var decorations := DecorationQueryCache.get_decorations()
for d: Node2D in decorations:
    # ... existing targeting logic ...
```

- [ ] **Step 4: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/core/decoration_query_cache.gd
godot --headless --check-only meat-machine-cycle/scripts/weapons/weapon_base.gd
```

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/core/decoration_query_cache.gd meat-machine-cycle/scripts/weapons/weapon_base.gd
git commit -m "perf: weapons share DecorationQueryCache instead of per-weapon per-frame group scan"
```

---

##### Task 19: AllyDrone — add retarget interval

**PM Task ID:** `5aad397e-fef1-477d-ab6f-e159c89a8db1`

**Files:**
- Modify: `meat-machine-cycle/scripts/characters/ally_drone.gd` (check actual path)

**Problem:** `_update_target()` scans all enemies every `_process` frame. With multiple drones this scales badly.

- [ ] **Step 1: Find ally_drone.gd**

```bash
find meat-machine-cycle/scripts -name "*drone*" -o -name "*ally_drone*"
```

- [ ] **Step 2: Add retarget timer**

```gdscript
const RETARGET_INTERVAL: float = 0.3
var _retarget_timer: float = 0.0

func _process(delta: float) -> void:
    _retarget_timer -= delta
    if _retarget_timer <= 0.0:
        _retarget_timer = RETARGET_INTERVAL
        _update_target()
    # ... rest of _process ...
```

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only <path_to_ally_drone.gd>
```

- [ ] **Step 4: Commit**

```bash
git add <path>
git commit -m "perf: AllyDrone retargets every 0.3s instead of every frame"
```

---

##### Task 20: EnemySpriteStatic — move sprite flip to physics_process

**PM Task ID:** `e4088466-3bd7-4c55-8e01-00f409c509ca`

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/enemy_sprite_static.gd` (check path)

**Problem:** 100+ enemies each running `_process()` for a velocity check (sprite flip). Moving to `_physics_process` where velocity is already computed saves redundant calls.

- [ ] **Step 1: Read enemy_sprite_static.gd**

```bash
find meat-machine-cycle/scripts -name "*sprite_static*"
```

- [ ] **Step 2: Move the flip logic**

```gdscript
### Remove _process() entirely.
### Add to _physics_process() or call from EnemyBase._physics_process():
func _update_sprite_flip(velocity: Vector2) -> void:
    if velocity.x != 0.0:
        sprite.flip_h = velocity.x < 0.0
```

If `enemy_sprite_static.gd` doesn't have direct access to velocity, read how `EnemyBase` communicates it and follow the same pattern.

- [ ] **Step 3: Syntax check**

```bash
godot --headless --check-only meat-machine-cycle/scripts/enemies/enemy_sprite_static.gd
```

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/enemy_sprite_static.gd
git commit -m "perf: EnemySpriteStatic moves sprite flip check from _process to _physics_process"
```

---

#### TIER 5 — Quick Wins / Code Quality

---

##### Task 21: RoomManager — Godot 4 deferred signal pattern

**Nightly Review Quick Win §1 | PM Task ID:** `8a4cd436-2d75-4192-8f21-fa4660aa807f`

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/room_manager.gd`

- [ ] **Step 1: Read room_manager.gd line 32**

- [ ] **Step 2: Replace**

```gdscript
### Before:
call_deferred("emit_signal", "room_cleared")

### After:
room_cleared.emit.call_deferred()
```

- [ ] **Step 3: Syntax check + commit**

```bash
godot --headless --check-only meat-machine-cycle/scripts/rooms/room_manager.gd
git add meat-machine-cycle/scripts/rooms/room_manager.gd
git commit -m "fix: room_manager uses Godot 4 signal-callable deferred emit"
```

---

##### Task 22: room_decorator — seed special decorations from room RNG

**Nightly Review Quick Win §2**

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/room_decorator.gd`

**Problem:** Lines 101–110: special decorations use global `randi()` / `randf_range()`, but regular decorations use a seeded RNG. Special placement is not reproducible.

- [ ] **Step 1: Read room_decorator.gd lines 95–120**

- [ ] **Step 2: Apply nightly review fix**

```gdscript
var rng := RandomNumberGenerator.new()
rng.seed = _deco_seed ^ 0x51A71
for i in range(special_count):
    var tex := all_special[rng.randi() % all_special.size()]
    # ...
    deco.position = Vector2(
        rng.randf_range(margin, room_size.x - margin),
        rng.randf_range(margin, room_size.y - margin)
    )
```

Confirm `_deco_seed` exists — it's used by regular decoration logic. Use the same variable.

- [ ] **Step 3: Syntax check + commit**

```bash
godot --headless --check-only meat-machine-cycle/scripts/rooms/room_decorator.gd
git add meat-machine-cycle/scripts/rooms/room_decorator.gd
git commit -m "fix: room_decorator seeds special decoration placement from _deco_seed for reproducibility"
```

---

##### Task 23: Signal leak — character_controller + upgrade_manager

**PM Task IDs:** `0b266ab2-c39a-48ec-adca-90e9bb956c2b`, `e7d5ada6-8a0e-4788-b1f8-6816db893c76`, `f93203cd-01a5-4264-8fbc-a6d7ef084133`

**Files:**
- Modify: `meat-machine-cycle/scripts/characters/character_controller.gd`
- Modify: `meat-machine-cycle/scripts/upgrades/upgrade_manager.gd`

- [ ] **Step 1: Find all EventBus connects in character_controller.gd without matching disconnect**

```bash
grep -n "connect\|disconnect" meat-machine-cycle/scripts/characters/character_controller.gd
```

- [ ] **Step 2: Add _exit_tree() with mirror disconnects**

```gdscript
func _exit_tree() -> void:
    if EventBus.upgrade_collected.is_connected(_on_upgrade_applied):
        EventBus.upgrade_collected.disconnect(_on_upgrade_applied)
```

- [ ] **Step 3: Same for upgrade_manager.gd setup() connections**

Guard each connect with `if not signal.is_connected(handler)`:

```gdscript
func setup() -> void:
    if not EventBus.some_signal.is_connected(_handler):
        EventBus.some_signal.connect(_handler)
```

- [ ] **Step 4: Syntax check both + commit**

```bash
godot --headless --check-only meat-machine-cycle/scripts/characters/character_controller.gd
godot --headless --check-only meat-machine-cycle/scripts/upgrades/upgrade_manager.gd
git add meat-machine-cycle/scripts/characters/character_controller.gd meat-machine-cycle/scripts/upgrades/upgrade_manager.gd
git commit -m "fix: character_controller and upgrade_manager disconnect EventBus signals on exit"
```

---

##### Task 24: HUD node caching — arena_main + main.gd

**PM Task IDs:** `2eeb4b78-bfa7-4359-b2ce-fa852e933c30`, `489d86b6-07b2-47b4-9364-e2e601208d31`

**Files:**
- Modify: `meat-machine-cycle/scripts/arena_main.gd`
- Modify: `meat-machine-cycle/scripts/main.gd`

- [ ] **Step 1: Read both files — find get_node_or_null("UI/HUD") in _process**

- [ ] **Step 2: Move to @onready**

```gdscript
### In arena_main.gd and main.gd — add at class top:
@onready var _hud = $UI/HUD  # adjust path to match actual scene tree

### Remove get_node_or_null("UI/HUD") calls from _process
```

- [ ] **Step 3: Syntax check + commit**

```bash
godot --headless --check-only meat-machine-cycle/scripts/arena_main.gd
godot --headless --check-only meat-machine-cycle/scripts/main.gd
git add meat-machine-cycle/scripts/arena_main.gd meat-machine-cycle/scripts/main.gd
git commit -m "perf: cache UI/HUD node via @onready in arena_main and main.gd"
```

---

##### Task 25: SteamManager — disable _process when Steam unavailable

**PM Task ID:** `53d1583d-6077-4845-8911-599d7b5fa35a`

**Files:**
- Modify: `meat-machine-cycle/scripts/core/steam_manager.gd` (check path)

- [ ] **Step 1: Read steam_manager.gd — find _ready() and _process()**

- [ ] **Step 2: Set process off when unavailable**

```gdscript
func _ready() -> void:
    # ... existing init ...
    if not is_available:
        set_process(false)
```

- [ ] **Step 3: Syntax check + commit**

```bash
godot --headless --check-only <path_to_steam_manager.gd>
git add <path>
git commit -m "perf: SteamManager disables _process when Steam is unavailable"
```

---

##### Task 26: [BUG-HIGH] biome_select_controller — biome image/label mismatch

**PM Task ID:** `b48283d0-da1a-490d-ac75-702ad5bdcda2`

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/biome_select_controller.gd`

**Problem:** Line 70 assigns the wrong image to biome 4. Labels and images are out of sync.

- [ ] **Step 1: Read biome_select_controller.gd lines 65–80**

- [ ] **Step 2: Find all biome image assignments and verify against the biome list**

List all biomes, their expected images, and cross-check against the assignment array. Fix biome 4's image assignment.

- [ ] **Step 3: Syntax check + commit**

```bash
godot --headless --check-only meat-machine-cycle/scripts/ui/biome_select_controller.gd
git add meat-machine-cycle/scripts/ui/biome_select_controller.gd
git commit -m "fix: biome_select_controller corrects biome 4 image assignment"
```

---

#### Self-Review

##### Spec Coverage Check

| Nightly Review Item | Task |
|---|---|
| §1 ScreenShakeSystem time_scale | Task 14 |
| §2 WeaponBase enemy snapshot | Task 17 |
| §3 Decoration cache per weapon | Task 18 |
| §4 EnemyQueryCache stale same-frame | Task 15 |
| §5 restore_upgrades pity streak | Task 6 |
| Quick Win §1 RoomManager deferred emit | Task 21 |
| Quick Win §2 special deco seed | Task 22 |

| Priority PM Tier | Tasks |
|---|---|
| BUG-CRIT | Task 1 |
| Progression bugs | Tasks 2–5 |
| BUG-HIGH crash/leak | Tasks 7–13, 26 |
| Perf | Tasks 19–20, 24–25 |
| Code quality | Tasks 21–23 |

##### Gaps / Notes
- `[MMC] FleshTek Outpost Create Arena Scene` — excluded, requires design input first
- `[MMC] Inkubator Boss Design Decision` — excluded, needs design decision before implementation
- Boss spec mechanics (Aktenvernichter, Schrottgolem, Printer Jam) — excluded, large multi-session tasks
- `[ARCH-HIGH] CHARACTERS DRY` and `RARITY_COLORS DRY` — excluded, refactor risk without test coverage
- UX audio tasks — excluded, depends on audio assets being present

### MMC Code Review — 2026-03-17

<details><summary>Sources</summary>

- `meat-machine-cycle/.claude/CODE-REVIEW-2026-03-17.md`

</details>

> Automatisch generiert durch täglichen Scan. Fokus: Bugs, offene Tasks, UI/UX, neue Features.

---

#### KRITISCHE BUGS

##### 1. Ingrid & Kosta: Passive nie gespawnt
**Datei:** `scripts/characters/character_controller.gd:220-236`

Die `_spawn_passive()`-Funktion nutzt ein `match`-Statement mit allen passive_ids — aber **"delegation" (Ingrid) und "praktikanten_glueck" (Kosta) fehlen komplett**. Beide Charaktere starten ohne Passive, ohne Fehler, ohne Hinweis.

```gdscript
### FEHLT im match:
"delegation":
    _passive = PassiveDelegation.new()
"praktikanten_glueck":
    _passive = PassivePraktikantenglueck.new()
```

Außerdem existieren die entsprechenden Passive-Skripte (`passive_delegation.gd`, `passive_praktikanten_glueck.gd`) nicht im `scripts/passives/`-Verzeichnis.

**Fix:** Passive-Skripte anlegen + im match registrieren.

---

##### 2. Locher: armor_pierce ignoriert
**Datei:** `scripts/weapons/locher_weapon.gd:30-39`

`LocherWeapon` deklariert `var armor_pierce: float = 5.0` am Ende der Datei, nutzt es aber **nicht** im Schadensaufruf:

```gdscript
var result := DamageCalculator.calculate(
    weapon_data.damage, 1.0, st.damage_multiplier,
    0.0,  # <-- armor_pierce wird nicht übergeben
    st.crit_chance, st.crit_multiplier
)
```

Der `armor_pierce`-Wert aus `weapon_data.armor_pierce` sollte als Parameter mitgegeben werden.

---

##### 3. CharacterSelect: 10 Chars in 3-Spalten-Grid
**Datei:** `scripts/ui/character_select_controller.gd:136`

```gdscript
for i in range(9 - CHARACTER_RESOURCES.size()):  # = range(-1) = leer
```

Mit 10 Charakteren wird kein Placeholder hinzugefügt — aber das Grid (3 Spalten) zeigt 3 Reihen à 3 + 1 Karte allein in Reihe 4. Visually broken.

---

#### OFFENE TASKS (aus Handover 2026-03-16)

| Task | Status | Details |
|------|--------|---------|
| Sprite-Hintergründe (Sabine/Carmen/Jürgen/Null) | OFFEN | Graue Hintergründe statt Alpha-Kanal in Spritesheets |
| Godot Asset Reimport | OFFEN | Neue Spritesheets brauchen `Project → Tools → Reimport All` |
| Weapon-Verification (8 neue) | OFFEN | Alle 8 neuen Waffen im Office-Scene testen |
| `screen_shake.gd` Autoload | UNKLAR | Neues Script — prüfen ob in project.godot als Autoload registriert |

---

#### CODE-QUALITÄT

##### Debug-Prints in Production
Mehrere `print()`-Aufrufe die nicht im Release sein sollten:

| Datei | Zeilen | Inhalt |
|-------|--------|--------|
| `scripts/arena_main.gd` | 155, 158, 175, 177 | Player-Setup-Diagnostik mit 🔮/⚠️/🎯/❌ |
| `scripts/upgrades/upgrade_manager.gd` | 359, 367, 369 | Effect-Stack-Logs |
| `scripts/rooms/infinite_floor.gd` | 52, 73, 75, 89, 290, 299, 307, 330 | Init- + Cache-Logs |
| `scripts/rooms/room_decorator.gd` | 58 | Asset-Count |
| `scripts/rooms/arena_room_decorator.gd` | 51 | Asset-Count |
| `scripts/core/sfx_manager.gd` | 33 | Sound-Load-Count |

##### Code-Duplikation: Enemy-Spawn-Logik
Die zeitbasierte Gegner-Einfühungs-Logik in `ceo_arena_main.gd:89-106` ist identisch mit `arena_main.gd:264-293`. Beide pflegen separate if-Ketten für dieselben Zeitpunkte.

Empfehlung: In eine shared Util-Funktion extrahieren oder als Konstante in `WaveArenaMain` definieren.

##### Arena vs WaveArena Timer-Inkonsistenz
- `arena_main.gd` → HUD zeigt **verstrichene Zeit** (zählt hoch)
- `wave_arena_main.gd` → HUD zeigt **verbleibende Zeit** (zählt runter)

Selbe HUD-Methode `set_timer()`, aber unterschiedliche Semantik. Spieler sehen in manchen Biomen einen Countdown, in anderen einen Countup.

---

#### HUD-PROBLEME

##### Weapon/Passive Slots nie befüllt
**Datei:** `scripts/ui/hud_controller.gd:97-129`

6 Waffen-Slots und 6 Passive-Slots werden gebaut, aber es gibt **keine Methode um Icons reinzuschreiben**. Die Slots sind dauerhaft leer (nur dunkle Boxen sichtbar). Es fehlt:
- `update_weapon_slots(weapons: Array)`
- Verbindung zu `EventBus.weapon_chosen`
- Icon-Texture-Support in `_make_icon_slot()`

##### HP zeigt keine Zahl
Die HP-Pills zeigen Prozentanteil visuell, aber keine tatsächlichen HP-Zahlen (z.B. "47/100"). Gerade nach Meta-Bonuses kann der Spieler nicht einschätzen, wie viel HP er hat.

---

#### UI/UX FINDINGS

##### Character Select: Fehlende Stats
Jede Karte zeigt nur HP + SPD als Stat-Bars. **Crit, Dodge, Armor** sind für Charakter-Entscheidung relevant (besonders Unit-404 mit 20% Crit/12% Dodge vs Klaus mit normalen Stats).

##### Upgrade-Auswahl: EPIC = RARE (gleiche Farbe)
**Datei:** `scripts/ui/upgrade_selection_controller.gd:18-19`
```gdscript
UpgradeData.Rarity.RARE:  Color(0.659, 0.333, 0.969, 1.0),  # violet
UpgradeData.Rarity.EPIC:  Color(0.659, 0.333, 0.969, 1.0),  # violet (identisch)
```
EPIC sollte visuell unterscheidbar von RARE sein (z.B. tieferes Violett oder Gold-Mischton).

##### Locked Characters: Kein Klick-Feedback
Wenn ein gesperrter Charakter angeklickt wird, passiert nichts. Kein Shake, kein Sound, kein visuelles "nope". Spieler glaubt, es sei ein Bug.

##### Impact VFX: Hartcodierte Orange
**Datei:** `scripts/vfx/impact_vfx.gd:23`
```gdscript
p.color = Color(1.0, 0.55, 0.1)  # immer orange
```
Biohazard-Treffer sollten grün sein, Elektro-Treffer gelb, Eis-Treffer blau.
Empfehlung: `impact_vfx` einen `hit_color: Color`-Parameter geben und aus dem Waffentyp ableiten.

##### Waffen-Karte: Keine Vergleichswerte
In der Upgrade-Auswahl zeigt eine Waffenkarte `DMG / Rate / Range` als Rohwerte — aber der Spieler sieht nicht, ob die neue Waffe stärker als die aktuelle ist. Kein "+/-" Vergleich, kein Kontext.

---

#### NEUE FEATURE-IDEEN

##### 1. Passive-Fortschritts-Anzeige im HUD
Die `passive_slots`-Reihe im HUD ist leer. Wäre ein guter Ort, um:
- Welcher Passive aktiv ist (Icon)
- Fortschrittsbalken (z.B. Jürgens Fallen-Cooldown)
- Status-Indikatoren (Stealth aktiv bei Carmen)

##### 2. Kill-Streak-System
Der Kill-Counter im HUD zählt nur linear. Ein Combo/Streak-System (5 Kills in 2s = "COMBO x2") würde Gameplay-Flow verstärken und passt zur Spielästhetik.

##### 3. Waffen-Synergie-Hinweise
Wenn der Spieler eine Waffe auswählt, könnte ein kleines Tag-Badge zeigen, welche vorhandenen Upgrades damit synergieren (z.B. FLESH-Tag leuchtet, wenn Spieler FLESH-Upgrades hat).

##### 4. Arena-Spielzeit-Rekord
`RunManager.get_run_stats()` liefert Zeit, Kills, Level — aber kein Best-Run-Tracking. MetaProgression könnte Highscores pro Biome tracken.

##### 5. Character-Unlock-Flow
Aktuell sind Unlock-Bedingungen Strings (`"Besiege 5 Bosse"`) aber nicht maschinenlesbar. Das MetaProgression-System könnte diese als Events tracken und automatisch entsperren.

---

#### PRIORISIERUNG

| Priorität | Issue | Aufwand |
|-----------|-------|---------|
| P0 | Ingrid/Kosta: Passive-Skripte + match-Eintrag | ~30 min |
| P0 | Locher: armor_pierce in DamageCalculator übergeben | 5 min |
| P1 | CharSelect: Grid-Columns auf 5 oder 2×5 anpassen für 10 Chars | 10 min |
| P1 | screen_shake.gd als Autoload registrieren (prüfen) | 5 min |
| P1 | HUD Weapon/Passive Slots befüllen | ~2h |
| P2 | Debug-Prints entfernen | 15 min |
| P2 | EPIC vs RARE: andere Farbe | 5 min |
| P2 | HP-Zahl in HUD anzeigen | 15 min |
| P3 | Impact VFX Farbparameter | 30 min |
| P3 | Arena Timer-Richtung vereinheitlichen | 20 min |

---

*Generiert am 2026-03-17 | Basis: git-Status + vollständiger Code-Scan*

### MMC Code Review — 2026-03-18

<details><summary>Sources</summary>

- `meat-machine-cycle/.claude/CODE-REVIEW-2026-03-18.md`

</details>

> Automated daily scan. Scope: alle geänderten Skripte + neue Features seit letztem Review.
> Reviewed: main.gd, arena_main.gd, hud_controller.gd, death/victory screen, run_manager.gd,
> meta_progression.gd, projectile.gd, locher_weapon.gd, wischmopp_weapon.gd, pager_bombe_*.gd,
> screen_shake.gd, enemy_danger_indicator.gd, character_select_new_controller.gd

---

#### BUGS & LOGIC-FEHLER

##### [HIGH] arena_main.gd:48 — BOSS_WAVE_COUNTS sagt "steigend", sind aber alle 1
```
const BOSS_WAVE_COUNTS: Array[int] = [1, 1, 1]
#### 3 Boss-Wellen mit steigender Anzahl
```
Kommentar widerspricht Code. Wenn Skalierung gewollt ist: `[1, 2, 3]` oder Kommentar fix.

##### [HIGH] pager_bombe_weapon.gd:20 — damage_dealt zu früh emittiert
```gdscript
EventBus.damage_dealt.emit(dmg, global_position, r["is_crit"])
```
`damage_dealt` wird beim **Abfeuern** emittiert, nicht beim echten Treffer. Impact-VFX und
Damage-Number erscheinen dadurch am falschen Ort (Waffe, nicht Einschlag). Fix: Emit nur im
`_explode()` in `pager_bombe_projectile.gd`.

##### [MEDIUM] pager_bombe_projectile.gd:130 — Red-Channel-Lerp no-op
```gdscript
var warn_color := Color(lerpf(1.0, 1.0, t), lerpf(0.6, 0.1, t), ...)
```
`lerpf(1.0, 1.0, t)` ist immer `1.0` — Red-Channel animiert sich nicht. Wahrscheinlich sollte es
`lerpf(1.0, 0.8, t)` oder ähnlich sein für warnendes Blinken.

##### [MEDIUM] main.gd:230-242 — Inter-Arena leitet zu victory_screen.tscn
```gdscript
func _on_arena_complete() -> void:
    ...
    get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")
```
`GameManager.set_state(BETWEEN_ARENAS)` wird gesetzt, aber danach geht es trotzdem zum
Victory-Screen. Der `victory_screen_controller` prüft `RunManager.is_final_arena()` und zeigt
dann "next station" an — funktioniert zufällig korrekt, aber der Code-Pfad ist misleading.
`EVENT_ROOM_SCENE` in RunManager existiert bereits, wird aber hier nicht benutzt.

##### [LOW] projectile.gd:161-180 — Doppelter Damage-Pfad via _on_body_entered
`_on_body_entered` gibt Schaden über `take_damage()` direkt (Group-Fallback). Wenn ein Gegner
sowohl `enemy`-Group als auch eine `Hurtbox` hat, kann Schaden doppelt angewendet werden:
einmal via `_on_area_entered` (Hurtbox) und einmal via `_on_body_entered` (Group). Der `_hit`-
Flag verhindert dies für die meisten Fälle, aber `_on_area_entered` setzt `_hit = true` erst
**nach** pierce-Logik. Für Non-Pierce-Projektile: `_hit = true` wird gesetzt, dann `queue_free()`
— danach kommt `_on_body_entered` nicht mehr. Für Pierce-Projektile: theoretisch doppelter
Treffer möglich, wenn Body/Area gleichzeitig triggern. Empfehlung: `_on_body_entered` nur als
Fallback für Wände/Deko, Enemies nur via Hurtbox-System.

##### [LOW] death_screen_controller.gd:47 — check_and_update_highscores mit 0.0 time
```gdscript
MetaProgression.check_and_update_highscores(kills, level, 0.0, false)
```
`is_final_victory = false` sorgt dafür, dass der Zeit-Rekord nie überprüft wird — korrekt.
Aber `0.0` als Dummy-Wert ist verwirrend. Einfach weglassen oder konsistenter machen.

##### [LOW] meta_progression.gd — Refund-Kosten hardcoded
Jede `refund_X_upgrade()` Funktion hardcodet den Rückgabepreis (z.B. `meat_coins += 200` in
`refund_hp_upgrade()`). Wenn der Kaufpreis in der `buy_X_upgrade()` geändert wird, driften
die Refunds. Empfehlung: Kosten als `const` extrahieren und in beiden Funktionen verwenden.

---

#### CODE-QUALITÄT

##### Massive Duplikation: main.gd ↔ arena_main.gd
Folgende Blöcke sind **identisch** in beiden Dateien:

| Funktion | Zeilen (ca.) |
|---|---|
| `ALL_WEAPON_DATA` Array | 20 Zeilen |
| `_offer_weapon_choice()` | 20 Zeilen |
| `_get_owned_weapon_ids()` | 6 Zeilen |
| `_on_weapon_chosen()` | 13 Zeilen |
| `_on_player_leveled_up()` | 5 Zeilen |
| `_unhandled_input()` | 7 Zeilen |
| `_setup_upgrade_manager()` | 6 Zeilen |
| `_setup_xp_manager()` | 4 Zeilen |

Empfehlung: Gemeinsame Basis-Klasse `RunBaseController` oder alle gemeinsamen Logiken in
`GameManager`/`RunManager` auslagern.

##### Passive-Beschreibungen in Controller statt Data
`character_select_new_controller.gd:27-37` enthält `PASSIVE_DESCRIPTIONS` Dictionary hardcoded.
Bei Passive-Änderung müssen zwei Stellen synchron gehalten werden. Besser: `description`-Feld
direkt in `CharacterData` oder zugehöriger Passive-Resource.

##### impact_vfx.gd — mixed tween + timer
```gdscript
var t := create_tween()
t.tween_property(sprite, "modulate:a", 0.0, 0.15)
### ...
await get_tree().create_timer(0.5).timeout
queue_free()
```
`queue_free()` via `await` statt als Tween-Callback. Besser konsistent mit Tween arbeiten:
`tween.tween_callback(queue_free)` am Ende.

##### locher_weapon.gd — Eigenschaft am Dateiende
`var armor_pierce: float = 5.0` ist nach allen Methoden deklariert. GDScript lässt das zu,
aber Konvention ist: Properties oben, Methoden unten.

---

#### OFFENE TASKS / UNFERTIGE FEATURES

##### Shop-System — komplett unimplementiert
```gdscript
func _show_shop() -> void:
    pass

func _show_event() -> void:
    pass
```
`DungeonGenerator.RoomType.SHOP` und `EVENT` sind in der Raum-Rotation vorhanden aber ohne
Implementierung. Spieler-seitig einfach toter Code.

##### Event Room / Inter-Arena
`RunManager.EVENT_ROOM_SCENE` existiert (`res://scenes/rooms/event_room.tscn`), wird aber
von `main.gd` nie benutzt — der Campaign-Modus hat keinen echten Event-Room-Flow.

##### NPC-Scripts — neu aber nicht integriert
`scripts/npcs/` Ordner (hanna_npc.gd, papierlose_npc.gd, kiosk_npc.gd) ist untracked und
frisch angelegt. NPCs spawnen theoretisch in REST-Räumen via `_spawn_safe_zone_npcs()`, aber
der Ordner ist nicht committed. Schein-NPCs instantiiert über `HannaNpc.new()` —
setzt voraus, dass Klassen global autoloaded/class_name haben.

##### Meta-Shop / Character-Unlock UI
`MetaProgression.unlock_character()` und `unlock_weapon()` existieren, aber kein UI-Screen
zum Kaufen von Unlocks. MeatCoins werden gesammelt aber nirgendwo ausgegeben (außer Debug).

##### Campaign Timer HUD
In `arena_main.gd:231-234` wird der Timer ans HUD gepusht via `hud.set_timer()`. In
`main.gd` (Campaign-Modus) gibt es keinen entsprechenden `_process`-Aufruf — der HUD-Timer
bleibt in Campaign immer bei "00:00".

---

#### PERFORMANCE

##### enemy_danger_indicator.gd — get_nodes_in_group jedes Frame
```gdscript
func _draw() -> void:
    for node in get_tree().get_nodes_in_group("enemy"):
```
`get_nodes_in_group` ist O(n) und wird every draw call aufgerufen (mind. 60x/s). Bei 69
Enemies (MAX_ENEMIES) noch ok, aber teuer. Cache via `_process()` mit Update alle 3-4 Frames
oder via Signal wenn Enemy spawnt/stirbt.

##### arena_main.gd — get_nodes_in_group doppelt pro Frame
In `_process()`:
- Zeile 257: `get_tree().get_nodes_in_group("enemy").size()`
- Zeile 286: nochmal `get_tree().get_nodes_in_group("enemy").size()`

Cache als lokale Variable zu Beginn von `_spawn_enemy_wave()`.

##### impact_vfx.gd — CPUParticles2D dynamisch instanziiert
Neue `CPUParticles2D` per Impact. Bei intensivem Combat (viele Treffer gleichzeitig) könnten
20-30 parallele Partikel-Systeme entstehen. Object-Pool würde helfen.

---

#### UI/UX ANALYSE

##### Stärken
- **Frosted-Glass HUD** mit klarer Hierarchie (top-left Waffen, top-right Passives, bottom-center HP)
- **Kill-Feed** bottom-right mit Fade-Animation — gutes Feedback, nicht aufdringlich
- **Boss-Bar** erscheint/verschwindet smooth via Tween — sehr poliert
- **Critical Vignette** (rote Randunschärfe bei < 30% HP) — effektiv und subtil
- **Enemy Danger Indicator** — moderne Mechanic, gut ins Aesthetic eingebettet (amber color)
- **Character Select Carousel** mit Animation — professionelle Qualität
- **Death/Victory Screen** mit Highscore-Badge — gutes Feedback

##### Inkonsistenzen

| Issue | Ort | Priorität |
|---|---|---|
| Death-Screen zeigt Stats ohne Animation; Victory-Screen hat Counter-Animation | death_screen vs victory_screen | MEDIUM |
| Campaign-Modus: Timer-Label immer "00:00" | main.gd fehlt set_timer() | MEDIUM |
| Passive-Beschreibungen nur in neuer Character-Select-UI; alte UI zeigt keinen Passive-Text | char select v1 | LOW |
| Pause-Menü zeigt nur Zeit/Kills/Level — keine Waffen oder Upgrades sichtbar | pause_menu_controller.gd | LOW |
| Wave-Announcements (arena) benutzen Emojis → können in manchen Fonts fehlen | arena_main.gd:308-311 | LOW |
| Boss-HP-Bar hat hardcoded `max_value = 225.0` als Placeholder | hud_controller.gd:288 | LOW |

##### Fehlende UI-Elemente
1. **Meta-Shop Screen** — MeatCoins ohne Ausgabemöglichkeit im UI
2. **Upgrade-History in Pause** — Spieler kann nicht sehen, was er bisher gekauft hat
3. **Wave-Counter HUD (Arena)** — welche Welle ist aktiv? Nur Text-Announcement, kein persistenter Indikator
4. **Biome-Progress-Anzeige (Campaign)** — Spieler weiß nicht, wie weit er im Biom ist

---

#### NEUE FEATURE-VORSCHLÄGE

##### Priorität HIGH (für nächste Sprint)
1. **Meta-Shop UI implementieren** — Coins sammeln motiviert nur wenn man sie ausgeben kann
2. **Campaign-Timer ans HUD anschließen** — 5-Zeilen-Fix in main.gd _process()
3. **Shop-Room implementieren** — Stub-Funktion füllen, zumindest simple Weapon-Shop

##### Priorität MEDIUM
4. **Death-Screen Counter-Animation** — parity mit Victory-Screen herstellen
5. **Weapon-Duplikation extrahieren** — `ALL_WEAPON_DATA` als Autoload/GameManager-Konstante
6. **EnemyDangerIndicator cachen** — Performance bei vielen Enemies

##### Priorität LOW / Nice-to-have
7. **Wave-Persistenter HUD-Indikator** — kleines Label "WELLE 2 / 4" im Arena-Modus
8. **Biome-Progress-Bar** — im Campaign-Modus (z.B. Punkte oder Raum-Counter)
9. **Passive-Info in CharacterData** — Beschreibung aus Controller in Resource auslagern
10. **Object Pool für impact_vfx** — erst relevant bei sehr dichtem Combat

---

#### ZUSAMMENFASSUNG

Der Codebase ist in sehr gutem Zustand. Architektur (EventBus, Komponent-System, State Machine)
ist sauber und erweiterbar. Die größten offenen Probleme:

1. **Duplikation** main.gd ↔ arena_main.gd (ca. 80 Zeilen doppelt)
2. **pager_bombe_weapon.gd** — damage_dealt-Signal am falschen Ort
3. **Meta-Shop UI** fehlt komplett — wichtigster User-Facing-Gap
4. **Shop/Event-Room** — stubs ohne Implementierung
5. **Campaign-Timer** — nie ans HUD angeschlossen

Neue Features (screen_shake, enemy_danger_indicator, pager_bombe) sind gut implementiert
und passen zum technischen Niveau des Projekts. Der Stil ist konsistent.

### MMC Code Review — 2026-03-19

<details><summary>Sources</summary>

- `meat-machine-cycle/.claude/CODE-REVIEW-2026-03-19.md`

</details>

> Automated daily scan.
> Reviewed: ping_projectile.gd, ground_smoke.gd + shader, pager_slow_zone.gd,
> co2_feuerloescher_weapon.gd, kaffeekanne_weapon.gd, main_menu_controller.gd,
> unlock_shop_controller.gd, hud_controller.gd, pause_menu_controller.gd,
> meta_progression.gd, projectile.gd, character data resources, arena/combat room scenes.

---

#### RESOLVED SEIT 2026-03-18

| Issue | Status |
|---|---|
| Meta-Shop UI — komplett fehlend | BEHOBEN — unlock_shop_controller.gd mit 4 Tabs implementiert |
| pager_slow_zone: _restore_speed returnierte void statt bool | BEHOBEN — has()+erase() Pattern |
| Character-Data Umlauts (Juergen, abschliessen) | BEHOBEN — korrekte Unicode-Zeichen |
| Unlock-Shop zeigte nur 4 Charaktere | BEHOBEN — voller Roster (10 Charaktere) |

---

#### BUGS & LOGIC-FEHLER

##### [CRITICAL] ground_smoke.gd — Placeholder zeichnet weißes Rechteck

```gdscript
func _draw() -> void:
    draw_rect(Rect2(0.0, 0.0, WIDTH, HEIGHT), Color.WHITE)
```

Das Script ist **Stub-Code** — es zeichnet ein weißes 640x100 Pixel Rechteck.
Die `ground_smoke.gdshader` ist vollständig implementiert (FBM-Noise, vertikale Maske,
horizontaler Drift). Aber das GDScript verbindet sich nie mit dem Shader.

**Symptom**: In `arena_room.tscn` und `combat_room.tscn` ist nun ein opakes weißes
Rechteck bei y=300 sichtbar (GroundSmoke node bei position 300).

**Fix**: `ground_smoke.gd` muss entweder:
- a) Das Node auf eine `TextureRect` umstellen, die das `ground_smoke.gdshader` als
  Material benutzt (empfohlen), oder
- b) Den `_draw()` entfernen und nur die Szene mit Shader-Material konfigurieren.

---

##### [HIGH] pager_bombe_weapon.gd — damage_dealt am falschen Ort (CARRY-OVER)

`EventBus.damage_dealt.emit()` wird beim Abfeuern emittiert, nicht beim Einschlag.
Damage Numbers erscheinen an der Waffe, nicht am Ziel. Fix: in `_explode()` verlagern.

---

##### [HIGH] arena_main.gd — BOSS_WAVE_COUNTS Kommentar lügt (CARRY-OVER)

```gdscript
const BOSS_WAVE_COUNTS: Array[int] = [1, 1, 1]
#### 3 Boss-Wellen mit steigender Anzahl
```
Alle drei Wellen haben Anzahl 1. Entweder Kommentar fixen oder `[1, 2, 3]`.

---

##### [MEDIUM] main_menu_controller.gd — Zwei Buttons, gleiches Ziel

```gdscript
func _on_new_run_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")

func _on_char_select_pressed() -> void:
    get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")
```

Beide Funktionen navigieren zur selben Szene. Entweder ist einer der Buttons
redundant (toter Code in der Szene), oder die Unterscheidung war geplant aber nie
umgesetzt. Aufräumen: einen Button + eine Funktion entfernen.

---

##### [MEDIUM] pager_slow_zone — Multi-Source-Slow Konflikt

```gdscript
if (enemy as EnemyBase).move_speed_multiplier <= SLOW_FACTOR:
    (enemy as EnemyBase).move_speed_multiplier = 1.0
```

Wenn zwei PagerBombe-Zonen gleichzeitig aktiv sind und Zone A expiriert, setzt sie
`move_speed_multiplier = 1.0` zurück — auch wenn Zone B den Gegner noch verlangsamen
sollte. Gegner beschleunigt vorzeitig.

**Fix**: Referenz-Counting (`_slow_sources: int`) statt Flag-Array, oder beim Restore
alle aktiven Slow-Quellen prüfen. Niedrige Priorität solange nur eine Zone gleichzeitig
auftreten kann.

---

##### [MEDIUM] Campaign-Timer nie im HUD (CARRY-OVER)

`main.gd` hat keinen `set_timer()` Aufruf im `_process()` — HUD-Timer bleibt immer
bei "00:00" im Campaign-Modus. 5-Zeilen-Fix.

---

##### [LOW] ping_projectile.gd — Überflüssiger _ready Override

```gdscript
func _ready() -> void:
    super._ready()
```

Ein Override der nur `super` aufruft ist identisch zu keinem Override. Kann entfernt
werden. Kein funktionaler Bug, aber Code-Noise.

---

##### [LOW] unlock_shop_controller.gd — refund_weapon/refund_character Existenz unverified

`_do_refund()` ruft `MetaProgression.refund_weapon(id, cost)` und
`MetaProgression.refund_character(id, cost)` auf — diese Methoden sind in
`meta_progression.gd` nicht sichtbar (File war ab Zeile 250 abgeschnitten).
Wenn sie fehlen: Refund-Button tut nichts ohne Fehlermeldung (ok=false statt crash).
**Prüfen**: Sind `refund_weapon()` und `refund_character()` in meta_progression.gd
implementiert?

---

##### [LOW] meta_progression.gd — Refund-Kosten hardcoded (CARRY-OVER)

`refund_hp_upgrade()` hardcodet `meat_coins += 200`. Wenn `buy_hp_upgrade()` auf
250 geändert wird, driften die Refunds. Kosten als Konstanten extrahieren.

---

#### CODE-QUALITÄT

##### main.gd ↔ arena_main.gd — ~80 Zeilen Duplikation (CARRY-OVER)

`ALL_WEAPON_DATA`, `_offer_weapon_choice()`, `_on_weapon_chosen()`, etc. sind in
beiden Dateien identisch. Gemeinsame Base-Klasse oder Auslagerung in `RunManager`
empfohlen.

##### impact_vfx.gd — Mixed Tween + await (CARRY-OVER)

`await get_tree().create_timer(0.5).timeout` statt `tween.tween_callback(queue_free)`.
Inkonsistenter Teardown-Pfad.

##### character_select.tscn — Alte UI noch in Codebase

`scenes/ui/character_select.tscn` (v1) existiert neben `character_select_new.tscn` (v2).
Wenn v2 final ist, sollte v1 entfernt werden, um Verwirrung zu vermeiden.

---

#### PERFORMANCE

##### enemy_danger_indicator.gd — get_nodes_in_group jedes Frame (CARRY-OVER)

`get_nodes_in_group("enemy")` in `_draw()` = 60x/s O(n) Query. Cache mit Update
alle 3-4 Frames empfohlen.

##### ground_smoke.gdshader — FBM mit 5 Octaves, 2x fbm() pro Fragment

```glsl
vec2 q = vec2(fbm(...), fbm(...));   // 2x fbm
vec2 r = vec2(fbm(...), fbm(...));   // 2x fbm
float smoke = fbm(...);              // 1x fbm
```

5 FBM-Aufrufe pro Fragment × 5 Octaves = 25 Noise-Samples pro Pixel. Für einen
640x100 Banner: ~1.6M Samples/Frame. Auf Low-End-Hardware könnte das spürbar sein.
Wenn Framerate-Probleme: Octaves auf 3 reduzieren oder `density`-Uniform lowern.

---

#### UI/UX ANALYSE

##### Neue Features (2026-03-19)

| Feature | Qualität | Notizen |
|---|---|---|
| UnlockShop 4-Tab-Layout | Sehr gut | Konsistentes Neon-Aesthetic, Buy/Refund-Flow funktional |
| Best-Run-Panel im Hauptmenü | Gut | Motivierendes Feature, korrekt ausgeblendet ohne Runs |
| PingProjectile Sonar-Pulse | Sehr gut | Erhöht Lesbarkeit, visuell konsistent zum Cyan-Theme |
| CO2-Feuerlöscher 60° Kegel | Gut | Enge Kegel = mehr Skill-Expression |
| Ground Smoke (in Szene) | BUG | Weißes Rechteck statt Rauch (Script-Placeholder) |

##### Inkonsistenzen

| Issue | Ort | Priorität |
|---|---|---|
| Ground smoke zeichnet weißes Rect | ground_smoke.gd | CRITICAL |
| Campaign-Timer immer "00:00" | main.gd | MEDIUM |
| Death-Screen ohne Counter-Animation; Victory hat Counter | death_screen_controller.gd | MEDIUM |
| Zwei identische Run-Start-Buttons im Hauptmenü | main_menu.tscn | MEDIUM |
| Pause-Menü zeigt nur Zeit/Kills/Level — kein Upgrade-Verlauf | pause_menu_controller.gd | LOW |
| Boss-HP-Bar max_value = 225.0 Hardcoded (Placeholder) | hud_controller.gd:362 | LOW |
| Wave-Announcements mit Emojis in arena_main | arena_main.gd:308-311 | LOW |

##### Fehlende UI-Elemente (unverändert)

1. **Wave-Counter persistent im HUD** — welche Welle? Nur Text-Announcement, kein permanenter Indikator
2. **Biome-Progress** (Campaign) — Spieler weiß nicht, wie weit er ist
3. **Upgrade-History in Pause** — was wurde bisher gekauft?
4. **Artefakte-Tab** — "COMING SOON" Placeholder; könnte atmosphärischer sein

---

#### NEUE FEATURE-VORSCHLÄGE

##### Priorität HIGH

1. **ground_smoke.gd fixen** — weißes Rect entfernen, Shader-Material korrekt anwenden
2. **refund_weapon/refund_character in meta_progression prüfen** — falls nicht existent,
   Shop-Refund-Button ist toter Code
3. **Campaign-Timer an HUD** — 3-Zeilen-Fix in main.gd _process()

##### Priorität MEDIUM

4. **Death-Screen Counter-Animation** — Parity mit Victory-Screen
5. **Wave-Counter HUD** — persistentes "WELLE X/Y" Label in Arena
6. **Redundanten Button entfernen** — entweder "NEW RUN" oder "CHARAKTER WÄHLEN"
7. **Old Character Select entfernen** — scenes/ui/character_select.tscn wenn v2 final

##### Priorität LOW / Nice-to-have

8. **Slow-Stacking via Ref-Count** — PagerSlowZone Multi-Source-Fix
9. **Ground Smoke Performance** — FBM Octaves von 5 auf 3 wenn GPU-Budget knapp
10. **Biome-Progress-Bar** — Campaign-Fortschritt sichtbar machen
11. **Artefakte-Tab Content** — Auch Placeholder-Items wären besser als leere Seite
12. **Passive-Beschreibungen in CharacterData** — aus character_select_new_controller auslagern

---

#### ZUSAMMENFASSUNG

Der heutige Stand ist **insgesamt stark**. Der Meta-Shop-Loop ist geschlossen,
der Charakter-Roster ist vollständig dargestellt, und neue VFX (PingPulse, Ground Smoke)
sind konzeptionell gut. Das größte sofortige Problem:

1. **ground_smoke.gd zeichnet ein weißes Rechteck** — sieht live wie ein Bug aus
2. **pager_bombe damage_dealt** — VFX am falschen Ort (HIGH, seit 2026-03-18 offen)
3. **Campaign-Timer** — nie ans HUD angeschlossen (MEDIUM, seit 2026-03-18 offen)
4. **refund_weapon/refund_character** — Existenz in meta_progression.gd prüfen

Architekturell: Die Duplikation main.gd ↔ arena_main.gd ist der technische Schuldenposten
mit dem höchsten Risiko bei zukünftigen Änderungen. Je länger beide Dateien parallel
weitergeführt werden, desto teurer wird die Bereinigung.

### MMC Full Audit - 2026-04-07

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc_full_audit_2026-04-07.md`

</details>

#### Stage 1 - Files Read

I completed a fresh full read of the requested audit scope before writing findings.

- Full Stage-1 inventory: `docs/_audit_inventory_2026-04-07_full.txt`
- Total files opened during the fresh read: `851`
- Breakdown: `265` `.gd`, `230` `.tscn`, `169` `.cfg`, `175` `.tres`, `0` `.res`, `11` `.md`

Notes:

- The inventory includes gameplay/UI source plus existing project/config/resource files that matched the audit scope.
- Existing improvement documents considered during this pass: `improvements_2026-03-30_1.md`, `improvements_2026-03-31_1.md`, `improvements_2026-03-31_2.md`, `improvements_2026-03-31_3.md`, `improvements_2026-03-31_4.md`, `improvements_2026-04-01_1.md`, `improvements_2026-04-01_2.md`, `improvements_2026-04-06_1.md`, `improvements_2026-04-07_1.md`, `improvements_2026-04-07_2.md`
- Additional explicitly reviewed root/project files: `project.godot`, `default_bus_layout.tres`, `export_presets.cfg`, `TODOS.md`

#### Stage 2 - Code Quality Audit

| File | Line | Category | Description | Severity | Fix |
|------|------|----------|-------------|----------|-----|
| `project.godot` | 129-146 | Architecture / Correctness | Corrupted `buses/bus_*` audio lines and malformed comments were merged into the `[rendering]` section even though audio buses already live in `default_bus_layout.tres`. This is config drift and makes the project settings source of truth unclear. | High | Remove the stray bus keys from `[rendering]` and keep bus data only in `default_bus_layout.tres`. |
| `scripts/main.gd` | 65-69 | Performance | `_process()` calls `get_node_or_null("UI/HUD")` every frame just to update the timer. This is a repeat scene-tree lookup in the hottest UI path. | High | Cache the HUD node once in `_ready()` / `@onready` and reuse it. |
| `scripts/enemies/enemy_base.gd`, `scripts/rooms/wave_arena_main.gd`, `scripts/rooms/fleshtek_arena_main.gd` | `enemy_base.gd` 58-60, `wave_arena_main.gd` 246-251, `fleshtek_arena_main.gd` 116-120 | Correctness | Arena scripts multiply enemy HP before `add_child()`, but `EnemyBase._ready()` resets max HP from `enemy_data.max_health * difficulty`, so run-level HP scaling is effectively overwritten after spawn. | High | Apply run HP scaling after the enemy has finished its own `_ready()` initialization, or centralize the multiplier inside the max-HP initialization path. |
| `scripts/characters/character_controller.gd` | 50-52, 65-67 | Correctness | `EventBus.upgrade_collected.connect(_on_upgrade_applied)` is added in `_ready()` and never disconnected in `_exit_tree()`. This can leave stale callbacks behind when the player node is replaced or freed. | High | Disconnect the signal in `_exit_tree()` when connected. |
| `scripts/weapons/weapon_base.gd` | 103-116 | Performance | `_find_nearest_decoration()` calls `get_tree().get_nodes_in_group("decoration")` on the auto-fire path, forcing repeated full-group scans during combat whenever no enemy target is found. | High | Cache or throttle decoration lookup, or maintain a narrow target list instead of rescanning the whole group. |
| `scripts/ui/biome_select_controller.gd` | 72-96 | Correctness / UX | Biome preview image assignment is mismatched: FleshTek points to `_IMG_KANTINE`, while the next biome uses `_IMG_FLESHTEK`. Players see the wrong biome preview. | High | Correct the image mapping so each biome card previews the right arena art. |
| `scripts/ui/hud_controller.gd` | 404-421 | Code Elegance / UX | The key-hint strip is hardcoded as `SHIFT`, `SPACE`, `Q`, which ignores rebinds and duplicates input knowledge in UI code. | Medium | Replace hardcoded labels with a small helper that formats current bindings from `SettingsManager` / `InputMap`. |
| `scripts/characters/character_controller.gd` | 251-262 | Code Elegance | `PASSIVE_MAP` is declared inline on the controller even though it is registry-style lookup data. That keeps passive wiring coupled to the player controller and makes reuse/refactor harder. | Medium | Extract the passive registry into a dedicated shared lookup/helper instead of keeping it inline on the controller. |
| `scripts/ui/hud_controller.gd` | 390-394 | Code Elegance | `_kills_label` gets two consecutive `font` overrides, with the second one replacing the first immediately. The first override is dead code and makes the intent noisy. | Medium | Keep only the single intended font override. |
| `scripts/ui/options_menu_controller.gd` | 106-114 | Architecture / Readability | `_build_ui()` constructs an entire complex options shell programmatically inside one monolithic method, making iteration, review, and designer collaboration much harder than scene-driven menu screens. | Medium | Split the builder into smaller sections or move more of the layout into a scene/theme resource. |

#### Stage 3 - UX/UI Audit

##### TitleScreen / `scenes/ui/title_screen.tscn`
**Player goal:** understand how to enter the game.
**Issues:**
- Clarity: `AUTHENTICATE` is stylish but less explicit than a direct start prompt.
- Feedback: input transitions immediately, but there is no explicit confirmation cue in script.
- Readability: the CTA is short and readable, but meaning depends on theme literacy.
- Feel: the delayed input gate is fine; the CTA wording is the weakest part.
**Severity:** High
**Top fix:** Replace the CTA with a localized "press any key/button to start" prompt.

##### MainMenu / `scenes/ui/main_menu.tscn`
**Player goal:** start a run, go to shop/options, or inspect progression.
**Issues:**
- Clarity: primary flow is readable, but the large best-run panel competes with navigation for attention.
- Feedback: no explicit hover/press feedback is wired in the controller.
- Readability: dense stats in the lower-right block can pull the eye away from the main CTA stack.
- Feel: solid structure, but a bit static for the first high-agency menu.
**Severity:** Medium
**Top fix:** add stronger primary CTA emphasis and lightweight hover/press feedback on menu actions.

##### CharacterSelect / `scenes/ui/character_select_new.tscn`
**Player goal:** compare characters and pick one confidently.
**Issues:**
- Clarity: good high-level layout, but the right panel asks the player to parse many stats before action.
- Feedback: locked-state communication is present, but card motion/selection feedback is minimal.
- Readability: the panel is readable; the main burden is information density.
- Feel: carousel is serviceable, but the screen still feels more data sheet than punchy selection moment.
**Severity:** Medium
**Top fix:** compress the number of always-visible stats and highlight the one defining passive more strongly.

##### BiomeSelect / `scenes/ui/biome_select.tscn`
**Player goal:** pick the next arena and understand what makes it distinct.
**Issues:**
- Clarity: wrong preview art breaks player trust in the card content.
- Feedback: navigation is functional, but lock feedback is generic rather than specific.
- Readability: info density is okay, but the preview mismatch undermines comprehension.
- Feel: carousel looks polished, but incorrect content makes it feel unreliable.
**Severity:** High
**Top fix:** fix the preview image mapping and show exact unlock reasons for locked biomes.

##### HUD / `scenes/ui/hud.tscn`
**Player goal:** read health, XP, timer, kills, combo, boss state, and contextual actions during combat.
**Issues:**
- Clarity: the bottom key-hint strip shows raw key names only, not actions.
- Feedback: combo and notifications are decent; key-hint/help feedback is weak.
- Readability: hints are low-contrast (`alpha 0.25`) and easy to miss in motion.
- Feel: core HUD has strong style, but this particular help channel is underpowered.
**Severity:** High
**Top fix:** derive bound-action labels from current bindings and raise contrast/semantic clarity.

##### UpgradeSelection / `scenes/ui/upgrade_selection.tscn`
**Player goal:** choose an upgrade or weapon quickly while the run is paused.
**Issues:**
- Clarity: keyboard users do not get an initial focused card even though left/right/accept navigation exists.
- Feedback: hover SFX exists for mouse, but keyboard selection starts from "no state".
- Readability: card content is readable, but the screen does not explain confirm/recycle inputs.
- Feel: strong visual entry, weaker keyboard onboarding.
**Severity:** High
**Top fix:** set default focus for keyboard users and show explicit accept/recycle hints.

##### PauseMenu / `scenes/ui/pause_menu.tscn`
**Player goal:** pause safely, inspect run stats, resume/restart/quit.
**Issues:**
- Clarity: action set is clear.
- Feedback: focus handling is present; menu is functional.
- Readability: single-line stats can get cramped on narrower layouts.
- Feel: dependable but plain.
**Severity:** Medium
**Top fix:** reflow run stats into a more resilient layout if this menu is used at smaller widths.

##### DeathScreen / `scenes/ui/death_screen.tscn`
**Player goal:** understand why the run ended, what was earned, and what to do next.
**Issues:**
- Clarity: one stat row is mislabeled (`DAMAGE SUSTAINED` shows NCPF currency), and the unlock/compliance text is placeholder fake progress.
- Feedback: buttons are clear enough, but the report itself is misleading.
- Readability: visually strong, semantically inaccurate.
- Feel: dramatic presentation is good; fake/incorrect data hurts trust hard.
**Severity:** High
**Top fix:** replace placeholder rows with real run/meta values and correct stat-to-label mapping.

##### VictoryScreen / `scenes/ui/victory_screen.tscn`
**Player goal:** understand run results and continue appropriately.
**Issues:**
- Clarity: the final CTA switches language (`RETURN TO LOBBY` vs `WEITER`).
- Feedback: button focus exists and the screen communicates success well.
- Readability: stat table is clean.
- Feel: good celebratory structure, slightly weakened by language inconsistency.
**Severity:** Medium
**Top fix:** localize the final CTA and keep terminology consistent with the rest of the menu flow.

##### UnlockShop / `scenes/ui/unlock_shop.tscn`
**Player goal:** buy meta upgrades and understand costs/value quickly.
**Issues:**
- Clarity: tabs and ownership state are generally understandable.
- Feedback: purchase flash exists, but content language is mixed and dense.
- Readability: large cards are legible, but long static mixed-language text raises parsing cost.
- Feel: good structure, weaker localization consistency.
**Severity:** Medium
**Top fix:** move labels/descriptions onto localization keys and shorten the most verbose card descriptions.

##### OptionsMenu / autoload `scripts/ui/options_menu_controller.gd`
**Player goal:** change settings without second-guessing whether the UI is reporting errors.
**Issues:**
- Clarity: fake error/status strings (`ERR_AUTH_PENDING`, `ERR_MOTIVATION_NOT_FOUND`, etc.) can read like real issues instead of flavor.
- Feedback: controls themselves are responsive.
- Readability: the chrome is stylish but competes with the actual setting labels.
- Feel: strong theme, but trust suffers because the shell UI looks "broken" on purpose.
**Severity:** High
**Top fix:** keep the theme, but replace fake-error copy with flavorful neutral copy that cannot be mistaken for actual failures.

##### Credits / `scripts/ui/credits_screen.gd`
**Player goal:** view the credits and exit cleanly.
**Issues:**
- Clarity: clear enough.
- Feedback: exit instructions exist.
- Readability: scrolling credits are readable, though long.
- Feel: stylish and cohesive.
**Severity:** Low
**Top fix:** optional skip confirmation sound / transition polish only.

##### FirstRunOverlay / `scripts/ui/first_run_overlay.gd`
**Player goal:** learn basic controls and dismiss the tutorial when ready.
**Issues:**
- Clarity: the tutorial content is straightforward.
- Feedback: keyboard/mouse dismissal works, but controller dismissal is missing.
- Readability: strong.
- Feel: good onboarding panel, but controller support is incomplete.
**Severity:** High
**Top fix:** accept joypad button input for dismissal, just like the title screen.

##### RunMap / `scripts/ui/run_map_controller.gd`
**Player goal:** choose the next reachable room.
**Issues:**
- Clarity: the hint only mentions clicking, even though accept input is also supported.
- Feedback: ESC is swallowed but does not close or explain itself, which can feel sticky.
- Readability: readable node labels and colors.
- Feel: functional but slightly brittle in mixed-input use.
**Severity:** Medium
**Top fix:** update the hint copy to mention confirm inputs and clarify that a room must be chosen.

#### Stage 3.2 - Global UX Patterns

- Programmatic UI dominates several major screens (`HUD`, `OptionsMenu`, `CharacterSelect`, `BiomeSelect`), which slows visual iteration and makes consistency harder to maintain.
- Mixed language/copy conventions appear across screens (`AUTHENTICATE`, `RETURN TO LOBBY`, German labels elsewhere), weakening overall UX coherence.
- Theme flavor sometimes masquerades as real state: the `OptionsMenu` and `DeathScreen` both present fake system/progress messages that can be misread as actual information.
- Input communication is inconsistent across screens: keyboard/gamepad affordances are explicit on some screens and implicit or missing on others.
- Missing feedback loops: keyboard-driven upgrade selection starts without focus state, first-run overlay ignores controller dismissal, HUD help strip does not communicate actions clearly.

Worst clarity score:

1. `DeathScreen` - misleading stats and fake progress text damage trust at the moment players most need accurate feedback.
2. `UpgradeSelection` - keyboard path exists but the screen does not initialize or explain it well.
3. `OptionsMenu` - shell flavor copy makes genuine settings comprehension harder than it should be.

#### Stage 4 - PM Tasks Created

Project resolution:

- Project ID: `819da552-968b-43a6-86f4-6d21cd1181bd`
- Backlog column: `68c652de-b22d-4bd8-8fc5-96f5f9e8c85d`

Created tasks:

| # | Area | PM Task ID |
|---|------|------------|
| 1 | `project.godot` corrupted audio/render config | `2d151246-fd04-4c44-82e4-f11ae663e273` |
| 2 | `scripts/main.gd` HUD cache | `fe03e6ba-c3fc-4f3a-953f-8097755c83d2` |
| 3 | Arena enemy HP multiplier overwritten after spawn | `394fc5de-4dc2-469c-94d4-64894016d7ec` |
| 4 | `scripts/characters/character_controller.gd` signal disconnect | `0b266ab2-c39a-48ec-adca-90e9bb956c2b` |
| 5 | `scripts/weapons/weapon_base.gd` decoration scan cost | `9832567e-0fcd-4aa7-a1f9-1bbdf600c836` |
| 6 | Title screen CTA clarity | `d6afc56e-dd3c-4d5c-be9d-afe7f6f07133` |
| 7 | Upgrade selection keyboard clarity | `ead98d5b-06f4-42ae-8da5-3b81807d22b6` |
| 8 | Death screen misleading stats/progress | `10ec472c-1e4a-462f-b357-5623a7af8321` |
| 9 | HUD binding-aware key hints | `8f1fc0c0-1ba4-46b9-92d9-2384e62045dd` |
|10 | Options menu fake error copy | `e22f90a1-3faa-4519-9be2-31531eab67dc` |
|11 | First-run overlay controller dismiss | `c7662317-5d9e-4989-8808-84996c9da5f0` |

#### Stage 4.3 - Implemented Non-Breaking Elegance Fixes

Implemented in this pass:

- `scripts/ui/hud_controller.gd`: removed a dead duplicate font override on `_kills_label`.
- `scripts/ui/hud_controller.gd`: replaced hardcoded raw key names with binding-aware HUD hints (`DASH`, `INTERACT`, `PAUSE`) and raised their contrast.

Attempted then reverted:

- `scripts/characters/character_controller.gd`: `PASSIVE_MAP` could not be converted to `const` because the mapped class references are not valid constant expressions in GDScript; the change was rolled back immediately.

Verification:

- `ReadLints` returned no new diagnostics for the edited files.
- `godot --headless --check-only` could not be executed on this machine because the Godot executable is not on `PATH`.

### MMC Nightly Review - 2026-04-10

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-10.md`

</details>

#### Overall Assessment

Mapped 268 `.gd` files under `scripts` and verified there are no `.gd` files living directly under `scenes/ui` or `scenes/vfx`. The codebase is still structurally coherent for a large Godot roguelite: combat revolves around `EnemyBase`, `WeaponBase`, `EventBus`, `RunManager`, `MetaProgression`, `SettingsManager`, and `EnemyQueryCache`, while room and UI flow stay mostly centralized in a handful of large controllers.

The current risk profile is no longer "missing systems"; it is contract drift between shared infrastructure and content scripts. The most expensive bugs now come from cached scene-state assumptions, async autoload interactions, and hardcoded child/group contracts inside feature scripts. That is manageable, but it raises the cost of adding more bosses, arenas, and UI variants unless those contracts get tightened.

In short: the project is ship-capable in architecture shape, but correctness and perf are being dragged down by a few global-service seams that are too implicit for the current content volume.

#### Prioritized Recommendations

1. Tighten shared runtime contracts first. `EnemyQueryCache`, Steam leaderboard lookup, and pooled decoration nodes need explicit rules instead of implicit timing or child-order assumptions.
2. Push scene-query infrastructure into shared services, not leaf gameplay scripts. Weapons and arenas should not each solve cache invalidation differently.
3. Keep UI and settings sentinels aligned. If `options_menu_controller.gd` exposes a "Vollbild" entry, `settings_manager.gd` must accept and persist that state end-to-end.
4. Prefer named-node or typed-property access over positional child lookup in pooled content. That removes a whole class of regression bugs when scenes evolve.
5. Split the largest controllers by responsibility after the correctness fixes. `options_menu_controller.gd`, `meta_progression.gd`, `hud_controller.gd`, and `event_room_controller.gd` are still workable, but safe change velocity is already declining.

#### Detailed Feedback

##### Surface Map

- `scripts/core` (17 files): autoloads and global services such as `EventBus`, `RunManager`, `MetaProgression`, `SettingsManager`, `SteamManager`, `EnemyQueryCache`, and `UITheme`. Main dependencies are autoload-to-autoload calls plus file persistence and platform APIs. Red flags: async coupling, sentinel/state drift, large singleton surface area.
- `scripts/characters` + `scripts/components` (16 files): player controller, stats, state machine, health/hitbox/hurtbox, and status effects. Main dependencies are `EventBus`, `StateMachine`, and combat components. Red flags: status/state behavior still leaks into content scripts through private field access.
- `scripts/enemies` (97 files): enemy roster, boss scripts, shared AI behaviors, and enemy states. Main dependencies are `EnemyBase`, `MetaProgression`, `EnemyQueryCache`, `Hitbox/Hurtbox`, and `EventBus`. Red flags: many bespoke boss implementations, scene group contracts, and content scripts that bypass shared abstractions.
- `scripts/weapons` (43 files): weapon roster, projectiles, AOE zones, and weapon management. Main dependencies are `WeaponBase`, `SettingsManager`, `EnemyQueryCache`, `EventBus`, and current-scene spawning. Red flags: repeated nearest-target scans, global tree hooks per weapon, and high churn under dense combat.
- `scripts/rooms` (29 files): biome floors, arena mains, dungeon generation, decorators, and event room flow. Main dependencies are `RunManager`, `DungeonGenerator`, `RoomManager`, `EnemyQueryCache`, and `GameManager`. Red flags: duplicated wave logic, cache-sensitive spawn caps, pooled node assumptions.
- `scripts/ui` (19 files): title/menu/options/shop/HUD/upgrade/run-map controllers. Main dependencies are `Loc`, `SettingsManager`, `GameManager`, `MetaProgression`, and `EventBus`. Red flags: monolithic code-built UIs, helper return-shape assumptions, and settings/UI sentinel mismatches.
- `scripts/vfx` (6 files): short-lived impact, smoke, splatter, and overlay effects. Main dependencies are timers, tweens, and `SettingsManager` VFX alpha. Red flags: generally low risk, but signal churn and transient allocations can add up during heavy fights.

##### 1. Enemy cache is keyed to render frames, not physics frames

Category: Correctness, Performance, Architecture  
File: `scripts/core/enemy_query_cache.gd`  
Line: 15  
Crash Risk: No  
Perf Risk: Yes

Original snippet:

```gdscript
func get_enemies() -> Array[Node]:
	var frame := Engine.get_process_frames()
	if frame != _last_frame:
		_last_frame = frame
		_cache = get_tree().get_nodes_in_group("enemy")
	return _cache
```

Suggested snippet:

```gdscript
func get_enemies() -> Array[Node]:
	var frame := Engine.get_physics_frames()
	if frame != _last_frame:
		_last_frame = frame
		_cache = get_tree().get_nodes_in_group("enemy")
	return _cache
```

Rationale: this cache is consumed heavily from `_physics_process()` paths, spawn loops, and projectile logic, but it is keyed off render frames. Under low FPS or burst spawning, multiple physics ticks can reuse the same stale snapshot even though enemies were added or queued for deletion during earlier fixed steps. This is the broader root cause behind the already-observed same-frame overshoot and invalidation bugs in arena flow. The cache needs physics-domain semantics, plus explicit invalidation when code mutates enemy membership inside the same tick.

##### 2. Fullscreen is still unreachable through the public settings path

Category: Correctness, UI, Persistence  
File: `scripts/core/settings_manager.gd`  
Line: 121  
Crash Risk: No  
Perf Risk: No

Original snippet:

```gdscript
func set_resolution(index: int) -> void:
	_resolution_index = clampi(index, 0, RESOLUTIONS.size() - 1)
	_apply_resolution()
	save_settings()
```

Suggested snippet:

```gdscript
func set_resolution(index: int) -> void:
	_resolution_index = clampi(index, 0, RESOLUTIONS.size())
	_apply_resolution()
	save_settings()
```

Rationale: `options_menu_controller.gd` adds a fifth dropdown entry at line 382 for `"Vollbild"`, but `SettingsManager` clamps every incoming value back to `0 .. RESOLUTIONS.size() - 1`. The fullscreen branch in `_apply_resolution()` is therefore unreachable from the actual menu and cannot persist across reloads. `load_settings()` has the same clamp problem at line 190, so both setter and loader need to accept the sentinel value.

##### 3. Steam leaderboard uploads still race cached-handle emissions

Category: Correctness, Async Signal Handling  
File: `scripts/core/meta_progression.gd`  
Line: 806  
Crash Risk: No  
Perf Risk: No

Original snippet:

```gdscript
func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
	var _done := [false]
	SteamManager.leaderboard_ready.connect(func(lbname: String, _h: int) -> void:
		if lbname != board_name or _done[0]:
			return
		_done[0] = true
		SteamManager.upload_leaderboard_score(board_name, score)
	)
```

Suggested snippet:

```gdscript
func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	var on_ready := func(lbname: String, _h: int) -> void:
		if lbname != board_name:
			return
		if SteamManager.leaderboard_ready.is_connected(on_ready):
			SteamManager.leaderboard_ready.disconnect(on_ready)
		SteamManager.upload_leaderboard_score(board_name, score)
	SteamManager.leaderboard_ready.connect(on_ready)
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
```

Rationale: `SteamManager.find_or_create_leaderboard()` emits `leaderboard_ready` synchronously when a handle is already cached, so connecting after the lookup can skip the callback entirely and silently drop uploads. That is already enough to lose stats in-session. On top of that, `steam_manager.gd` still assigns callback results by unresolved-name order rather than by a strict single-flight request model, so the overall pipeline remains fragile whenever multiple boards are queued back-to-back.

##### 4. Merger-Megalith heals from a group name that does not exist

Category: Correctness, Gameplay Logic  
File: `scripts/enemies/merger_megalith_boss.gd`  
Line: 146  
Crash Risk: No  
Perf Risk: No

Original snippet:

```gdscript
for enemy in get_tree().get_nodes_in_group("enemies"):
	if enemy == self or not is_instance_valid(enemy):
		continue
	if global_position.distance_to(enemy.global_position) <= ABSORB_RANGE:
		var heal_amount := health_component.max_hp * ABSORB_HEAL_PCT
		health_component.heal(heal_amount)
		enemy.queue_free()
		break
```

Suggested snippet:

```gdscript
for enemy in get_tree().get_nodes_in_group("enemy"):
	if enemy == self or not is_instance_valid(enemy):
		continue
	if global_position.distance_to(enemy.global_position) <= ABSORB_RANGE:
		var heal_amount := health_component.max_hp * ABSORB_HEAL_PCT
		health_component.heal(heal_amount)
		enemy.queue_free()
		break
```

Rationale: the shared contract everywhere else is the singular group name `"enemy"` (`EnemyBase.add_to_group("enemy")`, `EnemyQueryCache`, weapon targeting, arena cleanup). With `"enemies"` here, the absorption loop never sees regular mobs, so the boss loses a headline mechanic without throwing an obvious error. That is the kind of quiet content bug that is easy to miss in casual playtests.

##### 5. Every weapon instance subscribes to global tree churn

Category: Performance, Architecture  
File: `scripts/weapons/weapon_base.gd`  
Line: 33  
Crash Risk: No  
Perf Risk: Yes

Original snippet:

```gdscript
func _ready() -> void:
	if get_tree():
		get_tree().node_added.connect(_on_tree_node_changed)
		get_tree().node_removed.connect(_on_tree_node_changed)


func _on_tree_node_changed(_node: Node) -> void:
	_decorations_dirty = true
```

Suggested snippet:

```gdscript
var _last_decoration_scan_frame: int = -1

func _find_nearest_decoration() -> Node2D:
	var frame := Engine.get_physics_frames()
	if frame != _last_decoration_scan_frame:
		_last_decoration_scan_frame = frame
		_decorations_cache.clear()
		for d: Node in get_tree().get_nodes_in_group("decoration"):
			if d is Node2D and is_instance_valid(d):
				_decorations_cache.append(d as Node2D)
```

Rationale: the current implementation moved decoration scans out of the hot fire path, but it replaced them with per-weapon subscriptions to `SceneTree.node_added` and `node_removed`. In a bullet-heavy arena, every projectile, VFX node, pickup, and transient helper now fans out to every active weapon instance and marks its cache dirty. That is a bad trade once combat density rises. Decoration cache ownership should live in one shared query service, not in N weapons listening to all tree mutations.

##### 6. Arena decoration pooling still depends on implicit child order

Category: Robustness, Readability, Correctness  
File: `scripts/rooms/arena_room_decorator.gd`  
Line: 188  
Crash Risk: Yes  
Perf Risk: No

Original snippet:

```gdscript
var sprite := body.get_child(0) as Sprite2D
...
var shape_node := body.get_child(1) as CollisionShape2D
...
var shadow_sprite := body.get_child(2) as Sprite2D
```

Suggested snippet:

```gdscript
var sprite := body.get_node_or_null("Sprite") as Sprite2D
var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
var shadow_sprite := body.get_node_or_null("ShadowSprite") as Sprite2D
if not sprite or not shape_node or not shadow_sprite:
	push_warning("[ArenaRoomDecorator] Invalid pooled decoration node contract")
	return
```

Rationale: `_create_sprite_pool()` currently constructs the nodes in the expected order, but the contract is implicit and reused in `_remove_decoration()` and `_spawn_pool_decoration()`. Any later insertion of another child, or a refactor that names/reorders children for debugging or tooling, will silently retarget the wrong node and can turn into null casts or invalid-shape access. Pooling code should be explicit about named children because it is effectively infrastructure.

#### Quick Wins

- Add a `load_settings()` smoke test that covers windowed -> fullscreen -> windowed transitions through `SettingsManager` and the options menu path.
- Add a small assertion helper for content-driven UIs (`answers.size() >= 3`, `choices.size() >= 3`) so malformed event data degrades gracefully instead of exploding button setup.
- Replace direct `get_tree().get_nodes_in_group("enemy")` calls in boss-specific scripts with `EnemyQueryCache` or a typed helper unless there is a deliberate reason to bypass the shared cache.
- Name pooled nodes at creation time in `arena_room_decorator.gd` so future scene-tooling or debug children cannot break the contract accidentally.

### MMC Nightly Review - 2026-04-12

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-12.md`

</details>

#### Overall Assessment

The requested Godot 4.6.1 review surface is still large, but the highest risk is no longer in the previously flagged Steam queueing, `arena_main.gd` burst-cap logic, or live-run achievement thresholds. I mapped 285 `.gd` files in scope across `scripts`, with scene verification for `scenes/ui` and `scenes/vfx`: `enemies` 99, `weapons` 44, `rooms` 29, `upgrades` 29, `ui` 19, `core` 17, `passives` 12, `characters` 9, `components` 7, `vfx` 6, `pickups` 5, `npcs` 4, `systems` 2, plus `arena_main.gd`, `main.gd`, and `tools/headless_test.gd`. The dominant inheritance layers are `EnemyBase` (65 scripts), `WeaponBase` (24), `State` (19), `Control` (14), and `WaveArenaMain` (9). There are still no `.gd` files directly under `scenes/ui` or `scenes/vfx`; those scenes reference controller/VFX scripts under `scripts/ui` and `scripts/vfx`.

The codebase is generally readable and increasingly modular, but three cross-cutting issues remain worth prioritizing: `ScreenShakeSystem` still owns global time dilation by brute force, `WaveArenaMain` has no enemy population ceiling at all, and `options_menu_controller.gd` has drifted into a broken builder contract that makes the settings UI brittle to maintain. These are not content-script problems; they are shared-system problems that will keep leaking into future feature work unless they are normalized now.

Overall grade: solid codebase with medium shared-systems risk. Leaf gameplay scripts are mostly idiomatic GDScript; the remaining concerns are architecture, hot-path scaling, and UI composition discipline.

#### Prioritized Recommendations

1. Stop `ScreenShakeSystem` from treating `Engine.time_scale` as its private state. Preserve and restore prior scale or move freeze/slow control into a dedicated time-dilation owner.
2. Add a population cap to `WaveArenaMain` so all arena subclasses inherit bounded spawn behavior instead of relying on player DPS to protect performance.
3. Refactor `options_menu_controller.gd` so `_add_setting_row()` returns or exposes the right-hand content container it creates, instead of every caller bypassing that contract and mutating the outer row directly.

#### Detailed Feedback

The dependency map is structurally healthy in a few places. `scripts/core/enemy_query_cache.gd` is now keyed to `Engine.get_physics_frames()`, `scripts/arena_main.gd` now keeps a local `alive` counter and invalidates the cache after burst spawning, `scripts/weapons/weapon_base.gd` now actually uses `_snapshot_enemies()`, and `scripts/core/achievement_tracker.gd` now merges persisted totals with `RunManager` state. Those fixes materially reduced repeated findings from the last three nightly runs. The remaining issues below are the ones that still look real after re-reading the current source.

##### 1. `ScreenShakeSystem` still clobbers the global engine time scale

- Category: Correctness, Architecture
- File: `scripts/systems/screen_shake.gd`
- Line: 40-42, 45-51, 86-89
- Crash Risk: No
- Perf Risk: No
- Original snippet:

```gdscript
func hit_freeze(duration_ms: int = 80) -> void:
	_freeze_end_ms = Time.get_ticks_msec() + duration_ms
	Engine.time_scale = 0.05

func _process(_delta: float) -> void:
	...
	if Engine.time_scale < 1.0 and now >= _freeze_end_ms and now >= _death_slow_end_ms:
		Engine.time_scale = 1.0

func _on_player_died_slow() -> void:
	shake(0.7)
	_death_slow_end_ms = Time.get_ticks_msec() + 1200
	Engine.time_scale = 0.12
```

- Suggested snippet:

```gdscript
var _owned_time_scale: bool = false
var _previous_time_scale: float = 1.0

func hit_freeze(duration_ms: int = 80) -> void:
	_freeze_end_ms = Time.get_ticks_msec() + duration_ms
	if not _owned_time_scale:
		_previous_time_scale = Engine.time_scale
		_owned_time_scale = true
	Engine.time_scale = minf(Engine.time_scale, 0.05)

func _process(_delta: float) -> void:
	...
	if _owned_time_scale and now >= _freeze_end_ms and now >= _death_slow_end_ms:
		Engine.time_scale = _previous_time_scale
		_owned_time_scale = false
```

- Rationale: this autoload currently assumes it is the only system allowed to slow time, then hard-resets the whole engine back to `1.0`. That is fine only until some boss script, cutscene, or future accessibility feature introduces another legitimate slow-motion owner. At that point `ScreenShakeSystem` becomes a hidden global race condition. This is a correctness problem more than a style problem, because the reset path silently overwrites outside state.

##### 2. `WaveArenaMain` has no spawn ceiling, so every subclass inherits unbounded enemy growth

- Category: Performance, Architecture
- File: `scripts/rooms/wave_arena_main.gd`
- Line: 208-219
- Crash Risk: No
- Perf Risk: Yes
- Original snippet:

```gdscript
if _spawn_timer >= current_interval:
	_spawn_timer = 0.0
	_spawn_enemy(progress)

func _spawn_enemy(_progress: float) -> void:
	var scenes := _get_enemy_scenes()
	if scenes.is_empty():
		return
	...
	var enemy: Node = scene.instantiate()
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()
```

- Suggested snippet:

```gdscript
func _get_max_enemies() -> int:
	return 45

func _spawn_enemy(_progress: float) -> void:
	var max_enemies := _get_max_enemies()
	if max_enemies > 0 and EnemyQueryCache.get_enemies().size() >= max_enemies:
		return
	var scenes := _get_enemy_scenes()
	if scenes.is_empty():
		return
	...
	var enemy: Node = scene.instantiate()
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()
	EnemyQueryCache.invalidate()
```

- Rationale: unlike `arena_main.gd`, the shared wave-arena base never bounds population. That means long or low-DPS runs can accumulate enemies indefinitely, and every downstream group-scan-based system pays for it: targeting, status queries, ally logic, and any direct `get_nodes_in_group("enemy")` callers. Because this lives in the base class, the perf risk fans out across every `WaveArenaMain` biome at once.

##### 3. `OptionsMenu` builds a right-hand content container, then every caller bypasses it

- Category: Readability, Maintainability
- File: `scripts/ui/options_menu_controller.gd`
- Line: 326-369, 377-447, 488-504, 978-995
- Crash Risk: No
- Perf Risk: Low
- Original snippet:

```gdscript
func _add_setting_row(vbox: VBoxContainer, label_text: String, sub_text: String) -> void:
	var row := HBoxContainer.new()
	...
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	vbox.add_child(row)

var master_row := vbox.get_child(vbox.get_child_count() - 1)
master_row.add_child(_master_slider)
...
vbox.get_child(vbox.get_child_count() - 1).add_child(_resolution_btn)
```

- Suggested snippet:

```gdscript
func _add_setting_row(vbox: VBoxContainer, label_text: String, sub_text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	...
	var right := HBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 8)
	row.add_child(right)
	vbox.add_child(row)
	return right

var master_right := _add_setting_row(vbox, "MASTER VOLUME", "GLOBAL_AMPLITUDE_COEFFICIENT")
master_right.add_child(_master_slider)
master_right.add_child(master_pct)
```

- Rationale: the helper explicitly creates a right-side layout bucket, but all the call sites mutate the outer `row` instead of the `right` container. That means the code is already lying about its own UI contract. It may still render "well enough" today because `row` is also an `HBoxContainer`, but the empty `right` child and repeated `get_child(get_child_count() - 1)` pattern make the menu much more fragile than it needs to be, especially if someone later adjusts spacing, stretch ratios, or inserts extra helper nodes.

#### Quick Wins

- Close or narrow MMC task `60fcf083-807a-4594-8ec0-5bd49b8a79a9`: the 2026-04-11 `weapon_base.gd` dead-snapshot finding is no longer current.
- Close or narrow MMC task `b174962c-1ebe-47ae-8665-c24e966ab9ab`: the 2026-04-11 live-run lifetime achievement bug was not re-raised in the current source.
- If the options menu is touched next, make `_add_setting_row()` return the right-hand container before adding any new settings; that cleanup is safest while the file is already open.

### MMC Nightly Review — 2026-04-07

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-07.md`

</details>

#### Overall Assessment

Mapped 258 `.gd` files across `scripts`, `scenes/ui`, and `scenes/vfx`. The codebase is structurally better than its size suggests: most VFX scripts are short and disposable, UI controllers are readable, and shared autoload usage is consistent around `EventBus`, `RunManager`, `MetaProgression`, and `EnemyQueryCache`.

The main risk cluster is still transition-state integrity, not raw gameplay math. Fresh arena entry, inter-arena persistence, and restore paths are handled in several places, and those paths still drift. That shows up as stale run state, lost XP, and upgrade progression skew after scene changes. The next-biggest issue is small feature code bypassing established ownership boundaries, such as NPC buffs reaching for a nonexistent `CharacterStats` child instead of the `CharacterController.stats` property.

Validation note: a headless run with `J:\Godot\Godot_v4.6.1-stable_win64_console.exe --headless --path ... --quit` on 2026-04-07 timed out after 30 seconds and crashed with signal `11`, so this review is source-driven rather than runtime-verified.

#### Prioritized Recommendations

1. Fix wave-arena run startup and XP handoff first. Those bugs corrupt run stats, economy flags, and progression across multiple arena families.
2. Make restore deterministic by treating XP and upgrade-derived bookkeeping as full state, not partial state.
3. Remove feature drift in small systems by routing all player stat mutations through `CharacterController.stats`.
4. Rework secret-room placement so generator invariants are enforced after every mutation, not just before `SECRET` insertion.
5. Collapse duplicated boss-complete logic in the wave arena subclasses into a shared helper once the persistence bugs are fixed.

#### Detailed Feedback

##### 1. Wave arenas never start a fresh `RunManager` session on direct entry

Category: Correctness, State Management  
File: `scripts/rooms/wave_arena_main.gd`  
Line: 75  
Crash Risk: Medium  
Perf Risk: None

Original snippet:

```gdscript
func _ready() -> void:
	if GameManager:
		GameManager.game_mode = "campaign"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	_apply_character_data()
	_setup_upgrade_manager()
	if RunManager and (RunManager.debug_weapon_slots.size() > 0 or RunManager.debug_powerups.size() > 0):
		RunManager.apply_debug_overrides(player, _upgrade_manager)
	_setup_xp_manager()
	_setup_magnet()
	var is_arena_transition := RunManager != null and RunManager.is_arena_transition
	if not is_arena_transition and player is CharacterController:
		MetaProgression.apply_meta_bonuses(player as CharacterController)
```

Suggested snippet:

```gdscript
func _ready() -> void:
	var is_arena_transition := RunManager != null and RunManager.is_arena_transition
	if RunManager and not is_arena_transition:
		RunManager.start_run()
	if GameManager:
		GameManager.game_mode = "campaign"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	_apply_character_data()
	_setup_upgrade_manager()
	_setup_xp_manager()
	_setup_magnet()
	if not is_arena_transition and player is CharacterController:
		MetaProgression.apply_meta_bonuses(player as CharacterController)
```

Rationale: `WaveArenaMain` restores transition state, applies meta bonuses, and later calls `RunManager.end_run()` and `RunManager.complete_arena()`, but it never initializes a fresh run on non-transition entry. That means direct biome starts and retries can inherit stale autoload state such as timers, selected-character bookkeeping, `golden_parachute_active`, and cumulative counters from the previous run. This is the highest-priority correctness issue in the arena stack.

##### 2. Boss-finished wave arenas still discard XP before scene transition

Category: Correctness, Progression  
File: `scripts/rooms/server_room_main.gd`  
Line: 84  
Crash Risk: Low  
Perf Risk: None

Original snippet:

```gdscript
func _on_boss_died() -> void:
	_wave_active = false
	if RunManager:
		RunManager.bosses_killed += 1
		RunManager.save_player_state(player)
```

Suggested snippet:

```gdscript
func _on_boss_died() -> void:
	_wave_active = false
	if RunManager:
		RunManager.bosses_killed += 1
		RunManager.save_player_state(player)
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
```

Rationale: the shared base only snapshots HP and weapons on completion, and boss-driven subclasses such as `server_room_main.gd`, `server_biome_arena_main.gd`, `cloud_arena_main.gd`, and `ceo_arena_main.gd` still repeat that incomplete save path. Successful arena clears can therefore lose both level progress and partial XP at the handoff point, even before restore logic gets a chance to run.

##### 3. `ArenaBootstrap` drops valid level-1 partial XP on restore

Category: Correctness, Persistence  
File: `scripts/core/arena_bootstrap.gd`  
Line: 121  
Crash Risk: Low  
Perf Risk: None

Original snippet:

```gdscript
if xp_manager and RunManager.xp_level > 1:
	xp_manager.current_level = RunManager.xp_level
	xp_manager.current_xp = RunManager.xp_current
	xp_manager._recalc_xp_needed()
	xp_manager._emit_xp_changed()
```

Suggested snippet:

```gdscript
if xp_manager:
	xp_manager.current_level = RunManager.xp_level
	xp_manager.current_xp = RunManager.xp_current
	xp_manager._recalc_xp_needed()
	xp_manager._emit_xp_changed()
```

Rationale: `xp_level == 1` is still a valid restore state when the player has partial XP but has not leveled yet. The current guard drops that progress entirely. This compounds the wave-arena save bug and also means the restore code is semantically wrong even after the save path is fixed.

##### 4. Restored upgrades rebuild stats but not the systems derived from those upgrades

Category: Architecture, Correctness  
File: `scripts/upgrades/upgrade_manager.gd`  
Line: 676  
Crash Risk: Low  
Perf Risk: Low

Original snippet:

```gdscript
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
	for uid in upgrade_ids:
		var found := false
		for ud: UpgradeData in _upgrade_pool:
			if ud.upgrade_id == uid:
				_collected.append(ud)
				_stack_counts[uid] = _stack_counts.get(uid, 0) + 1
				var tag_key := ud.primary_tag
				_tag_counts[tag_key] = _tag_counts.get(tag_key, 0) + 1
				_apply_upgrade(ud)
				found = true
				break
		if not found:
			for ud: UpgradeData in _unique_pool:
				if ud.upgrade_id == uid:
					_collected.append(ud)
					_stack_counts[uid] = _stack_counts.get(uid, 0) + 1
					_unique_offered[uid] = true
					_apply_upgrade(ud)
					break
	_check_synergies()
```

Suggested snippet:

```gdscript
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
	for uid in upgrade_ids:
		var restored: UpgradeData = find_upgrade_by_id(uid)
		if restored == null:
			continue
		_collected.append(restored)
		_stack_counts[uid] = _stack_counts.get(uid, 0) + 1
		_tag_counts[restored.primary_tag] = _tag_counts.get(restored.primary_tag, 0) + 1
		_total_upgrade_count += 1
		if int(restored.primary_tag) in _preferred_tags:
			_preferred_upgrade_count += 1
		if restored.rarity == UpgradeData.Rarity.COMMON:
			_common_streak += 1
		else:
			_common_streak = 0
		if restored.rarity == UpgradeData.Rarity.UNIQUE:
			_unique_offered[uid] = true
		_apply_upgrade(restored)
	_check_synergies()
	_check_dual_tag_synergies()
```

Rationale: the restore path reapplies raw effects, but it does not reconstruct the bookkeeping that drives pity weighting, preferred-tag unlock chance, or dual-tag capstone queueing. After an arena transition, the build's visible stats and its hidden offer logic diverge. That is an architecture bug because the system restores a subset of state while pretending the full upgrade graph is intact.

##### 5. Kiosk stat buffs still target a node that the player scene does not own

Category: Correctness, Readability  
File: `scripts/npcs/kiosk_npc.gd`  
Line: 186  
Crash Risk: Low  
Perf Risk: None

Original snippet:

```gdscript
func _apply_koffein(player: Node) -> void:
	var stats: Node = player.get_node_or_null("CharacterStats")
	if not stats:
		return
	var original_speed: float = stats.move_speed
	stats.move_speed = original_speed * 1.5

func _apply_pille(player: Node) -> void:
	var stats: Node = player.get_node_or_null("CharacterStats")
	if not stats:
		return
	stats.damage_multiplier *= 1.4
```

Suggested snippet:

```gdscript
func _get_player_stats(player: Node) -> CharacterStats:
	if player is CharacterController:
		return (player as CharacterController).stats
	return null

func _apply_koffein(player: Node) -> void:
	var stats := _get_player_stats(player)
	if stats == null:
		return
	var original_speed: float = stats.move_speed
	stats.move_speed = original_speed * 1.5

func _apply_pille(player: Node) -> void:
	var stats := _get_player_stats(player)
	if stats == null:
		return
	stats.damage_multiplier *= 1.4
```

Rationale: `CharacterController` owns `stats` as a property and creates `CharacterStats` dynamically; it does not expose a persistent child node named `"CharacterStats"`. The two purchasable buffs therefore no-op on the current player scene. This is exactly the kind of local feature drift that accumulates when systems bypass the project’s existing ownership model.

##### 6. Secret-room insertion bypasses the generator’s own spacing rule

Category: Correctness, Content Generation  
File: `scripts/rooms/dungeon_generator.gd`  
Line: 33  
Crash Risk: None  
Perf Risk: None

Original snippet:

```gdscript
_validate_no_adjacent_specials(rooms)

### SECRET: 20% Chance, einmal pro Biom. Nur in mittleren Räumen (nicht Start/Boss).
if randf() < 0.20:
	_place_guaranteed(rooms, RoomType.SECRET, range(2, size - 2))
```

Suggested snippet:

```gdscript
### SECRET: 20% Chance, einmal pro Biom. Nur in mittleren Räumen (nicht Start/Boss).
if randf() < 0.20:
	_place_guaranteed(rooms, RoomType.SECRET, range(2, size - 2))

_validate_no_adjacent_specials(rooms)
```

Rationale: the code validates adjacency and then mutates the room list again. That means a `SECRET` room can still land adjacent to `SHOP`, `REST`, `EVENT`, or `ELITE`, which violates the generator invariant described by the function names and comments. The same design smell appears in `generate_run_map()`, where a combat node is swapped to `SECRET` without a second validation pass.

#### Quick Wins

- `scripts/main.gd:398` is still passing `null` into `ArenaBootstrap.restore_player_state(...)`; switching that to `_xp_manager` is a one-line fix and is already worth doing even before broader persistence cleanup.
- `scripts/rooms/wave_arena_main.gd:299-302` saves only `xp_level` on death; persisting `xp_current` at the same point removes another silent progress loss edge case.
- `scripts/rooms/dungeon_generator.gd` can preserve its current API by simply moving the validation pass after `SECRET` insertion before attempting a larger generator redesign.
- `scripts/npcs/kiosk_npc.gd` should centralize stat lookup behind a helper so future consumables cannot accidentally reintroduce the same node-path assumption.

### MMC Nightly Review — 2026-04-09

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-09.md`

</details>

#### Overall Assessment

- Scope mapped: `268` `.gd` files in the requested review surface. Distribution: `enemies 85`, `weapons 43`, `upgrades 29`, `rooms 27`, `ui 19`, `core 17`, `vfx 6`, plus smaller supporting buckets. There are no `.gd` files directly under `scenes/ui` or `scenes/vfx`; the behavior for those scenes lives under `scripts/ui` and `scripts/vfx`.
- Cross-cutting dependency map: `EventBus`, `RunManager`, `MetaProgression`, `EnemyQueryCache`, `SettingsManager`, `MusicManager`, and `SteamManager` are the main shared services. The hottest runtime paths are arena orchestration in [`scripts/arena_main.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/arena_main.gd), room-specific wave controllers, and the enemy/weapon loops that consume `EnemyQueryCache`.
- Overall quality is decent for a fast-moving Godot roguelite: most scripts are idiomatic GDScript, responsibilities are mostly clear, and the scene-local UI/VFX code is readable. The main risks are still in cross-system orchestration, especially cached global state, async signal timing, and a few brittle scene-structure assumptions.
- Highest-confidence findings this run are:
  1. the fullscreen option in the options menu is currently unreachable through `SettingsManager`
  2. the Steam leaderboard upload path still has a correctness bug, but now because the callback is connected after `find_or_create_leaderboard()`
  3. the Steam leaderboard handle resolver still assumes callback order
  4. `arena_main.gd` can overshoot its enemy cap because it reuses the same `EnemyQueryCache` snapshot inside the same spawn burst
  5. `arena_room_decorator.gd` has a brittle pooled-node contract based on raw child indices
- Validation note: I reran a headless Godot pass on `2026-04-09` with `J:\Godot\Godot_v4.6.1-stable_win64_console.exe --headless --path . --quit-after 1 --disable-render-loop`. It timed out after 25s and crashed with signal `11`, so this review is source-driven rather than runtime-verified.

#### Prioritized Recommendations

1. Fix the resolution/fullscreen contract first. It is a user-facing settings bug in a core menu path and the public API currently cannot represent the UI's "fullscreen" choice.
2. Repair the Steam leaderboard pipeline as one unit. `MetaProgression` and `SteamManager` now fail in two different ways: cached handles can miss uploads entirely, and concurrent lookups still rely on callback ordering.
3. Harden `arena_main.gd` against same-frame cache reuse. The spawn cap logic is currently optimistic and can leak extra enemies exactly when the frame is already hot.
4. Replace pooled decoration child indexing with named node references or a dedicated pooled decoration scene contract. It is readable today only because the implicit child order is still intact.
5. Keep the quick wins small: cache scene references where the same lookup repeats in `_process()`, and pool or preconfigure impact VFX rather than building particle nodes from scratch on every hit.

#### Detailed Feedback

##### Codebase Map

- `core/`: service layer and global state. `MetaProgression`, `RunManager`, `SettingsManager`, `SteamManager`, `EnemyQueryCache`, `EventBus`, and `MusicManager` are the main coupling points.
- `rooms/` + `arena_main.gd`: run orchestration, spawn pacing, room transitions, biome-specific arena rules. This is the highest leverage place for correctness and perf regressions.
- `enemies/` + `weapons/`: mostly scene-local behavior, but they depend heavily on `EnemyQueryCache`, status systems, and autoload-driven signals.
- `ui/`: mostly self-contained builders/controllers. The main logic bug in this layer tonight is the resolution/fullscreen handoff, not rendering code.
- `vfx/`: small, readable scripts with one notable allocation-heavy impact pattern, but no blocking correctness issues found there tonight.

##### 1. Fullscreen option is unreachable through SettingsManager

- Category: UI correctness
- File: [`scripts/core/settings_manager.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/core/settings_manager.gd):119 and [`scripts/ui/options_menu_controller.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/ui/options_menu_controller.gd):379
- Crash risk: none
- Perf risk: none
- Original snippet:

```gdscript
func set_resolution(index: int) -> void:
	_resolution_index = clampi(index, 0, RESOLUTIONS.size() - 1)
	_apply_resolution()
	save_settings()
```

```gdscript
for r: Vector2i in SettingsManager.RESOLUTIONS:
	_resolution_btn.add_item("%d x %d" % [r.x, r.y])
_resolution_btn.add_item("Vollbild")
```

- Suggested snippet:

```gdscript
func set_resolution(index: int) -> void:
	_resolution_index = clampi(index, 0, RESOLUTIONS.size())
	_apply_resolution()
	save_settings()
```

```gdscript
_resolution_index = clampi(
	int(cfg.get_value("settings", "resolution_index", 0)),
	0,
	RESOLUTIONS.size()
)
```

- Rationale: the UI exposes a fifth entry, `"Vollbild"`, but the public setter clamps everything down to `0..RESOLUTIONS.size() - 1`. That makes `_apply_resolution()`'s fullscreen branch dead code for any normal menu path, and saved fullscreen selections are also clamped away on load. This is a pure correctness bug in a common user flow.

##### 2. Cached leaderboard handles can still skip uploads entirely

- Category: core correctness
- File: [`scripts/core/meta_progression.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/core/meta_progression.gd):805
- Crash risk: none
- Perf risk: low
- Original snippet:

```gdscript
func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
	var _done := [false]
	SteamManager.leaderboard_ready.connect(func(lbname: String, _h: int) -> void:
		if lbname != board_name or _done[0]:
			return
		_done[0] = true
		SteamManager.upload_leaderboard_score(board_name, score)
	)
```

- Suggested snippet:

```gdscript
func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	var on_ready: Callable
	on_ready = func(lbname: String, _h: int) -> void:
		if lbname != board_name:
			return
		if SteamManager.leaderboard_ready.is_connected(on_ready):
			SteamManager.leaderboard_ready.disconnect(on_ready)
		SteamManager.upload_leaderboard_score(board_name, score)

	SteamManager.leaderboard_ready.connect(on_ready)
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
```

- Rationale: `SteamManager.find_or_create_leaderboard()` emits `leaderboard_ready` synchronously when the handle is already cached. Because the connection happens after that call, later uploads in the same session can miss the signal entirely and never upload. The previous one-shot bug is gone, but the new order-of-operations bug is still a silent data-loss path.

##### 3. SteamManager still assumes leaderboard callbacks arrive in request order

- Category: architecture / correctness
- File: [`scripts/core/steam_manager.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/core/steam_manager.gd):153 and :176
- Crash risk: none
- Perf risk: low
- Original snippet:

```gdscript
func find_or_create_leaderboard(lb_name: String, sort_method: int = 2, display_type: int = 1) -> void:
	if lb_name in _leaderboard_handles:
		leaderboard_ready.emit(lb_name, _leaderboard_handles[lb_name])
		return
	_pending_leaderboard_names.append(lb_name)
	steam.call("findOrCreateLeaderboard", lb_name, sort_method, display_type)

func _on_leaderboard_found(lb_handle: int, found: int) -> void:
	for name_key in _pending_leaderboard_names:
		if not (name_key in _leaderboard_handles):
			_leaderboard_handles[name_key] = lb_handle
			_pending_leaderboard_names.erase(name_key)
			leaderboard_ready.emit(name_key, lb_handle)
			return
```

- Suggested snippet:

```gdscript
var _leaderboard_request_queue: Array[Dictionary] = []
var _leaderboard_lookup_in_flight: bool = false

func find_or_create_leaderboard(lb_name: String, sort_method: int = 2, display_type: int = 1) -> void:
	if not is_available:
		return
	if lb_name in _leaderboard_handles:
		leaderboard_ready.emit(lb_name, _leaderboard_handles[lb_name])
		return
	_leaderboard_request_queue.append({
		"name": lb_name,
		"sort": sort_method,
		"display": display_type,
	})
	_start_next_leaderboard_lookup()

func _start_next_leaderboard_lookup() -> void:
	if _leaderboard_lookup_in_flight or _leaderboard_request_queue.is_empty():
		return
	var request := _leaderboard_request_queue[0]
	_leaderboard_lookup_in_flight = true
	Engine.get_singleton("Steam").call(
		"findOrCreateLeaderboard",
		request["name"],
		request["sort"],
		request["display"]
	)

func _on_leaderboard_found(lb_handle: int, found: int) -> void:
	_leaderboard_lookup_in_flight = false
	if found == 0 or _leaderboard_request_queue.is_empty():
		_start_next_leaderboard_lookup()
		return
	var request := _leaderboard_request_queue.pop_front()
	_leaderboard_handles[request["name"]] = lb_handle
	leaderboard_ready.emit(request["name"], lb_handle)
	_start_next_leaderboard_lookup()
```

- Rationale: the current implementation only works if Steam resolves requests strictly FIFO. `MetaProgression.submit_highscores_to_steam()` can queue several boards back-to-back, so any out-of-order callback will map the wrong handle to the wrong board name and poison later uploads. This is not a crash risk, but it is a subtle data integrity risk in the stats pipeline.

##### 4. arena_main can overshoot the configured enemy cap during burst spawns

- Category: gameplay correctness / performance
- File: [`scripts/arena_main.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/arena_main.gd):312
- Crash risk: none
- Perf risk: high
- Original snippet:

```gdscript
var max_e := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
for i in range(wave_size):
	if EnemyQueryCache.get_enemies().size() >= max_e:
		break
	var type_name: String = types.pick_random()
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		continue
	var enemy: Node = scene.instantiate()
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()
```

- Suggested snippet:

```gdscript
var max_e := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
var current_enemy_count := EnemyQueryCache.get_enemies().size()
for i in range(wave_size):
	if current_enemy_count >= max_e:
		break
	var type_name: String = types.pick_random()
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		continue
	var enemy: Node = scene.instantiate()
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()
	current_enemy_count += 1
EnemyQueryCache.invalidate()
```

- Rationale: `EnemyQueryCache` is frame-cached. Inside this loop, repeated calls return the same pre-spawn snapshot, so one heavy burst can spawn past `MAX_ENEMIES` by the remaining `wave_size`. That makes spikes worse exactly when the arena is already on its hottest frame. This should be treated as both a correctness bug and a perf-risk multiplier.

##### 5. arena_room_decorator depends on raw child order in pooled bodies

- Category: architecture / maintainability
- File: [`scripts/rooms/arena_room_decorator.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/rooms/arena_room_decorator.gd):147
- Crash risk: medium
- Perf risk: low
- Original snippet:

```gdscript
func _remove_decoration(slot_key: Vector2i) -> void:
	if slot_key in active_decorations:
		var body: StaticBody2D = active_decorations[slot_key]
		body.visible = false
		(body.get_child(0) as Sprite2D).texture = null
		(body.get_child(1) as CollisionShape2D).disabled = true
		_decoration_sprite_pool.append(body)

func _spawn_pool_decoration(slot_key: Vector2i, spawn_pos: Vector2, texture: Texture2D) -> void:
	var body: StaticBody2D = _decoration_sprite_pool.pop_back()
	var sprite := body.get_child(0) as Sprite2D
	var shape_node := body.get_child(1) as CollisionShape2D
	var shadow_sprite := body.get_child(2) as Sprite2D
```

- Suggested snippet:

```gdscript
func _get_pool_parts(body: StaticBody2D) -> Dictionary:
	return {
		"sprite": body.get_node_or_null("Sprite2D") as Sprite2D,
		"shape": body.get_node_or_null("CollisionShape2D") as CollisionShape2D,
		"shadow": body.get_node_or_null("ShadowSprite") as Sprite2D,
	}

func _remove_decoration(slot_key: Vector2i) -> void:
	if not (slot_key in active_decorations):
		return
	var body: StaticBody2D = active_decorations[slot_key]
	var parts := _get_pool_parts(body)
	if parts["sprite"]:
		(parts["sprite"] as Sprite2D).texture = null
	if parts["shape"]:
		(parts["shape"] as CollisionShape2D).disabled = true
	body.visible = false
	_decoration_sprite_pool.append(body)
```

- Rationale: this pool works only while the pooled `StaticBody2D` children remain in the exact implicit order `sprite -> collision -> shadow`. That is easy to break during scene edits and it will fail as a runtime null/property error, not as an editor-visible contract violation. Named nodes or a dedicated pooled scene script would make the dependency explicit.

#### Quick Wins

- [`scripts/vfx/impact_vfx.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/vfx/impact_vfx.gd):14 creates a fresh `CPUParticles2D` node on every impact. In dense fights this is pure allocation churn; a prebuilt particle child or tiny pool would reduce transient node pressure.
- [`scripts/rooms/ceo_floor.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/rooms/ceo_floor.gd):106, [`scripts/rooms/fleshtek_floor.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/rooms/fleshtek_floor.gd):55, [`scripts/rooms/infinite_floor.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/rooms/infinite_floor.gd):94, and similar floor scripts still do a `get_nodes_in_group("player")` probe inside `_process()` until the player is found. It is minor, but it is easy cleanup and removes unnecessary tree walks in always-on world scripts.
- [`scripts/core/meta_progression.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/core/meta_progression.gd) and [`scripts/core/steam_manager.gd`](C:/Users/matth/OneDrive/Dokumente/GitHub/MMC/meat-machine-cycle/scripts/core/steam_manager.gd) should be reviewed together from now on. The bugs are no longer isolated to one script; the whole leaderboard request/upload handshake is the unit that needs testing.

### MMC Nightly Review — 2026-04-11

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-11.md`

</details>

#### Overall Assessment

The reviewed Godot 4.6.1 GDScript surface is broad and increasingly modular, but the current risk is concentrated in shared runtime systems rather than content scripts. I mapped 285 `.gd` files in scope: `enemies` 99, `weapons` 44, `rooms` 29, `upgrades` 29, `ui` 19, `core` 17, `passives` 12, `characters` 9, `components` 7, `vfx` 6, `pickups` 5, `npcs` 4, `systems` 2, plus `arena_main.gd`, `main.gd`, and `tools/headless_test.gd`. There are still no `.gd` files directly under `scenes/ui` or `scenes/vfx`.

The good news is that some previously flagged problems are no longer current: fullscreen resolution handling is now wired through `SettingsManager`, the options menu refresh path matches it, `meta_progression.gd` now connects leaderboard listeners before requesting handles, and `arena_room_decorator.gd` no longer depends on unnamed pooled children. The remaining issues are mostly cross-cutting correctness and performance regressions around cached world state, Steam leaderboard request orchestration, and run-lifetime bookkeeping.

Overall grade: solid gameplay codebase with medium architectural risk. Most leaf enemy and weapon scripts are readable and idiomatic for Godot 4, but a few shared systems still encode assumptions that will produce intermittent bugs under load rather than clean deterministic failures.

#### Prioritized Recommendations

1. Fix the arena spawn-cap logic in [`scripts/arena_main.gd`](../../../../.codex/worktrees/bd5d/MMC/meat-machine-cycle/scripts/arena_main.gd) so same-frame burst spawns cannot overshoot `MAX_ENEMIES`, and explicitly invalidate `EnemyQueryCache` after mutation-heavy spawn and cleanup paths.
2. Serialize Steam leaderboard lookup requests in [`scripts/core/steam_manager.gd`](../../../../.codex/worktrees/bd5d/MMC/meat-machine-cycle/scripts/core/steam_manager.gd) instead of assuming callback order. The current handle-assignment path is still fragile when multiple boards are queued together.
3. Stop rebuilding and then ignoring per-weapon enemy snapshots in [`scripts/weapons/weapon_base.gd`](../../../../.codex/worktrees/bd5d/MMC/meat-machine-cycle/scripts/weapons/weapon_base.gd). Either use the snapshot consistently or delete it.
4. Rework lifetime achievement checks in [`scripts/core/achievement_tracker.gd`](../../../../.codex/worktrees/bd5d/MMC/meat-machine-cycle/scripts/core/achievement_tracker.gd) to merge persisted totals with current-run counters, otherwise several thresholds only unlock after the run ends.
5. Treat low-risk structural drift in decorators and comments as cleanup only after the shared runtime issues above are closed.

#### Detailed Feedback

##### 1. Arena spawn cap can still overshoot in the same burst

- Category: Correctness, Performance Risk
- File: `scripts/arena_main.gd`
- Line: 283-337
- Crash Risk: No
- Perf Risk: Yes
- Original snippet:

```gdscript
func _spawn_enemy_wave() -> void:
	var alive := EnemyQueryCache.get_enemies().size()
	if alive >= MAX_ENEMIES:
		return
	...
	var max_e := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
	for i in range(wave_size):
		if EnemyQueryCache.get_enemies().size() >= max_e:
			break
		...
		room.add_child(enemy)
		enemy.global_position = _get_spawn_position()
```

- Suggested snippet:

```gdscript
func _spawn_enemy_wave() -> void:
	var alive := EnemyQueryCache.get_enemies().size()
	var max_e := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
	if alive >= max_e:
		return
	...
	for i in range(wave_size):
		if alive >= max_e:
			break
		...
		room.add_child(enemy)
		enemy.global_position = _get_spawn_position()
		alive += 1
	EnemyQueryCache.invalidate()
```

- Rationale: `EnemyQueryCache` is frame-stable, so every `EnemyQueryCache.get_enemies().size()` call inside the same burst sees the same pre-spawn snapshot. That means the loop can add several enemies past the configured cap in one `_process()` tick. This is the same root family as the existing cache invalidation task, but the current code path is still directly user-visible in endless and late-wave pacing.

##### 2. Steam leaderboard handle assignment still depends on callback ordering

- Category: Correctness, Architecture
- File: `scripts/core/steam_manager.gd`
- Line: 143-186
- Crash Risk: No
- Perf Risk: No
- Original snippet:

```gdscript
var _pending_leaderboard_names: Array[String] = []
...
_pending_leaderboard_names.append(lb_name)
steam.call("findOrCreateLeaderboard", lb_name, sort_method, display_type)
...
for name_key in _pending_leaderboard_names:
	if not (name_key in _leaderboard_handles):
		_leaderboard_handles[name_key] = lb_handle
		_pending_leaderboard_names.erase(name_key)
		leaderboard_ready.emit(name_key, lb_handle)
		return
```

- Suggested snippet:

```gdscript
var _queued_leaderboard_requests: Array[Dictionary] = []
var _active_leaderboard_request: Dictionary = {}

func find_or_create_leaderboard(lb_name: String, sort_method: int = 2, display_type: int = 1) -> void:
	if not is_available:
		return
	if lb_name in _leaderboard_handles:
		leaderboard_ready.emit(lb_name, _leaderboard_handles[lb_name])
		return
	_queued_leaderboard_requests.append({
		"name": lb_name,
		"sort_method": sort_method,
		"display_type": display_type,
	})
	_dispatch_next_leaderboard_request()

func _dispatch_next_leaderboard_request() -> void:
	if not _active_leaderboard_request.is_empty() or _queued_leaderboard_requests.is_empty():
		return
	_active_leaderboard_request = _queued_leaderboard_requests.pop_front()
	Engine.get_singleton("Steam").call(
		"findOrCreateLeaderboard",
		_active_leaderboard_request["name"],
		_active_leaderboard_request["sort_method"],
		_active_leaderboard_request["display_type"]
	)
```

- Rationale: the current implementation still infers leaderboard identity from request order, not from an explicit active request. That is fine only if Steam always resolves strictly FIFO and never collapses, retries, or delays one request. If multiple boards are queued in one run, the wrong handle can be cached under the wrong name and later uploads silently land on the wrong board.

##### 3. `weapon_base.gd` rebuilds an enemy snapshot every physics frame and then ignores it

- Category: Performance, Architecture
- File: `scripts/weapons/weapon_base.gd`
- Line: 26-37, 143-157, 223-258
- Crash Risk: No
- Perf Risk: Yes
- Original snippet:

```gdscript
var _enemies_snapshot_cache: Array[Node2D] = []

func _physics_process(_delta: float) -> void:
	_enemies_snapshot_cache.clear()
	for e: Node in EnemyQueryCache.get_enemies():
		if is_instance_valid(e) and e is Node2D:
			_enemies_snapshot_cache.append(e as Node2D)
...
func _find_nearest_enemy() -> Node2D:
	var enemies := EnemyQueryCache.get_enemies()
...
func _get_enemies_in_radius(radius: float, from_pos: Vector2 = Vector2.INF) -> Array[Node2D]:
	for e: Node in EnemyQueryCache.get_enemies():
...
func _get_enemies_in_cone(direction: Vector2, half_angle_rad: float, range_px: float) -> Array[Node2D]:
	for e: Node in EnemyQueryCache.get_enemies():
```

- Suggested snippet:

```gdscript
func _find_nearest_enemy() -> Node2D:
	var enemies := _snapshot_enemies()
	...

func _get_enemies_in_radius(radius: float, from_pos: Vector2 = Vector2.INF) -> Array[Node2D]:
	...
	for enemy: Node2D in _snapshot_enemies():
		if origin.distance_to(enemy.global_position) <= radius:
			result.append(enemy)

func _get_enemies_in_cone(direction: Vector2, half_angle_rad: float, range_px: float) -> Array[Node2D]:
	...
	for enemy: Node2D in _snapshot_enemies():
		var to_enemy := enemy.global_position - _owner_body.global_position
```

- Rationale: right now every active weapon pays to rebuild `_enemies_snapshot_cache` in `_physics_process()`, but the main query helpers still hit `EnemyQueryCache` directly. That creates extra per-weapon work without actually reducing later lookups. Under heavy combat, this adds fan-out across the highest-frequency weapon path for no gameplay benefit.

##### 4. Lifetime achievement checks are still using stale persisted totals during a live run

- Category: Correctness, UX
- File: `scripts/core/achievement_tracker.gd`
- Line: 142-169, 202-246
- Crash Risk: No
- Perf Risk: No
- Original snippet:

```gdscript
func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	unlock(&"erster_kill")
	_run_kills += 1
	...
	_check_total_kills()

func _check_total_kills() -> void:
	var kills := MetaProgression.total_kills_all_time
	...

func _check_boss_count() -> void:
	var bosses := MetaProgression.total_bosses_killed
	...

func _check_unique_upgrades() -> void:
	var count := MetaProgression.total_unique_upgrade_ids.size()
```

- Suggested snippet:

```gdscript
func _current_total_kills() -> int:
	return MetaProgression.total_kills_all_time + (RunManager.kills_this_run if RunManager else 0)

func _current_total_bosses() -> int:
	return MetaProgression.total_bosses_killed + (RunManager.bosses_killed if RunManager else 0)

func _current_unique_upgrade_count() -> int:
	var seen: Array[StringName] = MetaProgression.total_unique_upgrade_ids.duplicate()
	if RunManager:
		for uid in RunManager.applied_upgrade_ids:
			if not seen.has(uid):
				seen.append(uid)
	return seen.size()
```

- Rationale: `MetaProgression` only folds lifetime kill, boss, and unique-upgrade totals into persistent storage on `run_ended`, but `AchievementTracker` calls those checks during the run. As written, thresholds crossed mid-run do not unlock until after the run ends. That is inconsistent with the event-driven design already used for event rooms, where current-run state is merged explicitly.

##### 5. `ArenaRoomDecorator` still advertises a 2-slot tile layout but only fills one slot

- Category: Readability, Maintainability
- File: `scripts/rooms/arena_room_decorator.gd`
- Line: 37, 176-177
- Crash Risk: No
- Perf Risk: Low
- Original snippet:

```gdscript
#### Schluessel: Vector2i(tile_pos.x * 2 + sub_slot, tile_pos.y) — 2 Slots pro Tile
...
for sub in range(1):
	var slot_key := Vector2i(tile_pos.x * 2 + sub, tile_pos.y)
```

- Suggested snippet:

```gdscript
const SLOTS_PER_TILE: int = 1
...
#### Schluessel: Vector2i(tile_pos.x * SLOTS_PER_TILE + sub_slot, tile_pos.y)
for sub in range(SLOTS_PER_TILE):
	var slot_key := Vector2i(tile_pos.x * SLOTS_PER_TILE + sub, tile_pos.y)
```

- Rationale: this is no longer a runtime bug, but the comment and key math still encode a two-slot design while the implementation only spawns one slot. That kind of drift is exactly how pool logic regresses later. Keep the comment and multiplier aligned with the real contract.

#### Quick Wins

- `scripts/core/steam_manager.gd:176-179`: when `found == 0`, the failed request is not removed from pending state. Even before a fuller serialization refactor, dropping the active request on failure would avoid wedging later lookups behind a dead entry.
- `scripts/core/meta_progression.gd:186-190` and purchase helpers below it: `spend_coins()` saves immediately, and nearly every purchase path saves again right after mutating the unlocked state. That is safe but redundant, especially because every save also uploads to Steam Cloud when enabled.
- `scripts/weapons/weapon_base.gd:221-224`: `_snapshot_enemies()` currently exists only as dead abstraction. Once the helper actually becomes the read path, the intent of the file gets much clearer.

### MMC Nightly Review — 2026-04-13

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-13.md`

</details>

#### Overall Assessment

The requested Godot surface is currently centered in `scripts`: I mapped 285 `.gd` files across the gameplay stack, plus 10 `scenes/ui` scene files and 8 `scenes/vfx` scene files. `scenes/ui` and `scenes/vfx` do not currently host local `.gd` files; they reference scripts under `scripts/ui` and `scripts/vfx`.

Module split this run: enemies 99, weapons 44, rooms 29, upgrades 29, ui 19, core 17, characters 9, components 7, vfx 6, pickups 5, npcs 4, passives 12, systems 2, plus `arena_main.gd`, `main.gd`, and `tools/headless_test.gd`.

The codebase is in better shape than the earlier nightly snapshots: the fullscreen options regression is gone, the shared Steam leaderboard queue is now serialized, and `WaveArenaMain` has gained a population cap. The main remaining risks are shared-state ownership, hot-path query churn, and one restore-path progression bug that can silently skew run balance after arena transitions.

#### Prioritized Recommendations

1. Move time-dilation ownership out of `ScreenShakeSystem`, or at minimum make it restore only the exact scale it applied.
2. Stop rebuilding enemy and decoration query snapshots per weapon instance every physics frame.
3. Restore pity/progression counters in `UpgradeManager.restore_upgrades()` so arena transitions do not reset rarity weighting.
4. Invalidate `EnemyQueryCache` on enemy death/tree exit, not only on explicit spawn/cleanup paths.

#### Detailed Feedback

##### 1. `ScreenShakeSystem` still clobbers global `Engine.time_scale`

- Category: Correctness / Architecture
- File: `scripts/systems/screen_shake.gd`
- Line: 42-47, 55-57, 92-98
- Crash Risk: No
- Perf Risk: No
- Original Snippet:

```gdscript
func hit_freeze(duration_ms: int = 80) -> void:
	_freeze_end_ms = Time.get_ticks_msec() + duration_ms
	if not _owned_time_scale:
		_previous_time_scale = Engine.time_scale
		_owned_time_scale = true
	Engine.time_scale = minf(Engine.time_scale, 0.05)

if _owned_time_scale and now >= _freeze_end_ms and now >= _death_slow_end_ms:
	Engine.time_scale = _previous_time_scale
	_owned_time_scale = false
```

- Suggested Snippet:

```gdscript
var _applied_time_scale: float = 1.0

func hit_freeze(duration_ms: int = 80) -> void:
	_freeze_end_ms = maxi(_freeze_end_ms, Time.get_ticks_msec() + duration_ms)
	if not _owned_time_scale:
		_previous_time_scale = Engine.time_scale
	_owned_time_scale = true
	_applied_time_scale = minf(_previous_time_scale, 0.05)
	Engine.time_scale = _applied_time_scale

func _process(_delta: float) -> void:
	...
	if _owned_time_scale and now >= _freeze_end_ms and now >= _death_slow_end_ms:
		if is_equal_approx(Engine.time_scale, _applied_time_scale):
			Engine.time_scale = _previous_time_scale
		_owned_time_scale = false
```

- Rationale: the autoload still acts as an implicit global owner of time dilation. Any other system that changes `Engine.time_scale` during hit-freeze or death slow can be overwritten when this script restores `_previous_time_scale`. The minimal fix above stops it from restoring over a newer value; the stronger architectural fix is to centralize time dilation behind one authority instead of letting camera feedback own gameplay time.

##### 2. `WeaponBase` rebuilds an enemy snapshot in every weapon instance every physics tick

- Category: Performance / Memory
- File: `scripts/weapons/weapon_base.gd`
- Line: 33-37
- Crash Risk: No
- Perf Risk: Yes
- Original Snippet:

```gdscript
func _physics_process(_delta: float) -> void:
	_enemies_snapshot_cache.clear()
	for e: Node in EnemyQueryCache.get_enemies():
		if is_instance_valid(e) and e is Node2D:
			_enemies_snapshot_cache.append(e as Node2D)
```

- Suggested Snippet:

```gdscript
func _snapshot_enemies() -> Array[Node2D]:
	return EnemyQueryCache.get_enemy_nodes_2d()
```

- Rationale: `EnemyQueryCache` already removes the expensive tree scan, but each weapon still copies and filters the full enemy list every physics frame. In a survivors-style run that means cost scales with `weapons * enemies` even when the weapon is on cooldown. Push the typed filtering into the shared cache once per physics frame, then let weapons read the shared snapshot lazily.

##### 3. Decoration fallback targeting is cached per weapon, not per frame globally

- Category: Performance / Architecture
- File: `scripts/weapons/weapon_base.gd`
- Line: 124-130
- Crash Risk: No
- Perf Risk: Yes
- Original Snippet:

```gdscript
var frame := Engine.get_physics_frames()
if frame != _last_decoration_scan_frame:
	_last_decoration_scan_frame = frame
	_decorations_cache.clear()
	for d: Node in get_tree().get_nodes_in_group("decoration"):
		if d is Node2D and is_instance_valid(d):
			_decorations_cache.append(d as Node2D)
```

- Suggested Snippet:

```gdscript
var decorations := DecorationQueryCache.get_decorations()
for d: Node2D in decorations:
	...
```

- Rationale: this uses the same anti-pattern the enemy cache was introduced to remove. Each weapon owns its own decoration frame cache, so a six-weapon build can still scan the `"decoration"` group six times in the same physics frame when enemies are absent or out of range. A shared cache or a room-owned decoration registry is the right fix.

##### 4. `EnemyQueryCache` is still stale for same-frame enemy removals

- Category: Correctness / Performance
- File: `scripts/core/enemy_query_cache.gd`
- Line: 14-19
- Crash Risk: No
- Perf Risk: Yes
- Original Snippet:

```gdscript
func get_enemies() -> Array[Node]:
	var frame := Engine.get_physics_frames()
	if frame != _last_frame:
		_last_frame = frame
		_cache = get_tree().get_nodes_in_group("enemy")
	return _cache
```

- Suggested Snippet:

```gdscript
func _ready() -> void:
	if EventBus and not EventBus.enemy_killed.is_connected(_on_enemy_killed):
		EventBus.enemy_killed.connect(_on_enemy_killed)

func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	invalidate()
```

- Rationale: the cache now keys off physics frames, which fixed one older class of staleness, but it still survives same-frame `queue_free()` paths unless producers remember to invalidate it manually. That leaves short-lived correctness drift in auto-targeting, population checks, and any logic that trusts `size()` mid-frame. The cache should invalidate itself on the core enemy lifecycle signal instead of depending on scattered callers.

##### 5. `restore_upgrades()` restores stats but not the pity streak state

- Category: Correctness
- File: `scripts/upgrades/upgrade_manager.gd`
- Line: 683-710
- Crash Risk: No
- Perf Risk: No
- Original Snippet:

```gdscript
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
	for uid in upgrade_ids:
		...
	_check_synergies()
	_check_dual_tag_synergies()
	_check_unique_unlock()
```

- Suggested Snippet:

```gdscript
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
	_common_streak = 0
	for uid in upgrade_ids:
		var restored_ud: UpgradeData = null
		...
		if restored_ud and restored_ud.rarity == UpgradeData.Rarity.COMMON:
			_common_streak += 1
		else:
			_common_streak = 0
	_check_synergies()
	_check_dual_tag_synergies()
	_check_unique_unlock()
```

- Rationale: `_total_upgrade_count` and `_preferred_upgrade_count` are restored, but `_common_streak` is not. That means arena transitions quietly reset the pity curve even though the player kept the same build, which changes the odds of rare and unique offers after a handoff. Because this only appears after state restoration, it is easy to miss in short manual tests.

#### Quick Wins

##### 1. Replace the Godot 3-style deferred signal emission

- Category: GDScript Idiom / Readability
- File: `scripts/rooms/room_manager.gd`
- Line: 32
- Crash Risk: No
- Perf Risk: No
- Original Snippet:

```gdscript
call_deferred("emit_signal", "room_cleared")
```

- Suggested Snippet:

```gdscript
room_cleared.emit.call_deferred()
```

- Rationale: the current call works, but it keeps the older stringly-typed pattern alive in a Godot 4 codebase. The signal-callable form is safer, clearer, and easier to refactor.

##### 2. Seed special decoration placement from the same room RNG

- Category: Readability / Testability
- File: `scripts/rooms/room_decorator.gd`
- Line: 101-110
- Crash Risk: No
- Perf Risk: No
- Original Snippet:

```gdscript
for i in range(special_count):
	var tex := all_special[randi() % all_special.size()]
	...
	deco.position = Vector2(
		randf_range(margin, room_size.x - margin),
		randf_range(margin, room_size.y - margin)
	)
```

- Suggested Snippet:

```gdscript
var rng := RandomNumberGenerator.new()
rng.seed = _deco_seed ^ 0x51A71
for i in range(special_count):
	var tex := all_special[rng.randi() % all_special.size()]
	...
	deco.position = Vector2(
		rng.randf_range(margin, room_size.x - margin),
		rng.randf_range(margin, room_size.y - margin)
	)
```

- Rationale: regular decoration placement is deterministic per generation seed, but special decorations still use the global RNG. Bringing them under the same seeded generator makes room reproduction and visual debugging much easier without changing the content model.

### MMC — Update Status 2026-04-21

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/updates_status_2026-04-21.md`

</details>

#### Übersicht

7 Commits in dieser Session. Bereiche: Audio, Level-Flow, Balance, UI, Office-Biom.

---

#### 1. Audio — Musik-Refactoring & neue Tracks

##### `refactor(audio)` — a6f8c1a
**Globaler Fallback nach `assets/music/global/`**

Tracks die in mehreren Biomen verwendbar sind (EDM, Techno, Metal, KPop, industrielle Ambient-Tracks) wurden aus den biom-spezifischen Ordnern in `assets/music/global/` verschoben. `MusicManager.use_global_fallback()` scannt diesen Ordner rekursiv und lädt alle gefundenen MP3s als Fallback-Pool.

Betroffene Tracks (verschoben aus `05_fleshtek_lab/`):
- `clawmachinegames_mmc_ost_track_1_neon_faultline.mp3`
- `clawmachinegames_mmc_ost_track_2_neon_faultline_2.mp3`
- `mmc_ost_straaaaange.mp3`
- `mmc_ost_unsetteling.mp3` / `mmc_ost_unsettleing.mp3`

Und aus `08_gym/`:
- `mmc_ost_edm_1.mp3`, `mmc_ost_kpop_1.mp3`, `mmc_ost_metal_1.mp3`, `mmc_ost_techno_1.mp3`

5 verwaiste `.import`-Dateien im `05_fleshtek_lab/`-Ordner wurden gelöscht.

---

##### `feat(audio)` — 2c0e97e
**Neue biom-spezifische Tracks verdrahtet**

Neue MP3s in 4 Biom-Ordnern hinzugefügt und in den `.tres`-Ressourcen eingetragen. Godot-Import (`--headless --import`) für alle 21 neuen Assets ausgeführt.

| Biom | Datei | Tracks |
|---|---|---|
| `buero.tres` | `01_office/` | 6 neue Office-Tracks (please_hold, cc_everyone, golden_parachute, as_per_my_last_email, synergy_paradigm, corporate_benefits) |
| `fleshtek.tres` | `05_fleshtek_lab/` | 4 Lab-Tracks behalten; 5 in global/ verschobene entfernt |
| `gym.tres` | `08_gym/` | 6 neue Gym-Tracks (lets_pretend, meat_corp_wellness, perfect_lighting, heavy_chrome_empty_soul, ring_light_despair, shattered_mirror) |
| `fleshtek_outpost.tres` | `07_fleshtek_outpost/` | 6 neue Outpost-Tracks (mandatory_donation, lending_a_hand, fifteen_seconds, asset_liquidation, mandatory_donor, synergistic_fusion) |
| `cloud.tres` | `09_cloud/` | 3 neue Cloud-Tracks (winrar_eternity, pirated_consciousness, admin_privileges) |

---

#### 2. Level-Flow Bug Fix

##### `fix(level-flow)` — ca0dea1

**Problem:** Nach Abschluss der Recycling-Arena lud das Spiel erneut die Recycling-Arena.

**Root Cause:** `biome_select_controller.gd` hatte Kantine (Index 3) und Recycling (Index 4) in `BIOME_DATA` gegenüber `campaign_data.json` / `ARENA_SEQUENCE` vertauscht. Wenn der Spieler Recycling auswählte, setzte `_on_start_pressed()` `RunManager.arena_index = 3`. Nach Abschluss: `advance_arena()` → Index 4 → `get_next_arena_scene()` → `ARENA_SEQUENCE[4]` = `main_recycling.tscn` → Loop.

**Fix:** Einträge in `BIOME_DATA` getauscht, Anzeigenummern angepasst:

```
Vorher:  Index 3 = Recycling ("04"),  Index 4 = Kantine ("05")
Nachher: Index 3 = Kantine ("04"),    Index 4 = Recycling ("05")
```

Datei: `scripts/ui/biome_select_controller.gd`

---

#### 3. Balance — Gym: Protein Shaker

##### `fix(gym)` — be434ec + `balance(gym)` — 3d62d26

**Problem:** Roxy (80 HP) wurde durch den Protein Shaker one-geshottet.

**Analyse:**
- `EXPLOSION_DAMAGE = 50` (war)
- Explosion ruft `hc.take_damage()` **direkt** auf — umgeht das Armor/Hitbox-System komplett
- Chain-Reaktion: Shaker A explodiert → trifft Shaker B (50 Schaden) → B stirbt → zweite Explosion → 100 Schaden total → One-Shot

**Fix 1** (`be434ec`): 65%-Cap auf Player-Max-HP. Greift bei Roxy nicht (cap=52 > raw=50).

**Fix 2** (`3d62d26`): `EXPLOSION_DAMAGE` auf **40** reduziert.
- Einzel-Explosion: 40 Schaden → Roxy 40 HP übrig ✓
- Chain 2×: 80 Schaden → Roxy überlebt knapp ✓
- 65%-Cap bleibt als Safety-Net für künftige Modifier-Skalierungen

Datei: `scripts/enemies/gym_protein_shaker.gd`

---

#### 4. UI — Level-Karten im Biome-Selektor

##### `fix(ui)` — cef6f97

**Problem:** Neue Level-Karten in `assets/ui/levels/` hatten geänderte Dateinamen; Selektor zeigte keine Bilder.

**Änderungen:**

| Biom | Alt | Neu |
|---|---|---|
| Gym | `07_gym_endless_arena.png` ❌ | `08_gym_endless_arena.png` ✓ |
| Cloud | `08_cloud_endless_arena.png` ❌ | `09_cloud_endless_arena.png` ✓ |
| FleshTek Outpost | `06_fleshtek_lab2` (Placeholder) | `07_fleshtek_lab1_endless_arena.png` ✓ |

Konstante `_IMG_FLESHTEK_OUTPOST` neu hinzugefügt. 2 verwaiste `.import`-Dateien gelöscht.

Datei: `scripts/ui/biome_select_controller.gd`

---

#### 5. Office-Biom — Decorator, Schreibtisch-Cluster, Destructibles

##### `feat(office)` — 0841417

**Änderungen an `scripts/rooms/arena_room_decorator.gd`:**

- **`_DESK_ASSET_PATHS`** aktualisiert von nicht-existierendem `tiles/slices/` auf die neuen Assets:
  `decorations/schreibtische_sliced/schreibtische2_obj_01-09.png` (9 Varianten)
  Der Cluster-Generator verwendet diese automatisch.

- **`destructibles_folder`** (neues `@export`): Optionaler zweiter Scan-Ordner für zerstörbare Sonder-Objekte (Snack/Wasser). Dateien werden anhand von `water_dispenser_files` / `snack_machine_files` als Specials geladen, ohne in den regulären Dekorations-Pool aufgenommen zu werden.

- **`swap_special_drops`** (neues `@export bool`, default `false`): Wenn `true` → Snack-Automat droppt `HEAL`, Wasserspender droppt `XP_GEM`. Standard-Verhalten aller anderen Biome bleibt unberührt.

**Änderungen an `scripts/main.gd`:**

Neue Methode `_setup_decorator()` — wird in `_ready()` nach `_start_room()` aufgerufen:

```gdscript
deco.asset_folder       = "res://assets/biomes/01_office/decorations/"
deco.destructibles_folder = "res://assets/biomes/01_office/destructibles/"
deco.swap_special_drops = true   # Snack → HEAL, Wasser → XP
```

**Neue Assets committed (11 Dateien + .import):**

| Ordner | Dateien |
|---|---|
| `decorations/schreibtische_sliced/` | `schreibtische2_obj_01-09.png` + `.import` |
| `destructibles/` | `unsliced1_v2_asset_03.png` (Wasserspender → XP), `unsliced1_v2_asset_09.png` (Snack → HEAL) + `.import` |

---

#### Geänderte Dateien (Gesamt)

| Datei | Änderung |
|---|---|
| `scripts/ui/biome_select_controller.gd` | Level-Flow-Fix + neue Karten-Referenzen |
| `scripts/rooms/arena_room_decorator.gd` | Desk-Pfade, destructibles_folder, swap_special_drops |
| `scripts/main.gd` | _setup_decorator() |
| `scripts/enemies/gym_protein_shaker.gd` | EXPLOSION_DAMAGE 50→40, 65%-Cap |
| `data/biome_dashboard/biomes/buero.tres` | 6 neue Office-Tracks |
| `data/biome_dashboard/biomes/fleshtek.tres` | 4 Lab-Tracks, 5 entfernt |
| `data/biome_dashboard/biomes/gym.tres` | 6 neue Gym-Tracks |
| `data/biome_dashboard/biomes/fleshtek_outpost.tres` | 6 neue Outpost-Tracks |
| `data/biome_dashboard/biomes/cloud.tres` | 3 neue Cloud-Tracks |
| `assets/ui/levels/` | 3 umbenannte/neue Karten-PNGs |
| `assets/biomes/01_office/decorations/schreibtische_sliced/` | 9 neue Desk-Assets + .import |
| `assets/biomes/01_office/destructibles/` | 2 neue Destructible-Assets + .import |

### MMC — VFX Asset Audit

<details><summary>Sources</summary>

- `docs/VFX_ASSET_AUDIT.md`

</details>

> Letzte Aktualisierung: 2026-03-22
> Stand: 1 Asset noch ausstehend — alle anderen integriert oder vorhanden.

**Hintergrund-Konvention für Pixel-Art-Prompts:**
- Standard: `#FF00FF` (Magenta) als Chroma-Key-Hintergrund
- Ausnahme bei lila/magenta Assets: `#00FF00` (Grün)

---

#### Status-Übersicht

| Asset | Datei | Status | Commit |
|-------|-------|--------|--------|
| Locher_Blackhole.png | locher_weapon.gd | ✅ Integriert | 86d98ce |
| Flammenwerfer_Kaffeekanne.png | kaffeekanne_weapon.gd | ✅ Integriert | 10dbd5c |
| Megaphon.png | megaphon_weapon.gd | ✅ Integriert | — |
| Microwave_Radiation.png | mikrowelle_zone.gd | ✅ Integriert | — |
| Schluesselbund.png | schluesselband_weapon.gd | ✅ Integriert | d2517ed |
| Ping.png | ping_weapon.gd | ✅ Integriert | d2517ed |
| Papier-Shuriken.png | shuriken_projectile.gd | ✅ Integriert | d2517ed |
| Kettensaege.png | kettensaege_weapon.gd | ✅ Integriert | d2517ed |
| Taschenmesser.png | taschenmesser_weapon.gd | ✅ Integriert | d2517ed |
| AcidPool.png | acid_pool.gd | ✅ Integriert | d2517ed |
| BurningGround.png | burning_ground.gd | ✅ Integriert | d2517ed |
| FrozenGround.png | frozen_ground.gd | ✅ Integriert | d2517ed |
| PagerSlowZone.png | pager_slow_zone.gd | ✅ Integriert | 4c3fa0e |
| Gegner-Projektil.png | enemy_projectile.tscn | ✅ Integriert | 4c3fa0e |
| Boss-Projektil.png | boss_projectile.tscn | ✅ Integriert | 4c3fa0e |
| Heftklammer_Projektil.png | buro_tacker_projectile.tscn | ✅ Integriert | 100a002 |
| CO2_Feuerloescher_Spritesheet4x4.png | co2_feuerloescher_weapon.gd | ⚠️ Vorhanden, Integration prüfen | — |
| **Schluesselband_Impact_Ring.png** | schluesselband_weapon.gd | ⏳ Ausstehend | — |
| Redacted_Projektil.png | redacted_file_projectile.tscn | ✅ Integriert | f9a6352 |

---

#### Offene Assets (Pixel-Art-Prompts)

##### 1. CO2_Feuerloescher_Spritesheet4x4.png ⚠️ Integration prüfen
- **Datei:** `scripts/weapons/co2_feuerloescher_weapon.gd`
- **Asset:** `assets/weapons/CO2_Feuerloescher_Spritesheet4x4.png` (4×4 Spritesheet, neu 2026-03-22)
- **Mechanik:** Kegel-AOE, SLOWED-Debuff, auto-aim
- **TODO:** Spritesheet-Integration in `co2_feuerloescher_weapon.gd` prüfen — AnimatedSprite2D statt statischer Kegel?
- **Pixel-Art-Prompt (falls Ersatz benötigt):**
  > "16-bit retro dark office-horror cyberpunk pixel art. Top-down 2D game perspective. Subject: A horizontal, cone-shaped CO2 fire extinguisher freezing blast, narrow at the left nozzle and widening to the right (approx 300x200px). Ice crystals and freezing vapor breaking apart at the edges. Colors: Ice Blue (#B0E0FF), bright Neon Cyan (#00FFFF), pure White (#FFFFFF) core. Sharp hard-edged pixels, zero soft anti-aliasing. Background: pure solid magenta (#FF00FF) for chroma-key. No drop shadows."

---

##### 2. Schluesselband_Impact_Ring.png
- **Datei:** `scripts/weapons/schluesselband_weapon.gd` — `_draw_slam_vfx()`
- **Aktuell:** Gelber `draw_arc` Ring (100px Radius, 4px Breite) beim Slam
- **Mechanik:** Rechtsklick-Slam, trifft alle Gegner in 100px
- **Ziel-Dimension:** ~220×220px, hohler Ring mit Debris
- **Pixel-Art-Prompt:**
  > "16-bit retro dark office-horror cyberpunk pixel art. Top-down 2D game perspective. Subject: A circular shockwave impact ring slamming into the ground (approx 220x220px), hollow inside. Scattered broken keys and metal debris flying outwards from the ring. Colors: Metallic Yellow-Gold (#FFD700), Office Amber-Orange (#FFA500). Sharp hard-edged pixels, zero soft anti-aliasing. Background: pure solid magenta (#FF00FF) for chroma-key. No drop shadows."

---

##### 3. Redacted_Projektil.png ⚠️ Integration prüfen
- **Szene:** `scenes/weapons/redacted_file_projectile.tscn`
- **Asset:** `assets/weapons/Redacted_Projektil.png` (neu 2026-03-22)
- **Mechanik:** Projektil der Redacted-File-Waffe, SILENCED Status
- **TODO:** Integration in `redacted_file_projectile.tscn` prüfen — ColorRect durch Sprite2D ersetzen
- **Pixel-Art-Prompt (falls Ersatz benötigt):**
  > "16-bit retro dark office-horror cyberpunk pixel art. Top-down 2D game perspective. Subject: A flying rectangular censorship blackout bar projectile (approx 14x8px). A solid dark shape radiating a subtle, menacing digital aura. Colors: Pitch Void Black (#000000), Dark Corporate Grey (#1A1A1A), very subtle Dark Red (#8B0000) glowing outline. Sharp hard-edged pixels, zero soft anti-aliasing. Background: pure solid magenta (#FF00FF) for chroma-key."

---

#### Integrations-Referenz

##### Sprite2D in Waffen-Scripts (Melee VFX)
```gdscript
### Pattern: Swing-Sprite + Glow-Underlayer (siehe kettensaege_weapon.gd)
var tex := load("res://assets/weapons/MeinAsset.png") as Texture2D
if tex:
    var spr_root := Node2D.new()
    _owner_body.add_child(spr_root)
    spr_root.z_index = 5
    var spr := Sprite2D.new()
    spr.texture = tex
    spr.rotation = direction.angle()
    spr.position = direction.normalized() * (RANGE * 0.6)
    spr.scale = Vector2.ONE * ((RANGE * 1.4) / float(tex.get_width()))
    spr.modulate.a = 0.0
    spr_root.add_child(spr)
    var tw := spr.create_tween()
    tw.tween_property(spr, "modulate:a", 1.0, 0.04)
    tw.tween_interval(0.14)
    tw.tween_property(spr, "modulate:a", 0.0, 0.07)
    tw.tween_callback(spr_root.queue_free)
```

##### Sprite2D in AOE-Zonen (setup/configure)
```gdscript
### Pattern: PNG als Unterebene, draw_arc/draw_circle pulsiert drüber (siehe acid_pool.gd)
var tex := load("res://assets/weapons/MeinAsset.png") as Texture2D
if tex:
    var spr := Sprite2D.new()
    spr.texture = tex
    spr.z_index = -1
    spr.scale = Vector2.ONE * ((radius * 2.0) / float(tex.get_width()))
    spr.modulate.a = 0.65
    add_child(spr)
```

##### Sprite2D in .tscn-Szenen (Projektile)
```ini
### Pattern: ColorRect ersetzen (siehe enemy_projectile.tscn)
[ext_resource type="Texture2D" path="res://assets/weapons/MeinAsset.png" id="2_tex"]

[node name="Sprite" type="Sprite2D" parent="."]
texture = ExtResource("2_tex")
scale = Vector2(0.15, 0.15)  # anpassen je nach PNG-Größe
```

---

#### Sonstige Änderungen dieser Session

##### Charakter-System
- **Carmen** immer entsperrt (Secret Room noch nicht implementiert)
- **Unlock Shop**: Nur Klaus (gratis) + Roxy (500 Coins) kaufbar; alle anderen per Gameplay-Unlock
- **check_unlocks()**: 7 automatische Bedingungen aktiv (Boss-Kills, Ally-Kills, Runs, Event-Rooms, All-Win)

##### Shader / UI
- `colorblind.gdshader`: `return` entfernt (Godot 4 Fragment erlaubt kein return), fullscreen via CanvasLayer
- `settings_manager.gd`: CanvasLayer Layer 127, ColorRect skaliert auf Viewport-Größe, resize-Signal connected

##### Bug-Fixes (Früherer Session-Teil)
- `projectile.gd`: `scale` → `sc` Parameter-Rename, `_spawn_splits()` per `call_deferred`
- `gas9_weapon.gd`: Windows-1252 → UTF-8 re-encoded (em-dash Byte 0x97)
- `arena_main.gd` / `main.gd`: Typ-Inferenz-Fix `var overlay: Node = load(...).new()`
- Lambda-freed-Captures: `CONNECT_ONE_SHOT` in allen Waffen-draw-Lambdas

---

*Forge — MMC VFX Asset Audit — Letzte Aktualisierung 2026-03-22*
*Pixel-Art-Prompts: Pixel Art Prompter (NotebookLM 26df99b7)*

### mmc-nightly-review-2026-04-08

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/mmc-nightly-review-2026-04-08.md`

</details>

﻿# MMC Nightly Review - 2026-04-08

#### Overall Assessment

Mapped 258 `.gd` files under `scripts` and verified there are no additional `.gd` files living under `scenes/ui` or `scenes/vfx`. The codebase is broad but coherent: most combat logic is built around a stable spine of `EventBus`, `RunManager`, `MetaProgression`, `SettingsManager`, `ScreenShakeSystem`, and `EnemyQueryCache`, while short VFX scripts stay disposable and most weapon/enemy variants inherit from sensible bases.

The main risk has shifted from raw gameplay breadth to lifecycle correctness. Several systems still mutate global state or cached scene state from leaf gameplay scripts, and a few content-driven controllers assume perfect data shape or exact child-node names. That combination is what will keep producing hard-to-repro arena bugs as content grows.

The biggest structural pressure points are still the monolithic controllers and autoloads: `options_menu_controller.gd` (1153 LOC), `meta_progression.gd` (912 LOC), `hud_controller.gd` (867 LOC), `character_select_new_controller.gd` (833 LOC), `upgrade_manager.gd` (763 LOC), `main.gd` (748 LOC), and `event_room_controller.gd` (689 LOC). They are functional, but the cost of safe change is climbing.

#### Prioritized Recommendations

1. Centralize global simulation side effects in autoloads only. `Engine.time_scale`, arena completion, and cache invalidation should not be owned by individual bosses or room scripts.
2. Harden all data-driven boundaries before indexing or path lookup. Enemy pools, event answers, and UI builder return values currently assume happy-path content.
3. Replace scene-name assumptions with typed base-class access. If a script already has `EnemyBase.sprite` or `CharacterController.stats`, use that instead of `get_node("Sprite")` or ad hoc child lookups.
4. After the correctness fixes, split the largest controllers by responsibility. The current architecture still works, but review and bug-fix speed is already being taxed by file size and mixed concerns.

#### Detailed Feedback

##### 1. One-shot leaderboard callbacks can silently drop later uploads

Category: Correctness, Async Signal Handling  
File: `scripts/core/meta_progression.gd`  
Line: 799  
Crash Risk: No  
Perf Risk: No

Original snippet:

```gdscript
if records.get("kills", false):
	SteamManager.find_or_create_leaderboard("MMC_BEST_KILLS", 2, 1)
	SteamManager.leaderboard_ready.connect(
		func(name: String, _h: int) -> void:
			if name == "MMC_BEST_KILLS":
				SteamManager.upload_leaderboard_score("MMC_BEST_KILLS", best_kills),
		CONNECT_ONE_SHOT
	)
if records.get("damage", false):
	SteamManager.find_or_create_leaderboard("MMC_BEST_DAMAGE", 2, 1)
	SteamManager.leaderboard_ready.connect(
		func(name: String, _h: int) -> void:
			if name == "MMC_BEST_DAMAGE":
				SteamManager.upload_leaderboard_score("MMC_BEST_DAMAGE", int(best_damage)),
		CONNECT_ONE_SHOT
	)
```

Suggested snippet:

```gdscript
if records.get("kills", false):
	_queue_leaderboard_upload("MMC_BEST_KILLS", 2, 1, best_kills)
if records.get("damage", false):
	_queue_leaderboard_upload("MMC_BEST_DAMAGE", 2, 1, int(best_damage))
if records.get("time", false) and best_run_time > 0.0:
	_queue_leaderboard_upload("MMC_BEST_TIME", 1, 2, int(best_run_time))

func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
	var on_ready := func(name: String, _h: int) -> void:
		if name != board_name:
			return
		if SteamManager.leaderboard_ready.is_connected(on_ready):
			SteamManager.leaderboard_ready.disconnect(on_ready)
		SteamManager.upload_leaderboard_score(board_name, score)
	SteamManager.leaderboard_ready.connect(on_ready)
```

Rationale: `CONNECT_ONE_SHOT` disconnects the callback on the first `leaderboard_ready` emission, even when the emitted leaderboard name does not match the board the closure is waiting for. If kills resolves before damage/time, those later uploads are dropped. This is a real loss-of-data bug in the Steam stat path.

##### 2. `ceo_mech` owns a global freeze and can leave the game stuck in slow time

Category: Correctness, Global State Ownership  
File: `scripts/enemies/ceo_mech.gd`  
Line: 523  
Crash Risk: Yes  
Perf Risk: No

Original snippet:

```gdscript
func _do_freeze_frame(duration: float) -> void:
	Engine.time_scale = 0.0
	await get_tree().create_timer(duration, true, false, true).timeout
	Engine.time_scale = 1.0
```

Suggested snippet:

```gdscript
func _do_freeze_frame(duration: float) -> void:
	if ScreenShakeSystem:
		ScreenShakeSystem.hit_freeze(int(duration * 1000.0))
```

Rationale: this method mutates a global engine knob from a boss-local coroutine. If the boss is freed while the coroutine is suspended, the continuation may never restore `Engine.time_scale`, which can leave the entire run frozen or semi-frozen. The project already has a safer owner-independent implementation in [`scripts/systems/screen_shake.gd`](C:\Users\matth\.codex\worktrees\bd0d\MMC\meat-machine-cycle\scripts\systems\screen_shake.gd#L40).

##### 3. Overlapping stuns are not re-entrant and shorter stuns can cancel longer ones

Category: Correctness, Edge Cases  
File: `scripts/enemies/enemy_base.gd`  
Line: 109  
Crash Risk: No  
Perf Risk: No

Original snippet:

```gdscript
func stun(duration: float) -> void:
	var sm := get_node_or_null("StateMachine")
	if not sm:
		return
	sm.set_physics_process(false)
	sm.set_process(false)
	velocity = Vector2.ZERO
	await get_tree().create_timer(duration).timeout
	if is_instance_valid(self) and is_instance_valid(sm):
		sm.set_physics_process(true)
		sm.set_process(true)
```

Suggested snippet:

```gdscript
var _stun_token: int = 0

func stun(duration: float) -> void:
	var sm := get_node_or_null("StateMachine")
	if not sm:
		return
	_stun_token += 1
	var token := _stun_token
	sm.set_physics_process(false)
	sm.set_process(false)
	velocity = Vector2.ZERO
	await get_tree().create_timer(duration).timeout
	if token != _stun_token:
		return
	if is_instance_valid(self) and is_instance_valid(sm):
		sm.set_physics_process(true)
		sm.set_process(true)
```

Rationale: multiple stun sources can overlap in this project. Right now, the first timer to complete re-enables AI even if a longer stun landed later. That creates timing-dependent behavior where bosses or elites regain control too early under stacked crowd-control effects.

##### 4. Enemy cache invalidation exists but is never used after same-frame clears

Category: Correctness, Performance  
File: `scripts/main.gd`  
Line: 243  
Crash Risk: No  
Perf Risk: Yes

Original snippet:

```gdscript
func _clear_enemies() -> void:
	for enemy: Node in EnemyQueryCache.get_enemies():
		enemy.queue_free()
```

Suggested snippet:

```gdscript
func _clear_enemies() -> void:
	for enemy: Node in EnemyQueryCache.get_enemies():
		enemy.queue_free()
	EnemyQueryCache.invalidate()
```

Rationale: [`scripts/core/enemy_query_cache.gd`](C:\Users\matth\.codex\worktrees\bd0d\MMC\meat-machine-cycle\scripts\core\enemy_query_cache.gd#L22) exposes `invalidate()`, but it is never called anywhere in the codebase. Room and arena flows clear enemies with `queue_free()` and then continue to run count-based logic in the same frame. That leaves stale enemy references inside the cached snapshot and can skew spawn caps, room-clear checks, and boss cleanup logic. The same pattern also appears in `arena_main.gd`.

##### 5. Room spawning still has hard crash paths on empty enemy pools

Category: Correctness, Content Validation  
File: `scripts/main.gd`  
Line: 200  
Crash Risk: Yes  
Perf Risk: No

Original snippet:

```gdscript
var spawned: int = 0
for i in range(count):
	var type_name: String = types[randi() % types.size()]
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		continue
```

Suggested snippet:

```gdscript
var spawned: int = 0
if types.is_empty():
	push_warning("[main] Empty enemy type list for room %d in biome %d" % [room_index, _biome_index])
	room_manager.set_enemy_count(0)
	return
for i in range(count):
	var type_name: String = types.pick_random()
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		continue
```

Rationale: `types[randi() % types.size()]` explodes when content or generator config yields an empty type array. That is a full stop runtime crash, and the same pattern is duplicated in multiple arena scripts (`ceo_arena_main.gd`, `cloud_arena_main.gd`, `fleshtek_arena_main.gd`, `gym_arena_main.gd`, `kantine_arena_main.gd`, `recycling_arena_main.gd`, `server_biome_arena_main.gd`, `server_room_main.gd`).

##### 6. Support-heal VFX bypasses `EnemyBase` and can crash on scenes without a `Sprite` child

Category: Correctness, Readability  
File: `scripts/enemies/states/enemy_support_heal.gd`  
Line: 78  
Crash Risk: Yes  
Perf Risk: No

Original snippet:

```gdscript
func _show_heal_effect(target: Node2D) -> void:
	if target.has_node("Sprite"):
		var sprite: Node = target.get_node("Sprite")
		sprite.modulate = Color(0.3, 2.0, 0.3, 1.0)
		var tween_flash := _enemy.create_tween()
		tween_flash.tween_property(sprite, "modulate", Color.WHITE, 0.3)
```

Suggested snippet:

```gdscript
func _show_heal_effect(target: Node2D) -> void:
	if target is EnemyBase and (target as EnemyBase).sprite:
		var sprite := (target as EnemyBase).sprite
		sprite.modulate = Color(0.3, 2.0, 0.3, 1.0)
		var tween_flash := _enemy.create_tween()
		tween_flash.tween_property(sprite, "modulate", Color.WHITE, 0.3)
```

Rationale: the rest of the enemy stack already exposes typed access through `EnemyBase.sprite`. Reaching into a hardcoded `"Sprite"` child makes this state fragile against bosses and any enemy scene that uses alternate sprite nodes or different naming. That turns a simple feedback effect into a runtime failure point.

##### 7. Event-room UI assumes perfectly shaped content and indexes blindly

Category: Correctness, Edge Cases  
File: `scripts/rooms/event_room_controller.gd`  
Line: 538  
Crash Risk: Yes  
Perf Risk: No

Original snippet:

```gdscript
var answers: Array = q["answers"]
btn_a.text = "a)  " + answers[0].to_lower()
btn_b.text = "b)  " + answers[1].to_lower()
btn_c.text = "c)  " + answers[2].to_lower()
```

Suggested snippet:

```gdscript
var answers: Array = q.get("answers", [])
if answers.size() < 3:
	push_warning("[EventRoom] Invalid quiz question payload: %s" % [q])
	answer_container.visible = false
	return
btn_a.text = "a)  " + String(answers[0]).to_lower()
btn_b.text = "b)  " + String(answers[1]).to_lower()
btn_c.text = "c)  " + String(answers[2]).to_lower()
```

Rationale: the same blind indexing pattern is repeated in `_start_angebot_event()` for `ANGEBOT_POOL` choices. As long as the content stays perfect, the screen works. The moment a designer ships a malformed payload, the entire event room becomes a crash point instead of degrading gracefully.

#### Quick Wins

- Replace `target.get_node("Sprite")` with `EnemyBase.sprite` in [`scripts/enemies/states/enemy_support_heal.gd`](C:\Users\matth\.codex\worktrees\bd0d\MMC\meat-machine-cycle\scripts\enemies\states\enemy_support_heal.gd#L76). That is a small fix with real crash prevention value.
- Add `types.is_empty()` guards before every `pick_random()` or modulo-based enemy selection in arena spawn scripts. This is low-effort and removes a repeated hard-crash class.
- Validate `answers.size()` / `choices.size()` in [`scripts/rooms/event_room_controller.gd`](C:\Users\matth\.codex\worktrees\bd0d\MMC\meat-machine-cycle\scripts\rooms\event_room_controller.gd#L534) before writing button labels.
- Stop depending on `vbox.get_child(vbox.get_child_count() - 1)` in [`scripts/ui/options_menu_controller.gd`](C:\Users\matth\.codex\worktrees\bd0d\MMC\meat-machine-cycle\scripts\ui\options_menu_controller.gd#L389). Returning the created row from helper builders would make the menu much less brittle.

### Nightly Review 2026-04-10 — Fixes Implementation Plan

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/superpowers/plans/2026-04-10-nightly-review-fixes.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 6 targeted correctness/performance fixes from the nightly review, all independent and safe to apply sequentially.

**Architecture:** Each fix is a surgical single-file change. No new abstractions, no refactoring beyond what's specified. Godot has no unit test runner — verification is `godot --headless --check-only` after each task.

**Tech Stack:** Godot 4.x, GDScript

---

##### Task 1: Fix EnemyQueryCache — physics frames instead of render frames

**Files:**
- Modify: `meat-machine-cycle/scripts/core/enemy_query_cache.gd:15`

**Why:** The cache is consumed from `_physics_process` paths. Keying on render frames allows multiple physics ticks to reuse stale enemy snapshots, causing overshoot and missed-enemy bugs under low FPS or burst spawning.

- [ ] **Step 1: Apply the fix**

In `enemy_query_cache.gd`, line 15, change `Engine.get_process_frames()` to `Engine.get_physics_frames()`:

```gdscript
func get_enemies() -> Array[Node]:
	var frame := Engine.get_physics_frames()
	if frame != _last_frame:
		_last_frame = frame
		_cache = get_tree().get_nodes_in_group("enemy")
	return _cache
```

- [ ] **Step 2: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "enemy_query_cache"
```

Expected: no errors mentioning `enemy_query_cache.gd`.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/core/enemy_query_cache.gd
git commit -m "fix(perf): key EnemyQueryCache on physics frames, not render frames"
```

---

##### Task 2: Fix SettingsManager — fullscreen sentinel unreachable

**Files:**
- Modify: `meat-machine-cycle/scripts/core/settings_manager.gd:121,190`

**Why:** `options_menu_controller.gd` adds a 5th dropdown entry ("Vollbild") at index `RESOLUTIONS.size()` (= 4). Both `set_resolution` and `load_settings` clamp to `RESOLUTIONS.size() - 1` (= 3), which makes fullscreen mode silently unreachable and unpersistable.

- [ ] **Step 1: Fix `set_resolution` clamp**

Line 121–124 in `settings_manager.gd`:

```gdscript
func set_resolution(index: int) -> void:
	_resolution_index = clampi(index, 0, RESOLUTIONS.size())
	_apply_resolution()
	save_settings()
```

- [ ] **Step 2: Fix `load_settings` clamp**

Line 190 in `settings_manager.gd`:

```gdscript
	_resolution_index = clampi(int(cfg.get_value("settings", "resolution_index", 0)), 0, RESOLUTIONS.size())
```

- [ ] **Step 3: Verify `_apply_resolution` handles the sentinel correctly**

Read lines 254–269 of `settings_manager.gd`. Confirm the existing guard `if _resolution_index >= RESOLUTIONS.size()` already covers the fullscreen branch. (It does — no change needed there.)

- [ ] **Step 4: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "settings_manager"
```

Expected: no errors.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/core/settings_manager.gd
git commit -m "fix(ui): allow fullscreen sentinel index in set_resolution and load_settings"
```

---

##### Task 3: Fix Merger-Megalith — wrong group name in absorption loop

**Files:**
- Modify: `meat-machine-cycle/scripts/enemies/merger_megalith_boss.gd:149`

**Why:** The group contract throughout the codebase is the singular `"enemy"`. Using `"enemies"` in the absorption loop means `get_nodes_in_group` returns nothing, silently breaking the boss's headline heal mechanic.

- [ ] **Step 1: Apply the fix**

Line 149 in `merger_megalith_boss.gd`:

```gdscript
func _try_absorb_enemies() -> void:
	if not health_component:
		return
	for enemy in get_tree().get_nodes_in_group("enemy"):
		if enemy == self or not is_instance_valid(enemy):
			continue
		if global_position.distance_to(enemy.global_position) <= ABSORB_RANGE:
			var heal_amount := health_component.max_hp * ABSORB_HEAL_PCT
			health_component.heal(heal_amount)
			enemy.queue_free()
			break
```

- [ ] **Step 2: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "merger_megalith"
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/merger_megalith_boss.gd
git commit -m "fix(boss): merger-megalith absorption uses correct group name \"enemy\""
```

---

##### Task 4: Fix Steam Leaderboard — connect before find_or_create, proper disconnect

**Files:**
- Modify: `meat-machine-cycle/scripts/core/meta_progression.gd:805–814`

**Why:** `find_or_create_leaderboard` emits `leaderboard_ready` synchronously if a handle is already cached, so connecting the callback *after* the call can silently drop the upload. Additionally, the lambda is never disconnected, which can fire stale callbacks across multiple board queues.

- [ ] **Step 1: Apply the fix**

Replace lines 805–814 in `meta_progression.gd`:

```gdscript
func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int) -> void:
	var on_ready := func(lbname: String, _h: int) -> void:
		if lbname != board_name:
			return
		if SteamManager.leaderboard_ready.is_connected(on_ready):
			SteamManager.leaderboard_ready.disconnect(on_ready)
		SteamManager.upload_leaderboard_score(board_name, score)
	SteamManager.leaderboard_ready.connect(on_ready)
	SteamManager.find_or_create_leaderboard(board_name, sort, display)
```

- [ ] **Step 2: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "meta_progression"
```

Expected: no errors.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/core/meta_progression.gd
git commit -m "fix(steam): connect leaderboard_ready before find_or_create, disconnect after upload"
```

---

##### Task 5: Fix WeaponBase — remove per-weapon global tree subscriptions

**Files:**
- Modify: `meat-machine-cycle/scripts/weapons/weapon_base.gd:28–40, 131–150`

**Why:** Every weapon instance subscribes to `SceneTree.node_added` and `node_removed`. In a dense arena, every projectile, VFX, and pickup fans out to all active weapons and marks `_decorations_dirty`. Replace with a physics-frame-keyed inline scan (same pattern as `EnemyQueryCache`).

- [ ] **Step 1: Remove tree subscription and member flag**

Remove lines 30–40 (the `_decorations_dirty` variable declaration, `_ready` body, and `_on_tree_node_changed` method):

```gdscript
#### Gecachte Dekorations-Nodes — wird per Physics-Frame neu gescannt
var _decorations_cache: Array[Node2D] = []
var _last_decoration_scan_frame: int = -1
```

Remove entirely:
```gdscript
var _decorations_dirty: bool = true

func _ready() -> void:
	if get_tree():
		get_tree().node_added.connect(_on_tree_node_changed)
		get_tree().node_removed.connect(_on_tree_node_changed)

func _on_tree_node_changed(_node: Node) -> void:
	_decorations_dirty = true
```

- [ ] **Step 2: Replace `_find_nearest_decoration` with frame-keyed scan**

Replace the full `_find_nearest_decoration` method (lines 131–150):

```gdscript
func _find_nearest_decoration() -> Node2D:
	if not _owner_body or not is_instance_valid(_owner_body):
		return null
	var frame := Engine.get_physics_frames()
	if frame != _last_decoration_scan_frame:
		_last_decoration_scan_frame = frame
		_decorations_cache.clear()
		for d: Node in get_tree().get_nodes_in_group("decoration"):
			if d is Node2D and is_instance_valid(d):
				_decorations_cache.append(d as Node2D)
	var closest: Node2D = null
	var closest_dist_sq: float = INF
	for d: Node2D in _decorations_cache:
		if not is_instance_valid(d):
			continue
		var dist_sq := _owner_body.global_position.distance_squared_to(d.global_position)
		if dist_sq < closest_dist_sq:
			closest_dist_sq = dist_sq
			closest = d
	return closest
```

- [ ] **Step 3: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "weapon_base"
```

Expected: no errors.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/weapons/weapon_base.gd
git commit -m "fix(perf): replace per-weapon tree subscriptions with physics-frame decoration scan"
```

---

##### Task 6: Fix ArenaRoomDecorator — named children instead of positional get_child

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/arena_room_decorator.gd:97–108, 147–153, 187–201`

**Why:** `_create_sprite_pool`, `_remove_decoration`, and `_spawn_pool_decoration` all access pool nodes by positional child index (0, 1, 2). Any future child insertion, naming, or tool usage will silently target the wrong node and can cause null casts or shape errors. Naming the children at creation time makes the contract explicit and robust.

- [ ] **Step 1: Name the children in `_create_sprite_pool` (lines 97–108)**

```gdscript
func _create_sprite_pool() -> void:
	_decoration_sprite_pool.clear()
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = _SHADOW_SHADER
	for i in range(max_decorations):
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.visible = false
		body.add_to_group("decoration")
		var sprite := Sprite2D.new()
		sprite.name = "Sprite"
		body.add_child(sprite)
		var shape_node := CollisionShape2D.new()
		shape_node.name = "CollisionShape2D"
		shape_node.shape = RectangleShape2D.new()
		shape_node.disabled = true
		body.add_child(shape_node)
		var shadow_sprite := Sprite2D.new()
		shadow_sprite.name = "ShadowSprite"
		shadow_sprite.material = _shadow_mat
		shadow_sprite.z_index = -1
		body.add_child(shadow_sprite)
		add_child(body)
		_decoration_sprite_pool.append(body)
```

- [ ] **Step 2: Use named access in `_remove_decoration` (lines 147–154)**

```gdscript
func _remove_decoration(slot_key: Vector2i) -> void:
	if slot_key in active_decorations:
		var body: StaticBody2D = active_decorations[slot_key]
		body.visible = false
		var sprite := body.get_node_or_null("Sprite") as Sprite2D
		var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if sprite:
			sprite.texture = null
		if shape_node:
			shape_node.disabled = true
		_decoration_sprite_pool.append(body)
		active_decorations.erase(slot_key)
```

- [ ] **Step 3: Use named access in `_spawn_pool_decoration` (lines 186–204)**

```gdscript
func _spawn_pool_decoration(slot_key: Vector2i, spawn_pos: Vector2, texture: Texture2D) -> void:
	var body: StaticBody2D = _decoration_sprite_pool.pop_back()
	var sprite := body.get_node_or_null("Sprite") as Sprite2D
	var shape_node := body.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var shadow_sprite := body.get_node_or_null("ShadowSprite") as Sprite2D
	if not sprite or not shape_node or not shadow_sprite:
		push_warning("[ArenaRoomDecorator] Invalid pooled decoration node contract")
		return
	var tex_size := texture.get_size()
	var norm_scale: float = target_world_size / maxf(tex_size.x, tex_size.y)
	sprite.texture = texture
	sprite.scale = Vector2(norm_scale, norm_scale)
	(shape_node.shape as RectangleShape2D).size = tex_size * norm_scale
	body.set_meta("slot_key", slot_key)
	body.collision_layer = 1
	shape_node.disabled = false
	shadow_sprite.texture = texture
	shadow_sprite.scale = Vector2(norm_scale * 1.35, norm_scale * 1.1)
	shadow_sprite.position = Vector2(0.0, -tex_size.y * norm_scale * 0.05)
	body.global_position = spawn_pos
	body.visible = true
	active_decorations[slot_key] = body
```

- [ ] **Step 4: Verify parse**

```bash
cd meat-machine-cycle && godot --headless --check-only 2>&1 | grep -i "arena_room_decorator"
```

Expected: no errors.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/arena_room_decorator.gd
git commit -m "fix(robustness): use named child access in ArenaRoomDecorator pool"
```

---

#### Self-Review

**Spec coverage:**
- Finding 1 (EnemyQueryCache physics frames): Task 1 ✓
- Finding 2 (Fullscreen clamp): Task 2 ✓
- Finding 3 (Steam leaderboard race): Task 4 ✓
- Finding 4 (Merger-Megalith group name): Task 3 ✓
- Finding 5 (WeaponBase tree subscriptions): Task 5 ✓
- Finding 6 (ArenaRoomDecorator child order): Task 6 ✓

**Placeholders:** None.

**Type consistency:** All method names match what's in the actual files. `on_ready` lambda self-reference in Task 4 is valid GDScript (lambda captures itself via closure).

### Nightly Review 2026-04-11 — Fixes Implementation Plan

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/superpowers/plans/2026-04-11-nightly-review-fixes.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** 5 targeted fixes + 1 quick win from the nightly review. All independent, safe to apply sequentially.

**Architecture:** Surgical single- or two-file changes. No new abstractions beyond what the review prescribes. Godot has no unit test runner — verification is `godot --headless --check-only`.

**Tech Stack:** Godot 4.x, GDScript

---

##### Task 1: Fix arena_main.gd — spawn cap overshoot via local counter

**Files:**
- Modify: `meat-machine-cycle/scripts/arena_main.gd` (~line 283–343)

**Why:** `EnemyQueryCache.get_enemies().size()` is frame-stable. Every call inside the spawn loop returns the same pre-spawn snapshot count, allowing the loop to add several enemies past `max_e` in one tick. Fix: use a local `alive` counter incremented per spawn, and call `EnemyQueryCache.invalidate()` after the loop.

- [ ] **Step 1: Read the file**

Read `C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle\scripts\arena_main.gd` lines 280–345.

- [ ] **Step 2: Apply the fix**

Replace the `_spawn_enemy_wave` function. The key changes are:
1. Move `max_e` declaration before the early-return guard
2. Replace `EnemyQueryCache.get_enemies().size() >= max_e` in the loop with `alive >= max_e`
3. Add `alive += 1` after `room.add_child(enemy)`
4. Add `EnemyQueryCache.invalidate()` after the for-loop

```gdscript
func _spawn_enemy_wave() -> void:
	var alive := EnemyQueryCache.get_enemies().size()
	var max_e := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
	if alive >= max_e:
		return
	if not player or not is_instance_valid(player):
		return

	# Neue Gegner-Typen erscheinen ueber die ersten ~3.5 Minuten
	var types: Array[String] = ["cubicle_drone"]
	if _arena_timer > 45.0:
		types.append("spam_bot")
	if _arena_timer > 60.0:
		types.append("corpo_drone")
	if _arena_timer > 90.0:
		types.append("corpo_agent")
	if _arena_timer > 135.0:
		types.append("patch_tuesday")
	if _arena_timer > 165.0:
		types.append("firewall")
	if _arena_timer > 190.0:
		types.append("hopper_zecke")
	if _arena_timer > 210.0:
		types.append("clipboard_karen")
	if _arena_timer > 270.0:
		types.append("abteilungsleiter")
		types.append("printer_jam")

	# In Endless Mode: alle Elite-Typen + hoehere Basis-Wellen-Groesse
	if _endless_mode:
		for elite in ENDLESS_ELITE_TYPES:
			if not types.has(elite):
				types.append(elite)

	# Wellen-Groesse: normal skaliert ueber 9 Min; in Endless +2 pro Welle (max 15)
	var wave_size: int
	if _endless_mode:
		wave_size = clampi(7 + _endless_wave, 7, 15)
	else:
		wave_size = clampi(roundi((1 + int(_arena_timer / 90.0)) * 1.375), 1, 11)

	for i in range(wave_size):
		if alive >= max_e:
			break
		var type_name: String = types.pick_random()
		var scene: PackedScene = ENEMY_SCENES.get(type_name)
		if not scene:
			continue
		var enemy: Node = scene.instantiate()
		if RunManager and RunManager.enemy_hp_multiplier != 1.0:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.max_hp *= RunManager.enemy_hp_multiplier
		room.add_child(enemy)
		enemy.global_position = _get_spawn_position()
		# HP-Skalierung im Endless Mode
		if _endless_mode and _endless_hp_multiplier > 1.0:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.set_max_hp(roundi(hc.max_hp * _endless_hp_multiplier), true)
		alive += 1
	EnemyQueryCache.invalidate()
```

- [ ] **Step 3: Verify parse**

```bash
cd "C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle" && godot --headless --check-only 2>&1 | grep -i "arena_main"
```
Expected: no output.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/arena_main.gd
git commit -m "fix(perf): prevent spawn-cap overshoot with local alive counter + cache invalidate"
```

---

##### Task 2: Fix steam_manager.gd — serialize leaderboard requests + failed-request cleanup

**Files:**
- Modify: `meat-machine-cycle/scripts/core/steam_manager.gd` (~lines 140–187)

**Why:** The current implementation infers which leaderboard name matches a callback by FIFO order in `_pending_leaderboard_names`. If Steam skips or delays a request, the wrong handle ends up under the wrong name. Fix: track the single active request explicitly; only dispatch the next one when the current is resolved or failed.

The quick win is included here: when `found == 0`, the active request must be cleared so subsequent requests are not permanently blocked.

- [ ] **Step 1: Read the leaderboard section**

Read `C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle\scripts\core\steam_manager.gd` lines 138–190.

- [ ] **Step 2: Replace the leaderboard section**

Replace the block from the `# ─── Steam Leaderboards` comment through `_on_leaderboard_found` (keeping `upload_leaderboard_score` intact):

```gdscript
### ─── Steam Leaderboards ─────────────────────────────────────────────────────

#### Leaderboard-Handles (Name -> Handle-Integer). Gefuellt via _on_leaderboard_found.
var _leaderboard_handles: Dictionary = {}

#### Serialisierter Request-Queue: nur ein Steam-Request gleichzeitig aktiv.
var _queued_leaderboard_requests: Array[Dictionary] = []
var _active_leaderboard_request: Dictionary = {}

#### Signal: wird emittiert wenn ein Leaderboard-Handle gefunden/erstellt wurde.
signal leaderboard_ready(name: String, handle: int)


#### Sucht oder erstellt ein Leaderboard. Resultat via leaderboard_ready-Signal.
#### sort_method: 0=None, 1=Ascending, 2=Descending.
#### display_type: 1=Numeric, 2=TimeSeconds, 3=TimeMilliseconds.
func find_or_create_leaderboard(lb_name: String, sort_method: int = 2, display_type: int = 1) -> void:
	if not is_available:
		return
	if lb_name in _leaderboard_handles:
		leaderboard_ready.emit(lb_name, _leaderboard_handles[lb_name])
		return
	_queued_leaderboard_requests.append({
		"name": lb_name,
		"sort_method": sort_method,
		"display_type": display_type,
	})
	_dispatch_next_leaderboard_request()


func _dispatch_next_leaderboard_request() -> void:
	if not _active_leaderboard_request.is_empty() or _queued_leaderboard_requests.is_empty():
		return
	_active_leaderboard_request = _queued_leaderboard_requests.pop_front()
	var steam = Engine.get_singleton("Steam")
	if not steam.is_connected("leaderboard_find_result", _on_leaderboard_found):
		steam.connect("leaderboard_find_result", _on_leaderboard_found)
	steam.call(
		"findOrCreateLeaderboard",
		_active_leaderboard_request["name"],
		_active_leaderboard_request["sort_method"],
		_active_leaderboard_request["display_type"]
	)


func _on_leaderboard_found(lb_handle: int, found: int) -> void:
	if _active_leaderboard_request.is_empty():
		return
	var lb_name: String = _active_leaderboard_request["name"]
	_active_leaderboard_request = {}
	if found == 0:
		push_warning("[SteamManager] Leaderboard '%s' nicht gefunden." % lb_name)
	else:
		_leaderboard_handles[lb_name] = lb_handle
		leaderboard_ready.emit(lb_name, lb_handle)
	_dispatch_next_leaderboard_request()
```

- [ ] **Step 3: Verify parse**

```bash
cd "C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle" && godot --headless --check-only 2>&1 | grep -i "steam_manager"
```
Expected: no output.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/scripts/core/steam_manager.gd
git commit -m "fix(steam): serialize leaderboard requests, fix failed-request wedge on found==0"
```

---

##### Task 3: Fix weapon_base.gd — route query helpers through _snapshot_enemies()

**Files:**
- Modify: `meat-machine-cycle/scripts/weapons/weapon_base.gd` (~lines 143–158, 229–258)

**Why:** `_physics_process` builds `_enemies_snapshot_cache` every frame, but `_find_nearest_enemy`, `_get_enemies_in_radius`, and `_get_enemies_in_cone` all bypass it and call `EnemyQueryCache.get_enemies()` directly. That makes the per-weapon snapshot pointless. Fix: route all three helpers through `_snapshot_enemies()`.

- [ ] **Step 1: Read the file**

Read `C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle\scripts\weapons\weapon_base.gd` lines 140–260.

- [ ] **Step 2: Fix `_find_nearest_enemy`**

Current (line ~147):
```gdscript
func _find_nearest_enemy() -> Node2D:
	if not _owner_body or not is_instance_valid(_owner_body):
		return null
	var enemies := EnemyQueryCache.get_enemies()
	var closest: Node2D = null
	var closest_dist_sq: float = INF
	for e: Node in enemies:
		if not is_instance_valid(e) or not e is Node2D:
			continue
		var dist_sq := _owner_body.global_position.distance_squared_to((e as Node2D).global_position)
		if dist_sq < closest_dist_sq:
			closest_dist_sq = dist_sq
			closest = e as Node2D
	return closest
```

Required:
```gdscript
func _find_nearest_enemy() -> Node2D:
	if not _owner_body or not is_instance_valid(_owner_body):
		return null
	var closest: Node2D = null
	var closest_dist_sq: float = INF
	for enemy: Node2D in _snapshot_enemies():
		if not is_instance_valid(enemy):
			continue
		var dist_sq := _owner_body.global_position.distance_squared_to(enemy.global_position)
		if dist_sq < closest_dist_sq:
			closest_dist_sq = dist_sq
			closest = enemy
	return closest
```

- [ ] **Step 3: Fix `_get_enemies_in_radius`**

Current (line ~229):
```gdscript
func _get_enemies_in_radius(radius: float, from_pos: Vector2 = Vector2.INF) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var origin := _owner_body.global_position if from_pos == Vector2.INF else from_pos
	for e: Node in EnemyQueryCache.get_enemies():
		if not is_instance_valid(e) or not e is Node2D:
			continue
		if origin.distance_to((e as Node2D).global_position) <= radius:
			result.append(e as Node2D)
	return result
```

Required:
```gdscript
func _get_enemies_in_radius(radius: float, from_pos: Vector2 = Vector2.INF) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var origin := _owner_body.global_position if from_pos == Vector2.INF else from_pos
	for enemy: Node2D in _snapshot_enemies():
		if not is_instance_valid(enemy):
			continue
		if origin.distance_to(enemy.global_position) <= radius:
			result.append(enemy)
	return result
```

- [ ] **Step 4: Fix `_get_enemies_in_cone`**

Current (line ~243):
```gdscript
func _get_enemies_in_cone(direction: Vector2, half_angle_rad: float, range_px: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not _owner_body or not is_instance_valid(_owner_body):
		return result
	var dir_norm := direction.normalized()
	for e: Node in EnemyQueryCache.get_enemies():
		if not is_instance_valid(e) or not e is Node2D:
			continue
		var enemy := e as Node2D
		var to_enemy := enemy.global_position - _owner_body.global_position
		...
```

Required (replace only the for-loop line and the cast — keep all subsequent logic intact):
```gdscript
func _get_enemies_in_cone(direction: Vector2, half_angle_rad: float, range_px: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not _owner_body or not is_instance_valid(_owner_body):
		return result
	var dir_norm := direction.normalized()
	for enemy: Node2D in _snapshot_enemies():
		if not is_instance_valid(enemy):
			continue
		var to_enemy := enemy.global_position - _owner_body.global_position
		if to_enemy.length() > range_px:
			continue
		if to_enemy.length() < 0.01:
			result.append(enemy)
			continue
		if absf(dir_norm.angle_to(to_enemy.normalized())) <= half_angle_rad:
			result.append(enemy)
	return result
```

- [ ] **Step 5: Verify parse**

```bash
cd "C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle" && godot --headless --check-only 2>&1 | grep -i "weapon_base"
```
Expected: no output.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/scripts/weapons/weapon_base.gd
git commit -m "fix(perf): route weapon query helpers through _snapshot_enemies() instead of EnemyQueryCache"
```

---

##### Task 4: Fix achievement_tracker.gd — merge persisted totals with current-run counters

**Files:**
- Modify: `meat-machine-cycle/scripts/core/achievement_tracker.gd` (~lines 202–250)

**Why:** `_check_total_kills`, `_check_boss_count`, and `_check_unique_upgrades` read only from `MetaProgression`, which is only updated on `run_ended`. Mid-run thresholds silently fail to unlock. Fix: add helper functions that merge persisted state with `RunManager` current-run counters.

RunManager fields available: `kills_this_run: int`, `bosses_killed: int`, `applied_upgrade_ids: Array[StringName]`.

- [ ] **Step 1: Read the file**

Read `C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle\scripts\core\achievement_tracker.gd` lines 192–255.

- [ ] **Step 2: Add the three helper functions**

Add these three helpers before `_check_total_kills` (around line 202):

```gdscript
func _current_total_kills() -> int:
	return MetaProgression.total_kills_all_time + (RunManager.kills_this_run if RunManager else 0)


func _current_total_bosses() -> int:
	return MetaProgression.total_bosses_killed + (RunManager.bosses_killed if RunManager else 0)


func _current_unique_upgrade_count() -> int:
	var seen: Array[StringName] = MetaProgression.total_unique_upgrade_ids.duplicate()
	if RunManager:
		for uid: StringName in RunManager.applied_upgrade_ids:
			if not seen.has(uid):
				seen.append(uid)
	return seen.size()
```

- [ ] **Step 3: Update `_check_total_kills` to use the helper**

Current:
```gdscript
func _check_total_kills() -> void:
	var kills := MetaProgression.total_kills_all_time
	if kills >= 5000:
		unlock(&"betriebsklima")
	if kills >= 20000:
		unlock(&"volkszorn")
```

Required:
```gdscript
func _check_total_kills() -> void:
	var kills := _current_total_kills()
	if kills >= 5000:
		unlock(&"betriebsklima")
	if kills >= 20000:
		unlock(&"volkszorn")
```

- [ ] **Step 4: Update `_check_boss_count` to use the helper**

Current:
```gdscript
func _check_boss_count() -> void:
	var bosses := MetaProgression.total_bosses_killed
	if bosses >= 5:
		unlock(&"mittleres_management")
	if bosses >= 15:
		unlock(&"reorganisation")
```

Required:
```gdscript
func _check_boss_count() -> void:
	var bosses := _current_total_bosses()
	if bosses >= 5:
		unlock(&"mittleres_management")
	if bosses >= 15:
		unlock(&"reorganisation")
```

- [ ] **Step 5: Update `_check_unique_upgrades` to use the helper**

Current:
```gdscript
func _check_unique_upgrades() -> void:
	var count := MetaProgression.total_unique_upgrade_ids.size()
	if count >= 20:
		unlock(&"upgrade_junkie")
	if count >= 50:
		unlock(&"upgrade_sucht")
```

Required:
```gdscript
func _check_unique_upgrades() -> void:
	var count := _current_unique_upgrade_count()
	if count >= 20:
		unlock(&"upgrade_junkie")
	if count >= 50:
		unlock(&"upgrade_sucht")
```

- [ ] **Step 6: Verify parse**

```bash
cd "C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle" && godot --headless --check-only 2>&1 | grep -i "achievement_tracker"
```
Expected: no output.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/scripts/core/achievement_tracker.gd
git commit -m "fix(achievements): merge persisted totals with current-run counters for mid-run unlocks"
```

---

##### Task 5: Fix arena_room_decorator.gd — SLOTS_PER_TILE constant

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/arena_room_decorator.gd` (~lines 37, 176–177)

**Why:** The comment on line 37 says "2 Slots pro Tile" and the key math uses `* 2`, but `range(1)` only spawns one slot. The comment and multiplier are stale. Fix: introduce `const SLOTS_PER_TILE := 1` and use it everywhere so future changes stay consistent.

- [ ] **Step 1: Read the file**

Read `C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle\scripts\rooms\arena_room_decorator.gd` lines 1–50 and 163–185.

- [ ] **Step 2: Add the constant after the class declaration / before `@export` vars**

Add near the top of the class (after `class_name ArenaRoomDecorator` line and shader preload):

```gdscript
const SLOTS_PER_TILE: int = 1
```

- [ ] **Step 3: Update the comment on active_decorations (line ~37)**

Current:
```gdscript
#### Schlüssel: Vector2i(tile_pos.x * 2 + sub_slot, tile_pos.y) — 2 Slots pro Tile
var active_decorations: Dictionary = {}
```

Required:
```gdscript
#### Schluessel: Vector2i(tile_pos.x * SLOTS_PER_TILE + sub_slot, tile_pos.y)
var active_decorations: Dictionary = {}
```

- [ ] **Step 4: Update `_spawn_decorations_around_player` loop (line ~176–177)**

Current:
```gdscript
for sub in range(1):
	var slot_key := Vector2i(tile_pos.x * 2 + sub, tile_pos.y)
```

Required:
```gdscript
for sub in range(SLOTS_PER_TILE):
	var slot_key := Vector2i(tile_pos.x * SLOTS_PER_TILE + sub, tile_pos.y)
```

- [ ] **Step 5: Verify parse**

```bash
cd "C:\Users\matth\OneDrive\Dokumente\GitHub\MMC\meat-machine-cycle" && godot --headless --check-only 2>&1 | grep -i "arena_room_decorator"
```
Expected: no output.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/arena_room_decorator.gd
git commit -m "fix(readability): introduce SLOTS_PER_TILE constant in ArenaRoomDecorator"
```

---

#### Self-Review

**Spec coverage:**
- Finding 1 (arena spawn cap): Task 1 ✓
- Finding 2 (Steam leaderboard serialization + found==0 quick win): Task 2 ✓
- Finding 3 (weapon snapshot unused): Task 3 ✓
- Finding 4 (achievement stale totals): Task 4 ✓
- Finding 5 (SLOTS_PER_TILE drift): Task 5 ✓
- Quick win meta_progression double-save: not implemented — not a correctness issue, deferring

**Placeholders:** None.

**Type consistency:** All method names and field names (`kills_this_run`, `bosses_killed`, `applied_upgrade_ids`) confirmed against `run_manager.gd`. `_snapshot_enemies()` return type is `Array[Node2D]` — loop variables typed as `Node2D` in all three helpers. `_active_leaderboard_request` and `_queued_leaderboard_requests` types consistent throughout Task 2.

### Sprite Size Audit + Re-Slicing Implementation Plan

<details><summary>Sources</summary>

- `docs/superpowers/plans/2026-04-20-sprite-size-audit.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Re-slice 24 misalokierte Prop-Atlanten korrekt und bake alle Decoration/Destructible-Sprites auf das Welt-Größenverhältnis 1m = 42 Welt-Pixel (Klaus = 75px = 1.80m).

**Architecture:** Pipeline aus drei Tools im Verzeichnis `docs/superpowers/plans/artifacts/`:
1. `spritesheet_slicer_v2.py` (alpha/grid/skip Modi via YAML-Config) → Einzel-PNGs in `<base>_sliced/`
2. `sprite_catalog.py` → TSV mit native_size + inferred_category pro PNG
3. `sprite_size_baker.py` → resize PNG via PIL (LANCZOS oder NEAREST), backup nach `.archive/`

Reference Tabellen als YAML neben den Tools, Designer kann manuell editieren.

**Tech Stack:** Python 3 + PIL/Pillow + Godot 4.6 (für Verifikation und Re-Import). Alle Pfade relativ zu `meat-machine-cycle/`.

---

#### File Structure

| Pfad | Verantwortung | Erzeugt in |
|------|---------------|------------|
| `docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py` | Slicing-Tool mit alpha/grid/skip | Task 2 |
| `docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml` | Per-File Slicing-Konfig | Task 2 |
| `docs/superpowers/plans/artifacts/sprite_catalog.py` | Native-Size-Messung + Kategorie-Heuristik | Task 3 |
| `docs/superpowers/plans/artifacts/sprite_catalog.tsv` | Output: file × native_size × category | Task 3 |
| `docs/superpowers/plans/artifacts/sprite_categories.yaml` | Designer-Override für ambige Kategorien | Task 4 |
| `docs/superpowers/plans/artifacts/sprite_reference_table.yaml` | Real-World-Höhen pro Kategorie | Task 4 |
| `docs/superpowers/plans/artifacts/sprite_size_baker.py` | Resize-Tool | Task 5 |
| `docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv` | Output: was wurde wie geresized | Task 5 |
| `meat-machine-cycle/scenes/dev/sprite_size_audit.tscn` | Visual-Verify-Scene mit Klaus + Sprites | Task 6 |
| `meat-machine-cycle/scripts/dev/sprite_size_audit_controller.gd` | Lädt Sprites + arrangiert + macht Screenshot | Task 6 |

---

#### Task 1: Phase 0 — Revert kaputte Slices + Cleanup

**Files:**
- Revert: commit `c4509a3` (`feat(assets): slice 24 tileset spritesheets into 476 individual cells`)

- [ ] **Step 1: Verify Branch + sauberer Status**

```bash
cd /home/itiger013/Dokumente/Github/MMC
git status --short | head -5
git log --oneline -10
```

Expected: Working-tree sauber (oder nur unrelated WIP-Änderungen). Branch = main.

- [ ] **Step 2: Find commit hash** (Slicer v1 Commit)

```bash
git log --all --oneline | grep "slice 24 tileset" | head -1
```

Expected: Output zeigt Hash + Subject. Nimm diesen Hash für Step 3.

- [ ] **Step 3: Revert via git revert**

```bash
SLICE_COMMIT=$(git log --all --oneline | grep "slice 24 tileset" | head -1 | cut -d' ' -f1)
echo "Reverting $SLICE_COMMIT"
git revert --no-edit "$SLICE_COMMIT"
```

Expected: Neuer Revert-Commit erstellt. Ca. 970 Files (476 PNGs + 476 .imports + ein paar Skripts) gelöscht.

- [ ] **Step 4: Verify Cleanup**

```bash
find meat-machine-cycle/assets/biomes -type d -name "*_sliced" | wc -l
```

Expected: **0** — alle alten _sliced/ Subfolder weg.

Aber NICHT `motivational_poster_sliced/` löschen (das wurde später korrekt mit 5×2 reslicet, in commit nach c4509a3).

```bash
ls meat-machine-cycle/assets/biomes/01_office/decorations/motivational_poster_sliced/ 2>&1 | head
```

Expected: 10 cells noch da.

- [ ] **Step 5: Re-Import und Sanity-Check**

```bash
cd meat-machine-cycle
timeout 60 godot --headless --import 2>&1 | tail -2
timeout 30 godot --headless --check-only 2>&1 | grep -iE "ERROR|SCRIPT ERROR" | grep -v "WeaponData\|CharacterData\|RunMapData\|EnemyData\|UpgradeData\|StatusEffectData\|Unicode parsing" | head -5
```

Expected: Keine neuen Errors.

---

#### Task 2: Phase 1 — Slicer v2 schreiben + Konfig + Re-Slice

**Files:**
- Create: `docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py`
- Create: `docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml`

- [ ] **Step 1: YAML-Konfig schreiben**

Erstelle `docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml`:

```yaml
### Per-File Slicing-Konfig nach Spec §4.1.
### Modes: alpha | grid | skip
### Default-BG (für alpha-Modus): magenta #FF00FF mit ±16 Toleranz.

defaults:
  bg_color: [255, 0, 255]
  bg_tolerance: 16
  min_cell_pixels: 96
  output_subdir_suffix: "_sliced"

files:
  # Klasse A — Prop-Atlanten 3×3 (alpha-Detection schneidet zuverlässig wenn BG magenta ist)
  biomes/01_office/tiles/slices/buero_assets_01.png:
    mode: alpha
  biomes/01_office/tiles/slices/schreibtische2.png:
    mode: alpha
  biomes/02_server_room/tiles/slices/prop_01.png:
    mode: alpha
  biomes/02_server_room/tiles/slices/server_room_props_a.png:
    mode: alpha
  biomes/02_server_room/tiles/slices/server_room_props_b.png:
    mode: alpha
  biomes/02_server_room/tiles/slices/server_room_props_c.png:
    mode: alpha
  biomes/03_ceo/tiles/slices/ceo_props_a.png:
    mode: alpha
  biomes/03_ceo/tiles/slices/ceo_props_b.png:
    mode: alpha
  biomes/04_cafeteria/tiles/slices/kantine_assets_01.png:
    mode: alpha
  biomes/05_fleshtek_lab/tiles/slices/fleshtek_objects_01.png:
    mode: alpha
  biomes/06_recycling/tiles/slices/objects_paperless_01.png:
    mode: alpha
  biomes/09_cloud/tiles/cloud_tiles1.png:
    mode: alpha

  # Klasse C — Mixed Layout, alpha funktioniert auch (variable BBoxes)
  biomes/01_office/tiles/new_office_tileset.png:
    mode: alpha

  # Klasse D — 3×3 Floor-Variants (alpha schneidet schlecht weil keine echte BG-Color)
  biomes/04_cafeteria/tiles/slices/kantine_floor_tiles.png:
    mode: grid
    cols: 3
    rows: 3

  # Klasse B — Floor-Atlanten (Godot TileSet-Quellen) → SKIP
  biomes/02_server_room/tiles/server_room2.png:
    mode: skip
    reason: "Floor-Atlas, gehört in Godot TileSetAtlasSource"
  biomes/02_server_room/tiles/server_room_tiles_all.png:
    mode: skip
    reason: "Floor-Atlas, gehört in Godot TileSetAtlasSource"
  biomes/03_ceo/tiles/ceo_floor.png:
    mode: skip
    reason: "Parquet-Floor-Atlas"
  biomes/03_ceo/tiles/ceo_floor2.png:
    mode: skip
    reason: "Parquet-Floor-Atlas"
  biomes/05_fleshtek_lab/tiles/lab1.png:
    mode: skip
    reason: "Lab-Floor-Atlas"
  biomes/06_recycling/tiles/paperless_tiles_01.png:
    mode: skip
    reason: "Floor-Atlas"
  biomes/06_recycling/tiles/paperless_tiles_02.png:
    mode: skip
    reason: "Floor-Atlas"
  biomes/07_fleshtek_outpost/tiles/outpost_tiles.png:
    mode: skip
    reason: "Floor-Atlas"
  biomes/08_gym/tiles/gym_tileset1.png:
    mode: skip
    reason: "Floor-Atlas"
  biomes/08_gym/tiles/gym_tileset2.png:
    mode: skip
    reason: "Floor-Atlas"
```

- [ ] **Step 2: Slicer-Tool schreiben**

Erstelle `docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py`:

```python
#!/usr/bin/env python3
"""Spritesheet Slicer v2 — alpha-detection / grid / skip per YAML-config.

Reads spritesheet_slicer_config.yaml. For each entry:
- mode: alpha → connected-component on BG-color, output one PNG per blob
- mode: grid → cols×rows uniform slice
- mode: skip → ignore

Output: <source_dir>/<base>_sliced/<base>_obj_NN.png  (alpha mode)
        <source_dir>/<base>_sliced/<base>_r<row>_c<col>.png  (grid mode)

Originals are preserved.
"""
from __future__ import annotations
import argparse
import sys
from pathlib import Path

import yaml
from PIL import Image
import numpy as np
from scipy import ndimage


def slice_alpha(src_path: Path, out_dir: Path, bg_color: tuple, tolerance: int, min_cell: int) -> int:
    """Detect connected non-BG components, output bbox-cropped PNGs. Returns count."""
    img = Image.open(src_path).convert("RGBA")
    arr = np.array(img)  # H × W × 4
    rgb = arr[..., :3]
    alpha = arr[..., 3]
    # Pixel = "FG" wenn entweder Alpha < 255 ist KEIN BG-Marker, sondern wenn Alpha > 0
    # UND RGB nicht in BG-Toleranz liegt.
    diff = np.abs(rgb.astype(int) - np.array(bg_color)).max(axis=-1)
    is_bg = (diff <= tolerance) | (alpha == 0)
    is_fg = ~is_bg
    # Erode 1px to remove anti-alias noise around objects
    is_fg = ndimage.binary_erosion(is_fg, iterations=1)
    labels, n = ndimage.label(is_fg, structure=np.ones((3, 3), int))
    count = 0
    bboxes = []
    for label_id in range(1, n + 1):
        ys, xs = np.where(labels == label_id)
        if ys.size == 0:
            continue
        y0, y1 = ys.min(), ys.max() + 1
        x0, x1 = xs.min(), xs.max() + 1
        if (y1 - y0) < min_cell or (x1 - x0) < min_cell:
            continue
        bboxes.append((y0, x0, y1, x1))
    # Sort row-major (top-to-bottom, then left-to-right) using row-band heuristic
    bboxes.sort(key=lambda b: (b[0] // (min_cell // 2), b[1]))
    for i, (y0, x0, y1, x1) in enumerate(bboxes, start=1):
        cell = img.crop((x0, y0, x1, y1))
        out_dir.mkdir(parents=True, exist_ok=True)
        out_name = f"{src_path.stem}_obj_{i:02d}.png"
        cell.save(out_dir / out_name, "PNG")
        count += 1
    return count


def slice_grid(src_path: Path, out_dir: Path, cols: int, rows: int) -> int:
    """Uniform grid slice into cols × rows cells."""
    img = Image.open(src_path)
    w, h = img.size
    cw, ch = w // cols, h // rows
    out_dir.mkdir(parents=True, exist_ok=True)
    for r in range(rows):
        for c in range(cols):
            cell = img.crop((c * cw, r * ch, (c + 1) * cw, (r + 1) * ch))
            cell.save(out_dir / f"{src_path.stem}_r{r}_c{c}.png", "PNG")
    return cols * rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--config", default="docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml")
    ap.add_argument("--root", default="meat-machine-cycle/assets")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    cfg = yaml.safe_load(Path(args.config).read_text())
    defaults = cfg.get("defaults", {})
    bg_color = tuple(defaults.get("bg_color", [255, 0, 255]))
    bg_tol = int(defaults.get("bg_tolerance", 16))
    min_cell = int(defaults.get("min_cell_pixels", 96))
    suffix = defaults.get("output_subdir_suffix", "_sliced")

    root = Path(args.root).resolve()
    files = cfg.get("files", {})
    print(f"Slicer v2 — {len(files)} entries  ({'DRY' if args.dry_run else 'EXECUTE'})")

    counts = {"alpha": 0, "grid": 0, "skip": 0, "missing": 0, "cells": 0}
    for rel, entry in files.items():
        src = root / rel
        mode = entry.get("mode", "skip")
        if mode == "skip":
            print(f"  [SKIP] {rel}  ({entry.get('reason', '')})")
            counts["skip"] += 1
            continue
        if not src.exists():
            print(f"  [MISSING] {rel}")
            counts["missing"] += 1
            continue
        out_dir = src.parent / f"{src.stem}{suffix}"
        if args.dry_run:
            print(f"  [DRY-{mode.upper()}] {rel} -> {out_dir.relative_to(root)}/...")
            counts[mode] += 1
            continue
        if mode == "alpha":
            n = slice_alpha(
                src, out_dir,
                tuple(entry.get("bg_color", bg_color)),
                int(entry.get("bg_tolerance", bg_tol)),
                int(entry.get("min_cell", min_cell)),
            )
        elif mode == "grid":
            n = slice_grid(src, out_dir, int(entry["cols"]), int(entry["rows"]))
        else:
            print(f"  [ERROR] unknown mode {mode!r} for {rel}")
            continue
        print(f"  [{mode.upper()}] {rel} -> {n} cells in {out_dir.relative_to(root)}/")
        counts[mode] += 1
        counts["cells"] += n

    print()
    print(f"=== Summary ===")
    print(f"  alpha mode: {counts['alpha']} files")
    print(f"  grid mode:  {counts['grid']} files")
    print(f"  skipped:    {counts['skip']} files")
    print(f"  missing:    {counts['missing']} files")
    print(f"  total cells: {counts['cells']}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 3: Dependencies sicherstellen**

```bash
python3 -c "import yaml, numpy, scipy.ndimage; print('deps ok')"
```

Expected: `deps ok`. Falls Fehler:

```bash
pipx install --include-deps pyyaml numpy scipy 2>&1 | tail -3
### Oder:
pip install --user pyyaml numpy scipy
```

- [ ] **Step 4: Dry-Run zum Konfig-Sanity-Check**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py --dry-run | tail -25
```

Expected: 14 alpha + 1 grid + 10 skip Einträge ohne `[MISSING]` oder `[ERROR]`.

- [ ] **Step 5: Real Run**

```bash
python3 docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py | tee /tmp/slicer_v2.log | tail -10
```

Expected: ~14 Files alpha-gesliced (jeweils 9 Zellen → ~126 Cells), 1 grid (9 Cells), Total ~135-145 cells (statt 476 von v1!). Output unter `<base>_sliced/`.

- [ ] **Step 6: Spot-Check ein gesliced File**

```bash
ls meat-machine-cycle/assets/biomes/01_office/tiles/slices/buero_assets_01_sliced/ | head
```

Expected: `buero_assets_01_obj_01.png` ... `_obj_09.png` (9 Files). Falls Anzahl ≠ 9: BG-Tolerance anpassen oder mode auf `grid` mit cols/rows=3.

- [ ] **Step 7: Re-Import + Verify**

```bash
cd meat-machine-cycle && timeout 120 godot --headless --import 2>&1 | tail -2
timeout 30 godot --headless --check-only 2>&1 | grep -iE "ERROR|SCRIPT ERROR" | grep -v "WeaponData\|CharacterData\|RunMapData\|EnemyData\|UpgradeData\|StatusEffectData\|Unicode parsing" | head -5
cd ..
```

Expected: Keine neuen Errors.

- [ ] **Step 8: Commit**

```bash
git add docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py \
        docs/superpowers/plans/artifacts/spritesheet_slicer_config.yaml \
        meat-machine-cycle/assets/biomes/
git commit -m "feat(assets): slicer v2 with alpha-detection + per-file YAML config

Replaces v1's naive grid heuristic. 14 prop atlases sliced via
connected-component analysis on magenta background, 1 floor-variant
sheet via 3x3 grid, 10 floor atlases skipped (Godot TileSet sources).
Output: ~135 cells in <base>_sliced/ subfolders.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>"
```

---

#### Task 3: Phase 2 — Sprite Catalog (auto-measure + categorize)

**Files:**
- Create: `docs/superpowers/plans/artifacts/sprite_catalog.py`
- Create: `docs/superpowers/plans/artifacts/sprite_catalog.tsv`

- [ ] **Step 1: Catalog-Tool schreiben**

Erstelle `docs/superpowers/plans/artifacts/sprite_catalog.py`:

```python
#!/usr/bin/env python3
"""Sprite Catalog — sammelt Decoration/Destructible-Sprite-Metadaten.

Walks biomes/<NN>/{decorations,destructibles,tiles}/<base>_sliced/*.png
plus alle direkten <base>.png in decorations/ und destructibles/.
Misst trimmed BBox + heuristic-categorizes via filename keywords.

Output TSV: file_relpath \t native_w \t native_h \t trimmed_w \t trimmed_h \t category
"""
from __future__ import annotations
import argparse
import re
import sys
from pathlib import Path
from PIL import Image, ImageChops

### Keyword → Kategorie. Ordnung wichtig (längere Keywords zuerst), erste Treffer gewinnt.
KEYWORD_RULES = [
    # Office
    (r"\bbuero_assets\b|\baktenschrank\b|filing_cabinet", "filing_cabinet"),
    (r"\bbuerostuhl\b|office_chair|\bchair\b", "office_chair"),
    (r"\bschreibtisch\b|\bdesk\b|computer_desk", "desk"),
    (r"trennwand|cubicle|partition", "cubicle_wall"),
    (r"pflanze|potted_plant|\bplant\b", "potted_plant"),
    (r"muelleimer|trash|wastebasket|papierkorb", "trash_bin"),
    (r"whiteboard|cork_board", "whiteboard"),
    (r"drucker|printer", "printer"),
    (r"wasserspender|water_dispenser|water_cooler", "water_cooler"),
    (r"motivational_poster", "poster_large"),
    # Server room
    (r"server_rack|server_kopf|kabelbaum|cable_bundle", "server_rack"),
    (r"klimaanlage|air_conditioner|aircon", "ac_floor"),
    # CEO
    (r"\bcouch\b|sofa", "couch"),
    (r"ceo_desk|ceo_schreibtisch|exec_desk", "exec_desk"),
    (r"coat_rack|kleiderstaender|garderobe", "coat_rack"),
    # Cafeteria
    (r"\bkasse\b|register|cash_register", "register"),
    (r"vending|automat", "vending_machine"),
    (r"mikrowelle|microwave", "microwave"),
    (r"suppentopf|stockpot|kessel", "stockpot"),
    (r"tellerstapel|plate_stack", "plate_stack"),
    (r"nass_schild|wet_floor", "wet_floor_sign"),
    (r"\btablett\b|tray", "tray"),
    (r"\btisch\b|\btable\b|esstisch", "table"),
    (r"ofen|oven", "oven"),
    # Fleshtek
    (r"blood_machine|centrifuge|zentrifuge", "centrifuge"),
    (r"specimen|jar", "specimen_jar"),
    # Gym
    (r"protein_dispenser|protein_shaker", "protein_dispenser"),
    (r"kettlebell|hantel", "kettlebell"),
    (r"treadmill|laufband", "treadmill"),
    (r"spinning_bike", "spinning_bike"),
    # Recycling
    (r"heal_drop|notfallkoffer", "health_pickup_object"),
    (r"xp_drop|gem", "xp_pickup_object"),
    # Cloud
    (r"server_node|cloud_object", "cloud_node"),
    # Generic / fallback
    (r"hdd|festplatte", "hdd"),
    (r"\bcomputer\b", "computer"),
]


def trim_bbox(img: Image.Image) -> tuple[int, int, int, int] | None:
    """Return trimmed bbox (left, top, right, bottom) of non-transparent / non-magenta region."""
    rgba = img.convert("RGBA")
    bg = Image.new("RGBA", rgba.size, (255, 0, 255, 0))
    diff = ImageChops.difference(rgba, bg)
    bbox = diff.getbbox()
    if bbox is not None:
        return bbox
    # Fallback: alpha-only
    alpha = rgba.split()[-1]
    return alpha.getbbox()


def classify(filename: str) -> str:
    name = filename.lower()
    for pattern, category in KEYWORD_RULES:
        if re.search(pattern, name):
            return category
    return "UNKNOWN"


def collect_files(root: Path):
    """Yield (rel_path, abs_path) for all decoration-candidate PNGs."""
    biomes = root / "biomes"
    for biome in sorted(biomes.iterdir()):
        if not biome.is_dir():
            continue
        for sub in ["decorations", "destructibles"]:
            d = biome / sub
            if not d.exists():
                continue
            for p in sorted(d.rglob("*.png")):
                if "_sliced" in str(p) or p.parent.name.endswith("_sliced"):
                    pass  # include sliced too
                rel = p.relative_to(root)
                yield str(rel), p
        # Also include sliced subfolders inside tiles/
        for sliced_dir in sorted((biome / "tiles").rglob("*_sliced")):
            for p in sorted(sliced_dir.glob("*.png")):
                rel = p.relative_to(root)
                yield str(rel), p


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="meat-machine-cycle/assets")
    ap.add_argument("--out", default="docs/superpowers/plans/artifacts/sprite_catalog.tsv")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    out_path = Path(args.out)
    out_path.parent.mkdir(parents=True, exist_ok=True)

    rows = []
    for rel, abs_path in collect_files(root):
        try:
            with Image.open(abs_path) as im:
                im.load()
                native_w, native_h = im.size
                bbox = trim_bbox(im)
                if bbox:
                    tw = bbox[2] - bbox[0]
                    th = bbox[3] - bbox[1]
                else:
                    tw, th = native_w, native_h
        except Exception as e:
            print(f"  [ERROR] {rel}: {e}", file=sys.stderr)
            continue
        category = classify(Path(rel).stem)
        rows.append((rel, native_w, native_h, tw, th, category))

    with out_path.open("w") as f:
        f.write("file_relpath\tnative_w\tnative_h\ttrimmed_w\ttrimmed_h\tcategory\n")
        for r in rows:
            f.write("\t".join(str(x) for x in r) + "\n")

    n_unknown = sum(1 for r in rows if r[5] == "UNKNOWN")
    print(f"Catalog: {len(rows)} files, {n_unknown} UNKNOWN (need manual category)")
    print(f"Output: {out_path}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 2: Run Catalog**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 docs/superpowers/plans/artifacts/sprite_catalog.py
wc -l docs/superpowers/plans/artifacts/sprite_catalog.tsv
```

Expected: ~135-145 Zeilen (Sliced cells) plus ein paar direkte decorations/destructibles. UNKNOWN-Anzahl wird ausgewiesen.

- [ ] **Step 3: UNKNOWN-Liste prüfen**

```bash
awk -F'\t' 'NR>1 && $6=="UNKNOWN" {print $1}' docs/superpowers/plans/artifacts/sprite_catalog.tsv | head -30
```

Diese Files brauchen manuelle Kategorie in Task 4. Erwartung: 10-50 UNKNOWN. Wenn >100: Keyword-Regeln in `sprite_catalog.py` erweitern, neu ausführen.

- [ ] **Step 4: Commit**

```bash
git add docs/superpowers/plans/artifacts/sprite_catalog.py \
        docs/superpowers/plans/artifacts/sprite_catalog.tsv
git commit -m "feat(assets): sprite catalog tool + initial scan

Walks all decoration/destructible/sliced sprites, measures native
+ trimmed bbox, classifies via filename keyword rules.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>"
```

---

#### Task 4: Phase 3 — Reference Table + Designer-Override

**Files:**
- Create: `docs/superpowers/plans/artifacts/sprite_reference_table.yaml`
- Create: `docs/superpowers/plans/artifacts/sprite_categories.yaml`

- [ ] **Step 1: Reference-Table-YAML schreiben**

Erstelle `docs/superpowers/plans/artifacts/sprite_reference_table.yaml`. Werte aus Spec §3:

```yaml
### Real-world Höhen (cm) pro Sprite-Kategorie.
### Welt-Pixel = cm * 0.42  (Klaus 1.80m = 75 Welt-Px → 1m = 42 px → 1cm ≈ 0.42 px)
### Diese Tabelle ist authoritativ. Bei neuen Kategorien hier ergänzen, nicht im Code.

px_per_cm: 0.42

categories:
  # Office
  filing_cabinet:    { height_cm: 140 }
  office_chair:      { height_cm: 90 }
  desk:              { height_cm: 75 }
  cubicle_wall:      { height_cm: 160 }
  potted_plant:      { height_cm: 120 }
  trash_bin:         { height_cm: 50 }
  whiteboard:        { height_cm: 100 }
  printer:           { height_cm: 100 }
  water_cooler:      { height_cm: 110 }
  poster_large:      { height_cm: 119 }
  hdd:               { height_cm: 4 }
  computer:          { height_cm: 45 }
  # Server room
  server_rack:       { height_cm: 200 }
  ac_floor:          { height_cm: 100 }
  ac_wall:           { height_cm: 30 }
  # CEO
  couch:             { height_cm: 80 }
  exec_desk:         { height_cm: 80 }
  coat_rack:         { height_cm: 180 }
  # Cafeteria
  register:          { height_cm: 35 }
  vending_machine:   { height_cm: 180 }
  microwave:         { height_cm: 35 }
  stockpot:          { height_cm: 40 }
  plate_stack:       { height_cm: 25 }
  wet_floor_sign:    { height_cm: 60 }
  tray:              { height_cm: 5 }
  table:             { height_cm: 75 }
  oven:              { height_cm: 90 }
  # Fleshtek
  centrifuge:        { height_cm: 60 }
  specimen_jar:      { height_cm: 30 }
  # Gym
  protein_dispenser: { height_cm: 110 }
  kettlebell:        { height_cm: 25 }
  treadmill:         { height_cm: 140 }
  spinning_bike:     { height_cm: 110 }
  # Recycling / pickups
  health_pickup_object: { height_cm: 30 }
  xp_pickup_object:     { height_cm: 20 }
  # Cloud
  cloud_node:        { height_cm: 200 }
```

- [ ] **Step 2: Category-Override-YAML scaffold**

Erstelle `docs/superpowers/plans/artifacts/sprite_categories.yaml`:

```yaml
### Manuelle Kategorie-Overrides für Files die der Auto-Klassifizierer
### (sprite_catalog.py) als UNKNOWN gelistet hat oder falsch zugeordnet hat.
### Format: file_relpath: category-name (muss in sprite_reference_table.yaml existieren)

overrides: {}
```

- [ ] **Step 3: UNKNOWN-Files in Override-YAML eintragen**

Nimm Output von Task 3 Step 3:

```bash
awk -F'\t' 'NR>1 && $6=="UNKNOWN" {print "  " $1 ": UNKNOWN  # native " $2 "x" $3 ", trimmed " $4 "x" $5}' \
  docs/superpowers/plans/artifacts/sprite_catalog.tsv >> /tmp/unknowns.txt
cat /tmp/unknowns.txt | head -20
```

Designer entscheidet Kategorie pro Eintrag und trägt sie ein. Bei Unsicherheit: Kategorie aus Reference-Tabelle wählen die am ehesten passt.

Beispielhafte Bearbeitung:
```yaml
overrides:
  biomes/01_office/tiles/slices/buero_assets_01_sliced/buero_assets_01_obj_05.png: trash_bin
  biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_07.png: vending_machine
  # ... etc
```

- [ ] **Step 4: Validate beide YAMLs parsen**

```bash
python3 -c "
import yaml
ref = yaml.safe_load(open('docs/superpowers/plans/artifacts/sprite_reference_table.yaml'))
cats = yaml.safe_load(open('docs/superpowers/plans/artifacts/sprite_categories.yaml'))
known = set(ref['categories'].keys())
overrides = cats.get('overrides') or {}
missing = [v for v in overrides.values() if v not in known and v != 'SKIP']
if missing:
    print('Override-Kategorien ohne Reference-Entry:', missing)
else:
    print(f'OK: {len(overrides)} overrides, {len(known)} reference categories')
"
```

Expected: `OK:` Zeile. Wenn Missing: entweder Override korrigieren oder Reference-Tabelle erweitern.

- [ ] **Step 5: Commit**

```bash
git add docs/superpowers/plans/artifacts/sprite_reference_table.yaml \
        docs/superpowers/plans/artifacts/sprite_categories.yaml
git commit -m "feat(assets): real-world reference table + category overrides

Klaus 1.80m baseline → 0.42 px/cm scaling. ~35 default categories
covering all biomes; manual override file for ambiguous sprites.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>"
```

---

#### Task 5: Phase 4 — Bake Tool + Apply

**Files:**
- Create: `docs/superpowers/plans/artifacts/sprite_size_baker.py`
- Create: `docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv`

- [ ] **Step 1: Baker-Tool schreiben**

Erstelle `docs/superpowers/plans/artifacts/sprite_size_baker.py`:

```python
#!/usr/bin/env python3
"""Sprite Size Baker — resize sprites to match real-world reference table.

Reads:
- sprite_catalog.tsv (file × category from Task 3)
- sprite_categories.yaml (manual category overrides from Task 4)
- sprite_reference_table.yaml (target heights)

For each catalog row:
- Determine final category (override > catalog)
- Compute target trimmed_h_px = ref_table.height_cm * px_per_cm
- scale = target_h / current_trimmed_h
- Compute new (w, h) = round(native * scale)
- Pick filter: NEAREST if pixel-art (palette mode or low color count), else LANCZOS
- Backup original to .archive/<original_path> if not already
- Resize and overwrite original

Skip categories: UNKNOWN (no override), SKIP (designer-blocked).
"""
from __future__ import annotations
import argparse
import csv
import shutil
from pathlib import Path

import yaml
from PIL import Image


def is_pixel_art(img: Image.Image) -> bool:
    """Heuristic: palette mode OR ≤64 distinct colors → treat as pixel art."""
    if img.mode == "P":
        return True
    try:
        # Sample at most 50k pixels for speed
        small = img.copy()
        small.thumbnail((200, 200))
        colors = small.convert("RGBA").getcolors(maxcolors=4096)
        return colors is not None and len(colors) <= 64
    except Exception:
        return False


def bake_one(src: Path, scale: float, archive_root: Path, root: Path) -> dict:
    rec = {"file": str(src.relative_to(root)), "scale": f"{scale:.4f}",
           "old_size": "", "new_size": "", "filter": "", "status": "?"}
    img = Image.open(src)
    img.load()
    w, h = img.size
    rec["old_size"] = f"{w}x{h}"
    if abs(scale - 1.0) < 0.005:
        rec["status"] = "skip-noop"
        return rec
    new_w = max(1, round(w * scale))
    new_h = max(1, round(h * scale))
    rec["new_size"] = f"{new_w}x{new_h}"
    pixel_art = is_pixel_art(img)
    rec["filter"] = "NEAREST" if pixel_art else "LANCZOS"

    # Backup original
    rel = src.relative_to(root)
    backup_path = archive_root / rel
    if not backup_path.exists():
        backup_path.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(src, backup_path)

    # Resize
    resampling = Image.Resampling.NEAREST if pixel_art else Image.Resampling.LANCZOS
    new_img = img.convert("RGBA").resize((new_w, new_h), resampling)
    new_img.save(src, "PNG")
    rec["status"] = "baked"
    return rec


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default="meat-machine-cycle/assets")
    ap.add_argument("--catalog", default="docs/superpowers/plans/artifacts/sprite_catalog.tsv")
    ap.add_argument("--categories", default="docs/superpowers/plans/artifacts/sprite_categories.yaml")
    ap.add_argument("--reference", default="docs/superpowers/plans/artifacts/sprite_reference_table.yaml")
    ap.add_argument("--manifest", default="docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv")
    ap.add_argument("--archive-root", default=".archive/sprite_originals")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()

    root = Path(args.root).resolve()
    archive_root = (root.parent.parent / args.archive_root).resolve()
    cats = (yaml.safe_load(Path(args.categories).read_text()).get("overrides") or {})
    ref = yaml.safe_load(Path(args.reference).read_text())
    px_per_cm = float(ref["px_per_cm"])
    ref_cats = ref["categories"]

    rows_out = []
    catalog = Path(args.catalog).read_text().splitlines()
    header = catalog[0].split("\t")
    h_idx = {name: i for i, name in enumerate(header)}
    for line in catalog[1:]:
        parts = line.split("\t")
        if len(parts) < 6:
            continue
        rel = parts[h_idx["file_relpath"]]
        trimmed_h = int(parts[h_idx["trimmed_h"]])
        category = cats.get(rel) or parts[h_idx["category"]]
        if category in ("UNKNOWN", "SKIP"):
            rows_out.append({"file": rel, "category": category, "status": "skip-no-cat"})
            continue
        if category not in ref_cats:
            rows_out.append({"file": rel, "category": category, "status": "skip-bad-cat"})
            continue
        target_h_px = ref_cats[category]["height_cm"] * px_per_cm
        scale = target_h_px / max(trimmed_h, 1)
        src = root / rel
        if args.dry_run:
            rows_out.append({"file": rel, "category": category, "scale": f"{scale:.4f}",
                             "trimmed_h": trimmed_h, "target_h": f"{target_h_px:.1f}",
                             "status": "dry"})
            continue
        if not src.exists():
            rows_out.append({"file": rel, "category": category, "status": "missing"})
            continue
        try:
            rec = bake_one(src, scale, archive_root, root)
            rec["category"] = category
            rows_out.append(rec)
        except Exception as e:
            rows_out.append({"file": rel, "category": category, "status": f"error:{e}"})

    # Write manifest
    manifest = Path(args.manifest)
    manifest.parent.mkdir(parents=True, exist_ok=True)
    with manifest.open("w") as f:
        keys = ["file", "category", "old_size", "new_size", "scale", "filter", "trimmed_h", "target_h", "status"]
        f.write("\t".join(keys) + "\n")
        for r in rows_out:
            f.write("\t".join(str(r.get(k, "")) for k in keys) + "\n")

    baked = sum(1 for r in rows_out if r.get("status") == "baked")
    skipped = sum(1 for r in rows_out if str(r.get("status", "")).startswith("skip"))
    errors = sum(1 for r in rows_out if str(r.get("status", "")).startswith("error"))
    print(f"Baked: {baked}, skipped: {skipped}, errors: {errors}")
    print(f"Manifest: {manifest}")
    print(f"Originals backed up to: {archive_root}")


if __name__ == "__main__":
    main()
```

- [ ] **Step 2: Dry-run zur Vorschau**

```bash
cd /home/itiger013/Dokumente/Github/MMC
python3 docs/superpowers/plans/artifacts/sprite_size_baker.py --dry-run
head -15 docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv
```

Expected: TSV mit Spalten `file × category × scale × trimmed_h × target_h × status=dry`. Spot-check: Aktenschrank-Sprite trimmed_h ~600, target_h ~59, scale ~0.10.

- [ ] **Step 3: Real Run**

```bash
python3 docs/superpowers/plans/artifacts/sprite_size_baker.py
```

Expected: `Baked: ~80-130, skipped: ~10-30, errors: 0`. Originals unter `.archive/sprite_originals/biomes/...`.

- [ ] **Step 4: Verify Backup vorhanden**

```bash
find .archive/sprite_originals -name "*.png" | wc -l
```

Expected: gleiche Zahl wie "Baked" aus Step 3.

- [ ] **Step 5: Re-Import + Sanity**

```bash
cd meat-machine-cycle && timeout 120 godot --headless --import 2>&1 | tail -2
timeout 30 godot --headless --check-only 2>&1 | grep -iE "ERROR|SCRIPT ERROR" | grep -v "WeaponData\|CharacterData\|RunMapData\|EnemyData\|UpgradeData\|StatusEffectData\|Unicode parsing" | head -5
cd ..
```

Expected: Keine neuen Errors. (Re-Import dauert wegen geänderter PNG-Dimensionen.)

- [ ] **Step 6: Commit**

```bash
git add docs/superpowers/plans/artifacts/sprite_size_baker.py \
        docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv \
        meat-machine-cycle/assets/biomes/
### .archive/ ist NICHT eingecheckt (siehe nächster Schritt)
git commit -m "feat(assets): bake sprites to real-world reference scale

Klaus 1.80m = 75 px → 1m = 42 px → 1cm = 0.42 px. Resized ~80-130
decoration sprites via PIL LANCZOS (smooth) or NEAREST (pixel art
heuristic). Originals backed up to .archive/sprite_originals/
(gitignored).

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 7: .gitignore-Update für .archive/**

```bash
echo ".archive/" >> .gitignore
git add .gitignore
git commit -m "chore: gitignore .archive/ (sprite-bake originals)"
```

---

#### Task 6: Phase 5 — Visual Verify Test-Scene

**Files:**
- Create: `meat-machine-cycle/scenes/dev/sprite_size_audit.tscn`
- Create: `meat-machine-cycle/scripts/dev/sprite_size_audit_controller.gd`

- [ ] **Step 1: Controller-Script schreiben**

Erstelle `meat-machine-cycle/scripts/dev/sprite_size_audit_controller.gd`:

```gdscript
#### Visual-Verify-Scene für Sprite-Size-Audit:
#### Lädt Klaus + alle gebakten Decoration-Sprites pro Biom in Reihen,
#### rendert in einem statischen Layout für Designer-Sichtprüfung.
extends Node2D

const BAKE_MANIFEST: String = "res://../docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv"
const KLAUS_TEX: Texture2D = preload("res://assets/characters/klaus/klaus_spritesheet5x4.png")
const KLAUS_FRAME_W: int = 544
const KLAUS_FRAME_H: int = 736
const KLAUS_SCALE: float = 0.102

const ROW_HEIGHT: float = 110.0
const COL_SPACING: float = 80.0
const LABEL_FONT_SIZE: int = 10


func _ready() -> void:
	_render_klaus_at(Vector2(40, 80))
	var by_biome := _load_manifest_by_biome()
	var y := 200.0
	for biome: String in by_biome.keys():
		_render_biome_label(biome, Vector2(20, y))
		_render_klaus_at(Vector2(40, y + 30))
		var x := 120.0
		for entry: Dictionary in by_biome[biome]:
			_render_sprite(entry, Vector2(x, y + 30))
			x += COL_SPACING
			if x > 1800.0:
				break
		y += ROW_HEIGHT


func _render_klaus_at(pos: Vector2) -> void:
	var s := Sprite2D.new()
	s.texture = KLAUS_TEX
	s.hframes = 5
	s.vframes = 4
	s.frame = 0
	s.scale = Vector2(KLAUS_SCALE, KLAUS_SCALE)
	s.position = pos
	add_child(s)


func _render_biome_label(biome: String, pos: Vector2) -> void:
	var lbl := Label.new()
	lbl.text = biome
	lbl.position = pos
	lbl.add_theme_font_size_override("font_size", 14)
	add_child(lbl)


func _render_sprite(entry: Dictionary, pos: Vector2) -> void:
	var path: String = "res://assets/" + entry["file"]
	var tex := load(path) as Texture2D
	if not tex:
		return
	var s := Sprite2D.new()
	s.texture = tex
	s.position = pos
	add_child(s)
	var lbl := Label.new()
	lbl.text = entry["category"]
	lbl.position = pos + Vector2(-30, 50)
	lbl.add_theme_font_size_override("font_size", LABEL_FONT_SIZE)
	add_child(lbl)


func _load_manifest_by_biome() -> Dictionary:
	# Manifest liegt OUTSIDE res:// — lese via FileAccess mit absolute path
	var by_biome: Dictionary = {}
	var manifest_path := ProjectSettings.globalize_path("res://").path_join("../docs/superpowers/plans/artifacts/sprite_bake_manifest.tsv")
	var f := FileAccess.open(manifest_path, FileAccess.READ)
	if not f:
		push_warning("Manifest not found: " + manifest_path)
		return by_biome
	var header_line := f.get_line()
	var header := header_line.split("\t")
	var idx_file := header.find("file")
	var idx_cat := header.find("category")
	var idx_status := header.find("status")
	while not f.eof_reached():
		var line := f.get_line()
		var parts := line.split("\t")
		if parts.size() <= idx_status or parts[idx_status] != "baked":
			continue
		var rel := parts[idx_file]
		var biome := rel.split("/")[1] if rel.begins_with("biomes/") else "other"
		if not by_biome.has(biome):
			by_biome[biome] = []
		(by_biome[biome] as Array).append({"file": rel, "category": parts[idx_cat]})
	f.close()
	return by_biome
```

- [ ] **Step 2: Scene-File schreiben**

Erstelle `meat-machine-cycle/scenes/dev/sprite_size_audit.tscn`:

```
[gd_scene load_steps=2 format=3 uid="uid://sprite_size_audit"]

[ext_resource type="Script" path="res://scripts/dev/sprite_size_audit_controller.gd" id="1_controller"]

[node name="SpriteSizeAudit" type="Node2D"]
script = ExtResource("1_controller")
```

- [ ] **Step 3: Manuelles Öffnen + Screenshot**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot . scenes/dev/sprite_size_audit.tscn &
sleep 4
### Designer macht visuell Inspect: pro Biom-Reihe ist Klaus ganz links als Maßstab,
### rechts daneben alle Biom-Sprites mit Kategorie-Label.
### Schließen via UI oder pkill godot
```

Designer-Pflicht: jeden offensichtlichen Ausreißer (zu klein/groß) im `sprite_categories.yaml` mit Override eintragen oder im Reference-Table die Höhe korrigieren, dann Task 5 nochmal laufen lassen (`bake` ist idempotent: liest aus Backup falls vorhanden — wait, no, baker overwrites and only backs up first time. Re-run after fix would work on already-baked file. Need explicit restore step in iter loop.)

- [ ] **Step 4: Restore-from-Archive Helper-Skript für Iteration**

Erstelle `docs/superpowers/plans/artifacts/restore_originals.sh`:

```bash
#!/bin/bash
### Wiederherstellung der Originale für nochmaliges Bake-Iteration.
set -e
ROOT=meat-machine-cycle/assets
ARCHIVE=.archive/sprite_originals
if [ ! -d "$ARCHIVE" ]; then
  echo "Kein Archive — keine Originale zum restoren."
  exit 1
fi
cd "$ARCHIVE"
find . -name "*.png" | while read -r f; do
  cp "$f" "../../../$ROOT/${f#./}"
done
echo "Restored from $ARCHIVE → $ROOT"
```

```bash
chmod +x docs/superpowers/plans/artifacts/restore_originals.sh
```

Iteration: `restore_originals.sh && python3 docs/superpowers/plans/artifacts/sprite_size_baker.py`

- [ ] **Step 5: Commit Test-Scene + Helper**

```bash
mkdir -p meat-machine-cycle/scenes/dev meat-machine-cycle/scripts/dev
git add meat-machine-cycle/scenes/dev/sprite_size_audit.tscn \
        meat-machine-cycle/scripts/dev/sprite_size_audit_controller.gd \
        docs/superpowers/plans/artifacts/restore_originals.sh
git commit -m "feat(dev): sprite size audit visual verify scene + restore helper

Lädt Klaus + alle gebakten Sprites in Biome-Reihen mit Klaus
links als 1.80m-Maßstab. Designer kann per Sicht prüfen ob
Verhältnis stimmt; restore_originals.sh ermöglicht
Backup→Restore→Re-Bake-Iteration.

Co-Authored-By: Claude Opus 4.7 (1M context) <noreply@anthropic.com>"
```

- [ ] **Step 6: Spec als Implemented markieren**

```bash
### Edit docs/superpowers/specs/2026-04-20-sprite-size-audit-design.md
### Header: "**Status:** Approved (Brainstorming)" → "**Status:** Implemented YYYY-MM-DD"
```

```bash
git add docs/superpowers/specs/2026-04-20-sprite-size-audit-design.md
git commit -m "docs(specs): mark sprite size audit as implemented"
```

---

#### Gesamtübersicht der Tasks

| # | Task | Aufwand | Risk |
|---|------|---------|------|
| 1 | Phase 0 — Cleanup (revert) | 5 min | low |
| 2 | Phase 1 — Slicer v2 + Re-Slice | 60 min | medium (alpha-detection kann pro File daneben liegen → grid-Override) |
| 3 | Phase 2 — Catalog | 15 min | low |
| 4 | Phase 3 — Reference + Override | 30 min | medium (Designer-Touchpoint, viele UNKNOWNs möglich) |
| 5 | Phase 4 — Bake | 20 min | medium (resize ist destruktiv, Backup-Workflow muss sitzen) |
| 6 | Phase 5 — Visual Verify | 30 min | medium (Iteration-Loop kann mehrere Runden brauchen) |
|   | **Gesamt** | **~3 h** | |

Reihenfolge ist linear — jede Task baut auf der vorherigen auf. Bei Problemen in Task 5 oder 6: Restore-Helper aus Task 6 Step 4 nutzen, Konfig anpassen, Task 5 neu laufen.

### Sprite-Größen-Audit + Re-Slicing — Design

<details><summary>Sources</summary>

- `docs/superpowers/specs/2026-04-20-sprite-size-audit-design.md`

</details>

**Status:** Implemented 2026-04-20
**Scope:** Decorations + Destructibles + die in `c4509a3` falsch geslicten Tile-Cells.
**Goal:** Alle Welt-Objekte (Möbel, Geräte, Pflanzen, Decals…) sollen in einem realistischen Größenverhältnis zu Klaus erscheinen. Klaus = 1,80m als Welt-Maßstab.

---

#### 1. Problem

Zwei zusammenhängende Probleme nach der Asset-Restructure + Slicing-Aktion:

1. **Slicing hat Atlas-Geometrie misinterpretiert.** Mein Slicer (commit `c4509a3`) hat den größten Tile-Size gewählt der die Atlas-Dimensionen ganzzahlig teilt. Bei 2048×2048-Atlanten ergab das 4×4 @ 512px. Visuelle Prüfung zeigt: die meisten Prop-Atlanten sind **3×3 organisiert** (z.B. `buero_assets_01.png`, `server_room_props_a.png`, `kantine_assets_01.png`, `ceo_props_a.png` — jeweils 9 distinkte Möbel/Geräte). Mein 4×4-Slice schneidet jedes Objekt in 4 Stücke. Auch die 2816×1536-„Floor-Atlanten" (`server_room_tiles_all.png`, `ceo_floor.png`) sind keine 11×6-Tile-Sets sondern 4×2-Floor-Variationen.

2. **Größenverhältnisse zu Klaus stimmen nicht.** Klaus rendert mit 55×75 Welt-Pixeln (Sprite 544×736 × Scale 0.102 in `player.tscn`). Wenn ein Aktenschrank-Sprite z.B. 683×683px nativ groß ist und ungeskaliert in die Szene gesetzt wird, erscheint er ~9× so hoch wie Klaus. Selbst nach dem Slicen ist die intrinsische Pixelgröße der Einzelteile nicht mit der Welt-Pixel-Skala abgestimmt.

#### 2. Nicht-Ziele

- Charaktere (Klaus, Companions), Enemies, Bosse, Weapons, Projectiles, Pickups, VFX, UI bleiben unangetastet. (Spec-Scope: Option A aus Brainstorming-Frage 1.)
- Keine Änderung an Floor-Atlanten als TileSet-Quelle (s. Phase 1).
- Keine neuen Asset-Quellen: keine Re-Generierung mit AI, kein Re-Painting.

#### 3. Welt-Maßstab

**Klaus-Baseline:**
- Sprite-Frame: 544×736px (`klaus_spritesheet5x4.png`, 5×4 Animations-Grid)
- Scale in `player.tscn`: 0.102 → gerendert **55×75 Welt-Pixel**
- Annahme: Klaus = **1,80m hoch** (durchschnittlicher Mann)
- → Welt-Pixel pro Meter: **75 / 1.80 = 41,67** ≈ **42 Welt-Pixel/m**

**Referenz-Tabelle (real-world Höhen → Ziel-Welt-Pixel):**

| Objekttyp                      | Höhe (cm) | Ziel (Welt-px) |
|--------------------------------|-----------|----------------|
| Bürostuhl                      | 90        | 38             |
| Schreibtisch (Höhe)            | 75        | 32             |
| Schreibtisch + Computer        | 110       | 46             |
| Aktenschrank (3-Schubladen)    | 140       | 59             |
| Trennwand (Cubicle)            | 160       | 67             |
| Topfpflanze (groß)             | 120       | 50             |
| Mülleimer / Papierkorb         | 50        | 21             |
| Whiteboard                     | 100       | 42             |
| Drucker (Standgerät)           | 100       | 42             |
| Wasserspender                  | 110       | 46             |
| Server-Rack                    | 200       | 84             |
| Klimaanlage (Wand)             | 30        | 13             |
| Klimaanlage (Boden)            | 100       | 42             |
| Couch (Sitzhöhe)               | 80        | 34             |
| CEO-Schreibtisch (Höhe)        | 80        | 34             |
| Esstisch / Kantine             | 75        | 32             |
| Kasse                          | 35        | 15             |
| Vending-Maschine / Süßigkeiten | 180       | 76             |
| Mikrowelle (gross)             | 35        | 15             |
| Suppentopf                     | 40        | 17             |
| Tellerstapel                   | 25        | 11             |
| Wet-Floor-Schild               | 60        | 25             |
| Boden-Tile (1m × 1m)           | -         | **42×42**      |
| Boden-Tile (80cm × 80cm)       | -         | **34×34**      |
| Wand-Poster (Format A2)        | 60×42     | 25×17          |
| Motivational-Poster (A0 quer)  | 84×119    | 35×50          |

Tabelle ist erweiterbar in der Implementierung — pro Phase kommen Objekte dazu.

#### 4. Re-Slicing-Strategie

##### 4.1 Klassifikation der Quellen

Aus der visuellen Inspektion der 24 in `c4509a3` falsch geslicten Files ergeben sich vier Klassen:

| Klasse | Charakteristika | Beispiele | Aktion |
|---|---|---|---|
| **A — Prop-Atlas 3×3** | Magenta/transparent BG, 9 distinkte Objekte, ~683×683 oder ~342×342 pro Cell | buero_assets_01, server_room_props_a/b/c, kantine_assets_01, ceo_props_a/b, fleshtek_objects_01, objects_paperless_01, cloud_tiles1, schreibtische2 | **Auto-Slice via Alpha-Component-Detection** |
| **B — Floor-Atlas 4×2 oder 8×3** | Volle Floor-Tiles, kein BG, designed als Godot-TileSet-Quelle | server_room_tiles_all, server_room2, ceo_floor, paperless_tiles_01/02, gym_tileset1/2, outpost_tiles | **Nicht slicen** — bleibt als Atlas, wird in Godot per `TileSetAtlasSource` gesampelt |
| **C — Mixed Layout** | Variabel große Regionen (Floor-Patches + einzelne Props gemischt) | new_office_tileset | **Alpha-Connected-Components mit BBox-Filter** |
| **D — Floor-Variants 3×3** | 9 thematisch verwandte Floor-Tiles (saubere/dreckige Versionen) | kantine_floor_tiles, prop_01 | **3×3 Grid-Slice** (oder skip wenn Einzelfiles bereits existieren wie `kantine_floor_1..9.png`) |

##### 4.2 Slicer v2 — Architektur

Tool: `docs/superpowers/plans/artifacts/spritesheet_slicer_v2.py`. Drei Modi pro Datei, gesteuert via YAML-Config:

```yaml
### spritesheet_slicer_config.yaml
defaults:
  bg_color: [255, 0, 255, 255]   # magenta
  bg_tolerance: 16               # ±16 RGB
  min_cell_size: 96              # ignore noise smaller than 96px

files:
  biomes/01_office/tiles/slices/buero_assets_01.png:
    mode: alpha
  biomes/01_office/tiles/new_office_tileset.png:
    mode: alpha
    bg_color: [255, 0, 255, 255]
  biomes/02_server_room/tiles/slices/server_room_props_a.png:
    mode: grid
    cols: 3
    rows: 3
  biomes/03_ceo/tiles/ceo_floor.png:
    mode: skip
    reason: "Godot TileSet atlas — sliced via TileSetAtlasSource"
  biomes/04_cafeteria/tiles/slices/kantine_floor_tiles.png:
    mode: skip
    reason: "Already sliced as kantine_floor_1..9.png"
```

**Mode `alpha`:** Konvertiere Bild zu RGBA. Marker BG-Pixel als „leer". Erodiere mit kleinem Kernel (entfernt isolierte Noise-Pixel). Find-Connected-Components (8-connectivity). Pro Component: BBox berechnen, croppe, schreibe als `<base>_sliced/<base>_obj_<NN>.png`. Sortiere Components zeilenweise (top-to-bottom, left-to-right) für stabile Nummerierung.

**Mode `grid`:** Klassisches `cols × rows` Slicing wie v1, mit optionalem `padding` (Default 0).

**Mode `skip`:** Datei wird übergangen. Falls in v1 schon Slices existieren: subdir wird nicht angefasst (Designer entscheidet manuell ob obsolet).

##### 4.3 Output-Naming

- Auto-Slice: `<base>_obj_<NN>.png` mit `NN = 01..NN` zeilenweise sortiert.
- Grid-Slice: `<base>_r<row>_c<col>.png` (wie v1).
- Designer kann manuell umbenennen — die Lookup-Table in Phase 4 referenziert die finalen Namen.

##### 4.4 Cleanup vor Re-Slicing

Phase 0 (siehe unten): `git revert c4509a3` löscht alle 476 Einzelzellen aus dem alten Slicer. Spec-Konfig wird neu erstellt für Slicer v2.

#### 5. Größen-Audit & Skalen-Anwendung

##### 5.1 Pro-Asset Native-Größe messen

Nach Re-Slicing: für jede neue PNG den BBox des nicht-transparenten Inhalts (trim) bestimmen. Native Sprite-Höhe = `bbox.height`.

##### 5.2 Kategorisierung

Pro File: aus dem Filename (z.B. `buero_object_aktenschrank.png`, `ceo_couch_obj_01.png`) wird der Objekttyp inferiert. Zwei Mechanismen:

1. **Filename-Keyword-Match**: substring → Objekttyp (z.B. `aktenschrank` → `filing_cabinet`, `bürostuhl` → `office_chair`, `schreibtisch` → `desk`)
2. **Fallback**: Designer-Annotation in YAML wenn Auto-Match fehlschlägt:

```yaml
### sprite_categories.yaml
biomes/01_office/tiles/slices/buero_assets_01_sliced/buero_assets_01_obj_03.png: filing_cabinet
biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_05.png: coat_rack
### ... etc.
```

##### 5.3 Ziel-Skala berechnen

Pro Asset:
- `target_world_height_px = REFERENCE_TABLE[category]`
- `scale_factor = target_world_height_px / native_bbox.height`

Fall `scale_factor > 1.0` (Sprite muss vergrößert werden): Asset ist zu klein gerendert worden → meistens kein Problem (Original-Atlas hatte z.B. zu kleine Source-Cells).
Fall `scale_factor < 1.0`: Sprite wird kleiner — der typische Fall (Atlas-Cells sind 256-683px, Klaus ist 75px).

##### 5.4 Bake vs. Scene-Scale

User-Entscheidung: **PNG-Bake**, weil Format lossless ist.

**Implementation:**
- Resize via PIL `Image.resize((new_w, new_h), Resampling.LANCZOS)` für nicht-pixel-art Quellen (smooth lines, anti-aliasing detected).
- Resize via `Resampling.NEAREST` für pixel-art Quellen (palette mode oder limited unique colors → indexiertes Pattern). Heuristik: wenn `image.mode == "P"` oder `len(image.getcolors(maxcolors=256))` ≤ 64 → NEAREST.
- Output PNG mit transparentem Background (RGBA mode).
- Original `<base>_obj_<NN>.png` wird durch resized Version ersetzt; Backup als `<base>_obj_<NN>.original.png` in `.archive/` Subdir falls Designer reverten will.

**Caveat:** Pixel-Art at fractional scales gibt immer Artefakte. Wenn ein Asset visuell unsauber aussieht: `scale_mode: nearest_integer` Override im Config → wählt nächste 1/N-Skala (z.B. 0.5, 0.33, 0.25), akzeptiert leichte Größen-Abweichung von Referenz-Tabelle.

##### 5.5 Validation

Nach Bake: Test-Scene `scenes/dev/sprite_size_audit.tscn` rendert Klaus + alle gebakten Sprites in Reihen (sortiert nach Biom + Kategorie). Screenshot pro Biom für visuellen Sanity-Check.

#### 6. Phasen-Übersicht

Nur als Referenz — der detaillierte Plan kommt aus dem `writing-plans` Schritt.

| Phase | Output | Aufwand |
|---|---|---|
| 0 | Cleanup: c4509a3 reverten, alte _sliced/ weg | 5 min |
| 1 | Slicer v2 + YAML-Config + Re-Slicing aller 24 Atlanten | 60 min |
| 2 | Sprite-Catalog (TSV: file × native_size × inferred_category) | 20 min |
| 3 | Reference-Table-YAML komplett ausfüllen + Designer-Review-Loop | 30 min |
| 4 | Bake-Tool + Anwendung auf alle Sprites + Backup | 30 min |
| 5 | Test-Scene + Visual-Verify pro Biom + Designer-Sign-off | 30 min |

Gesamt ~3 Stunden, davon ~80 min Designer-Touchpoint (Konfig-YAMLs, Visual-Verify).

#### 7. Offene Punkte (für Implementation-Phase, nicht Design-Phase)

- **Floor-Atlanten als TileSet:** wird in dieser Spec NICHT umgesetzt — die Floor-Atlanten bleiben als single PNGs liegen, aber existierende kantine_floor.gd / fleshtek_floor.gd benutzen sie weiterhin so wie sie sind (preload Einzelfiles). Eine spätere Spec könnte den Sprung zu echten Godot `TileSetAtlasSource` machen.
- **`new_office_tileset.png` Mixed-Layout:** Alpha-Component-Detection wird mehrere unterschiedlich große Regionen finden. Größenmäßig sind die Floor-Patches ≥ 1024×1024, Props 256-512px. BBox-Filter im Slicer kann diese trennen (`min_size`, `max_size`). Falls automatisch zu unsauber: manuelle Region-Annotation im YAML als Fallback.
- **Pixel-Art-Detection-Heuristik:** mode == "P" + Color-Count Threshold ist gut für viele Fälle, aber RGBA-Sprites mit limitierter Palette (häufig in MMC) werden eventuell als „smooth" eingestuft. Falls visuell daneben: Override `scale_mode: nearest` pro Datei in Config.
- **Future Scope:** Enemies/Bosses/Companions ähnlich auditieren — explizit ausserhalb dieser Spec. Eine Folge-Spec könnte das angehen.

### VFX Audit — Meat Machine Cycle

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/vfx-audit.md`

</details>

_Stand: 2026-03-20 (aktualisiert)_

#### Uebersicht

| Kategorie | Implementiert | Status |
|-----------|--------------|--------|
| Waffen-VFX (draw_*) | 14 Waffen | teilweise |
| Waffen-VFX (Szenen) | 2 Szenen | done |
| Hit/Impact VFX | impact_vfx.tscn, hit_overlay_vfx.tscn | done |
| Death VFX | death_explosion.gd | done |
| Ground FX | ground_smoke.gd (stub) | nicht aktiv |
| Blob Shadow | blob_shadow.gd | done |

---

#### Waffen-VFX im Detail

##### Code-basierte VFX (draw_colored_polygon / Sprite2D inline)

| Waffe | VFX-Typ | Asset | Qualitaet |
|-------|---------|-------|----------|
| Kaffeekanne-Flammenwerfer | Kegel-Polygon + Sprite2D | Flammenwerfer_Kaffeekanne.png | gut — Sprite + Glow-Fallback |
| Wischmopp | Sweep-Polygon | wischmopp_sweep.gd (eigene Szene) | gut |
| Mikrowelle | Kreis-Polygon | Microwave_Radiation.png | ok |
| CO2-Feuerloescher | Kegel-Polygon | — | ok |
| Kabel-Peitsche | Linie-VFX | Kabelpeitsche_whip_Spritesheet1x4.png | gut |
| Compliance-Megaphon | Kreis-Polygon | Megaphon.png | ok |
| Dauer-Praesentation | Beam-Polygon | Powerpoint.png / Powerpoint_Small.png | ok |
| Der Locher | Kreis-Burst | Locher_Blackhole.png | gut |
| Schluesselband | Orbit-Trail | Schluesselbund.png | einfach |
| Taschenmesser | Flash-Polygon | Taschenmesser.png | einfach |
| Kettensaege | Kreis-Spin | Kettensaege.png | ok |
| Pager-Bombe | Explosion-Kreis | PagerSlowZone.png | ok |
| GAS-9 Gehaltsflinte | Faecher-Burst (3 Projektile) | — | einfach |
| Redacted File | Projektil + Stealth-Blink | Redacted_Projektil.png | gut |

##### Szenen-basierte VFX

| Szene | Verwendung |
|-------|-----------|
| `scenes/vfx/impact_vfx.tscn` | Treffer-Blitz auf Gegner |
| `scenes/vfx/hit_overlay_vfx.tscn` | Spieler-Treffer-Overlay (Bild-Tint) |

##### Ground/Persistent FX

| FX | Script | Status |
|----|--------|--------|
| Burning Ground | `burning_ground.gd` | aktiv (Kaffeekanne) |
| Biohazard Puddle | `biohazard_puddle.gd` | aktiv (Dr. Fleisch) |
| Acid Pool | `acid_pool.gd` | aktiv |
| Biohazard Zone | `biohazard_zone.gd` | aktiv (Biohazard Spitter) |
| Mikrowelle Zone | `mikrowelle_zone.gd` | aktiv (Unit-404) |
| Frozen Ground | `frozen_ground.gd` | aktiv (CO2-Feuerloescher) |
| Pager Slow Zone | `pager_slow_zone.gd` | aktiv (Pager-Bombe) |
| Ground Smoke | `ground_smoke.gd` | STUB — nicht angebunden |

---

#### Offene Punkte / Backlog

- **Ground Smoke**: `ground_smoke.gd` ist ein Stub. Assets `Nebel.png` vorhanden → Anbindung ausstehend (Task: `[VFX] Ground Smoke + Nebel Assets`)
- **GAS-9**: Kein Sprite-Asset. Nur Polygon-Faecher-VFX. Niedrige Prioritaet.
- **Kein Particle-System**: Kein GPUParticles2D/CPUParticles2D im Einsatz — alles draw_* oder Sprite2D inline. Post-MVP: echte Partikeleffekte fuer Death, Explosion, Flamme.

---

#### Assets-Uebersicht

| Asset | Pfad | Status |
|-------|------|--------|
| Flammenwerfer_Kaffeekanne.png | `assets/weapons/` | ok |
| Locher_Blackhole.png | `assets/weapons/` | ok |
| Kabelpeitsche_whip_Spritesheet1x4.png | `assets/weapons/` | ok |
| Biohazard_Projectile.png / _small.png | `assets/weapons/` | ok |
| Biohazard_Puddle.png | `assets/weapons/` | ok |
| Microwave_Radiation.png | `assets/weapons/` | ok |
| Megaphon.png | `assets/weapons/` | ok |
| Powerpoint.png / Powerpoint_Small.png | `assets/weapons/` | ok |
| Schluesselbund.png | `assets/weapons/` | ok |
| Taschenmesser.png | `assets/weapons/` | ok |
| Kettensaege.png | `assets/weapons/` | ok |
| PagerSlowZone.png | `assets/weapons/` | ok |
| Redacted_Projektil.png | `assets/weapons/` | ok |
| AktenkofferdesSchmerzes_Spritesheet6x6.png | `assets/weapons/` | ok |
| Nebel.png | `assets/weapons/` | vorhanden, Ground Smoke nicht aktiv |
| hit_overlay_vfx.tscn | `scenes/vfx/` | ok |
| impact_vfx.tscn | `scenes/vfx/` | ok |

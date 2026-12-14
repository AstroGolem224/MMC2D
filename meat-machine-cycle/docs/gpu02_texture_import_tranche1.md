# GPU-02 Textur-Import-Policy — Tranche 1 (konservativ)

Bezug: `perf_stability_plan_2026-07-01.md` Abschnitt `[GPU-02]`.

Tranche 1 beschränkt sich bewusst auf großflächige, farbverlaufsreiche VFX-/Hintergrund-Texturen
ohne Sprite-Kanten oder Gameplay-Alpha-Kollisionsmasken. Alle Dateien waren zuvor `compress/mode=0`
(unkomprimiert, `vram_texture=false`) und sind jetzt auf `compress/mode=2` (BC7/ETC2-ASTC,
`vram_texture=true`) umgestellt.

## Umgestellte Dateien (10)

| Datei | Auflösung | Verwendung |
|---|---|---|
| `assets/vfx/nebel1.png` | 3318x1248 | VFX-Nebel-Overlay, größter VRAM-Hebel |
| `assets/ui/formular_options_background.png` | 1920x1080 | Optionsmenü-Hintergrund |
| `assets/ui/mmc_bg_new.png` | 1672x941 | UI-Hintergrund (Event-Room) |
| `assets/ui/levels/01_das_buero_endless_arena.png` | 1024x506 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/03_ceo_penthouse_endless_arena.png` | 1024x512 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/04_recycling_endless_arena.png` | 1024x512 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/05_kantine_schlauch.png` | 1024x512 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/07_fleshtek_lab1_endless_arena.png` | 1035x512 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/08_gym_endless_arena.png` | 1024x512 | Biom-Auswahl-Vorschaubild |
| `assets/ui/levels/09_cloud_endless_arena.png` | 1024x512 | Biom-Auswahl-Vorschaubild |

Alle 10 Dateien: nur volflächige statische Hintergrund-/Vorschaubilder (`biome_select_controller.gd`,
`event_room.tscn`), keine Sprites mit harten Alpha-Kanten. Import-Lauf (`godot --headless --import`)
fehlerfrei, alle `.import`-Dateien zeigen danach `vram_texture=true` (`imported_formats`:
`s3tc_bptc` + `etc2_astc`).

Bereits vor dieser Tranche auf `compress/mode=2` (vermutlich Rollout GPU-01 / früherer Tranchen-Lauf):
`assets/ui/biome_select_bg.png`, `assets/ui/biome_select_loop_3x3.png`, `assets/ui/char_select_bg.png`,
`assets/ui/char_select_loop_3x3.png`, `assets/ui/menu_bg_loop_3x3.png`,
`assets/ui/levels/02_serverraum_schlauch.png`, `assets/ui/levels/06_fleshtek_lab2_endless_arena.png`.
Diese wurden in Tranche 1 nicht erneut angefasst.

## Bewusst ausgeschlossen (Rest-Kategorisierung)

- **Alle Enemy-/Boss-/Char-Sheets** (u.a. `assets/biomes/**/enemies/**`, `assets/characters/**`,
  `of_boss_ceo_mech_3x3_256.png`, `sr_boss_*`, `incubator_boss3.png`, `recycling_enemies2.png`) —
  hartkantige Sprite-Outlines/Kollisionsmasken, laut Plan explizit Lossless zu belassen. Für diese
  Kategorie ist laut Plan zusätzlich eine visuelle BC7-Stichprobe (5-10 Boss-Sheets) vor Einstufung
  vorgesehen — noch offen, nicht Teil von Tranche 1.
- **UI-Icons/Buttons** (`assets/ui/new_menu_buttons.png`) — kleinteilige Icon-Kanten, Kompressionsrisiko
  für Lesbarkeit bei kleiner Fläche.
- **Logo-/Titel-Texturen** (`assets/ui/menu_title_mmc.png`, `assets/ui/title_mmc_v2.png`) — Text-/Logo-
  Kanten, Schärfe-kritisch, nicht in Tranche 1 aufgenommen.
- **Waffen-/Projektil-Sheets** (`assets/weapons/**`) — Sprite-Charakter, gehören in dieselbe Kategorie
  wie Enemy/Boss-Sheets, nicht angefasst.
- **SFX-Sprite-Sheets** (`assets/sfx/enemies/splatter_*.png`) — Partikel-Sprites mit Alpha-Formen,
  nicht angefasst.
- Übrige ~780 `.import`-Dateien mit `compress/mode=0` projektweit: primär Enemy/Boss/Char/Waffen-Sheets
  und Icons — für spätere Tranchen gemäß Plan-Kategorisierung (a)/(b) vorgesehen, nicht Teil dieser
  Tranche.

## Offen

Visueller A/B-Vergleich (Vorher/Nachher-Screenshots je Tranche, BC7-Kompressionsartefakte an Kanten)
durch Matthias noch nicht durchgeführt — laut Akzeptanzkriterium im Plan vor Rollout weiterer Tranchen
erforderlich.

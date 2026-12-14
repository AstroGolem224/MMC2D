## Content, Entities & Assets

### assets/ — Ablage-Guide

<details><summary>Sources</summary>

- `meat-machine-cycle/assets/README.md`

</details>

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

### Entity Data System

<details><summary>Sources</summary>

- `docs/entity_system.md`
- `docs/superpowers/specs/2026-05-11-entity-data-pipeline-design.md`

</details>

Das Entity Data System ist die einzige Quelle der Wahrheit für alle Spieler-Charaktere, Gegner und Bosse. Drei CSV-Dateien definieren alle Werte; Python-Tooling generiert daraus Godot-`.tres`-Ressourcen und einen HTML-Viewer.

#### Datenfluss

```
data/characters.csv
data/enemies.csv          ← kanonisch
data/bosses.csv
    ↓
python tools/import_entity_data.py  →  meat-machine-cycle/resources/{characters,enemies,bosses}/**_data.tres
python tools/generate_html.py       →  docs/entities.html
```

**Regel:** CSV editieren → beide Tools → committen. `.tres`-Dateien nie direkt im Editor editieren (ausser Scene-Referenzen).

#### Behavior Types

| Typ | Beschreibung |
|-----|--------------|
| `PATROL_CHASE` | Patrouilliert, verfolgt Spieler bei Detection |
| `RANGED_BURST` | Bleibt auf Distanz, feuert in Salven |
| `TANK_SHIELD` | Langsam, hoher Schaden, optionaler Schild-HP |
| `SUPPORT` | Heilt Verbündete in Radius |
| `SUICIDE` | Rennt auf Spieler zu, explodiert bei Kontakt |

#### Biom HP-Skalierung (Trash-Mobs)

Formel: `HP_biom = round(HP_basis × (1 + (biom_nr − 1) × 0.1))`  
B1 × 1.0 → B9 × 1.8, Schritt +0.1 pro Biom.  
Gym (B8) zusätzlich Min-Max-normalisiert auf [120, 400].

#### Boss HP-Bereiche (Stand 2026-05-11)

| Biom | Zone | Bosse | HP-Bereich |
|------|------|-------|-----------|
| 1 | `01_office` | 3 | 3 000 – 4 500 |
| 2 | `02_server_room` | 3 | 7 200 – 9 000 |
| 3 | `03_ceo` | 3 | 4 800 – 18 000 |
| 4 | `04_cafeteria` | 2 | 8 000 – 10 000 |
| 5 | `05_fleshtek_lab` | 3 | 7 500 – 12 000 |
| 6 | `06_recycling` | 3 | 7 500 – 12 000 |
| 7 | `07_fleshtek_outpost` | 3 | 7 500 – 12 000 |
| 8 | `08_gym` | 3 | 10 000 – 15 000 |
| 9 | `09_cloud` | 2 | 15 000 – 22 500 |

#### Aktueller Bestand

- **Charaktere:** 13
- **Trash-Mobs:** 114 (verteilt auf 9 Biome + shared)
- **Bosse:** 25

Vollständige Tabellen, alle Spalten und Workflow-Details: `docs/entity_system.md`  
HTML-Viewer mit Sortierung und Filter: `docs/entities.html`

#### Spieler-Stats-Zugriff aus Enemy-Scripts

```gdscript
# RICHTIG — stats ist eine Property auf character_controller.gd
var stats := player.get("stats") as CharacterStats
# CharacterStats.attack_speed_multiplier beeinflusst Waffenfeuerrate
```

#### Neuen Enemy hinzufügen (Kurzform)

1. PNG → `assets/biomes/<NN>/enemies/trash/<id>.png`
2. Zeile in `data/enemies.csv`
3. `python tools/import_entity_data.py`
4. Scene in `scenes/enemies/<zone>/<id>.tscn`
5. Script nur bei Sonder-Mechanik: `scripts/enemies/<id>.gd extends EnemyBase`
6. `scene_path` in CSV, erneut importieren
7. `python tools/generate_html.py`

### MMC Asset & Arena Übersicht — 2026-03-30

<details><summary>Sources</summary>

- `docs/overview_2026-03-30.md`

</details>

#### Status-Legende
✅ Komplett | ⚠️ Teilweise | ❌ Fehlt / Blockiert

---

#### 1. Arenen — Gesamtstatus

| Arena | Tiles | Objekte | Enemies | Floor-Script | Status |
|-------|-------|---------|---------|--------------|--------|
| CEO (Penthouse) | ✅ | ✅ | ✅ | ✅ CeoFloor | ✅ |
| FleshTek (Lab) | ✅ | ✅ | ✅ | ✅ FleshTekFloor | ✅ |
| Kantine | ✅ | ✅ | ✅ | ✅ KantineFloor | ✅ |
| Papierlosen | ✅ | ✅ | ✅ (3 Typen) | ✅ PapierlosenFloor | ✅ |
| Server Biome | ✅ | ⚠️ Props vorhanden, Deco unklar | ✅ (4 Typen) | ✅ ServerBiomeFloor | ⚠️ |
| **Gym** | ⚠️ Tiles da, kein FloorScript | ✅ | ❌ 12/16 fehlen | ❌ kein GymFloor | ❌ |
| Büro (Office) | ✅ | ✅ | ❓ | ❌ kein arena_main | ❌ |

---

#### 2. Fehlende Sprites — Gym Enemies (KRITISCH)

`gym_arena_main.gd` preloaded diese 12 Scenes — **Dateien existieren nicht** → Godot crasht beim Starten der Arena.

| Enemy-Key | Scene-Datei | Sprite vorhanden | Prio |
|---|---|---|---|
| gy_treadmill_victim | gy_treadmill_victim.tscn | ❌ | HOCH |
| gy_dumbbell_tosser | gy_dumbbell_tosser.tscn | ❌ | HOCH |
| gy_cardio_zombie | gy_cardio_zombie.tscn | ❌ | HOCH |
| gy_sauna_ghost | gy_sauna_ghost.tscn | ❌ | HOCH |
| gy_crossfit_fanatic | gy_crossfit_fanatic.tscn | ❌ | HOCH |
| gy_lockerroom_brute | gy_lockerroom_brute.tscn | ❌ | HOCH |
| gy_towel_whipper | gy_towel_whipper.tscn | ❌ | HOCH |
| gy_yoga_weirdo | gy_yoga_weirdo.tscn | ❌ | HOCH |
| gy_mirror_clone | gy_mirror_clone.tscn | ❌ | HOCH |
| gy_weight_lifter | gy_weight_lifter.tscn | ❌ | HOCH |
| gy_reception_drone | gy_reception_drone.tscn | ❌ | HOCH |
| gy_supplement_seller | gy_supplement_seller.tscn | ❌ | HOCH |

**Vorhandene Gym Enemies (mit Sprite & Scene):**
- gym_personal_trainer ✅ | gym_spinning_klasse ✅ | gym_protein_shaker ✅ | gym_kpi_monster ✅
- gym_betriebspruefer (Mini-Boss) ✅ | der_fitnessinstruktor_boss ✅ | die_ago_boss ✅

---

#### 3. Fehlende Sprites — Floor Tiles

| Arena | Situation | Was fehlt |
|---|---|---|
| Gym | `Gym_Tileset1/2.png` vorhanden (unsliced), kein `GymFloor`-Script | Slicing + GymFloor.gd |
| Server | Tech_Floor-Tiles gefixt ✅ | — |
| Büro | Tiles vorhanden (Office1/2) | arena_main.gd fehlt |

---

#### 4. Fehlende Sprites — Objekte / Decorations

| Arena | Vorhanden | Fehlt |
|---|---|---|
| CEO | 9 Props (props_a/b) ✅ | — |
| FleshTek | 9 Objekte ✅ | — |
| Kantine | 9 Objekte ✅ | — |
| Papierlosen | 12 Objekte ✅ | — |
| Server | prop_01 + props_a/b/c | Decorator-Integration prüfen |
| Gym | 4 Objekte + 5 Tile-Decals ✅ | — |

---

#### 5. Fehlende SFX

**Allgemein:** 158 SFX-Dateien vorhanden — gut aufgestellt.

| Kategorie | Status | Anmerkung |
|---|---|---|
| Waffen-Sounds | ✅ 30+ vorhanden | |
| Player-Hit-Sounds | ✅ 11 Chars | |
| Enemy-Death | ✅ | |
| Boss SFX | ✅ CEO, FleshTek, Server | |
| Gym Arena SFX | ❌ | Kein gym_boss_*, kein gym_enemy_death variant |
| Papierlosen SFX | ❌ | Kein pl_* Boss SFX, kein pl_enemy_death |
| Pickup SFX | ✅ | |
| UI | ✅ | |

---

#### 6. Orphaned Assets (vorhanden, aber nicht genutzt)

| Asset | Pfad | Notiz |
|---|---|---|
| Cloud-Tiles | assets/sliced_assets/cloud/ | Kein Arena-Script |
| Büro-Objekte | assets/sliced_assets/buero/ | Kein arena_main.gd |
| Beach-Tiles | assets/tiles/Beach/ | Kein Arena-Script |
| Parking-Lot-Tiles | assets/tiles/Parking_Lot/ | Kein Arena-Script |
| Rusted/Rotted/Clean | assets/sliced_assets/ | Shared-Decos, unklar wo |

---

#### 7. Nano Banana Prompts

##### 7.1 — Gym Enemies Sheet (12 fehlende Gegner)

Empfehlung: **2 Sheets à 6 Sprites** (je 2048×1024, 3×2 Grid)

**Sheet A — Gym_Enemies_02.png (6 Sprites)**

```
Pixel art sprite sheet, 2048x1024px, 3 columns x 2 rows grid, transparent background (pure magenta #F705F9 background for chroma key removal), isometric top-down perspective, dark corporate gym setting, consistent warm orange-brown lighting, each sprite centered in its 682x512 cell.

Characters (left-right, top-bottom):
1. TREADMILL VICTIM: Exhausted office worker in grey suit running on treadmill, wide glassy eyes, sweat drops, tie flapping, 16-bit pixel art style
2. DUMBBELL TOSSER: Muscular HR grunt in tank top and dress pants, aggressively hurling dumbbells, red face, bulging veins
3. CARDIO ZOMBIE: Undead-looking pale office drone on stationary bike, grey skin, hollow eyes, still wearing half a business suit, pedaling mindlessly
4. SAUNA GHOST: Translucent sweaty apparition in towel, wisps of steam, office badge still hanging from neck, menacing grin
5. CROSSFIT FANATIC: Wiry intense character in workout gear with excessive chalk hands, mid-jump-rope motion, manic expression
6. LOCKERROOM BRUTE: Large heavyset security guard type in gym towel, holding a locker door as a weapon, beet-red angry face

Style: 16-bit pixel art, MMC game aesthetic, same style as existing gym_personal_trainer.png and gym_protein_shaker.png sprites. Each character ~80-120px tall at game scale. No anti-aliasing. Clean pixel outlines.
```

**Sheet B — Gym_Enemies_03.png (6 Sprites)**

```
Pixel art sprite sheet, 2048x1024px, 3 columns x 2 rows grid, transparent background (pure magenta #F705F9 background for chroma key removal), isometric top-down perspective, dark corporate gym setting, consistent warm orange-brown lighting, each sprite centered in its 682x512 cell.

Characters (left-right, top-bottom):
1. TOWEL WHIPPER: Wiry older man in gym towel, whipping another towel as a weapon, mischievous grin, shower sandals
2. YOGA WEIRDO: Flexible contorting figure in yoga pants and blazer combo, twisted into unnatural pose, third eye on forehead, unsettling smile
3. MIRROR CLONE: Semi-transparent duplicate of a generic office worker, slightly glitched/pixelated appearance, holding a broken mirror shard
4. WEIGHT LIFTER: Enormous powerlifter in singlet, comically small head on massive body, Olympic barbell overhead, sponsored logos on suit
5. RECEPTION DRONE: Floating robotic receptionist head with headset, small body dangling below, holding a clipboard as weapon, cheerful rictus
6. SUPPLEMENT SELLER: Sketchy salesman type in gym wear, trenchcoat full of suspicious protein tubs, shady grin, sunglasses indoors

Style: 16-bit pixel art, MMC game aesthetic, same style as existing gym_personal_trainer.png and gym_protein_shaker.png sprites. Each character ~80-120px tall at game scale. No anti-aliasing. Clean pixel outlines.
```

---

##### 7.2 — Gym Floor Tiles Sheet

```
Pixel art tile sheet, 2048x2048px, 3x3 grid (9 tiles), transparent gaps between tiles (pure magenta #F705F9 background), top-down view, corporate gym floor aesthetics, dark charcoal/black rubber flooring.

Tiles:
1. Main rubber floor (dark charcoal, subtle grip texture, slightly worn) — MAIN TILE
2. Main rubber floor variant (same base, minimal scuff marks) — MAIN TILE
3. Rubber floor with motivational stripe (yellow/orange stripe, PAIN IS GAIN text, pixel font)
4. Sweat-stained floor section (dark wet patch, glistening highlights)
5. Rubber tile with weight drop damage (cracked/dented center)
6. Floor with gym logo inlay (corporate MMC gym crest, faded)
7. Floor transition/border tile (rubber meets concrete edge)
8. Mirror reflection floor (highly polished section near mirrors, reflects vague shapes)
9. Drain grate tile (dark metal grate, circular drain in center)

Style: 16-bit pixel art, top-down isometric, ~64x64px effective tile resolution, consistent lighting from top-left, same aesthetic as existing Kantine and Paperless floor tiles.
```

---

##### 7.3 — Gym Boss SFX Beschreibungen (für Audio-KI, z.B. ElevenLabs / Suno)

| SFX | Beschreibung |
|---|---|
| boss_gym_spawn | Power-up gym intercom jingle, distorted, weight plates clanging |
| boss_gym_phase2 | Treadmill speed-up alarm + protein shaker explosion |
| boss_gym_slam | Heavy barbell drop + floor impact reverb |
| gym_enemy_death | Short exhausted wheeze + gym equipment crash |

---

#### 8. Nächste Schritte (Prio-Reihenfolge)

1. ❌ **KRITISCH:** `gym_arena_main.gd` — 12 fehlende Enemy-Scenes → Godot crasht. Entweder Scenes anlegen (Placeholder) oder aus ENEMY_SCENES entfernen.
2. ❌ GymFloor.gd erstellen + Gym_Tileset slicen
3. ❌ Server Room Decorator-Integration prüfen
4. ⚠️ Gym Boss SFX erstellen
5. ⚠️ Papierlosen Boss SFX erstellen
6. ⚠️ Büro Arena entscheiden: aktivieren oder Assets als orphaned kennzeichnen

### Assets-Folder Restructure — Design

<details><summary>Sources</summary>

- `docs/superpowers/specs/2026-04-20-assets-folder-restructure-design.md`

</details>

**Status:** Implemented 2026-04-20 (branch `assets-restructure`, 22 commits)
**Scope:** `meat-machine-cycle/assets/` only. No changes to `scripts/`, `scenes/`, `resources/`.
**Goal:** Eindeutige, biom-zentrische Asset-Struktur, damit der Designer beim Ablegen neuer Assets nie raten muss, wohin eine Datei gehört.

---

#### 1. Problem

Der heutige `assets/`-Ordner ist historisch gewachsen und mischt Achsen:

- `assets/enemies/` ist flach (~60 PNGs aller Biome durcheinander).
- `assets/bosses/` ist nach Biom organisiert, aber mit eigener (deutscher, 1-stelliger) Nummerierung, die nicht mit `scenes/enemies/01_office, 02_server_room, …` übereinstimmt.
- `assets/tiles/` ist halb biom-organisiert, halb flach (lose Office1.png, Office2.png, Floor9.jpg).
- `assets/characters/` ist flach – alle 10 Charaktere mit 5–8 Sprite-Versionen liegen vermischt.
- `assets/sliced_assets/` ist eine Parallelstruktur zu `characters/`.
- 6 lose PNGs liegen direkt in `assets/` Root (`Office.png`, `CEO-Floor.png`, `Server_Floor.png`, `Motivational_Poster.png`, `nebel1.png`, `nebel2.png`).
- `music/` und `sfx/` sind komplett flach (>30 bzw. >50 Files).

Folge: Designer muss beim Ablegen oder Suchen jedes Mal raten. Doppelte/veraltete Assets bleiben unentdeckt.

#### 2. Nicht-Ziele

- Keine Änderungen an Code (Scripts, Scenes, Resources) — außer den `res://`-Pfaden, die Godot beim Move/Rename automatisch nachzieht.
- Keine Asset-Inhaltsänderungen (kein Re-Export, kein Re-Slicing).
- Keine `.import`-File-Edits von Hand — die werden von Godot beim Move/Rename automatisch nachgezogen.
- Keine Tonalitäts- oder Übersetzungsänderungen am Slug selbst (z.B. „abteilungsleiter" bleibt deutsch, wird nicht zu „department_head").

#### 3. Kanonischer Biome-Index

Eine einzige verbindliche Liste, übernommen aus `scenes/enemies/`-Konvention mit zwei Korrekturen:

| Slug                    | Anzeigename             |
|-------------------------|-------------------------|
| `01_office`             | Büro                    |
| `02_server_room`        | Server-Katakomben       |
| `03_ceo`                | CEO-Penthouse           |
| `04_cafeteria`          | Cafeteria (vorher: kantine) |
| `05_fleshtek_lab`       | Fleshtek-Lab (vorher: fleshtek) |
| `06_recycling`          | Recycling-Anlage        |
| `07_fleshtek_outpost`   | Fleshtek-Außenposten    |
| `08_gym`                | Gym                     |
| `09_cloud`              | Cloud (eigenes Biom)    |

2-stellige Nummerierung lässt freie Slots für künftige Biome (10+).

#### 3.1 Datei-Naming-Konvention

**Verbindlich für jede Datei und jeden Ordner unter `assets/`** — wird zusammen mit dem Move im selben Schritt durchgeführt.

**Regeln (in dieser Reihenfolge anwenden):**

1. **Alles klein**: `Klaus_v2.png` → `klaus_v2.png`
2. **Umlaute auflösen**: `ä→ae`, `ö→oe`, `ü→ue`, `Ä→ae`, `Ö→oe`, `Ü→ue`, `ß→ss`
   - Beispiel: `Büro_Tacker.png` → `buero_tacker.png`
3. **Leerzeichen → `_`**: `Cubicle Drone - Melee Rusher.png` → `cubicle_drone___melee_rusher.png` → siehe Regel 4
4. **Bindestriche `-` → `_`**: alle Trennzeichen vereinheitlichen
5. **Mehrfach-`_` zu einem `_` kollabieren**: `cubicle_drone___melee_rusher.png` → `cubicle_drone_melee_rusher.png`
6. **Nur `[a-z0-9_.]` zulassen**: alle anderen Zeichen (Apostrophe, Kommata, zusätzliche Punkte außer Extension, Klammern, Sonderzeichen) werden durch `_` ersetzt, danach erneut Regel 5 anwenden.
   - `MMC OST - Track  9 - Main_Menu.mp3` → `mmc_ost_track_9_main_menu.mp3` (Doppel-Space wird zwei `_`, dann durch Regel 5 zu einem)
7. **Punkt nur als Extension-Trenner**: `Sabine-comp.png` → `sabine_comp.png` (Bindestrich vor `comp` wird `_`)
8. **Klammern-Duplikate `(1)`, `(2)`** → File ist mit hoher Wahrscheinlichkeit ein Duplikat → `old_archived/` (statt umbenennen).
   - Beispiel: `MMC OST - Industrial (1).mp3` → `old_archived/mmc_ost_industrial_1.mp3`

**Beispiele (Vorher → Nachher):**

| Vorher                                              | Nachher                                          |
|-----------------------------------------------------|--------------------------------------------------|
| `Cubicle Drone - Melee Rusher.png`                  | `cubicle_drone_melee_rusher.png`                 |
| `Cubicle Drone - Melee Rusher_Spritesheet6x6.png`   | `cubicle_drone_melee_rusher_spritesheet6x6.png`  |
| `Der Abteilungsleiter - Mini Boss.png`              | `der_abteilungsleiter_mini_boss.png`             |
| `Patch Tuesday-Suicide Runner_Explosion.png`        | `patch_tuesday_suicide_runner_explosion.png`     |
| `Printer Jam - Mini Boss_Projectile.png`            | `printer_jam_mini_boss_projectile.png`           |
| `MMC OST - Boss Fight 3.mp3`                        | `mmc_ost_boss_fight_3.mp3`                       |
| `MMC - OST - Carpet Floor2.mp3`                     | `mmc_ost_carpet_floor2.mp3`                      |
| `ClawMachineGames - MMC OST Track 1 - Neon Faultline.mp3` | `clawmachinegames_mmc_ost_track_1_neon_faultline.mp3` |
| `Klaus-32x32-pixel-art-character-in-a-three-quarter-vie-256px-36.png` | `klaus_32x32_pixel_art_character_in_a_three_quarter_vie_256px_36.png` |
| `Dr. Fleisch - Der Bio-Hacker.png`                  | `dr_fleisch_der_bio_hacker.png`                  |

**Mechanik:** Rename wird über die **Godot-FileSystem-Dock-Rename**-Funktion (F2) gemacht — synchron zum Move im selben Schritt. Godot pflegt `.uid`, `.import` und alle `res://`-Referenzen in `.tscn`/`.tres`/`.gd` in einem Vorgang nach. Niemals via Terminal-`mv` umbenennen, sonst brechen Referenzen.

**Existierende bereits-konforme Filenames** (z.B. `corpo-drone.png`, `nebel1.png`) bekommen lediglich Bindestrich→Underscore-Behandlung: `corpo_drone.png`, `nebel1.png` (letzteres bleibt unverändert).

#### 4. Zielstruktur

```
assets/
├── biomes/
│   ├── 01_office/
│   ├── 02_server_room/
│   ├── 03_ceo/
│   ├── 04_cafeteria/
│   ├── 05_fleshtek_lab/
│   ├── 06_recycling/
│   ├── 07_fleshtek_outpost/
│   ├── 08_gym/
│   └── 09_cloud/
│
├── characters/
│   ├── klaus/
│   ├── carmen/
│   ├── dr_fleisch/
│   ├── ingrid/
│   ├── jurgen/
│   ├── kosta/
│   ├── null/
│   ├── roxy/
│   ├── sabine/
│   └── unit_404/
│
├── weapons/
├── pickups/
├── vfx/
├── ui/
├── fonts/
├── shaders/
│
├── music/
│   ├── menus/
│   ├── biomes/
│   │   ├── 01_office/
│   │   ├── … (alle 9 Biome)
│   │   └── 09_cloud/
│   └── bosses/
│
├── sfx/
│   ├── bosses/
│   │   ├── 01_office/
│   │   ├── … (alle 9 Biome)
│   │   └── 09_cloud/
│   ├── enemies/
│   ├── weapons/
│   ├── player/
│   ├── pickups/
│   └── ui/
│
└── old_archived/
```

##### 4.1 Biome-Subordner (gilt identisch für alle 9 Biome)

```
biomes/<NN_slug>/
├── enemies/
│   ├── trash/
│   │   └── <enemy_name>/        ← pro Trash-Enemy ein Ordner
│   └── bosses/
│       └── <boss_name>/         ← pro Boss/Mini-Boss ein Ordner
├── tiles/                       ← Tilemap-Atlanten
├── backgrounds/                 ← Vollbild-Hintergründe / Floor-Texturen
├── decorations/                 ← statische, nicht-zerstörbare Props
├── destructibles/               ← zerstörbare Welt-Objekte
└── props/portraits/             ← Boss-/Biome-Icons für UI
```

Pro-Enemy-/Pro-Boss-Subfolder, weil jeder Enemy 2–5 Files mitbringt (Sprite, Spritesheet, Projectile, Explosion, Variante). Bei ~20 Enemies pro Biom wird flach unübersichtlich; pro-Folder spiegelt zudem die `characters/<name>/`-Logik.

##### 4.2 Charakter-Subordner

```
characters/<name>/
```

Alle Sprites, Spritesheets, Slices und `_code.txt`-Hilfsfiles eines Charakters liegen zusammen. Ehemaliges `assets/sliced_assets/<name>/` wird hierher zusammengelegt.

##### 4.3 Music-Substruktur

```
music/
├── menus/        ← Title, Main Menu, Death, Credits
├── biomes/<NN_slug>/   ← biom-gebundene Tracks (Carpet Floor → 01_office, Industrial → 05_fleshtek_lab, …)
└── bosses/       ← Boss Fight 3, Long Boss Fight, Boss Process Access Denied, Boss Fight Themes
```

Charakter-Themes (z.B. AIisLove, EDM1, kpop1) werden vom Designer in den thematisch passendsten `biomes/<>` oder `menus/` einsortiert — kein eigener `characters/` Subordner (bewusste Entscheidung: zu wenige Tracks pro Char).

##### 4.4 SFX-Substruktur

```
sfx/
├── bosses/<NN_slug>/   ← boss_<name>_phase1/2/3, boss_<name>_spawn/laser/slam/…
├── enemies/             ← generische Hit/Death/Spawn (biom-übergreifend)
├── weapons/             ← Biohazard_Gun, Projectile-Sounds, Shotgun, Flamer, …
├── player/              ← Footsteps, Hurt, Death, Pickup-Hand
├── pickups/             ← XP-Gem, Heal, Coin
└── ui/                  ← Click, Hover, Confirm, Cancel
```

Boss-SFX sind die einzige biom-präfixierte SFX-Kategorie (weil Boss-Identität biom-gebunden ist). Alles andere global.

##### 4.5 `old_archived/`

```
old_archived/
```

Alphabetisch hinten, klar als „nicht aktiv" markiert. Sammelt:

- Veraltete Versionen (z.B. `Spambot_old.png`, `Firewall_old.png`, `Spambot_Spritesheet_old.png`)
- Duplikate (`MMC OST - Industrial.mp3` + `MMC OST - Industrial (1).mp3`, `MMC OST - unsetteling.mp3` + `MMC OST - unsettleing.mp3`)
- Generische gen-IDs (`gen-dd66957f-bde1-4abc-a9d7-b6128c1bb938.png`)
- Unklare Provenienz, die niemand zuordnen kann

**Regel:** Im Zweifel archivieren, niemals löschen. Archiv ist nicht für Ewigkeit — kann in späterem Cleanup-Task durchgegangen werden.

#### 5. Designer-Entscheidungsbaum

Für jede neue Datei in dieser Reihenfolge prüfen:

**Schritt 0 — Filename normalisieren** nach §3.1 (klein, Umlaute auflösen, Spaces/Bindestriche → `_`).

1. **Ist es Audio?**
   - Musik → `music/{menus|biomes/<NN>|bosses}/`
   - SFX → `sfx/{bosses/<NN>|enemies|weapons|player|pickups|ui}/`
2. **Gehört es zu einem spezifischen Biom?** → `biomes/<NN_slug>/...`
   - Gegner (kein Boss) → `enemies/trash/<name>/`
   - Boss/Mini-Boss → `enemies/bosses/<name>/`
   - Tilemap-Tile → `tiles/`
   - Vollbild-Hintergrund/Floor → `backgrounds/`
   - Welt-Prop, nicht zerstörbar → `decorations/`
   - Welt-Prop, zerstörbar → `destructibles/`
   - Boss-Portrait für UI → `props/portraits/`
3. **Ist es ein Spielcharakter (Player/Companion)?** → `characters/<name>/`
4. **Ist es eine Waffe?** → `weapons/`
5. **Ist es ein Pickup (XP-Gem, Heal-Drop, Coin)?** → `pickups/`
6. **Ist es ein VFX (Splatter, Smoke, Impact)?** → `vfx/`
7. **Ist es UI (Icon, Logo, Poster, Background-UI)?** → `ui/`
8. **Font/Shader?** → `fonts/` / `shaders/`
9. **Nichts trifft zu / unsicher?** → `old_archived/` mit Notiz an Tech-Lead

#### 6. Migration — Eckdaten

Die Migration ist im **Implementation Plan** detailliert. Eckdaten:

- Alle Moves **und** Renames laufen über die **Godot-FileSystem-Dock**-Funktionen (Drag→Move, F2→Rename), nicht über `mv` im Terminal. Godot pflegt dann `.uid`-Dateien, `.import`-Files und alle `res://`-Referenzen in `.tscn`/`.tres`/`.gd` automatisch nach.
- **Reihenfolge pro Datei:** erst Rename (§3.1), dann Move in den Zielordner — beides im selben Block, damit Refs nur einmal nachgezogen werden.
- Tests laufen nach jedem Biome-Block: `godot --headless --check-only` plus Smoke-Test eines Arena-Scenes.
- Ein Commit pro logischem Block (z.B. "01_office assets migriert + renamed", "music/biomes sortiert + renamed"), damit Rollback granular bleibt.
- `old_archived/` wird beim ersten Move-Block angelegt und befüllt sich opportunistisch — alles, wo sich der Designer beim Move unsicher ist, sowie alle `(1)`/`(2)`-Klammer-Duplikate (siehe §3.1 Regel 8).

#### 7. Designer-README

Im Implementation Plan ist eine kurze `assets/README.md` vorgesehen, die den Entscheidungsbaum (§5), den Biome-Kanon (§3) und die Naming-Konvention (§3.1) als Schnellreferenz enthält. Das ist die einzige neue Doku-Datei.

#### 8. Offene Punkte (für Implementation-Phase, nicht Design-Phase)

- **Tippfehler in bestehenden Slugs** (z.B. `Cliboard_Karen.png` — sollte `clipboard_karen` sein) werden in dieser Migration NICHT korrigiert. Nach Naming-Konvention wird daraus `cliboard_karen.png` (Tippfehler bleibt). Separater Cleanup-Task später, wenn jemand die Asset-Datei ohnehin anfasst.
- **Sliced Files** mit unklarer Char-Zuordnung wandern zunächst zum Best-Guess-Char und können beim ersten Touch verschoben werden.
- **Music-Track-Themen** (z.B. ist „Track 7 - Chrome Cathedral" ein Biom oder Menü?) entscheidet der Designer beim Move-Block — wenn unklar, in `old_archived/` parken und in dedizierter Listening-Session zuordnen.
- **`assets/drops/`** (bisher 4 Files: Chips, Heal_Pickup_Office) löst sich auf:
  - `Chips.png` → `pickups/` (oder `biomes/04_cafeteria/decorations/` wenn nur dort verwendet)
  - `Heal_Pickup_Office.png` → `pickups/` (Heal-Pickup ist global, nicht biom-gebunden)

### MEAT MACHINE CYCLE — Entity Bible V2.0

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/entity_bible_v2.0.md`

</details>

> **Version:** 2.1 — Code-Reconciled  
> **Stand:** 2026-04-09  
> **Maintainer:** PRISM  
> **Scope:** Spielbare Charaktere · Gegner · Bosse · Waffen · Status-Effekte — Abgleich mit aktuellem Codestand

---

> *"Alle Charaktere sind Mitarbeiter der MeatCorp™. Manche freiwillig. Manche... kreativer."*

---

#### Inhaltsverzeichnis

1. [Spielbare Charaktere](#1-spielbare-charaktere) — 10 Charaktere
2. [Normale Gegner](#2-normale-gegner) — 148 Gegner über 8 Biome (aus .tres)
3. [Bosse pro Level](#3-bosse-pro-level) — 22+ Bosse über 9 Level
4. [Waffen](#4-waffen) — 13 Startwaffen + Erweiterungen
5. [Status-Effekte & VFX](#5-status-effekte--vfx) — 12 Status-Typen (aus Code)
6. [Interaktions-Objekte](#6-interaktions-objekte) — 8 Objekte
7. [Upgrade-System](#7-upgrade-system) — 34 Standard + 13 Unique (aus Code)

---

#### 1. Spielbare Charaktere

##### Übersicht — Erweiterte Matrix

```mermaid
quadrantChart
    title Charakter-Übersicht: Komplexität vs. Power-Ceiling
    x-axis Einfach → Komplex
    y-axis Niedrige Power → Hohe Power
    quadrant-1 High Risk / High Reward
    quadrant-2 Low Risk / High Reward
    quadrant-3 Low Risk / Low Reward
    quadrant-4 High Risk / Low Reward
    Klaus: [0.25, 0.45]
    Roxy: [0.65, 0.70]
    Unit-404: [0.85, 0.90]
    Dr. Fleisch: [0.40, 0.35]
    Ingrid: [0.75, 0.55]
    Kosta: [0.90, 0.85]
    Sabine: [0.50, 0.25]
    Carmen: [0.80, 0.75]
    Jürgen: [0.60, 0.40]
    Null: [0.95, 0.95]
```

##### Stats-Vergleich — Vollständige Roster

| Charakter | HP | Speed | Damage | Crit% | Crit×  | Armor | Dodge% | Archetype |
|-----------|-----|-------|--------|-------|--------|-------|--------|-----------|
| Klaus | 100 | 105 | 10 | 10% | 1.5× | 5 | 5% | Allrounder |
| Roxy | 80 | 120 | 12 | 10% | 1.5× | 5 | 5% | Chaos |
| Unit-404 | 60 | 340 | 14 | 20% | 2.5× | 0 | 12% | Glass Cannon |
| Dr. Fleisch | 140 | 250 | 8 | 5% | 1.5× | 12 | 0% | Tank |
| Ingrid | 70 | 310 | 6 | 8% | 1.5× | 3 | 0% | Minion Master |
| Kosta | 80 | 290 | 8 | 10% | 1.5× | 4 | 0% | Lucky Support |
| Sabine | 95 | 260 | 7 | 10% | 1.5× | 3 | 5% | Debuffer |
| Carmen | 55 | 350 | 16 | 25% | 3.0× | 0 | 8% | Assassin |
| Jürgen | 120 | 240 | 10 | 5% | 1.5× | 7 | 2% | Zone Control |
| Null | 75 | 300 | 9 | 10% | 1.5× | 0 | 5% | Adaptive |

> **Quelle:** Alle Werte aus `resources/characters/*.tres` + Defaults aus `character_data.gd`

---

##### 🧑‍💼 Klaus — Der Bürokrat

> *"Ex-Sachbearbeiter. Wurde 'freiwillig' zum Kampf-Upgrade-Tester befördert. Hat Paragraph 47b unterschrieben ohne ihn zu lesen. Wie alle anderen auch."*

**Unlock:** Starter (immer verfügbar)  
**Passive:** *Beamten-Mentalität* — 10% Chance, dass Gegner ihn 1s ignorieren (CD: 8s). Startet mit 1 zufälligem Common-Upgrade.  
**Startwaffe:** Toaster Arm  
**Bevorzugte Tags:** Allrounder (keine Präferenz)

###### Lore
Klaus ist das, was passiert wenn man 12 Jahre lang Formulare 27b/6 bearbeitet und dann plötzlich ein Toaster-Arm-Upgrade genehmigt bekommt. Er weiß nicht genau warum. Er hat auch nicht gefragt. Fragen kostet Zeit, und Zeit ist Geld, und Geld gehört MeatCorp™.

Seine Beamten-Mentalität ist kein Segen — es ist ein Reflex. Manchmal starrt er einen Gegner so gleichgültig an, dass dieser kurz innehält und sich fragt, ob es einen Memo gibt den er verpasst hat.

###### Visual Design
- **Silhouette:** Mittelgroß, leicht gebückt. Krawatte weht dramatisch im Kampf.
- **Farbpalette:** Grau-Blau (MeatCorp™-Uniform), gedämpfte Neon-Akzente.
- **Details:** Mitarbeiterbadge sichtbar ("ANGESTELLTER NR. 4.891"), Toaster-Arm aus recyceltem Edelstahl.

###### VFX — Passive (Beamten-Mentalität)
- **Trigger:** Gegner ignoriert Klaus für 1s
- **Effekt:** Kleines "📋"-Icon über dem Gegner, der Gegner stoppt kurz
- **Klaus:** Kurzes graues Schimmer um Sprite — wie kurzes "unsichtbar werden"

###### SFX
- **Footsteps:** Schlurfende, abgenutzte Ledersohlen auf Linoleumboden — unmotiviert, schleppend
- **Passive:** Trockenes, hallendes Stempelgeräusch (*KA-CHUNK*) + raschelndes Formular-Umblättern
- **Attack:** Blechernes Federspringen gemischt mit Toaster-Zischen
- **Crit:** Lautes aggressives *"DING!"* des fertigen Toasters + übersteuerte Bass-Boost
- **Hit-Reaction:** Gedämpftes Stöhnen + Kaffeetasse knallt hart auf Schreibtisch
- **Tod:** Langsames, qualvolles Ausrollen eines 90er-Nadeldruckers, der krächzend in Papierstau erstickt

---

##### 🔧 Roxy — Die Mechanikerin

> *"Baut ihre eigenen Implantate aus Schrott und Hoffnung. Hauptsächlich Schrott. MeatCorp™ hasst diesen Trick, aber der Trick kostet auch mehr als man denkt."*

**Unlock:** *(leer im Code — vermutlich Level-Bedingung noch nicht gesetzt)*  
**Passive:** *DIY-Implantate* (`passive_ability_id = diy_implantate`) — Jedes Upgrade hat +1 zufälligen Bonus-Effekt UND +1 zufälligen Nachteil.  
**Startwaffe:** Staubsauger (`starting_weapon_id = staubsauger`)  
**Bevorzugte Tags:** *(keine im Code)*

> **Doc vs. Code:** Bible hatte Speed 280, Code hat **120**. Damage im Code ist **12** (nicht 8). Roxy ist deutlich langsamer aber stärker als im alten Design.

###### Lore
Roxy hat sich selbst dreimal auseinander- und wieder zusammengebaut. Zweimal war das absichtlich. Sie kommt aus den unteren Etagen von Neo-Regensburg, wo Implantate vom Schwarzmarkt kommen und die Garantie "läuft bis du stirbst" lautet.

Ihre Upgrades funktionieren. Meistens. Das Unberechenbare ist kein Bug — es ist ihr Geschäftsmodell.

###### Visual Design
- **Silhouette:** Kleiner, kompakter. Energie gespeichert wie eine Feder.
- **Farbpalette:** Neon-Grün (FleshTek), Rostbraun (DIY), Kabel als Accessoire.
- **Details:** Sichtbare Implantat-Nähte, Kabel die funken. Ein Auge leuchtet grün.

###### VFX — Passive (DIY-Implantate)
- **Bonus-Effekt:** Neon-grüner Funken-Burst um Roxy
- **Nachteil:** Rotes Glitch-Frame auf Roxy-Sprite
- **VOLT-Synergie:** Elektrischer Arc über Roxy bei Aktivierung

###### SFX
- **Footsteps:** Asymmetrisches Klappern — weicher Sneaker-Schritt + hartes Kratzen freiliegender Kabel
- **Passive:** Kurzschluss-Knistern beim Bonus-Effekt, tiefer Glitch-Bass beim Malus
- **Attack:** Heulendes, übersteuertes Industriemotor-Ansaugen des Staubsauger 3000
- **Crit:** Motor jault ohrenbetäubend auf, spuckt Schrauben scheppernd aus
- **Hit-Reaction:** Widerliches Knirschen von brechendem Plastik und reißenden Kabeln
- **Tod:** Funkenüberschlag (*BZZZT*) + dramatischer Pitch-Drop einer auslaufenden Turbine

---

##### 🤖 Unit-404 — Der Defekte Bot

> *"Kampfroboter der Serie APEX-3. Softwarefehler Klasse B: Hält sich für einen Barista. Hardware-Fehler Klasse A: Ist trotzdem effizienter als alle anderen."*

**Unlock:** Boss 3 besiegen  
**Passive:** *404 Error* — Unter 30% HP: +50% Damage, +25% Crit Chance (Overclock-Modus). Sprite glitcht visuell.  
**Startwaffe:** Die Mikrowelle  
**Bevorzugte Tags:** NERVE, GLITCH

###### Lore
Unit-404 wurde gebaut um MeatCorp™-Anlagen zu schützen. Dann passierte ein Update, und seitdem besteht er darauf Kaffee zuzubereiten. Das Security-Protokoll ist noch da — es läuft nur parallel zu einer hartnäckigen Kaffeemaschinen-Simulation.

Im Overclock-Modus bricht das Barista-Overlay zusammen und das rohe Security-Protokoll übernimmt.

###### Visual Design
- **Silhouette:** Technisch, kantig. Läuft leicht diagonal zwischen zwei Betriebsmodi.
- **Farbpalette:** Weißes Chassis, blaue Akzente. Bei Overclock: Rot-Orange.
- **Details:** Kaffeetassen-Icon auf der Brust (Sticker). Kratzer und Reparaturspuren.

###### VFX — Passive (404 Error / Overclock)
- **Aktivierung:** Drastischer Screen-Flash (Rot), Sprite wechselt zu Glitch-Version
- **Dauernder Effekt:** Glitch-Flimmern am Sprite-Rand, rote Funken-Partikel
- **Crit-Treffer:** Größere, rötere Crit-Zahlen, Explosions-Partikel

###### SFX
- **Footsteps:** Präzises metallisches Klacken von Servomotoren, gelegentliches unkontrolliertes Ticken
- **Passive:** Windows-XP-Fehlergeräusch beim HP-Drop unter 30% → fließend in überhitzendes Lüfter-Heulen
- **Attack:** Tiefes, dröhnendes Magnetron-Brummen beim Mikrowellen-Placement
- **Crit:** Mikrowellen-*"BING"* nach Explosion — verzerrt, ohrenbetäubend, massiver Hall
- **Hit-Reaction:** Digitales Rauschen + blechernes Scheppern leerer Kaffeekanne auf Metall
- **Tod:** Bluescreen-Störgeräusch (*"BRRRRRRZT"*) bricht ab + Espressotasse zerspringt

---

##### 🧪 Dr. Fleisch — Der Bio-Hacker

> *"War mal zugelassener Chirurg. Dann hat er angefangen sich selbst zu operieren. Seither läuft es... mittel. Er würde es als 'iterativen Prozess' beschreiben."*

**Unlock:** 20 einzigartige Upgrades sammeln  
**Passive:** *Organisch* — Regen 1 HP/s. Schaden erhalten → +5% Damage für 5s (stackt 5×). FLESH-Synergie bei 2 statt 3 Upgrades.  
**Startwaffe:** Biohazard Spitter  
**Bevorzugte Tags:** FLESH

###### Lore
Dr. Fleisch begann als Chirurg bei FleshTek Industries. Er hörte auf, als er merkte dass er interessanter als Patient denn als Arzt war. Seitdem ist er sein eigenes Forschungsprojekt.

Schmerz ist für ihn Daten. Jeder Treffer sagt ihm etwas über seinen Körper, seine Grenzen, seine Fehlkalibrierungen.

###### Visual Design
- **Silhouette:** Massig, langsam. Breit. Wirkt modifiziert.
- **Farbpalette:** Fleischtöne, organisch-grün (Bio-Implantate), Blutrot-Akzente.
- **Details:** Organische Implantate, chirurgische Nähte die leuchten.

###### VFX — Passive (Organisch / Damage-Stack)
- **HP-Regen:** Pulsierendes Grün am Sprite-Rand (Herzschlag-Takt)
- **Damage-Stack:** Organische Implantate leuchten mit jedem Stack heller
- **Max Stacks:** Intensives grünes Glühen, Implantate pulsieren sichtbar

###### SFX
- **Footsteps:** Feuchtes, unangenehm schmatzendes *Schlorp* — wie Gummistiefel in dickem Pudding
- **Passive:** Überdimensioniertes Herz-Pumpen (*Thump-THUMP*) + Reißen chirurgischer Nähte beim Stacking
- **Attack:** Viszerales, würgendes Ausspucken — Eimer toxischer Wackelpudding gegen Wand
- **Crit:** Explosiver, extrem feuchter *Splatsch* + Säure-Brutzeln des Toxins
- **Hit-Reaction:** Nass-knirschendes Knorpelbrechen, das sich durch Regen sofort wieder zusammensetzt
- **Tod:** Gurgelnder Abfluss + saftiges Fleisch-Klatschen auf nackten Boden

---

##### 👥 Ingrid — Die Teamleiterin

> *"Hat nie einen Gegner getroffen. Aber ihre Untergebenen haben es getan. Das zählt doch, oder?"*

**Unlock:** Besiege 50 Gegner mit Allies  
**Passive:** *Delegation* — `passive_damage_mult = 0.7` (−30% eigener Schaden). Delegiert alles. Selbst den Schaden.  
**Startwaffe:** Meeting-Protokoll  
**Bevorzugte Tags:** *(keine im Code)*

###### Lore
Ingrid war Teamleiterin Level 3 bevor der "Vorfall" passierte. Jetzt leitet sie ein Team aus... Kollegen die nicht mehr sprechen können. Aber sie folgen noch immer ihren Anweisungen. Alte Gewohnheiten sterben schwer.

Ihre Führungskompetenz basiert auf einer einfachen Philosophie: "Andere sollen die Drecksarbeit machen." Das funktioniert auch im Kampf überraschend gut.

###### Visual Design
- **Silhouette:** Mittlere Größe, aufrechte Haltung. Trägt noch immer Business-Casual.
- **Farbpalette:** Professional-Blau (Management), goldene Akzente (Führungsebene).
- **Details:** Clipboard permanent in der Hand, Bluetooth-Headset am Ohr. Kleine "MANAGER"-Plakette.
- **Ally-Visual:** Beschwörte Cubicle Drones haben blaue Linie zu Ingrid (Command-Link).

###### Stats im Detail
- **HP:** 70 (niedrig — verlässt sich auf Allies)
- **Move Speed:** 310 px/s (mobile Management)
- **Base Damage:** 6 (schwach allein)
- **Armor:** 3
- **Dodge:** 0%
- **Delegation-Modifier:** `passive_damage_mult = 0.7` (−30% eigener Schaden)

###### VFX — Passive (Delegation)
- **Ally-Spawn:** Clipboard leuchtet auf, Drone erscheint mit blauer "ASSIGNED"-Notiz
- **Command-Link:** Dünne blaue Linie zwischen Ingrid und aktiven Allies (max 2)
- **Ally-Kill-Heal:** Kurzes goldenes "+1" über Ingrid, kleines Management-Zufriedenheits-Glimmer
- **Damage-Debuff:** Ingrids eigene Treffer haben reduzierten Impact-Flash (visuell schwächer)

###### Startwaffe — Meeting-Protokoll
- **Typ:** Summon — Beschwörung
- **Summon-Rate:** Alle 4s einen Cubicle Drone (max 2 gleichzeitig)
- **Drone-Lebensdauer:** 15s oder bei Raumwechsel
- **Drone-Stats:** HP: 20, Damage: 8, Speed: 100 px/s

###### Spielstil-Synergien
- **FLESH 3er-Synergie:** Ally-Kills triggern auch Spieler-Heal
- **CHROME:** Ally-Armor-Upgrades
- **Positioning:** Ingrid bleibt hinten, Allies vorne — Micro-Management erforderlich

###### SFX
- **Footsteps:** Scharfer, autoritärer Takt von Stöckelschuhen auf Fliesen — mobil, dominant, ungeduldig
- **Passive:** Hochpriorer Kalender-Ping (*"Pling"*) bei Ally-Heal + leises, zufriedenes Manager-Kichern
- **Attack:** Hartes Meeting-Protokoll-Klappern + frenetisches Drone-Tastatur-Hämmern
- **Crit:** Kugelschreiber-Klicken, das wie Peitschenhieb knallt
- **Hit-Reaction:** Empörtes scharfes Einatmen + Knistern zerrißender Besprechungsdokumente
- **Tod:** 50 ungelesene E-Mails gleichzeitig klingeln — verendet in schrillem Audio-Feedback-Loop

---

##### 🎓 Kosta — Der Praktikant

> *"Unbezahltes Praktikum. 'Wertvolle Erfahrung.' Er hat noch nicht gecheckt, dass die Waffe scharf ist."*

**Unlock:** 5 Runs abschließen  
**Passive:** *Praktikanten-Glück* — +15% Luck (seltenere Drops häufiger), +25% XP-Gewinn. Findet immer den besten Kaffee. Und die besten Upgrades.  
**Startwaffe:** Spreadsheet  
**Bevorzugte Tags:** *(keine im Code)*

> **Doc vs. Code:** Alte Bible hatte "Unwissenheit schützt" (Status-Resistenz + blinde Telegraphs). Im Code ist Kosta ein Lucky/XP-Support mit `passive_ability_id = praktikanten_glueck`.

###### Lore
Kosta macht ein Praktikum bei MeatCorp™. Ist das hier Teil der Ausbildung? Er ist sich nicht sicher. Er hat auch nicht gefragt. Fragen ist unbezahlt, und er wird schon nicht bezahlt.

Seine Unwissenheit über Gefahren macht ihn paradoxerweise gefährlicher. Er läuft in Situationen rein, vor denen erfahrene Kämpfer zurückschrecken würden.

###### Visual Design
- **Silhouette:** Jung, kleiner als andere Chars. Trägt Rucksack mit MeatCorp™-Praktikanten-Badge.
- **Farbpalette:** Helles Blau-Weiß (Praktikanten-T-Shirt "INTERN"), wird dunkler bei Damage.
- **Details:** Studentenausweis baumelt, Notizblock in der Tasche. Sicherheitsschuhe (ironisch).
- **Naive Animation:** Läuft manchmal in Telegraph-Zonen ohne zu zögern.

###### Stats im Detail (aus `kosta_data.tres`)
- **HP:** 80
- **Move Speed:** 290 px/s
- **Base Damage:** 8
- **Crit Chance:** 10%
- **Armor:** 4
- **Pickup Radius:** 60 (größter Radius aller Chars)
- **Passive Luck:** +15%
- **Passive XP Mult:** 1.25 (+25% XP)

###### VFX — Passive (Praktikanten-Glück)
- **Luck-Bonus:** Seltenere Upgrade-Drops erscheinen häufiger
- **XP-Boost:** XP-Gems geben +25% mehr Erfahrung
- **Praktikanten-Glück:** Höhere Chance auf bessere Rarität-Rolls

###### Startwaffe — Spreadsheet
- **Typ:** Ranged
- **weapon_id:** `spreadsheet`
- **Details:** *(Waffen-Stats in weapon_data oder scene definiert)*

###### Spielstil-Synergien
- **Farming-Build:** Schnelleres Leveln + bessere Drops
- **Unterstützend:** Durch Luck mehr seltene Upgrades für stärkere Builds
- **Einsteiger-freundlich:** Kompensiert niedrigeren Base-Damage durch bessere Drops

###### SFX
- **Footsteps:** Nervöses, schnelles Quietschen von Gummisohlen in Sicherheitsschuhen (*Quietsch-Quietsch*)
- **Passive:** Fröhliche, naive Pausenglocke wenn Status-Effekte abprallen oder Telegraphs ignoriert werden
- **Attack:** Hastiges, blechernes *Swish* — Cuttermesser unsauber durch dicke Pappe
- **Crit:** Lautes, glückliches *"ZACK!"* + überraschtes, kratziges *"Ups!"*-Stimm-Sample
- **Hit-Reaction:** Scheppern von Kleingeld + Notizblock + hektisches Keuchen
- **Tod:** Rucksack plumpst dumpf + monotone Warteschleifenansage setzt ein

---

##### ⚖️ Sabine — Die Compliance-Beauftragte

> *"Paragraph 42, Unterpunkt 7: Ihr Verhalten entspricht nicht den Richtlinien. Korrekturmaßnahmen sind eingeleitet. Widerspruch zwecklos."*

**Unlock:** 5 Bosse besiegen  
**Passive:** *Regulatorische Überprüfung* — 100px Aura um Sabine: Alle Gegner -15% Speed, -10% Damage. Jeder 5. Hit appliziert "Compliance Violation" (3s Slow + Damage Malus).  
**Startwaffe:** Der Locher  
**Bevorzugte Tags:** CHROME, FLESH

###### Lore
Sabine war Compliance-Beauftragte für Arbeitsschutz und Verfahrensrichtlinien. Sie hat jeden Verstoß dokumentiert. Jeden. Nach dem ersten Kampf hat sie begriffen: Verstöße gegen Überlebensrichtlinien sind auch Verstöße. Und müssen geahndet werden.

Ihre Aura ist nicht magisch — es ist reine, konzentrierte Bürokratie. Gegner werden langsamer, weil sie unbewusst versuchen, sich konform zu verhalten.

###### Visual Design
- **Silhouette:** Aufrecht, professionell. Clipboard und Stempel immer zur Hand.
- **Farbpalette:** Büro-Grau, Compliance-Blau, kleine rote "VIOLATION"-Stempel-Akzente.
- **Details:** Große "COMPLIANCE OFFICER"-Plakette, Stempel am Gürtel, digitales Tablet mit endlosen Formularen.
- **Aura-Visual:** Schwacher grau-blauer Kreis um Sabine (Regelungszone).

###### Stats im Detail (aus `sabine_data.tres`)
- **HP:** 95
- **Move Speed:** 260 px/s
- **Base Damage:** 7
- **Crit Chance:** 10% (nicht 6% wie in alter Bible)
- **Armor:** 3 (nicht 8 wie in alter Bible)
- **Dodge:** 5%

###### VFX — Passive (Regulatorische Überprüfung)
- **Aura:** Schwacher grau-blauer Kreis (100px Radius) um Sabine, pulsiert leicht
- **Compliance Violation:** Rotes "VIOLATION"-Stempel-Icon über betroffenem Gegner
- **Verlangsamungs-Effekt:** Betroffene Gegner haben leichtes graues Overlay
- **5. Hit Trigger:** Großer roter Stempel-Effekt, "§42 VERSTOBEN" Text kurz sichtbar

###### Startwaffe — Der Locher
- **Typ:** Melee — Pierce
- **Damage:** 22 pro Schlag (heavy strike)
- **Attack Speed:** 1.3 Swings/s (langsam, präzise)
- **Besonderheit:** Ignoriert die ersten 5 Armor-Punkte (penetrates bureaucracy)
- **VFX:** Klassisches "CHUNK"-Geräusch, perfekt runde Löcher in getroffenen Gegnern

###### Spielstil
- **Debuff-Support:** Sabine macht alle Gegner schwächer — Team-orientiert
- **Armor-Pen:** Der Locher durchschlägt Heavy-Armor-Gegner wie Firewalls
- **Zone-Control:** Gegner vermeiden ihre Aura — implizite Positionskontrolle

###### SFX
- **Footsteps:** Abgemessene, maschinell konstante Schritte (*Klack-Paus-Klack*) — exakt 260 px/s Takt
- **Passive:** Tiefes, bürokratisches Summen der Regulatorischen Zone + VIOLATION-Stempel jeden 5. Hit
- **Attack:** Hydraulisch-pressender *"CHUNK"* — klingt wie schwere Presse durch Stahl
- **Crit:** *"CHUNK"* durchschlägt den Sound-Mix + rieselndes Papier-Konfetti aus gegnerischer Armor
- **Hit-Reaction:** Scharfes Zischen + genervtes Seufzen + Knistern eines wertvollen Formulars
- **Tod:** Langsames, quietschendes Schreddern von hunderten Seiten in überlasteten Aktenvernichter

---

##### 🕵️ Carmen — Die Whistleblowerin

> *"Hat zu viel gesehen. Weiß zu viel. Redet zu wenig. Schlägt zu hart."*

**Unlock:** Secret Room finden  
**Passive:** *Classified Intel* — Aus Stealth: +200% Damage, Crits applizieren "Silenced" (1s). Kills aus Stealth alarmieren andere Gegner nicht für 1s.  
**Startwaffe:** Redacted File  
**Bevorzugte Tags:** NERVE, GLITCH

###### Lore
Carmen war interne Auditorin bei MeatCorp™. Sie hat Akten gefunden die nicht existieren sollten. Menschen gesehen die offiziell nicht da waren. Entscheidungen dokumentiert die nie getroffen wurden.

Jetzt ist sie offiziell auch nicht da. Das bedeutet: Alles was sie tut, ist auch nicht passiert. Ein perfekter Zustand für eine Kämpferin.

###### Visual Design
- **Silhouette:** Schlank, beweglich. Immer leicht geduckt — bereit zu verschwinden.
- **Farbpalette:** Gedämpfte Grautöne, matte schwarze Akzente. Fast unsichtbar.
- **Details:** Dunkle Sonnenbrille, Datenspeicher am Handgelenk, Badge mit durchgestrichenem Namen.
- **Stealth-Visual:** Bei Stillstand: Sprite wird 40% transparenter.

###### Stats im Detail (aus `carmen_data.tres`)
- **HP:** 55 (fragil — Glass Assassin)
- **Move Speed:** 350 px/s (schnellste!)
- **Base Damage:** 16
- **Crit Chance:** 25%
- **Crit Multiplier:** 3.0×
- **Armor:** 0
- **Dodge:** 8% (nicht 15% wie in alter Bible)
- **is_unlocked:** true (von Anfang an spielbar!)

###### VFX — Passive (Classified Intel)
- **Stealth-Mode:** Nach 1s Stillstand: Sprite wird transparent, schwacher "CLASSIFIED"-Overlay
- **Stealth-Hit:** Massiver Impact-Flash + "●●● REDACTED" statt normalem Damage-Text
- **Silenced-Status:** Getroffener Gegner hat schwarzen Balken-Overlay ("███"), stumm für 1s
- **Alert-Suppression:** Andere Gegner reagieren 1s verzögert auf Stealth-Kills

###### Startwaffe — Redacted File
- **Typ:** Thrown — Ranged Stealth
- **Damage:** 14 (Base) / 28 (aus Stealth)
- **Range:** 300px
- **Projektil-Speed:** 600 px/s (schnell, präzise)
- **Besonderheit:** Unsichtbares Projektil — nur Abschuss und Treffer sind sichtbar
- **Cooldown:** 1.2s

###### Spielstil
- **Hit-and-Run:** Stealth → massive Crit → Repositioning → repeat
- **Information-Warfare:** "Silenced"-Gegner alarmieren andere nicht
- **High-Skill:** Schwer zu meistern, sehr belohnend bei korrektem Timing

###### SFX
- **Footsteps:** Nahezu lautlos — nur ein kaum hörbares Rascheln von taktischem Stoff
- **Passive:** Gedämpftes elektronisches *"Zzzzt"* beim Stealth-Eintauchen (wie Mikrofon stummgeschaltet)
- **Attack:** Ultraschnelles *"Wusch"* des Redacted Files — unsichtbar, präzise wie Skalpell
- **Crit:** Audio-Aussetzer (totale Stille) → brutaler Papierschnitt → ohrenbetäubendes Zensur-*"BEEEEEP"*
- **Hit-Reaction:** Statik-Knacken einer gewaltsam unterbrochenen Funkverbindung
- **Tod:** Langes Zensur-Piepen, das langsam in Rauschen eines toten Senders fadet

---

##### 🧹 Jürgen — Der Hausmeister

> *"Kennt jeden Winkel. Jeden Kniff. Jeden Schalter. Und das ist sein Revier."*

**Unlock:** 15 verschiedene Event-Räume besuchen  
**Passive:** *Gebäudemanagement* — Kann 3 Traps pro Raum platzieren (Wet Floor/Stromkasten/Gesperrt-Schild). Mini-Map immer sichtbar. +25% Damage an Interaktions-Objekten.  
**Startwaffe:** Der Wischmopp  
**Bevorzugte Tags:** CHROME, FLESH

###### Lore
Jürgen arbeitet seit 23 Jahren als Hausmeister bei MeatCorp™. Er kennt Abkürzungen die auf keinem Plan stehen. Räume die offiziell nicht existieren. Schalter die niemand sonst findet.

Seine Traps sind keine Magie — es ist Erfahrung. Ein nasser Boden hier, ein überlasteter Stromkasten dort, ein "GESPERRT"-Schild das niemand hinterfragt.

###### Visual Design
- **Silhouette:** Breit, solide. Trägt Hausmeister-Overall und Schlüsselbund.
- **Farbpalette:** Arbeiter-Blau, Sicherheitsgelb, Rost-Braun (praktisch, funktional).
- **Details:** Massive Schlüsselsammlung, Werkzeugkiste als Rucksack, "FACILITY MANAGEMENT"-Badge.
- **Trap-Visual:** Platzierte Traps haben kleine "CAUTION"-Symbole nur für Jürgen sichtbar.

###### Stats im Detail
- **HP:** 120 (robust — langjährige körperliche Arbeit)
- **Move Speed:** 240 px/s (gemächlich, aber zielstrebig)
- **Base Damage:** 10 (solide Arbeiterhand)
- **Armor:** 7 (Schutzkleidung + Erfahrung)
- **Trap-Placement:** 3/Raum, 10s Dauer

###### VFX — Passive (Gebäudemanagement)
- **Mini-Map:** Kleine Karte in der Bildschirmecke zeigt Raum-Layout + Trap-Positionen
- **Trap-Placement:** Jürgen kniet kurz, Trap erscheint mit "MAINTENANCE"-Overlay
- **Wet Floor:** Gelber Slip-Kreis, Gegner werden verlangsamt und rutschen
- **Stromkasten:** Blauer Damage-Kreis, regelmäßige Elektro-Schocks
- **Gesperrt-Schild:** Rotes Blocker-Symbol, blockiert Gegner-Pathing für 5s

###### Trap-Arsenal
1. **Wet Floor Sign:** 80px Slow-Zone, -50% Speed, 10s
2. **Überladener Stromkasten:** 60px Damage-Zone, 15 DPS, Overclocked-Status
3. **"GESPERRT"-Schild:** Blockiert Gegner-Pfad, 5s Dauer, AI avoidance

###### Startwaffe — Der Wischmopp
- **Typ:** Melee — Arc Cleaner
- **Damage:** 12 pro Sweep
- **Attack Speed:** 1.8 Swings/s
- **Range:** 80px Arc (120° Sweep)
- **Besonderheit:** "Reinigt" Status-Effekte von Gegnern (entfernt Buffs)
- **VFX:** Wassertropfen bei Swing, "CLEANED"-Text bei Status-Removal

###### Spielstil
- **Zone-Denial:** Traps kontrollieren Battlefield-Flow
- **Utility:** Mini-Map + Status-Cleansing bieten Informations- und Tactical-Edge
- **Solide Basis:** Nicht spektakulär, aber verlässlich und vielseitig

###### SFX
- **Footsteps:** Nasses, quietschendes *Schlapp-Schlapp* — dicke Arbeitsschuhe auf poliertem Boden
- **Passive:** Schweres, klirrend rasselndes Schlüsselbund + Plastik-Schild aufstellen (*Klack*) bei Trap-Placement
- **Attack:** Nasses, klatschendes *Swoosh* — schwerer Lappen im 120°-Bogen gegen Fliesenwand
- **Crit:** Extrem schrilles Quietschen von nassem Gummi auf Glas (*"CLEANED!"*) bei Status-Removal
- **Hit-Reaction:** Klirrende Werkzeugkiste voller Schraubenschlüssel fällt um
- **Tod:** Klappendes Rollen des Wischeimers + Schmutzwasser schwappt gurgelnd auf den Boden

---

##### ⚡ Null — Das Datenleck

> *"Identität: nicht gefunden. Datum: gelöscht. Zweck: undefiniert. Funktion: adaptiv."*

**Unlock:** Mit jedem anderen Char einmal gewinnen  
**Passive:** *Datenexfiltration* — Kann letzte Gegner-Attacke für 8s "kopieren" und mit +150% Damage ausführen. Speichert 1 kopierte Fähigkeit. Bei Raumwechsel: Fähigkeit bleibt.  
**Startwaffe:** Ping  
**Bevorzugte Tags:** GLITCH, VOLT

###### Lore
Null war mal eine Person. Dann gab es einen Datenfehler. Personalakte: gelöscht. Gesichtserkennungs-Profil: beschädigt. Existenznachweis: nicht gefunden.

Was übrig blieb: Ein adaptives System das lernt. Jede Attacke, jede Bewegung, jede Taktik wird analysiert, kopiert, verbessert. Null ist nicht mehr menschlich — aber dafür effizienter.

###### Visual Design
- **Silhouette:** Fluktuierend. Pixel-Glitches an den Rändern. Nicht ganz stabil.
- **Farbpalette:** Data-Stream-Blau, Glitch-Magenta, Error-Code-Rot. Shift zwischen Modi.
- **Details:** Sprite verändert sich leicht je nach kopierter Fähigkeit. Pixel-"Rauschen" an Kanten.
- **Copy-Visual:** Kopierte Attacke wird als Overlay am Null-Sprite angezeigt.

###### Stats im Detail (aus `null_data.tres`)
- **HP:** 75
- **Move Speed:** 300 px/s (baseline)
- **Base Damage:** 9
- **Crit Chance:** 10% (nicht 12%)
- **Armor:** 0 (nicht 2)
- **Dodge:** 5% (nicht 10%)
- **Adaptive Stats:** Verhalten ändert sich je nach letzter Kopie

###### VFX — Passive (Datenexfiltration)
- **Copy-Trigger:** Wenn Gegner angreift: Kurzer Scan-Strahl von Null zum Angreifer
- **Copy-Success:** "DATA ACQUIRED"-Text, Null-Sprite bekommt Fähigkeits-Overlay
- **Copy-Execution:** Identische Attacke wie der Gegner, aber mit +150%-Damage-Modifikator
- **Ability-Storage:** Kleines Icon neben Null zeigt aktuelle kopierte Fähigkeit
- **Buffer-Clear:** Bei neuer Kopie: Alte verschwindet mit "OVERWRITE"-Text

###### Fähigkeits-Examples
- **Cubicle Drone Charge kopiert:** Null kann 8s lang ramming-attack mit +150% Damage
- **Spam Bot Burst kopiert:** Null feuert 3er-Email-Bursts mit 150% Schaden
- **Boss-Mechaniken kopiert:** Kann sogar Boss-Spezialattacken eine begrenzte Zeit nutzen

###### Startwaffe — Ping
- **Typ:** Ranged — Marking Tool
- **Damage:** 4 (niedrig — dient zum Copy-Triggering)
- **Fire Rate:** 4.0 Schuss/s (schnell)
- **Range:** 400px
- **Besonderheit:** Markiert Gegner für einfachere Copy-Opportunities

###### Spielstil
- **Ultimate Adaptive:** Völlig abhängig von Gegner-Typen im Raum
- **High-Skill:** Requires game knowledge aller Gegner-Mechaniken
- **Meta-Gaming:** Gegen bekannte Gegner extrem stark, gegen neue schwach

###### SFX
- **Footsteps:** Rhythmisches digitales 8-Bit-Knistern (*Bzt-Bzt*) der fluktuierenden Pixel-Glitches
- **Passive:** Synthetischer Scan-Sound (altes Modem-Einwählen) bei Kopie → harter *"OVERWRITE"*-Klick
- **Attack:** Spitzer, hochfrequenter Sonar-Ping des Marking Tools
- **Crit:** Ping verzerrt in aggressives Dubstep-Glitch-Kreischen (+150% Damage-Kopie)
- **Hit-Reaction:** Aggressives Pixel-Rauschen + Error-Code-Signale (Klinke aus vollem Verstärker)
- **Tod:** Mechanisches Festplatten-Schleifen + Kratzen → dumpfes Abschalten eines Groß-Servers

---

#### 2. Normale Gegner

> **148 Gegner-Resources** in `resources/enemies/` über 8 Biome + shared. Die folgenden Tabellen zeigen alle implementierten Gegner mit exakten Werten aus `.tres`.
> 
> **Behavior-Typen:** 0 = PATROL_CHASE · 1 = RANGED_BURST · 2 = TANK_SHIELD · 3 = SUICIDE · 4 = SUPPORT

---

##### Office-Gegner — Vollständige Tabelle (aus `.tres`)

| Name | HP | Damage | Speed | Range | CD | XP | Behavior | Proj |
|------|-----|--------|-------|-------|-----|-----|----------|------|
| Cubicle Drone | 30 | 8 | 120 | 80 | 0.8 | 5 | CHASE | — |
| Corpo-Drone | 20 | 6 | 165 | 80 | 1.0 | 4 | CHASE | — |
| Spam Bot | 30 | 8 | 90 | 250 | 1.5 | 6 | RANGED | ✓ |
| Corpo Agent | 40 | 9.6 | 130 | 200 | 0.8 | 9 | RANGED | — |
| Firewall | 72 | 12 | 50 | 60 | 2.0 | 12 | TANK | — |
| Floating Excel | 100 | 8 | 55 | 80 | 1.0 | 12 | CHASE | — |
| Clipboard Karen | 44 | 6.4 | 100 | 200 | 3.0 | 10 | SUPPORT | — |
| Patch Tuesday | 20 | 32 | 140 | 30 | 0.3 | 8 | SUICIDE | — |

---

##### 🟫 Cubicle Drone — Melee Rusher

> *"Weiß nicht mal, dass er kämpft. Hat den Memo nicht gelesen. Hat keinen Memo bekommen. Ist der Memo."*

**Behavior Type:** PATROL_CHASE  
**Biom:** Office (01)

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 30 |
| Kontakt-Damage | 8 |
| Speed | 120 px/s |
| XP | 5 |
| Loot-Gewicht | 1.0 |

###### Lore
Cubicle Drones sind das was entsteht wenn man Büro-Angestellte lange genug in Großraumbüros ohne Fenster sitzt. Irgendwann hört das Denken auf. Der Körper bleibt.

###### VFX
- **Chase-Aktivierung:** Rotes "!"-Sprite über dem Kopf
- **Kontakt:** Staub-Puff, heller Weiß-Flash
- **Tod:** Badge fällt auf den Boden

###### SFX
- **Alert/Aggro:** Komprimiertes, dumpfes Seufzen (*"Uuuhhh..."*) + schrilles Quietschen von Gummisohlen auf Linoleum
- **Wind-Up:** Hartes, knirschendes Maus-Klicken (mechanische 90er-Maus)
- **Attack:** Übersteuertes Tastatur-Gehämmer — blind auf Tasten
- **Hit-Reaction:** Blechernes Scheppern eines Tickers (Pitch-Variation ±15%)
- **Tod:** Dumpfes Kaffeebecher-Platschen + leises Wimmern
- **Besonderheit:** Im Patrol-State schlurfendes Schrittgeräusch (Loop)

---

##### 📧 Spam Bot — Ranged Burst

> *"Re: Re: Re: Fw: DRINGEND: Projektile!!! Bitte nicht ignorieren."*

**Behavior Type:** RANGED_BURST  
**Biom:** Ab Biom 1

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 30 |
| Kontakt-Damage | 8 |
| Speed | 90 px/s |
| Attack-Cooldown | 1.5s |
| Range | 250 px |
| Projektil | ✓ (projectile_scene) |

###### VFX — Projektile
- **Form:** Weißer Umschlag mit rotem "!"-Stempel
- **Flug:** Rotation wie geworfener Brief
- **Treffer:** Papier-Puff, "Ding"-Sound

###### SFX
- **Alert/Aggro:** Bitcrushed *"Sie haben Post!"*-Jingle — 3 Oktaven tiefer gepitcht, bedrohlich dröhnend
- **Wind-Up:** 56k-Modem-Einwählen (erste 0.5s, extrem schnell abgespielt)
- **Attack:** Überlasteter Tintenstrahldrucker beim Papierausspucken (*Zipp-Zipp-Zipp*)
- **Hit-Reaction:** Helles Windows-Popup-*"Ding"*
- **Tod:** Aggressiver *"Ding"* + ohrenbetäubendes Papierreißen
- **Besonderheit:** Ratterndes Festplatten-Lesen als Move-Loop

---

##### 🛡️ Firewall — Tank / Shield

> *"Zugang verweigert. Ihr Administrator ist tot. Bitte wenden Sie sich an den nächsten Administrator."*

**Behavior Type:** TANK_SHIELD  
**Biom:** Ab Biom 1

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 72 |
| Kontakt-Damage | 12 |
| Speed | 50 px/s |
| Range | 60 px |
| Shield-Block | 100% von vorne (±60°) |

###### VFX
- **Shield-Block:** Roter Funken-Burst, "BLOCKED"-Text
- **Flanken-Treffer:** Normaler Hit-Flash
- **Tod:** Schild zerspringt in rote Fragmente

###### SFX
- **Alert/Aggro:** Tiefes, dröhnendes Server-Summen (Sub-Bass) → hochpitchende Sirene
- **Wind-Up:** Schwere, schleifende Hydraulik beim Schild-in-Position-Rammen
- **Attack:** Dumpfes Metall-Klong (Schild-Slam)
- **Hit-Reaction:** Block: digitales *"BZZZT"* (Access Denied) | Körper-Treffer: hohles Metall-Krachen (Pitch -10%)
- **Tod:** Lang abwürgendes Herunterfahren einer Turbine → harter *"Klick"*
- **Besonderheit:** Permanentes, tiefes Server-Lüfter-Rauschen als Aura-Loop

---

##### 💥 Patch Tuesday — Suicide Runner

> *"Systemupdate wird installiert. Bitte nicht ausschalten. BITTE. NICHT—"*

**Behavior Type:** SUICIDE  
**Biom:** Ab Biom 1

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 20 |
| Kontakt-Damage | 32 (Explosion) |
| Speed | 140 px/s |
| Range | 30 px |

###### VFX
- **Sprint:** Digitaler Partikel-Trail
- **Pre-Boom:** Gelb-Weiß blinken, "INSTALLING 100%"
- **Update-Zone:** 3s Slow-Zone nach Explosion

###### SFX
- **Alert/Aggro:** Übersteuerter, verzerrter Windows-Benachrichtigungston
- **Wind-Up:** Penetranter Warnton, logarithmisch schneller und höher werdend (extremes Pitch-Upramp)
- **Attack:** Digital-verzerrter Knall + komprimiertes Bluescreen-Störgeräusch
- **Hit-Reaction:** Helles, glitchiges Piepen (zerkratzte CD)
- **Tod:** Trauriges, abwärts-gepitchtes *"Error"*-Düdüm (wenn getötet) | Explosion-Sound (wenn detoniert)
- **Besonderheit:** Digitales Tick-Tick-Ticken beim Sprint (Fortschrittsbalken-Loop)

---

##### 📋 Clipboard Karen — Support / Healer

> *"Ich möchte mit Ihrem Vorgesetzten sprechen. JETZT."*

**Behavior Type:** SUPPORT  
**Biom:** Ab Biom 1

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 44 |
| Kontakt-Damage | 6.4 |
| Speed | 100 px/s |
| Heal-Range | 200 px |
| CD | 3.0s |

###### VFX
- **Heal-Strahl:** Goldene Partikel-Linie
- **Prioritäts-Indikator:** Rotes "📊"-Icon über Karen

###### SFX
- **Alert/Aggro:** Scharfes, passiv-aggressives *"Ahem!"* durch Megaphon-Filter — unnatürlich komprimiert
- **Wind-Up:** Penetrantes, schnelles Kugelschreiber-Klicken (*Klick-Klack, Klick-Klack*)
- **Attack (Heilstrahl):** Engelshafter Synth-Chor → abrupt unterbrochen von Stempelgeräusch + Fax-Fiepen
- **Hit-Reaction:** Schnappend empörtes Einatmen
- **Tod:** Genervtes Ausatmen → lautes Klatschen von hunderten Papierblättern auf Boden
- **Besonderheit:** Schrilles Schreien wenn Karen als Prioritäts-Target markiert wird (Panorama-wandernd)

---

##### 🕴️ Corpo Agent — Melee Fast

> *"Identität: Keine. Funktion: Eliminierung. Badge-Nummer: [GESCHWÄRZT]."*

**Behavior Type:** PATROL_CHASE (fast)  
**Biom:** Ab Biom 1

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 40 |
| Kontakt-Damage | 9.6 |
| Speed | 130 px/s |
| Attack-Cooldown | 0.8s |
| Range | 200 px |

###### VFX
- **Sprint:** Bewegungs-Blur-Lines
- **Tod:** Krawattenknoten leuchtet rot

###### SFX
- **Alert/Aggro:** Durchdringendes Smartphone-Vibrieren auf Glasplatte
- **Wind-Up:** Scharfes, isoliertes Zischen (Stoff reißt durch die Luft)
- **Attack:** Extrem lauter, hallender *Stampf* (überdimensionaler Firmenstempel)
- **Hit-Reaction:** Kein Schmerzenslaut — nur ein präziser, trockener Impact (*"Thwack"*)
- **Tod:** Sauberes, hartes Klicken von zuschnappenden Aktenkofferschnallen
- **Besonderheit:** Sprints komplett lautlos — nur hochfrequentes, leises *"Zing"*

---

##### 🐛 Der Debugger — Ranged Homing + Revive

> *"Findet Fehler in dir. Behebt sie durch Schaden."*

**Behavior Type:** RANGED_BURST (Homing)  
**Biom:** FleshTek (05) — `ft_debugger_data.tres`

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 45 |
| Kontakt-Damage | 12 |
| Speed | 130 px/s |
| Range | 300 px |
| CD | 2.2s |

###### Lore
Der Debugger sucht systematisch nach Fehlern in Gegnern. Wenn er stirbt, startet er einmal neu — mit einem Patch. Der zweite Tod ist final.

###### VFX
- **Homing-Projektil:** Grüner geschwungener Strahl mit Tracking-Korrekturen
- **Revive:** "REBOOTING..."-Text, Schwarz-Weiß-Flackern
- **Priorität:** Greift Spieler mit meisten Upgrades zuerst an (sucht Bug-reiche Builds)

###### SFX
- **Alert/Aggro:** Elektronisches Zirpen (wütendes Insekt durch schlechtes Mikrofon)
- **Wind-Up:** Barcode-Scanner-Kreischen beim Fehler-Fund
- **Attack:** Zischender, glitchiger Laser — Pitch oszilliert wild (LFO an Tracking-Korrekturen)
- **Hit-Reaction:** Pures weißes Rauschen (0.1s kurz)
- **Tod:** 1. Tod: Knall → aufsteigender *"Rebooting..."* Windows-Start-Ton | 2. Tod: Röhrenmonitor zerspringt
- **Besonderheit:** Leises *"Searching..."* Sonar-Ping alle 2s im Patrol-State

---

##### 📊 Der Projektmanager — Support Buff-Giver

> *"Greift nicht an. Macht aber alles schlimmer. Das ist sein ganzer Job."*

**Behavior Type:** SUPPORT (Buff-Giver)  
**Biom:** FleshTek (05) — `ft_projektmanager_data.tres`

| Stat | Basiswert (Code) |
|------|-------------------|
| HP | 55 |
| Kontakt-Damage | 0 (greift nicht direkt an) |
| Speed | 100 px/s |
| Buff-Range | 200 px |

###### Lore
Projektmanager greifen nie direkt an. Sie optimieren andere. Das ist das Gefährliche.

###### VFX
- **Buff-Aura:** Gelbe Management-Partikel auf gepufften Gegnern
- **Gepuffter Gegner:** Kleines "📊"-Icon über dem Kopf
- **Emergency-Summon:** Gantt-Chart-Animation beim Drone-Spawn

###### SFX
- **Alert/Aggro:** Extrem lauter *"Teams-Call-Ring"* → bricht direkt ab
- **Wind-Up:** Rhythmisches Händeklatschen (zynischer Meeting-Applaus)
- **Attack (Buff):** Motivierender Synth-Swoosh + stark verzerrtes Gemurmel (*"Agil! Synergie! Blocker!"*)
- **Hit-Reaction:** Tief genervtes, herablassendes *"Mhm."* — kaum Pitch-Variation (absolute Ignoranz)
- **Tod:** Teures Whiteboard kracht in sich zusammen
- **Besonderheit:** Summt furchtbar fröhliche Aufzugmusik (Muzak) wenn nicht angegriffen

---

##### ✂️ Die Umstrukturierung — Split-Mechanik

> *"Wird aufgeteilt. Dann nochmal. Das ist auch eine Metapher."*

**Behavior Type:** PATROL_CHASE + Split  
**Biom:** FleshTek (05) — `ft_umstrukturierung_*.tres`

| Form | HP (Code) | Damage (Code) | Speed (Code) | Splits in... |
|------|-----------|---------------|-------------|-------------|
| Groß | 80 | 15 | 70 | 2× Mittel |
| Mittel | 35 | 10 | 100 | 2× Klein |
| Klein | 15 | 6 | 140 | — |

###### Lore
Corporate-Memo das lebt und sich selbst reorganisiert.

###### VFX
- **Split-Moment:** "REORG"-Text, weißer Flash, 2 neue Sprites entstehen
- **Visual:** Groß = vollständiges Dokument → Mittel = halbes Dokument → Klein = Zettel

###### SFX
- **Alert/Aggro:** Rauschen eines massiven, durchgeblätterten Aktenstapels
- **Wind-Up:** Aggressives Papier-Knüllen
- **Attack:** Hartes *Swoosh* (Guillotine / überdimensionierter Papierschneider)
- **Hit-Reaction:** Reißen von dickem Karton
- **Tod (Split):** Lautes *"RIIIITSCH"* + fehlerhaftes Copy-Paste-Scannergeräusch
- **Besonderheit:** Idle/Move-Sound geht bei jeder Split-Form eine Oktave nach oben (Groß=Sub-Bass, Mittel=normal, Klein=Chipmunk)

---

##### 💸 Der Freelancer — Chaos Fighter *(NICHT IMPLEMENTIERT)*

> *"Keine Loyalität. Greift manchmal andere Gegner an."*

**Behavior Type:** Chaos (70% Spieler / 30% andere Gegner)  
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 30 |
| Damage | 12 |
| Speed | 190 px/s |
| Chaos-Chance | 30% |

###### Lore
Hat kein festes Anstellungsverhältnis. Kann Heals/Buffs annehmen und dann gegen jeden einsetzen.

###### VFX
- **Friendly-Fire:** Freelancer greift anderen Gegner an
- **Verwirrung:** Andere Gegner reagieren irritiert

###### SFX
- **Alert/Aggro:** Münzen-Scheppern auf Blechtisch
- **Wind-Up:** Wütendes, unregelmäßiges Tastatur-Hämmern → lauter *"ENTER"*-Schlag
- **Attack:** Hartes Münz-Schnippen (abprallende Patronenhülse)
- **Hit-Reaction:** Gequältes Stöhnen (*"Meine Rate!"*)
- **Tod:** Alte Registrierkasse (*"Ka-Ching!"*) → weinend und ächzend schließend
- **Besonderheit:** Helles Kassengeräusch wenn Chaos-Angriff versehentlich anderen Gegner tötet

---

##### ⏱️ Das KPI-Monster — Zeiteskalation

> *"Wächst mit jedem vergangenen Quartal. Wurde nie auf seine Ziele angesprochen."*

**Behavior Type:** PATROL_CHASE + Zeiteskalation  
**Biom:** Gym (08) — `gym_kpi_monster_data.tres` (HP: 200, Speed: 120)

| Phase | HP | Damage | Speed | Timer |
|-------|-----|--------|-------|-------|
| Q1 | 40 | 8 | 80 | Start |
| Q2 | 80 | 14 | 110 | 15s |
| Q3 | 130 | 20 | 140 | 30s |
| Q4 | 200 | 28 | 160 | 45s |

###### Lore
Wird gefährlicher je länger man wartet. Metapher für verschleppte Probleme.

###### VFX
- **Quartal-Upgrade:** Sprite wächst physisch, neue "Q2/Q3/Q4"-Badges erscheinen
- **Escalation-Warning:** Bei Phasen-Übergängen kurzer Alarm

###### SFX
- **Alert/Aggro:** Dröhnender Gong (Börsen-Horn) + hektischer Ticker-Sound
- **Wind-Up:** Nadeldrucker rattert steil ansteigende Kurve (Pitch steigt mit)
- **Attack:** Brutales, tiefes Stampfen — Bass-Frequenz wird mit jedem Quartal wuchtiger
- **Hit-Reaction:** Zersplitterndes Plastik (Pitch sinkt bei jedem Treffer)
- **Tod:** Massive Slide-Whistle abwärts → peinliches Luftballon-Flattern (platzende Blase)
- **Besonderheit:** Alle 15s triumphales übersteuertes Firmen-Fanfaren-Jingle (Wachstum). In Q4: Schritte hallen mit bedrohlichem Reverb

---

##### 🏃 Die Praktikanten-Kohorte — Swarm Rusher *(NICHT IMPLEMENTIERT)*

> *"Erfahrung ist unsere einzige Währung. Wir erwarten, dass Sie uns damit bezahlen."*

**Behavior Type:** SWARM
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 12 |
| Kontakt-Damage | 4 |
| Speed | 150 px/s |
| Spawn-Gruppe | 5–8 Einheiten |

###### Lore
Das Ergebnis von zu vielen unbezahlten Praktika in zu engen Großraumbüros. Einzeln harmlos, im Schwarm unangenehm präzise darin, genau dort zu sein, wo man gerade nicht steht.

###### VFX
- **Sprite:** Graue, verwischte Silhouetten ohne Gesicht — im Schwarm überlappen sie sich zu einem wuseligen Mob aus Kaffeebechern und Notizblöcken
- **Schwarm-Movement:** Keine Kollision untereinander — bündeln sich zu einem dichten Blob
- **Tod:** Platzt in einen Haufen brauner Kaffee-Pixel, die langsam auf dem Boden verblassen

###### SFX
- **Alert/Aggro:** Panisches Quietschen von Gummisohlen auf Linoleumboden
- **Attack:** Übersteuertes Tastatur-Gehämmer (blind auf Tasten)
- **Tod:** Dumpfes Platschen eines fallengelassenen Papp-Kaffeebechers + leises Wimmern

---

##### 🔌 Der Kabelbinder — Area Denial / Trapper *(NICHT IMPLEMENTIERT)*

> *"Das IT-Ticket für den Kabelkanal ist seit 2018 offen. Bis dahin bleiben Sie bitte wachsam."*

**Behavior Type:** AREA_DENIAL
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 55 |
| Fallen-Damage | 8 DPS |
| Speed | 90 px/s |
| Falle-Cooldown | 3.0s |

###### Lore
Kein aggressiver Gegner — ein geduldiger. Legt Kabel-Stolperfallen und wartet. Hat seit Jahren niemanden mehr direkt angesehen.

###### VFX
- **Fallen-Visual:** Pulsierende gelb-schwarze Kabel-Zonen (30px Radius) mit blauem Elektro-Glitch
- **Placement-Animation:** Sprite bückt sich kurz — Cyan-Funke beim Platzieren
- **Falle aktiv:** Permanentes niederfrequentes Zucken der Kabel-Partikel

###### SFX
- **Alert/Aggro:** Scharfes Rauschen eines zugezogenen Kabelbinders (*Zzzzrrt!*)
- **Attack (Falle löst aus):** Hohes Brutzel-Summen wie ein durchbrennendes Industrie-Netzteil
- **Tod:** Festplatten-Schleifen, das abrupt in einem harten Klick abbricht

---

##### 🎯 Der Headhunter — Ranged Sniper *(NICHT IMPLEMENTIERT)*

> *"Ihr Profil auf LinkedIn war beeindruckend. Wir haben Sie zur sofortigen Eliminierung freigegeben."*

**Behavior Type:** RANGED_SNIPER
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 65 |
| Projektil-Damage | 25 |
| Speed | 70 px/s |
| Range | 400 px |
| Cooldown | 4.5s |

###### Lore
Steht völlig regungslos. Zielt. Schiesst einmal. Tödlich, wenn man den Telegraph ignoriert. Traegt den Aktenkoffer wie ein Scharfschuetzengewehr — weil es inzwischen eines ist.

###### VFX
- **Telegraph:** Hauchdünne rote Pixel-Laserlinie zum Spieler, die über 1.5s dicker und greller wird
- **Schuss:** Massiver blendend weißer Pixel-Strich (10px breit), der für einen Frame den halben Bildschirm durchschneidet
- **Idle:** Sprite steht beim Zielen vollständig still

###### SFX
- **Alert/Aggro:** Durchdringendes Vibrieren eines Smartphones auf Glasplatte
- **Attack:** Extrem lauter, hallender Stampf-Sound wie ein überdimensionaler Firmenstempel
- **Tod:** Sauberes Klicken von zuschnappenden Aktenkofferschnallen

---

##### 🗑️ Die mobile Schreddereinheit — Pull & Hook *(NICHT IMPLEMENTIERT)*

> *"Datenschutzkonforme Entsorgung schließt organisches Material ausdrücklich nicht mehr aus."*

**Behavior Type:** PULL_HOOK
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 110 |
| Kontakt-Damage | 18 |
| Speed | 60 px/s |
| Sog-Range | 200 px |

###### Lore
Industrieller Papierschredder auf Rollen. Zieht an. Zerreißt. Hinterlaesst keine Dokumente. Hinterlaesst auch keine Spieler.

###### VFX
- **Sprite:** Ständig leichtes 1-Pixel-Shake (Motor-Vibration)
- **Sog-Effekt:** Grauer konischer Sog-Overlay — weiße Papier-Partikel (1×1px) fliegen spiralförmig ins Zentrum
- **Damage-Visual:** Wer angesaugt wird, verliert rote "Dokument-Partikel"

###### SFX
- **Alert/Aggro:** Schweres, röchelndes Anlaufen eines verstopften Industriemotors
- **Attack:** Ratterndes Papier-Zerreißen, massiv verzerrt + Staubsauger-Heulen gemischt
- **Tod:** Metallisches Knirschen (Metall wird geschreddert) + helles Ausspucken einer Muenze (*Pling!*)

---

##### 👁️ Der Micromanager — Stealth Ambush *(NICHT IMPLEMENTIERT)*

> *"Ich schaue Ihnen nur kurz über die Schulter. Tun Sie einfach so, als wäre ich nicht da."*

**Behavior Type:** STEALTH
**Status:** ⚠️ Nur im Design — keine `.tres` im Code gefunden

| Stat | Basiswert |
|------|-----------|
| HP | 45 |
| Burst-Damage | 20 |
| Speed (Stealth) | 160 px/s |
| Ambush-Range | 50 px |

###### Lore
Unsichtbar. Immer schon da. Taucht direkt im Nacken auf, schlaegt zu, verschwindet sofort. Niemand bei MeatCorp™ hat ihn je direkt bestellt — er ist einfach ploetzlich im Raum.

###### VFX
- **Stealth-Mode:** Vollständig unsichtbar — nur eine leichte Shader-Distortion auf Boden-Tiles verrät seine Bewegung
- **Ambush:** Plötzliches Erscheinen direkt am Spieler mit hartem Magenta-Glitch-Frame
- **Rückzug:** Verschwindet nach dem Angriff sofort in einer Wolke aus neonweißen Pixeln

###### SFX
- **Alert/Aggro:** Penetrantes, schnelles Kugelschreiber-Klicken, das von Ohr zu Ohr wandert (*Klick-Klack, Klick-Klack*) — hörbar bevor er sichtbar wird
- **Attack:** Scharf komprimiertes, passiv-aggressives Räuspern (*"Ahem!"*), vollständig verzerrt
- **Tod:** Genervtes Ausatmen, das abrupt im Quietschen eines Faxgeräts abbricht

---

##### Gegner-Tabellen: Weitere Biome (aus `.tres`)

###### Server-Schlauch (02) — 18 Gegner

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Spinnen-Drohne | 18 | 5 | 155 | CHASE |
| Datenpaket | 22 | 9 | 175 | RANGED |
| Kabel-Arm | 25 | 8 | 125 | CHASE |
| Update-Runner | 28 | 18 | 140 | CHASE |
| Server-Kopf | 30 | 6 | 70 | RANGED |
| Kabel-Techniker | 35 | 7 | 80 | CHASE |
| Logic-Bomb | 35 | 45 | 150 | SUICIDE |
| Data-Wraith | 40 | 18 | 140 | CHASE |
| Bit-Siphon | 45 | 10 | 110 | RANGED |
| Packet-Sniffer | 50 | 12 | 100 | RANGED |
| Bus-Pirate | 55 | 8 | 130 | CHASE |
| Zombie-Hausmeister | 55 | 9 | 55 | CHASE |
| Garbage-Collector | 65 | 5 | 90 | SUPPORT |
| I/O-Warden | 90 | 15 | 60 | TANK |
| Stack-Overflow | 120 | 25 | 70 | TANK |
| Kernel-Crasher | 150 | 35 | 50 | TANK |

###### CEO Tower (03) — 25 Gegner

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Kellner | 22 | 7 | 135 | CHASE |
| Megafon-Android | 35 | 8 | 75 | RANGED |
| HR-Council Typ B | 45 | 11 | 140 | CHASE |
| Luxury-Drone | 60 | 12 | 180 | RANGED |
| HR-Council Typ A | 60 | 10 | 100 | CHASE |
| Schild-Traeger | 65 | 10 | 65 | CHASE |
| Tax-Evader | 65 | 18 | 155 | CHASE |
| Corporate-Espion | 70 | 12 | 145 | CHASE |
| Shareholder-Sentinel | 70 | 30 | 100 | RANGED |
| Legal-Dept. Droid | 75 | 10 | 115 | RANGED |
| Profit-Prophet | 80 | 5 | 100 | SUPPORT |
| Acquisition-Ace | 80 | 35 | 130 | RANGED |
| Zigarre-Cyborg | 85 | 14 | 55 | CHASE |
| Executive-Assistant | 85 | 22 | 130 | RANGED |
| PR-Proton | 85 | 14 | 110 | RANGED |
| HR-Council Typ C | 90 | 13 | 85 | CHASE |
| HR-Inquisitor | 95 | 15 | 110 | CHASE |
| Quarterly-Reviewer | 90 | 8 | 100 | CHASE |
| Lobbyist-Laser | 120 | 28 | 95 | RANGED |
| Portfolio-Protector | 140 | 18 | 80 | TANK |
| Golden-Handshake Bot | 150 | 20 | 120 | TANK |
| Der Kapitalblock | 320 | 30 | 42 | RANGED |
| Boardroom-Bouncer | 350 | 30 | 75 | TANK |
| CEO-Bodyguard | 250 | 40 | 120 | TANK |
| Board-Member (reg.) | 400 | 35 | 60 | TANK |

###### Kantine (04) — 30 Gegner

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Mail-Drohne | 25 | 6 | 100 | RANGED |
| Zombie-Koch | 28 | 8 | 120 | CHASE |
| Burnout-Manager | 30 | 7 | 60 | CHASE |
| Tablett-Träger | 30 | 5 | 110 | CHASE |
| Napkin-Nimble | 30 | 10 | 160 | RANGED |
| Kettensaegen-Koch | 35 | 10 | 140 | CHASE |
| Salad-Tosser | 35 | 10 | 140 | RANGED |
| Slicer-Drone | 35 | 15 | 125 | RANGED |
| Fork-Fiend | 40 | 14 | 140 | CHASE |
| Nutrient-Enforcer | 40 | 6 | 115 | SUPPORT |
| Bento-Box Bot | 45 | 4 | 110 | RANGED |
| Pest-Control Bot | 45 | 10 | 105 | RANGED |
| Condiment-Crusader | 50 | 5 | 105 | RANGED |
| Freezer-Ghost | 50 | 12 | 90 | RANGED |
| Steam-Vent Specter | 55 | 8 | 150 | CHASE |
| Meat-Grinder Mk.I | 55 | 12 | 95 | CHASE |
| Bewertungs-Bot | 60 | 0 | 110 | TANK |
| Metzger-Koch | 60 | 13 | 65 | CHASE |
| Microwave-Mimic | 60 | 20 | 110 | CHASE |
| Spoon-Striker | 65 | 22 | 90 | TANK |
| Schild-Trooper | 70 | 11 | 60 | CHASE |
| Dish-Washer | 75 | 8 | 80 | CHASE |
| Dumbwaiter-Drone | 80 | 15 | 100 | CHASE |
| Kantinen-Koch | 95 | 12 | 70 | RANGED |
| Vending-Vanguard | 120 | 18 | 50 | RANGED |
| Reinigungskraft | 130 | 8 | 85 | CHASE |
| Kitchen-Mascot | 180 | 30 | 80 | TANK |
| Chef-Automaton | 200 | 25 | 85 | TANK |

###### FleshTek (05) — 13 Gegner (ohne Bosse)

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Umstrukturierung (Klein) | 15 | 6 | 140 | CHASE |
| Debugger | 45 | 12 | 130 | RANGED |
| Projektmanager | 55 | 0 | 100 | SUPPORT |
| Umstrukturierung (Mittel) | 35 | 10 | 100 | CHASE |
| Umstrukturierung (Groß) | 80 | 15 | 70 | CHASE |
| Revisions-Loop | 85 | 6 | 130 | RANGED |
| Autonomer Arm | 95 | 14 | 180 | RANGED |
| Biomasse-Blob | 220 | 22 | 90 | CHASE |

###### Recycling (06) — 3 Gegner (ohne Bosse)

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Ausgestossener | 28 | 8 | 155 | CHASE |
| Schrottsammler | 38 | 10 | 110 | RANGED |
| Flickmacher | 50 | 6 | 85 | CHASE |

###### Gym (08) — 20 Gegner

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Cardio-Zombie | 90 | 10 | 75 | CHASE |
| Spiegel-Klon | 100 | 10 | 135 | CHASE |
| Empfangs-Drohne | 120 | 14 | 115 | RANGED |
| Protein-Shaker | 120 | 0 | 200 | CHASE |
| Laufband-Opfer | 120 | 12 | 190 | CHASE |
| Handtuch-Pitscher | 130 | 15 | 108 | RANGED |
| Sauna-Geist | 140 | 14 | 130 | CHASE |
| Yoga-Irrer | 150 | 13 | 145 | CHASE |
| CrossFit-Fanatiker | 160 | 16 | 175 | CHASE |
| Supplement-Dealer | 180 | 12 | 88 | SUPPORT |
| KPI-Monster | 200 | 20 | 120 | CHASE |
| Hanteln-Werfer | 220 | 22 | 95 | RANGED |
| Personal Trainer | 250 | 15 | 140 | CHASE |
| Umkleide-Bulle | 360 | 36 | 68 | TANK |
| Betriebsprüfer | 380 | 0 | 95 | CHASE |
| Spinning-Klasse | 400 | 45 | 120 | CHASE |
| Gewichtheber (reg.) | 420 | 52 | 52 | TANK |

###### Cloud (09) — 3 Gegner (ohne Bosse)

| Name | HP | Damage | Speed | Behavior |
|------|-----|--------|-------|----------|
| Datenpaket | 22 | 9 | 175 | RANGED |
| Korrumpiertes Protokoll | 55 | 14 | 100 | CHASE |
| System-Integrität | 70 | 5 | 65 | CHASE |

---

#### 3. Bosse pro Level

> **Quelle:** `Bosses_per_Level.xlsx` (autoritativ) + `resources/enemies/*.tres` + Boss-Scripts

##### Boss-Übersicht nach Level

| Level | Typ | Boss 1 | Boss 2 | Endboss (Boss 3) | Soll |
|-------|-----|--------|--------|------------------|------|
| **01 Office** | Arena | Printer Jam | Abteilungsleiter | CEO-Mech | 3 |
| **02 Server-Schlauch** | Schlauch | — | — | Server-Trinität (3 Einheiten) | 1 Encounter |
| **03 CEO Tower** | Arena | Merger-Megalith | Board-Member Construct | Reorg-Committee | 3 |
| **04 Recycling** | Arena | Fleischwolf-KI | Schrottgolem | Aktenvernichter | 3 |
| **05 Kantine** | Schlauch | — | — | Chefkoch + Suppentopf-Ungetüm | 1–2 |
| **06 FleshTek Lab** | Arena | Betriebsrat (Fusion) | Chief Wellbeing Officer | Agile Transformation | 3 |
| **07 FleshTek Outpost** | Arena | R&D-Prototyp | Chef-Biologin | Inkubator | 3 |
| **08 Gym** | Arena | Fitnessinstruktor | Die AGO (Spinning-Klasse) | Gewichtheber | 3 |
| **09 Cloud** | Arena | Ghost Boss (NG+) | Ghost Boss (NG+) | Ghost Boss (NG+) | 3 |

---

##### Level 01 — Office

###### 🖨️ Boss 1: Printer Jam

> *"PC LOAD LETTER. Was zur Hölle bedeutet PC LOAD LETTER?"*

| Stat | Wert (Code) |
|------|-------------|
| HP | 800 (Szene überschreibt .tres 320) |
| Kontakt-Damage | 9.6 |
| Speed | 0 (stationär!) |
| Attack Range | 420 px |
| XP | 25 |

**Phasen (aus `printer_jam_boss.gd`):**
- **P1 (>60%):** 5er-Spread alle 2s, Sog-Mechanik
- **P2 (60–25%):** 8er Doppel-Burst, Toner-Pfützen (12 DPS), mittlerer Sog
- **P3 (<25%):** 12er rotierend, Toner 1.5s Interval, Patch-Tuesday-Minions alle 8s, starker Sog

**SFX:** Quälend langsames Nadeldrucker-Hochfahren → Sauggeräusch beim Papierstau → "Ding"-Loop bei Tod

---

###### 👔 Boss 2: Der Abteilungsleiter

> *"Ihr Meeting wurde auf sofort verschoben. Teilnahme ist verpflichtend."*

| Stat | Wert (Code) |
|------|-------------|
| HP | 650 |
| Kontakt-Damage | 12 (.tres: 240 HP base, Szene skaliert) |
| Speed (Chase) | 110; Charge: 340; P3-Charge: 480 |
| XP | 20 |

**Phasen (aus `abteilungsleiter_boss.gd`):**
- **P1 (>60%):** Charge alle 3s, 2 Cubicle Drones alle 7s
- **P2 (60–25%):** Charge alle 1.8s, 3 Corpo Agents alle 5s
- **P3 (<25%):** Charge alle 1s, keine Summons — pure Aggression

---

###### ⚙️ Boss 3 (Endboss): CEO-Mech

> *"Vierteljährliche Ergebnisse sind raus. Sie sind... enttäuschend."*

| Stat | Wert (Code) |
|------|-------------|
| HP | 800 |
| Kontakt-Damage | 18 |
| Speed | 160 |
| XP | 50 |

**Phasen:**
- **P1 (PowerPoint):** 8 radiale Projektile, langsamer Takt
- **P2 (Quarterly Earnings, 50%):** +3 Cubicle Drone Adds, Ground-Slam (120px Radius) alle 8s
- **P3 (Golden Parachute, 20%):** Invulnerabilität alle 10s für 4s, AoE-Bombardement

**Audio:** Muzak-Metal (Fahrstuhlmusik → brutale Gitarrenriffs). Tod: Windows 95 Absturz-Sound.

---

##### Level 02 — Server-Schlauch

###### ⚡ Server-Trinität (1 Encounter, 3 Einheiten)

> *"WARNUNG: INFRASTRUKTUR-SCHUTZKLASSE AAA."*

**Verbund-Mechanik:** Solange ≥2 Einheiten aktiv: alle erhalten `incoming_damage_multiplier = 0.85` (−15% Schaden). Eine Einheit bekommt zufällig einen einmaligen **Revive-Schild** (20% HP bei 0).

| Einheit | HP | Speed | Tint | Phase-2-Trigger |
|---------|-----|-------|------|----------------|
| **Hochspannungsrelais** | 3000 | 95 (mobilste) | Gelb-Orange | 40% HP → Speed ×1.45 |
| **Kühlaggregat** | 2400 | 70 | Eisblau | 50% HP → Speed ×1.25 |
| **Redundanzserver** | 2800 | 55 (langsamste) | Cyan-Weiß | 40% HP → Speed ×1.2 |

**Angriffe Relais:** Lichtbogen (Teleport + 10-Schuss-Ring), Überspannung (14er 360°-Spread), Blackout-Kaskade (P2)
**Angriffe Kühlaggregat:** Cryo-Ring (8 Projektile), Kühlfluid-Zonen (−35% Speed, 9 DPS), Kältekaskade (P2)
**Angriffe Redundanzserver:** 5-Schuss-Fächer (P2: 8), Minion-Spawns (Korrumpiert + Datenpaket)

**Spawn-Formation:** Gleichseitiges Dreieck (240px Radius) um Spieler.
**Zusätzlich im Level:** Mainframe-Cluster (HP 1400, Speed 70) + Server-Rack-Triplex (Kühlsystem/Prozessor/Datenspeicher)

---

##### Level 03 — CEO Tower

###### 🏢 Boss 1: Merger-Megalith

> *"Wachstum durch Übernahme. Auch Ihre."*

| Stat | Wert (Code) |
|------|-------------|
| HP | 2000 |
| Kontakt-Damage | 30 |
| Speed | 55 → scripted bis 130 |
| XP | 200 |

**Phasen:**
- **P1 (>60%):** Charge + Absorb (frisst kleine Feinde in 160px, +3% max HP pro Absorption)
- **P2:** Shockwellen (18 Schaden)
- **P3:** Schnelle Charges & Shockwellen

---

###### 🏛️ Boss 2: Board-Member Construct

| Stat | Wert (Code) |
|------|-------------|
| HP | 1600 |
| Kontakt-Damage | 28 |
| Speed | 80 |
| XP | 180 |

**Phasen:**
- **P1 (>50%):** 6-Weg Spread (12 Damage)
- **P2:** DIVIDE → Klon mit ½ max HP, beide feuern 4-Weg (9 Damage)

---

###### 🔄 Boss 3 (Endboss): Reorg-Committee

| Stat | Wert (Code) |
|------|-------------|
| HP | 1800 |
| Kontakt-Damage | 22 |
| Speed | rollenabhängig |
| XP | 220 |

**Rollenzyklus (alle 8s, ab P2: 6s):**
- **TANK:** 40% Schadenreduktion, Slow-Charge
- **HEALER:** 2%/s Self-Heal + 6-Weg bei Rolleneintritt
- **DPS:** 3er-Burst Projektile
- **P3 (<20%):** DPS-Modus → 12er rotierender Ring

---

##### Level 04 — Recycling

###### 🔩 Boss 1: Fleischwolf-KI

> *"Ihre Verwertung beginnt jetzt. Bitte entspannen Sie sich."*

| Stat | Wert (Code) |
|------|-------------|
| HP | 5000 (shared) |
| Kontakt-Damage | 18 |
| Speed | 130 |

**Adaptive Mechanik:** Kopiert 2 Spieler-Upgrades, nutzt sie gegen den Spieler.
**Phasen:** Effizienz-Audit → Restrukturierung (60%) → Kündigung (25%) → Choice Point (5%): "VERTRAG KÜNDIGEN" / "DEN CYCLE ÜBERNEHMEN"

---

###### 🗿 Boss 2: Schrottgolem

| Stat | Wert (Code) |
|------|-------------|
| HP | 800 |
| Kontakt-Damage | 25 |
| Speed | 55 (×2 in P3) |

**Phasen:**
- **P1 (>55%):** Ground Slam (35 Damage), Charge; Tod spawnt 3 Schrottsammler
- **P2:** Scrap-Magnet (Tokens anziehen → Armor), 40% DR; verpasste Tokens heilen Boss 4% max HP
- **P3 (<25%):** Schutt-Hazard (10 DPS), doppelter Speed

---

###### ✂️ Boss 3 (Endboss): Aktenvernichter

| Stat | Wert (Code) |
|------|-------------|
| HP | 1500 (Szene; .tres: 600) |
| Kontakt-Damage | 20 |
| Speed | 85→140→160; Charge: 340 |

**Phasen:**
- **P1 (>50%):** Shredder-Burst (15 Damage), Sog-Kegel
- **P2 (50–25%):** Flickmacher-Spawns alle 20s, Confetti-Sturm (18× 6 Damage)
- **P3 (<25%):** Charge + Overheat-Radial (18 Damage)

---

##### Level 05 — Kantine

###### 🍳 Endboss: Der Chefkoch + Suppentopf-Ungetüm

**Chefkoch** (Koordinator, HP 600):
- **Tagesmenü:** Schwächster Feind in 300px → nach 2s getötet, alle anderen Feinde +30% Speed / +20% Damage für 15s
- **Kessel** (HP 300): Zerstört → Chef geht in **Rage**-Modus

**Suppentopf-Ungetüm** (HP 3500, Speed 55):
- **P1 (>40%):** 5-Fächer alle 4.5s, Meat Grinder Minions
- **P2 (40–30%):** 7-Fächer + Dampf-Slam AoE
- **P3 (<30%):** 9er Ring, Steam-Carpet, mehr Minions

---

##### Level 06 — FleshTek Lab

###### 🏭 Boss 1: Betriebsrat (Die Fusion)

| Stat | Wert (Code) |
|------|-------------|
| Mitglieder | Vorsitzender (1800 HP), Nervatur (1200 HP), Parasit-Kassierer (1400 HP) |
| Fusion-Form | Die Einheitsfront (5500 HP) |

**Mechanik:** Erster Tod → 15s Revive-Timer. 3 dauerhaft tot + 2 alive → **Fusion** zu "Die Einheitsfront"

---

###### 💚 Boss 2: Chief Wellbeing Officer

| Stat | Wert (Code) |
|------|-------------|
| HP | 1500 |
| Kontakt-Damage | 18 |
| Speed | 75 |

**Phasen:** Toxic Pools (8 DPS) → +5er Spread + Self-Heal → schneller, 8er Spread

---

###### 🔀 Boss 3 (Endboss): Agile Transformation

| Stat | Wert (Code) |
|------|-------------|
| HP | 1700 |
| Kontakt-Damage | 20 |
| Speed | 90 |

**Phasen:** Teleport 3s + 4er Spread → Teleport 1.8s + 8er + Rüstung → Teleport 0.8s + Afterimage-Ring + 12er

---

##### Level 07 — FleshTek Outpost

###### 🧬 Boss 1: R&D-Prototyp

| HP | Speed | Overclock-Speed | Phasen |
|----|-------|----------------|--------|
| 1400 | 140 | 300 | Trail-Pools → Overclock-Bursts → Dauer-Overclock |

###### 🧫 Boss 2: Chef-Biologin

| HP | Speed | Phasen |
|----|-------|--------|
| 1600 | 65/95/120 | Tentakel-Sweep + Blobs → mehr Blobs → Tracking-Shots |

###### 🥚 Boss 3 (Endboss): Inkubator

| HP | Speed | Phasen |
|----|-------|--------|
| 1800 | 0 (stationär) | Blob-Wellen → +Autonome Arme → Rotierender Spread |

---

##### Level 08 — Gym

###### 💪 Boss 1: Fitnessinstruktor

| Stat | Wert (Code) |
|------|-------------|
| HP | 1200 |
| Speed | 210 (schnell!) |

**Zyklus:** CARDIO (12s) → MORPH (1.5s) → STRENGTH (8s). Kettlebell-Salven (22 Damage), Groundwave (60 Damage, 200px Radius, 400 Knockback)

###### 🏋️ Boss 2: Die AGO

4× Aktionäre (je 1500 HP). Spawn-Intervall 60s → 75s. Spawnt zufällige Sub-Bosse aus Pool (Chefkoch, Megalith, Reorg, CWO, Gewichtheber). **Goldene Aktie** in AO: ×2 HP, ×1.5 Damage auf alle Kinder.

###### 🏆 Boss 3 (Endboss): Gewichtheber

| Stat | Wert (Code) |
|------|-------------|
| HP | 1800 |
| Kontakt-Damage | 35 |
| Speed | 55/90/130 |

**Phasen:** 1 Slam-Kette + 2 Shockwellen → 2+4 → 3+6

---

##### Level 09 — Cloud

###### ☁️ Boss P1: Die Korruption

| HP | Speed | Kontakt |
|----|-------|---------|
| 5000 | 48 | 22 |

**Muster:** Datenstrom 16× (12 Damage), Firewall-Laser (22/Tick), Corruption Bombs, Minion-Spawns (Korrumpiert + Integrität)

###### 🕳️ Boss P3: Das Void-Protokoll

| HP | Speed | Kontakt |
|----|-------|---------|
| 7500 | 30 (×1.5 ab 50%) | 30 |

**Muster:** Void-Cascade 20× (14 Damage), Void-Beam (35/Frame), Blackout + AoOs, Reality Collapse (8% max HP/s im Radius)

---

##### Shared / Spezial

###### 🖥️ Der Server (Cross-Biome)

| HP | Speed | Kontakt |
|----|-------|---------|
| 8000 | 80 (Multi bis 1.7×) | 20 |

**Phasen:** Salvo + Glitch-Teleport → +Ring + Minions → schnellere Salven + Überlast (Invuln, 3× Ring, Speed 3.5×)

###### 👻 Ghost Boss (NG+, Level 09)

> *"Du hast den Cycle übernommen. Lerne was das bedeutet."*

**Unlock:** Nur nach Ending "Cycle übernehmen"
**HP:** Variable (basiert auf bestem Run)
**Mechanik:** Kopiert deinen besten Run (Charakter, Upgrades, Bewegungsmuster). Bei Sieg: True Ending.

---

##### HR-Tribunal (Legacy)

> Das HR-Tribunal (`hr_tribunal_boss.gd`, `scenes/enemies/03_ceo/hr_tribunal.tscn`) existiert im Code unter 03_ceo, ist aber **nicht** in der xlsx-Boss-Tabelle gelistet. Möglicherweise als optionaler/geheimer Encounter oder deprecated.

| Stat | Wert (Code) |
|------|-------------|
| HP | 3× 100 (HR Manager + Compliance + Performance) |
| Mechanik | 10s-Revive-Fenster, Compliance absorbiert 50% Schaden |

---

#### 4. Waffen

##### Übersicht — Erweiterte Arsenalkarte

```mermaid
quadrantChart
    title Waffen: Reichweite vs. DPS
    x-axis Nahkampf → Fernkampf
    y-axis Niedriger DPS → Hoher DPS
    quadrant-1 Sniper-Klasse
    quadrant-2 Balanced Ranged
    quadrant-3 Support Melee
    quadrant-4 Heavy Melee
    Toaster Arm: [0.75, 0.55]
    Büro-Tacker: [0.65, 0.50]
    Kettensägen-Regenschirm: [0.15, 0.80]
    Die Mikrowelle: [0.40, 0.45]
    Aktenkoffer: [0.35, 0.65]
    Staubsauger 3000: [0.50, 0.35]
    Kabel-Peitsche: [0.25, 0.40]
    Meeting-Protokoll: [0.20, 0.30]
    Improvisiertes Messer: [0.10, 0.75]
    Der Locher: [0.20, 0.70]
    Redacted File: [0.80, 0.65]
    Der Wischmopp: [0.25, 0.45]
    Ping: [0.90, 0.25]
```

---

##### 🍞 Toaster Arm

> *"Ihr Toaster-Arm-Upgrade wurde genehmigt. Garantie erlischt bei Nutzung als Flammenwerfer."*

**Typ:** Ranged — Projektil  
**Startwaffe:** Klaus

| Stat | Wert |
|------|------|
| Damage | 5 pro Projektil |
| Brennen-DoT | 3 dps für 2s pro Treffer (BURNING, refresht) |
| Fire Rate | 3.0 Schuss/s |
| Range | 400 px |
| Charged Shot | 1.5s Hold → Flammenwerfer-Kegel |

###### VFX
- **Projektil:** Goldbraunes Toast-Rechteck, rotiert im Flug
- **Treffer:** Brennen-DoT entzündet Gegner — Flammen-VFX (`burn_flames.gd`) + orange flackernder Tint
- **Charged:** Orange Flammen-Kegel, Burning-Status auf Gegnern

---

##### 📎 Büro-Tacker

> *"Bei Headshots bitte Formular 12b in dreifacher Ausfertigung ausfüllen."*

**Typ:** Ranged — Burst

| Stat | Wert |
|------|------|
| Damage | 5 pro Klammer |
| Burst | 3er-Burst |
| Fire Rate | 1.5 Bursts/s |
| Range | 350 px |

###### VFX
- **Headshot:** "STAPLED!"-Text, Gegner wird an Wand "gepinnt" (Stun)

---

##### ⚡ Kettensägen-Regenschirm

> *"Wasserdicht. Kettenöl nicht inbegriffen."*

**Typ:** Melee — Block/Attack

| Stat | Wert |
|------|------|
| Damage | 18 pro Swing |
| Attack Speed | 1.8 Swings/s |
| Arc | 120° |
| Block | Rechtsklick — reflektiert Projektile |

###### VFX
- **Swing:** Orange-rote Funken-Trail
- **Block:** Projektile fliegen mit rotem Glow zurück

---

##### 📡 Die Mikrowelle

> *"HINWEIS: Nicht für Lebensmittel verwenden."*

**Typ:** AoE — Platzierbar

| Stat | Wert |
|------|------|
| Damage | 12 DPS (DoT) |
| AoE Radius | 80 px |
| Duration | 4s |
| Cooldown | 6s |

###### VFX
- **Zone:** Blauer Kreis auf Boden, Slow + Burning auf Gegnern
- **Explosion:** Großer weißer Flash nach 4s

---

##### 💼 Aktenkoffer des Schmerzes

> *"Inhalt: Quartalsbericht Q3, Schmerzensschreie (getrocknet), 47 Papier-Shuriken."*

**Typ:** Hybrid — Melee/Ranged Toggle

| Modus | Damage | Rate | Besonderheit |
|-------|--------|------|-------------|
| Melee | 15 | 2.0 Swings/s | 120 Knockback |
| Ranged | 8 × 5 Shuriken | CD: 3s | 45° Fächer |

###### VFX
- **Modus-Wechsel:** Koffer öffnet sich, 2s goldenes Leuchten
- **Shuriken:** Weiße Papier-Rotation, Papier-Puff bei Treffer

---

##### 🌀 Staubsauger 3000

> *"Saugt Gegner an. Spuckt sie wieder aus."*

**Typ:** Utility — Crowd Control

| Stat | Wert |
|------|------|
| Sog-Damage | 3 DPS |
| Sog-Range | 200 px Kegel (60°) |
| Ausspuck-Damage | 20 + 50% Max-HP |

###### VFX
- **Sog:** Hellgrauer Kegel, Gegner werden Richtung Spieler gezogen
- **Ausspuck:** Gegner als Projektil mit Rotations-Animation

---

##### ⚡ Kabel-Peitsche

> *"Endlich ein sinnvoller Einsatz für USB-C."*

**Typ:** Melee — Pierce/Chain

| Stat | Wert |
|------|------|
| Damage | 12 |
| Range | 140 px Linie |
| Pierce | Alle Gegner in Linie |
| Overclocked | Jeder 3. Hit |

###### VFX
- **Pierce:** Elektrischer Arc entlang 140px-Linie
- **Overclocked:** Cyan-weißer Burst, "⚡ OVERCLOCKED"-Text

---

##### 📋 Meeting-Protokoll

> *"Tagesordnung: Gegner eliminieren. Nächster Punkt: Weitere Gegner eliminieren."*

**Typ:** Summon — Minion Master  
**Startwaffe:** Ingrid

| Stat | Wert |
|------|------|
| Summon-Rate | Alle 4s |
| Max Allies | 2 Cubicle Drones |
| Drone HP | 20 |
| Drone Damage | 8 |
| Drone Lebensdauer | 15s |

###### VFX
- **Summon:** Clipboard leuchtet, Drone erscheint mit blauer "ASSIGNED"-Notiz
- **Command-Link:** Dünne blaue Linie zwischen Ingrid und Drones

---

##### 🔪 Improvisiertes Taschenmesser

> *"'Wertvolle Erfahrung.' Er hat noch nicht gecheckt, dass es scharf ist."*

**Typ:** Melee — High Risk/Reward  
**Startwaffe:** Kosta

| Stat | Wert |
|------|------|
| Damage | 18 |
| Attack Speed | 2.2 Swings/s |
| Range | 50 px (sehr kurz) |
| Backstab-Bonus | +50% Crit von hinten |

###### VFX
- **Backstab-Crit:** "BEGINNER'S LUCK!"-Text, größerer Impact

---

##### 📄 Der Locher

> *"Durchschlägt Bürokratie und Armor gleichermaßen."*

**Typ:** Melee — Armor Pierce  
**Startwaffe:** Sabine

| Stat | Wert |
|------|------|
| Damage | 22 |
| Attack Speed | 1.3 Swings/s |
| Armor Pierce | Ignoriert erste 5 Armor-Punkte |

###### VFX
- **Hit:** "CHUNK"-Geräusch, perfekt runde Löcher in Gegnern
- **Armor Pierce:** Durchschlägt Firewalls ohne Block-Effekt

---

##### 📁 Redacted File

> *"Klassifiziert. Verschlüsselt. Tödlich."*

**Typ:** Thrown — Stealth Ranged  
**Startwaffe:** Carmen

| Stat | Wert |
|------|------|
| Damage | 14 (Base) / 28 (aus Stealth) |
| Range | 300 px |
| Projektil-Speed | 600 px/s |
| Stealth | Unsichtbares Projektil |

###### VFX
- **Stealth-Hit:** "●●● REDACTED" statt normalem Damage-Text
- **Silenced-Status:** Schwarzer Balken-Overlay auf Gegner

---

##### 🧽 Der Wischmopp

> *"Reinigt Gegner von Status-Effekten. Und vom Leben."*

**Typ:** Melee — Arc Cleaner  
**Startwaffe:** Jürgen

| Stat | Wert |
|------|------|
| Damage | 12 |
| Arc | 80 px (120° Sweep) |
| Status-Cleansing | Entfernt Buff von Gegnern |

###### VFX
- **Sweep:** Wassertropfen-Effekt
- **Status-Removal:** "CLEANED"-Text bei Buff-Entfernung

---

##### 📡 Ping

> *"Findet Schwächen. Markiert Ziele. Kopiert Fähigkeiten."*

**Typ:** Ranged — Marking Tool  
**Startwaffe:** Null

| Stat | Wert |
|------|------|
| Damage | 4 (niedrig) |
| Fire Rate | 4.0 Schuss/s |
| Range | 400 px |
| Copy-Trigger | Markiert für Fähigkeits-Kopie |

###### VFX
- **Mark:** Kleines Target-Symbol über markiertem Gegner
- **Copy-Ready:** Scan-Linie zwischen Null und markiertem Ziel

---

##### 🧪 Biohazard Spitter

> *"Saugt Leben. Gibt Leben. Der Kreislauf ist unappetitlich."*

**Typ:** Ranged — Life Steal  
**Startwaffe:** Dr. Fleisch

| Stat | Wert |
|------|------|
| Damage | 6 |
| Fire Rate | 2.5 Schuss/s |
| Life Steal | 2 HP pro Treffer |
| Status | Appliziert Toxic |

###### VFX
- **Projektil:** Grünliche Bio-Kugel mit organischen Partikeln
- **Life Steal:** Grüne Partikel fließen vom Gegner zum Spieler

---

#### Neue Waffen — Kreative Erweiterungen

##### 💾 Die PowerPoint-Fernbedienung

> *"47 Slides. Endlose Möglichkeiten. Batterien nicht inbegriffen."*

**Typ:** Ranged — Slide Cycle  
**Tags:** NERVE, GLITCH

| Slide | Damage | Effekt | Cooldown |
|-------|--------|--------|----------|
| 1 — Einleitung | 8 | Einfacher Schuss | 0.8s |
| 2 — Überblick | 6 × 3 | 3er-Burst | 1.2s |
| 3 — Details | 15 | Piercing-Shot | 1.5s |
| 4 — Probleme | 0 | 2s Slow auf alle Gegner | 3.0s |
| 5 — Fazit | 25 | AoE-Explosion | 4.0s |

###### Lore
Die PowerPoint-Fernbedienung war Standard-Equipment für mittleres Management. Nach dem Update "Überzeugungs-Patch 3.0" haben die Slides direkten physischen Impact. Slide 47 wurde aus Sicherheitsgründen deaktiviert.

###### Visual Design
- Kleine schwarze Fernbedienung, LCD-Display zeigt aktuelle Slide-Nummer
- Slides zyklisch: 1→2→3→4→5→1 (repeat)
- Projektor-Beam: Kurzer Lichtstrahl vom Device zum Ziel

###### VFX
- **Slide-Anzeige:** Kleine "Slide 3/5"-Anzeige neben Spieler
- **Slide 1:** Standard-Projektil (weißer Lichtpunkt)
- **Slide 2:** 3 Lichtpunkte gleichzeitig (Burst-Pattern)
- **Slide 3:** Durchgehender Lichtstrahl (Pierce alle Gegner in Linie)
- **Slide 4:** Bildschirm-Flash, alle Gegner bekommen blaues Slow-Overlay
- **Slide 5:** Großer Licht-Burst am Aufprallpunkt, AoE-Ring-Effekt

###### Spielstil
- **Slide-Management:** Spieler muss Slide-Zyklus planen
- **Crescendo-Pattern:** Schwach → Mittel → Stark → Utility → Finale
- **Präsentations-Metapher:** Builds the argument, delivers conclusion

---

##### 🎯 Das Schlüsselband des Ruins

> *"23 Jahre Facility-Management in einem Meter Nylon. Jeder Schlüssel öffnet Schmerz."*

**Typ:** Melee — Grab/Throw  
**Tags:** CHROME, FLESH

| Stat | Wert |
|------|------|
| Grab-Range | 100 px |
| Grab-Damage | 10 |
| Throw-Damage | 18 + Momentum |
| Grab-Duration | 1.5s |
| Cooldown | 3.0s |

###### Lore
Das Schlüsselband von Jürgen hat Zugang zu jedem Raum in MeatCorp™. Inklusive Räumen die offiziell nicht existieren. Jetzt hat es Zugang zu Gegnern auch. Der Unterschied ist marginal.

###### Visual Design
- Langes Nylon-Band mit 15+ verschiedenen Schlüsseln
- Beim Grab: Band "fliegt" Richtung Gegner (Lasso-Effekt)
- Grabbed Gegner: Kurz "gefesselt"-Animation, wird dann geschleudert

###### VFX
- **Grab-Reach:** Schlüsselband fliegt in gerader Linie zum Ziel-Point
- **Grab-Success:** Band wickelt sich um Gegner, Schlüssel klirren
- **Throw:** Gegner fliegt in gewählte Richtung, crasht in Wände/andere Gegner
- **Momentum-Bonus:** Je weiter geworfen, desto mehr Damage (max 2× bei Wand-Impact)

###### Spielstil
- **Positioning-Tool:** Kann Gegner von Spieler weg schleudern
- **Crowd-Control:** 1.5s Disable auf einen Gegner
- **Combo-Potential:** Grab → Throw in andere Gegner für Collateral Damage

---

##### 📢 Das Compliance-Megaphon

> *"Achtung. Dies ist eine Durchsage. Sie verletzen Richtlinie 15b. Bitte korrigieren Sie Ihr Verhalten."*

**Typ:** Ranged — Sonic/Debuff  
**Tags:** CHROME, NERVE

| Stat | Wert |
|------|------|
| Damage | 6 |
| Range | 250 px Kegel (45°) |
| Debuff | -25% Speed, -15% Damage |
| Debuff-Duration | 5s |
| Fire Rate | 1.8 Schuss/s |

###### Lore
Das Compliance-Megaphon wurde für große Sicherheitsansagen entwickelt. Nach dem "Incident in Konferenzraum C" (alle Teilnehmer meldeten sich krank) wurde es in die Waffenkammer übertragen.

###### Visual Design
- Klassisches Megaphon, grau-blau, mit "COMPLIANCE OFFICER"-Aufkleber
- Sound-Wave-Kegel sichtbar während Nutzung
- Debuffed Gegner haben kleine "§§§"-Icons über dem Kopf

###### VFX
- **Sonic-Kegel:** Semi-transparenter grau-blauer Kegel (45° Öffnung)
- **Sound-Waves:** Konzentrische Kreise im Kegel
- **Debuff-Apply:** Rotes "VIOLATION"-Stempel-Icon über Gegner
- **Debuffed-Gegner:** Bewegungsanimationen verlangsamt, leichtes graues Overlay

###### Spielstil
- **Area-Debuff:** Schwächt alle Gegner in einem Kegel
- **Crowd-Control:** Ideal gegen Gruppen
- **Synergy:** Funktioniert gut mit anderen Damage-Dealern im Team

---

##### 💿 Die Archiv-CD

> *"Speicher: 650 MB. Inhalt: 22 Jahre MeatCorp™-Geschichte. Wahrheitsgehalt: Klassifiziert."*

**Typ:** Ranged — Boomerang Data  
**Tags:** GLITCH, VOLT

| Stat | Wert |
|------|------|
| Outbound-Damage | 12 |
| Return-Damage | 8 |
| Wurfweite | 400 px |
| Return-Zeit | 2.0s |
| Data-Corruption | 10% Chance pro Treffer |

###### Lore
Die Archiv-CD enthält das komplette digitale Gedächtnis von MeatCorp™ seit 2002. Niemand weiß, warum sie physischen Schaden anrichtet. Die IT-Abteilung vermutet einen "Read/Write-Error mit Reality-Buffer".

###### Visual Design
- Glänzende silberne CD, rainbow-prismatische Reflexionen
- Während Flug: Leichte Rotation, digitaler Trail
- Data-Corruption: Gegner "glitcht" kurz (Pixel-Verzerrung)

###### VFX
- **Outbound:** CD fliegt mit digitalem Trail (blau-weiß Partikel)
- **Return:** Gleiche Animation, etwas heller (more data loaded)
- **Data-Corruption:** 10% Chance: Getroffener Gegner hat 1s Glitch-Overlay
- **Corrupted-Gegner:** Kann für 3s eigene AI-Patterns vergessen (erratic movement)

###### Spielstil
- **Boomerang-Pattern:** Trifft auf Hin- und Rückweg
- **Risk/Reward:** Player muss in der Flugbahn bleiben für Catch
- **Corruption-RNG:** Adds unpredictability — pro/con für GLITCH-Builds

---

#### 5. Status-Effekte & VFX

> **Quelle:** `resources/status_effects/*.tres` + `status_effect_component.gd` (TINT_COLORS, Enum)

##### Alle 12 Status-Typen (aus Code)

| Enum | Status | Dauer | DPS | Tick-Rate | Damage-Bonus | Max Stacks | Tint (RGBA) | Effekt |
|------|--------|-------|-----|-----------|-------------|-----------|-------------|--------|
| 0 | **TOXIC** | 5.0s | 3.0 | 0.5 | — | 1 | (0.3, 1.0, 0.3) | DoT |
| 0 | **BIOHAZARD** (Toxic-Variante) | 3.0s | 4.0 | 0.5 | — | 1 | (0.3, 1.0, 0.3) | Stärkere DoT-Variante |
| 1 | **BURNING** | 3.0s | 5.0 | 0.5 | — | 1 | (1.0, 0.5, 0.1) | DoT |
| 2 | **FROZEN** | 3.0s | — | — | +30% | 1 | (0.3, 0.6, 1.0) | +30% incoming Damage via `incoming_damage_multiplier` |
| 3 | **OVERCLOCKED** | 10.0s | — | — | +25% | 1 | (1.0, 1.0, 0.2) | Bonus consumed via `consume_overclocked()` |
| 4 | **CORRUPTED** | 4.0s | — | — | +15%/Stack | **3** | (0.8, 0.2, 1.0) | +15% incoming pro Stack, max 3 |
| 5 | **SLOWED** | 4.0s | — | — | — | 1 | (0.5, 0.8, 1.0) | −25% `move_speed_multiplier` (floor 0.15) |
| 6 | **WEAKENED** | 4.0s | — | — | +35% | 1 | (1.0, 0.85, 0.2) | +35% incoming Damage |
| 7 | **SILENCED** | 3.0s | — | — | — | 1 | (0.4, 0.1, 0.6) | Setzt `can_attack = false` |
| 8 | **MARKED** | 5.0s | — | — | — | 1 | (1.0, 0.2, 0.2) | Null: +20% Damage vs. Marked; Rootkit-Synergy |
| 9 | **BLEED** | 4.0s | 2.0 | 0.5 | — | **5** | (0.9, 0.05, 0.05) | DoT, bis zu 5 Stacks |
| 10 | **CONFUSED** | 3.0s | — | — | — | 1 | (1.0, 0.08, 0.85) | Retargets auf nächsten anderen Gegner; Glitch-Tween |

##### Screen-Effekte

| Situation | Screen-Effekt | Dauer | Trigger |
|-----------|--------------|-------|---------|
| Spieler < 20% HP | Rote Vignette (pulsierend) | Dauerhaft | Health threshold |
| Boss-Phase-Change | Weißer Screen-Flash | 0.3–0.5s | Phase transition |
| Crit vs Boss | Frame-Freeze | 0.1s | Critical hit |
| Blue Screen (Boss 3) | Blauer Screen | 1.5s | Boss death |
| Choice Point (Boss 4) | Sepia-Overlay | Pause | 5% HP reached |

---

#### 6. Interaktions-Objekte

##### ☕ Der Kaffeeautomat

> *"Enthält: Flüssigkeit. Art: Braun. Wahrheitsgehalt: Unbekannt."*

**Typ:** Interaktiv, einmalig pro Raum

| Wahl | Effekt | Kosten |
|------|--------|--------|
| Doppelter Espresso | +30% Speed für 3 Räume, -2 HP/s | 5 Scrap |
| Entkoffeiniert | +15 HP | 3 Scrap |
| "Das Besondere" | Zufälliger Tag-Bonus für 1 Raum | 8 Scrap |

---

##### 🖨️ Der Kopierer

> *"Kopiert Projektile. Gelegentlich Mitarbeiter."*

**Typ:** Utility — Projektil-Kopierer

**Mechanik:** Aktiver Kopierer kopiert das nächste durchfliegende Projektil — erstellt gespiegelte Kopie in entgegengesetzte Richtung.

---

##### 📌 Das Schwarze Brett

> *"Informationen stehen drauf. Welche korrekt sind, ist nicht dokumentiert."*

**Typ:** Information — Raum-Vorschau

**Mechanik:** Zeigt die nächsten 2 Raum-Typen + Gegner-Spawn-Preview für nächsten Raum. Einmalig pro Run.

---

##### 🔥 Der Aktenvernichter

> *"Vernichtet Probleme. Manchmal Lösungen."*

**Typ:** Risk/Reward — Upgrade-Reroll

**Mechanik:** Vernichte 1 gewähltes Upgrade → Erhalte 1 zufälliges Upgrade der nächsthöheren Rarität.

---

##### 🏧 Der MeatCoin™-Geldautomat

> *"Hebt MeatCoins™ ab. Gebühren: 12%. Gebührengebühren: 4%."*

**Typ:** Meta-Währung-Konverter

**Mechanik:** In-Run: 10 Scrap = 3 MeatCoins™. Nützlich wenn Run aussichtslos ist.

---

##### 📋 Das Formular 27B/6

> *"Ohne ausgefülltes Formular darf ich Sie nicht durchlassen."*

**Typ:** Event-Raum — Bürokratie-Quiz

**Mechanik:** 3 Multiple-Choice-Fragen. Alle richtig = Heal 30%. 0 richtig = -15 Scrap "Bearbeitungsgebühr".

---

##### 🔌 Die Überspannungsschutz-Leiste

> *"6 Steckdosen. 1750 Joule Schutzenergie. Die Energie muss irgendwohin."*

**Typ:** Interaktiv — Einmalige Overcharge

**Mechanik:** Lädt alle Waffen für 30s mit +Overclocked-Effekt auf. Einmalig pro Biom.

---

##### 📞 Das Diensttelefon

> *"Nummer: 0800-HELP-ME. Wartezeit: Unendlich."*

**Typ:** Support — Boss-Intel

**Mechanik:** Gibt Hinweise auf Boss-Mechaniken als Text-Beschreibung. Kostet 15 Scrap.

---

#### 7. Upgrade-System

> **Quelle:** `upgrade_manager.gd` → `_load_upgrade_pool()` + `_load_unique_pool()`. Keine `.tres`-Dateien — Pool wird komplett in Code gebaut.

##### Rarity-Weights & Pity-System

| Rarity | Base-Weight (luck=0) | Luck-Modifier |
|--------|---------------------|---------------|
| COMMON | 4.0 | −0.05/luck |
| UNCOMMON | 2.0 | +0.01/luck |
| RARE | 1.0 | +0.03/luck |
| EPIC | 0.5 | +0.03/luck |
| LEGENDARY | 0.25 | +0.04/luck |
| CURSED | 0.25 | fix |
| UNIQUE | 0.0 | nur via Queue-Slot |

**Pity-System:** Nach X aufeinanderfolgenden COMMON-Drops:

| Streak | Common-Mult | Rare-Mult |
|--------|------------|-----------|
| ≥5 | 0.25 | 3.0 |
| ≥4 | 0.50 | 2.0 |
| ≥3 | 0.75 | 1.5 |

##### Standard-Pool (34 Upgrades, aus Code)

###### COMMON (9)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| koffein_basis | Koffein-Basis | NERVE | +5% Speed |
| discount_panzerung | Discount-Panzerung | CHROME | +50% Armor, 5% Abfall-Chance |
| rage_compiler | Rage-Compiler | NERVE | Kill: +3% Damage (max +30%, Reset/Raum) |
| spam_filter | Spam-Filter | VOLT | 20% Dodge auf Projektile |
| subdermal_patch | Subdermal-Patch | CHROME | +40% Armor |
| bio_expansion_s | Bio-Expansion S | FLESH | +5 Max HP |
| magnet_spule_s | Magnet-Spule S | CHROME | +5% Sammelradius |
| glueck_chip_s | Glücks-Chip S | GLITCH | +5% Luck |
| attackspeed_s | Überstunden-Stimulans S | NERVE | +10% Feuerrate |

###### UNCOMMON (8)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| koffein_implantat | Koffein-Implantat | NERVE | +10% Speed, −10° Accuracy |
| praezisions_chip | Präzisions-Chip | NERVE | +10% Crit Chance |
| bio_expansion_m | Bio-Expansion M | FLESH | +10 Max HP |
| xp_booster | XP-Booster | GLITCH | +25% XP |
| magnet_spule_m | Magnet-Spule M | CHROME | +10% Sammelradius |
| glueck_chip_m | Glücks-Chip M | GLITCH | +10% Luck |
| aoe_expander_s | Überdruckventil S | CHROME | +10% Zone-Radius |
| attackspeed_m | Überstunden-Stimulans M | NERVE | +20% Feuerrate |

###### RARE (14)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| bio_expansion_l | Bio-Expansion L | FLESH | +20 Max HP |
| bio_extraktor | Bio-Extraktor | FLESH | Kill heilt 5 HP |
| todesstoss_modul | Todesstoss-Modul | CHROME | +25% Crit-Damage |
| multishot | Multishot-Implantat | CHROME | +1 Projektil (±12° Spread) |
| pierce | Panzerbrechend | NERVE | +1 Pierce |
| split | Splittergeschoss | VOLT | Projektile splitten bei Aufprall |
| projektil_groesse | Massekaliber | CHROME | +25% Projektil-Größe |
| stack_overflow | Stack Overflow | GLITCH | 10. Kill/Raum: 50 AoE Damage |
| 404_not_found | 404 Not Found | GLITCH | 4. Hit: 50% 0 oder 4× Damage |
| magnet_spule_l | Magnet-Spule L | CHROME | +20% Sammelradius |
| glueck_chip_l | Glücks-Chip L | GLITCH | +15% Luck |
| attackspeed_l | Überstunden-Stimulans L | NERVE | +35% Feuerrate |
| aoe_expander_m | Überdruckventil M | CHROME | +15% Zone-Radius |
| aoe_expander_l | Überdruckventil L | CHROME | +20% Zone-Radius |

###### EPIC (2)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| biohazard_spitter | Biohazard Sucker | FLESH | Gegner-Leichen heilen 3 HP |
| random_access_memory | Random Access Memory | GLITCH | +1 Extra-Item bei Upgrade-Auswahl |

###### CURSED (2)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| glass_cannon_chip | Glass Cannon Chip | GLITCH | +100% Damage, Max HP halbiert |
| yolo_protocol | YOLO Protocol | GLITCH | 1. Treffer/Gegner: 3× Damage, Heilung off |

##### Unique-Pool (13 Upgrades, max_stacks: 1)

| ID | Name | Tag | Effekt |
|----|------|-----|--------|
| golden_parachute | Golden Parachute | CHROME | Tod: Scrap → NCPF 1:1 |
| nda_breach | NDA Breach | GLITCH | Minimap aufgedeckt |
| rootkit | Rootkit | VOLT | Marked-Gegner: 50% Schaden trifft Umgebung |
| kaffeefass_exzess | Kaffeefass-Exzess | FLESH | Letaler Hit → Revive 50% HP + Kaffee-AoE |
| schwarzmarkt_garantie | Schwarzmarkt-Garantie | CHROME | Roxy: DIY-Implantate ohne Malus |
| akte_x7 | Akte X-7 | NERVE | Crit-Kills: 50% Redacted-File-Pickup |
| unpaid_overtime | Unpaid Overtime | GLITCH | +10% Speed/10s (max +100%, Reset/Raum) |
| cyber_organik | Cyber-Organik | FLESH | FLESH+CHROME Capstone: Armor-Regen + Lifesteal→Temp-Armor |
| neural_interface | Neural-Interface | NERVE | NERVE+VOLT: Dash → Chain Lightning |
| viral_code | Viral-Code | GLITCH | GLITCH+FLESH: Status-Effekte 30% Spread |
| precision_engineering | Precision-Engineering | CHROME | CHROME+NERVE: Crits ignorieren Armor |
| system_malfunction | System-Malfunction | VOLT | VOLT+GLITCH: Overclocked-Tod → AoE (50% HP) |
| hostile_takeover | Hostile Takeover | CHROME | Bosse 2× Scrap + Legendary garantiert; Gegner +15% HP |

---

#### Server-Trinität — Deep Dive (Level 02)

> Detaillierte Dokumentation des Server-Trinität-Encounters. Zusammenfassung steht in Sektion 3 (Bosse pro Level, Level 02).

##### Konzept & Lore

Die **Server-Trinität** ist das dreifache Herzstück des Server-Schlauch-Bioms — drei spezialisierte Infrastruktur-Einheiten mit eingebetteten Direktiven: **Redundanz**, **Kühlung**, **Lastverteilung**.

**Verbund-Protokoll:** Solange ≥2 Einheiten aktiv: `incoming_damage_multiplier = 0.85` (−15% Schaden). Fällt auf 1.0 bei letzter Einheit.

##### Angriffe im Detail

**Hochspannungsrelais:**
| Angriff | Beschreibung | CD P1/P2 |
|---------|-------------|----------|
| LICHTBOGEN | Teleport 140px + 10-Schuss-Ring | 4.5s / 3.0s |
| ÜBERSPANNUNG | 14er 360°-Spread (langsam) | 7.0s / 5.0s |
| BLACKOUT-KASKADE (P2) | 3× 6-Schuss-Salven, 0.4s Abstand | 12.0s |

**Kühlaggregat:**
| Angriff | Beschreibung | CD P1/P2 |
|---------|-------------|----------|
| CRYO-RING | 8 Projektile, 360° | 6.0s / 3.5s |
| KÜHLFLUID-ZONE | 3× CryoHazardZone (−35% Speed, DPS), 5s Lebenszeit | 8.0s / 5.5s |
| KÄLTEKASKADE (P2) | 3× Cryo-Ring, 0.4s Pause | 14.0s |

**Redundanzserver:**
| Angriff | Beschreibung | CD P1/P2 |
|---------|-------------|----------|
| PROJEKTIL-SALVE | 5-Schuss-Fächer (42°, P2: 8) | 3.8s / 2.4s |
| MINION-SPAWN | 2× Korrumpiert (P2: +1 Datenpaket) | 11.0s / 6.0s |

##### Implementierung: ✅ Komplett

Alle 3 Boss-Scripts, Szenen, Resources und Arena-Controller (`server_biome_arena_main.gd`) sind fertig.

---

> *"Entity Bible V2.0: Ende. Alle Charaktere, Gegner, Waffen und Systeme sind Eigentum von MeatCorp™. Ihr Verständnis dieser Einheiten ist ebenfalls Eigentum von MeatCorp™. Weitere Fragen: Formular 88d einreichen. Bearbeitungszeit: Unbestimmt."*

---

**Erstellt:** 2026-03-12 | **Updated:** 2026-04-09 | **Maintainer:** PRISM | **Revision:** 2.1 — Code-Reconciled | **Total Entities:** 10 Characters, 148 Enemies (Code), 22+ Bosses über 9 Level, 13 Weapons, 47 Upgrades (34+13), 12 Status Effects

---

#### Appendix — Implementierungs-Stand (2026-04-09)

##### Was ist implementiert

| System | Status | Details |
|--------|--------|---------|
| **10 Spielbare Charaktere** | ✅ | Alle mit .tres, Szenen, Spritesheets |
| **148 Gegner** | ✅ | Über 8 Biome, alle mit .tres |
| **22+ Bosse** | ✅ | Alle 9 Level haben Boss-Encounters |
| **34 Standard-Upgrades** | ✅ | In `upgrade_manager.gd` |
| **13 Unique-Upgrades** | ✅ | Mit Effect-Scripts |
| **12 Status-Effekte** | ✅ | Alle mit .tres + Component-Logic |
| **Pity-System** | ✅ | Common-Streak-basiert |
| **Server-Trinität** | ✅ | 3-Boss-Encounter mit Verbund-Mechanik |
| **Wave-Arena-System** | ✅ | Ersetzt Room-to-Room |
| **Meta-Progression** | ✅ | MeatCoins, NCPF, Unlocks |

##### Noch offen / Design-Only

| Entity | Status |
|--------|--------|
| Freelancer (Chaos-Enemy) | ⚠️ Nur Design |
| Praktikanten-Kohorte (Swarm) | ⚠️ Nur Design |
| Kabelbinder (Trapper) | ⚠️ Nur Design |
| Headhunter (Sniper) | ⚠️ Nur Design |
| Schreddereinheit (Pull) | ⚠️ Nur Design |
| Micromanager (Stealth) | ⚠️ Nur Design |
| Ghost-Boss (Level 09) | ⚠️ Konzept vorhanden, Implementation unklar |
| Interaktions-Objekte | ⚠️ Design vorhanden, teilweise implementiert |

---

*"Die Cycle übernehmen oder verlassen — das ist die finale Entscheidung. MeatCorp™ wünscht Ihnen dabei viel Erfolg."*

### MMC — Asset Summary & Generation Backlog

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/asset_summary.md`

</details>

> **Stand:** 2026-03-09 | **Maintainer:** PRISM  
> **Zweck:** Vollständige Übersicht aller Assets — was existiert, was fehlt, was generiert werden muss.

---

#### Legende

| Symbol | Status |
|--------|--------|
| ✅ | Vorhanden & integriert |
| 🟡 | Vorhanden, aber Qualität unklar / nicht integriert |
| ❌ | Fehlt komplett — muss generiert werden |
| ⚠️ | Placeholder oder temporär |

---

#### 1. Spielbare Charaktere

| Charakter | Concept Art | Walk-Sheet | Idle | Attack | Hurt | Dead | Portrait (UI) |
|-----------|-------------|------------|------|--------|------|------|---------------|
| Klaus | 🟡 Klaus_v2.png | ✅ Klaus_v2_animation_Spritesheet.png | ❌ | ❌ | ❌ | ❌ | ❌ |
| Roxy | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Unit-404 | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |
| Dr. Fleisch | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ | ❌ |

**Priorität:** Roxy (task-010 aktiv), dann Unit-404, Dr. Fleisch  
**Spezifikation:** 3840×3840 Spritesheet, 6×6 Grid (36 Frames), 32×32 px per Frame

##### Klaus — Noch fehlende Animations
- [ ] Idle-Loop (standing, leicht schwebend)
- [ ] Hurt-Frame (1–2 Frames)
- [ ] Death-Animation (4–6 Frames, Kollaps)
- [ ] Portrait für Character Select (64×64 oder 128×128)

---

#### 2. Gegner

| Gegner | Concept | Spritesheet (6×6) | Scene |
|--------|---------|-------------------|-------|
| Cubicle Drone | ✅ corpo-drone.png | ✅ corpo-drone_Spritesheet6x6.png | ✅ cubicle_drone.tscn |
| Spam Bot | ✅ Spambot.png | ✅ Spambot_Spritesheet.png | ✅ spam_bot.tscn |
| Firewall | ✅ Firewall.png | ✅ Firewall_Spritesheet.png | ✅ firewall.tscn |
| Patch Tuesday | ❌ | ❌ | ✅ patch_tuesday.tscn |
| Clipboard Karen | ✅ Cliboard_Karen.png | ✅ Cliboard_Karen_Spritesheet.png | ✅ clipboard_karen.tscn |
| Corpo Agent | ✅ Corpo_Agent.png | ✅ Corpo_Agent_Spritesheet.png | ✅ corpo_agent.tscn |
| Healbot Mk.II | ✅ healbot_MkII.png | ✅ healbot_MkII_Spritesheet6x6.png | ✅ healbot_mkii.tscn |

**Fehlend → Generieren:**
- [ ] **Patch Tuesday** — Selbst-Explodierender Update-Bot, Fortschrittsbalken auf Körper, Gelb-Blau

---

#### 3. Mini-Bosse

| Mini-Boss | Concept | Spritesheet | Scene |
|-----------|---------|-------------|-------|
| Abteilungsleiter | ❌ | ❌ | ❌ |
| Printer Jam | ❌ | ❌ | ❌ |

**Fehlend → Generieren:**
- [ ] **Abteilungsleiter** — Großer Anzug-Träger (1.5× Größe), übergroßes Clipboard, Krawatte, Manager-Aura. Walk + Charge-Animation. 3840×3840, 6×6.
- [ ] **Printer Jam** — Stationärer Büro-Drucker auf Rädern. Keine Beine. Hat trotzdem Würde. Walk = keins (stationär). Angriffs-Animation: Papier-Ausstoß.

---

#### 4. Biom-Bosse

| Boss | Walk-Sheet | Damage-Sheet | Phase 3/4 | Scene |
|------|-----------|--------------|-----------|-------|
| CEO-Mech (Boss 1) | ✅ boss1_spritesheet.png | ✅ boss1_Spritesheet_2nd_stage.png | (in Damage-Sheet) | ✅ ceo_mech.tscn |
| HR-Tribunal (Boss 2) | ❌ (3× Mitglieder) | ❌ | — | ❌ |
| Server Room (Boss 3) | ❌ (4× Kerne) | ❌ | — | ❌ |
| Fleischwolf-KI (Boss 4) | ❌ | ❌ | ❌ (Phase 2+3) | ❌ |

**Fehlend → Generieren:**
- [ ] **HR-Tribunal — Der Heiler** — Anzug, Stethoskop, grüner Heil-Aura
- [ ] **HR-Tribunal — Der Tank** — Massig, Schild-Aktenkoffer, blau-silberne Rüstung
- [ ] **HR-Tribunal — Der DPS** — Schlank, schnell, hält Laser-Pointer als Waffe
- [ ] **Server Room — 4 Server-Kerne** — Wandmontierte leuchtende Blöcke, unterschiedliche Zustände (aktiv/beschädigt/offline)
- [ ] **Fleischwolf-KI — Phase 1** — Riesige industrielle Maschine, Förderbänder als Arme
- [ ] **Fleischwolf-KI — Phase 2** — Mobilere Variante, Räder, halb-transformiert
- [ ] **Fleischwolf-KI — Phase 3** — Beschädigt, Teile fehlen, rasend

---

#### 5. Waffen

| Waffe | Held-Sprite | Projektil-Sprite | Icon (UI) |
|-------|-------------|------------------|-----------|
| Toaster Arm | ⚠️ (im Player-Sprite integriert?) | ✅ Toast.png + Spritesheet | ❌ |
| Büro-Tacker | ❌ | ❌ (Heftklammer) | ❌ |
| Kettensägen-Regenschirm | ❌ | — (Melee) | ❌ |
| Die Mikrowelle | ❌ | — (Platzierbar) | ❌ |
| Aktenkoffer des Schmerzes | ❌ | ❌ (Papier-Shuriken) | ❌ |
| Staubsauger 3000 | ❌ | — (Sog-Effekt) | ❌ |
| Kabel-Peitsche | ❌ | — (Melee Line) | ❌ |

**Fehlend → Generieren:**
- [ ] Alle Waffen-Held-Sprites (in Klaus-Hand-Slot, 32×32)
- [ ] Büro-Tacker — Heftklammer-Projektil (silbern, klein, rotiert)
- [ ] Aktenkoffer — Papier-Shuriken (weißes Origami-Sternchen)
- [ ] Mikrowellen-Sprite (Placed Object, 32×32, leuchtet blau wenn aktiv)
- [ ] Icons für alle 7 Waffen (UI, 32×32)

---

#### 6. VFX / Partikel

| VFX | Sprite/Sheet | Scene |
|-----|-------------|-------|
| Death Explosion | ✅ Explosion_Main_Spritesheet.png | ✅ death_explosion.tscn |
| Impact VFX | ❌ (Scene existiert, kein Sprite) | ⚠️ impact_vfx.tscn |
| Hit Flash (Player) | ❌ | — |
| Toxic-Partikel | ❌ | — |
| Burning-Partikel | ❌ | — |
| Frozen-Overlay | ❌ | — |
| Overclocked-Arc | ❌ | — |
| Corrupted-Glitch | ❌ | — |
| Boss-Projektil | ❌ | ✅ boss_projectile.tscn |
| Feind-Projektil | ❌ | ✅ enemy_projectile.tscn |
| XP-Gem | ❌ | ✅ xp_gem.tscn |
| Heal-Partikel (Karen/Healbot) | ❌ | — |

**Fehlend → Generieren (alle als GPUParticles2D oder AnimatedSprite2D):**
- [ ] Impact VFX Spritesheet (4–6 Frames, klein, weiß-gelb)
- [ ] Status-Effekt Overlays für alle 5 Status-Typen
- [ ] Boss/Enemy Projektile (visuelle Sprites)
- [ ] XP-Gem Sprite (kleiner grüner Diamant)
- [ ] Heal-Strahl-Partikel (grün, aufsteigend)

---

#### 7. UI Assets

| UI Element | Status |
|------------|--------|
| Title Background | ✅ title_bg.png |
| Main Menu Buttons | ⚠️ (Code-generiert) |
| HUD — HP-Bar | ⚠️ (Code-generiert) |
| HUD — Waffen-Icon | ❌ |
| Character Select — Portraits (4×) | ❌ (nur Klaus-Konzept vorhanden) |
| Character Select — Background | ❌ |
| Upgrade Cards — Hintergrund | ⚠️ (Code-generiert) |
| Upgrade Icons (30+) | ❌ |
| Death Screen — Background | ❌ |
| Victory Screen — Background | ❌ |
| MeatCorp™ Logo | ❌ |
| Minimap Icons | ❌ |

**Fehlend → Generieren:**
- [ ] 4× Charakter-Portraits (Klaus, Roxy, Unit-404, Dr. Fleisch) — 128×128, Pixel Art
- [ ] 7× Waffen-Icons — 32×32, Pixel Art
- [ ] 30+ Upgrade-Icons (nach Tag gruppiert: FLESH/CHROME/NERVE/VOLT/GLITCH) — 32×32
- [ ] MeatCorp™ Logo — für Splash Screen + Titel
- [ ] Raum-Typ-Icons für Minimap (Schwert, Stern, Coin, Fragezeichen, Herz, Totenkopf) — 16×16

---

#### 8. Tiles & Umgebung

| Asset | Status | Biom |
|-------|--------|------|
| Büro-Boden (Mint/Clean) | ✅ Ground_mint1_tile.png | Biom 1 |
| Büro-Boden (Floor9/10) | ✅ Floor9.png, Floor10.png | Biom 1 |
| Büro-Boden (Rotten) | ✅ Ground_mint1_rotten_tile.png | Biom 1 |
| Server-Katakomben Boden | ❌ | Biom 2 |
| Server-Katakomben Wand | ❌ | Biom 2 |
| Penthouse-Boden | ❌ | Biom 3 |
| Penthouse-Wand | ❌ | Biom 3 |
| Recycling-Boden (Rost) | ✅ Ground_rusted_main_tile.png | Biom 4 |
| Recycling-Boden (Rusty) | ✅ Ground_rusty1.png | Biom 4 |
| Recycling-Wand | ❌ | Biom 4 |
| Büro-Wand (Clean) | ❌ | Biom 1 |
| Büro-Wand (Dirty) | ❌ | Biom 1 |

**Fehlend → Generieren:**
- [ ] Vollständige Tileset Biom 2 (Server, dunkel, Kabel, Metallgitter) — 32×32 Tiles
- [ ] Vollständige Tileset Biom 3 (Penthouse, Gold-Akzente, Marmor-Optik) — 32×32 Tiles
- [ ] Wand-Tiles für alle Biome (Biom 1, 2, 4 Wände fehlen)

---

#### 9. Dekorations-Objekte

| Objekt | Clean | Rusted | Rotted |
|--------|-------|--------|--------|
| Büro-Stuhl | ✅ | ✅ | ✅ |
| Schreibtisch | ✅ | ✅ | ✅ |
| Computer-Schreibtisch | ✅ | ✅ | ✅ |
| Topfpflanze | ✅ | ✅ | ✅ |
| Mülleimer | ✅ | ✅ | ✅ |
| Wasserspender | ✅ | ✅ | ✅ |
| Clutter/Kram | ✅ | ✅ | ✅ |
| Kopierer/Drucker | ❌ | ❌ | ❌ |
| Getränkeautomat | ❌ | ❌ | ❌ |
| Whiteboard | ❌ | ❌ | ❌ |
| Aktenschrank | ❌ | ❌ | ❌ |
| Kaffeeautomat | ❌ | ❌ | ❌ |
| Server-Rack | ❌ | — | — |
| Förderband-Segment | ❌ | — | — |

**Fehlend → Generieren (alle 32×32, interaktiv wenn markiert):**
- [ ] Kopierer/Drucker (Interaktiv — Event-Trigger)
- [ ] Getränkeautomat (Interaktiv — Heal/Debuff)
- [ ] Kaffeeautomat (Interaktiv — Speed-Boost)
- [ ] Aktenschrank (Dekoration, zerstörbar)
- [ ] Server-Rack (Biom 2 Dekoration, 32×64 vertikal)
- [ ] Förderband-Segment (Biom 4 Hazard, animiert)

---

#### 10. Audio (Referenz — nicht PRISM-Aufgabe)

| Kategorie | Status |
|-----------|--------|
| Biom 1 Musik | ❌ |
| Biom 2 Musik | ❌ |
| Boss Tracks | ❌ |
| Allgemeine SFX (Hit, Dash, Schuss) | ❌ |
| UI SFX | ❌ |

---

#### Zusammenfassung: Generierungs-Backlog

##### Dringend (für Spielbarkeit)
1. **Patch Tuesday Sprite** — Szene existiert, Sprite fehlt
2. **Roxy Spritesheet** — task-010 aktiv
3. **Impact VFX Sprite** — Szene existiert, Sprite fehlt
4. **XP-Gem Sprite** — Szene existiert, Sprite fehlt
5. **Boss/Enemy Projektil Sprites**

##### Mittelfristig (für Vollständigkeit)
6. Waffen-Sprites & Icons (7 Waffen)
7. Charakter-Portraits für Character Select (4×)
8. Upgrade-Icons (30+)
9. Abteilungsleiter + Printer Jam Sprites
10. Klaus restliche Animationen (Idle, Hurt, Death)

##### Langfristig (für Release-Qualität)
11. Unit-404 + Dr. Fleisch komplette Sprite-Sets
12. HR-Tribunal (3 Mitglieder)
13. Fleischwolf-KI (3 Phasen)
14. Server Room Kerne
15. Vollständige Tilesets Biom 2 + 3
16. Wand-Tiles alle Biome
17. Interaktive Objekte (Kopierer, Automat etc.)
18. MeatCorp™ Logo + UI-Polish

---

> *"Alle fehlenden Assets wurden ordnungsgemäß mit Ticket-Nummer versehen. Bearbeitungszeit: geschätzt. MeatCorp™ dankt für Ihre Geduld."*

**Letzte Aktualisierung:** 2026-03-09 | PRISM

### palette

<details><summary>Sources</summary>

- `.Jules/palette.md`

</details>

> ⚠️ **Conflict detected**
> - Source (`.Jules/palette.md`): "**Learning:** Godot's PanelContainer elements do not default to a pointing hand cursor when interactive, which can leave users unsure if ele"
> - Source (`.jules/palette.md`): "**Learning:** Godot's UI system requires explicit `grab_focus()` calls on initial elements (like tabs or start buttons) when menus open to s"
> - Resolution: _unresolved — preserved both for review_

#### 2026-03-10 - Add Pointing Hand Cursor to Clickable UI Cards
**Learning:** Godot's PanelContainer elements do not default to a pointing hand cursor when interactive, which can leave users unsure if elements (like character or upgrade cards) are clickable.
**Action:** Always set `mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND` on interactive PanelContainers, and ensure it's conditionally applied (e.g., only if an item is unlocked).

### palette [2]

<details><summary>Sources</summary>

- `.jules/palette.md`

</details>

> ⚠️ **Conflict detected**
> - Source (`.Jules/palette.md`): "**Learning:** Godot's PanelContainer elements do not default to a pointing hand cursor when interactive, which can leave users unsure if ele"
> - Source (`.jules/palette.md`): "**Learning:** Godot's UI system requires explicit `grab_focus()` calls on initial elements (like tabs or start buttons) when menus open to s"
> - Resolution: _unresolved — preserved both for review_

#### 2026-04-11 - Dynamic Godot UI Needs Explicit Focus and Cursor Setup
**Learning:** Godot's UI system requires explicit `grab_focus()` calls on initial elements (like tabs or start buttons) when menus open to support keyboard/controller navigation out-of-the-box. Furthermore, interactive elements (like `Button`, `OptionButton`, `CheckButton`) instantiated via GDScript (e.g., `Button.new()`) do not inherit the default pointing hand cursor; they must explicitly have `mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND` set to provide basic mouse hover affordances.
**Action:** When programmatically building UI in Godot, always explicitly set `mouse_default_cursor_shape` on interactive nodes and call `grab_focus()` on the primary element in `_ready()` or `open()`.

### MEAT MACHINE CYCLE — Entity Bible Appendix 01

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/entity_bible_appendix01.md`

</details>

> **Version:** 1.0  
> **Stand:** 2026-03-11  
> **Maintainer:** PRISM  
> **Scope:** Zusätzliche Gegner-Entwürfe (Bürokratie-Satire) inkl. Sprite Prompts für ludo.ai

---

#### 2.x Neue Normale Gegner (Appendix)

##### 🧾 Der Formularwächter — Area Denial / Zonen‑Kontrolle

> *„Paragraf 12a: Der Aufenthalt ohne korrekt ausgefülltes Formular ist untersagt. Du hast keins. Er hat alle.“*

**Biom:** Ab Biom 2  
**Behavior Type:** AREA_DENIAL_SUPPORT  

| Stat | Basiswert |
|------|-----------|
| HP | 65 |
| Kontakt-Damage | 6 |
| Speed | 70 px/s |
| Attack-Cooldown | 3.0s |
| Zone-Dauer | 4.0s |
| XP | 10 |
| Loot-Gewicht | 0.9 |

###### Mechanik
Legt alle 3 Sekunden eine „Formularzone“ auf den Boden (Kreis), in der der Spieler verlangsamt wird und Gegner +15% Damage erhalten.  
Maximal 3 aktive Zonen gleichzeitig; legt er eine neue, verschwindet die älteste.

###### Lore
Formularwächter sind ehemalige Compliance‑Officer, die irgendwann beschlossen haben, dass der Boden selbst genehmigt werden muss.  
Wer in ihren Zonen steht, gilt offiziell als „in Bearbeitung“ und bewegt sich entsprechend langsam.

###### Visual Design
- Silhouette: Schlank, aufrecht, großer Formular‑Ordner wie ein Schild vor der Brust.
- Farbpalette: Blassgelb (Papier), Grau (Anzug), rote Stempel‑Spots auf der Kleidung.
- Details: Riesiger Stempel am Gürtel, der nie direkt als Waffe benutzt wird, nur für die Zonen.
- Animation: Beim Zonen‑Cast hebt er den Ordner, schlägt einen Stempel hinein und „sprayt“ den Kreis auf den Boden.

###### VFX
- Zone: Hellgelber Kreis mit leicht animierten Formular‑Icons, die nach außen treiben.
- Spieler in Zone: Leichter grauer Slow‑Motion‑Trail, kleines „⏳“ Icon über dem Kopf.
- Gegner in Zone: Kleines rotes „+DMG“ Icon, dezentes rotes Outline.

###### Sprite Prompt (ludo.ai)
„2D pixel art top‑down enemy for a cyberpunk bureaucracy satire game. Medium humanoid clerk, slim silhouette, standing upright, holding a huge paper folder like a shield in front of the body. Colors: pale paper yellow, dull grey suit, a few bright red stamp marks on clothes. Small visible stamp at the belt. Slightly hunched office posture, tired face, no weapon in hand, just the folder. Make the sprite clearly readable from above, with the large rectangular folder dominating the shape. Style similar to Vampire Survivors / Brotato scale, simple clean pixels, no background, transparent.“

---

##### 📎 Die Assistenz der Geschäftsführung — Priority Support / Target Redirect

> *„Sie erledigt nichts selbst. Sie sorgt nur dafür, dass du alles abbekommst.“*

**Biom:** Ab Biom 2  
**Behavior Type:** SUPPORT_FOCUS  

| Stat | Basiswert |
|------|-----------|
| HP | 40 |
| Direkt-Damage | 0 |
| Speed | 120 px/s |
| Focus-Ping CD | 5.0s |
| Focus-Dauer | 3.0s |
| XP | 9 |
| Loot-Gewicht | 1.1 |

###### Mechanik
Greift nicht direkt an. Stattdessen markiert sie den Spieler regelmäßig mit einem „Priority‑Ping“:  
- Alle Gegner im Radius fokussieren bevorzugt den markierten Spieler und bekommen +20% Move‑Speed in

---

#### Appendix: 32-Bit-Arcade-Sprite-Prompts & Director's Notes — Biom 01 (Büro-Komplex)

> **Quelle:** Director-Dokument „Entity Stats: Biom 01" + „32-Bit Arcade Prompts" (integriert 2026-06-01).
> **Generator-Stil:** Late-90s-Arcade, semi-realistisches Pixel-Rendering mit Dithering, Drei-Viertel-Frontansicht (45°), Magenta-Chroma-Key `#ff00ff`, **kein Schatten**, harte Pixelkanten, kein Anti-Aliasing.
> **Pipeline-Konvention:** Magenta-Key im Sheet behalten — nicht zu Alpha keyen.

##### Stat-Referenz (Director-Dokument)

| Typ | Name | HP | Speed | Damage | Verhalten / Mechanik |
|-----|------|----|-------|--------|----------------------|
| Trash | Cubicle Drone | 30 | 120 | 8 | Standard-Fodder; schlurft unmotiviert |
| Trash | Corpo-Drone | 20 | 165 | 6 | Schneller Schwarm-Verfolger |
| Trash | Spam Bot | 30 | 90 | 8 | Ranged; schießt Umschläge im 3er-Burst |
| Trash | Corpo Agent | 40 | 130 | 9.6 | Ranged Burst; Agenten im Anzug |
| Trash | Firewall | 72 | 50 | 15 | Tank; blockt Frontalschaden zu 100% |
| Trash | Floating Excel | 100 | 55 | 8 | Sehr langsamer, schwebender Tank |
| Support | Clipboard Karen | 44 | 100 | 6.4 | Heilt Verbündete auf Distanz |
| Suicide | Patch Tuesday | 20 | 140 | 32 (AoE) | Sprintet, explodiert für massiven Schaden |
| Elite | HR Manager | 600 | 90 | 8 | Tribunal-Mitglied; zäher Verfolger |
| Elite | Compliance Officer | 600 | 80 | 14 | Tribunal-Mitglied; gibt Verbündeten 50% DR |
| Elite | Performance Reviewer | 600 | 100 | 10 | Tribunal-Mitglied; Ranged 3er-Burst DPS |
| Mini-Boss | Printer Jam | 800 | 0 | 9.6 | Stationär; 3 Phasen mit radialen Schüssen und Sog |
| Boss | Der Abteilungsleiter | 650 | 110-480 | 12 | Charge-Attacken, spawnt Drones/Agents |
| Endboss | CEO-Mech | 800 | 160 | 18 | 3 Phasen: Laser, Ground-Slam, Bombardement |

> **Design-Entscheidungen — Stat-Overrides (kanonisch = Code, Stand 2026-06-01):** Folgende Werte weichen bewusst vom Director-Dokument ab und gelten in der implementierten Form: **Patch Tuesday** HP **25** (Doc 20); **Printer Jam** HP **2800** + `printer_jam_small` 400 (Doc 800); **Abteilungsleiter** HP **240** / Speed **200** (Doc 650 / 110-480). **Floating Excel** ist noch nicht implementiert (Backlog). **Hopper-Zecke** gehört zu **Biom 05 (fleshtek_lab)** und wurde im Director-Dokument irrtümlich unter Biom 01 geführt — siehe Biom-05-Doku.

##### Sprite-Prompts — Trash & Support

**Cubicle Drone**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a mindless, exhausted corporate office worker zombie. Facing the camera at a 45-degree angle (three-quarter front view). He has a slouched, defeated posture. He wears a wrinkled, coffee-stained grey suit and holds a crushed paper coffee cup, his face blank and devoid of soul. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Corpo-Drone**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a small, agile, hovering cybernetic office surveillance drone. Facing the camera at a 45-degree angle (three-quarter front view). It has a swift, buzzing posture. It features a sleek grey metallic casing with glowing red optical sensors and small anti-gravity thrusters. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Spam Bot**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a blocky, hovering robotic mailbox machine gone rogue. Facing the camera at a 45-degree angle (three-quarter front view). It has an erratic, chaotic posture. It is spewing glowing neon-red holographic email envelopes from its paper-feed slot. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Corpo Agent**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a sleek, faceless corporate assassin. Facing the camera at a 45-degree angle (three-quarter front view). He has a highly dynamic, confident combat posture. He wears a pristine, sharp black suit with a glowing neon-cyan tie and wields a high-tech suppressed cyber-pistol. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Firewall**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a heavy, slow-moving cybernetic corporate riot guard. Facing the camera at a 45-degree angle (three-quarter front view). He has a heavily fortified, defensive posture. He holds a massive, glowing neon-red digital energy shield shaped like a brick wall, hiding his heavy armor. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Floating Excel**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a bulky, hovering monolith constructed from shattered, melted computer monitors. Facing the camera at a 45-degree angle (three-quarter front view). It has a slow, imposing posture. The cracked screens display corrupted, glowing green spreadsheet grids and error codes. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Clipboard Karen**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, an aggressively postured, humanoid corporate middle-manager. Facing the camera at a 45-degree angle (three-quarter front view). She has a demanding, entitled posture. She wears a sharp business blazer and holds an oversized, glowing golden digital clipboard used to heal her allies. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Patch Tuesday**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a frantic, glitching robotic runner on the verge of exploding. Facing the camera at a 45-degree angle (three-quarter front view). It has a desperate, sprinting posture. Its head is a blue-screen-of-death monitor, and its body sparks violently with blue and yellow electrical arcs. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Sprite-Prompts — HR-Tribunal (Elite)

**HR Manager**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a sinister, looming humanoid bureaucrat. Facing the camera at a 45-degree angle (three-quarter front view). He has a cold, calculating posture. He wears a flawless dark corporate suit and holds glowing red termination papers, surrounded by a subtle, menacing aura. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Compliance Officer**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a strict, robotic corporate enforcer. Facing the camera at a 45-degree angle (three-quarter front view). He has an authoritarian, rigid posture. His body is heavily armored, and he wields a massive, glowing neon-blue stamp of approval as a blunt weapon. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Performance Reviewer**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, an intimidating cyborg auditor with multiple glowing optical lenses. Facing the camera at a 45-degree angle (three-quarter front view). He has a precise, analytical combat posture. He holds a high-tech laser-pointer sniper rifle, calculating deadly metrics. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Sprite-Prompts — Bosse

**Printer Jam (Mini-Boss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a massive, mutated stationary office printer mounted on industrial tank treads. Facing the camera at a 45-degree angle (three-quarter front view). It has an immovable, heavily armored posture. It is violently spewing toxic black toner fluid and jammed, crumpled paper from its shattered trays. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Der Abteilungsleiter (Boss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a towering, hulking corporate manager whose tailored suit is bursting from bulging cybernetic muscles. Facing the camera at a 45-degree angle (three-quarter front view). He has an aggressive, charging posture. He wields an oversized, weaponized presentation laser pointer like a deadly spear. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**CEO-Mech (Endboss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a massive, imposing corporate combat mech suit piloted by a ruthless CEO. Facing the camera at a 45-degree angle (three-quarter front view). It has an arrogant, heavy posture. It features a heavy, gold-plated upper torso, industrial pneumatic legs, and a ridiculously oversized, torn red corporate necktie. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Director's Notes — „The Juice" (Implementierung)

Audiovisuelles Feedback zur Verstärkung von Satire & Addiction-Loop:

- **Patch-Tuesday-Panik (Impact Frames):** Beim Explodieren nicht nur „Bumm" — `Engine.time_scale` für **0.05s** einfrieren, kräftiger Screen-Shake, übersteuerter Bluescreen-Sound über den `SfxConnector`. Spieler sollen beim Ticken panisch wegdashen.
- **Spam-Bot Micro-Win:** Beim Tod spawnen hunderte kleine, pixelige Spam-Mails, die physikalisch auf den Boden prasseln; hochgepitchtes Papier-Zerreiß-Geräusch als Micro-Win.
- **CEO-Mech Audio-Ducking:** Beim Ground-Slam (Phase 2) Hintergrundmusik per Sidechain-Kompression kurz um **-15 dB** ducken; Gamepad-Rumble beim Aufprall aktivieren.

---

#### Appendix: 32-Bit-Arcade-Sprite-Prompts & Director's Notes — Biom 06 (Die Recycling-Anlage)

> **Quelle:** Director-Dokument „Entity Stats: Biom 06" + „32-Bit Arcade Prompts" (integriert 2026-06-01).
> **Generator-Stil:** Late-90s-Arcade, semi-realistisches Pixel-Rendering mit Dithering, Drei-Viertel-Frontansicht (45°), Magenta-Chroma-Key `#ff00ff`, **kein Schatten**, harte Pixelkanten, kein Anti-Aliasing.
> **Pipeline-Konvention:** Magenta-Key im Sheet behalten — nicht zu Alpha keyen.

##### Stat-Referenz (Director-Dokument)

| Typ | Name | HP | Speed | Damage | Verhalten / Mechanik & „Juice" |
|-----|------|----|-------|--------|------------------------------|
| Trash | Ausgestossener | 18.7 | 155 | 8 | Melee Rusher. Ex-Mitarbeiter im Müllsack-Anzug. |
| Trash | Flickmacher | 33.3 | 85 | 6 | Support/Healer. Heilt Schrott-Gegner mit rostigen Tacker-Klammern. |
| Trash | Schrottsammler | 25.3 | 110 | 10 | Ranged Burst. Wirft Müll. Bei 50% HP Panik (Speed x1.8). |
| Trash | Akten-Zombie | 26.7 | 110 | 8 | Melee Rusher. Begraben unter Post-Its; droppt Papier-Partikel. |
| Trash | Toner-Anomalie | 48.9 | 35 | 4 | Area Denial. Toner-Blob; toxisch-orange Pfützen (acid_pool.gd). |
| Trash | Festplatten-Spucker | 35.6 | 60 | 7 | Ranged Burst. Spuckt SSD-Platinen in 3er-Salven. |
| Trash | Ergonomie-Reiter | 44.5 | 90 | 12 | Fast Chase. Ex-Manager auf Bürostuhl; dasht, prallt an Wänden ab. |
| Trash | Rotes Mahnschreiben | 5.3 | 140 | 3 | Swarm. Fliegende rote Umschläge, verfolgen wie Fledermäuse. |
| Trash | Schrott-Räuber | 31.2 | 130 | 0 | Looter. Greift nicht an! Stiehlt Scrap; bei Kill Scrap-Piñata. |
| Trash | Magnet-Kran *(Neu)* | 35.6 | 60 | 12 | Pull/Hook. Fährt Arm aus, zieht Spieler in den Nahkampf. |
| Trash | Kündigungs-Konfetti *(Neu)* | 11.1 | 110 | 8 | AoE Hazard. Aktenvernichter-Sack; explodiert in sichtraubendes Konfetti. |
| Trash | Rost-Ritter *(Neu)* | 53.4 | 50 | 15 | Tank. Server-Tür als Rüstung; blockt Frontalschaden zu 80%. |
| Elite | Altlast-Manager *(Neu 2026-06-12)* | 222.4 | 75 | 15 | Support/Tank. Scrap-Armor Aura: +20 Armor für alle Trash-Mobs im Raum; bei eigenem Armor-Bruch Panik-Flucht + toxische Toner-Minen. |
| Elite | Daten-Märtyrer *(Neu 2026-06-12)* | 650 | 60 | 30 | Heavy/AoE. Trägt brennendes Server-Rack wie ein Kreuz; rammt es in den Boden → riesige toxisch-orange Schockwellen. |
| Elite | Die Schrottpresse *(Neu 2026-06-12)* | 244.7 | 95 | 25 | Chaser. Pull & Crush: Vakuum-Sog zieht den Spieler heran, dann vernichtender Schlag mit Knockback. |
| Boss | Schrottgolem (Mini) | 800 | 55 | 25 | Boss 1. Scrap-Magnetismus zieht Loot an (heilt); spawnt bei Tod 3 Schrottsammler. |
| Boss | Aktenvernichter | 1500 | 85-160 | 20 | Boss 2. Shred-Bursts. Phase 2 (50%): Konfetti-Sturm (18x6) + Flickmacher-Adds. |
| Endboss | Fleischwolf-KI | 5000 | 130 | 18 | Shared Endboss. Kopiert Upgrades. Bei 5% HP: „Kündigen" oder „Übernehmen". |

> **Implementierungs-Status & Divergenz (Stand 2026-06-01):** Die 9 Trash + 3 Bosse **existieren** (Scene+Data); die `description`/„Juice"-Texte oben sind in `data/enemies.csv`/`bosses.csv` übernommen. **Trash- und Elite-HP/Speed/Damage in den Tabellen oben sind auf den CSV-Ist-Stand synchronisiert (2026-06-14, geglättete Schwierigkeitskurve).** Boss-Werte bleiben Design-Referenz (Boss-HP ist teils script-getrieben, separat getunt). Die 6 mit *(Neu)* sind als Scaffold-Zeilen in `enemies.csv` angelegt (Behavior-Enum approximiert: Pull→PATROL_CHASE, Konfetti→SUICIDE, Tanks→TANK_SHIELD, Verräter→SUPPORT) — `.tres` generiert, aber **Scene + Sprite + Spezial-Mechanik-Script fehlen noch**.

> **Design-Entscheidung (2026-06-12):** Das Elite-Roster von Biom 06 wurde komplett ersetzt. Die drei ursprünglichen Elite-Scaffolds (Insolvenz-Verwalter, Schrottpresse 3000, Gewerkschafts-Verräter) sind nach `meat-machine-cycle/_archive/biome06_old_elites/` archiviert (CSV-Zeilen + `.tres`, nie in einer Arena verdrahtet). Kanonisch ist jetzt **„Die Elite der Papierlosen"**: Altlast-Manager, Daten-Märtyrer, Die Schrottpresse. Stats sind in `data/enemies.csv` implementiert (`is_elite=true`), Walk-Loops liegen als 3x3-Spritesheets vor (Keying offen); Spezial-Mechaniken + Arena-Anbindung folgen.

##### Sprite-Prompts — Trash (12)

**Ausgestossener**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a desperate, ruined corporate outcast living in the scrapyard. Facing the camera at a 45-degree angle (three-quarter front view). He has a hunched, creeping posture. He wears a torn, dirty garbage bag as a makeshift coat over a ruined corporate suit. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Flickmacher**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a scavenging wasteland medic made of scrap. Facing the camera at a 45-degree angle (three-quarter front view). He has a cautious, defensive posture. He holds a massive, rusted industrial stapler used for healing and stitching up junk enemies. He wears a dirty high-vis vest over rusted metal plating. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Schrottsammler**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a frantic, paranoid scrapyard scavenger. Facing the camera at a 45-degree angle (three-quarter front view). He has a nervous, erratic posture. He carries a bulging, leaking plastic sack full of sharp, rusted metal debris and broken keyboards to throw at enemies. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Akten-Zombie**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a mindless, shuffling zombie completely buried under layers of sticky, yellowing post-it notes and denied vacation forms. Facing the camera at a 45-degree angle (three-quarter front view). He has a lumbering, aggressive posture. Paper is fluttering and tearing off his body. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Toner-Anomalie**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a disgusting, creeping slime monster made entirely of dripping, toxic neon-orange printer toner sludge. Facing the camera at a 45-degree angle (three-quarter front view). It has a formless, melting posture, dragging itself forward and leaving a toxic puddle. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Festplatten-Spucker**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a crude, blocky makeshift robot built out of crushed computer server racks. Facing the camera at a 45-degree angle (three-quarter front view). It has a rigid, artillery-like posture. Its chest cavity is open, glowing with cyan electricity, ready to spit out sharp, shattered SSD circuit boards. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Ergonomie-Reiter**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a crazy, mutated ex-manager whose lower half is fused with a broken, wheeled ergonomic office chair. Facing the camera at a 45-degree angle (three-quarter front view). He has a fast, dashing posture, leaning intensely forward as he rolls at high speed. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Rotes Mahnschreiben**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a small, flying, glowing neon-red corporate warning envelope with sharp metallic bat-wings. Facing the camera at a 45-degree angle (three-quarter front view). It has a swooping, aggressive airborne posture, looking like a mechanical vampire bat made of paper. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Schrott-Räuber**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a small, sneaky, goblin-like corporate scavenger. Facing the camera at a 45-degree angle (three-quarter front view). He has a fleeing, greedy posture, looking back nervously over his shoulder. He wears a dirty trench coat and carries a ridiculously oversized, glowing sack bursting with stolen golden scrap and cybernetic parts. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Magnet-Kran**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a bulky, stationary cybernetic enemy featuring a heavy industrial electromagnet for an arm. Facing the camera at a 45-degree angle (three-quarter front view). It has a rooted, heavy posture. The electromagnet crackles with violent blue electricity, preparing to pull targets inward. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Kündigungs-Konfetti**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a bulging, highly unstable transparent plastic garbage bag filled with millions of tiny, shredded white termination notices. Facing the camera at a 45-degree angle (three-quarter front view). It has a bloated, floating posture, ready to burst and blind anyone nearby. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Rost-Ritter**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a heavy, lumbering tank-like cyborg covered entirely in thick, rusted iron plating. Facing the camera at a 45-degree angle (three-quarter front view). He has a highly defensive, unmovable posture. He uses a massive, torn-off steel server-rack door as a heavy tower shield. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Sprite-Prompts — Elite (3)

**Altlast-Manager**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a disgraced corporate department head turned scrapyard warlord, wearing improvised bulky armor crafted entirely from compressed garbage, rusted office equipment and bound paper bundles. Facing the camera at a 45-degree angle (three-quarter front view). He has a defensive, authoritative posture. Faint toxic-green toner canisters hang from his belt like mines. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Daten-Märtyrer**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a hulking cyborg martyr carrying a massive, burning server rack strapped to his back like a cross. Facing the camera at a 45-degree angle (three-quarter front view). He has a heavy, suffering, forward-leaning posture. Glowing toxic-orange embers and cables drip from the flaming rack. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Die Schrottpresse**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a massive gorilla-like cyborg constructed from hydraulic industrial press machinery, with enormous piston-driven arms and crushing plate fists. Facing the camera at a 45-degree angle (three-quarter front view). It has a brutal knuckle-walking posture. A glowing vacuum intake in its chest hints at its pull attack. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Sprite-Prompts — Bosse (3)

**Schrottgolem (Mini-Boss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a gigantic, lumbering boss monster constructed entirely from a chaotic mess of discarded office electronics, rusted steel, and tangled glowing wires. Facing the camera at a 45-degree angle (three-quarter front view). It has an aggressive, heavy-slamming posture. One of its arms is a massive, crackling industrial electromagnet pulling in debris. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Aktenvernichter (Boss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, a colossal, nightmarish boss machine resembling a building-sized corporate document shredder gone rogue. Facing the camera at a 45-degree angle (three-quarter front view). It has an unstoppable, grinding posture. Its front is a wide, terrifying maw of rotating, razor-sharp steel blades, spitting out thick clouds of white shredded paper confetti. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

**Fleischwolf-KI (Endboss)**
```
detailled pixel art, 32-bit pixel art sprite, late 90s arcade style, semi-realistic pixel rendering with smooth shading and dithering, the ultimate boss: a massive, terrifying supercomputer AI fused with horrific industrial meat-grinding machinery. Facing the camera at a 45-degree angle (three-quarter front view). It has an omnipotent, looming posture. It features glowing crimson server cores, bleeding cables, and enormous pneumatic pistons, representing the brutal, adaptive consumption engine of the corporation. intricate detail, isolated on solid vibrant magenta #ff00ff chroma key background, absolutely NO SHADOW, no cast shadow, no ground shadow, no contact shadow, object is floating on flat solid magenta #ff00ff color, sharp pixel edges, no anti-aliasing.
```

##### Director's Notes — „The Juice" (Implementierung)

- **Dopamin-Jackpot (Schrott-Räuber):** Beim Kill `Engine.time_scale` für **0.05s** einfrieren (Impact Frames), extrem heller gelb-goldener Screen-Flash, Piñata-Burst. `SfxConnector` feuert kaskadierendes lautes „Ka-Ching!", das die Müllkippen-Musik 0.2s per Sidechain wegdrückt. Trainiert den Spieler, alles stehenzulassen, sobald er den Typen sieht.
- **Kinetischer Impact (Die Schrottpresse):** Vakuum-Sog mit sichtbarem Partikel-Strudel Richtung Brust-Intake; beim Crush-Schlag **10px Screen-Shake**, massig `GPUParticles2D` (Rostblöcke + Metallfunken), harter Gamepad-Rumble + massiver Knockback.
- **Armor-Bruch-Drama (Altlast-Manager):** Beim Aura-/Armor-Bruch scheppernder Müll-Regen (Panzerteile fliegen sichtbar weg), dann Panik-Flucht mit hektischem Piep-Alarm; gelegte Toner-Minen pulsieren toxisch-orange.
- **Sakraler Impact (Daten-Märtyrer):** Beim Rack-Slam kurzer Impact-Freeze, dann expandierende toxisch-orange Schockwellen-Ringe mit Glut-Partikeln; das brennende Rack wirft flackerndes Licht auf den Boden.

### MMC Spritesheet Guide

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/MMC_Spritesheet_Guide.md`

</details>

#### Grundprinzip

Spritesheets sind PNG-Bilddateien mit mehreren Animationsframes in einem Grid-Layout.
Godot teilt das Bild automatisch auf, wenn hframes und vframes korrekt gesetzt sind.

---

#### Grid-Layout

Breite = hframes (Spalten) x Frame-Breite
Hoehe  = vframes (Zeilen)  x Frame-Hoehe

Godot liest frames row-by-row von links nach rechts, oben nach unten.
Frame-Index 0 = oben links.

---

#### Klaus V1 (alt)

| Eigenschaft | Wert |
|---|---|
| Datei | Klaus-32x32-pixel-art-...-256px-36.png |
| Textur-Groesse | 930 x 1614 px |
| Grid | 6 x 6 (hframes=6, vframes=6) |
| Frame-Groesse | 155 x 269 px |
| region_rect | Rect2(0,0,930,1536) - letzte Zeile unvollstaendig |
| Scale | 0.2 - Weltgroesse ~31 x 54 px |

---

#### Klaus V2 (aktuell)

| Eigenschaft | Wert |
|---|---|
| Datei | Klaus_v2_animation_Spritesheet.png |
| Textur-Groesse | 2316 x 3732 px |
| Grid | 6 x 6 (hframes=6, vframes=6) |
| Frame-Groesse | 386 x 622 px |
| Proportionen | ca. 1:1.6 (doppelt so hoch wie breit) |
| Scale | 0.08 - Weltgroesse ~31 x 50 px |
| region_rect | nicht noetig |

---

#### Row-Mapping (player_sprite.gd)

Row 0 -> unten (vorne)
Row 3 -> rechts
Row 5 -> oben (hinten)
Links = Row 3 + flip_h = true

---

#### Typische Fehler

##### Bleeding (Farbstreifen zwischen Frames)
- Filter auf Nearest setzen (texture_filter = 1)
- Oder region_rect nutzen

##### Letzte Zeile unvollstaendig
- region_rect = Rect2(0, 0, width, rows * frame_height)

##### Falsche Framezahl
- Pruefen: Texturbreite / hframes = ganze Zahl? Texturhoehe / vframes = ganze Zahl?

---

#### Enemies — Uebersicht alle Spritesheets (Stand 2026-03-08)

Alle Enemy-Sheets: 6×6 Grid, hframes=6, vframes=6.

| Enemy | Datei | Textur | Frame | Scale | Weltgroesse |
|---|---|---|---|---|---|
| CEO-Mech (Boss) | Boss_v2_spritesheet.png | 3840×3840 | 640×640 | root 0.5 | ~320px |
| Cubicle Drone | corpo-drone.png | 768×768 | 128×128 | 0.2 | ~26px |
| Spam Bot | Spambot.png | 714×714 | 119×119 | 0.2 | ~24px |
| Patch Tuesday | healbot_MkII_Spritesheet6x6.png | 3840×3840 | 640×640 | 0.05 | ~32px |
| Clipboard Karen | gen-dd66957f-bde1-4abc-a9d7-b6128c1bb938.png | 768×768 | 128×128 | 0.2 | ~26px |
| Firewall | A-side-profile-8-bit-pixel-art-sprite-of-a-bloated-256px-36.png | 7668×8946 | 1278×1278 | 0.28 | ~358px |

##### Neue Enemies (Sprint 3, 2026-03-08)

| Enemy | Datei | Textur | Frame | Scale | Weltgroesse |
|---|---|---|---|---|---|
| Corpo Agent | Corpo_Agent_Spritesheet.png | 3840×3840 | 640×640 | 0.05 | ~32px |
| Healbot Mk.II | healbot_MkII_Spritesheet6x6.png | 3840×3840 | 640×640 | 0.05 | ~32px |
| Boss V2 | Boss_v2_spritesheet.png | 3840×3840 | 640×640 | 0.08 | ~51px |

Hinweis: Firewall hat als einziger Enemy noch ein 6×7 Sheet (vframes=7 korrekt).

---

#### VFX-Sprites

| Asset | Datei | Textur | Verwendung |
|---|---|---|---|
| Impact-Flash | Explosion_Main.png | 768×768 | Einzel-Frame, scale=0.08 → ~61px, 0.15s fade |
| Death-Explosion | Explosion_Main_Spritesheet.png | 3840×3840 | 6×6, scale=0.12 → ~77px/Frame, 24fps (2×) |

Beide VFX liegen in scenes/vfx/, Scripts in scripts/vfx/.
Death-Explosion wird automatisch fuer alle Enemies gespawnt (enemy_base._on_died()).
Impact-Flash wird bei jedem Projektil-Hit gespawnt (projectile._spawn_impact()).

---

#### Neues Spritesheet einbinden

1. PNG in assets/characters/ oder assets/enemies/ ablegen
2. Godot importiert automatisch
3. In .tscn: texture, hframes, vframes setzen
4. scale = Zielgroesse_px / Frame-Breite_px
5. In _sprite.gd: COLS, ROWS anpassen falls Grid geaendert

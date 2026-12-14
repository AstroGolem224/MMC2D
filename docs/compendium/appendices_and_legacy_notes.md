## Appendices & Legacy Notes

This section preserves material that does not fit cleanly into a stronger topic cluster but still must remain available for lossless consolidation.

### Biome Dashboard — Design Spec

<details><summary>Sources</summary>

- `docs/superpowers/specs/2026-04-19-biome-dashboard-design.md`

</details>

**Status:** Draft · awaiting user review
**Created:** 2026-04-19
**Scope:** Godot 4.x EditorPlugin that provides a Master/Detail dashboard for every arena biome, combining read-only scraped data from `_arena_main.gd` + boss doc-comments with editable sidecar metadata (`.tres`) for tags, assignments, and soundtrack configuration.

---

#### 1. Goals & Non-Goals

##### Goals
- Single place to see every biome's composition: name, arena type, capacity metrics, bosses with phase descriptions, enemy pool, decorations, destructibles, floor/tiles, soundtrack.
- Allow **L1 tagging** (combat_type, size_class, difficulty_tier, role_tags, free-form tags) for enemies, bosses, and objects without touching `.gd` code.
- Allow **L2 pool assignment** — add/remove enemies and objects to a biome's spawn pool via sidecar overrides, without editing `_arena_main.gd`.
- Configure per-biome soundtrack (arena + boss tracks) that feeds the existing `MusicManager`.
- One-click "Open in Editor" from any script/scene reference.

##### Non-Goals (explicit out-of-scope)
- **L3 — creating new enemies/bosses/objects.** Enemy-Forge is a separate project.
- Visual boss-phase simulation or runtime scene thumbnails.
- Bulk-edit (multi-select + shared tag write).
- Biome diff/compare view.
- Drag-drop sorting of enemies (only soundtrack tracks support reorder).

---

#### 2. Architecture

##### Plugin Location
```
meat-machine-cycle/addons/biome_dashboard/
├── plugin.cfg
├── plugin.gd                     # EditorPlugin entry, registers Main-Screen tab
├── ui/
│   ├── biome_dashboard.tscn      # Main-Screen scene (Master/Detail layout)
│   ├── biome_dashboard.gd        # Controller
│   ├── biome_list_panel.gd       # Left: biome list (9 entries)
│   ├── biome_detail_panel.gd     # Right: scrollable detail panel
│   └── sections/
│       ├── header_section.gd
│       ├── bosses_section.gd
│       ├── enemies_section.gd
│       ├── decorations_section.gd
│       ├── destructibles_section.gd
│       ├── floor_section.gd
│       └── soundtrack_section.gd
├── data/
│   ├── biome_repository.gd       # Aggregator: scraper + sidecar → BiomeView
│   ├── arena_main_scraper.gd     # Parses _arena_main.gd via regex
│   ├── boss_doc_parser.gd        # Extracts class-level ## doc comments
│   ├── sidecar_loader.gd         # Load/save .tres resources
│   └── resources/
│       ├── biome_data.gd
│       ├── enemy_metadata.gd
│       ├── boss_metadata.gd
│       └── object_metadata.gd
└── README.md
```

##### Sidecar Resource Location
```
meat-machine-cycle/data/biome_dashboard/
├── biomes/      # One .tres per biome: ceo.tres, cloud.tres, fleshtek.tres, ...
├── enemies/     # One .tres per enemy, keyed on class_name (or script filename fallback)
├── bosses/      # One .tres per boss
└── objects/     # One .tres per decoration (filename hash) or destructible (class_name)
```

**Rationale for per-entity files:** git-friendly (small diffs, rare conflicts), lazy-load possible, works with future per-biome team ownership.

##### Data Flow (Open Dashboard → Render Biome)

1. User opens Main-Screen tab → `BiomeDashboard._ready()`.
2. `BiomeRepository.refresh()`:
   - Globs `res://scripts/rooms/*_arena_main.gd`, runs `ArenaMainScraper` on each.
   - For each discovered boss script, runs `BossDocParser` to extract the `##`-block phase description.
   - `SidecarLoader.load_all()` reads every `.tres` in `res://data/biome_dashboard/`.
3. Merge step produces `Array[BiomeView]`, each carrying:
   - `data: BiomeData` (editable metadata)
   - `arena_type`, `capacity`, `spawn_range`, `bosses[]`, `enemies[]`, `decorations[]`, `destructibles[]`, `floor_info`, `soundtrack` (read-only composed views)
4. `BiomeListPanel` renders the 9 entries. Selection triggers `BiomeDetailPanel.show(view)`.
5. Detail panel instantiates the 7 sections, each binding its relevant slice of the `BiomeView`.

##### Write Path

- Any UI edit calls into `SidecarLoader.save(resource)`. Repository invalidates cached view, re-emits changed signal, affected sections re-render.
- **Writes only ever go into sidecar `.tres` files. Never into `.gd` or `.tscn` scripts.**
- If a sidecar `.tres` doesn't exist yet, the first write auto-creates it (no manual setup).

##### Auto-Scaffold on Refresh

On every `BiomeRepository.refresh()`, the scraper walks:
- `scripts/enemies/*.gd` (extending `EnemyBase`) → ensures `EnemyMetadata` exists for each class.
- `scripts/enemies/*_boss.gd` (or role-tagged bosses, detected by naming or inheritance) → ensures `BossMetadata` exists.
- `assets/sliced_assets/*/objects/*.png` (decorations) and scenes extending `DestructibleDecoration` → ensures `ObjectMetadata` exists.

Missing sidecar files are **auto-created with defaults** (empty tags, default enum values, `home_biomes` set to the source folder's biome). This guarantees the `+ assign` pickers always show the full catalog with consistent metadata, even for enemies/objects the user has never opened.

---

#### 3. Data Model (Sidecar Schema)

##### `BiomeData` — `res://data/biome_dashboard/biomes/<id>.tres`
```gdscript
class_name BiomeData extends Resource

@export var id: StringName                        # "ceo", "cloud", "gym", "kantine", ...
@export var display_name: String                  # "CEO Arena" (UI label)
@export var arena_main_script: String             # "res://scripts/rooms/ceo_arena_main.gd"
@export var tier: String                          # "easy" | "medium" | "hard" | "boss-only"
@export_multiline var description: String
@export var tags: PackedStringArray               # ["corporate", "tutorial-zone", ...]

#### L2 assignment overrides
@export var extra_enemy_ids: PackedStringArray
@export var disabled_enemy_ids: PackedStringArray
@export var extra_decoration_ids: PackedStringArray
@export var disabled_decoration_ids: PackedStringArray
@export var extra_destructible_ids: PackedStringArray
@export var disabled_destructible_ids: PackedStringArray

#### Soundtrack — consumed by MusicManager when the arena loads
@export var arena_tracks: Array[AudioStream] = []
@export var boss_tracks: Array[AudioStream] = []

@export_multiline var notes: String
```

##### `EnemyMetadata` — `res://data/biome_dashboard/enemies/<class_name>.tres`
```gdscript
class_name EnemyMetadata extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String

@export_enum("melee", "ranged", "summoner", "support", "hazard", "mixed") var combat_type: int = 0
@export_enum("small", "medium", "large", "boss-sized") var size_class: int = 1
@export_enum("trash", "elite", "mini-boss") var difficulty_tier: int = 0
@export var tags: PackedStringArray                # free-form
@export_multiline var notes: String
```

> Enemy faction (`HUMAN/ROBOT/MIX`) is NOT duplicated here — it stays in `enemy_base.gd::enemy_category` and is scraped.

##### `BossMetadata` — `res://data/biome_dashboard/bosses/<class_name>.tres`
```gdscript
class_name BossMetadata extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String
@export_enum("normal", "elite", "hauptboss", "final") var boss_tier: int = 2
@export var role_tags: PackedStringArray           # ["melee", "summoner", "zone-control", "phase-shifter"]
@export_multiline var designer_notes: String
```

Phase description is not stored — it is rendered live from the class-level `##` doc comment of the boss script (zero-maintenance).

##### `ObjectMetadata` — `res://data/biome_dashboard/objects/<id>.tres`
```gdscript
class_name ObjectMetadata extends Resource

@export var id: StringName                         # decoration: filename without ext; destructible: class_name
@export_enum("decoration", "destructible") var kind: int = 0
@export var asset_path: String                     # PNG for decorations, TSCN for destructibles
@export_enum("small", "medium", "large") var size_class: int = 1
@export var tags: PackedStringArray                # ["solid", "hazard", "flammable", ...]
@export var home_biomes: PackedStringArray         # default assignments (derived from folder path at first load)
@export_multiline var notes: String
```

##### In-memory `BiomeView` (never persisted)
Composed during `BiomeRepository.refresh()`. Holds merged `BiomeData` + scraped fields (`capacity`, `spawn_range`, `arena_type`, `bosses[]`, `enemies[]`, `decorations[]`, `destructibles[]`, `floor_info`).

##### Dual-Tagging Philosophy
Each entity uses **enums for controlled vocabulary** (the 2-3 dimensions we always need — `combat_type`, `size_class`, `difficulty_tier`) + **free-form `tags: PackedStringArray`** for everything else. Enums guarantee filter-friendly consistency; tags stay flexible without code changes.

---

#### 4. UI Design

##### Overall Layout: Master/Detail (Main-Screen Tab)

```
┌──────────────┬──────────────────────────────────────────────┐
│ Biome List   │ Biome Detail (scrollable)                    │
│ (sidebar)    │  ┌──────────────────────────────────────┐   │
│              │  │ Header section                       │   │
│ ▸ CEO        │  ├──────────────────────────────────────┤   │
│   Cloud      │  │ ⚔ Bosses                             │   │
│   Fleshtek   │  ├──────────────────────────────────────┤   │
│   Fleshtek…  │  │ 👥 Enemies                           │   │
│   Gym        │  ├──────────────────────────────────────┤   │
│   Kantine    │  │ 🪴 Decorations                       │   │
│   Recycling  │  ├──────────────────────────────────────┤   │
│   Server     │  │ 💥 Destructibles                     │   │
│   Wave       │  ├──────────────────────────────────────┤   │
│              │  │ 🎵 Soundtrack                        │   │
│ [refresh]    │  ├──────────────────────────────────────┤   │
│              │  │ 🟦 Floor / Tiles                     │   │
└──────────────┴──────────────────────────────────────────────┘
```

##### Section Details

###### 1. Header
- Large name (editable via small pencil icon)
- Tier badge (`easy` / `medium` / `hard` / `boss-only`) color-coded
- Arena-type subtitle (e.g., `WaveArenaMain · Final Arena`)
- Description (multi-line, editable)
- Metrics row (read-only, scraped): `MAX_ENEMIES`, `SPAWN_RANGE`, `WAVE_DURATION`, `BOSS_SPAWN_TIME` (if present)
- Clickable links to `_arena_main.gd` and main `.tscn` (opens in Godot editor)
- Tag chips (editable), `+ tag` to add

###### 2. Bosses
- One card per boss
- Card header: boss name · `boss_tier` badge · role tags · link to `.gd`
- Phase description: rendered from parsed `##` doc comment as formatted multiline block
- Expandable "Technical Constants" — all `const`-prefixed values extracted via regex, presented as key-value table
- Boss card clickable → opens `BossMetadata` edit modal (tier + role tags + notes)

###### 3. Enemies
- Table: Enemy · Combat · Size · Tier · Tags · Actions
- Combat column color-coded per enum value
- Entries from code shown neutral; entries from `extra_enemy_ids` highlighted green with `×` action (remove from this biome)
- Entries from code with `disabled_enemy_ids` entry shown struck-through with undo action
- `+ assign enemy` opens picker dialog: full enemy list + search + tag-filter
- Row `⋯` opens `EnemyMetadata` edit modal

###### 4. Decorations
- PNG thumbnail grid (responsive 6-column)
- Each tile: thumbnail, filename, size-class badge in corner
- Hover → full filename + tag list tooltip
- Click → `ObjectMetadata` edit modal for that decoration
- `+ assign` → file picker scoped to `res://assets/sliced_assets/`

###### 5. Destructibles
- Table: Name · HP · Drops · Tags
- HP and Drops scraped from the destructible's scene/script (reading `@export` values on the scene root)
- Destructibles are identified by scenes whose root script extends `DestructibleDecoration`
- `+ assign` opens scene picker populated with every discovered destructible scene

###### 6. Soundtrack
- Two sub-panels side-by-side: `Arena Tracks` and `Boss Tracks`
- Each track row: ▶ play · shortened filename · length · ✕ remove · ≡ reorder handle
- ▶ uses an editor-side `AudioStreamPlayer`; stops other previews when started
- `+ add track` → file picker filtered to `res://assets/music/*.{mp3,ogg,wav}` with multi-select
- Reordering drags update `BiomeData.arena_tracks` / `boss_tracks` index order

###### 7. Floor / Tiles
- Floor class name scraped from `_create_floor()` return (e.g., `GymFloor`)
- Link to `<biome>_floor.gd`
- Tile-source path (if the floor uses a `TileSet`) + tile count
- If the floor uses a single atlas texture, the atlas PNG is shown as a thumbnail. If it uses procedural drawing or multiple tile sources, the thumbnail is omitted rather than attempting a composite render.

##### Edit Modals
Uniform pattern for all entity-edit modals (Enemy, Boss, Object):
- Header: entity name + small `script.gd` link
- Form fields matching the resource's exports
- Free-form tag input with autocomplete from existing tags across the project
- [Cancel] [Save] — Save writes via `SidecarLoader`, modal emits `metadata_changed` signal

##### Pickers
Unified picker dialog pattern for `+ assign enemy/decoration/destructible/track`:
- Search input
- Tag / type filter bar
- Scrollable list of candidates
- Multi-select checkbox mode for Soundtrack tracks
- Single-select for Enemies/Objects (user can add more with repeated clicks)

---

#### 5. Integration with Existing Code

##### `WaveArenaMain` (parent of all `*_arena_main.gd`)
Add a helper that every arena calls in `_ready()`:

```gdscript
#### meat-machine-cycle/scripts/rooms/wave_arena_main.gd (NEW helper)
func _apply_biome_data(biome_id: StringName) -> void:
    var path := "res://data/biome_dashboard/biomes/%s.tres" % biome_id
    if not ResourceLoader.exists(path):
        return
    var bd: BiomeData = load(path)
    if bd == null:
        return
    MusicManager.arena_tracks = bd.arena_tracks
    MusicManager.boss_tracks = bd.boss_tracks
    # future: also apply extra_enemy_ids / disabled_enemy_ids to spawn pool
```

Each `<biome>_arena_main.gd` gains one line: `_apply_biome_data(&"gym")` (or equivalent). This is a **one-time refactor** — nine files, each a single added call.

The L2 extra/disabled enemy handling for the actual spawn pool is **not yet wired in** — the sidecar stores the data but the spawn logic in `WaveArenaMain` needs a separate follow-up to read `extra_enemy_ids` / `disabled_enemy_ids`. For MVP, the dashboard surfaces these lists and persists them; **the game-side consumption of these pool overrides is out of MVP scope** and tracked as v1.1.

The L2 effect is visible-only in the dashboard for MVP. Soundtrack integration IS wired through for MVP.

---

#### 6. Error Handling

- **Missing script/scene file:** shown as an error card in the affected section; rest of dashboard continues rendering.
- **Sidecar references non-existent enemy/object:** rendered strike-through with ⚠ icon and a one-click "cleanup" to remove the stale entry.
- **Malformed `_arena_main.gd`** (regex fails to find expected constants): scraper returns defaults, a warning banner appears in the Header section naming the missing fields.
- **Corrupt `.tres` file:** error logged, UI falls back to empty default, file is re-written on next save.
- **Missing `data/biome_dashboard/` directory:** plugin auto-creates on first run.

---

#### 7. Testing Strategy

##### Unit tests (pure-logic, scriptable)
Using `gdUnit4` if already installed, otherwise plain `assert`-based GDScript tests.
- `ArenaMainScraper` — fixtures of sample `.gd` content → expected parsed dict.
- `BossDocParser` — fixture `##`-comment blocks → expected phase-list structure.
- `SidecarLoader` — save/load round-trip for every resource type.

##### Manual smoke tests
The plugin is heavily UI-coupled; smoke-test scripts documented in `addons/biome_dashboard/README.md`:
1. Open Godot → Dashboard tab loads → all 9 biomes in sidebar.
2. Click CEO → header + sections render; metrics match `ceo_arena_main.gd` constants.
3. Open one enemy-edit modal → set `combat_type = ranged` → Save → restart editor → value persists.
4. `+ assign` → add `gy_cardio_zombie` to CEO → appears with green `extra` badge.
5. `+ add track` on Soundtrack → pick 2 mp3s → save → arena_tracks array on `BiomeData.ceo.tres` contains refs.
6. Run game → enter arena → `MusicManager.arena_tracks` is populated.

##### CI
`godot --headless --check-only` run over `addons/biome_dashboard/` to catch syntax errors.

---

#### 8. Known Decisions Deferred to Implementation

Minor details to settle while writing code — none of these block the plan:
- Regex tolerance for `ArenaMainScraper` (strict-fail-with-warning vs. best-effort-with-defaults when `_arena_main.gd` deviates from the conventional shape).
- Whether the Enemies table surfaces `enemy_category` as a visible column or only as a tooltip/hover.
- Duplicate-track behavior in the Soundtrack picker (reject silently, warn, or allow duplicates as an intentional weighting).

---

#### 9. MVP Definition of Done

1. Plugin installs cleanly via `Project → Project Settings → Plugins`.
2. Main-Screen tab "Biome Dashboard" exists and opens.
3. All 9 biomes render in the sidebar with name + tier badge.
4. Selecting a biome renders the 7 sections with accurate data (scraped + sidecar).
5. L1 tagging (enum + free-form) works for enemies, bosses, and objects; persists across editor restart.
6. L2 assign/disable works and persists; extra/disabled entries are visually distinct; the dashboard surfaces the data even though game-side enemy-pool consumption lands in v1.1.
7. Soundtrack tracks can be added, reordered, previewed, removed; playback works in-editor.
8. `WaveArenaMain._apply_biome_data()` helper exists; each `*_arena_main.gd` calls it and `MusicManager` gets biome-specific tracks at runtime.
9. Every script/scene reference is a clickable link that opens in the Godot editor.
10. `godot --headless --check-only addons/biome_dashboard/` passes without errors.

### bolt

<details><summary>Sources</summary>

- `.jules/bolt.md`

</details>

> ⚠️ **Conflict detected**
> - Source (`.jules/bolt.md`): "**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` which inherently perfor"
> - Source (`meat-machine-cycle/.jules/bolt.md`): "**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` or `length()`, which in"
> - Resolution: _unresolved — preserved both for review_

#### 2026-03-15 - Optimize distance calculations with squared comparisons
**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` which inherently performs a computationally expensive square root calculation, should be avoided.
**Action:** Use `distance_squared_to()` instead and compare the result against the squared values of the target threshold distances to preserve correctness while accelerating calculations.

#### Enemy States - distance_squared_to in physics loops
**Learning:** Enemy state scripts (`enemy_chase`, `enemy_attack_melee`, etc.) run in `_physics_process`. All proximity checks should use `distance_squared_to` and `length_squared()`.
**Action:** Applied across all 10 enemy state scripts + enemy_base.gd in bolt-optimize-distance-checks branch.

#### 2026-04-13 - Optimize target finding in weapon_base.gd
**Learning:** Checking for enemies within a specific cone or radius is a hot path inside `weapon_base.gd`. Using `distance_to` forces square root calculation which can be avoided by computing the squared length manually and comparing with the squared radius.
**Action:** Replaced `length()` and `distance_to()` with `length_squared()` and `distance_squared_to()` for proximity checks inside targeting loops in `_get_enemies_in_radius` and `_get_enemies_in_cone`.

### bolt [2]

<details><summary>Sources</summary>

- `meat-machine-cycle/.jules/bolt.md`

</details>

> ⚠️ **Conflict detected**
> - Source (`.jules/bolt.md`): "**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` which inherently perfor"
> - Source (`meat-machine-cycle/.jules/bolt.md`): "**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` or `length()`, which in"
> - Resolution: _unresolved — preserved both for review_

#### 2026-03-20 - Distance Calculation in Hot Loops
**Learning:** In hot loops such as finding nearest enemies or checking distances against many nodes, `distance_to()` or `length()`, which inherently perform a computationally expensive square root calculation, can cause performance drops, especially when run every frame (e.g., in `_draw()`).
**Action:** Use `distance_squared_to()` and `length_squared()` instead of `distance_to()` and `length()` for proximity checks and vector magnitude comparisons. Ensure that any comparison thresholds (e.g., radius, max distance) are also squared during comparison.

### Cafeteria Music Renames — 2026-04-20

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/cafeteria_music_renames_2026-04-20.md`

</details>

#### Zweck

Neue MP3-Assets im Ordner `assets/music/biomes/04_cafeteria/` wurden an die bestehende Benennungskonvention angepasst:

- lowercase
- `snake_case`
- `mmc_ost_`-Prefix
- keine Leerzeichen
- keine Bindestriche

#### Umbenennungen

| Alt | Neu |
|-----|-----|
| `MMC-OST-Kantine08.mp3` | `mmc_ost_kantine_08.mp3` |
| `MMC_OST-Kantine-Dystopian Cafeteria.mp3` | `mmc_ost_kantine_dystopian_cafeteria.mp3` |
| `MMC_OST_Kantine-03_NoTip_Male.mp3` | `mmc_ost_kantine_03_no_tip_male.mp3` |
| `MMC_OST_Kantine-03_cookyourownfood.mp3` | `mmc_ost_kantine_03_cookyourownfood.mp3` |
| `MMC_OST_Kantine-04_Idratherstarve.mp3` | `mmc_ost_kantine_04_idratherstarve.mp3` |
| `MMC_OST_Kantine-06_Cafeteria.mp3` | `mmc_ost_kantine_06_cafeteria.mp3` |

#### Hinweis

Die zugehoerigen `.import`-Dateien wurden im selben Schritt mit umbenannt und auf die neuen Asset-Pfade aktualisiert.

### MEAT MACHINE CYCLE

<details><summary>Sources</summary>

- `meat-machine-cycle/.claude/MMC-KOMPENDIUM.md`

</details>

#### Das offizielle Kompendium
##### Version 1.0 — Stand: 2026-03-22

---

> *"Upgrade. Die. Repeat. Mostly die."*
>
> *"Willkommen bei MeatCorp™. Ihr Leben gehört uns. Buchstäblich. Siehe Paragraph 47b."*

---

### INHALTSVERZEICHNIS

1. [Vision & Tone](#1-vision--tone)
2. [Die Welt — Neo-Regensburg 2089](#2-die-welt--neo-regensburg-2089)
3. [Story & Narrativ](#3-story--narrativ)
4. [Gameplay-Loop](#4-gameplay-loop)
5. [Charaktere](#5-charaktere)
6. [Waffen](#6-waffen)
7. [Upgrade-System](#7-upgrade-system)
8. [Gegner & Bosse](#8-gegner--bosse)
9. [Status-Effekte](#9-status-effekte)
10. [Kampfsystem & Mechaniken](#10-kampfsystem--mechaniken)
11. [Arenen & Wellen-System](#11-arenen--wellen-system)
12. [Meta-Progression](#12-meta-progression)
13. [Achievements](#13-achievements)
14. [UI & UX](#14-ui--ux)
15. [Audio & Atmosphäre](#15-audio--atmosphäre)
16. [Lokalisierung](#16-lokalisierung)
17. [Technische Architektur](#17-technische-architektur)
18. [Bekannte Bugs & Offene Punkte](#18-bekannte-bugs--offene-punkte)

---

### 1. VISION & TONE

#### 1.1 Spielkonzept

**Meat Machine Cycle** ist ein satirischer Cyberpunk-Roguelite. Top-Down, 2D, absurder Humor trifft auf tight Gameplay. Es ist das geistige Kind von Vampire Survivors und einem Burnout-Erlebnis im Großraumbüro — und es weiß das.

Du kämpfst dich durch eine dystopische Konzernhölle. Du stirbst. Du stehst wieder auf — auf Kosten deines Kontos. Du sammelst Upgrades, die immer ein bisschen zu gut klingen um wahr zu sein. Und dann liest du das Kleingedruckte.

**Genre:** Top-Down Roguelite Survivor (Vampire Survivors-Style)
**Art Direction:** 32×32 Pixel Art, Neon-Urban Satire, Amber-Terminal-Aesthetic
**Steuerung:** WASD + Maus-Aim (Twin-Stick Style), vollständiger Gamepad-Support
**Plattform:** Steam (Windows primär, Linux sekundär)

#### 1.2 Ton & Humor-Stil

Das Spiel hat eine klare Stimme: **Konzern-Dystopie als Normalzustand**. Die Welt nimmt sich bierernst. Der Humor entsteht dadurch, dass *alles* — wirklich alles — durch den Filter bürokratischer Unerbittlichkeit gefiltert ist. Upgrades lesen sich wie Produktbeschreibungen mit Kleingedrucktem. Feinde stellen sich kurz vor, bevor sie dich angreifen. Bosse haben eine HR-Abteilung.

**Referenzpunkte:**
- *Office Space* (Bürokratie-Satire, stumpfer Corporate-Horror)
- *Idiocracy* (Welt die zu dumm ist um zu merken wie kaputt sie ist)
- *Cyberpunk 2077* — aber wenn das Budget 47 Euro betragen hätte
- *Vampire Survivors* (Gameplay-DNA)

**Schreibregeln:**
- Upgrade-Beschreibungen klingen wie Produktbeschreibungen mit Kleingedrucktem
- Flavor-Texte sind Interna von MeatCorp™ — Memos, Vertragsklauseln, Handbücher
- Gegner-Namen lesen sich wie Job-Titel bei einem Konzern den man hasst
- Der Spieler ist nie der Held. Er ist ein laufender Kostenpunkt.

**Beispiel-Flavor-Text:**
> *"Ihr Toaster-Arm-Upgrade wurde genehmigt. Bitte beachten Sie: Garantie erlischt bei Nutzung als Flammenwerfer. Oder als Toaster."*

---

### 2. DIE WELT — NEO-REGENSBURG 2089

#### 2.1 Setting

**Neo-Regensburg, 2089.** Die Stadt wird von Mega-Konzernen regiert, die alles privatisiert haben — inklusive Organe, Gedanken und Mikrowellen. Jeder Bürger ist eine *"Meat Machine"*: halb Mensch, halb billiges Implantat vom Discounter, hundertprozentig im Besitz seines Arbeitgebers.

Die Donau gehört MeatCorp™. Der Regen auch. Das Sonnenlicht ist ein optionaler Zusatzdienst für 8,99 pro Monat, automatisch verlängert.

#### 2.2 Der Cycle

Der *Cycle* ist kein metaphorisches Konzept. Es ist eine buchstäblich eingetragene Trademark.

MeatCorp™ betreibt das *Reanimierungs-Protokoll*: Stirbst du im Einsatz, wirst du auf Unternehmenskosten wiederbelebt — die natürlich als Schulden in deiner Personalakte verbucht werden. Die Schulden wachsen schneller als du sterben kannst. Was theoretisch unmöglich klingt, passiert täglich.

Du kämpfst nicht, um zu gewinnen. Du kämpfst, weil es im Arbeitsvertrag steht. Seite 3, Abschnitt 12c, Fußnote 7: *"Einsatzbereitschaft ist Pflicht. Feierabend ist ein Privileg, das nach vollständiger Schuldenrückzahlung beantragt werden kann."*

#### 2.3 Biome & Schauplätze

Das Spiel spielt sich durch drei Konzernbereiche vor. Jedes Biom ist ein eigener Abschnitt von MeatCorps™ Niederlassung Neo-Regensburg — und jeder ist auf seine eigene Art gleichzeitig funktional und vollkommen dysfunktional.

##### Biom 1 — Bürohoelle (Abt. Leiden, Erdgeschoss)
Der freundliche Einstieg. Graue Teppiche. Beige Wände. Kaffeemaschinen die seit drei Jahren nicht gereinigt wurden. Formulare überall. Die Lichter flackern rhythmisch — nicht wegen eines technischen Problems, sondern weil es so im Bauplan stand.

Gegner hier sind Büroangestellte die vergessen haben, dass sie kämpfen. Oder die es nie wussten. Oder denen es egal ist, weil die Krankschreibung sowieso abgelehnt wird.

*Atmosphäre: Trostlos optimistisch. Motivationsposters die lügen. Endlose Cubicles.*

##### Biom 2 — Server-Katakomben (Abt. Infrastruktur, Keller)
Hier unten geht das Licht nie richtig an. Kabel hängen von der Decke wie synthetische Stalaktiten. Alles summt. Manches davon lebt. Glitch-Zonen teleportieren dich in die nächste Begegnung ohne Vorwarnung — eine Funktion, kein Bug, laut Patch Notes vom 14.03.2081.

Die Gegner hier haben mehr Elektronik als Fleisch. Manche erinnern sich noch daran, Baristas gewesen zu sein.

*Atmosphäre: Digital-Klaustrophobisch. Kabel als Waffe. Boden als Bedrohung.*

##### Biom 3 — Penthouse-Etage (Abt. Entscheidung, Dachgeschoss)
Das Gegenteil des Kellers: zu viel Platz, zu viel Glas, zu viel Marmor für einen Ort an dem niemand jemals ein gutes Gespräch geführt hat. Alles hier ist luxuriös. Alles hier will dich töten. Die Konferenzräume sind Arenen. Die Fenster gehen nicht auf.

Der Endgegner wartet hier. Er hat drei Phasen und eine Pressemitteilung für jede.

*Atmosphäre: Kalter Corporate-Glamour. Granit trifft Neon trifft Overkill.*

---

### 3. STORY & NARRATIV

#### 3.1 Narrative Prämisse

Es gibt keine Cutscenes. Es gibt keine epische Handlung. Es gibt Flavor-Texte, Raumtexte und NPC-Dialoge die zusammen ein Bild zeichnen: Du bist in einem System gefangen, das dich als Ressource betrachtet, und das Einzige was du tun kannst ist, es von innen heraus zu zerlegen — eine Upgrade-Karte nach der anderen.

Die Geschichte wird durch **Umgebungstexte**, **NPC-Interaktionen** und **Lore-Einträge** (MeatCorp™ Mitarbeiterhandbuch) erzählt, die sich über Runs hinweg sammeln.

#### 3.2 NPCs

##### Hanna (Buchhaltung)
Hanna sitzt in jedem Zufallsraum und erklärt nie wie sie dort hingekommen ist. Sie bietet Upgrade-Rerolls für 10 Scrap — maximal drei pro Run, weil *"mehr nicht im Budget liegt"*. Ihr Schreibtisch ist immer sauber. Ihr Ausdruck niemals.

> *"Ich kann das noch einmal neu würfeln. Einmal, vielleicht zweimal. Danach bin ich im Jahresgespräch."*

##### Der Kiosk-Automat
Verkauft Notfall-Gegenstände. Akzeptiert nur Scrap. Der Bildschirm zeigt immer ein Bild von einem Strand, den es nicht mehr gibt.

##### Der Papierlose #7
Ein NPC ohne erkennbaren Körper, der als Schriftrolle aus einem Lüftungsschacht hängt. Gibt Boss-Hinweise gegen Scrap. Hat schon sehr lange dort gehangen.

> *"Boss 3 hat einen weichen Punkt. Ich sag dir wo. Für fünf Scrap. Für zehn sag ich dir auch, warum das ein weicher Punkt ist."*

#### 3.3 Lore — Das MeatCorp™ Mitarbeiterhandbuch (Auszüge)

> **§ 3.2 — Wiederherstellung nach Kampfeinsatz:**
> MeatCorp™ übernimmt die Kosten für Standard-Reanimierung bis zu drei Mal pro Quartal. Ab dem vierten Mal gelten marktübliche Preise. Bitte beachten Sie: Das Wiederherstellungsprotokoll schließt ausdrücklich keine emotionalen Schäden ein.

> **§ 12c — Einsatzpflicht:**
> Einsatzbereitschaft ist vertraglich geregelt. Feierabend ist ein Privileg. Urlaub ist ein Konzept aus dem 20. Jahrhundert, das MeatCorp™ aus Traditionsgründen weiterhin kommuniziert.

> **§ 47b — Eigentumsrechte:**
> Sämtliche Upgrades, Implantate und Körperteile die im Rahmen eines MeatCorp™-Einsatzes erworben wurden, verbleiben im Eigentum der MeatCorp™ AG. Im Todesfall werden diese einbehalten. Im Überlebensfall ebenfalls.

---

### 4. GAMEPLAY-LOOP

#### 4.1 Core Loop

```
CHARACTER SELECT
       ↓
  BIOME SELECT
       ↓
  ARENA START
       ↓
  WELLE (Kampf)
       ↓
GEGNER TÖTEN → XP SAMMELN
       ↓
   LEVEL UP
       ↓
  1-aus-3 UPGRADE WÄHLEN
       ↓
NÄCHSTE WELLE
  ↙        ↘
Shop       Event
       ↓
MINI-BOSS (Welle 5)
       ↓
  (weiter...)
       ↓
   BOSS (Welle 10)
  ↙            ↘
 TOD          SIEG
  ↓              ↓
 NCPF          NCPF
  ↓              ↓
META-SHOP → NÄCHSTER RUN
```

#### 4.2 Run-Struktur

Jeder Run besteht aus einer Sequenz von Arenen (Biom 1 → Biom 2 → Biom 3). Jede Arena besteht aus ca. 10 Wellen innerhalb desselben Spielfelds:

- Wellen 1–4: Standard-Kampfwellen
- Welle 5: Mini-Boss
- Wellen 6–9: Standard, mit gelegentlichen Shop/Event-Einschüben
- Welle 10: Boss → Arena abgeschlossen

Nach dem Boss folgt der nächste Biom-Übergang (neue Arena, neues Biom-Theme).

#### 4.3 Wellen-Ablauf (Kampf)

1. Neue Welle startet — Gegner spawnen an den Spawn-Punkten
2. Gegner bewegen sich auf den Spieler zu (KI-abhängig)
3. XP-Gems fallen nach Gegnertod
4. Letzte Welle gecleart → Scrap droppt, Türen öffnen ggf. für Shop/Event
5. Level-Up-Schwelle erreicht → Upgrade-Auswahl erscheint (Pause)
6. Nächste Welle beginnt

#### 4.4 Scrap-Ökonomie (Run-Scoped)

Scrap ist die in-Run-Währung. Sie verschwindet am Run-Ende.

- Gegner droppen 1–3 Scrap pro Kill
- Verwendung: NPC Hanna (Reroll), Kiosk (Items), Der Papierlose #7 (Hinweise)
- **Golden Parachute** (Unique Upgrade): Konvertiert Scrap 1:1 zu NCPF beim Tod

---

### 5. CHARAKTERE

Das Spiel hat **10 spielbare Charaktere**. Vier sind von Anfang an verfügbar; die restlichen sechs werden durch Run-Erfolge, Achievements und Meta-Fortschritt freigeschaltet.

Jeder Charakter hat:
- Eigene Basiswerte (HP, Speed, Damage, Armor, Crit, Dodge)
- Eine passive Fähigkeit die den Spielstil definiert
- Eine Startwaffe
- Flavor Text der zeigt wie kaputt diese Person ist

---

#### 5.1 KLAUS — Der Bürokrat
*"Jeden Morgen: 5 Formulare, 2 Kaffee, 1 unbezahlte Überstunde. Ich nenn das Routine."*

**Status:** Von Anfang an verfügbar
**Job-Titel:** Ex-Sachbearbeiter, MeatCorp™ Test Division Alpha

| Stat | Wert |
|------|------|
| Max HP | 100 |
| Move Speed | 105 |
| Base Damage | 10 |
| Crit Chance | 5% |
| Armor | 0 |

**Passive: Beamten-Mentalität**
Nach 5 Sekunden Stillstand: +20% Armor, +10% Schaden. Kein Dash erlaubt.
Klaus hat in seinem Leben so viele Meetings gesessen, dass sein Körper Passivität als Kampfstrategie akzeptiert hat.

**Startwaffe:** Toaster Arm

**Konzept:** Der Allrounder. Ideal für Einsteiger. Klaus funktioniert in allem gut genug — eine Eigenschaft die MeatCorp™ mit "befriedigend" bewertet und die er inzwischen als Kompliment versteht.

**Bevorzugte Upgrade-Tags:** FLESH, CHROME

---

#### 5.2 ROXY — Die Mechanikerin
*"Das Implantat hat beim dritten Einbau aufgehört zu bluten. Ich nenn das Fortschritt."*

**Status:** Gesperrt (Unlock-Bedingung ausstehend)
**Job-Titel:** Freiberufliche Cybernetik, unlizensiert

| Stat | Wert |
|------|------|
| Max HP | 80 |
| Move Speed | 120 |
| Base Damage | 12 |
| Crit Chance | 5% |
| Armor | 0 |

**Passive: DIY-Implantate**
Unter 40% HP: +30% Speed, +10% Crit. MeatCorp™ hasst diesen Trick — und so tut auch Roxys Körper, aber er macht's trotzdem.

**Startwaffe:** Staubsauger 3000

**Konzept:** High-Risk-Runner. Roxy spielt sich wie ein Sportwagen ohne Bremsen: Solange der Motor läuft ist es fantastisch; wenn er aufhört, ist es spektakulär.

**Bevorzugte Upgrade-Tags:** CHROME, NERVE

---

#### 5.3 UNIT-404 — Der Defekte Bot
*"FEHLER: Barista-Modul nicht gefunden. Kampf-Protokoll aktiviert. Kaffee-Bestellung ausstehend."*

**Status:** Gesperrt — freigeschaltet nach 3 Boss-Kills
**Job-Titel:** Kampfroboter (fehlerhaft), Haushaltsgerät (selbsterklärte Rolle)

| Stat | Wert |
|------|------|
| Max HP | 60 |
| Move Speed | 340 |
| Base Damage | 14 |
| Crit Chance | 20% |
| Crit Multi | 2.5× |
| Dodge | 12% |
| Armor | 0 |

**Passive: 404 Error**
Jeder vierte Angriff glitcht: 50% Chance auf 0 Schaden, 50% Chance auf 3× Schaden. Die Firmware-Version ist unbekannt. Das Entwicklerteam existiert nicht mehr.

**Startwaffe:** Die Mikrowelle

**Konzept:** Das ist kein Charakter, das ist ein Kasino. Unit-404 ist extrem schnell, extrem fragil und produziert Zahlen die keinen Sinn ergeben. Perfekt für Spieler die "kontrolliertes Chaos" als Lifestyle betrachten.

**Bevorzugte Upgrade-Tags:** GLITCH, NERVE

---

#### 5.4 DR. FLEISCH — Der Bio-Hacker
*"Die Anamnese lautet: Ich bin der Patient. Die Prognose: befriedigend. OP-Bericht folgt."*

**Status:** Gesperrt — freigeschaltet nach 20 einzigartigen Upgrades
**Job-Titel:** Ex-Chirurg, jetzt Selbstexperiment

| Stat | Wert |
|------|------|
| Max HP | 140 |
| Move Speed | 250 |
| Base Damage | 8 |
| Crit Chance | 5% |
| Armor | 12 |

**Passive: Organisch**
1 HP/s Regeneration. Bei jedem Treffer: +5% Schaden (5 Sekunden, stapelt bis 5×). Dr. Fleisch hat sich so oft selbst operiert, dass sein Immunsystem inzwischen mitschreibt.

**Startwaffe:** Biohazard Spitter

**Konzept:** Der Tank mit Hirn. Dr. Fleisch überlebt Dinge die jeden anderen töten würden — und wird dabei schrittweise gefährlicher. Optimale Wahl für Spieler die gerne das Kleinge druckte lesen.

**Bevorzugte Upgrade-Tags:** FLESH, VOLT

---

#### 5.5 INGRID — Die Delegiererin
*"Ich hab das an meine Drohnen delegiert. Die haben's an andere Drohnen delegiert. Ergebnis folgt."*

**Status:** Gesperrt — freigeschaltet nach 50 Ally-Kills (Lifetime)
**Job-Titel:** Senior Managerin, Abt. Verantwortungsvermeidung

| Stat | Wert |
|------|------|
| Max HP | 70 |
| Move Speed | 310 |
| Base Damage | 6 |
| Crit Chance | 5% |
| Armor | 3 |

**Passive: Delegation**
Ingrid macht selbst -30% weniger Schaden. Ihre Allies erhalten +15% Schaden. Ingrid hat in ihrer Karriere nie etwas selbst erledigt. Es ist eigentlich bewundernswert.

**Startwaffe:** Meeting-Protokoll

**Konzept:** Support-Charakter für Ally-Build. Ingrid funktioniert nur wenn die Upgrades funktionieren — was sie zu einem High-Skill-Charakter macht, auch wenn sie selbst nichts tut.

**Bevorzugte Upgrade-Tags:** VOLT, FLESH

---

#### 5.6 KOSTA — Der Praktikant
*"Kaffee ist keine Droge, es ist ein KPI. Und ich übertreffe ihn jeden Morgen."*

**Status:** Gesperrt — freigeschaltet nach 5 abgeschlossenen Runs
**Job-Titel:** Praktikant (Monat 47, unbezahlt)

| Stat | Wert |
|------|------|
| Max HP | 80 |
| Move Speed | 290 |
| Base Damage | 8 |
| Crit Chance | 5% |
| Armor | 4 |
| Luck | +15% |
| XP Mult | ×1.25 |

**Passive: Praktikanten-Glück**
+15% Upgrade-Luck, +25% XP-Gewinn. Kosta hat das Talent der Hoffnungslosen: Er findet die guten Dinge bevor die erfahrenen Spieler sie überhaupt sehen.

**Startwaffe:** Schwebende Tabellenkalkulation

**Konzept:** Scaling-Monster. Kosta startet schwach und endet als das Spiel brechen der Charakter für Leute die Geduld haben. Oder viele XP-Upgrades.

**Bevorzugte Upgrade-Tags:** NERVE, GLITCH

---

#### 5.7 SABINE — Die Sachbearbeiterin
*"Antrag auf Genehmigung zur Einleitung eines Genehmigungsverfahrens. Zweifach. Mit Stempel."*

**Status:** Gesperrt — freigeschaltet nach 5 Boss-Kills
**Job-Titel:** Sachbearbeiterin, Abt. Regulatorische Compliance

| Stat | Wert |
|------|------|
| Max HP | 95 |
| Move Speed | 260 |
| Base Damage | 7 |
| Crit Chance | 10% |
| Crit Multi | 1.5× |
| Dodge | 5% |
| Armor | 3 |

**Passive: Regulatorisch**
120px Aura verlangsamt alle Feinde. Sabine hat so viele Prozesse und Protokolle internalisiert, dass ihre bloße Gegenwart bürokratischen Widerstand erzeugt.

**Startwaffe:** Der Locher

**Konzept:** Kontroll-Charakter. Sabine braucht keine hohen Schaden-Zahlen — sie braucht Raum, und den schafft sie sich systematisch. Ideal für Spieler mit Kontrollzwang.

**Bevorzugte Upgrade-Tags:** CHROME, VOLT

---

#### 5.8 CARMEN — Die Agentin
*"[DIESER SATZ IST ALS STRENG GEHEIM EINGESTUFT]"*

**Status:** Von Anfang an verfügbar
**Job-Titel:** Unbekannt. Bitte nicht fragen.

| Stat | Wert |
|------|------|
| Max HP | 55 |
| Move Speed | 350 |
| Base Damage | 16 |
| Crit Chance | 25% |
| Crit Multi | 3.0× |
| Dodge | 8% |
| Armor | 0 |

**Passive: Classified Intel**
Nach 2 Sekunden Stillstand: Stealth-Modus, +20% Speed. Bricht bei Angriff. Niemand weiß wie Carmen in die Firma kam. Niemand fragt. Das ist Teil des Deals.

**Startwaffe:** Redacted File

**Konzept:** Glas-Kanone mit Flucht-Option. Carmen tötet Dinge bevor sie zurückschlagen können. Wenn sie es nicht schafft, ist sie schon weg. Sie hat einen Plan. Der Plan ist geheim.

**Bevorzugte Upgrade-Tags:** NERVE, GLITCH

---

#### 5.9 JÜRGEN — Der Gebäudemanager
*"Etage 3, Lüftungsschacht 7B ist eine Falle. Nicht von mir. Ich hab aber nichts gesagt."*

**Status:** Gesperrt — freigeschaltet nach 15 Event-Räumen
**Job-Titel:** Gebäudemanager, hat Zugang zu allem

| Stat | Wert |
|------|------|
| Max HP | 120 |
| Move Speed | 240 |
| Base Damage | 10 |
| Crit Chance | 5% |
| Armor | 7 |

**Passive: Gebäudemanagement**
Alle 8 Sekunden: Spawnt eine Falle (15 Schaden, 1s Stun). Jürgen war schon im Gebäude bevor das Gebäude da war. Er hat den Schlüssel zu allem. Inklusive dich.

**Startwaffe:** Der Wischmopp

**Konzept:** Passive-Damage-Tank. Jürgen ist langsam, zäh, und hinterlässt überall Fallen. Er spielt sich wie ein Minenfeld mit Laufgeschwindigkeit.

**Bevorzugte Upgrade-Tags:** CHROME, FLESH

---

#### 5.10 NULL — Der Fehler
*"01001000 01000001 01001100 01001100 01001111 00111111" — (HELLO?)*

**Status:** Gesperrt — freigeschaltet nach Siegen mit allen 9 anderen Charakteren
**Job-Titel:** Fehler 000

| Stat | Wert |
|------|------|
| Max HP | 75 |
| Move Speed | 300 |
| Base Damage | 9 |
| Crit Chance | 5% |
| Armor | 0 |

**Passive: Datenexfiltration**
+20% Schaden gegen markierte Feinde (Ping-Synergy). Null ist kein Charakter. Null ist ein Datenpunkt der beschlossen hat, relevant zu sein.

**Startwaffe:** Ping

**Konzept:** Synergy-Charakter. Null ist genau so gut wie der Build um ihn herum. Mit dem richtigen Setup bricht er das Spiel. Ohne Setup ist er respektable Mittelmäßigkeit — was nach diesem Spiel fast schon charmant ist.

**Bevorzugte Upgrade-Tags:** GLITCH, NERVE

---

### 6. WAFFEN

Das Spiel hat über 25 Waffen. Jede Waffe hat einen Flavor-Text, der sie in die Welt einbettet — und meistens impliziert, dass sie eigentlich für etwas anderes gebaut wurde.

#### 6.1 Waffen-Kategorien

| Typ | Beschreibung |
|-----|-------------|
| **Ranged (Typ 0/1)** | Schießt Projektile, auto-aim auf nächsten Feind |
| **Melee (Typ 2)** | Nahkampf, Hitbox-basiert |
| **Area (Typ 4)** | Flächenangriff, radial oder Kegel |
| **Stationary (Typ 5)** | Orbitale oder stationäre Effekte |

#### 6.2 Vollständige Waffenliste

##### Ranged-Waffen

| Waffe | DMG | Rate | Range | Status | Flavor |
|-------|-----|------|-------|--------|--------|
| **Toaster Arm** | 4 | 3.0 | 400 | — | *"Ihr Toaster-Arm-Upgrade wurde genehmigt."* |
| **Staubsauger 3000** | 6 | 4.5 | 320 | — | *"Saugt Gegner in Schrottteile. Beutel nicht inklusive."* |
| **Redacted File** | 14 | 1.8 | 280 | SILENCED (100%) | *"███ ██ ██████. [GESCHWÄRZT]"* |
| **Biohazard Spitter** | 5 | 1.4 | 260 | TOXIC (65%) | *"Hinterlässt keine Spuren, nur Kadaver."* |
| **Papier-Shuriken Set** | 22 | 1.1 | 250 | SLOWED (30%) | *"Wenn die Gehaltsverhandlung scheitert, empfehlen wir Eskalation."* |
| **Ping** | 4 | 4.0 | 400 | MARKED (100%) | *"Markiert Ziele für spätere Bearbeitung."* |
| **USB-Granate** | 18 | 0.4 | 260 | — | *"Enthält Viren. Nicht zum Datentransfer geeignet."* |
| **Retro-Pager** | 22 | 0.5 | 300 | — | *"Empfängt: Nachrichten. Sendet: Schmerz."* |
| **Staplerpistole** | 4 | 5.0 | 300 | BLEED | *"Ordentlich heften. Jede Klammer ein Argument."* |
| **Büro-Tacker** | 5 | 1.5 | 350 | — | *"Bei Headshots bitte Formular 12b ausfüllen."* |
| **PowerPoint** | 8 | 0.9 | 300 | — | *"47 Slides. Endlose Möglichkeiten. Keine Pointe."* |
| **Kabel-Peitsche** | 12 | 2.5 | 140 | — | *"Endlich ein sinnvoller Einsatz für USB-C."* |
| **Locher-Shotgun** | 18 | 0.85 | 200 | — (AP: 3) | *"Drei Löcher auf einmal. Lochstandard DIN 824."* |
| **GAS-9 Gehaltsflinte** | 15 | 0.7 | 180 | WEAKENED (35%) | *"Drei Lohnabzüge auf einmal."* |

##### Melee-Waffen

| Waffe | DMG | Rate | Range | Armor Pierce | Flavor |
|-------|-----|------|-------|-------------|--------|
| **Der Locher** | 22 | 1.3 | 50 | 5 | *"Locher durch alles. Auch durch Kollegen."* |
| **Improvisiertes Taschenmesser** | 18 | 2.2 | 50 | — | *"Gefunden im Pausenraum. Scharf genug."* |
| **Aktenkoffer des Schmerzes** | 15 | 2.0 | 50 | — | *"Quartalsbericht Q3, 47 Papier-Shuriken, ein Vertragsbruch."* |
| **Kettensägen-Regenschirm** | 18 | 1.8 | 65 | — | *"Schützt vor Regen. Und allem anderen."* |
| **Der Wischmopp** | 12 | 1.8 | 90 | — | *"Wischt Böden. Und Gegner. Reihenfolge nach Bedarf."* |

##### Area-Waffen

| Waffe | DMG | Rate | Range | Flavor |
|-------|-----|------|-------|--------|
| **Die Mikrowelle** | 12 | 0.334 | 300 | *"Inoffiziell für alles andere. Offiziell nur Mahlzeiten."* |
| **Compliance-Megaphon** | 6 | 0.8 | 250 | *"ALLE ZUHÖREN. JETZT. BITTE. DRINGEND."* |
| **Dauer-Präsentation** | 10 | 1.0 | 120 | *"847 Folien. Audiovisuelle Schutzausrüstung empfohlen."* |
| **CO2-Feuerlöscher** | 10 | 0.7 | 180 | *"Auch gegen HR-Mitarbeiter wirksam. Versicherung deckt das."* |
| **Kaffeekanne-Flammenwerfer** | 8 | 1.5 | 120 | *"Überhitzter Kaffee. Löscht keine Brände. Erzeugt welche."* |

##### Stationary/Special

| Waffe | DMG | Rate | Range | Flavor |
|-------|-----|------|-------|--------|
| **Schwebende Tabellenkalkulation** | 12 | 0.2 | 200 | *"=VLOOKUP(enemies, pain, 2, FALSE)"* |
| **Meeting-Protokoll** | 6 | 0.25 | 250 | *"Delegiert Schaden an zuständige Drohnen."* |
| **Schlüsselband des Ruins** | 10 | 0 | 0 | *"Schlüsselbund für 47 Türen. Alle falsch. Aber das weiß man erst danach."* |

#### 6.3 Projektil-Mechanik

Projektile haben folgende Eigenschaften die durch Upgrades modifiziert werden:
- **Pierce**: Wie viele Feinde ein Projektil durchdringen kann
- **Split**: Ob ein Projektil beim Aufprall in mehrere aufteilt
- **Size Scale**: Visuelle und Hitbox-Größe
- **Count**: Anzahl gleichzeitiger Projektile (mit ±12° Spread)

---

### 7. UPGRADE-SYSTEM

Das Upgrade-System ist das Herz von MMC. Jedes Level-Up bietet eine Auswahl aus drei Upgrades. Die Entscheidungen definieren den Run.

#### 7.1 Seltenheits-Stufen

| Rarity | Basisgewicht | Skalierung (Luck) | Anzeige |
|--------|-------------|-------------------|---------|
| **COMMON** | 4.0 | -0.05 × luck | Weiß |
| **UNCOMMON** | 2.0 | +0.01 × luck | Grün |
| **RARE** | 1.0 | +0.03 × luck | Blau |
| **EPIC** | 0.5 | +0.03 × luck | Lila |
| **LEGENDARY** | 0.25 | +0.04 × luck | Gold |
| **CURSED** | 0.25 | Keine Skalierung | Dunkelrot |
| **UNIQUE** | Sonderqueue | Sonderregeln | Cyan (Glitch-Framing) |

Mit höherem Luck-Wert verschiebt sich die Verteilung hin zu selteneren Karten. Das macht Kosta unbehaglich effizient.

#### 7.2 Synergie-Tags

Alle Upgrades gehören einem von fünf Tags an. Tags interagieren miteinander und mit Charakter-Passiva:

| Tag | Thema | Bonus ab 3 Tags |
|-----|-------|-----------------|
| **FLESH** (0) | Bio, Heilung, organisches Wachstum | +2% Heilungseffizienz pro FLESH-Upgrade |
| **CHROME** (1) | Rüstung, Projektil-Modifikation, Metall | +5% Armor pro CHROME-Upgrade |
| **NERVE** (2) | Crit, Präzision, Speed | +3% Crit-Chance pro NERVE-Upgrade |
| **VOLT** (3) | Fläche, Verlangsamung, Ketteneffekte | +10% Slow-Dauer pro VOLT-Upgrade |
| **GLITCH** (4) | XP, Luck, Anomalien, Chaos | +5% XP pro GLITCH-Upgrade |

#### 7.3 Standard-Upgrades (Auswahl, max. 5 Stapel)

##### FLESH-Upgrades
| Name | Effekt | Flavor |
|------|--------|--------|
| **Bio-Expansion S** | +5 Max HP | *"Klein aber lecker."* |
| **Bio-Expansion M** | +10 Max HP | *"Angemessenes Wachstum."* |
| **Bio-Expansion L** | +20 Max HP | *"MeatCorp™ empfiehlt Maßhalten. Ignorier das."* |
| **Bio-Extraktor** | 5 HP Heal pro Kill | *"Verwertungsquote: 100%."* |
| **Biohazard Sucker** | Heilt HP wenn du über tote Gegner läufst | *"Recycling ist wichtig."* |

##### CHROME-Upgrades
| Name | Effekt | Flavor |
|------|--------|--------|
| **Discount-Panzerung** | +50% Rüstung, 5% Chance sie verliert einen Slot | *"MeatCorp™ Qualität."* |
| **Multishot-Implantat** | +1 Projektil (±12° Spread) | *"Effizienz durch Menge."* |
| **Panzerbrechend** | +1 Pierce | *"Für schwierige Verhandlungspartner."* |
| **Splittergeschoss** | Projektile splitten bei Aufprall | *"Das ist eine Funktion, kein Defekt."* |
| **Massekaliber** | +25% Projektilgröße | *"Größer ist manchmal besser. Meistens."* |

##### NERVE-Upgrades
| Name | Effekt | Flavor |
|------|--------|--------|
| **Koffein-Basis** | +5% Move Speed | *"Erste Dosis. Zittern noch nicht sichtbar."* |
| **Koffein-Implantat** | +10% Move Speed | *"Jetzt sichtbar."* |
| **Präzisions-Chip** | +10% Crit Chance | *"Schmerzhaft präzise."* |
| **Spam-Filter** | 20% Dodge gegen Projektile | *"Diese Kugel wurde als Spam markiert."* |
| **Überstunden-Stimulans S/M/L** | +10/+20/+35% Attack Speed | *"Beantragen Sie Burnout im Anschluss."* |

##### VOLT-Upgrades
| Name | Effekt | Flavor |
|------|--------|--------|
| **Stack Overflow** | Nach 10 Kills: 50 AoE auf sichtbare Feinde | *"Segmentation Fault: Enemies"* |
| **Überdruckventil S/M/L** | +10/+15/+20% AoE-Radius | *"Mehr Fläche. Mehr Schaden. Mehr Lärm."* |
| **Rage-Compiler** | +3% Schaden pro Kill (max +30%, Wellen-Reset) | *"Segmentation Fault: Sanity"* |

##### GLITCH-Upgrades
| Name | Effekt | Flavor |
|------|--------|--------|
| **404 Not Found** | Jeder 4. Hit: 50% für 0 oder 4× Schaden | *"Fehler im System. Vorteilhafter Fehler."* |
| **Random Access Memory** | +1 Upgrade-Auswahl-Slot | *"Mehr Optionen. Gleiche Entscheidungslähmung."* |
| **Magnet-Spule S/M/L** | +5/+10/+20% Pickup-Radius | *"XP kommt zu dir. Ob du willst oder nicht."* |
| **Praktikanten-XP** | +10% XP-Gain | *"Wenigstens das."* |

##### Cursed-Upgrades (Risk/Reward)
| Name | Pro | Contra | Flavor |
|------|-----|--------|--------|
| **Overclocked Legs** | Doppelter Dash | Jeder Dash kostet 1 HP | *"Geschwindigkeit hat ihren Preis."* |
| **Glass Cannon Chip** | +100% Schaden | Max HP halbiert | *"Ja, die Zahlen stimmen."* |
| **YOLO-Protokoll** | 3× Schaden auf ersten Hit pro Gegner | Kein Heilen mehr | *"Kein Kommentar."* |
| **Bürokratie-Schild** | Einmal/Welle: tödlicher Treffer blockiert + Gegner 3s Stun | — | *"Antrag auf Schadenszufügung abgelehnt."* |
| **Auto-Save** | Tod: 30% Chance in derselben Welle wiederzubeleben (1×/Run) | — | *"Corrupted save file loaded successfully."* |
| **Rubber Duck Debugging** | Gummi-Ente folgt dir. +15% Crit Chance | — | *"Quack."* |
| **Terms & Conditions** | Erstangriff von Gegner: 1s Pause (AGB-Akzeptanz) | — | *"Niemand liest die."* |

#### 7.4 Unique Upgrades (max. 1× Stack, Sonderqueue)

Uniques sind die mächtigsten Karten im Spiel. Sie erscheinen nur wenn:
- Die Voraussetzungen erfüllt sind
- Sie im Corporate Benefits Shop freigeschaltet wurden

##### Allgemeine Uniques

| Name | Effekt | Voraussetzung |
|------|--------|---------------|
| **Golden Parachute** | Scrap wird 1:1 zu NCPF beim Tod | Shop: 200 NCPF |
| **NDA Breach** | Minimap vollständig aufgedeckt | Shop: 100 NCPF |
| **Hostile Takeover** | Bosse: 2× Scrap + garantiert EPIC+; Gegner: +15% HP | Shop: 300 NCPF |

##### Charakter-spezifische Uniques

| Char | Name | Effekt |
|------|------|--------|
| **Klaus** | Kaffeefass-Exzess | Letzter Kill → Wiederbelebung mit 50% HP + AoE (1×/Run) |
| **Roxy** | Schwarzmarkt-Garantie | Entfernt den DIY-Malus permanent |
| **Carmen** | Akte X-7 | Crit-Kills: 50% Chance auf Redacted-File Drop |
| **Kosta** | Unpaid Overtime | +10% Speed alle 10s (max +100%), Wellen-Reset |

##### Cross-Tag Capstones (FLESH+CHROME, NERVE+VOLT, etc.)

| Name | Tags | Effekt |
|------|------|--------|
| **Cyber-Organik** | FLESH+CHROME | 1 Armor/10s Regen; Lifesteal-Überschuss → temporäre Rüstung |
| **Neural-Interface** | NERVE+VOLT | Dash → Kettenblitz (Schaden = aktuelle Speed) |
| **Viral-Code** | GLITCH+FLESH | Status springt mit 30% auf nächsten Gegner |
| **Precision-Engineering** | CHROME+NERVE | Crits ignorieren Rüstung |
| **System-Malfunction** | VOLT+GLITCH | Overclocked-Gegner explodieren: 50% HP als AoE |

#### 7.5 Reroll-Mechanik

- **NPC Hanna**: 10 Scrap pro Reroll, max 3×/Run
- **Shop-Unlock**: 300 NCPF für persistenten Reroll-Button
- **Recycle**: Waffen-Karte gegen Upgrade-Karte tauschen

---

### 8. GEGNER & BOSSE

#### 8.1 Normalgegner

##### Corpo-Drone
*Basisgegner, Biom 1*
- HP: 20 | Schaden: 6 | Speed: 165 | KI: Chase | XP: 4
- *"Weiß nicht genau was er tut. Tut es trotzdem."*

##### Cubicle Drone
*Basisgegner, Biom 1*
- HP: 30 | Schaden: 8 | Speed: 120 | KI: Chase | XP: 5
- *"Patrol → Chase. Orientierungslos aber entschlossen."*

##### Hopper-Zecke
*Mobiler Gegner, Biom 1*
- HP: 25 | Schaden: 9 | Speed: 175 | KI: Chase | XP: 5
- *"Springt. Deshalb der Name."*

##### Spam Bot
*Ranged-Gegner, Biom 1*
- HP: 30 | Schaden: 8 | Speed: 90 | KI: Ranged | XP: 6
- *"Feuert E-Mail-Projektile. Steht still beim Schießen. Hat's nicht eilig."*

##### Corpo Agent
*Mid-Range-Gegner, alle Biome*
- HP: 40 | Schaden: 9.6 | Speed: 130 | KI: Ranged | XP: 9

##### Patch Tuesday
*Suizid-Gegner*
- HP: 20 | Schaden: 32 | Speed: 140 | KI: Charge/Suicide | XP: 8
- *"Rennt auf dich zu. Explodiert. Hinterlässt 'Update installing...'-Slow-Zone."*

##### Firewall
*Tank/Shield, Biom 2*
- HP: 72 | Schaden: 12 | Speed: 50 | KI: Defensive | XP: 12
- *"Schild frontal. Muss von hinten angegriffen werden. Wusste das schon der erste Firewall."*

##### Floating Excel
*Slow/Large, Biom 2*
- HP: 100 | Schaden: 8 | Speed: 55 | KI: Chase | XP: 12
- *"Groß. Langsam. Überall. =ERROR"*

##### Clipboard Karen
*Support-Gegner*
- HP: 44 | Schaden: 6.4 | Speed: 100 | KI: Support | XP: 10
- *"Heilt andere Gegner. Beschwert sich währenddessen. Lautstark."*

##### Healbot Mk.II
*Support/Healer*
- HP: 36 | Schaden: 4 | Speed: 80 | KI: Support-Heilen | XP: 15
- *"Heilt Allies im Umkreis. Töte zuerst."*

##### Printer Jam
*Stationary/Turret*
- HP: 320 | Schaden: 9.6 | Speed: 0 | KI: Ranged-Stationary | XP: 25
- *"Steht still. Spuckt Papier-Projektile. Der Drucker ist der Boss."*

##### HR-Council Typ A/B/C
*Koordinierter Pack-Gegner*
- Typ A: HP 60, Speed 100 | Typ B: HP 45, Speed 140 | Typ C: HP 90, Speed 85
- *"Kommen immer zusammen. Gehen nicht so gerne."*

#### 8.2 Mini-Bosse

##### Der Abteilungsleiter
- HP: 240 | Schaden: 12 | Speed: 200 | XP: 20 | Loot: 3.0
- **Mechanik:** Ruft Cubicle Drones als Adds. Schickt dich in "Meetings" (Cage-Phase).
- *"Ich hab noch eine Aufgabe für dich."*

#### 8.3 Bosse

##### HR Manager
*Boss, Biom 1 — Ende*
- HP: 600 | Schaden: 8 | Speed: 90 | XP: 40
- **Mechanik:** Heilt Allies in Reichweite. Dreiphasen-Muster: Rekrutierung → Performance Review → Kündigung.
- *"Das Gespräch heute ist nur informell."*

##### Performance Reviewer
*Boss, Biom 1 — Variante*
- HP: 600 | Schaden: 10 | Speed: 100 | XP: 40
- **Mechanik:** Beobachtet, bewertet, eskaliert. Je länger der Kampf dauert, desto aggressiver.

##### Compliance Officer
*Boss, Biom 1 — Variante*
- HP: 600 | Schaden: 14 | Speed: 80 | XP: 40
- **Mechanik:** Hohe Rüstung, frontaler Tank. Langsam aber kaum zu ignorieren.

##### CEO-Mech
*Boss, Biom 3*
- HP: 800 | Schaden: 18 | Speed: 160 | XP: 50
- **Phase 1:** PowerPoint-Attacken (Laser-Präsentation)
- **Phase 2 (50% HP):** "Quarterly Earnings" — Rage-Modus, alle Stats erhöht
- **Phase 3 (25% HP):** "Golden Parachute" — fliegt weg, bombardiert von oben
- *"Die Zahlen wachsen. Ich auch."*

##### Das HR-Tribunal
*Boss-Trio*
- Drei gleichzeitige Bosse: Heiler (HP: 400), Tanker (HP: 600), Damage-Dealer (HP: 500)
- **Mechanik:** Innerhalb von 10 Sekunden nach dem ersten Tod alle drei töten, sonst gegenseitige Wiederbelebung.
- *"Laut Arbeitsvertrag § 18: Mitarbeiterschutz durch Kollegialität."*

##### Server Room
*Biom 2 — Boss*
- Kein einzelner Boss — die ganze Arena ist der Boss.
- Wände bewegen sich. Boden glitcht. Kabel greifen an.
- *"Das System schützt sich selbst."*

##### Die Fleischwolf-KI
*Finaler Boss*
- HP: 5000 | Schaden: 18 | Speed: 130 | XP: 38
- **Mechanik:** Saugkraft zur Arena-Mitte. Phasenbasierter Angriff. MeatCorp™ letztes Argument.
- *"Der Cycle endet hier. Oder beginnt neu. Das ist dieselbe Aussage."*

---

### 9. STATUS-EFFEKTE

Status-Effekte werden durch Waffen und Upgrades aufgebracht. Das StatusEffectComponent verwaltet aktive Effekte auf jedem Charakter/Gegner.

| Effekt | Typ | DPS | Dauer | Tick | Bonus | Stapel |
|--------|-----|-----|-------|------|-------|--------|
| **TOXIC** | DoT | 3.0 | 5s | 0.5s | — | 1 |
| **BURNING** | DoT | 5.0 | 3s | 0.5s | — | 1 |
| **FROZEN** | Debuff | 0 | 3s | — | +30% Schaden erhalten | 1 |
| **OVERCLOCKED** | Debuff | 0 | 10s | — | +25% Schaden dealt | 1 |
| **CORRUPTED** | Debuff | 0 | 4s | — | +15% Schaden | 3 |
| **BLEED** | DoT | 2.0 | 4s | 0.5s | — | 5 |
| **CONFUSED** | Debuff | 0 | 3s | — | Gegner greift Allies an | 1 |
| **SILENCED** | Debuff | — | 3s | — | Deaktiviert Fähigkeiten | 1 |
| **SLOWED** | Debuff | — | variabel | — | Speed-Reduktion | 1 |
| **WEAKENED** | Debuff | — | variabel | — | Schaden-Reduktion | 1 |
| **MARKED** | Tracker | — | — | — | Null +20% Schaden | 1 |

**Visuelles Feedback:**
- Jeder Status hat eine Tint-Farbe (TINT_COLORS Dict)
- Flimmerfrequenz zeigt Intensität (TINT_FREQ)
- Priorität bei mehreren gleichzeitigen Effekten (TINT_PRIORITY)

---

### 10. KAMPFSYSTEM & MECHANIKEN

#### 10.1 Schadens-Pipeline

```
EFFEKTIVER SCHADEN =
  base_damage
  × weapon_multiplier
  × char_damage_mult
  × (1.0 + crit_bonus if is_crit)
  − enemy_armor (nach Pierce-Reduktion)
```

**Crit-Roll:** `random() < crit_chance` → is_crit = true

**Soft Caps** (verhindert exponentielles Scaling):
| Stat | Cap | Exponent |
|------|-----|----------|
| Crit Chance | 50% | 0.5 |
| Attack Speed | +80% | 0.5 |
| Move Speed | +60% | 0.5 |
| Damage % | +150% | 0.5 |
| Armor | 40 flat | 0.7 |

#### 10.2 Spieler-Stats (CharacterStats)

Alle Stats werden durch CharacterStats (RefCounted) verwaltet:

| Stat | Beschreibung |
|------|-------------|
| HP / Max HP | Aktuelle und maximale Lebenspunkte |
| Move Speed | Effektiv = Speed − 300 (Basis) |
| Base Damage | Basis-Schaden vor Multiplikatoren |
| Crit Chance | Prozentsatz Crit-Chance |
| Crit Multiplier | Crit-Schaden-Multiplikator |
| Dodge Chance | Geprüft vor Armor |
| Armor | Flacher Schadensabzug |
| XP Mult | XP-Gewinn-Multiplikator |
| Magnet Mult | Pickup-Radius-Multiplikator |
| Projectile Count | Anzahl gleichzeitiger Projektile |
| Projectile Pierce | Wie viele Feinde ein Projektil durchdringt |
| Projectile Split | Ob Projektile splitten |
| Projectile Size Scale | Skalierung der Projektilgröße |

#### 10.3 Spieler-Zustände (State Machine)

| State | Auslöser | Verhalten |
|-------|---------|-----------|
| **Idle** | Kein Input | Steht, akzeptiert Dash/Attack |
| **Run** | WASD | Bewegt, Knockback additiv |
| **Dash** | Dash-Taste | 600px/s, 0.15s, 0.3s I-Frames, 0.8s Cooldown |
| **Attack** | Primary Fire | Waffe feuert, kurzer Animationslock |
| **Hurt** | Schaden erhalten | Kurzer Stun + Flash |
| **Dead** | HP ≤ 0 | GameState.DEAD, Death Screen |

#### 10.4 Dash

- **Geschwindigkeit:** 600 px/s
- **Dauer:** 0.15 Sekunden
- **Invulnerability Frames:** 0.3 Sekunden
- **Cooldown:** 0.8 Sekunden
- **Knockback:** Dash additiv zum bestehenden Knockback

#### 10.5 Knockback

Sowohl Spieler als auch Gegner haben ein Knockback-System:
- Wird bei Treffern als Vector2 appliziert
- Lerp gegen 0 über ~0.33 Sekunden (Schwellwert: 5px)
- Additiv zur Bewegungsgeschwindigkeit

#### 10.6 Gegner-KI-Typen

| Typ | ID | Verhalten |
|-----|----|-----------|
| Chase | 0 | Bewegt sich direkt auf Spieler zu |
| Ranged | 1 | Bleibt auf Distanz, schießt Projektile |
| Charge | 2 | Schneller Dash + Knockback, dann Pause |
| Spike/Suicide | 3 | Rennt auf Spieler, explodiert bei Kontakt |
| Support | 4 | Heilt/bufft Allies in Umkreis |
| Stationary | 5 | Bleibt still, greift in Reichweite an |

---

### 11. ARENEN & WELLEN-SYSTEM

#### 11.1 Arena-Typen (Wellen-Konfigurationen)

Das Spiel findet in einer einzigen physischen Arena pro Biom statt. Die "Raum-Typen" sind verschiedene Wellen-Konfigurationen innerhalb desselben Spielfelds:

| Typ | Welle | Beschreibung |
|-----|-------|-------------|
| **Standard-Welle** | 1–4, 6–9 | Gegner-Wellen: normaler Schwierigkeitsgrad + Loot |
| **Elite-Welle** | Selten (6–9) | Stärkere Gegner-Zusammensetzung, besserer Loot |
| **Shop-Einschub** | Gelegentlich | Keine Gegner — Upgrade-Kauf mit Scrap |
| **Event-Einschub** | Gelegentlich | Zufälliges Event (Fragebogen, Glücksrad, Teambuilding-Übung™) |
| **Ruhe-Einschub** | Selten | Keine Gegner — Heilen + freies Upgrade |
| **Mini-Boss** | Welle 5 | Stärkerer Elite-Gegner, garantiertes Upgrade |
| **Boss** | Welle 10 | Arena-Boss → Biom-Abschluss, Übergang zum nächsten Biom |

#### 11.2 Event-Beispiele

- **Fragebogen:** Beantworte 3 Fragen über MeatCorp™ Protokoll. Korrekte Antworten = Heal. Falsche = Schaden. Es gibt keine korrekten Antworten.
- **Glücksrad:** Spin für Random Upgrade, Debuff, oder Scrap. Das Rad kennt keine Moral.
- **Teambuilding-Übung™:** 60 Sekunden Arena-Modus mit Ally-Gegner. Wer zuletzt steht, bestimmt die Belohnung. Es gibt keine Allies.
- **MeatCorp™ Kreditangebot:** Nimm 2 Upgrades jetzt für +50% Schadensempfang 2 Räume lang. Das Formular hat 14 Seiten.

#### 11.3 Physikalische Arena-Grenzen

**Arena-Bounds:**
- Sichtbarer Spielbereich: ~980×490px (bei Zoom 2.2 auf 1920×1080)
- Wände: StaticBody2D mit Kollisions-Layer 1
- Spawn-Punkte: Außerhalb des Sichtfelds, innerhalb der Bounds

**Dekorations-System:**
Jede Arena hat einen `ArenaRoomDecorator` der Boden-Texturen, Möbel-Props und Environment-Details platziert. Der Decorator wird beim Biom-Wechsel gefreedet (nicht `visible=false`, da Physics-Kinder sonst weiterlaufen).

---

### 12. META-PROGRESSION

#### 12.1 NCPF — MeatCoins™

NCPF ist die persistente Währung. Sie überlebt den Tod. Sie überlebt alles außer dem Ende des Spiels.

**Verdienst-Formel:**
```
NCPF = (kills × 10) + (bosses × 50) + (level × 20) + time_bonus
```

**Gespeichert in:** `user://meta_progression.save` (Version 7, rückwärtskompatibel ab V1)
**Backup:** Automatisches Backup vor jedem Speichern

#### 12.2 Corporate Benefits Shop

Tabs:
- **Bonuses**: Permanente Run-Start-Boni
- **Waffen**: Neue Waffen in den Loot-Pool aufnehmen
- **Charaktere**: Charakter-Freischaltungen kaufen (Voraussetzungen trotzdem erforderlich)
- **Artefakte**: Permanente Start-Items
- **Uniques**: Unique Upgrades für den Loot-Pool freischalten

##### Bonus-Upgrades (Persistent)

| Upgrade | Kosten | Effekt | Max |
|---------|--------|--------|-----|
| HP Upgrade | 200 NCPF | +1 Max HP pro Run | 5× |
| Speed Upgrade | 150 NCPF | +5% Move Speed | 3× |
| Attack Speed | 200 NCPF | +5% Attack Speed | 3× |
| Luck Upgrade | 250 NCPF | +10% Luck | 3× |
| AOE Upgrade | 200 NCPF | +10% AoE-Radius | 3× |
| Damage Upgrade | 250 NCPF | +5% Schaden | 3× |
| XP Upgrade | 150 NCPF | +10% XP | 3× |
| Start-Upgrade | 400 NCPF | 1 gratis Upgrade zu Runbeginn | 1× |
| Reroll-Unlock | 300 NCPF | Schaltet Reroll-Button frei | 1× |

##### Artefakte (Run-Start-Items)

| Artefakt | Kosten | Effekt |
|----------|--------|--------|
| **Notfallkoffer** | 300 NCPF | +25 Max HP |
| **Sicherheitsausweis** | 350 NCPF | +7 Armor |
| **Überstunden-Chip** | 450 NCPF | +7% Attack Speed + Move Speed |
| **Magnet-Implantat** | 500 NCPF | +50% Pickup-Radius |

#### 12.3 Charakter-Freischaltungen

| Charakter | Voraussetzung |
|-----------|--------------|
| Unit-404 | 3 Bosse getötet (Lifetime) |
| Dr. Fleisch | 20 einzigartige Upgrades gesammelt (Lifetime) |
| Ingrid | 50 Ally-Kills (Lifetime) |
| Kosta | 5 Runs abgeschlossen |
| Sabine | 5 Bosse getötet (Lifetime) |
| Carmen | Geheimen Raum besucht |
| Jürgen | 15 Event-Räume abgeschlossen |
| Null | Mit allen 9 anderen Charakteren gewonnen |

#### 12.4 Highscores & Lifetime-Tracking

**Pro-Run-Best:**
- Kills, Level, Run-Zeit, Schaden, Endlose Wellen

**Lifetime:**
- Total Kills, Total Bosse, Total Spielzeit (Sekunden)
- Ally-Kills, Event-Räume, Secret-Room-Besuche
- Chars mit denen gewonnen wurde
- Unique-Upgrade-IDs gesammelt

---

### 13. ACHIEVEMENTS

28 Achievements total. Steam-Integration via SteamManager (GodotSteam).

#### Kill-basiert

| Achievement | Bedingung | Flavor |
|-------------|-----------|--------|
| **Erster Arbeitstag** | Erster Kill | *"Das erste Mal ist immer unvergesslich."* |
| **Büro-Aufstand** | 100 Kills in einem Run | *"Die Produktivität steigt."* |
| **Massenentlassung** | 500 Kills in einem Run | *"HR ist überfordert."* |
| **Betriebsklima** | 5.000 Kills (Lifetime) | *"Ausgezeichnete Mitarbeiterbewertung."* |
| **Volkszorn** | 20.000 Kills (Lifetime) | *"MeatCorp™ bittet um Deeskalation."* |

#### Boss-basiert

| Achievement | Bedingung |
|-------------|-----------|
| **Vorstellungsgespräch** | Erster Boss |
| **Mittleres Management** | 5 Bosse (Lifetime) |
| **Reorganisation** | 15 Bosse (Lifetime) |

#### Run-basiert

| Achievement | Bedingung |
|-------------|-----------|
| **Erster Überstunden-Tag** | 1 Run abgeschlossen |
| **Stammarbeiter** | 5 Runs abgeschlossen |
| **Lebensarbeiter** | 25 Runs |
| **40 Jahre Treu** | 40 Runs |

#### Charakter-basiert

| Achievement | Bedingung |
|-------------|-----------|
| **Vielseiter** | Mit 3 verschiedenen Chars gewonnen |
| **HR-Albtraum** | Mit allen 10 Chars gewonnen |
| **Systemfehler** | Null freigeschaltet |

#### Level & Upgrade

| Achievement | Bedingung |
|-------------|-----------|
| **Aufstieg** | Level 10 erreicht |
| **Beförderung** | Level 20 erreicht |
| **Upgrade-Junkie** | 20 einzigartige Upgrades gesammelt |
| **Upgrade-Sucht** | 50 einzigartige Upgrades |

#### Meta

| Achievement | Bedingung |
|-------------|-----------|
| **Investition** | 5 Meta-Upgrades im Shop gekauft |
| **Komplettausstattung** | Alle 4 Artefakte freigeschaltet |

#### Spezial

| Achievement | Bedingung |
|-------------|-----------|
| **Combo-Wahnsinn** | ×10 Combo |
| **Combo-Gott** | ×25 Combo |
| **Büro-Diplomat** | 10 Event-Räume |
| **Vollzeit-Rebell** | MeatCorp™ Angebot ablehnen |
| **Delegationsmeister** | 50 Ally-Kills (Lifetime) |
| **Überstunden-König** | 10 Stunden Spielzeit |
| **Wieselflink** | Run in <25 Minuten abschließen |
| **Geheimakte** | Geheimen Raum betreten |
| **Unberührt** | Arena ohne Schaden abschließen |

---

### 14. UI & UX

#### 14.1 Haupt-Menü

- **SPIELEN** → Character Select
- **ARENA** → Endlosmodus-Selector
- **SHOP** → Corporate Benefits (Meta-Shop)
- **OPTIONEN** → Einstellungen
- **CREDITS**
- **BEENDEN**

Zeigt Best-Run-Panel (ausgeblendet ohne bisherige Runs).

#### 14.2 Character Select

- 10 Charakter-Karten mit Portrait, Stats, Passive-Beschreibung
- Flavor Text für freigeschaltete Chars (JetBrains 8pt, amber `Color(0.72, 0.62, 0.32)`)
- A/D oder Pfeiltasten Navigation
- Gamepad-Rumble bei Auswahl
- Gesperrte Chars zeigen Unlock-Voraussetzung

#### 14.3 In-Game HUD

| Element | Position | Beschreibung |
|---------|---------|-------------|
| **HP-Bar** | Oben Links | Grüne Füllung, Prozentsatz |
| **Wave-Counter** | Oben Mitte | Aktuelle Wellennummer (1–10) |
| **Kill-Counter** | Oben Mitte | Kills dieses Runs |
| **Timer** | Oben Rechts | Vergangene Zeit |
| **Combo-Counter** | Mitte Rechts | Hit-Streak-Multiplikator |
| **XP-Bar** | Unten | Fortschritt zum nächsten Level |
| **Level** | Unten | Aktuelles Level |
| **Boss-HP-Bar** | Oben | Erscheint nur bei Boss-Begegnung |

**HP-Bar Farben:**
- Normal (>60%): `Color(0.85, 0.15, 0.1)`
- Warnung (31–60%): `Color(0.95, 0.5, 0.1)`
- Kritisch (≤30%): `Color(1.0, 0.2, 0.05)`

#### 14.4 Upgrade-Auswahl

- 3 Karten (erweiterbar via Upgrades)
- Rarity-farbkodiert, Flavor Text
- **Recycle**: Waffe → Upgrade konvertieren
- **Reroll-Button** (wenn freigeschaltet + Scrap vorhanden)
- Unique-Karten: Cyan mit Glitch-Framing

#### 14.5 Death Screen

- Titel: *"ELIMINIERT"*
- Stats: Kills, Level, Zeit, Schaden
- NCPF-Gewinn angezeigt
- Retry / Hauptmenü

#### 14.6 Victory Screen

- Titel: *"DURCHBRUCH"*
- Run-Stats + Records
- Coin-Belohnung
- Nächste Arena / Hauptmenü

#### 14.7 Pause-Menü

Extrahiert als eigene Szene (`scenes/ui/pause_menu.tscn`), instanziert in allen 4 Game-Scenes.

- Fortsetzen
- Optionen
- Neustart
- Zum Hauptmenü
- Beenden

Zeigt: Zeit / Kills / Level aus RunManager.

#### 14.8 Optionen-Menü

**Sound-Tab:** Master / Musik / SFX-Lautstärke, Next Track
**Anzeige-Tab:** Auflösung, Vollbild, VSync, Bildschirm-Shake-Intensität
**Gameplay-Tab:** Schwierigkeit, Gore-Modus (Aus/Klassisch/An), Farbenblind-Modus
**Gamepad-Tab:** Deadzone, Ziel-Deadzone, Rumble, Vibrationsstärke
**Sprache:** Deutsch / Englisch
**Tastenbelegung:** Neumappbar (Bewegen, Schießen, Dash, Pause, Interagieren)

---

### 15. AUDIO & ATMOSPHÄRE

#### 15.1 Audio-Busse

| Bus | Lautstärke | Routing |
|-----|-----------|---------|
| **Master** | -6 dB | — |
| **Music** | -6 dB | → Master |
| **SFX** | 0 dB | → Master |
| **UI** | konfigurierbar | → Master |

#### 15.2 Music Manager

- Biom-spezifische Tracks während Arenen
- Fade-In/Out bei Transitionen (Kill-Pending-Tweens bei neuem Fade)
- "Next Track"-Button in Optionen zum manuellen Wechsel
- PROCESS_MODE_ALWAYS — läuft auch bei Pause weiter

#### 15.3 SFX

- `SFX`-Autoload für Einzel-Sound-Effekte
- `SfxConnector` für externe Integrationen
- Bus-Routing zu SFX-Kanal
- Volumen-Skalierung pro Schwierigkeitsgrad
- Gegner-Todesgeräusche nach Kategorie: HUMAN / ROBOT / MIX

#### 15.4 Visueller Stil

- **Palette:** Neon-Amber auf Dark. Terminal-Aesthetic.
- **Font:** JetBrains Mono (Flavor Text), Iceland (UI-Labels)
- **Pixel Art:** 32×32 Basis, NEAREST-Filterung (kein Bleeding)
- **Shader:** Ground Smoke (FBM-Noise, 5 Octaves), Status-Tints, Impact VFX
- **Screen Shake:** `ScreenShakeSystem` Autoload — bei Schaden und Explosionen

---

### 16. LOKALISIERUNG

#### 16.1 Unterstützte Sprachen

- **Deutsch (de)** — Primärsprache
- **Englisch (en)** — Vollständige Übersetzung

#### 16.2 Loc-System

`Loc.gd` ist ein Autoload-Singleton mit 254+ String-Keys.

```gdscript
Loc.t("KEY")  # Gibt String in aktueller Sprache zurück
```

Bei Sprachwechsel: `EventBus.language_changed` → alle UI-Elemente refreshen sich.

#### 16.3 Key-Kategorien

| Prefix | Inhalt |
|--------|--------|
| `MENU_*` | Hauptmenü-Beschriftungen |
| `OPT_*` | Optionen-Menü |
| `HUD_*` | In-Game HUD |
| `VIC_*` | Victory Screen |
| `DEATH_*` | Death Screen |
| `CHAR_*` | Charakter-Namen und Beschreibungen |
| `PASSIVE_*` | Passive-Fähigkeits-Beschreibungen |
| `SHOP_*` | Shop-UI |
| `ACHIEVEMENT_*` | Achievement-Titel und Beschreibungen |
| `NPC_*` | NPC-Dialoge |

**Beispiel:**
```gdscript
"PASSIVE_BEAMTEN_MENTALITAET": {
  "de": "Nach 5s Stillstand: +20% Armor, +10% DMG. Kein Dash.",
  "en": "After 5s standing still: +20% Armor, +10% DMG. No Dash."
}
```

**Pflicht:** Jede neue UI-Zeichenkette muss über `Loc.t()` laufen. Keine hardcodierten Strings.

---

### 17. TECHNISCHE ARCHITEKTUR

#### 17.1 Tech-Stack

| Komponente | Technologie |
|------------|-------------|
| Engine | Godot 4.6 |
| Sprache | GDScript |
| Physics | CharacterBody2D (2D Jolt) |
| Renderer | GL Compatibility (GLES3) |
| Auflösung | 1920×1080 (Canvas Stretch, Expand) |
| Steam | GodotSteam (optional) |
| Tests | GDScript Test Agent (Addon) |

#### 17.2 Autoload-Singletons

| Singleton | Aufgabe |
|-----------|---------|
| `EventBus` | Zentraler Signal-Hub |
| `SettingsManager` | Lautstärke, Sprache, Schwierigkeit, Controls |
| `Loc` | Lokalisierungsstrings |
| `GameManager` | Spielzustand (MAIN_MENU, RUN_ACTIVE, etc.) |
| `RunManager` | Per-Run-Zustand (Kills, Arenen, Sequenz) |
| `MetaProgression` | NCPF, Unlocks, Artefakte, Highscores (persistent) |
| `SFX` | Sound-Effekte |
| `SfxConnector` | Externe SFX-Integrationen |
| `MusicManager` | Hintergrundmusik |
| `UITheme` | Farb-/Font-Theming |
| `ScreenShakeSystem` | Kamera-Shake |
| `GamepadManager` | Gamepad-Input + Rumble |
| `Achievements` | Achievement-Tracking |
| `SteamManager` | Steam-API-Abstraktion |

#### 17.3 Komponenten-Pattern

- **HealthComponent**: HP-Tracking, Tod-Signal
- **Hurtbox**: Empfängt Treffer-Signale (Schaden, Knockback)
- **StatusEffectComponent**: Verwaltet Debuffs (Poison, Burn, Freeze, etc.)
- **WeaponManager**: Hält Spieler-Waffen, Setup + Feuern
- **UpgradeManager**: Tracked gesammelte Upgrades, appliziert Stats + Effekte

#### 17.4 State-Machine-Pattern

Verwendet für Charakter- und Gegner-Zustände.

**Basis:** `State` (base class) → `StateMachine` (controller)

Charakter: `Idle → Run → Dash → Attack → Hurt → Dead`
Gegner: `Idle → Chase → Attack → Dead`
Bosse: `Boss-Idle → Attack → Phase2 → Dead`

#### 17.5 EventBus-Signale (Vollständig)

##### Run & Room
- `run_started()` / `run_ended(stats: Dictionary)`
- `room_entered(room_index, room_type)` / `room_cleared()`
- `upgrade_choice_offered(choices)` / `weapon_choice_offered(weapons)`

##### Player
- `player_damaged(amount, source)` / `player_healed(amount)` / `player_died()`
- `player_stats_changed(stats_dict)` / `player_dashed()`

##### Combat & Loot
- `enemy_killed(enemy, position)` / `enemy_spawned(enemy)` / `enemy_damaged(enemy, damage)`
- `damage_dealt(amount, position, is_crit)`
- `upgrade_collected(upgrade_data)` / `weapon_fired(weapon, direction)` / `weapon_acquired(weapon_data)`

##### Economy
- `scrap_gained(amount)` / `meat_coins_earned(amount)` / `meta_upgrade_purchased(upgrade_id)`

##### XP / Level
- `xp_gem_collected(value)` / `xp_changed(current, to_next, level)` / `player_leveled_up(new_level)`

##### Boss
- `boss_spawned(boss, max_hp, name)` / `boss_hp_changed(current, max)` / `boss_died()`

##### Unlock & Achievement
- `character_unlocked(char_id)` / `achievement_unlocked(id, title)`
- `ally_enemy_killed()` / `secret_room_entered()`

##### Meta
- `pause_toggled(is_paused)` / `language_changed()`

#### 17.6 Physik-Layer

| Layer | Inhalt |
|-------|--------|
| 1 | World (Terrain, Wände) |
| 2 | PlayerBody |
| 3 | EnemyBody |
| 4 | PlayerHurtbox |
| 5 | EnemyHurtbox |
| 6 | PlayerHitbox |
| 7 | EnemyHitbox |

#### 17.7 Datenpersistenz

**Speicherpfad:** `user://meta_progression.save`
**Format:** ConfigFile (Godot)
**Version:** 7 (rückwärtskompatibel ab V1)
**Sektionen:**
- `[save]`: Version
- `[meta]`: Coins, gekaufte Upgrades, Runs
- `[highscores]`: Best-Kills, Best-Level, Best-Zeit, Best-Schaden, Best-Endlos-Wellen
- `[lifetime]`: Total Kills, Bosse, Spielzeit, Ally-Kills, Event-Räume, Chars-Won-With
- `[artefakte]`: Artefakt-Besitz
- `[achievements]`: Freigeschaltete Achievement-IDs
- `[uniques]`: Freigeschaltete Unique-Upgrade-IDs

---

### 18. BEKANNTE BUGS & OFFENE PUNKTE

#### 18.1 Kritische Bugs

| Bug | Datei | Beschreibung |
|-----|-------|-------------|
| Ground Smoke zeichnet weißes Rect | `ground_smoke.gd` | Script ist Stub-Code. Zeichnet `Color.WHITE` statt Shader. Fix: TextureRect mit `ground_smoke.gdshader` als Material |
| Pager Bombe damage_dealt am falschen Ort | `pager_bombe_weapon.gd` | Emit beim Abfeuern statt beim Einschlag — Damage Numbers erscheinen an der Waffe |

#### 18.2 Offene Punkte (Medium)

| Issue | Beschreibung |
|-------|-------------|
| Campaign-Timer | `main.gd` ruft `set_timer()` nie auf — HUD-Timer bleibt bei "00:00" |
| Death Screen ohne Counter-Animation | Victory hat Countern, Death Screen nicht |
| Doppelter Run-Start-Button | `_on_new_run_pressed()` und `_on_char_select_pressed()` navigieren zur selben Szene |
| Boss-HP-Bar Hardcoded | `max_value = 225.0` in `hud_controller.gd:362` |

#### 18.3 Technische Schulden

| Issue | Status | Beschreibung |
|-------|--------|-------------|
| `main.gd` ↔ `arena_main.gd` Duplikation | **offen** | ~80 Zeilen identischer Code (ALL_WEAPON_DATA, _offer_weapon_choice, etc.) |
| Altes Character Select | **erledigt** 2026-03-22 | `scenes/ui/character_select.tscn` (v1) + `character_select_controller.gd` + `test_character_select.gd` geloescht. Aktive Version: `character_select_new.tscn`. |
| BOSS_WAVE_COUNTS | **erledigt** 2026-03-22 | `[1,1,2]` + neues `BOSS_WAVE_HP_MULT: [1.0, 1.5, 1.0]`. Welle 2 spawnt 1 Boss mit +50% HP. |

#### 18.4 Geplante Features (Backlog)

| Feature | Beschreibung |
|---------|-------------|
| **Endless Mode** | Wellen mit skalierendem Schwierigkeitsgrad |
| **Biom 4 — Recycling-Anlage** | Endgame-Dungeon, finaler Schauplatz |
| **Branching Map** | Visuelle Node-basierte Progression mit Wegauswahl |
| **Ally-System** | Deploybare Drohnen, Ingrid-Synergie |
| **Kosmetische Skins** | Charakter-Skins im Meta-Shop |
| **Daily Challenges** | Leaderboards, tägliche modifizierte Runs |
| **Upgrade-History in Pause** | Was wurde bisher gesammelt? |
| **Wellen-Progress-Bar** | Wellen-Fortschritt der aktuellen Arena im HUD sichtbar machen |

---

### APPENDIX A: BALANCE-KONSTANTEN

```
DASH_SPEED          = 600.0 px/s
DASH_DURATION       = 0.15s
DASH_COOLDOWN       = 0.8s
DASH_IFRAMES        = 0.3s

CRIT_CHANCE_CAP     = 0.50
ATTACK_SPEED_CAP    = 0.80
MOVE_SPEED_CAP      = +60% (relativ zu 300 Basis)
DAMAGE_CAP          = +150%
ARMOR_CAP           = 40.0

MINIBOSS_INTERVAL   = Welle 5
BOSS_INTERVAL       = Welle 10

SCRAP_PER_KILL      = 1–3 (random)
XP_GEM_SMALL_ENEMIES  = 1–2 SMALL
XP_GEM_MEDIUM         = 2–3 SMALL + 1 MEDIUM
XP_GEM_BOSS           = 5 SMALL + 3 MEDIUM + 1 LARGE

HP_BAR_WIDTH        = 24px
HP_BAR_HEIGHT       = 3px
HP_BAR_OFFSET_Y     = -18px
```

---

### APPENDIX B: DATEI-STRUKTUR

```
meat-machine-cycle/
├── project.godot               (Godot-Projektkonfiguration)
├── scenes/
│   ├── characters/             (10 .tscn Spieler-Prefabs)
│   ├── weapons/                (Projektil-Prefabs)
│   ├── enemies/                (Gegner-Instanz-Szenen)
│   ├── ui/                     (Menü/HUD-Szenen)
│   │   ├── title_screen.tscn   (Einstiegsszene)
│   │   ├── character_select_new.tscn
│   │   ├── pause_menu.tscn
│   │   └── ...
│   ├── vfx/                    (Death Particles, Impacts, Splatters)
│   ├── pickups/                (XP-Gems, Health-Pickups)
│   └── rooms/                  (Arena-Layouts, Event-Räume)
├── scripts/
│   ├── core/                   (EventBus, GameManager, RunManager, MetaProgression,
│   │                            SettingsManager, Loc, SteamManager, Achievements)
│   ├── characters/             (CharacterController, CharacterStats, States)
│   ├── enemies/                (EnemyBase, AI Behaviors, States, Bosse)
│   ├── weapons/                (WeaponBase, WeaponManager, Projectile, alle Weapon-Scripts)
│   ├── upgrades/               (UpgradeManager, UpgradeEffectBase, alle Unique-Effects)
│   ├── systems/                (DamageCalculator, ScreenShakeSystem)
│   ├── components/             (HealthComponent, Hurtbox, Hitbox, StatusEffectComponent)
│   └── ui/                     (HUDController, MainMenuController, DeathScreen, etc.)
├── resources/
│   ├── characters/             (10 .tres CharacterData-Ressourcen)
│   ├── weapons/                (63+ .tres WeaponData-Ressourcen)
│   ├── enemies/                (20+ .tres EnemyData-Ressourcen)
│   ├── status_effects/         (12 .tres StatusEffectData-Ressourcen)
│   └── upgrades/               (Upgrade-Definitionen in upgrade_manager.gd)
├── assets/
│   ├── characters/             (Spritesheets)
│   ├── weapons/                (Waffen-Sprites/Icons)
│   ├── enemies/                (Gegner-Sprites)
│   ├── ui/                     (UI-Texturen, Fonts)
│   └── sfx/                    (Audio-Dateien)
├── docs/                       (Dokumentation)
├── .claude/                    (Dieses Kompendium + Code-Reviews + Handovers)
└── addons/
    └── gdscript_test_agent/    (Test-Framework)
```

---

*Dieses Dokument wurde generiert am 2026-03-22 aus dem vollständigen MMC-Codebase.*
*Alle Werte und Beschreibungen entsprechen dem Stand des aktuellen Builds.*

*— Forge, Master Developer*

> *"MeatCorp™ übernimmt keine Verantwortung für Fehler in diesem Dokument. Für Korrekturen bitte Formular 12b ausfüllen. Zweifach. Mit Stempel."*

### MEAT MACHINE CYCLE — New Enemies (Expansion Pack)

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/new_enemies.md`

</details>

> **Source:** Consolidated from 'Pixel Art Prompter' and Sliced Assets (Serverroom, Kantine, CEO-Floor).  
> **Style:** Corporate Satire / Meat-Cyberpunk.  
> **Status:** Draft for Implementation.

---

#### 1. Serverroom — The Stacks (Biom 2)

*Setting: Deep within the cooling fans and cable-mess of MeatCorp™'s mainframe. Data is blood, and the server is hungry.*

##### 💾 Bit-Siphon
- **Sprite:** `Enemies1_grid_01.png`
- **Typ:** Ranged / Energy Drainer
- **Attacke Typ:** Tracking Beam
- **HP:** 45  
- **DMG:** 10 (per sec) + 10% Energy Drain  
- **Speed:** 110 px/s  
- **Special:** **Data Leech** — Every hit restores 2 HP to the Siphon and reduces player attack speed by 5% for 3s (stacks).

##### 💣 Logic-Bomb
- **Sprite:** `Enemies1_grid_02.png`
- **Typ:** Suicide / AoE
- **Attacke Typ:** Self-Destruct
- **HP:** 35  
- **DMG:** 45 (AoE)  
- **Speed:** 150 px/s  
- **Special:** **Segment Fault** — Leaves a high-voltage glitch zone for 4s that applies the "Corrupted" status.

##### 👻 Data-Wraith
- **Sprite:** `Enemies1_grid_03.png`
- **Typ:** Stealth / Assassin
- **Attacke Typ:** Melee Dash
- **HP:** 40  
- **DMG:** 18  
- **Speed:** 140 px/s  
- **Special:** **Ghost Protocol** — Becomes semi-transparent every 5s for 2s, ignoring the first hit received during this time.

##### 🐕 Packet-Sniffer
- **Sprite:** `Enemies1_grid_04.png`
- **Typ:** Ranged / Tracking
- **Attacke Typ:** Homing Projectile
- **HP:** 50  
- **DMG:** 12  
- **Speed:** 100 px/s  
- **Special:** **Deep Scan** — Projectiles reveal player position through walls for other enemies for 5s.

##### 🛡️ I/O Warden
- **Sprite:** `Enemies1_grid_05.png`
- **Typ:** Tank / Barrier
- **Attacke Typ:** Shield Bash
- **HP:** 90  
- **DMG:** 15  
- **Speed:** 60 px/s  
- **Special:** **Firewall Shield** — Frontal immunity to projectiles; reflects 20% of laser damage.

##### 🏴‍☠️ Bus-Pirate
- **Sprite:** `Enemies1_grid_06.png`
- **Typ:** Melee / Rusher
- **Attacke Typ:** Rapid Swings
- **HP:** 55  
- **DMG:** 8 (fast)  
- **Speed:** 130 px/s  
- **Special:** **Hijack** — Steals 5 Scrap from the player on the first successful hit (returned on death).

##### 📦 Stack-Overflow
- **Sprite:** `Enemies1_grid_07.png`
- **Typ:** Area Denial / Heavy
- **Attacke Typ:** Vertical Slam
- **HP:** 120  
- **DMG:** 25  
- **Speed:** 70 px/s  
- **Special:** **Memory Leak** — Slams the ground, releasing 4 projectiles in cardinal directions that leave slow-puddles.

##### 🧹 Garbage-Collector
- **Sprite:** `Enemies1_grid_08.png`
- **Typ:** Support / Scavenger
- **Attacke Typ:** Vacuum Pull
- **HP:** 65  
- **DMG:** 5  
- **Speed:** 90 px/s  
- **Special:** **Recycle** — Consumes nearby dead "Bit-Siphons" or "Logic-Bombs" to restore 20 HP and gain a temporary Damage-Buff.

##### 🔧 Kernel-Crasher
- **Sprite:** `Enemies1_grid_09.png`
- **Typ:** Heavy / Breaker
- **Attacke Typ:** Hammer Strike
- **HP:** 150  
- **DMG:** 35  
- **Speed:** 50 px/s  
- **Special:** **Hard Reset** — Strikes apply a brief 0.5s Silence, preventing player ability use.

---

#### 2. Kantine — The Processing Plant (Biom 1.5)

*Setting: Where the meat meets the machine. The food is questionable, the service is lethal.*

##### 🥩 Meat-Grinder Mk.I
- **Sprite:** `Kantine_Enemies_2_grid_01.png`
- **Typ:** Melee / Shredder
- **Attacke Typ:** Spinning Blades
- **HP:** 55  
- **DMG:** 12 (AoE)  
- **Speed:** 95 px/s  
- **Special:** **Visceral Spray** — Releases toxic meat-spray in a small radius when taking damage.

##### 🔪 Slicer-Drone
- **Sprite:** `Kantine_Enemies_2_grid_02.png`
- **Typ:** Ranged / Projectile
- **Attacke Typ:** Blade Throw
- **HP:** 35  
- **DMG:** 15  
- **Speed:** 125 px/s  
- **Special:** **Gordon's Fury** — Every 3rd blade is "Hot and Sharp," applying the "Burning" status.

##### 🥛 Nutrient-Enforcer
- **Sprite:** `Kantine_Enemies_2_grid_03.png`
- **Typ:** Support / Buffer
- **Attacke Typ:** Syringe Poke
- **HP:** 40  
- **DMG:** 6  
- **Speed:** 115 px/s  
- **Special:** **Mandatory Supplement** — Injects nearby allies with a stimulant, increasing their Speed by 20% for 5s.

##### 🧼 Dish-Washer (Lethal)
- **Sprite:** `Kantine_Enemies_2_grid_04.png`
- **Typ:** Area Denial
- **Attacke Typ:** Soap Splash / Steam
- **HP:** 75  
- **DMG:** 8 (DoT)  
- **Speed:** 80 px/s  
- **Special:** **Slippery Floor** — Leaves a detergent trail that increases player slide/reduces friction.

##### 👨‍🍳 Chef-Automaton
- **Sprite:** `Kantine_Enemies_2_grid_05.png`
- **Typ:** Heavy / Boss-lite
- **Attacke Typ:** Cleaver Throw / Slam
- **HP:** 200  
- **DMG:** 25  
- **Speed:** 85 px/s  
- **Special:** **Health Inspection** — Marks the player; marked player takes +15% damage from all Kantine enemies.

##### 🪳 Pest-Control Bot
- **Sprite:** `Kantine_Enemies_2_grid_06.png`
- **Typ:** Ranged / Toxic
- **Attacke Typ:** Gas Cloud
- **HP:** 45  
- **DMG:** 10 (DoT)  
- **Speed:** 105 px/s  
- **Special:** **Fumigation** — Releases a toxic cloud on death that lasts 6s.

##### ❄️ Freezer-Ghost
- **Sprite:** `Kantine_Enemies_2_grid_07.png`
- **Typ:** CC / Ranged
- **Attacke Typ:** Frost Bolt
- **HP:** 50  
- **DMG:** 12  
- **Speed:** 90 px/s  
- **Special:** **Deep Freeze** — Consecutive hits on the same player slow them down to a total freeze (Frozen status) for 1s.

##### 🍞 Microwave-Mimic
- **Sprite:** `Kantine_Enemies_2_grid_08.png`
- **Typ:** Ambush
- **Attacke Typ:** Surprise Bite / Radiation
- **HP:** 60  
- **DMG:** 20  
- **Speed:** 110 px/s (only when active)  
- **Special:** **BING!** — Stays dormant as a prop until the player comes close; then explodes with a radiation burst.

##### 🥤 Vending-Machine-Vanguard
- **Sprite:** `Kantine_Enemies_2_grid_09.png`
- **Typ:** Tank / Ranged
- **Attacke Typ:** Can Cannon
- **HP:** 120  
- **DMG:** 18  
- **Speed:** 50 px/s  
- **Special:** **Coin-Op Defense** — Gains 5 Armor for every 50 HP lost as it reinforces its chassis.

##### 🍱 Bento-Box Bot
- **Sprite:** `Kantine_Enemies_3_grid_01.png`
- **Typ:** Hybrid / Swarm
- **Attacke Typ:** Multiple small projectiles
- **HP:** 45  
- **DMG:** 4 (per projectile)  
- **Speed:** 110 px/s  
- **Special:** **Multi-Lunch** — Splits into 3 smaller "Snack-Bots" upon death (10 HP each).

##### 💨 Steam-Vent Specter
- **Sprite:** `Kantine_Enemies_3_grid_02.png`
- **Typ:** Ambush / CC
- **Attacke Typ:** Heat Wave
- **HP:** 55  
- **DMG:** 8 (AoE)  
- **Speed:** 150 px/s (only in steam)  
- **Special:** **Scaldhaz** — Makes the player "Overheated" for 3s, doubling dash cooldown.

##### 🍴 Fork-Fiend
- **Sprite:** `Kantine_Enemies_3_grid_03.png`
- **Typ:** Melee / Piercing
- **Attacke Typ:** Multi-Prong Stab
- **HP:** 40  
- **DMG:** 14  
- **Speed:** 140 px/s  
- **Special:** **Pronged Threat** — Every hit reduces player Armor by 2 (stays until room clear).

##### 🥄 Spoon-Striker
- **Sprite:** `Kantine_Enemies_3_grid_04.png`
- **Typ:** Melee / Heavy
- **Attacke Typ:** Scoop/Slam
- **HP:** 65  
- **DMG:** 22  
- **Speed:** 90 px/s  
- **Special:** **Scoop-up** — Short-range stun (0.4s) on horizontal slams as it "lifts" the player.

##### 🥫 Condiment-Crusader
- **Sprite:** `Kantine_Enemies_3_grid_05.png`
- **Typ:** Support / Debuffer
- **Attacke Typ:** Mustard Spray
- **HP:** 50  
- **DMG:** 5  
- **Speed:** 105 px/s  
- **Special:** **Too Spicy** — Sprays a blinding yellow liquid; reduces player sight range/light for 4s.

##### 🧻 Napkin-Nimble
- **Sprite:** `Kantine_Enemies_3_grid_06.png`
- **Typ:** Evasive / Ranged
- **Attacke Typ:** Paper Cut (Fast)
- **HP:** 30  
- **DMG:** 10  
- **Speed:** 160 px/s  
- **Special:** **Paper Trail** — Every dash leaves a 0.5s trail that blocks projectiles.

##### 📤 Dumbwaiter-Drone
- **Sprite:** `Kantine_Enemies_3_grid_07.png`
- **Typ:** Summoner
- **Attacke Typ:** Delivery Box (Heavy)
- **HP:** 80  
- **DMG:** 15  
- **Speed:** 100 px/s  
- **Special:** **Prime Service** — Spawns one "Cubicle Drone" every 10s (max 2).

##### 🥗 Salad-Tosser (Hazing)
- **Sprite:** `Kantine_Enemies_3_grid_08.png`
- **Typ:** Fast / Ranged
- **Attacke Typ:** Leaf Projectiles
- **HP:** 35  
- **DMG:** 10  
- **Speed:** 140 px/s  
- **Special:** **Dietary Supplement** — Hits have a 20% chance to reduce player damage by 5% for 4s.

##### 🤡 Kitchen-Mascot (Corrupted)
- **Sprite:** `Kantine_Enemies_3_grid_09.png`
- **Typ:** Heavy / Chaos
- **Attacke Typ:** Happy Meal Bomb
- **HP:** 180  
- **DMG:** 30  
- **Speed:** 80 px/s  
- **Special:** **Joyless Consumerism** — Laughs maniacally, pulsing a Glitch-zone that swaps WASD controls for 1s.

---

#### 3. CEO-Floor — The Penthouse (Biom 3)

*Setting: Golden halls, marble floors, and the smell of expensive printer ink and desperation. Only the elite (and their killers) survive here.*

##### 💼 Executive-Assistant (Combat Mod)
- **Sprite:** `CEO_Enemies1_grid_01.png`
- **Typ:** Ranged / Precise
- **Attacke Typ:** Laser Pointer / Briefcase Gun
- **HP:** 85  
- **DMG:** 22  
- **Speed:** 130 px/s  
- **Special:** **Priority Task** — Fires a high-precision beam that ignores the first 10 points of player Armor.

##### 📊 Portfolio-Protector
- **Sprite:** `CEO_Enemies1_grid_02.png`
- **Typ:** Shield / Support
- **Attacke Typ:** Shield Charge
- **HP:** 140  
- **DMG:** 18  
- **Speed:** 80 px/s  
- **Special:** **Asset Allocation** — Can link to a nearby ally, sharing 50% of the damage they take.

##### 👁️ Shareholder-Sentinel
- **Sprite:** `CEO_Enemies1_grid_03.png`
- **Typ:** Ranged / Surveillance
- **Attacke Typ:** Orbital Strike (Mini)
- **HP:** 70  
- **DMG:** 30  
- **Speed:** 100 px/s  
- **Special:** **Dividend Cut** — Its attacks reduce the player's Scrap-Gain by 50% for 10s on hit.

##### ⚖️ HR-Inquisitor
- **Sprite:** `CEO_Enemies1_grid_04.png`
- **Typ:** CC / Debuffer
- **Attacke Typ:** Stun Gavel / Paper Torrent
- **HP:** 95  
- **DMG:** 15  
- **Speed:** 110 px/s  
- **Special:** **Compliance Violation** — Hits apply a "Suspension" effect, reducing player Move Speed by -30% for 3s.

##### 🚁 Luxury-Drone
- **Sprite:** `CEO_Enemies1_grid_05.png`
- **Typ:** Fast / Ranged
- **Attacke Typ:** Champagne Corks (High Speed)
- **HP:** 60  
- **DMG:** 12  
- **Speed:** 180 px/s  
- **Special:** **Golden Parachute** — On death, drops a temporary "Gold" bubble that gives +10% Crit Chance for 5s.

##### 💂 CEO-Bodyguard
- **Sprite:** `CEO_Enemies1_grid_06.png`
- **Typ:** Elite Melee
- **Attacke Typ:** Power-Fist / Guard
- **HP:** 250  
- **DMG:** 40  
- **Speed:** 120 px/s  
- **Special:** **Vested Interest** — Goes into a rage state (Speed +50%) when it drops below 50% HP.

##### 👔 Profit-Prophet
- **Sprite:** `CEO_Enemies1_grid_07.png`
- **Typ:** Support / Buffer
- **Attacke Typ:** Motivational Shout (AoE)
- **HP:** 80  
- **DMG:** 5  
- **Speed:** 100 px/s  
- **Special:** **Quarterly Growth** — Heals all nearby allies for 5 HP/s for 4s (Cooldown: 12s).

##### 🤖 Legal-Dept. Droid
- **Sprite:** `CEO_Enemies1_grid_08.png`
- **Typ:** Ranged / Homing
- **Attacke Typ:** Red Tape (Binding)
- **HP:** 75  
- **DMG:** 10  
- **Speed:** 115 px/s  
- **Special:** **NDA** — Projectiles bind the player's Dash ability for 1.5s.

##### 💎 Board-Member Construct
- **Sprite:** `CEO_Enemies1_grid_09.png`
- **Typ:** Heavy Tank
- **Attacke Typ:** Crystal Shards / Gilded Slam
- **HP:** 400  
- **DMG:** 35  
- **Speed:** 60 px/s  
- **Special:** **Hostile Takeover** — Every 10s, it attempts to "buy" a nearby player-summon (if any), turning it against the player for 5s.

##### 📊 PR-Proton
- **Sprite:** `CEO_Enemies2_grid_01.png`
- **Typ:** Ranged / Illusion
- **Attacke Typ:** Narrative Shifting (Beams)
- **HP:** 85  
- **DMG:** 14  
- **Speed:** 110 px/s  
- **Special:** **Spin Doctor** — Creates 2 weak decoys of itself when first engaged.

##### 🏦 Lobbyist-Laser
- **Sprite:** `CEO_Enemies2_grid_02.png`
- **Typ:** Ranged / Heavy Beam
- **Attacke Typ:** Influence Line
- **HP:** 120  
- **DMG:** 28  
- **Speed:** 95 px/s  
- **Special:** **Regulatory Favor** — Beam goes through walls and gains 10% damage for each wall it passes through.

##### 🧐 Quarterly-Reviewer
- **Sprite:** `CEO_Enemies2_grid_03.png`
- **Typ:** CC / Support
- **Attacke Typ:** Flashlight Exam
- **HP:** 90  
- **DMG:** 8  
- **Speed:** 100 px/s  
- **Special:** **KPI Audit** — If the player hasn't moved 50px in the last 2s, they are hit with a 2s slow.

##### 🤝 Golden-Handshake Bot
- **Sprite:** `CEO_Enemies2_grid_04.png`
- **Typ:** Melee / Grappler
- **Attacke Typ:** Golden Handshake (Crush)
- **HP:** 150  
- **DMG:** 20  
- **Speed:** 120 px/s  
- **Special:** **Non-Compete Agreement** — Temporarily disables the player's Dash and Active Weapon for 1.5s on a successful grab.

##### 🥷 Tax-Evader (Stealth)
- **Sprite:** `CEO_Enemies2_grid_05.png`
- **Typ:** Assassin / Thief
- **Attacke Typ:** Ledger Slash (Bleed)
- **HP:** 65  
- **DMG:** 18  
- **Speed:** 155 px/s  
- **Special:** **Offshore Account** — Steals 20% of your current Scrap on hit; drops it plus 10% interest if killed within 10s.

##### 🏗️ Merger-Megalith
- **Sprite:** `CEO_Enemies2_grid_06.png`
- **Typ:** Heavy / Tank
- **Attacke Typ:** Structural Collapse
- **HP:** 300  
- **DMG:** 40  
- **Speed:** 45 px/s  
- **Special:** **Acquisition** — If a smaller enemy is nearby, the Megalith consumes it to heal 50 HP.

##### 🎯 Acquisition-Ace
- **Sprite:** `CEO_Enemies2_grid_07.png`
- **Typ:** Precision Ranged
- **Attacke Typ:** Signature Sniping
- **HP:** 80  
- **DMG:** 35  
- **Speed:** 130 px/s  
- **Special:** **Contractual Hit** — Marks a spot on the floor; after 1s, a high-damage lightning strike hits that spot.

##### 🕵️‍♂️ Corporate-Espion
- **Sprite:** `CEO_Enemies2_grid_08.png`
- **Typ:** Stealth / Sabotage
- **Attacke Typ:** Bug-Placement / EMP
- **HP:** 70  
- **DMG:** 12  
- **Speed:** 145 px/s  
- **Special:** **Data Breach** — Places a BUG on the player; the BUG deals 5 damage every time the player DASHES.

##### 🚪 Boardroom-Bouncer
- **Sprite:** `CEO_Enemies2_grid_09.png`
- **Typ:** Elite Tank / CC
- **Attacke Typ:** Security Sweep / Slam
- **HP:** 350  
- **DMG:** 30  
- **Speed:** 75 px/s  
- **Special:** **Denied Access** — Swings a golden velvet rope; hit players are pushed back 200px and stunned for 0.3s.

---

> *"MeatCorp™ reminds you: Every enemy is just an opportunity for optimization. Or a casualty in the next quarterly report."*

### Sort-Line System — Design Spec

<details><summary>Sources</summary>

- `docs/superpowers/specs/2026-04-14-sort-line-system-design.md`

</details>

#### Problem

Dekorationen (Schreibtische, Pflanzen, etc.) und Characters (Spieler, Gegner) brauchen korrekte visuelle Tiefensortierung in der Top-Down-Arena. Characters sollen hinter Objekten erscheinen wenn sie "dahinter" stehen (oberhalb der Sort-Line) und vor Objekten wenn sie "davor" stehen (unterhalb der Sort-Line). Gleichzeitig soll eine dünne Kollisionslinie das Durchlaufen an der Sort-Line verhindern.

#### Lösung: Sort-Line

Jedes Objekt hat eine **Sort-Line** — eine horizontale Linie bei **1/3 der Objekthöhe von oben**. Diese Linie erfüllt zwei Funktionen:

1. **Z-Sortierung**: `z_index = int(sort_line_world_y)` mit `z_as_relative = false`
2. **Kollision**: Flaches Rechteck (Breite = Objektbreite, Höhe = 4px) auf dieser Y-Position

Characters setzen `z_index = int(global_position.y)` per Frame in `_physics_process` mit `z_as_relative = false`. Godot sortiert automatisch: Character-Y < Sort-Line-Y → Character hinter Objekt; Character-Y > Sort-Line-Y → Character vor Objekt.

#### Sort-Line-Berechnung

Sprite ist zentriert (`centered = true`, Godot-Default). Body-Origin = Sprite-Center = `spawn_pos`.

```
rendered_h    = tex_size.y * norm_scale
sort_offset_y = -rendered_h * 0.17          # 1/3 von oben = 0.33 * h von Sprite-Top
                                             # = sprite_center - (0.5 - 0.33) * h
                                             # = -0.17 * h

sort_line_world_y = spawn_pos.y + sort_offset_y

z_index           = int(sort_line_world_y)
collision_pos.y   = sort_offset_y
collision_size    = Vector2(rendered_w, 4.0)
```

#### Betroffene Dateien

##### 1. `scripts/rooms/arena_room_decorator.gd`

**Entfernen:**
- Konstante `COLLISION_FOOT_FRACTION`

**Ändern in `_spawn_pool_decoration`:**
- Sort-Line-Offset berechnen: `var sort_offset_y := -rendered_h * 0.17`
- CollisionShape: Größe `Vector2(rendered_w, 4.0)`, Position `Vector2(0.0, sort_offset_y)`
- z_index: `body.z_index = int(spawn_pos.y + sort_offset_y)`
- `body.z_as_relative = false` (bereits vorhanden)

**`_remove_decoration` bleibt wie aktuell** (Reset von z_as_relative und z_index auf Defaults).

##### 2. `scripts/characters/character_controller.gd`

**Entfernen:**
- Funktion `_apply_foot_hitbox()` komplett
- Aufruf `_apply_foot_hitbox()` in `_ready()`

**Behalten:**
- `z_as_relative = false` in `_ready()`
- `z_index = int(global_position.y)` in `_physics_process()`

##### 3. `scripts/enemies/enemy_base.gd`

**Entfernen:**
- Funktion `_apply_foot_hitbox()` komplett
- Aufruf `_apply_foot_hitbox()` in `_ready()`

**Behalten:**
- `z_as_relative = false` in `_ready()`
- `z_index = int(global_position.y)` in `_physics_process()`

#### Was sich NICHT ändert

- Desk-Spacing, Scale, Asset-Pfade — aktuell konfigurierte Werte bleiben
- Shadow-Sprite-Logik unberührt
- Special Decorations (`DestructibleDecoration` für Wasserspender/Snackautomaten) — eigene Nodes, eigenes Setup, nicht Teil dieser Änderung
- Character-CollisionShapes in .tscn-Dateien bleiben wie im Editor konfiguriert
- `_create_sprite_pool` bleibt identisch

#### Risiken

- **Dünne Kollisionslinie (4px)**: Bei sehr hoher Geschwindigkeit könnte ein Character die Linie in einem Frame überspringen. `move_and_slide` in Godot 4 nutzt continuous collision detection, was das in der Praxis verhindert. Falls doch Durchschießen auftritt: Höhe auf 8px erhöhen.
- **Große z_index-Werte**: Weltkoordinaten können Tausende betragen. Godot 4 nutzt int32 für z_index — kein Problem.
- **Sort-Line bei 1/3**: Dieser Wert ist ein visueller Kompromiss. Falls er für bestimmte Assets nicht passt, kann er später per-Asset konfigurierbar gemacht werden (z.B. über ein Dictionary `texture → sort_fraction`). Für jetzt reicht ein globaler Wert.

# Biomes

_Aggregated from Master_Compendium.md: Chapter 7, GDD §5 Level & Biome Structure, NotebookLM Biome Map, Biome Dashboard plan/spec._

## Chapter 7 — Biomes & Arenas

#### Chapter 7 — Biomes & Arenas

##### Office (Biom 01)
**Arena scene:** `scenes/arenas/main.tscn`
**Controller:** `scripts/main.gd` + `scripts/rooms/wave_arena_main.gd`
**Visual identity:** Office tileset (`assets/tiles/Office/`), cubicle-gray palette, fluorescent lighting. Carpet floors, desk obstacles, printer stations.
**Enemy roster:** Cubicle Drone, Spam Bot, Floating Excel, Firewall, Corpo Agent, Clipboard Karen, Corpo-Drone, Patch Tuesday
**Bosses:** Printer Jam (mini), Abteilungsleiter, HR-Tribunal
**Story:** Ground floor of MeatCorp HQ. The mundane cubicle farm where the cycle begins. Every drone was once someone with dreams.

##### Server Room (Biom 02)
**Arena scene:** `scenes/arenas/main_server_room.tscn` + `scenes/arenas/main_server_biome.tscn`
**Controller:** `scripts/rooms/server_room_main.gd` + `scripts/rooms/server_biome_arena_main.gd`
**Visual identity:** Server rack tileset (`assets/tiles/Server_Room/`), blue/green terminal glow, cable tangles, blinking LEDs.
**Enemy roster:** Spinnen-Drohne, Kabel-Arm, Update-Runner, Logic-Bomb, Bit-Siphon, Bus-Pirate, Zombie-Hausmeister, Kabel-Techniker, Garbage-Collector, Data-Wraith, Packet-Sniffer, Stack-Overflow, I/O-Warden, Kernel-Crasher
**Bosses:** Server Rack trio (Kühlsystem/Prozessor/Datenspeicher), Hochspannungsrelais, Redundanzserver, Mainframe-Cluster
**Story:** MeatCorp's data backbone. The servers are alive — corrupted AI processes hunt intruders.

##### CEO Penthouse (Biom 03)
**Arena scene:** `scenes/arenas/main_ceo_arena.tscn`
**Controller:** `scripts/rooms/ceo_arena_main.gd`
**Visual identity:** Penthouse tileset (`assets/tiles/Penthouse/`, `CEO/`), gold/marble luxury, executive furniture.
**Enemy roster:** CEO-Bodyguard, Tax-Evader, Golden-Handshake Bot, Shareholder-Sentinel, Lobbyist-Laser, Board-Member, Kellner, Schild-Träger, Zigarre-Cyborg, HR-Inquisitor, Luxury-Drone, Corporate-Espion, Executive-Assistant, and more (30 total)
**Bosses:** CEO-Mech, Board Member Construct, Merger-Megalith, Reorg-Committee
**Story:** The top floor. Where MeatCorp's executives feast while the workers below are ground through the cycle. Gold-plated excess hiding mechanical brutality.

##### Kantine (Biom 04)
**Arena scene:** `scenes/arenas/main_kantine.tscn`
**Controller:** `scripts/rooms/kantine_arena_main.gd`
**Visual identity:** Kitchen tileset (`assets/tiles/Kantine/`), stainless steel, food splatter, steam vents.
**Enemy roster (kuratiert):** 9 Trash (Meat-Grinder, Metzger-Koch, Dish-Washer, Slicer-Drone, Pest-Control Bot, Spoon-Striker, Microwave-Mimic, Bewertungs-Bot, Tablett-Träger) + 3 Elite (Chef-Automaton, Kantinen-Koch, Reinigungskraft) + 2 Boss
**Bosses:** Der Chefkoch, Suppentopf-Ungetüm
**Unique mechanic:** Puddle zones (`KantinePfuetze`) that slow and deal DoT. Suppenterrine projectiles create puddles on impact.
**Story:** MeatCorp's cafeteria. The food is technically edible. The chef is technically human. The health inspector was technically never seen again.

##### FleshTek Lab (Biom 05)
**Arena scene:** `scenes/arenas/main_fleshtek.tscn`
**Controller:** `scripts/rooms/fleshtek_arena_main.gd`
**Visual identity:** Lab tileset (`assets/tiles/FleshTek/`), organic-tech hybrid, bio-tanks, exposed wiring merged with flesh.
**Enemy roster:** Projektmanager, Debugger, Umstrukturierung (splits on death), Biomasse-Blob, Revisions-Loop, Autonomer Arm, Betriebsrat-Members A/B/C
**Bosses:** Betriebsrat (5-member + Fusion), Agile Transformation, Chief Wellbeing Officer, Chef-Biologin, R&D-Prototyp, Inkubator
**Story:** MeatCorp's R&D division where human augmentation experiments go wrong. The Betriebsrat (workers' council) has been augmented beyond recognition.

##### Recycling (Biom 06 — Die Papierlosen)
**Arena scene:** `scenes/arenas/main_recycling.tscn`
**Controller:** `scripts/rooms/recycling_arena_main.gd`
**Visual identity:** Recycling tileset (`assets/tiles/recycling/`), scrap metal, rust, industrial waste.
**Enemy roster:** Ausgestossener, Flickmacher, Schrottsammler
**Bosses:** Schrottgolem, Aktenvernichter, Fleischwolf-KI (shared)
**Story:** Where discarded employees and broken machines end up. The Papierlosen (undocumented) survive on scraps and rage.

##### Gym (Biom 08 — Fitnessstudio)
**Arena scene:** `scenes/arenas/main_gym.tscn`
**Controller:** `scripts/rooms/gym_arena_main.gd`
**Visual identity:** Gym tileset (`assets/tiles/gym/`), exercise equipment, mirrors, locker rooms.
**Enemy roster:** 20+ enemies including Cardio-Zombie, Treadmill-Victim, CrossFit-Fanatiker, Dumbbell-Tosser, Mirror-Klon, Sauna-Ghost, Supplement-Seller, Yoga-Irrer, Protein-Shaker, Personal Trainer, KPI-Monster, Spinning-Klasse, Betriebsprüfer, Aktionär
**Bosses:** Der Fitnessinstruktor, Gewichtheber, Die AGO
**Unique mechanic:** GymPerfZone — 8s buff zones left by Protein-Shaker explosions that boost speed +40% for both players and enemies.
**Story:** MeatCorp's mandatory wellness program. Performance metrics are enforced at the molecular level.

##### Cloud (Biom 09 — Datenstrom)
**Arena scene:** `scenes/arenas/main_cloud.tscn`
**Controller:** `scripts/rooms/cloud_arena_main.gd`
**Visual identity:** Cloud tileset (`assets/tiles/cloud/`), digital void, data streams, corruption patterns.
**Enemy roster:** Datenpaket, Korrumpiertes Protokoll, System-Integrität
**Bosses:** Die Korruption (Phase 1), Das Void-Protokoll (Phase 3)
**Story:** MeatCorp's cloud infrastructure — a digital hell where corrupted data takes physical form. The final frontier of the cycle.

---


---

## GDD v4 — 5. Level & Biome Structure

#### 5. Level & Biome Structure

##### Biom-Übersicht (8 implementierte Biome)

| Biom | ID | Arena-Scene | Controller | Tileset |
|------|----|-------------|------------|---------|
| Büro-Komplex | 01 | `main.tscn` | `main.gd` / `wave_arena_main.gd` | `tiles/Office/` |
| Server Room | 02 | `main_server_room.tscn` + `main_server_biome.tscn` | `server_room_main.gd` / `server_biome_arena_main.gd` | `tiles/Server_Room/` |
| CEO Penthouse | 03 | `main_ceo_arena.tscn` | `ceo_arena_main.gd` | `tiles/Penthouse/` + `CEO/` |
| Kantine | 04 | `main_kantine.tscn` | `kantine_arena_main.gd` | `tiles/Kantine/` |
| FleshTek Lab | 05 | `main_fleshtek.tscn` | `fleshtek_arena_main.gd` | `tiles/FleshTek/` |
| Recycling | 06 | `main_recycling.tscn` | `recycling_arena_main.gd` | `tiles/recycling/` |
| Gym | 08 | `main_gym.tscn` | `gym_arena_main.gd` | `tiles/gym/` |
| Cloud | 09 | `main_cloud.tscn` | `cloud_arena_main.gd` | `tiles/cloud/` |

##### Arena-Architektur (Wave-System)

Alle Biome nutzen `WaveArenaMain` (`scripts/rooms/wave_arena_main.gd`) als Basis-Controller:

- **Spawn-Intervalle:** Interpoliert von Start- zu Minimalwert über die Kampfdauer
- **Enemy Caps:** ~90 gleichzeitige Gegner max
- **Boss-Timer:** Biom-spezifisch (typisch 3–5 Minuten)
- **Wave-Eskalation:** Gegnertypen rotieren und intensivieren sich

Jede Biom-Arena ist eine **Subklasse** von `WaveArenaMain` mit biom-spezifischen Enemy-Pools, Boss-Szenen, Timing und Umgebungsmechaniken.

##### Campaign-Modus

Definiert in `data/campaign_data.json`. RunManager verwaltet `ARENA_SEQUENCE` und `ARENA_NAMES`. Progression:
1. Arena → VictoryScreen → Inter-Arena (Event Room oder Shop) → Nächste Arena
2. `RunManager.complete_arena()` → `EventBus.arena_complete`
3. `FINAL_ARENA_INDEX` aus JSON (default 7, angepasst an Sequenzlänge)

##### Inter-Arena Content

**Event Room** (`scenes/rooms/event_room.tscn`):
- Formular 27B/6 (Multiple-Choice Quiz)
- Belohnungen: 30% / 10% / 0% / −15 Scrap je nach Antwort

**Kiosk NPC** (`scripts/npcs/kiosk_npc.gd`):
- Granate: 8 Scrap (120px Radius, 40 DMG)
- Schild: 12 Scrap (3s Invulnerabilität)
- Koffein: 5 Scrap (×1.5 Move Speed für 20s)
- Überstunden-Pille: 15 Scrap (×1.4 Damage bis Room Clear)

##### Biom-Locking

Biome werden durch Run-Victories freigeschaltet. Gespeichert in `MetaProgression.max_unlocked_biome`.

##### Endless-Modus

Nach der Kampagne: `InfiniteArenaFloor` generiert endlose Hash-basierte Tiles. Skalierung pro Stufe (siehe Skalierungsformeln). Kein Sieg-Zustand — Überlebenszeit wird getrackt.

---


---

## NotebookLM Briefing — Biome Map

#### Biome Map
The currently visible biome/departments are:

- Office / Buerohoelle
- Server Room / Server-Katakomben
- CEO Arena / Penthouse-Chefetage
- Kantine
- FleshTek
- recycling
- Der Server
- Gym / Firmenfitnessstudio
- Cloud

These biomes represent different slices of the corporate dystopia:

- clerical labor
- infrastructure
- executive power
- workplace amenities
- biotech horror
- discarded bureaucracy
- system-core hostility
- wellness/productivity theater
- abstracted cloud infrastructure


---

## Biome Narrative Progression

##### Biome Narrative Progression

1. **Office** — The mundane starting point. Cubicle workers, spam bots, and printer jams. Your first taste of corporate violence.
2. **Server Room** — Below the offices. MeatCorp's digital nervous system, crawling with data parasites and rogue AI.
3. **CEO Penthouse** — The top floor. Gold-plated excess, corporate bodyguards, and the CEO-Mech.
4. **Kantine** — MeatCorp's cafeteria. The Chefkoch rules with an iron ladle. The food fights back.
5. **FleshTek Lab** — Where human augmentation goes wrong. The Betriebsrat has fused into something inhuman.
6. **Recycling** — The bottom of MeatCorp. Scrap golems and document shredders guard the forgotten.
7. **Gym** — Mandatory corporate wellness. KPI Monsters evolve quarterly. The Fitnessinstruktor is relentless.
8. **Cloud** — The digital afterlife. Die Korruption and Das Void-Protokoll guard the deepest layer of MeatCorp's data.


---

## Biome Dashboard — Implementation Plan

### Biome Dashboard Implementation Plan

<details><summary>Sources</summary>

- `docs/superpowers/plans/2026-04-19-biome-dashboard.md`

</details>

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build a Godot 4.6 EditorPlugin that shows a Master/Detail dashboard per biome arena, combining read-only scraped data from `*_arena_main.gd` + boss doc-comments with editable sidecar `.tres` metadata for tagging (L1) and pool assignment (L2).

**Architecture:** EditorPlugin registers a Main-Screen tab; a `BiomeRepository` aggregates a `Scraper` (regex over `.gd` files), a `BossDocParser` (parses `##`-blocks), and a `SidecarLoader` (ResourceSaver/Loader over `.tres`) into `BiomeView`s consumed by per-section UI nodes. All writes go into sidecar `.tres` files under `res://data/biome_dashboard/`; game code is untouched except for a small `WaveArenaMain._apply_biome_data()` helper that feeds `MusicManager` per biome.

**Tech Stack:** Godot 4.6 (GDScript, `@tool`), `EditorPlugin`, `EditorInterface`, `ResourceSaver`/`ResourceLoader`, plain-assert test runner via `godot --headless --script`.

**Source spec:** `docs/superpowers/specs/2026-04-19-biome-dashboard-design.md`

**Scope reminder (from spec):**
- MVP = dashboard-side L1 tagging + L2 assignment (storage) + soundtrack wired into `MusicManager`.
- L2 game-side enemy-spawn-pool consumption is **explicitly v1.1**, NOT this plan.
- L3 (creating new enemies/objects from dashboard) is **out of scope**.

---

#### Conventions

- Godot project root: `meat-machine-cycle/`. `res://` paths map into that directory.
- All plugin work lives under `meat-machine-cycle/addons/biome_dashboard/`.
- All sidecar `.tres` live under `meat-machine-cycle/data/biome_dashboard/`.
- Test scripts live under `meat-machine-cycle/tests/biome_dashboard/`.
- Every GDScript file starts with a `##` doc-comment describing purpose + dependencies (match existing project style).
- Commit cadence: one commit per task at minimum. Commit messages use the project's Conventional-Commit style (`feat:`, `fix:`, `test:`, `refactor:`, `docs:`).
- Test runner: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd` → prints `PASS N / FAIL M` and exits with non-zero on any failure.
- Scraper/parser tasks use **TDD**: failing test → minimal implementation → green test → refactor if needed → commit.
- UI tasks use **smoke-test-driven**: manually open Godot editor after each task, verify the new behavior, commit.

---

#### File Structure (target end state)

```
meat-machine-cycle/
├── addons/biome_dashboard/
│   ├── plugin.cfg
│   ├── plugin.gd
│   ├── data/
│   │   ├── biome_repository.gd
│   │   ├── arena_main_scraper.gd
│   │   ├── boss_doc_parser.gd
│   │   ├── sidecar_loader.gd
│   │   └── resources/
│   │       ├── biome_data.gd
│   │       ├── enemy_metadata.gd
│   │       ├── boss_metadata.gd
│   │       └── object_metadata.gd
│   └── ui/
│       ├── biome_dashboard.tscn
│       ├── biome_dashboard.gd
│       ├── biome_list_panel.gd
│       ├── biome_detail_panel.gd
│       ├── section_base.gd
│       ├── sections/
│       │   ├── header_section.gd
│       │   ├── bosses_section.gd
│       │   ├── enemies_section.gd
│       │   ├── decorations_section.gd
│       │   ├── destructibles_section.gd
│       │   ├── floor_section.gd
│       │   └── soundtrack_section.gd
│       ├── pickers/
│       │   └── asset_picker.gd        # one dialog class reused for enemies/objects/tracks
│       └── modals/
│           └── metadata_edit_modal.gd # one modal class handles enemy/boss/object edits
├── data/biome_dashboard/
│   ├── biomes/*.tres
│   ├── enemies/*.tres
│   ├── bosses/*.tres
│   └── objects/*.tres
└── tests/biome_dashboard/
    ├── run_tests.gd
    ├── test_arena_main_scraper.gd
    ├── test_boss_doc_parser.gd
    ├── test_sidecar_loader.gd
    ├── test_biome_repository.gd
    └── fixtures/
        ├── sample_arena_main.gd
        └── sample_boss.gd
```

Game-side touches:
- `meat-machine-cycle/scripts/rooms/wave_arena_main.gd` — new `_apply_biome_data()` helper
- `meat-machine-cycle/scripts/rooms/<each>_arena_main.gd` (9 files) — one-line call

---

#### Task 1: Plugin Scaffold + Test Runner

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/plugin.cfg`
- Create: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/run_tests.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_smoke.gd` (dummy, deleted in Task 3)

- [ ] **Step 1: Create `plugin.cfg`**

```ini
[plugin]

name="Biome Dashboard"
description="Master/Detail dashboard for biome arenas. Shows bosses, enemies, decorations, destructibles, soundtrack, floor — editable via sidecar .tres."
author="MMC"
version="1.0.0"
script="plugin.gd"
```

- [ ] **Step 2: Create minimal `plugin.gd`**

```gdscript
#### Biome Dashboard — EditorPlugin entry.
#### Registers the Main-Screen tab. UI is added in Task 7.
@tool
extends EditorPlugin


func _enter_tree() -> void:
    pass


func _exit_tree() -> void:
    pass
```

- [ ] **Step 3: Create test runner `tests/biome_dashboard/run_tests.gd`**

```gdscript
#### Biome Dashboard test runner. Runs all test_*.gd scripts in this directory.
#### Invoke with: godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
extends SceneTree


const TEST_DIR := "res://tests/biome_dashboard/"


func _init() -> void:
    var files := _list_test_files(TEST_DIR)
    var total_passed := 0
    var total_failed := 0
    var failures: Array[String] = []

    for path in files:
        var script: GDScript = load(path)
        if script == null:
            push_error("Could not load %s" % path)
            continue
        var suite: Object = script.new()
        if not suite.has_method("run"):
            continue
        var result: Dictionary = suite.run()
        total_passed += int(result.get("passed", 0))
        total_failed += int(result.get("failed", 0))
        for f in result.get("failures", []):
            failures.append("[%s] %s" % [path.get_file(), f])

    print("---")
    print("PASS %d / FAIL %d" % [total_passed, total_failed])
    for f in failures:
        print("  FAIL: %s" % f)

    quit(1 if total_failed > 0 else 0)


func _list_test_files(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.begins_with("test_") and entry.ends_with(".gd"):
            out.append(dir_path + entry)
        entry = da.get_next()
    da.list_dir_end()
    return out
```

- [ ] **Step 4: Create smoke test `tests/biome_dashboard/test_smoke.gd`**

```gdscript
#### Smoke test — verifies the runner executes a test class.
extends RefCounted


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0
    if 1 + 1 == 2:
        passed += 1
    else:
        failures.append("arithmetic broken: 1+1 != 2")
    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 5: Run the test suite and verify it passes**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: exit 0, output contains `PASS 1 / FAIL 0`.

- [ ] **Step 6: Check plugin syntax**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only addons/biome_dashboard/plugin.gd
```
Expected: no errors.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/plugin.cfg \
        meat-machine-cycle/addons/biome_dashboard/plugin.gd \
        meat-machine-cycle/tests/biome_dashboard/run_tests.gd \
        meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
git commit -m "feat(biome_dashboard): plugin scaffold + test runner"
```

---

#### Task 2: Resource Classes

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/biome_data.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/enemy_metadata.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/boss_metadata.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/data/resources/object_metadata.gd`

- [ ] **Step 1: Create `BiomeData` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/biome_data.gd`
```gdscript
#### BiomeData — editable sidecar for a single biome arena.
#### Scraped fields (MAX_ENEMIES etc.) live in the in-memory BiomeView, not here.
@tool
class_name BiomeData
extends Resource

@export var id: StringName
@export var display_name: String
@export var arena_main_script: String
@export var tier: String = "medium"           # easy | medium | hard | boss-only
@export_multiline var description: String
@export var tags: PackedStringArray

@export_group("Enemy Pool Overrides (v1.1 will apply at runtime)")
@export var extra_enemy_ids: PackedStringArray
@export var disabled_enemy_ids: PackedStringArray

@export_group("Decoration Pool Overrides")
@export var extra_decoration_ids: PackedStringArray
@export var disabled_decoration_ids: PackedStringArray

@export_group("Destructible Pool Overrides")
@export var extra_destructible_ids: PackedStringArray
@export var disabled_destructible_ids: PackedStringArray

@export_group("Soundtrack")
@export var arena_tracks: Array[AudioStream] = []
@export var boss_tracks: Array[AudioStream] = []

@export_group("Notes")
@export_multiline var notes: String
```

- [ ] **Step 2: Create `EnemyMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/enemy_metadata.gd`
```gdscript
#### EnemyMetadata — editable tags for a single enemy class.
#### Faction (HUMAN/ROBOT/MIX) is NOT stored here — it lives in enemy_base.gd::enemy_category.
@tool
class_name EnemyMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String

@export_enum("melee", "ranged", "summoner", "support", "hazard", "mixed") var combat_type: int = 0
@export_enum("small", "medium", "large", "boss-sized") var size_class: int = 1
@export_enum("trash", "elite", "mini-boss") var difficulty_tier: int = 0

@export var tags: PackedStringArray
@export_multiline var notes: String
```

- [ ] **Step 3: Create `BossMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/boss_metadata.gd`
```gdscript
#### BossMetadata — editable tags for a single boss class.
#### Phase description is NOT stored — rendered live from the class-level ## doc comment.
@tool
class_name BossMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String
@export_enum("normal", "elite", "hauptboss", "final") var boss_tier: int = 2
@export var role_tags: PackedStringArray
@export_multiline var designer_notes: String
```

- [ ] **Step 4: Create `ObjectMetadata` resource**

Path: `meat-machine-cycle/addons/biome_dashboard/data/resources/object_metadata.gd`
```gdscript
#### ObjectMetadata — editable tags for a decoration PNG or destructible scene.
@tool
class_name ObjectMetadata
extends Resource

@export var id: StringName                  # decoration: filename-without-ext; destructible: class_name
@export_enum("decoration", "destructible") var kind: int = 0
@export var asset_path: String
@export_enum("small", "medium", "large") var size_class: int = 1
@export var tags: PackedStringArray
@export var home_biomes: PackedStringArray  # seeded from source folder at first scan
@export_multiline var notes: String
```

- [ ] **Step 5: Syntax check all four files**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only \
  addons/biome_dashboard/data/resources/biome_data.gd \
  addons/biome_dashboard/data/resources/enemy_metadata.gd \
  addons/biome_dashboard/data/resources/boss_metadata.gd \
  addons/biome_dashboard/data/resources/object_metadata.gd
```
Expected: no errors.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/resources/
git commit -m "feat(biome_dashboard): add BiomeData / EnemyMetadata / BossMetadata / ObjectMetadata resources"
```

---

#### Task 3: SidecarLoader (save/load `.tres`) — TDD

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd`
- Delete: `meat-machine-cycle/tests/biome_dashboard/test_smoke.gd` (no longer needed)

- [ ] **Step 1: Delete the smoke test**

```bash
rm meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd`
```gdscript
#### Tests for SidecarLoader — covers save, load, ensure (auto-create), list_dir.
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")

const TMP := "res://tests/biome_dashboard/_tmp/"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    _ensure_tmp()

    # save+load round trip
    var bd := BiomeData.new()
    bd.id = &"test_biome"
    bd.display_name = "Test Biome"
    bd.tier = "hard"
    bd.tags = PackedStringArray(["alpha", "beta"])

    var path := TMP + "test_biome.tres"
    var ok := SidecarLoader.save(bd, path)
    if not ok:
        failures.append("save returned false")
    else:
        passed += 1

    var loaded: BiomeData = SidecarLoader.load(path)
    if loaded == null:
        failures.append("load returned null")
    elif loaded.display_name == "Test Biome" and loaded.tier == "hard" and loaded.tags.size() == 2:
        passed += 1
    else:
        failures.append("round-trip data mismatch")

    # ensure() creates if absent
    var ensure_path := TMP + "ensured.tres"
    DirAccess.remove_absolute(ProjectSettings.globalize_path(ensure_path))
    var ensured: BiomeData = SidecarLoader.ensure(ensure_path, BiomeData)
    if ensured == null:
        failures.append("ensure returned null")
    elif FileAccess.file_exists(ensure_path):
        passed += 1
    else:
        failures.append("ensure did not write file")

    # list_dir returns the two files
    var paths := SidecarLoader.list_dir(TMP)
    if paths.size() >= 2:
        passed += 1
    else:
        failures.append("list_dir returned %d, expected >= 2" % paths.size())

    _clean_tmp()
    return {"passed": passed, "failed": failures.size(), "failures": failures}


func _ensure_tmp() -> void:
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(TMP))


func _clean_tmp() -> void:
    var da := DirAccess.open(TMP)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            da.remove(entry)
        entry = da.get_next()
    da.list_dir_end()
```

- [ ] **Step 3: Run test → expect FAIL ("Cannot open" or similar)**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: failures (the loader doesn't exist yet).

- [ ] **Step 4: Implement `SidecarLoader`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd`
```gdscript
#### SidecarLoader — save/load/ensure for sidecar .tres resources.
#### Auto-creates parent directories. Never touches .gd files.
@tool
class_name BiomeDashboardSidecarLoader
extends RefCounted


#### Save a resource to `path`. Auto-creates parent dirs. Returns true on success.
static func save(resource: Resource, path: String) -> bool:
    _ensure_parent_dir(path)
    var err := ResourceSaver.save(resource, path)
    return err == OK


#### Load a resource from `path`. Returns null if file missing or parse failed.
static func load(path: String) -> Resource:
    if not ResourceLoader.exists(path):
        return null
    return ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_IGNORE)


#### If `path` exists, load it. Otherwise create a new instance of `script` and save it.
static func ensure(path: String, script: Script) -> Resource:
    if ResourceLoader.exists(path):
        return load(path)
    var res: Resource = script.new()
    save(res, path)
    return res


#### List every .tres file in `dir_path` (non-recursive). Returns absolute res:// paths.
static func list_dir(dir_path: String) -> Array[String]:
    var out: Array[String] = []
    var da := DirAccess.open(dir_path)
    if da == null:
        return out
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".tres"):
            out.append(dir_path.path_join(entry))
        entry = da.get_next()
    da.list_dir_end()
    return out


static func _ensure_parent_dir(path: String) -> void:
    var parent := path.get_base_dir()
    if parent == "":
        return
    DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(parent))
```

- [ ] **Step 5: Re-run test → expect PASS**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: `PASS 4 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/sidecar_loader.gd \
        meat-machine-cycle/tests/biome_dashboard/test_sidecar_loader.gd
git rm meat-machine-cycle/tests/biome_dashboard/test_smoke.gd
git commit -m "feat(biome_dashboard): SidecarLoader with save/load/ensure/list_dir"
```

---

#### Task 4: ArenaMainScraper — TDD

Scrapes `*_arena_main.gd` for: MAX_ENEMIES, SPAWN_DISTANCE_MIN/MAX, WAVE_DURATION, ENEMY_SCENES dict keys, boss-scene const names.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt`

- [ ] **Step 1: Create the fixture**

Path: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt`

The `.gd.txt` extension stops Godot from trying to parse this as a real script (scene paths inside don't exist). The scraper opens files via `FileAccess`, so any extension works.
```gdscript
#### Sample arena-main for scraper tests. Not loaded at runtime.
extends Node

const WAVE_DURATION: float = 180.0
const MAX_ENEMIES: int = 45
const SPAWN_DISTANCE_MIN: float = 380.0
const SPAWN_DISTANCE_MAX: float = 560.0

const ENEMY_SCENES: Dictionary = {
    "hr_manager":         preload("res://scenes/enemies/01_ceo/hr_manager.tscn"),
    "compliance_officer": preload("res://scenes/enemies/01_ceo/compliance_officer.tscn"),
}

const _CEO_BOSS_SCENE: PackedScene = preload("res://scenes/enemies/01_ceo/ceo_mech.tscn")
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd`
```gdscript
#### Tests for ArenaMainScraper — regex extraction of arena-main constants.
extends RefCounted

const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")

const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_arena_main.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = ArenaMainScraper.scrape(FIXTURE)

    if result.get("max_enemies", 0) == 45: passed += 1
    else: failures.append("max_enemies mismatch: %s" % result.get("max_enemies"))

    if abs(float(result.get("wave_duration", 0.0)) - 180.0) < 0.001: passed += 1
    else: failures.append("wave_duration mismatch: %s" % result.get("wave_duration"))

    if abs(float(result.get("spawn_distance_min", 0.0)) - 380.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_min mismatch: %s" % result.get("spawn_distance_min"))

    if abs(float(result.get("spawn_distance_max", 0.0)) - 560.0) < 0.001: passed += 1
    else: failures.append("spawn_distance_max mismatch: %s" % result.get("spawn_distance_max"))

    var enemy_keys: Array = result.get("enemy_scene_keys", [])
    if enemy_keys.has("hr_manager") and enemy_keys.has("compliance_officer") and enemy_keys.size() == 2:
        passed += 1
    else:
        failures.append("enemy_scene_keys mismatch: %s" % str(enemy_keys))

    var boss_paths: Array = result.get("boss_scene_paths", [])
    if boss_paths.size() == 1 and String(boss_paths[0]).ends_with("ceo_mech.tscn"):
        passed += 1
    else:
        failures.append("boss_scene_paths mismatch: %s" % str(boss_paths))

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 3: Run test → expect FAIL**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: "ArenaMainScraper not found" errors.

- [ ] **Step 4: Implement `ArenaMainScraper`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd`
```gdscript
#### ArenaMainScraper — extracts constants from a *_arena_main.gd source file via regex.
#### Tolerant: missing constants return defaults, never crash.
#### Output shape: { max_enemies, wave_duration, spawn_distance_min, spawn_distance_max,
#### enemy_scene_keys: Array[String], boss_scene_paths: Array[String] }
@tool
class_name ArenaMainScraper
extends RefCounted


static func scrape(script_path: String) -> Dictionary:
    var src := _read(script_path)
    return {
        "max_enemies":        _scrape_int(src, "MAX_ENEMIES", 0),
        "wave_duration":      _scrape_float(src, "WAVE_DURATION", 0.0),
        "spawn_distance_min": _scrape_float(src, "SPAWN_DISTANCE_MIN", 0.0),
        "spawn_distance_max": _scrape_float(src, "SPAWN_DISTANCE_MAX", 0.0),
        "enemy_scene_keys":   _scrape_enemy_scene_keys(src),
        "boss_scene_paths":   _scrape_boss_scene_paths(src),
    }


static func _read(path: String) -> String:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return ""
    return f.get_as_text()


static func _scrape_int(src: String, name: String, fallback: int) -> int:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*int\\s*=\\s*(-?\\d+)" % name)
    var m := re.search(src)
    return fallback if m == null else int(m.get_string(1))


static func _scrape_float(src: String, name: String, fallback: float) -> float:
    var re := RegEx.new()
    re.compile("const\\s+%s\\s*:\\s*float\\s*=\\s*(-?\\d+\\.?\\d*)" % name)
    var m := re.search(src)
    return fallback if m == null else float(m.get_string(1))


static func _scrape_enemy_scene_keys(src: String) -> Array[String]:
    var out: Array[String] = []
    var block_re := RegEx.new()
    block_re.compile("ENEMY_SCENES\\s*:?\\s*Dictionary?\\s*=\\s*\\{([\\s\\S]*?)\\}")
    var m := block_re.search(src)
    if m == null:
        return out
    var body := m.get_string(1)
    var key_re := RegEx.new()
    key_re.compile('"([^"]+)"\\s*:')
    for km in key_re.search_all(body):
        out.append(km.get_string(1))
    return out


static func _scrape_boss_scene_paths(src: String) -> Array[String]:
    var out: Array[String] = []
    var re := RegEx.new()
    # Match boss-ish consts: any const that preloads a .tscn and has BOSS or _SCENE in the name
    re.compile('const\\s+[A-Z_0-9]*(?:BOSS|_SCENE)[A-Z_0-9]*\\s*(?::\\s*PackedScene)?\\s*:?=?\\s*preload\\(\\s*"([^"]+\\.tscn)"\\s*\\)')
    for m in re.search_all(src):
        out.append(m.get_string(1))
    return out
```

- [ ] **Step 5: Re-run test → expect PASS**

Run:
```bash
godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: `PASS 10 / FAIL 0` (4 from SidecarLoader + 6 from ArenaMainScraper).

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/arena_main_scraper.gd \
        meat-machine-cycle/tests/biome_dashboard/test_arena_main_scraper.gd \
        meat-machine-cycle/tests/biome_dashboard/fixtures/sample_arena_main.gd.txt
git commit -m "feat(biome_dashboard): ArenaMainScraper extracts constants via regex"
```

---

#### Task 5: BossDocParser — TDD

Parses the class-level `##` doc comment (before `class_name` / `extends`) into structured phase entries.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt`

- [ ] **Step 1: Create the fixture**

Path: `meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt`

Same `.gd.txt` trick as Task 4 — avoids Godot auto-parsing a file whose only purpose is regex fodder.
```gdscript
#### sample_boss.gd
#### Sample Boss — fixture for BossDocParser tests.
#### A two-line description explaining what this boss does in theory.
#### ## Phase 1 (>50% HP): Chase + fireball every 2s.
#### Phase 2 (50-25% HP): Summons adds, speeds up.
#### Phase 3 (<25% HP): Enrage, radial burst.
extends Node

const SPEED_P1: float = 100.0
```

- [ ] **Step 2: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd`
```gdscript
#### Tests for BossDocParser — extracts description + phases from class-level ## comment.
extends RefCounted

const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const FIXTURE := "res://tests/biome_dashboard/fixtures/sample_boss.gd.txt"


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var result: Dictionary = BossDocParser.parse(FIXTURE)

    # description: joined non-phase lines (first block up to first "Phase " line)
    var desc: String = result.get("description", "")
    if desc.find("Sample Boss") >= 0 and desc.find("two-line description") >= 0:
        passed += 1
    else:
        failures.append("description mismatch: %s" % desc)

    var phases: Array = result.get("phases", [])
    if phases.size() == 3:
        passed += 1
    else:
        failures.append("expected 3 phases, got %d" % phases.size())

    if phases.size() >= 1:
        var p1: Dictionary = phases[0]
        if String(p1.get("label", "")) == "Phase 1" \
           and String(p1.get("condition", "")).find(">50% HP") >= 0 \
           and String(p1.get("body", "")).find("Chase") >= 0:
            passed += 1
        else:
            failures.append("phase 1 parsed wrong: %s" % str(p1))

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 3: Run test → expect FAIL**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: parser missing errors.

- [ ] **Step 4: Implement `BossDocParser`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd`
```gdscript
#### BossDocParser — reads the class-level ## doc comment of a boss .gd file.
#### Splits into: a free-text `description` (everything before the first "Phase ..." line),
#### and `phases: Array[Dictionary]` with { label, condition, body }.
@tool
class_name BossDocParser
extends RefCounted


static func parse(script_path: String) -> Dictionary:
    var lines := _read_doc_lines(script_path)
    var description_parts: Array[String] = []
    var phases: Array[Dictionary] = []

    var phase_re := RegEx.new()
    # Matches: "Phase 1 (>50% HP): Chase + fireball every 2s."
    #           label ↑          condition ↑ body ↑
    phase_re.compile("^(Phase\\s+\\d+)\\s*\\(([^)]+)\\)\\s*:\\s*(.*)$")

    for raw_line in lines:
        var line := raw_line.strip_edges()
        if line.is_empty():
            continue
        var m := phase_re.search(line)
        if m == null:
            if phases.is_empty():
                description_parts.append(line)
        else:
            phases.append({
                "label": m.get_string(1),
                "condition": m.get_string(2),
                "body": m.get_string(3),
            })

    return {
        "description": "\n".join(description_parts),
        "phases": phases,
    }


static func _read_doc_lines(path: String) -> Array[String]:
    var out: Array[String] = []
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return out
    while not f.eof_reached():
        var line := f.get_line()
        if line.begins_with("##"):
            # Strip the leading ## (one or two chars) and optional single space
            var stripped := line.substr(2)
            if stripped.begins_with(" "):
                stripped = stripped.substr(1)
            out.append(stripped)
        elif line.strip_edges().is_empty():
            # blank line within doc block is fine, keep going
            if not out.is_empty():
                out.append("")
            continue
        else:
            # First non-comment, non-blank line ends the doc block
            break
    return out
```

- [ ] **Step 5: Re-run test → expect PASS**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 13 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/boss_doc_parser.gd \
        meat-machine-cycle/tests/biome_dashboard/test_boss_doc_parser.gd \
        meat-machine-cycle/tests/biome_dashboard/fixtures/sample_boss.gd.txt
git commit -m "feat(biome_dashboard): BossDocParser extracts description + phases from ## block"
```

---

#### Task 6: BiomeRepository (aggregator + auto-scaffold) — TDD

Combines scraper + parser + sidecar loader. Discovers all arenas, bosses, enemies, decorations, destructibles. Produces merged `BiomeView`s. Auto-creates missing sidecar files with defaults on first scan.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd`
- Create: `meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd`

- [ ] **Step 1: Write the failing test**

Path: `meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd`
```gdscript
#### Tests for BiomeRepository — runs `refresh()` against the real project and asserts
#### invariants (9 biomes found, auto-scaffold creates sidecar files).
extends RefCounted

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var repo := BiomeRepository.new()
    repo.refresh()

    if repo.biomes.size() == 9:
        passed += 1
    else:
        failures.append("expected 9 biomes, got %d (%s)" % [repo.biomes.size(), str(repo.biome_ids())])

    var ceo: Dictionary = repo.get_biome(&"ceo")
    if ceo.is_empty():
        failures.append("ceo biome not found")
    else:
        if String(ceo.get("arena_main_script", "")).ends_with("ceo_arena_main.gd"):
            passed += 1
        else:
            failures.append("ceo.arena_main_script unexpected: %s" % ceo.get("arena_main_script"))
        if ceo.get("scraped", {}).has("max_enemies"):
            passed += 1
        else:
            failures.append("ceo has no scraped.max_enemies key")

    # auto-scaffold creates BiomeData for every biome
    var bd_path := "res://data/biome_dashboard/biomes/ceo.tres"
    if FileAccess.file_exists(bd_path):
        passed += 1
    else:
        failures.append("BiomeData for ceo was not auto-created at %s" % bd_path)

    # enemy catalog populated
    if repo.enemy_catalog.size() > 5:
        passed += 1
    else:
        failures.append("enemy catalog too small (%d)" % repo.enemy_catalog.size())

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 2: Run test → expect FAIL**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `BiomeRepository not found`.

- [ ] **Step 3: Implement `BiomeRepository`**

Path: `meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd`
```gdscript
#### BiomeRepository — single aggregator for dashboard data.
#### Scans arena-main scripts, bosses, enemies, decorations, destructibles.
#### Merges scraped data with sidecar .tres. Auto-creates sidecar defaults.
@tool
class_name BiomeRepository
extends RefCounted

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
const ArenaMainScraper := preload("res://addons/biome_dashboard/data/arena_main_scraper.gd")
const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
const BiomeData := preload("res://addons/biome_dashboard/data/resources/biome_data.gd")
const EnemyMetadata := preload("res://addons/biome_dashboard/data/resources/enemy_metadata.gd")
const BossMetadata := preload("res://addons/biome_dashboard/data/resources/boss_metadata.gd")
const ObjectMetadata := preload("res://addons/biome_dashboard/data/resources/object_metadata.gd")

const ARENAS_DIR := "res://scripts/rooms/"
const ENEMIES_DIR := "res://scripts/enemies/"
const ASSETS_DECOR_ROOT := "res://assets/sliced_assets/"
const SIDECAR_ROOT := "res://data/biome_dashboard/"

#### biomes: Array[Dictionary] — each merged BiomeView
var biomes: Array[Dictionary] = []

#### enemy_catalog: Dictionary[String, Dictionary] — keyed by class/filename
var enemy_catalog: Dictionary = {}
var boss_catalog: Dictionary = {}
var decoration_catalog: Dictionary = {}
var destructible_catalog: Dictionary = {}


func biome_ids() -> Array:
    return biomes.map(func(b): return b.get("id", ""))


func get_biome(id: StringName) -> Dictionary:
    for b in biomes:
        if b.get("id") == id:
            return b
    return {}


func refresh() -> void:
    _ensure_sidecar_dirs()
    _refresh_enemy_catalog()
    _refresh_boss_catalog()
    _refresh_decoration_catalog()
    _refresh_destructible_catalog()
    _refresh_biomes()


func _ensure_sidecar_dirs() -> void:
    for sub in ["biomes", "enemies", "bosses", "objects"]:
        DirAccess.make_dir_recursive_absolute(
            ProjectSettings.globalize_path(SIDECAR_ROOT + sub))


func _refresh_biomes() -> void:
    biomes.clear()
    var da := DirAccess.open(ARENAS_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with("_arena_main.gd"):
            var id_str := entry.replace("_arena_main.gd", "")
            var id: StringName = StringName(id_str)
            biomes.append(_build_biome_view(id, ARENAS_DIR + entry))
        entry = da.get_next()
    da.list_dir_end()
    biomes.sort_custom(func(a, b): return String(a.id) < String(b.id))


func _build_biome_view(id: StringName, script_path: String) -> Dictionary:
    var scraped: Dictionary = ArenaMainScraper.scrape(script_path)
    var sidecar_path := SIDECAR_ROOT + "biomes/%s.tres" % id
    var bd: BiomeData = SidecarLoader.ensure(sidecar_path, BiomeData) as BiomeData
    if String(bd.id) == "":
        bd.id = id
        bd.display_name = String(id).capitalize() + " Arena"
        bd.arena_main_script = script_path
        SidecarLoader.save(bd, sidecar_path)

    return {
        "id": id,
        "display_name": bd.display_name,
        "arena_main_script": script_path,
        "data": bd,
        "scraped": scraped,
        "boss_scene_paths": scraped.get("boss_scene_paths", []),
        "enemy_scene_keys": scraped.get("enemy_scene_keys", []),
    }


func _refresh_enemy_catalog() -> void:
    enemy_catalog.clear()
    var da := DirAccess.open(ENEMIES_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".gd") and not entry.ends_with("_boss.gd"):
            if _is_enemy_script(ENEMIES_DIR + entry):
                var key := entry.replace(".gd", "")
                enemy_catalog[key] = _ensure_enemy_metadata(key, ENEMIES_DIR + entry)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_boss_catalog() -> void:
    boss_catalog.clear()
    var da := DirAccess.open(ENEMIES_DIR)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with("_boss.gd"):
            var key := entry.replace(".gd", "")
            boss_catalog[key] = _ensure_boss_metadata(key, ENEMIES_DIR + entry)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_decoration_catalog() -> void:
    decoration_catalog.clear()
    var da := DirAccess.open(ASSETS_DECOR_ROOT)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if da.current_is_dir() and not entry.begins_with("."):
            var objects_dir := ASSETS_DECOR_ROOT + entry + "/objects/"
            _harvest_decorations(objects_dir, entry)
        entry = da.get_next()
    da.list_dir_end()


func _harvest_decorations(dir_path: String, biome_hint: String) -> void:
    var da := DirAccess.open(dir_path)
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".png"):
            var id := entry.replace(".png", "")
            decoration_catalog[id] = _ensure_object_metadata(id, dir_path + entry, 0, biome_hint)
        entry = da.get_next()
    da.list_dir_end()


func _refresh_destructible_catalog() -> void:
    destructible_catalog.clear()
    # Scan scripts/rooms/ for scripts extending DestructibleDecoration
    var da := DirAccess.open("res://scripts/rooms/")
    if da == null:
        return
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if entry.ends_with(".gd"):
            var path := "res://scripts/rooms/" + entry
            if _extends_destructible(path):
                var key := entry.replace(".gd", "")
                destructible_catalog[key] = _ensure_object_metadata(key, path, 1, "")
        entry = da.get_next()
    da.list_dir_end()


func _is_enemy_script(path: String) -> bool:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    var head := f.get_as_text().substr(0, 800)
    return head.find("extends EnemyBase") >= 0


func _extends_destructible(path: String) -> bool:
    var f := FileAccess.open(path, FileAccess.READ)
    if f == null:
        return false
    return f.get_as_text().substr(0, 600).find("extends DestructibleDecoration") >= 0


func _ensure_enemy_metadata(key: String, script_path: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "enemies/%s.tres" % key
    var md: EnemyMetadata = SidecarLoader.ensure(tres_path, EnemyMetadata) as EnemyMetadata
    if String(md.script_path) == "":
        md.class_name_ref = StringName(key)
        md.script_path = script_path
        md.scene_path = _guess_scene_path(script_path)
        SidecarLoader.save(md, tres_path)
    return {"key": key, "script_path": script_path, "metadata": md}


func _ensure_boss_metadata(key: String, script_path: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "bosses/%s.tres" % key
    var md: BossMetadata = SidecarLoader.ensure(tres_path, BossMetadata) as BossMetadata
    if String(md.script_path) == "":
        md.class_name_ref = StringName(key)
        md.script_path = script_path
        md.scene_path = _guess_scene_path(script_path)
        SidecarLoader.save(md, tres_path)
    var doc: Dictionary = BossDocParser.parse(script_path)
    return {"key": key, "script_path": script_path, "metadata": md, "doc": doc}


func _ensure_object_metadata(id: String, asset_path: String, kind: int, biome_hint: String) -> Dictionary:
    var tres_path := SIDECAR_ROOT + "objects/%s.tres" % id
    var md: ObjectMetadata = SidecarLoader.ensure(tres_path, ObjectMetadata) as ObjectMetadata
    if String(md.asset_path) == "":
        md.id = StringName(id)
        md.asset_path = asset_path
        md.kind = kind
        if biome_hint != "":
            md.home_biomes = PackedStringArray([biome_hint])
        SidecarLoader.save(md, tres_path)
    return {"id": id, "asset_path": asset_path, "metadata": md}


#### Given a script path, guess the scene path (same dir, same basename, .tscn ext).
static func _guess_scene_path(script_path: String) -> String:
    var base := script_path.get_base_dir()
    var name := script_path.get_file().replace(".gd", "")
    var guess := base + "/" + name + ".tscn"
    # Some enemies live in scenes/enemies/<biome>/... — try a search if not found
    if ResourceLoader.exists(guess):
        return guess
    # Fallback: search scenes/enemies/ tree
    return _find_scene_by_name("res://scenes/enemies/", name)


static func _find_scene_by_name(root: String, name: String) -> String:
    var da := DirAccess.open(root)
    if da == null:
        return ""
    da.list_dir_begin()
    var entry := da.get_next()
    while entry != "":
        if da.current_is_dir() and not entry.begins_with("."):
            var found := _find_scene_by_name(root + entry + "/", name)
            if found != "":
                da.list_dir_end()
                return found
        elif entry == name + ".tscn":
            da.list_dir_end()
            return root + entry
        entry = da.get_next()
    da.list_dir_end()
    return ""
```

- [ ] **Step 4: Re-run test → expect PASS**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0` (13 from prior tasks + 5 from repository).

- [ ] **Step 5: Verify sidecar files were created**

Run:
```bash
ls meat-machine-cycle/data/biome_dashboard/biomes/ | head -20
ls meat-machine-cycle/data/biome_dashboard/enemies/ | wc -l
```
Expected: 9 `.tres` files in `biomes/`, many in `enemies/`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/data/biome_repository.gd \
        meat-machine-cycle/tests/biome_dashboard/test_biome_repository.gd \
        meat-machine-cycle/data/biome_dashboard/
git commit -m "feat(biome_dashboard): BiomeRepository aggregator with auto-scaffold"
```

---

#### Task 7: EditorPlugin Main-Screen Registration

Turn the plugin into an actual main-screen tab. No content yet — just an empty Control that appears in the top toolbar.

**Files:**
- Modify: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`

- [ ] **Step 1: Create the dashboard scene script**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Phase 1: empty shell. List + detail panels are added in Task 8/9.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository


func _ready() -> void:
    repository = BiomeRepository.new()
    repository.refresh()
    _debug_print_biomes()


func _debug_print_biomes() -> void:
    print("[BiomeDashboard] Loaded %d biomes: %s" % [
        repository.biomes.size(),
        str(repository.biome_ids()),
    ])
```

- [ ] **Step 2: Create the dashboard scene file (hand-authored .tscn)**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=2 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Placeholder" type="Label" parent="."]
layout_mode = 0
offset_left = 16.0
offset_top = 16.0
offset_right = 300.0
offset_bottom = 48.0
text = "Biome Dashboard — loading..."
```

- [ ] **Step 3: Update `plugin.gd` to register as main-screen**

Path: `meat-machine-cycle/addons/biome_dashboard/plugin.gd`
```gdscript
#### Biome Dashboard — EditorPlugin entry.
#### Registers a Main-Screen tab with the dashboard UI.
@tool
extends EditorPlugin

const DASHBOARD_SCENE := preload("res://addons/biome_dashboard/ui/biome_dashboard.tscn")

var _dashboard: Control


func _enter_tree() -> void:
    _dashboard = DASHBOARD_SCENE.instantiate()
    EditorInterface.get_editor_main_screen().add_child(_dashboard)
    _dashboard.hide()


func _exit_tree() -> void:
    if _dashboard != null:
        _dashboard.queue_free()
        _dashboard = null


func _has_main_screen() -> bool:
    return true


func _make_visible(visible: bool) -> void:
    if _dashboard != null:
        _dashboard.visible = visible


func _get_plugin_name() -> String:
    return "Biome Dashboard"


func _get_plugin_icon() -> Texture2D:
    return EditorInterface.get_base_control().get_theme_icon("Node", "EditorIcons")
```

- [ ] **Step 4: Syntax-check**

Run: `godot --headless --path meat-machine-cycle --check-only addons/biome_dashboard/`
Expected: no errors.

- [ ] **Step 5: Enable plugin in editor and verify manually**

1. Open Godot editor on `meat-machine-cycle/project.godot`.
2. Project → Project Settings → Plugins → enable "Biome Dashboard".
3. Top toolbar should now show "Biome Dashboard" alongside 2D, 3D, Script, AssetLib.
4. Click the tab — expect "Biome Dashboard — loading..." label.
5. Open Output panel — expect `[BiomeDashboard] Loaded 9 biomes: [...]`.

- [ ] **Step 6: Run headless tests to confirm no regression**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0`.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/
git commit -m "feat(biome_dashboard): register as Main-Screen editor tab"
```

---

#### Task 8: BiomeListPanel (sidebar)

Populates a left-side ItemList with 9 biomes, emits `biome_selected(id)` on click.

**Files:**
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn` (add HSplitContainer)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_list_panel.gd`

- [ ] **Step 1: Create `biome_list_panel.gd`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_list_panel.gd`
```gdscript
#### BiomeListPanel — left sidebar. Shows 9 biomes, emits selection on click.
@tool
class_name BiomeListPanel
extends VBoxContainer

signal biome_selected(biome_id: StringName)

const TIER_COLORS := {
    "easy": Color(0.4, 0.8, 0.4),
    "medium": Color(0.9, 0.7, 0.3),
    "hard": Color(0.9, 0.4, 0.3),
    "boss-only": Color(0.85, 0.3, 0.3),
}

var _list: ItemList
var _refresh_btn: Button
var _biome_ids: Array[StringName] = []


func _ready() -> void:
    _build()


func _build() -> void:
    var header := Label.new()
    header.text = "Biomes"
    header.add_theme_font_size_override("font_size", 14)
    add_child(header)

    _list = ItemList.new()
    _list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _list.item_selected.connect(_on_item_selected)
    add_child(_list)

    _refresh_btn = Button.new()
    _refresh_btn.text = "⟳ Refresh"
    _refresh_btn.pressed.connect(_on_refresh_pressed)
    add_child(_refresh_btn)


func populate(biomes: Array[Dictionary]) -> void:
    _list.clear()
    _biome_ids.clear()
    for b in biomes:
        var tier: String = b.get("data").tier if b.get("data") != null else "medium"
        var color: Color = TIER_COLORS.get(tier, Color.WHITE)
        var label := "%s  [%s]" % [b.get("display_name", "Unknown"), tier]
        _list.add_item(label)
        _list.set_item_custom_fg_color(_list.item_count - 1, color)
        _biome_ids.append(b.get("id"))


func _on_item_selected(idx: int) -> void:
    if idx < 0 or idx >= _biome_ids.size():
        return
    biome_selected.emit(_biome_ids[idx])


func _on_refresh_pressed() -> void:
    # Handled by parent dashboard
    get_parent().get_parent().request_refresh()
```

- [ ] **Step 2: Replace `biome_dashboard.tscn` with split layout**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=3 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_list_panel.gd" id="2_list"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Split" type="HSplitContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
split_offset = 240

[node name="BiomeListPanel" type="VBoxContainer" parent="Split"]
custom_minimum_size = Vector2(200, 0)
layout_mode = 2
script = ExtResource("2_list")

[node name="DetailPanel" type="PanelContainer" parent="Split"]
layout_mode = 2
size_flags_horizontal = 3

[node name="DetailPlaceholder" type="Label" parent="Split/DetailPanel"]
layout_mode = 2
text = "Select a biome from the list"
```

- [ ] **Step 3: Update `biome_dashboard.gd` to wire the list**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Wires list → detail selection.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository

@onready var _list: BiomeListPanel = $Split/BiomeListPanel
@onready var _detail_placeholder: Label = $Split/DetailPanel/DetailPlaceholder


func _ready() -> void:
    repository = BiomeRepository.new()
    _list.biome_selected.connect(_on_biome_selected)
    request_refresh()


func request_refresh() -> void:
    repository.refresh()
    _list.populate(repository.biomes)
    print("[BiomeDashboard] %d biomes loaded." % repository.biomes.size())


func _on_biome_selected(id: StringName) -> void:
    _detail_placeholder.text = "Selected: %s" % id
```

- [ ] **Step 4: Smoke test in editor**

1. Reload Godot editor (File → Reload All / or restart).
2. Click Biome Dashboard tab.
3. Expect: 9 biomes listed in sidebar (ceo, cloud, fleshtek, fleshtek_outpost, gym, kantine, recycling, server_biome, wave).
4. Click CEO → placeholder updates to "Selected: ceo".
5. Click `⟳ Refresh` → output log shows `[BiomeDashboard] 9 biomes loaded.`

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/
git commit -m "feat(biome_dashboard): BiomeListPanel sidebar with 9 biomes"
```

---

#### Task 9: BiomeDetailPanel + SectionBase + HeaderSection

Replaces the placeholder in the detail pane with a ScrollContainer + VBox that holds section instances. Introduces `SectionBase` as a common parent, and implements the first section (`HeaderSection`) to establish the pattern.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/section_base.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/header_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`

- [ ] **Step 1: Create `SectionBase`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/section_base.gd`
```gdscript
#### SectionBase — parent class for every detail section.
#### Every section gets a BiomeView dict and rebuilds itself on `set_biome(view)`.
@tool
class_name BiomeDashboardSectionBase
extends PanelContainer

var view: Dictionary = {}


func set_biome(v: Dictionary) -> void:
    view = v
    _rebuild()


func _rebuild() -> void:
    push_error("SectionBase._rebuild not overridden in %s" % get_script().resource_path)
```

- [ ] **Step 2: Create `HeaderSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/header_section.gd`
```gdscript
#### HeaderSection — name, tier, arena-type, metrics, description, tags.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var bd = view.get("data")
    var scraped: Dictionary = view.get("scraped", {})

    var name_lbl := Label.new()
    name_lbl.text = bd.display_name if bd else String(view.get("id", ""))
    name_lbl.add_theme_font_size_override("font_size", 22)
    _vbox.add_child(name_lbl)

    var sub := Label.new()
    sub.text = "Tier: %s   ·   Script: %s" % [
        (bd.tier if bd else "?"),
        String(view.get("arena_main_script", "")).get_file(),
    ]
    sub.modulate = Color(0.75, 0.78, 0.82)
    _vbox.add_child(sub)

    var metrics := Label.new()
    metrics.text = "MAX_ENEMIES: %s  ·  SPAWN: %s–%s  ·  WAVE_DURATION: %ss" % [
        scraped.get("max_enemies", "?"),
        scraped.get("spawn_distance_min", "?"),
        scraped.get("spawn_distance_max", "?"),
        scraped.get("wave_duration", "?"),
    ]
    metrics.modulate = Color(0.6, 0.65, 0.7)
    _vbox.add_child(metrics)

    if bd and bd.description != "":
        var desc := Label.new()
        desc.text = bd.description
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        _vbox.add_child(desc)

    if bd and bd.tags.size() > 0:
        var tag_line := Label.new()
        tag_line.text = "Tags: " + ", ".join(bd.tags)
        tag_line.modulate = Color(0.55, 0.8, 1.0)
        _vbox.add_child(tag_line)
```

- [ ] **Step 3: Create `BiomeDetailPanel`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
#### BiomeDetailPanel — right pane. Hosts section instances inside a ScrollContainer.
#### Sections are added one-per-task. Task 9 ships with HeaderSection.
@tool
class_name BiomeDetailPanel
extends ScrollContainer

const HeaderSection := preload("res://addons/biome_dashboard/ui/sections/header_section.gd")

var _vbox: VBoxContainer
var _sections: Array = []


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.add_theme_constant_override("separation", 12)
    add_child(_vbox)
    _build_sections()


func _build_sections() -> void:
    _sections.clear()
    for script in [HeaderSection]:
        var section = script.new()
        section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vbox.add_child(section)
        _sections.append(section)


func show_biome(view: Dictionary) -> void:
    for section in _sections:
        section.set_biome(view)


func clear() -> void:
    for section in _sections:
        section.set_biome({})
```

- [ ] **Step 4: Update the scene — replace placeholder with DetailPanel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.tscn`
```
[gd_scene load_steps=4 format=3 uid="uid://bbiome_dashboard_root"]

[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_dashboard.gd" id="1_script"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_list_panel.gd" id="2_list"]
[ext_resource type="Script" path="res://addons/biome_dashboard/ui/biome_detail_panel.gd" id="3_detail"]

[node name="BiomeDashboard" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
script = ExtResource("1_script")

[node name="Split" type="HSplitContainer" parent="."]
layout_mode = 1
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
split_offset = 240

[node name="BiomeListPanel" type="VBoxContainer" parent="Split"]
custom_minimum_size = Vector2(200, 0)
layout_mode = 2
script = ExtResource("2_list")

[node name="BiomeDetailPanel" type="ScrollContainer" parent="Split"]
layout_mode = 2
size_flags_horizontal = 3
script = ExtResource("3_detail")
```

- [ ] **Step 5: Update `biome_dashboard.gd` to wire detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_dashboard.gd`
```gdscript
#### BiomeDashboard — root Control for the Main-Screen tab.
#### Wires list → detail selection.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository

@onready var _list: BiomeListPanel = $Split/BiomeListPanel
@onready var _detail: BiomeDetailPanel = $Split/BiomeDetailPanel


func _ready() -> void:
    repository = BiomeRepository.new()
    _list.biome_selected.connect(_on_biome_selected)
    request_refresh()


func request_refresh() -> void:
    repository.refresh()
    _list.populate(repository.biomes)
    _detail.clear()
    print("[BiomeDashboard] %d biomes loaded." % repository.biomes.size())


func _on_biome_selected(id: StringName) -> void:
    var view := repository.get_biome(id)
    if view.is_empty():
        _detail.clear()
        return
    _detail.show_biome(view)
```

- [ ] **Step 6: Smoke test**

1. Reload Godot editor, open Biome Dashboard tab.
2. Click CEO — right side shows: name, tier, script-file name, metrics row.
3. Click another biome — header updates.

- [ ] **Step 7: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/
git commit -m "feat(biome_dashboard): detail panel + SectionBase + HeaderSection"
```

---

#### Task 10: BossesSection

Card per boss with role-tag badges, parsed phase-description block, expandable "Technical Constants".

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `BossesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
```gdscript
#### BossesSection — one card per boss discovered in the biome's arena-main script.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 8)
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "⚔ Bosses"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var boss_paths: Array = view.get("boss_scene_paths", [])
    if boss_paths.is_empty():
        var empty := Label.new()
        empty.text = "(no boss scenes referenced in arena-main)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    for scene_path in boss_paths:
        _vbox.add_child(_build_boss_card(scene_path))


func _build_boss_card(scene_path: String) -> Control:
    var card := PanelContainer.new()
    var inner := VBoxContainer.new()
    inner.add_theme_constant_override("separation", 4)
    card.add_child(inner)

    # Infer the script path: same dir + basename + .gd
    var script_path := scene_path.replace(".tscn", ".gd")
    var boss_key := script_path.get_file().replace(".gd", "")

    var title := Label.new()
    title.text = boss_key.capitalize()
    title.add_theme_font_size_override("font_size", 16)
    inner.add_child(title)

    var link := LinkButton.new()
    link.text = script_path.get_file() + "  ↗"
    link.pressed.connect(func():
        EditorInterface.edit_script(load(script_path))
        EditorInterface.set_main_screen_editor("Script"))
    inner.add_child(link)

    # Parse doc block
    var doc: Dictionary = BossDocParser.parse(script_path) if ResourceLoader.exists(script_path) else {}
    if doc.has("description") and String(doc["description"]) != "":
        var desc := Label.new()
        desc.text = doc["description"]
        desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        desc.modulate = Color(0.85, 0.87, 0.9)
        inner.add_child(desc)

    var phases: Array = doc.get("phases", [])
    for p in phases:
        var phase_label := Label.new()
        phase_label.text = "%s (%s): %s" % [p.get("label"), p.get("condition"), p.get("body")]
        phase_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        phase_label.modulate = Color(1.0, 0.7, 0.4)
        inner.add_child(phase_label)

    return card


const BossDocParser := preload("res://addons/biome_dashboard/data/boss_doc_parser.gd")
```

- [ ] **Step 2: Register in `biome_detail_panel.gd`**

Modify the `_build_sections()` loop:
Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd` — replace the section-list line:
```gdscript
const HeaderSection := preload("res://addons/biome_dashboard/ui/sections/header_section.gd")
const BossesSection := preload("res://addons/biome_dashboard/ui/sections/bosses_section.gd")
```
And:
```gdscript
func _build_sections() -> void:
    _sections.clear()
    for script in [HeaderSection, BossesSection]:
        var section = script.new()
        section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        _vbox.add_child(section)
        _sections.append(section)
```

- [ ] **Step 3: Smoke test**

1. Reload editor, open Dashboard, click CEO.
2. Expect: boss card shows `ceo_mech` with link, description + phases if the boss `.gd` has a doc-block.
3. Click the `↗` link → editor jumps to the boss script.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): BossesSection with parsed doc-block + script links"
```

---

#### Task 11: EnemiesSection

Table showing enemies in the biome's `ENEMY_SCENES` + `extra_enemy_ids` minus `disabled_enemy_ids`. Each row has combat-type color badge, size, tier, tags.

Edit-modal wiring comes in Task 17; `+ assign` button wired in Task 16.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `EnemiesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
```gdscript
#### EnemiesSection — table of enemies assigned to this biome.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const COMBAT_COLORS := {
    0: Color(0.3, 0.6, 1.0),   # melee
    1: Color(1.0, 0.6, 0.3),   # ranged
    2: Color(0.8, 0.4, 1.0),   # summoner
    3: Color(0.8, 0.4, 1.0),   # support
    4: Color(1.0, 0.3, 0.3),   # hazard
    5: Color(0.7, 0.7, 0.7),   # mixed
}
const COMBAT_LABELS := ["melee", "ranged", "summoner", "support", "hazard", "mixed"]
const SIZE_LABELS := ["small", "medium", "large", "boss-sized"]
const TIER_LABELS := ["trash", "elite", "mini-boss"]

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    _vbox.add_theme_constant_override("separation", 2)
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "👥 Enemies"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var ids := _resolve_enemy_ids()
    if ids.is_empty():
        var empty := Label.new()
        empty.text = "(no enemies)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    var header_row := _build_row(["ENEMY", "COMBAT", "SIZE", "TIER", "TAGS"], Color(0.5, 0.5, 0.55))
    _vbox.add_child(header_row)

    for id in ids:
        _vbox.add_child(_build_enemy_row(id))


func _resolve_enemy_ids() -> Array[String]:
    var bd = view.get("data")
    var from_code: Array = view.get("enemy_scene_keys", [])
    var merged: Array[String] = []
    for k in from_code:
        merged.append(String(k))
    if bd:
        for x in bd.extra_enemy_ids:
            if not merged.has(String(x)):
                merged.append(String(x))
        var disabled := []
        for d in bd.disabled_enemy_ids:
            disabled.append(String(d))
        merged = merged.filter(func(e): return not disabled.has(e))
    return merged


func _build_enemy_row(id: String) -> Control:
    var md := _lookup_metadata(id)
    var combat := int(md.combat_type) if md else 0
    var size_i := int(md.size_class) if md else 1
    var tier := int(md.difficulty_tier) if md else 0
    var tags := md.tags if md else PackedStringArray()

    var row := HBoxContainer.new()
    row.add_child(_cell_text(id, Color.WHITE, 200))
    row.add_child(_cell_text(COMBAT_LABELS[combat], COMBAT_COLORS[combat], 90))
    row.add_child(_cell_text(SIZE_LABELS[size_i], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(TIER_LABELS[tier], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(", ".join(tags), Color(0.5, 0.55, 0.65), 300))
    return row


func _build_row(texts: Array, color: Color) -> Control:
    var row := HBoxContainer.new()
    for t in texts:
        row.add_child(_cell_text(String(t), color, 90 if t != texts[0] else 200))
    return row


func _cell_text(text: String, color: Color, min_w: int) -> Control:
    var lbl := Label.new()
    lbl.text = text
    lbl.modulate = color
    lbl.custom_minimum_size.x = min_w
    return lbl


func _lookup_metadata(id: String):
    # Find the dashboard to reach the repository (parent → detail panel → dashboard root)
    var root := _find_dashboard_root()
    if root == null:
        return null
    var cat: Dictionary = root.repository.enemy_catalog
    if cat.has(id):
        return cat[id].get("metadata")
    return null


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
Add at top:
```gdscript
const EnemiesSection := preload("res://addons/biome_dashboard/ui/sections/enemies_section.gd")
```
And update the sections loop:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click CEO.
2. Expect: table with columns `ENEMY / COMBAT / SIZE / TIER / TAGS`, populated from CEO's `ENEMY_SCENES` dict.
3. All entries default to `melee / medium / trash / (empty tags)` until edited.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): EnemiesSection table with combat-type color coding"
```

---

#### Task 12: DecorationsSection

Thumbnail grid of PNG decorations, size-class badge per tile.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `DecorationsSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
```gdscript
#### DecorationsSection — thumbnail grid of PNG decorations assigned to this biome.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const SIZE_LABELS := ["S", "M", "L"]

var _vbox: VBoxContainer
var _grid: GridContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)

    var heading := Label.new()
    heading.text = "🪴 Decorations"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    _grid = GridContainer.new()
    _grid.columns = 6
    _grid.add_theme_constant_override("h_separation", 6)
    _grid.add_theme_constant_override("v_separation", 6)
    _vbox.add_child(_grid)


func _rebuild() -> void:
    for c in _grid.get_children():
        c.queue_free()

    var ids := _resolve_decoration_ids()
    if ids.is_empty():
        var empty := Label.new()
        empty.text = "(none)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _grid.add_child(empty)
        return

    for id in ids:
        _grid.add_child(_build_tile(id))


func _resolve_decoration_ids() -> Array[String]:
    # Derive biome id → look up decorations whose home_biomes includes it
    var biome_id := String(view.get("id", ""))
    var root := _find_dashboard_root()
    if root == null:
        return []
    var cat: Dictionary = root.repository.decoration_catalog

    var bd = view.get("data")
    var result: Array[String] = []
    for key in cat.keys():
        var md = cat[key].get("metadata")
        if md and Array(md.home_biomes).has(biome_id):
            result.append(String(key))
    if bd:
        for x in bd.extra_decoration_ids:
            if not result.has(String(x)):
                result.append(String(x))
        var disabled := []
        for d in bd.disabled_decoration_ids:
            disabled.append(String(d))
        result = result.filter(func(e): return not disabled.has(e))
    return result


func _build_tile(id: String) -> Control:
    var root := _find_dashboard_root()
    var cat: Dictionary = root.repository.decoration_catalog
    var md = cat.get(id, {}).get("metadata")
    var path: String = md.asset_path if md else ""

    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(96, 96)
    var v := VBoxContainer.new()
    panel.add_child(v)

    if path != "" and ResourceLoader.exists(path):
        var tex: Texture2D = load(path)
        var rect := TextureRect.new()
        rect.texture = tex
        rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        rect.custom_minimum_size = Vector2(72, 72)
        v.add_child(rect)
    else:
        var placeholder := Label.new()
        placeholder.text = "?"
        v.add_child(placeholder)

    var badge := Label.new()
    var sz := int(md.size_class) if md else 1
    badge.text = "%s · %s" % [id.substr(0, 10), SIZE_LABELS[sz]]
    badge.add_theme_font_size_override("font_size", 9)
    badge.modulate = Color(0.6, 0.6, 0.6)
    v.add_child(badge)

    return panel


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
Add preload + include in loop:
```gdscript
const DecorationsSection := preload("res://addons/biome_dashboard/ui/sections/decorations_section.gd")
```
Update:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection, DecorationsSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click CEO.
2. Expect grid of thumbnails (PNGs from `assets/sliced_assets/<biome>/objects/` if they exist).
3. Empty state for biomes with no decorations.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): DecorationsSection thumbnail grid"
```

---

#### Task 13: DestructiblesSection + FloorSection

Destructibles: a compact list with name + scene link. HP/Drops come from `@export` on scene root — out of scope to auto-scrape cleanly; we show a placeholder and link.

Floor: floor-class name + link to `<biome>_floor.gd`.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `DestructiblesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
```gdscript
#### DestructiblesSection — list of scenes whose root extends DestructibleDecoration.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "💥 Destructibles"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var root := _find_dashboard_root()
    if root == null:
        return
    var bd = view.get("data")
    var cat: Dictionary = root.repository.destructible_catalog
    var items: Array[String] = []
    for k in cat.keys():
        items.append(String(k))
    if bd:
        for x in bd.extra_destructible_ids:
            if not items.has(String(x)):
                items.append(String(x))
        var disabled := []
        for d in bd.disabled_destructible_ids:
            disabled.append(String(d))
        items = items.filter(func(e): return not disabled.has(e))

    if items.is_empty():
        var empty := Label.new()
        empty.text = "(none)"
        empty.modulate = Color(0.5, 0.5, 0.55)
        _vbox.add_child(empty)
        return

    for id in items:
        var md = cat.get(id, {}).get("metadata")
        var path: String = md.asset_path if md else ""
        var row := HBoxContainer.new()
        var name_lbl := Label.new()
        name_lbl.text = id
        name_lbl.custom_minimum_size.x = 220
        row.add_child(name_lbl)
        if path != "":
            var link := LinkButton.new()
            link.text = path.get_file() + "  ↗"
            link.pressed.connect(func():
                EditorInterface.edit_script(load(path))
                EditorInterface.set_main_screen_editor("Script"))
            row.add_child(link)
        _vbox.add_child(row)


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 2: Implement `FloorSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd`
```gdscript
#### FloorSection — shows the Floor class name referenced by _create_floor()
#### and a link to the corresponding *_floor.gd script.
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

var _vbox: VBoxContainer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "🟦 Floor / Tiles"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var biome_id := String(view.get("id", ""))
    # Guess path: scripts/rooms/<id>_floor.gd
    var floor_script := "res://scripts/rooms/%s_floor.gd" % biome_id
    if not ResourceLoader.exists(floor_script):
        var info := Label.new()
        info.text = "No floor script at %s" % floor_script.get_file()
        info.modulate = Color(0.55, 0.55, 0.55)
        _vbox.add_child(info)
        return

    var class_label := Label.new()
    class_label.text = "Script: %s" % floor_script.get_file()
    _vbox.add_child(class_label)

    var link := LinkButton.new()
    link.text = "Open %s ↗" % floor_script.get_file()
    link.pressed.connect(func():
        EditorInterface.edit_script(load(floor_script))
        EditorInterface.set_main_screen_editor("Script"))
    _vbox.add_child(link)
```

- [ ] **Step 3: Register both in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
const DestructiblesSection := preload("res://addons/biome_dashboard/ui/sections/destructibles_section.gd")
const FloorSection := preload("res://addons/biome_dashboard/ui/sections/floor_section.gd")
```
Update:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection,
               DecorationsSection, DestructiblesSection, FloorSection]:
```

- [ ] **Step 4: Smoke test**

1. Reload editor, click CEO, then Gym.
2. Expect `💥 Destructibles` list (may be small or empty — OK).
3. Expect `🟦 Floor / Tiles` with link to the respective `*_floor.gd`.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/floor_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): DestructiblesSection + FloorSection"
```

---

#### Task 14: SoundtrackSection

Two side-by-side panels (arena tracks, boss tracks). Each track row: ▶ · name · length · ✕ · ≡ (reorder). `+ add track` button. In-editor audio preview player.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`

- [ ] **Step 1: Implement `SoundtrackSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd`
```gdscript
#### SoundtrackSection — two lists: arena tracks, boss tracks.
#### Previews use a local AudioStreamPlayer (editor-side only).
@tool
extends "res://addons/biome_dashboard/ui/section_base.gd"

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

var _vbox: VBoxContainer
var _preview_player: AudioStreamPlayer


func _ready() -> void:
    _vbox = VBoxContainer.new()
    add_child(_vbox)

    _preview_player = AudioStreamPlayer.new()
    add_child(_preview_player)


func _rebuild() -> void:
    for c in _vbox.get_children():
        c.queue_free()

    var heading := Label.new()
    heading.text = "🎵 Soundtrack"
    heading.add_theme_font_size_override("font_size", 14)
    heading.modulate = Color(0.6, 0.65, 0.75)
    _vbox.add_child(heading)

    var bd = view.get("data")
    if bd == null:
        return

    var split := HBoxContainer.new()
    split.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _vbox.add_child(split)

    split.add_child(_build_track_column("Arena Tracks", bd, "arena_tracks"))
    split.add_child(_build_track_column("Boss Tracks", bd, "boss_tracks"))


func _build_track_column(title: String, bd, prop_name: String) -> Control:
    var col := VBoxContainer.new()
    col.size_flags_horizontal = Control.SIZE_EXPAND_FILL

    var title_lbl := Label.new()
    title_lbl.text = "%s (%d)" % [title, bd.get(prop_name).size()]
    col.add_child(title_lbl)

    var tracks: Array = bd.get(prop_name)
    for i in range(tracks.size()):
        col.add_child(_build_track_row(bd, prop_name, i, tracks[i]))

    var add_btn := Button.new()
    add_btn.text = "+ add track"
    add_btn.pressed.connect(func(): _open_add_dialog(bd, prop_name))
    col.add_child(add_btn)

    return col


func _build_track_row(bd, prop_name: String, idx: int, stream: AudioStream) -> Control:
    var row := HBoxContainer.new()
    var play_btn := Button.new()
    play_btn.text = "▶"
    play_btn.custom_minimum_size = Vector2(32, 0)
    play_btn.pressed.connect(func(): _play_preview(stream))
    row.add_child(play_btn)

    var name_lbl := Label.new()
    var path := _stream_path(stream)
    name_lbl.text = _shorten(path.get_file())
    name_lbl.custom_minimum_size.x = 200
    row.add_child(name_lbl)

    var len_lbl := Label.new()
    len_lbl.text = "%.0fs" % (stream.get_length() if stream else 0.0)
    len_lbl.custom_minimum_size.x = 48
    row.add_child(len_lbl)

    var del_btn := Button.new()
    del_btn.text = "✕"
    del_btn.pressed.connect(func(): _remove_track(bd, prop_name, idx))
    row.add_child(del_btn)

    var up_btn := Button.new()
    up_btn.text = "↑"
    up_btn.disabled = idx == 0
    up_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx - 1))
    row.add_child(up_btn)

    var down_btn := Button.new()
    down_btn.text = "↓"
    down_btn.disabled = idx >= bd.get(prop_name).size() - 1
    down_btn.pressed.connect(func(): _reorder(bd, prop_name, idx, idx + 1))
    row.add_child(down_btn)

    return row


func _shorten(fname: String) -> String:
    var stripped := fname.replace("ClawMachineGames - ", "").replace("MMC OST - ", "").replace(".mp3", "")
    if stripped.length() > 40:
        stripped = stripped.substr(0, 37) + "…"
    return stripped


func _stream_path(stream: AudioStream) -> String:
    return stream.resource_path if stream else ""


func _play_preview(stream: AudioStream) -> void:
    _preview_player.stop()
    _preview_player.stream = stream
    _preview_player.play()


func _remove_track(bd, prop_name: String, idx: int) -> void:
    var arr: Array = bd.get(prop_name)
    arr.remove_at(idx)
    bd.set(prop_name, arr)
    _persist(bd)
    _rebuild()


func _reorder(bd, prop_name: String, from_idx: int, to_idx: int) -> void:
    var arr: Array = bd.get(prop_name)
    if to_idx < 0 or to_idx >= arr.size():
        return
    var tmp = arr[from_idx]
    arr[from_idx] = arr[to_idx]
    arr[to_idx] = tmp
    bd.set(prop_name, arr)
    _persist(bd)
    _rebuild()


func _open_add_dialog(bd, prop_name: String) -> void:
    var dlg := EditorFileDialog.new()
    dlg.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILES
    dlg.access = EditorFileDialog.ACCESS_RESOURCES
    dlg.current_dir = "res://assets/music/"
    dlg.filters = PackedStringArray(["*.mp3 ; MP3", "*.ogg ; OGG", "*.wav ; WAV"])
    dlg.files_selected.connect(func(paths: PackedStringArray):
        var arr: Array = bd.get(prop_name)
        for p in paths:
            var s: AudioStream = load(p)
            if s != null:
                arr.append(s)
        bd.set(prop_name, arr)
        _persist(bd)
        _rebuild()
        dlg.queue_free())
    dlg.canceled.connect(func(): dlg.queue_free())
    EditorInterface.get_base_control().add_child(dlg)
    dlg.popup_centered_ratio(0.7)


func _persist(bd) -> void:
    SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
```

- [ ] **Step 2: Register in detail panel**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd`
```gdscript
const SoundtrackSection := preload("res://addons/biome_dashboard/ui/sections/soundtrack_section.gd")
```
Update sections loop — insert SoundtrackSection between Destructibles and Floor:
```gdscript
for script in [HeaderSection, BossesSection, EnemiesSection,
               DecorationsSection, DestructiblesSection,
               SoundtrackSection, FloorSection]:
```

- [ ] **Step 3: Smoke test**

1. Reload editor, click Gym.
2. Expect `🎵 Soundtrack` section with two columns, empty to start.
3. Click `+ add track` under Arena Tracks → file picker opens in `res://assets/music/`.
4. Select 2 mp3s → they appear in the list with name + length.
5. Click ▶ on one → audio plays in editor.
6. Click ✕ → row removed.
7. Use ↑/↓ → order changes.
8. Close and reopen editor — tracks persist.

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/sections/soundtrack_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/biome_detail_panel.gd
git commit -m "feat(biome_dashboard): SoundtrackSection with preview + add/remove/reorder"
```

---

#### Task 15: Asset Picker (reusable dialog)

One `AssetPicker` class that drives `+ assign enemy`, `+ assign decoration`, and `+ assign destructible`. Enables L2 assignment in the EnemiesSection / DecorationsSection / DestructiblesSection by adding handler buttons.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/pickers/asset_picker.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd` (add button + wire)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd` (add button + wire)
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd` (add button + wire)

- [ ] **Step 1: Implement `AssetPicker`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/pickers/asset_picker.gd`
```gdscript
#### AssetPicker — generic single-select dialog for enemies/decorations/destructibles.
#### Emits `asset_selected(id: String)` when user picks one.
@tool
class_name BiomeDashboardAssetPicker
extends AcceptDialog

signal asset_selected(id: String)

var _candidates: Array[String] = []
var _filter_edit: LineEdit
var _list: ItemList


func _ready() -> void:
    title = "Select asset"
    min_size = Vector2(400, 420)

    var v := VBoxContainer.new()
    add_child(v)

    _filter_edit = LineEdit.new()
    _filter_edit.placeholder_text = "Search…"
    _filter_edit.text_changed.connect(_on_filter_changed)
    v.add_child(_filter_edit)

    _list = ItemList.new()
    _list.size_flags_vertical = Control.SIZE_EXPAND_FILL
    _list.item_activated.connect(_on_item_activated)
    v.add_child(_list)

    get_ok_button().pressed.connect(_on_ok)


func set_candidates(ids: Array[String]) -> void:
    _candidates = ids
    _refresh_list("")


func _refresh_list(filter: String) -> void:
    _list.clear()
    var needle := filter.to_lower()
    for id in _candidates:
        if needle == "" or id.to_lower().find(needle) >= 0:
            _list.add_item(id)


func _on_filter_changed(text: String) -> void:
    _refresh_list(text)


func _on_item_activated(idx: int) -> void:
    asset_selected.emit(_list.get_item_text(idx))
    hide()


func _on_ok() -> void:
    var sel := _list.get_selected_items()
    if sel.size() > 0:
        asset_selected.emit(_list.get_item_text(sel[0]))
```

- [ ] **Step 2: Wire `+ assign` in `EnemiesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
Add preload and extend `_rebuild()` to put a `+ assign` button above the table:
```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

In `_rebuild()`, BEFORE the `for id in ids:` loop, insert:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign enemy"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

And add these handlers at the bottom of the script:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var existing := _resolve_enemy_ids()
    var all: Array[String] = []
    for k in root.repository.enemy_catalog.keys():
        var s := String(k)
        if not existing.has(s):
            all.append(s)
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_enemy_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_enemy_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_enemy_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_enemy_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 3: Wire `+ assign` in `DecorationsSection`**

Apply the same pattern to `decorations_section.gd`. Above the grid in `_rebuild()`, add a button row with `+ assign decoration`. On click, show picker with all decorations not already in this biome. On select, append to `bd.extra_decoration_ids`, save, rebuild.

Key code additions in `decorations_section.gd` (add to imports and inside `_ready` add a button above the grid; wire handler analogous to enemies section above).

```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

Add in `_ready()` BEFORE `_grid = GridContainer.new()`:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign decoration"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

Handlers at bottom:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var existing := _resolve_decoration_ids()
    var all: Array[String] = []
    for k in root.repository.decoration_catalog.keys():
        var s := String(k)
        if not existing.has(s):
            all.append(s)
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_deco_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_deco_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_decoration_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_decoration_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 4: Wire `+ assign` in `DestructiblesSection`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd`
Same pattern — add preloads, button in `_rebuild()` after heading, handlers at bottom:

```gdscript
const AssetPicker := preload("res://addons/biome_dashboard/ui/pickers/asset_picker.gd")
const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")
```

Insert in `_rebuild()` right after the `heading` label is added:
```gdscript
    var add_btn := Button.new()
    add_btn.text = "+ assign destructible"
    add_btn.pressed.connect(_on_add_pressed)
    _vbox.add_child(add_btn)
```

At bottom:
```gdscript
func _on_add_pressed() -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var picker := AssetPicker.new()
    var bd = view.get("data")
    var existing_arr: Array[String] = []
    var cat: Dictionary = root.repository.destructible_catalog
    for k in cat.keys():
        existing_arr.append(String(k))
    if bd:
        for x in bd.extra_destructible_ids:
            if not existing_arr.has(String(x)):
                existing_arr.append(String(x))
    var all: Array[String] = []
    for k in cat.keys():
        if not existing_arr.has(String(k)):
            all.append(String(k))
    picker.set_candidates(all)
    picker.asset_selected.connect(_on_destructible_picked)
    EditorInterface.get_base_control().add_child(picker)
    picker.popup_centered()


func _on_destructible_picked(id: String) -> void:
    var bd = view.get("data")
    if bd == null:
        return
    var arr := PackedStringArray(bd.extra_destructible_ids)
    if not arr.has(id):
        arr.append(id)
        bd.extra_destructible_ids = arr
        SidecarLoader.save(bd, "res://data/biome_dashboard/biomes/%s.tres" % String(bd.id))
    _rebuild()
```

- [ ] **Step 5: Smoke test**

1. Reload editor, click CEO.
2. Click `+ assign enemy` → picker with all non-CEO enemies opens.
3. Search for `gy_`, double-click `gy_cardio_zombie`.
4. Zombie appears in CEO's enemy list.
5. Restart editor → persistent.
6. Repeat for decorations and destructibles.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/pickers/ \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/destructibles_section.gd
git commit -m "feat(biome_dashboard): AssetPicker + assign for enemies/decorations/destructibles"
```

---

#### Task 16: Metadata Edit Modal (generic)

One reusable modal that handles editing `EnemyMetadata`, `BossMetadata`, and `ObjectMetadata`. Sections wire `⋯` / card-click to open it.

**Files:**
- Create: `meat-machine-cycle/addons/biome_dashboard/ui/modals/metadata_edit_modal.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
- Modify: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`

- [ ] **Step 1: Implement `MetadataEditModal`**

Path: `meat-machine-cycle/addons/biome_dashboard/ui/modals/metadata_edit_modal.gd`
```gdscript
#### MetadataEditModal — generic editor for any sidecar Resource with @export properties.
#### Auto-introspects the resource and renders appropriate controls per property type.
@tool
class_name BiomeDashboardMetadataEditModal
extends AcceptDialog

const SidecarLoader := preload("res://addons/biome_dashboard/data/sidecar_loader.gd")

signal saved(resource: Resource)

var _resource: Resource
var _save_path: String
var _vbox: VBoxContainer
var _fields: Dictionary = {}  # prop_name -> Control


func _ready() -> void:
    title = "Edit Metadata"
    min_size = Vector2(480, 420)
    var scroll := ScrollContainer.new()
    scroll.custom_minimum_size = Vector2(460, 380)
    add_child(scroll)
    _vbox = VBoxContainer.new()
    _vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    scroll.add_child(_vbox)
    get_ok_button().pressed.connect(_on_save)


func configure(resource: Resource, save_path: String) -> void:
    _resource = resource
    _save_path = save_path
    _build_fields()


func _build_fields() -> void:
    for c in _vbox.get_children():
        c.queue_free()
    _fields.clear()

    for prop in _resource.get_property_list():
        if prop.usage & PROPERTY_USAGE_EDITOR == 0:
            continue
        if prop.name.begins_with("_") or prop.name in ["resource_local_to_scene", "resource_name", "resource_path", "script"]:
            continue
        _vbox.add_child(_build_field(prop))


func _build_field(prop: Dictionary) -> Control:
    var row := HBoxContainer.new()
    var lbl := Label.new()
    lbl.text = prop.name
    lbl.custom_minimum_size.x = 140
    row.add_child(lbl)

    var value = _resource.get(prop.name)
    var control: Control

    match prop.type:
        TYPE_STRING, TYPE_STRING_NAME:
            var edit := LineEdit.new()
            edit.text = String(value)
            edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            control = edit
        TYPE_INT:
            if prop.hint == PROPERTY_HINT_ENUM:
                var opt := OptionButton.new()
                var options := String(prop.hint_string).split(",")
                for o in options:
                    opt.add_item(o)
                opt.selected = int(value)
                control = opt
            else:
                var spin := SpinBox.new()
                spin.value = int(value)
                control = spin
        TYPE_PACKED_STRING_ARRAY:
            var edit := LineEdit.new()
            edit.text = ", ".join(value)
            edit.placeholder_text = "comma-separated"
            edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            control = edit
        _:
            var lbl2 := Label.new()
            lbl2.text = "(%s — read-only)" % type_string(prop.type)
            control = lbl2

    row.add_child(control)
    _fields[prop.name] = control
    return row


func _on_save() -> void:
    for prop_name in _fields.keys():
        var ctrl = _fields[prop_name]
        var prop_type := typeof(_resource.get(prop_name))
        if ctrl is LineEdit:
            if prop_type == TYPE_PACKED_STRING_ARRAY:
                var parts = (ctrl as LineEdit).text.split(",", false)
                var trimmed := PackedStringArray()
                for p in parts:
                    var t := String(p).strip_edges()
                    if t != "":
                        trimmed.append(t)
                _resource.set(prop_name, trimmed)
            elif prop_type == TYPE_STRING_NAME:
                _resource.set(prop_name, StringName((ctrl as LineEdit).text))
            else:
                _resource.set(prop_name, (ctrl as LineEdit).text)
        elif ctrl is OptionButton:
            _resource.set(prop_name, (ctrl as OptionButton).selected)
        elif ctrl is SpinBox:
            _resource.set(prop_name, int((ctrl as SpinBox).value))
    SidecarLoader.save(_resource, _save_path)
    saved.emit(_resource)
```

- [ ] **Step 2: Wire in `EnemiesSection`** — clickable row opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

Modify `_build_enemy_row()` to make the row clickable via `gui_input`:
Replace the function body with:
```gdscript
    var row := HBoxContainer.new()
    row.mouse_filter = Control.MOUSE_FILTER_STOP
    row.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _on_enemy_row_clicked(id))

    row.add_child(_cell_text(id, Color.WHITE, 200))
    row.add_child(_cell_text(COMBAT_LABELS[combat], COMBAT_COLORS[combat], 90))
    row.add_child(_cell_text(SIZE_LABELS[size_i], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(TIER_LABELS[tier], Color(0.7, 0.7, 0.7), 90))
    row.add_child(_cell_text(", ".join(tags), Color(0.5, 0.55, 0.65), 300))
    return row
```

Add handler at bottom:
```gdscript
func _on_enemy_row_clicked(id: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.enemy_catalog.get(id, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/enemies/%s.tres" % id)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()
```

- [ ] **Step 3: Wire in `BossesSection`** — clickable card opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

In `_build_boss_card()`, add an "Edit Metadata" button below the phase labels:
```gdscript
    var edit_btn := Button.new()
    edit_btn.text = "Edit Metadata"
    edit_btn.pressed.connect(func(): _open_edit_modal(boss_key))
    inner.add_child(edit_btn)
```

Handler:
```gdscript
func _open_edit_modal(boss_key: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.boss_catalog.get(boss_key, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/bosses/%s.tres" % boss_key)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()


func _find_dashboard_root():
    var n: Node = self
    while n != null:
        if n.has_method("request_refresh"):
            return n
        n = n.get_parent()
    return null
```

- [ ] **Step 4: Wire in `DecorationsSection`** — clickable tile opens modal

Path: `meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd`
Add preload:
```gdscript
const MetadataEditModal := preload("res://addons/biome_dashboard/ui/modals/metadata_edit_modal.gd")
```

In `_build_tile()`, keep `PanelContainer` (so children layout correctly) but make it clickable with `gui_input`:
```gdscript
    var panel := PanelContainer.new()
    panel.custom_minimum_size = Vector2(96, 96)
    panel.mouse_filter = Control.MOUSE_FILTER_STOP
    panel.gui_input.connect(func(event: InputEvent):
        if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
            _open_edit_modal(id))
```

Handler at bottom:
```gdscript
func _open_edit_modal(id: String) -> void:
    var root := _find_dashboard_root()
    if root == null:
        return
    var entry: Dictionary = root.repository.decoration_catalog.get(id, {})
    var md = entry.get("metadata")
    if md == null:
        return
    var modal := MetadataEditModal.new()
    EditorInterface.get_base_control().add_child(modal)
    modal.configure(md, "res://data/biome_dashboard/objects/%s.tres" % id)
    modal.saved.connect(func(_r): _rebuild())
    modal.popup_centered()
```

- [ ] **Step 5: Smoke test**

1. Reload editor, click CEO.
2. Click an enemy row → modal opens with combat / size / tier / tags fields.
3. Change combat to `ranged`, tags to `fast, elite`. Click OK.
4. Table now shows updated row (orange `ranged` color, tag text).
5. Restart editor — persists.
6. Same for a boss card and a decoration tile.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/addons/biome_dashboard/ui/modals/ \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/enemies_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/bosses_section.gd \
        meat-machine-cycle/addons/biome_dashboard/ui/sections/decorations_section.gd
git commit -m "feat(biome_dashboard): generic MetadataEditModal + wire into enemies/bosses/decorations"
```

---

#### Task 17: Game Integration — `WaveArenaMain._apply_biome_data()`

Adds a helper to the base class that loads the biome's `BiomeData.tres` and assigns `arena_tracks` / `boss_tracks` to `MusicManager`. Each of the 9 arena-main subclasses gains a one-line call in `_ready()`.

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`
- Modify: 9 × `meat-machine-cycle/scripts/rooms/*_arena_main.gd`

- [ ] **Step 1: Add helper to `WaveArenaMain`**

Path: `meat-machine-cycle/scripts/rooms/wave_arena_main.gd`
Find the `## ─── Subklasse-Hooks ───` line. Immediately above it, insert:
```gdscript
#### Load BiomeData sidecar for this arena and push tracks to MusicManager.
#### Subklassen sollten das in _ready() aufrufen, bevor sie ihr eigenes Setup machen.
func _apply_biome_data(biome_id: StringName) -> void:
    var path := "res://data/biome_dashboard/biomes/%s.tres" % String(biome_id)
    if not ResourceLoader.exists(path):
        push_warning("[WaveArenaMain] BiomeData missing for %s — MusicManager not configured." % biome_id)
        return
    var bd = ResourceLoader.load(path)
    if bd == null:
        return
    MusicManager.arena_tracks = bd.arena_tracks.duplicate()
    MusicManager.boss_tracks = bd.boss_tracks.duplicate()
```

- [ ] **Step 2: Add one-line call to each `*_arena_main.gd`**

For each of the following files, find the `_ready()` function (or add one that calls `super._ready()` if none exists) and insert `_apply_biome_data(&"<biome_id>")` as its first line. The biome_id matches the filename prefix.

Files and biome_ids:
- `ceo_arena_main.gd`           → `&"ceo"`
- `cloud_arena_main.gd`         → `&"cloud"`
- `fleshtek_arena_main.gd`      → `&"fleshtek"`
- `fleshtek_outpost_arena_main.gd` → `&"fleshtek_outpost"`
- `gym_arena_main.gd`           → `&"gym"`
- `kantine_arena_main.gd`       → `&"kantine"`
- `recycling_arena_main.gd`     → `&"recycling"`
- `server_biome_arena_main.gd`  → `&"server_biome"`
- `wave_arena_main.gd` — **SKIP** (parent class, no biome)

For each file, the pattern is:
```gdscript
func _ready() -> void:
    _apply_biome_data(&"<biome_id>")
    super._ready()
    # existing code below...
```

If the file does NOT override `_ready()`, override it:
```gdscript
func _ready() -> void:
    _apply_biome_data(&"<biome_id>")
    super._ready()
```

- [ ] **Step 3: Test the music plumbing manually**

1. Open Godot editor, run Biome Dashboard.
2. Click Gym → Soundtrack → add 1 arena track + 1 boss track, save.
3. Close dashboard, run the game, enter Gym arena.
4. Expect arena music plays (background). Once the first boss spawns, expect the boss track crossfades in (already wired via existing `MusicManager.play_boss()` calls in the arena).
5. Check Output log — no "BiomeData missing" warnings for Gym.

- [ ] **Step 4: Syntax check the full project**

Run:
```bash
godot --headless --path meat-machine-cycle --check-only scripts/rooms/
```
Expected: no errors.

- [ ] **Step 5: Re-run all tests**

Run: `godot --headless --path meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd`
Expected: `PASS 18 / FAIL 0`.

- [ ] **Step 6: Commit**

```bash
git add meat-machine-cycle/scripts/rooms/wave_arena_main.gd \
        meat-machine-cycle/scripts/rooms/ceo_arena_main.gd \
        meat-machine-cycle/scripts/rooms/cloud_arena_main.gd \
        meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd \
        meat-machine-cycle/scripts/rooms/fleshtek_outpost_arena_main.gd \
        meat-machine-cycle/scripts/rooms/gym_arena_main.gd \
        meat-machine-cycle/scripts/rooms/kantine_arena_main.gd \
        meat-machine-cycle/scripts/rooms/recycling_arena_main.gd \
        meat-machine-cycle/scripts/rooms/server_biome_arena_main.gd
git commit -m "feat(biome_dashboard): WaveArenaMain._apply_biome_data pushes tracks to MusicManager"
```

---

#### Acceptance Criteria (mirrors spec §9)

After Task 17, verify by hand:

1. ✅ Plugin installs and enables cleanly.
2. ✅ "Biome Dashboard" appears as a Main-Screen tab.
3. ✅ All 9 biomes render in sidebar with name + tier.
4. ✅ Selecting a biome renders header + bosses + enemies + decorations + destructibles + soundtrack + floor sections.
5. ✅ L1 tagging works for enemies / bosses / objects; survives editor restart.
6. ✅ L2 assign works (extras appear; stored in sidecar); disabled-list works on the dashboard. Game-side spawn-pool consumption is explicit v1.1 per spec.
7. ✅ Soundtrack: add, reorder, preview, remove, persist, and `MusicManager` gets tracks at runtime.
8. ✅ Every `.gd` / `.tscn` link opens in the editor.
9. ✅ `godot --headless --check-only addons/biome_dashboard/` passes.
10. ✅ Test runner: `PASS 18 / FAIL 0`.

---

#### Known Follow-Ups (v1.1)

- Consume `extra_enemy_ids` / `disabled_enemy_ids` in `WaveArenaMain._spawn_enemy()` so the L2 assignment actually spawns enemies in-game.
- Consume `extra_decoration_ids` / `disabled_decoration_ids` in `ArenaRoomDecorator`.
- Tag-based filter & free-text search on the enemies table.
- Thumbnail for `<biome>_floor.gd` atlas preview when detectable.

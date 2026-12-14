## Core Systems & Mechanics

### Corporate Benefits — Unlock System Design

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/corporate_benefits_unlock_system.md`

</details>

*MMC (Meat Machine Cycle) — Stand: 2026-03-20*

#### Währung: Non-Compliance-Penalty-Fees (NCPFs)

Separate Meta-Währung, nach jedem Run vergeben (auch bei Tod).
- MeatCoins = taktisch (in-run, kurzlebig)
- NCPFs = persistent zwischen Runs (echte Meta-Progression)

**Vergabe-Formel:** Basis (z.B. 50 NCPFs/Run) + Boni für Kills, Zeit, Biome-Clear, Boss-Kills.

---

#### 6 Freischalt-Kategorien

##### 1. Charaktere
Unlock-Bedingung: NCPFs + spezifische Run-Bedingung

| Charakter | NCPFs | Bedingung |
|-----------|-------|-----------|
| Roxy | 500 | 1x Biome 1 gecleart |
| Unit-404 | 800 | Boss ohne Schaden besiegt |
| Dr. Fleisch | 1200 | 50 Gesamtkills |
| Ingrid | 1500 | 3x Biome 2 gecleart |
| Kosta | 2000 | Endless Mode Wave 5 erreicht |

##### 2. Waffen
Unlock-Bedingung: NCPFs + Nutzungs-Nachweis (Waffe X mal in früheren Runs gedroppt/benutzt)

Framing: *"Betriebsmittel-Anforderungsformular eingereicht"*
- Günstige Waffen: 200–400 NCPFs
- Rare Waffen: 600–1000 NCPFs

##### 3. Permanente Upgrades (Corporate Benefits Tiers)

- **Tier 1** (sofort verfügbar): Basis-HP, Basis-Speed, Basis-Damage
- **Tier 2** (nach Biome 1 / BÜROHOELLE clear): Erweiterte Stats, Reroll-Option
- **Tier 3** (nach Biome 2 / SERVER-KATAKOMBEN clear): Elite-Upgrades, Start-Weapon-Level

Satirische Namen: „Ergonomie-Optimierung" (HP), „Überstunden-Pauschale" (Speed), „Leistungsbeurteilungs-Bonus" (Damage)

##### 4. Artefakte (4 einmalige Sonder-Boni)

| Artefakt | NCPFs | Bedingung |
|----------|-------|-----------|
| Notfallkoffer | 300 | 1x Victory |
| Sicherheitsausweis | 350 | 5 Bosses besiegt |
| Überstunden-Chip | 450 | 10 Runs abgeschlossen |
| Magnet-Implantat | 500 | Endless Wave 3 erreicht |

##### 5. Biome-Freischaltungen

Automatisch durch Run-Clear (kein Kauf nötig):

| Biom | Bedingung |
|------|-----------|
| BÜROHOELLE | immer verfügbar |
| SERVER-KATAKOMBEN | nach erstem BÜROHOELLE-Victory |
| PENTHOUSE-ETAGE | nach erstem SERVER-KATAKOMBEN-Victory |

Framing: *"Sicherheitsfreigabe erteilt — Stockwerk X zugänglich"*

> **Status:** Implementiert (commit `0b85cfd`) — `max_unlocked_biome` in MetaProgression persistiert.

##### 6. MeatCorp™ Plus (Abonnement-Hölle)

Laufende NCPFs/Run für Buffs:

| Abo | Kosten/Run | Effekt |
|-----|-----------|--------|
| Premium-Kaffee-Flatrate | 30 NCPFs | +HP-Regeneration |
| Prioritäts-Support-Ticket | 50 NCPFs | Startbuff: Waffen-Level +1 |
| Whistleblower-Schutzpaket | 40 NCPFs | erhöhte Rare-Drop-Chance |

**Kündigung** = „Vertragsstrafen-Lauf": 1 Run mit Debuff (z.B. 50% Speed, keine Upgrades)

---

#### Shop-UI Struktur (Corporate Benefits)

| Tab | Name | Inhalt |
|-----|------|--------|
| 1 | PERSONAL-AKTE | Charaktere |
| 2 | BETRIEBSMITTEL | Waffen |
| 3 | LEISTUNGSPAKET | Permanente Upgrades |
| 4 | ARTEFAKTE | Einmalige Sonder-Boni |
| 5 | MEATCORP™ PLUS | Abonnements |

---

#### Implementierungs-Priorität

1. NCPFs-Währung (neu neben MeatCoins) — MetaProgression erweitern
2. Biome-Locking ✅ bereits implementiert
3. Charakter-Unlock-Bedingungen — `check_unlocks()` in MetaProgression erweitern
4. Waffen-Unlock-Bedingungen — analog Charaktere
5. MeatCorp™ Plus — eigene Abo-Logik mit Debuff-Mechanic

### MEAT MACHINE CYCLE — Unique Upgrades System Design

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/unique_upgrades_system.md`

</details>

*Dokument-Typ: Expansion Module GDD | Engine: Godot 4 (GDScript)*
*Generiert via NotebookLM — Stand: 2026-03-20*

---

#### 1. Konzept & Design-Philosophie

Standard-Upgrades repräsentieren inkrementelle Verbesserungen — eingereichte Formulare, kleine Effizienzgewinne. **Unique Upgrades** sind massive, Run-definierende Anomalien: kritische System-Overrides, grobe Fahrlässigkeit oder executive-level Corporate Benefits.

**Kernregeln:**
- `max_stacks = 1` — ein Unique pro Run, nie wiederholbar
- Keine reinen Stat-Boosts — Uniques verändern den Gameplay-Loop fundamental
- Erscheinen **nicht** in normalen RNG-Droptables — nur via Milestones oder Events

---

#### 2. Visuelle Unterscheidung (UI/UX)

Unique-Karten brechen absichtlich das Standard-UI-Regelwerk:
- **Farbe:** Nicht Gold (Legendary) — stattdessen neon-weißes Chromatic-Aberration-Glitch-Framing
- **Effekt:** Alle anderen Karten werden bei Erscheinen um 60% abgedunkelt
- **CRT-Shader:** Exclusiver Scanline-Glitch-Effekt läuft über den Unique-Kartenrahmen

---

#### 3. Arsenal: 13 Unique Upgrades

##### Charakter-spezifische „Performance Reviews"
*Erscheinen nur wenn der jeweilige Charakter einen In-Run-Meilenstein erreicht.*

| # | Name | Charakter | Effekt | Flavor |
|---|------|-----------|--------|--------|
| 1 | **Kaffeefass-Exzess** | Klaus | Bei letalem Schaden: Wiederbelebung mit 50% HP + massiver AoE Kaffee-Splash (Burning auf alle Gegner). 1× pro Run. | *„Klaus ist jetzt die Kaffeemaschine."* |
| 2 | **Schwarzmarkt-Garantie** | Roxy | Entfernt alle Malus-Effekte von Roxys DIY-Implantate-Passiv für den restlichen Run. | *„Garantie erlischt bei Öffnen. Garantie war nie da."* |
| 3 | **Akte X-7** | Carmen | Crit-Kills haben 50% Chance, Redacted-File-Pickup zu droppen (Stealth-Timer Reset). | *„Manche Akten begraben Geheimnisse. Manche Leute."* |
| 4 | **Rootkit** | Null | Gegner die durch Ping markiert sind, teilen 50% des eingehenden Schadens miteinander. | *„Peer-to-peer Schmerzverteilungsprotokoll."* |
| 5 | **Unpaid Overtime** | Kosta | Jede 10s in einem Kampfraum: +10% Move Speed (max +100%). Reset beim Raumwechsel. | *„Erfahrung ist seine eigene Belohnung."* |

##### Cross-Tag Synergy Capstones
*Erscheinen wenn ein Spieler bestimmte Tag-Kombinationen maxed.*

| # | Name | Tags | Effekt |
|---|------|------|--------|
| 6 | **Cyber-Organik** | FLESH + CHROME | Armor regeneriert 1/10s. Excess Healing aus Lifesteal wird zu temporärem Armor. |
| 7 | **Neural-Interface** | NERVE + VOLT | Dash erzeugt Chain-Lightning (Schaden = aktueller Move-Speed-Wert). |
| 8 | **Viral-Code** | GLITCH + FLESH | Status Effects (Toxic, Burning, etc.) haben 30% Chance auf nächsten Gegner (80px) zu springen. |
| 9 | **Precision-Engineering** | CHROME + NERVE | Crits ignorieren vollständig Armor (inkl. Firewall-Schilde). |
| 10 | **System-Malfunction** | VOLT + GLITCH | Gegner die unter Overclocked sterben explodieren (50 AoE-Schaden). |

##### General Pool & Event Uniques
*Via spezielle Event-Räume oder Meta-Progression verfügbar.*

| # | Name | Effekt | Flavor |
|---|------|--------|--------|
| 11 | **Golden Parachute** | Bei Tod: Run endet, aber 100% Scrap bleibt (1:1 → MeatCoins statt 10:3). | *„Executive Privilege means failing upwards."* |
| 12 | **Hostile Takeover** | Bosse droppen 2× Scrap + garantiertes Legendary. Normale Gegner +15% HP. | *„Mergers usually involve less blood. Usually."* |
| 13 | **NDA Breach** | Enthüllt die komplette Minimap (inkl. versteckte Events, Boss-Räume, Fallen). | *„Vertraulichkeit ist optional wenn man schwer bewaffnet ist."* |

---

#### 4. Rarity & Drop-System

Uniques **umgehen den normalen RNG-Pool vollständig**:

| Quelle | Mechanik |
|--------|----------|
| **Performance Review Drop** | Tag-Max reached → nächster Levelup-Screen zeigt Unique in Slot 0 (forced) |
| **Event-Räume** | „Leistungsbeurteilung" und „Server-Raum-Anomalie" bieten General-Pool-Unique als Reward |
| **Die Papierlose (NPC)** | Tauscht 1 Unique/Run gegen permanenten -30% Max HP Debuff |

---

#### 5. Unlock-Bedingungen (Meta-Progression)

Uniques müssen zunächst via **Non-Compliance-Penalty-Fees (NCPFs)** freigeschaltet werden:

- Erscheinen im Corporate Benefits Shop unter „LEISTUNGSPAKET" oder „ARTEFAKTE"
- Kauf mit NCPFs *erlaubt* das Spawnen in zukünftigen Runs
- Charakter-spezifische Uniques schalten automatisch frei wenn der Charakter gekauft wird

Beispiel-Kosten: *Cyber-Organik* = 600 NCPFs

---

#### 6. Godot 4 / GDScript Implementation

##### Rarity Enum erweitern
```gdscript
### upgrade_data.gd
enum Rarity { COMMON, RARE, EPIC, LEGENDARY, CURSED, UNIQUE }
```

##### Aus normalen Drop-Tables ausschließen
```gdscript
### upgrade_manager.gd
func get_random_upgrades(count: int) -> Array[UpgradeData]:
    var pool = all_upgrades.filter(func(u): return u.rarity != UpgradeData.Rarity.UNIQUE)
    pool.shuffle()
    return pool.slice(0, count)
```

##### EventBus-Signal für Milestone-Trigger
```gdscript
### event_bus.gd
signal condition_met_for_unique(upgrade_id: String)
```

##### Unique-Queue im UpgradeManager
```gdscript
### upgrade_manager.gd
var _unique_queue: Array[String] = []

func _on_condition_met_for_unique(upgrade_id: String) -> void:
    _unique_queue.append(upgrade_id)

func generate_choices(count: int) -> Array[UpgradeData]:
    if _unique_queue.size() > 0:
        var unique_id := _unique_queue.pop_front()
        # Unique in Slot 0 forcen, Rest normal
        var unique := _find_upgrade_by_id(unique_id)
        var rest := get_random_upgrades(count - 1)
        return [unique] + rest
    return get_random_upgrades(count)
```

##### Effect-Script-Pipeline (Composable Logik)
```gdscript
### upgrade_data.gd
@export var effect_script: Script  # Isoliertes GDScript pro Unique
```

Jedes Unique bekommt ein eigenes kleines Script (z.B. `unique_rootkit.gd`) — kein Bloat im PlayerController.

---

#### 7. Nächste Schritte

- [ ] `UpgradeData.Rarity` um `UNIQUE` und `CURSED` erweitern
- [ ] `upgrade_manager.gd`: `_unique_queue` + Forced-Slot-0-Logik
- [ ] `event_bus.gd`: `condition_met_for_unique` Signal hinzufügen
- [ ] Erste 3 Uniques als `.tres` Resources anlegen (Rootkit, Golden Parachute, Cyber-Organik)
- [ ] Unique-Kartenrahmen Asset erstellen (Pixel-Art, Glitch-Stil)
- [ ] Corporate Benefits Shop: Tab für Unique-Freischaltungen via NCPFs

### Upgrade Implementation Plan — Meat Machine Cycle (MMC)

<details><summary>Sources</summary>

- `upgrade_implementation.md`

</details>

**Date:** 2026-04-11  
**Repository:** MMC / `meat-machine-cycle` (Godot 4.6, GDScript)

---

#### 1. Executive Summary

MMC is a signal-driven Godot roguelike with heavy use of autoloads (`EventBus`, `RunManager`, `MetaProgression`, Steam/Telemetry wrappers). A **critical compile-time defect** in `meta_progression.gd` (leaderboard lambda self-reference) previously prevented the project from loading dependent autoloads; that issue was corrected during this audit. Remaining production gaps include **in-run soft-locks** (empty event data), **incomplete features** (shop placeholder), **inconsistent defensive coding** around `EventBus`, **unvalidated JSON content** for events, and **export/ops readiness** (no `application/config/version` in `project.godot`, desktop-only export presets in the reviewed config, Steam optional). Recommended path: ship **Phase 0–1** immediately (compile + stability), then **complete EVENT/SHOP flows**, **harden data + signals**, **performance pass** on hot paths, and **UI/UX + release hygiene** (versioning, Android preset if APK is a goal, CI `godot --check-only`).

---

#### SOURCE MANIFEST (Phase 1)

| Item | Finding |
|------|---------|
| **Architecture** | Hybrid: **scene-tree + autoload singletons**; **EventBus** for cross-cutting signals; run loop in `main.gd` / arena variants; no classic MVVM—closest is **managers + UI controllers** |
| **Language(s)** | GDScript 2.x |
| **UI framework** | Godot **Control** scenes (`scenes/ui/*`), programmatic modals in `main.gd` |
| **DI** | **Autoload order** in `project.godot` (no external DI container) |
| **Navigation** | `get_tree().change_scene_to_file(...)` between title → main menu → game/victory/death |
| **Database / persistence** | `ConfigFile` → `user://settings.cfg`, `user://meta_progression.save` (+ `.bak`); optional **Steam Cloud** via `SteamManager` |
| **Network layer** | None for core gameplay; **Steam** API when plugin present |
| **External services** | **GodotSteam** (optional), **Telemetry** (local JSONL under `user://telemetry/`) |
| **Key screens / entry points** | `title_screen.tscn` (main scene), `main_menu.tscn`, `main.tscn`, `death_screen.tscn`, `victory_screen.tscn`, character/biome select, upgrade overlay scene, options, credits, many room/arena scenes under `scenes/` |
| **Key state holders** | `GameManager` (pause + coarse state), `RunManager` (run/arena), `MetaProgression` (meta save), `SettingsManager`, `UpgradeManager` / `XPManager` as run components |
| **Known bugs confirmed** | BUG-1 compile failure *(fixed)*; BUG-2 event soft-lock; BUG-3–5 EventBus/data validation |

---

#### 2. Architecture Diagram (Mermaid)

##### As found (simplified)

```mermaid
graph TD
  subgraph Autoloads
    EB[EventBus]
    GM[GameManager]
    RM[RunManager]
    MP[MetaProgression]
    SM[SettingsManager]
    STM[SteamManager]
    TEL[Telemetry]
  end
  subgraph UI
    TS[Title / Main Menu / Select]
    HUD[HUD / UpgradeSelection / Options]
  end
  subgraph RunScene
    MN[main.gd / arena_main.gd]
    RMM[RoomManager]
    PL[Player / WeaponManager]
  end
  TS -->|change_scene| MN
  MN --> EB
  MN --> RM
  MN --> MP
  HUD --> EB
  RM --> STM
  MP --> STM
  TEL --> EB
```

##### Target (incremental)

```mermaid
graph TD
  UI[UI / Scenes] --> CTRL[Scene controllers]
  CTRL --> EB[EventBus + typed facades]
  CTRL --> SV[Run / Meta / Settings services]
  SV --> CFG[ConfigFile / user saves]
  SV --> STM[SteamManager optional]
  DATA[JSON / Resources] --> VAL[Validation layer]
  VAL --> MN[Run loop scripts]
```

---

#### 3. Bug Fix Phase (Phase 0)

| # | Bug | Severity | File | Fix Summary | Effort |
|---|-----|----------|------|-------------|--------|
| BUG-1 | MetaProgression compile error (lambda) | Critical | `meat-machine-cycle/scripts/core/meta_progression.gd` | Pre-declare `Callable`, assign lambda, disconnect same ref | Low |
| BUG-2 | EVENT soft-lock on empty pool | High | `meat-machine-cycle/scripts/main.gd` | Fallback UI or auto `complete_room()` | Low |
| BUG-3 | Unguarded `EventBus.room_entered` | Low | `meat-machine-cycle/scripts/main.gd` | `if EventBus:` guard | Low |
| BUG-4 | Unguarded stats emit on upgrade | Low | `meat-machine-cycle/scripts/characters/character_controller.gd` | `if EventBus:` guard | Low |
| BUG-5 | Unvalidated event JSON | Medium | `meat-machine-cycle/scripts/main.gd` | Schema check / safe defaults | Medium |

---

#### 4. Implementation Phases

##### Phase 0 — Critical bug fixes

- **Goal:** Project loads and autoload scripts compile in clean CI.
- **Tasks:** (1) Keep BUG-1 fix; (2) add CI step `godot --headless --check-only` on `meat-machine-cycle`.
- **Definition of done:** Zero script parse errors; autoloads instantiate.
- **Effort:** ~0.5 day including CI wiring.

##### Phase 1 — Stability hardening

- **Goal:** No progression dead-ends; predictable behavior on bad data.
- **Tasks:** BUG-2, BUG-5; audit other `manual` room types for similar early returns; grep unguarded `EventBus.*emit` in gameplay scripts.
- **Definition of done:** Fuzz `event_pool.json` in test build → no soft-lock; unit/scene smoke test for EVENT/SHOP/REST.
- **Effort:** ~1–2 days.

##### Phase 2 — Functionality completion

- **Goal:** All advertised loops shippable (shop, events, meta).
- **Tasks:** Replace shop stub (`main.gd` ~498–520); align `arena_main.gd` / `main.gd` feature parity where intended; document `game_mode` matrix (`GameManager.game_mode`).
- **Definition of done:** Shop purchases affect run/meta per design doc; QA checklist for each mode.
- **Effort:** ~3–5 days (design-dependent).

##### Phase 3 — Performance

- **Goal:** Stable frame time with many enemies / VFX.
- **Tasks:** Profile `_process` vs `_physics_process` usage; reduce per-frame work in `main.gd` HUD timer path; ensure weapons use `EnemyQueryCache` (replace straggler `get_nodes_in_group` in `merger_megalith_boss.gd` if hot); object pooling for frequent projectiles if profiling demands.
- **Definition of done:** Target FPS on min-spec machine in busiest room; no main-thread spikes > X ms (set threshold).
- **Effort:** ~2–3 days.

##### Phase 4 — UI/UX polish

- **Goal:** Production-grade feedback and accessibility baseline.
- **Tasks:** Localize title prompt (`title_screen.gd` hardcoded `"AUTHENTICATE"`); focus order on upgrade cards; minimum touch targets for future mobile; loading/error states for cloud save sync in `meta_progression.gd`.
- **Definition of done:** UX review pass + checklist (empty/loading/error for meta shop and run transitions).
- **Effort:** ~2–4 days.

##### Phase 5 — Code quality / maintainability

- **Goal:** Reduce god-objects and duplication; clearer module boundaries.
- **Tasks:** Extract modal builders from `main.gd` into reusable UI component; document EventBus signal catalog; consider typed signal wrappers or small mediator classes for testability.
- **Definition of done:** `main.gd` LOC trend down; architecture doc updated (`README.md` currently minimal).
- **Effort:** ~3–5 days ongoing.

---

#### 5. Module Breakdown (Mermaid)

```mermaid
graph LR
  subgraph Features
    F_RUN[Run loop / Rooms]
    F_COM[Combat / Enemies / Weapons]
    F_META[Meta shop / Unlocks]
    F_UI[Menus / HUD / Upgrade UI]
  end
  subgraph Core
    EB[EventBus]
    RM[RunManager]
    MP[MetaProgression]
    CFG[Config / Saves]
    STM[SteamManager]
  end
  F_RUN --> EB
  F_RUN --> RM
  F_COM --> EB
  F_META --> MP
  F_META --> CFG
  F_UI --> EB
  MP --> STM
  RM --> STM
```

---

#### 6. Improvement findings — Category 1 (Funktionalität)

##### [FUNC-1] In-run shop is a placeholder

**File:** `meat-machine-cycle/scripts/main.gd` (lines 498–520)  
**Current:** Modal states shop is “im Aufbau” and only advances the room.  
**Problem:** Player-visible feature does not deliver economy/gameplay tied to `RunManager.scrap`.  
**Fix:** Implement offer generation, pricing, and `complete_room()` after purchase or explicit skip; wire to `EventBus` / `RunManager` scrap.  
**Impact:** High | **Effort:** High (1+ days)

##### [FUNC-2] EVENT rooms depend entirely on external JSON

**File:** `meat-machine-cycle/scripts/main.gd` (lines 49–58, 523–575)  
**Current:** Pool loaded from `res://data/event_pool.json`; empty → early return.  
**Problem:** Missing/empty data causes soft-lock (BUG-2).  
**Fix:** Embedded fallback events + `complete_room()` escape hatch.  
**Impact:** High | **Effort:** Low

##### [FUNC-3] No semantic versioning in project settings

**File:** `meat-machine-cycle/project.godot` (no `application/config/version`)  
**Current:** Code falls back to `"dev"` (`main_menu_controller.gd` line 29, `title_screen.gd` line 20).  
**Problem:** Builds are indistinguishable in QA and telemetry.  
**Fix:** Add `application/config/version` and bump on release; display in UI.  
**Impact:** Medium | **Effort:** Low

##### [FUNC-4] Boss spawn missing scene only logs to stderr

**File:** `meat-machine-cycle/scripts/main.gd` (lines 231–234)  
**Current:** `printerr` + return leaves room without boss clear logic clarity.  
**Problem:** Silent failure mode for players; unclear run state.  
**Fix:** Fallback boss id or fail-fast with user-visible error + run abort.  
**Impact:** Medium | **Effort:** Low

##### [FUNC-5] Android/APK not reflected in reviewed export presets

**File:** `meat-machine-cycle/export_presets.cfg` (presets 0–1: Windows/Linux)  
**Current:** No Android preset in file head.  
**Problem:** “APK” release target needs Godot Android export + permissions + input scaling.  
**Fix:** Add Android preset, test touch + gamepad, set min SDK per Godot 4.6 docs.  
**Impact:** High (if APK is a goal) | **Effort:** High

##### [FUNC-6] Campaign arena sequence driven only by JSON presence

**File:** `meat-machine-cycle/scripts/core/run_manager.gd` (lines 72–88)  
**Current:** Missing `campaign_data.json` logs error; `ARENA_SEQUENCE` may be empty.  
**Problem:** Downstream `get_next_arena_scene()` may not match design expectations.  
**Fix:** Validate on boot; block “New Run” with UI error if data missing.  
**Impact:** Medium | **Effort:** Low

##### [FUNC-7] Dual run entry scripts (`main.gd` vs `arena_main.gd`)

**File:** `meat-machine-cycle/scripts/main.gd` vs `meat-machine-cycle/scripts/arena_main.gd`  
**Current:** Parallel implementations for arena/wave flows.  
**Problem:** Feature drift and double maintenance.  
**Fix:** Shared module (e.g. `run_flow.gd`) for common upgrade/music/spawn steps.  
**Impact:** Medium | **Effort:** High

##### [FUNC-8] Steam rich presence always invoked from run start

**File:** `meat-machine-cycle/scripts/core/run_manager.gd` (lines 153–154)  
**Current:** `SteamManager.set_rich_presence` without local feature flag.  
**Problem:** Acceptable because `SteamManager` no-ops when unavailable; still no user opt-out.  
**Fix:** Gate behind setting “Steam social features”.  
**Impact:** Low | **Effort:** Low

##### [FUNC-9] Telemetry always on unless code-edited

**File:** `meat-machine-cycle/scripts/core/telemetry.gd` (line 16 `_enabled`)  
**Current:** Default true; no settings UI toggle found in quick audit.  
**Problem:** Privacy/compliance for public builds.  
**Fix:** Expose toggle in `SettingsManager` + options menu.  
**Impact:** Medium | **Effort:** Medium

##### [FUNC-10] Achievement unlock uses `Loc.t` without fallback if key missing

**File:** `meat-machine-cycle/scripts/core/achievement_tracker.gd` (lines 91–93)  
**Current:** `Loc.t(loc_key)` for toast title.  
**Problem:** Missing translation key yields poor UX string.  
**Fix:** Fallback to `ACHIEVEMENTS[id].title` when `Loc` returns key or empty.  
**Impact:** Low | **Effort:** Low

---

#### 7. Improvement findings — Category 2 (Eleganz / Code Quality)

##### [ELEG-1] `main.gd` is a god script

**File:** `meat-machine-cycle/scripts/main.gd` (~760+ lines)  
**Current:** Run loop, spawning, music lists, modals, events, rest, secret room.  
**Problem:** Hard to test and review; merge conflicts.  
**Fix:** Extract `EventRoomPresenter`, `ShopPresenter`, `MusicBootstrap`.  
**Impact:** High | **Effort:** High

##### [ELEG-2] EventBus as global event soup

**File:** `meat-machine-cycle/scripts/core/event_bus.gd`  
**Current:** Very large flat signal list.  
**Problem:** Hard to trace causality; weak compile-time safety.  
**Fix:** Subgroup autoloads or namespaced dictionaries of signals (incremental).  
**Impact:** Medium | **Effort:** High

##### [ELEG-3] Duplicated arena music bootstrapping

**File:** `meat-machine-cycle/scripts/main.gd` (lines 114–143) vs `arena_main.gd` / `wave_arena_main.gd` (patterns)  
**Current:** Similar track list initialization.  
**Fix:** Single `MusicPlaylist` resource or `MusicManager` API.  
**Impact:** Low | **Effort:** Medium

##### [ELEG-4] Magic strings for `game_mode`

**File:** `meat-machine-cycle/scripts/main.gd` (lines 78–79, 91, 363)  
**Current:** Compares to `"endless"`, `"random"`, `"campaign"`.  
**Fix:** `enum` or const strings on `GameManager`.  
**Impact:** Medium | **Effort:** Low

##### [ELEG-5] `quit_to_main_menu` incomplete in `GameManager`

**File:** `meat-machine-cycle/scripts/core/game_manager.gd` (lines 62–66)  
**Current:** Comment says scene change is triggered elsewhere.  
**Problem:** Easy to leave inconsistent states if caller forgets.  
**Fix:** Single API `go_to_main_menu()` that changes scene + resets flags.  
**Impact:** Medium | **Effort:** Medium

##### [ELEG-6] Steam leaderboard queue coupling

**File:** `meat-machine-cycle/scripts/core/steam_manager.gd` (lines 176–187)  
**Current:** FIFO name assignment to handles from callback without name param.  
**Problem:** Fragile under concurrent requests.  
**Fix:** Serialize leaderboard creation or pass userdata through GodotSteam if supported.  
**Impact:** Medium | **Effort:** Medium

##### [ELEG-7] README is a stub

**File:** `README.md` (repo root)  
**Current:** Title only.  
**Problem:** Onboarding and release engineering suffer.  
**Fix:** Requirements, Godot version, export steps, Steam plugin note.  
**Impact:** Medium | **Effort:** Low

##### [ELEG-8] Mixed language comments/strings in UI code

**File:** various `scripts/ui/*.gd`  
**Current:** German copy hardcoded in multiple places.  
**Fix:** Route through `Loc` keys consistently.  
**Impact:** Medium | **Effort:** Medium

##### [ELEG-9] `meta_progression.gd` mixes persistence, cloud, leaderboards, cheats

**File:** `meat-machine-cycle/scripts/core/meta_progression.gd`  
**Current:** Single large autoload.  
**Fix:** Split `CloudSaveService`, `LeaderboardSubmitter` (interfaces).  
**Impact:** Medium | **Effort:** High

##### [ELEG-10] Editor-only test agent always enabled

**File:** `meat-machine-cycle/project.godot` (`editor_plugins` gdscript_test_agent)  
**Current:** Enabled in project.  
**Problem:** Irrelevant for shipped game; can confuse contributors.  
**Fix:** Document purpose; disable for release templates if undesired.  
**Impact:** Low | **Effort:** Low

---

#### 8. Improvement findings — Category 3 (Stabilität)

##### [STAB-1] Compile-time failure in meta progression (fixed)

**File:** `meat-machine-cycle/scripts/core/meta_progression.gd` (805–813)  
**Current:** Fixed callable pattern.  
**Problem:** Was a ship blocker.  
**Fix:** Keep regression test / CI check.  
**Impact:** Critical | **Effort:** Low

##### [STAB-2] EVENT room soft-lock

**File:** `meat-machine-cycle/scripts/main.gd` (523–525)  
**Current:** Early return.  
**Fix:** See BUG-2.  
**Impact:** High | **Effort:** Low

##### [STAB-3] Unguarded `EventBus` emit in `main._start_room_type`

**File:** `meat-machine-cycle/scripts/main.gd` (354)  
**Fix:** Add `if EventBus:`.  
**Impact:** Low | **Effort:** Low

##### [STAB-4] Unguarded `EventBus` emit in `CharacterController._on_upgrade_applied`

**File:** `meat-machine-cycle/scripts/characters/character_controller.gd` (256)  
**Fix:** Add `if EventBus:`.  
**Impact:** Low | **Effort:** Low

##### [STAB-5] Malformed event JSON can break `_show_event`

**File:** `meat-machine-cycle/scripts/main.gd` (533–564)  
**Fix:** Validate schema.  
**Impact:** Medium | **Effort:** Medium

##### [STAB-6] `JSON.parse_string` results not null-checked in `_load_event_pool`

**File:** `meat-machine-cycle/scripts/main.gd` (54–58)  
**Current:** If parse fails, `parsed` may be null; `parsed is Array` safe, but silent.  
**Fix:** `if parsed == null: push_error` + fallback.  
**Impact:** Low | **Effort:** Low

##### [STAB-7] Async `await` in `main.gd` death flow

**File:** `meat-machine-cycle/scripts/main.gd` (660–671)  
**Current:** Timer + `is_inside_tree` guard.  
**Problem:** Scene change while awaiting needs discipline (partially handled).  
**Fix:** Cancel token or connect one-shot to tree `tree_exiting`.  
**Impact:** Low | **Effort:** Medium

##### [STAB-8] `SteamManager.print` on achievements

**File:** `meat-machine-cycle/scripts/core/steam_manager.gd` (line 46)  
**Problem:** Log noise / potential PII in debug builds.  
**Fix:** `print_verbose` or OS logger category.  
**Impact:** Low | **Effort:** Low

##### [STAB-9] Telemetry file growth cap stops logging silently

**File:** `meat-machine-cycle/scripts/core/telemetry.gd` (110–111)  
**Current:** Stops writing when > 2MB.  
**Problem:** QA loses signal without warning.  
**Fix:** Rotate file or `push_warning` once.  
**Impact:** Low | **Effort:** Low

##### [STAB-10] Enemy stun uses `await` timer without scene-exit cleanup

**File:** `meat-machine-cycle/scripts/enemies/enemy_base.gd` (130–135)  
**Current:** Checks `is_instance_valid` after await.  
**Problem:** Generally OK; verify no double-resume if freed mid-stun.  
**Fix:** Store tween/timer id and abort on `_exit_tree`.  
**Impact:** Low | **Effort:** Medium

---

#### 9. Improvement findings — Category 4 (Performance)

##### [PERF-1] HUD timer via `_process` on `main.gd`

**File:** `meat-machine-cycle/scripts/main.gd` (65–68)  
**Current:** Every frame `_run_time += delta` and optional `set_timer`.  
**Fix:** Use a `Timer` or update on room events if second-level precision enough.  
**Impact:** Low | **Effort:** Low

##### [PERF-2] Large music preload list on run start

**File:** `meat-machine-cycle/scripts/main.gd` (114–136)  
**Current:** Many `preload` entries assigned on first empty arena tracks.  
**Fix:** Lazy-load streams or use `ResourceLoader.load_threaded_request` for cold start.  
**Impact:** Medium | **Effort:** Medium

##### [PERF-3] Straggler `get_nodes_in_group("enemy")`

**File:** `meat-machine-cycle/scripts/enemies/merger_megalith_boss.gd` (line 149)  
**Current:** Bypasses `EnemyQueryCache` for that script.  
**Fix:** Use `EnemyQueryCache.get_enemies()` for consistency.  
**Impact:** Medium | **Effort:** Low

##### [PERF-4] Death VFX instantiates per enemy

**File:** `meat-machine-cycle/scripts/enemies/enemy_base.gd` (202–225)  
**Current:** Scene instantiate per kill.  
**Fix:** Pool death VFX nodes if profiling shows allocation spikes.  
**Impact:** Medium | **Effort:** Medium

##### [PERF-5] Damage numbers spawned per hit

**File:** `meat-machine-cycle/scripts/enemies/enemy_base.gd` (116)  
**Current:** `DamageNumber.spawn` each hit.  
**Fix:** Batch/throttle for swarm enemies.  
**Impact:** Medium | **Effort:** Medium

##### [PERF-6] `SettingsManager` resolution switch uses deferred timer

**File:** `meat-machine-cycle/scripts/core/settings_manager.gd` (254–268)  
**Current:** 0.08s wait for window mode—reasonable.  
**Fix:** Document platform quirks; avoid stacking timers on rapid changes.  
**Impact:** Low | **Effort:** Low

##### [PERF-7] `EnemyQueryCache` keyed on physics frames

**File:** `meat-machine-cycle/scripts/core/enemy_query_cache.gd` (14–18)  
**Current:** One scan per physics frame max.  
**Fix:** Good pattern—extend usage everywhere.  
**Impact:** High (if extended) | **Effort:** Low

##### [PERF-8] Potential overdraw from full-screen shaders

**File:** `upgrade_selection_controller.gd` frosted overlay; `colorblind` filter  
**Current:** Full viewport passes.  
**Fix:** Profile GPU on low-end iGPU; reduce overlay resolution where possible.  
**Impact:** Medium | **Effort:** Medium

##### [PERF-9] XP gem spawning loops

**File:** `meat-machine-cycle/scripts/enemies/enemy_base.gd` (263–280)  
**Current:** Multiple spawns for bosses.  
**Fix:** Ensure freed gems on room change; profile object counts.  
**Impact:** Low | **Effort:** Low

##### [PERF-10] SFX preload count at startup

**File:** log `[SFX] Loaded 105 sounds` during check  
**Current:** Many streams loaded up front.  
**Fix:** Lazy-load rarely used SFX.  
**Impact:** Medium | **Effort:** Medium

---

#### 10. Improvement findings — Category 5 (UI/UX)

##### [UIUX-1] Title prompt not localized

**File:** `meat-machine-cycle/scripts/ui/title_screen.gd` (line 36)  
**Current:** `press_any_key.text = "AUTHENTICATE"`.  
**Fix:** `Loc.t("TITLE_PRESS_ANY")`.  
**Impact:** Medium | **Effort:** Low

##### [UIUX-2] Modal buttons lack accessibility names

**File:** `meat-machine-cycle/scripts/main.gd` (`_create_modal_button`, 459–481)  
**Current:** Text only; no explicit `accessibility_name` / focus hints.  
**Fix:** Set accessibility properties per Godot 4.x API; test screen reader where supported.  
**Impact:** Medium | **Effort:** Medium

##### [UIUX-3] Shop placeholder copy is honest but abrupt

**File:** `meat-machine-cycle/scripts/main.gd` (505–506)  
**Fix:** Until implemented, add “Coming soon” + consistent art; or hide SHOP nodes in generator.  
**Impact:** Medium | **Effort:** Low

##### [UIUX-4] Hardcoded cyan/red palette in modals

**File:** `meat-machine-cycle/scripts/main.gd` (10, 442–446, 464)  
**Current:** Magic colors vs `UITheme` autoload.  
**Fix:** Centralize in `ui_theme.gd` / theme resource.  
**Impact:** Low | **Effort:** Medium

##### [UIUX-5] First-run overlay timing

**File:** `meat-machine-cycle/scripts/main.gd` (97–98)  
**Current:** Overlay when `runs_completed == 0`.  
**Fix:** Ensure dismiss path + don’t stack with upgrade modal same frame.  
**Impact:** Medium | **Effort:** Medium

##### [UIUX-6] Pause behavior vs upgrade overlay

**File:** `meat-machine-cycle/scripts/core/game_manager.gd` (37–48); `upgrade_selection_controller.gd` (93–95)  
**Current:** `PROCESS_MODE_ALWAYS` on upgrade UI—good.  
**Fix:** Document expected pause stack; test nested pause.  
**Impact:** Low | **Effort:** Low

##### [UIUX-7] Death / victory delays

**File:** `meat-machine-cycle/scripts/main.gd` (399–401, 667–668, 688–689)  
**Current:** Fixed 1.5s / 2s timers.  
**Fix:** Settings slider “transition speed”.  
**Impact:** Low | **Effort:** Low

##### [UIUX-8] Options menu complexity

**File:** `scripts/ui/options_menu_controller.gd` (not fully audited line-by-line)  
**Current:** Many toggles—risk of overwhelming new users.  
**Fix:** Progressive disclosure (Basic / Advanced).  
**Impact:** Low | **Effort:** Medium

##### [UIUX-9] Colorblind mode full-screen overlay layer 127

**File:** `meat-machine-cycle/scripts/core/settings_manager.gd` (299–301)  
**Current:** Top layer ColorRect.  
**Fix:** Verify interaction with other fullscreen UI (upgrade, pause).  
**Impact:** Medium | **Effort:** Low

##### [UIUX-10] Version label styling duplicated

**File:** `title_screen.gd` (20–34); `main_menu_controller.gd` (29–44)  
**Current:** Similar code paths.  
**Fix:** Small shared `VersionLabel` scene/script.  
**Impact:** Low | **Effort:** Low

---

#### 11. Priority stack rank (Impact × 1/Effort — qualitative)

| Rank | ID | Title | Impact | Effort | Phase |
|------|-----|-------|--------|--------|-------|
| 1 | BUG-1 | MetaProgression compile *(fixed)* | Critical | Low | 0 |
| 2 | BUG-2 | EVENT soft-lock | High | Low | 0–1 |
| 3 | FUNC-2 | Event pool hardening | High | Low | 1 |
| 4 | STAB-2 | Same as BUG-2 | High | Low | 1 |
| 5 | FUNC-1 | Real shop | High | High | 2 |
| 6 | ELEG-1 | Split `main.gd` | High | High | 5 |
| 7 | PERF-7 | Extend EnemyQueryCache usage | High | Low | 3 |
| 8 | FUNC-3 | Project version string | Medium | Low | 2 |
| 9 | BUG-5 | Event JSON validation | Medium | Medium | 1 |
| 10 | FUNC-9 | Telemetry opt-out | Medium | Medium | 2 |
| 11 | UIUX-1 | Localize title prompt | Medium | Low | 4 |
| 12 | PERF-2 | Lazy-load music | Medium | Medium | 3 |
| 13 | PERF-4 | Pool death VFX | Medium | Medium | 3 |
| 14 | PERF-5 | Throttle damage numbers | Medium | Medium | 3 |
| 15 | UIUX-3 | Shop UX until built | Medium | Low | 2 |
| 16 | FUNC-5 | Android export preset | High | High | 2 |
| 17 | FUNC-6 | Validate campaign JSON | Medium | Low | 1 |
| 18 | ELEG-4 | game_mode enum | Medium | Low | 5 |
| 19 | BUG-3 | EventBus guard main | Low | Low | 1 |
| 20 | BUG-4 | EventBus guard player | Low | Low | 1 |
| 21 | STAB-3 | Same BUG-3 | Low | Low | 1 |
| 22 | STAB-4 | Same BUG-4 | Low | Low | 1 |
| 23 | STAB-6 | Parse null check events | Low | Low | 1 |
| 24 | FUNC-4 | Boss missing handling | Medium | Low | 2 |
| 25 | ELEG-7 | README | Medium | Low | 5 |
| 26 | ELEG-3 | Deduplicate music lists | Low | Medium | 5 |
| 27 | ELEG-5 | Main menu API | Medium | Medium | 5 |
| 28 | ELEG-6 | Leaderboard queue safety | Medium | Medium | 5 |
| 29 | STAB-7 | Await safety polish | Low | Medium | 1 |
| 30 | STAB-8 | Steam log noise | Low | Low | 5 |
| 31 | STAB-9 | Telemetry rotation | Low | Low | 3 |
| 32 | STAB-10 | Stun cleanup | Low | Medium | 3 |
| 33 | PERF-1 | HUD timer optimization | Low | Low | 3 |
| 34 | PERF-3 | Merger megalith cache | Medium | Low | 3 |
| 35 | PERF-8 | GPU overlay profile | Medium | Medium | 3 |
| 36 | PERF-10 | Lazy SFX | Medium | Medium | 3 |
| 37 | UIUX-2 | A11y on modals | Medium | Medium | 4 |
| 38 | UIUX-5 | First-run vs upgrade stack | Medium | Medium | 4 |
| 39 | UIUX-9 | Colorblind vs UI stack | Medium | Low | 4 |
| 40 | FUNC-7 | Merge arena scripts | Medium | High | 5 |
| 41 | FUNC-8 | Steam opt-out | Low | Low | 4 |
| 42 | FUNC-10 | Achievement string fallback | Low | Low | 4 |
| 43 | ELEG-2 | EventBus refactor | Medium | High | 5 |
| 44 | ELEG-8 | Loc pass | Medium | Medium | 5 |
| 45 | ELEG-9 | Split meta_progression | Medium | High | 5 |
| 46 | ELEG-10 | Editor plugin policy | Low | Low | 5 |
| 47 | PERF-6 | Resolution timer doc | Low | Low | 3 |
| 48 | PERF-9 | Gem lifecycle | Low | Low | 3 |
| 49 | UIUX-7 | Transition speed setting | Low | Low | 4 |
| 50 | UIUX-10 | Version label component | Low | Low | 4 |

---

#### 12. Production readiness checklist (Godot-adapted)

- [x] Critical script errors resolved (`meta_progression.gd` lambda) — verify in CI
- [ ] All manual-completion rooms cannot soft-lock (EVENT/SHOP/SECRET)
- [ ] Loading/error handling for JSON content (`event_pool`, `campaign_data`)
- [ ] `application/config/version` set; release notes process
- [ ] `godot --headless --check-only` in CI for `meat-machine-cycle`
- [ ] Steam: test with GodotSteam enabled; verify graceful degradation without
- [ ] Telemetry: user-visible opt-out for public builds
- [ ] No secrets in repo (export preset password fields empty — verified in sample)
- [ ] Export templates pinned; Windows/Linux signed as needed (`codesign/enable` currently false)
- [ ] Android: export preset + permissions + GLES/mobile testing *(if APK target)*
- [ ] Smoke test: title → menu → run → death → meta save reload
- [ ] Accessibility pass on upgrade UI and main menus
- [ ] Performance profile: boss rooms + max enemies
- [ ] Save compatibility: `MetaProgression` schema version migrations tested

---

#### Confirmation

**Bug report:** `bugreport_mmc_2026-04-11.md` — **5** bugs documented.  
**Upgrade plan:** `upgrade_implementation.md` — **50** findings across 5 categories, **6** implementation phases (Phase 0–5), production readiness checklist complete.

**Code change during audit:** `meat-machine-cycle/scripts/core/meta_progression.gd` — leaderboard callback fix (BUG-1).

### Upgrade Implementation Plan — Meat-Machine-Cycle (MMC)

<details><summary>Sources</summary>

- `meat-machine-cycle/upgrade_implementation.md`

</details>

**Generated:** 2026-04-12
**Version:** 0.1.0 → Target: 1.0.0 (Production Release)

---

#### 1. Executive Summary

MMC is a Godot 4.x roguelike with two game modes (campaign dungeon-crawl and Vampire Survivors-style arena). The codebase is well-structured with a clear event-driven architecture (17 autoload singletons, central EventBus, data-driven Resources). The main production-readiness gaps are: (1) campaign mode has unfinished features (shop, difficulty scaling), (2) code duplication across arena variants creates maintenance drift, (3) missing lifecycle cleanup for upgrade effects, (4) several UI states lack loading/error/empty handling, and (5) performance patterns are mostly solid but can be tightened. The architecture is fundamentally sound — the path to production is hardening, not rewriting.

---

#### 2. Architecture Diagram

##### Current Architecture

```mermaid
graph TD
    subgraph Autoloads["Autoload Singletons"]
        EB[EventBus<br/>Signal Hub]
        GM[GameManager<br/>State/Pause]
        RM[RunManager<br/>Per-Run Data]
        MP[MetaProgression<br/>Persistent Saves]
        SM[SettingsManager<br/>User Config]
        MM[MusicManager<br/>BGM]
        SFX[SFXManager<br/>Sound FX]
        SC[SFXConnector<br/>Event→SFX Bridge]
        GP[GamepadManager<br/>Input]
        SS[ScreenShake<br/>Camera FX]
        AT[AchievementTracker<br/>Steam Achievements]
        ST[SteamManager<br/>Steamworks API]
        TM[Telemetry<br/>Analytics]
        EQC[EnemyQueryCache<br/>Perf Optimization]
        LOC[Loc<br/>Localization]
    end

    subgraph Scenes["Scene Layer"]
        TS[TitleScreen]
        MN[MainMenu]
        CS[CharacterSelect]
        BS[BiomeSelect]
        US[UnlockShop]
        AM[ArenaMain<br/>VS-style Mode]
        CM[Main.gd<br/>Campaign Mode]
        WAM[WaveArenaMain<br/>Wave Mode]
        DS[DeathScreen]
        VS[VictoryScreen]
    end

    subgraph Systems["Runtime Systems"]
        UM[UpgradeManager<br/>In-Run Upgrades]
        XP[XPManager<br/>XP/Leveling]
        RMgr[RoomManager<br/>Room State]
        DG[DungeonGenerator<br/>Proc-Gen]
        AB[ArenaBootstrap<br/>Static Helpers]
    end

    subgraph Entities["Game Entities"]
        PC[CharacterController<br/>Player]
        EN[EnemyBase<br/>Enemies]
        WB[WeaponBase<br/>Weapons]
        WM[WeaponManager<br/>Arsenal]
        PR[Projectile<br/>Bullets]
    end

    subgraph Components["Reusable Components"]
        HC[HealthComponent]
        HB[Hurtbox / Hitbox]
        SEC[StatusEffectComponent]
        SMach[StateMachine]
    end

    subgraph Data["Data Resources"]
        ED[EnemyData .tres]
        UD[UpgradeData .tres]
        WD[WeaponData .tres]
        CD[CharacterData .tres]
        SED[StatusEffectData .tres]
    end

    TS --> MN
    MN --> CS --> BS --> CM
    MN --> CS --> AM
    CM --> DS
    AM --> DS
    CM --> VS
    AM --> VS

    PC --> SMach --> HC
    PC --> WM --> WB --> PR
    EN --> HC --> HB
    EN --> SEC
    WB --> HB

    CM --> UM & XP & RMgr & DG
    AM --> UM & XP

    EB -.->|signals| GM & RM & MP & SM & AT & SC & TM
    MP -->|save/load| ST
```

##### Target Architecture (Proposed Changes Highlighted)

```mermaid
graph TD
    subgraph Autoloads["Autoload Singletons"]
        EB[EventBus]
        GM[GameManager]
        RM[RunManager]
        MP[MetaProgression]
        SM[SettingsManager]
        MM[MusicManager<br/>★ centralized track lists]
        SFX[SFXManager]
        SC[SFXConnector]
        GP[GamepadManager]
        SS[ScreenShake]
        AT[AchievementTracker]
        ST[SteamManager]
        TM[Telemetry]
        EQC[EnemyQueryCache]
        LOC[Loc]
    end

    subgraph Scenes["Scene Layer"]
        TS[TitleScreen]
        MN[MainMenu]
        CS[CharacterSelect]
        BS[BiomeSelect]
        US[UnlockShop<br/>★ shop system]
        AM[ArenaMain]
        CM[Main.gd<br/>★ hp_mult applied]
        WAM[WaveArenaMain]
        DS[DeathScreen<br/>★ endless bonus]
        VS[VictoryScreen]
    end

    subgraph Systems["Runtime Systems"]
        UM[UpgradeManager<br/>★ cleanup_effects called]
        XP[XPManager]
        RMgr[RoomManager<br/>★ Godot 4 signals]
        DG[DungeonGenerator<br/>★ difficulty mult]
        AB[ArenaBootstrap<br/>★ more shared logic]
    end

    style MM fill:#ffd,stroke:#aa0
    style US fill:#ffd,stroke:#aa0
    style CM fill:#ffd,stroke:#aa0
    style DS fill:#ffd,stroke:#aa0
    style UM fill:#ffd,stroke:#aa0
    style RMgr fill:#ffd,stroke:#aa0
    style DG fill:#ffd,stroke:#aa0
    style AB fill:#ffd,stroke:#aa0
```

---

#### 3. Improvement Audit (50 Findings)

---

##### Category 1 — Funktionalität (FUNC)

##### [FUNC-1] Shop system is a non-functional placeholder

**File:** `scripts/main.gd` (lines 499–521)
**Current:** Shop room displays a hardcoded "under construction" message.
**Problem:** Scrap economy has no outlet. Players collect scrap with no way to spend it, creating dead game flow.
**Fix:** Implement ShopUI scene with 3–4 purchasable items (random upgrades at 2x scrap cost, healing at fixed cost, weapon reroll). Wire `RunManager.scrap` as currency.
**Impact:** High
**Effort:** High (1+ days)

##### [FUNC-2] Difficulty setting has zero gameplay effect

**File:** `scripts/core/settings_manager.gd` (lines 12–14)
**Current:** `DIFFICULTY_MULT` array exists but `get_difficulty_mult()` is never called.
**Problem:** Players selecting INSANE difficulty get the same experience as EASY. False advertising in the options menu.
**Fix:** Apply `SettingsManager.get_difficulty_mult()` to enemy HP/damage in `RunManager.start_run()`. Scale XP and NCPF rewards proportionally.
**Impact:** High
**Effort:** Medium (half-day)

##### [FUNC-3] Campaign enemy HP scaling is missing

**File:** `scripts/main.gd` (lines 187–221)
**Current:** `DungeonGenerator.get_enemy_config()` returns `hp_mult` but it's never applied to spawned enemies.
**Problem:** Campaign progression feels flat — room 1 and room 8 enemies are equally tough.
**Fix:** After spawning each enemy, apply `config["hp_mult"]` to their `HealthComponent.max_hp`.
**Impact:** High
**Effort:** Low (<2h)

##### [FUNC-4] Event rooms have limited variety

**File:** `scripts/main.gd` (lines 523–617)
**Current:** Event room pool has 5 events, some with trivial "gamble 50% HP" mechanics.
**Problem:** Repetitive events reduce replayability. Players memorize the small pool quickly.
**Fix:** Add 5–8 additional events. Move event definitions to Resource files for data-driven event creation.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [FUNC-5] Secret room implementation is minimal

**File:** `scripts/main.gd` (lines 619–654)
**Current:** Secret rooms spawn a random legendary upgrade with no discovery mechanic.
**Problem:** No exploration or puzzle element — the "secret" is just an RNG room type in the sequence.
**Fix:** Add a discovery mechanic (hidden wall, timed challenge, or enemy variant) before revealing the secret reward.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [FUNC-6] No save/restore for mid-campaign runs

**File:** `scripts/core/run_manager.gd` (entire file)
**Current:** Run state persists in memory via autoload but is lost if the application quits mid-run.
**Problem:** Campaign runs through multiple biomes can be 30+ minutes. Application crash or Alt-F4 loses all progress.
**Fix:** Add `RunManager.save_checkpoint()` and `restore_checkpoint()` using a `ConfigFile` at `user://run_checkpoint.save`. Call save at every room transition.
**Impact:** High
**Effort:** High (1+ days)

##### [FUNC-7] Telemetry endpoint is hardcoded with no fallback

**File:** `scripts/core/telemetry.gd` (line 8)
**Current:** Telemetry URL is hardcoded. No timeout, no retry, no offline queue.
**Problem:** If the endpoint is down, every telemetry call silently fails. No data recovery. Potential for hanging HTTPClient connections.
**Fix:** Add request timeout (5s), retry queue (up to 3 attempts), and offline buffer that flushes on reconnection.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [FUNC-8] Localization is missing for several UI strings

**File:** `scripts/ui/options_menu_controller.gd` (lines 450, 520, 750+)
**Current:** Many label texts are hardcoded German strings like "Zurück", "Speichern", "Schwierigkeit".
**Problem:** Non-German players see untranslated strings. The `Loc.t()` system exists but isn't used consistently.
**Fix:** Replace all hardcoded strings with `Loc.t("key")` calls. Add missing keys to localization JSON files.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [FUNC-9] Character unlock conditions are not displayed to players

**File:** `scripts/core/meta_progression.gd` (lines 211–248)
**Current:** Unlock conditions are defined in code (e.g., "kill 500 enemies") but no UI shows the player what they need to do.
**Problem:** Players can't work towards unlocking characters because they don't know the requirements.
**Fix:** Add unlock condition hints to CharacterSelect screen. Display progress toward each condition.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [FUNC-10] Rest room fully heals without cost

**File:** `scripts/main.gd` (lines 657–678)
**Current:** Rest rooms heal the player to 100% HP with no cost or tradeoff.
**Problem:** Eliminates tension from HP management. In most roguelikes, healing has a cost (skip upgrade, spend currency, random debuff).
**Fix:** Offer a choice: heal 50% free or 100% for scrap. Or heal fully but skip next upgrade.
**Impact:** Low
**Effort:** Low (<2h)

---

##### Category 2 — Eleganz / Code Quality (ELEG)

##### [ELEG-1] Music track arrays duplicated in 3 files

**File:** `scripts/main.gd` (116–136), `scripts/arena_main.gd` (195–221), `scripts/ui/options_menu_controller.gd` (~1050)
**Current:** Identical 19-track `arena_tracks` and 4-track `boss_tracks` arrays are hardcoded in three separate files.
**Problem:** Track lists have already drifted (options menu only has 8). Adding a track requires 3 edits.
**Fix:** Define arrays once as `static var` in `MusicManager`. All consumers read from `MusicManager.arena_tracks`.
**Impact:** Medium
**Effort:** Low (<2h)

##### [ELEG-2] ArenaBootstrap static helpers only partially adopted

**File:** `scripts/core/arena_bootstrap.gd` (entire file), `scripts/main.gd`, `scripts/arena_main.gd`
**Current:** `ArenaBootstrap` consolidates shared setup logic, but `main.gd` and `arena_main.gd` still duplicate ~80 lines of player setup, camera setup, and UI initialization.
**Problem:** Changes to player initialization need to be made in 3 places (main.gd, arena_main.gd, wave_arena_main.gd).
**Fix:** Move remaining duplicated setup into `ArenaBootstrap` static methods: `setup_hud()`, `setup_pause_menu()`, `connect_game_signals()`.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [ELEG-3] Programmatic UI construction produces 100+ line methods

**File:** `scripts/ui/options_menu_controller.gd` (entire file — 1141 lines)
**Current:** The entire options menu is built procedurally in `_build_*` methods, each 80–150 lines long.
**Problem:** UI changes require modifying dense imperative code. No visual preview in Godot editor. Debugging layout issues is painful.
**Fix:** Extract reusable UI builders: `UIFactory.create_slider()`, `UIFactory.create_toggle()`, `UIFactory.create_dropdown()`. Or migrate the options menu to a `.tscn` scene with script-driven value binding.
**Impact:** Medium
**Effort:** High (1+ days)

##### [ELEG-4] Magic numbers throughout combat calculations

**File:** `scripts/characters/character_stats.gd` (lines 64–78)
**Current:** Soft cap formula uses raw numbers: `1.0 / (1.0 + exp(-8.0 * (x - 0.6)))` and `base_val * (2.0 + 3.0 * log(1.0 + (raw - 2.0)))`.
**Problem:** Tuning combat feel requires finding and understanding scattered magic numbers.
**Fix:** Extract to named constants: `const SOFT_CAP_STEEPNESS := 8.0`, `const SOFT_CAP_MIDPOINT := 0.6`, etc. Or move formula params to a `BalanceConfig` Resource.
**Impact:** Low
**Effort:** Low (<2h)

##### [ELEG-5] DungeonGenerator returns untyped dictionaries

**File:** `scripts/rooms/dungeon_generator.gd` (lines 100–138)
**Current:** `get_enemy_config()` returns `{"pool": Array, "count": int, "hp_mult": float}` as a raw `Dictionary`.
**Problem:** No compile-time safety. Misspelling `"hp_mult"` as `"hp_multi"` causes silent bugs. Consumers must know the schema by reading source.
**Fix:** Create `class EnemyConfig` with typed fields, or use a `Resource` subclass.
**Impact:** Low
**Effort:** Low (<2h)

##### [ELEG-6] UpgradeManager is 776 lines — does too much

**File:** `scripts/upgrades/upgrade_manager.gd` (entire file)
**Current:** Single file handles: upgrade storage, selection logic with pity system, rarity weighting, tag synergies, effect script loading, event forwarding, stat application.
**Problem:** Hard to reason about, hard to test individual aspects, high coupling.
**Fix:** Extract into: `UpgradePool` (selection/weighting), `UpgradeEffectRunner` (effect scripts/cleanup), `UpgradeInventory` (storage/stacking). UpgradeManager becomes a thin coordinator.
**Impact:** Medium
**Effort:** High (1+ days)

##### [ELEG-7] Weapon data arrays defined inline instead of in Resources

**File:** `scripts/core/arena_bootstrap.gd` (lines 9–49)
**Current:** `ALL_WEAPON_DATA` and `ALL_CHARACTER_DATA` are `static var` arrays of preloaded `.tres` paths.
**Problem:** Adding a weapon or character requires editing code. Should be discoverable from the resource filesystem.
**Fix:** Use `DirAccess.open("res://resources/weapons/")` to auto-discover all `.tres` weapon files. Same for characters.
**Impact:** Low
**Effort:** Low (<2h)

##### [ELEG-8] Dead code: unused signals in EventBus

**File:** `scripts/core/event_bus.gd` (entire file — 127 lines)
**Current:** Several signals like `wave_spawned`, `status_effect_expired` appear defined but no `emit` call exists in the codebase.
**Problem:** Bloats the EventBus interface. New developers don't know which signals are live.
**Fix:** Grep for each signal's emit call. Remove unused signals. Add `## Active` / `## Reserved` section comments.
**Impact:** Low
**Effort:** Low (<2h)

##### [ELEG-9] MetaProgression.gd is 908 lines — mixed responsibilities

**File:** `scripts/core/meta_progression.gd` (entire file)
**Current:** Single file handles: MeatCoin economy, permanent upgrades, character/weapon unlocks, highscores, lifetime stats, save/load, Steam Cloud sync, Steam Leaderboards.
**Problem:** Changing save format risks breaking unrelated features. Testing highscores means loading the entire progression system.
**Fix:** Extract `HighscoreManager`, `UnlockTracker`, and `SaveManager` as separate classes. MetaProgression delegates to them.
**Impact:** Medium
**Effort:** High (1+ days)

##### [ELEG-10] Inconsistent coding style: snake_case vs PascalCase for local vars

**File:** Various (e.g., `main.gd` line 320 uses `UpgradeChoices` as a local var)
**Current:** Some local variables use PascalCase, which GDScript convention reserves for class names and constants.
**Problem:** Reduces readability. `UpgradeChoices` reads like a class reference, not a local array.
**Fix:** Rename PascalCase local variables to snake_case throughout the codebase. GDScript style guide: locals and parameters are `snake_case`.
**Impact:** Low
**Effort:** Low (<2h)

---

##### Category 3 — Stabilität (STAB)

##### [STAB-1] UpgradeManager effect cleanup never called on run end

**File:** `scripts/upgrades/upgrade_manager.gd` (lines 741–745)
**Current:** `cleanup_effects()` exists but is never called. Upgrade effects that hold EventBus connections, timers, or tweens are orphaned when the scene changes.
**Problem:** Signal connections may persist across scene changes, causing callbacks on freed objects → crash.
**Fix:** Call `cleanup_effects()` in both `main.gd._on_player_died()` and `_on_victory()` before scene change.
**Impact:** High
**Effort:** Low (<2h)

##### [STAB-2] Engine.time_scale not restored after hit-freeze if player dies during freeze

**File:** `scripts/systems/screen_shake.gd` (lines 85–99)
**Current:** `hit_freeze()` sets `Engine.time_scale = 0.05` and restores to 1.0 after a timer. Player death triggers `_on_player_died_slow()` which also modifies `time_scale`. If hit-freeze timer fires after death handler, it resets time_scale back to 1.0, overriding the death slow-motion.
**Problem:** Visual inconsistency during death sequence. Potential for time_scale stuck at unexpected values.
**Fix:** Add a `_freeze_active` guard. Death handler should `.kill()` the freeze timer before setting its own time_scale. Or use a priority stack for time_scale modifications.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-3] MetaProgression save corruption risk — no atomic write

**File:** `scripts/core/meta_progression.gd` (lines 740–780)
**Current:** `_save_file()` writes directly to `user://meta_progression.save`. A crash mid-write corrupts the file. The backup mechanism (`_save_backup()`) only saves at specific moments, not every save.
**Problem:** If the app crashes during `_save_file()`, the save is corrupted and the backup may be stale.
**Fix:** Write to a temp file first, then rename atomically: `file.save("user://meta_progression.save.tmp")` → `DirAccess.rename_absolute()`.
**Impact:** High
**Effort:** Low (<2h)

##### [STAB-4] No guard against double scene transition

**File:** `scripts/main.gd` (lines 683–710)
**Current:** `_on_player_died()` and `_on_victory()` both call `get_tree().change_scene_to_file()` after a timer. If both signals fire close together (edge case: player dies on the same frame as completing the arena), two scene changes queue up.
**Problem:** Potential crash or undefined state from double scene load.
**Fix:** Add a `_transitioning: bool` guard. Check it before any `change_scene_to_file()` call.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-5] Projectile pooling absent — rapid fire causes allocation spikes

**File:** `scripts/weapons/weapon_base.gd` (lines 130–175)
**Current:** Every shot instantiates a new projectile scene. High fire-rate weapons (10+ shots/sec) with split projectiles create 20+ instantiations per second.
**Problem:** GC pressure and frame spikes during intense combat. `instantiate()` is expensive with complex scenes.
**Fix:** Implement a ProjectilePool (pre-allocate 50–100 projectiles, recycle on timeout/hit).
**Impact:** Medium
**Effort:** Medium (half-day)

##### [STAB-6] StatusEffectComponent doesn't handle entity freed during DoT tick

**File:** `scripts/components/status_effect_component.gd` (lines 195–220)
**Current:** DoT damage is applied via `_on_dot_tick()` timer callback. If the enemy is freed between tick intervals, the callback fires on a freed object.
**Problem:** `Invalid instance` errors in the log. Potential crash if the timer holds the last reference.
**Fix:** Check `is_instance_valid(owner)` at the start of every tick callback. Kill timer if invalid.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-7] XPManager division by zero if xp_multiplier becomes 0

**File:** `scripts/pickups/xp_manager.gd` (line 35)
**Current:** `xp_for_next_level` calculation uses the XP multiplier from character stats. If an upgrade or bug sets `xp_multiplier` to 0, the level-up threshold becomes 0, causing infinite level-ups in a single frame.
**Problem:** Soft-lock: infinite loop of level-ups freezes the game.
**Fix:** Clamp `xp_multiplier` to `max(0.01, xp_multiplier)` before calculation.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-8] Steam API calls not guarded for non-Steam builds

**File:** `scripts/core/steam_manager.gd` (lines 20–30)
**Current:** `_ready()` checks `Engine.has_singleton("Steam")` but subsequent methods like `set_stat_int()` don't recheck. If Steam DLL is present but initialization failed, calls may crash.
**Problem:** Non-Steam builds (itch.io, direct download) must never call Steam API.
**Fix:** Add `if not _initialized: return` guard to every public method. Already partially done but inconsistent.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-9] Array index access without bounds check in DungeonGenerator

**File:** `scripts/rooms/dungeon_generator.gd` (lines 55–70)
**Current:** `room_sequence[idx]` accessed without bounds validation in several places. If `generate_room_sequence()` produces fewer rooms than expected (e.g., biome config error), runtime crash.
**Problem:** Unguarded array access is a crash risk for any data-driven system.
**Fix:** Add `assert(idx < room_sequence.size())` or clamp access with fallback to a default room type.
**Impact:** Medium
**Effort:** Low (<2h)

##### [STAB-10] Tween references not killed before creating new ones

**File:** `scripts/ui/death_screen_controller.gd` (lines 120–180), `scripts/characters/player_sprite.gd` (line 40)
**Current:** Several scripts create tweens without storing a reference or killing the previous one. If a tween-creating function is called rapidly, multiple tweens stack.
**Problem:** Visual glitches (overlapping animations), potential memory leak from accumulated tween objects.
**Fix:** Store tween in a member var, call `.kill()` before creating a new one. Per CLAUDE.md rules.
**Impact:** Low
**Effort:** Low (<2h)

---

##### Category 4 — Geschwindigkeit / Performance (PERF)

##### [PERF-1] Enemy spawning instantiates scenes without preloading

**File:** `scripts/main.gd` (lines 190–200), `scripts/arena_main.gd` (lines 280–310)
**Current:** `enemy_data.scene.instantiate()` loads the packed scene from the `.tres` resource on demand. In waves with 20+ enemies, this causes a visible frame hitch.
**Problem:** Noticeable stutter when large waves spawn, especially on lower-end hardware.
**Fix:** Preload all enemy scenes at `_ready()` time. Or use a spawn queue that instantiates 3–5 enemies per frame across multiple frames.
**Impact:** High
**Effort:** Medium (half-day)

##### [PERF-2] No projectile pooling — GC pressure from rapid instantiation

**File:** `scripts/weapons/weapon_base.gd` (lines 130–175)
**Current:** Every projectile is `instantiate()`d fresh and `queue_free()`d on hit/timeout.
**Problem:** At 10+ weapons with 5+ fire rate, hundreds of instantiations per second. GC stalls visible.
**Fix:** Object pool: pre-allocate N projectiles, `.visible = false` when inactive, recycle from pool.
**Impact:** High
**Effort:** Medium (half-day)

##### [PERF-3] get_tree().get_nodes_in_group("enemy") called every physics frame per weapon

**File:** `scripts/core/enemy_query_cache.gd` (lines 14–19)
**Current:** Cache refreshes once per physics frame, which is good. But `get_nodes_in_group()` still scans the full group each frame.
**Problem:** With 50+ enemies and 10 weapons, the single-frame cache is efficient, but `get_nodes_in_group` itself is O(n) on the group size.
**Fix:** Already mitigated by caching. Further optimization: maintain the enemy list manually via group `add`/`remove` signals instead of querying each frame. Only viable if Godot's group change signals are reliable.
**Impact:** Low
**Effort:** Medium (half-day)

##### [PERF-4] XP gems not pooled — large kill chains create thousands of nodes

**File:** `scripts/pickups/xp_gem.gd`, `scripts/enemies/enemy_base.gd` (death handler)
**Current:** Every enemy death spawns 1–3 XP gem instances. In arena mode with 100+ kills per wave, thousands of gem nodes accumulate before the magnet collects them.
**Problem:** Scene tree bloat slows physics processing. Each gem has its own `Area2D` for collection detection.
**Fix:** Pool XP gems. Pre-allocate 200, recycle on collection. Or use a batch collection system: when gems are within magnet range, just add XP directly without individual gem physics.
**Impact:** High
**Effort:** Medium (half-day)

##### [PERF-5] StatusEffectComponent creates ColorRect icons per effect per enemy

**File:** `scripts/components/status_effect_component.gd` (lines 50–80)
**Current:** Pre-allocates 5 `ColorRect` nodes per enemy for status icons. With 50 enemies × 5 ColorRects = 250 extra nodes.
**Problem:** Node count inflation. Most enemies never have 5 simultaneous effects.
**Fix:** Lazy initialization: only create ColorRects when an effect is actually applied. Or use a single sprite-sheet-based icon system.
**Impact:** Low
**Effort:** Low (<2h)

##### [PERF-6] Arena main runs room_manager logic unnecessarily

**File:** `scripts/arena_main.gd` (lines 15–20)
**Current:** `room_manager` is instantiated in arena mode even though arena has no rooms — it's wave-based.
**Problem:** Unnecessary signal connections and room tracking logic running in the background.
**Fix:** Don't instantiate `RoomManager` in arena mode. Only use it in campaign.
**Impact:** Low
**Effort:** Low (<2h)

##### [PERF-7] OptionsMenuController rebuilds entire UI on every open

**File:** `scripts/ui/options_menu_controller.gd` (line 70)
**Current:** `_build_options_ui()` is called in `_ready()`. If the options menu is a persistent scene (not freed between opens), this is fine. But if it's re-instantiated each time, the full UI rebuild (1100 lines of setup) runs every open.
**Problem:** Noticeable delay when opening options during gameplay.
**Fix:** Ensure the options menu is instantiated once and shown/hidden. Don't re-instantiate.
**Impact:** Low
**Effort:** Low (<2h)

##### [PERF-8] DamageCalculator creates new DamageResult objects per hit

**File:** `scripts/systems/damage_calculator.gd` (return value)
**Current:** Every damage calculation returns a new `DamageResult` object. High fire-rate scenarios produce hundreds per second.
**Problem:** GC churn from short-lived objects.
**Fix:** Use a struct-like approach: return a `Dictionary` (value type, no GC), or reuse a static `DamageResult` instance for sequential processing.
**Impact:** Low
**Effort:** Low (<2h)

##### [PERF-9] Camera smoothing uses _process instead of _physics_process

**File:** Multiple camera scripts
**Current:** Camera follow logic runs in `_process()`, which fires at display refresh rate (144Hz on fast monitors).
**Problem:** Camera updates at 144Hz while game logic runs at 60Hz physics rate. Wastes cycles on redundant interpolation.
**Fix:** Move camera follow to `_physics_process()` with interpolation to display frame for smoothness.
**Impact:** Low
**Effort:** Low (<2h)

Only 9 genuine issues found in this category — padding omitted.

---

##### Category 5 — UI/UX (UIUX)

##### [UIUX-1] No loading indicator during scene transitions

**File:** `scripts/main.gd` (lines 400, 683, 704)
**Current:** `get_tree().change_scene_to_file()` is called directly. During load, the screen freezes.
**Problem:** Players see a frozen frame for 0.5–2 seconds. No feedback that the game is working.
**Fix:** Add a transition screen (fade to black, spinning icon). Use `ResourceLoader.load_threaded_request()` for async loading.
**Impact:** High
**Effort:** Medium (half-day)

##### [UIUX-2] Death screen doesn't show cause of death

**File:** `scripts/ui/death_screen_controller.gd` (entire file)
**Current:** Death screen shows stats (kills, time, level) but not what killed the player.
**Problem:** Players can't learn from deaths. "What hit me?" is the first question after dying in a roguelike.
**Fix:** Track last damage source in `HealthComponent`. Display enemy name/type on death screen.
**Impact:** Medium
**Effort:** Low (<2h)

##### [UIUX-3] No run map visualization for campaign mode

**File:** `scripts/rooms/dungeon_generator.gd`, `scripts/main.gd`
**Current:** DungeonGenerator produces a room sequence but there's no visual map. Players don't know what's coming.
**Problem:** Core roguelike expectation — players want to plan routes (skip shop for more combat XP, etc.).
**Fix:** Create a `RunMap` UI scene showing room types as connected nodes. Highlight current room. Show upcoming types.
**Impact:** High
**Effort:** High (1+ days)

##### [UIUX-4] Upgrade selection UI has no comparison to current stats

**File:** UI for upgrade choices (via EventBus)
**Current:** Upgrade cards show name, description, and icon. No before/after stat comparison.
**Problem:** Players can't make informed decisions without knowing their current stat values.
**Fix:** Add a stat comparison tooltip or bar showing current → new value for affected stats.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [UIUX-5] HUD doesn't show current weapon stats or cooldowns

**File:** HUD scene/script
**Current:** HUD shows HP bar, XP bar, level, wave counter. No weapon info.
**Problem:** Players with 6 weapons don't know which is on cooldown or what their damage output is.
**Fix:** Add weapon icon row to HUD with cooldown radial indicators.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [UIUX-6] Pause menu has no run summary

**File:** Pause menu scene
**Current:** Pause menu shows Resume, Options, Quit. No run info.
**Problem:** Players can't check their current upgrades, stats, or run progress while paused.
**Fix:** Add an "Upgrades" tab to the pause menu showing all collected upgrades and current stats.
**Impact:** Medium
**Effort:** Medium (half-day)

##### [UIUX-7] No controller navigation hints on menus

**File:** All menu scripts
**Current:** Menus work with controller but don't show button prompts (A to select, B to back).
**Problem:** Controller players have to guess which button does what.
**Fix:** Add input glyph overlay that updates based on last input device (keyboard vs. controller).
**Impact:** Medium
**Effort:** Medium (half-day)

##### [UIUX-8] Character select doesn't show character abilities or stats

**File:** Character selection UI
**Current:** Character select shows character sprite and name. No stats or ability descriptions.
**Problem:** Players can't make an informed character choice without knowing their strengths.
**Fix:** Add stat bars (HP, Speed, Damage, Special) and starting weapon/ability description.
**Impact:** Medium
**Effort:** Low (<2h)

##### [UIUX-9] No accessibility option for text size scaling

**File:** `scripts/core/settings_manager.gd`
**Current:** Colorblind mode and screen shake toggle exist. No text size option.
**Problem:** Players with visual impairments or on large screens can't adjust text size.
**Fix:** Add a UI scale slider (0.8x – 1.5x) that applies to the root `CanvasLayer` or `Control` theme scale.
**Impact:** Medium
**Effort:** Low (<2h)

##### [UIUX-10] Victory screen is minimal compared to death screen

**File:** Victory screen scene
**Current:** Victory screen shows basic "you won" message without the stat detail that death screen provides.
**Problem:** Winning feels less rewarding than dying. No celebration of the run's achievements.
**Fix:** Mirror death screen's stat display on victory. Add a highlight reel (best weapon, most kills enemy type, fastest boss kill).
**Impact:** Medium
**Effort:** Medium (half-day)

---

#### 4. Bug Fix Phase (Phase 0)

| # | Bug | Severity | File | Fix Summary | Effort |
|---|-----|----------|------|-------------|--------|
| BUG-1 | Enemy HP mult not applied in campaign | High | main.gd:187 | Apply config["hp_mult"] to HealthComponent | Low |
| BUG-2 | Shop is a placeholder | High | main.gd:499 | Implement shop or remove shop rooms | High |
| BUG-3 | Hurt state never entered | Medium | character_controller.gd:166 | Wire state transition or remove dead state | Low |
| BUG-4 | Time_scale conflict hit-freeze vs death | Medium | screen_shake.gd:37 | process_always flag on all gameplay timers | Low |
| BUG-5 | Music tracks duplicated in 3 files | Medium | main.gd, arena_main.gd, options | Centralize in MusicManager | Low |
| BUG-6 | Difficulty setting non-functional | Medium | settings_manager.gd:12 | Apply mult to enemy HP/damage | Medium |
| BUG-7 | Godot 3 signal emission pattern | Low | room_manager.gd:37 | Use Godot 4 signal.emit() | Low |
| BUG-8 | Label parent fallback missing | Low | arena_main.gd:416 | Guard get_node_or_null with fallback | Low |
| BUG-9 | Upgrade UI hang with no fallback | Medium | main.gd:291 | Add timeout/skip button | Low |
| BUG-10 | Resolution fullscreen sentinel fragile | Low | settings_manager.gd:122 | Explicit FULLSCREEN_INDEX const | Low |
| BUG-11 | Endless mode NCPF doesn't scale | Low | death_screen_controller.gd:33 | Add endless wave bonus | Low |
| BUG-12 | cleanup_effects() never called | Medium | upgrade_manager.gd:741 | Call on run end | Low |
| BUG-13 | quit_to_main_menu doesn't change scene | Low | game_manager.gd:62 | Implement or rename | Low |
| BUG-14 | Stale enemy cache mid-frame | Low | enemy_query_cache.gd:14 | Invalidate on enemy_killed | Low |

---

#### 5. Implementation Phases

##### Phase 0 — Critical Bug Fixes (Unblocks everything — do immediately)

**Goal:** Fix all confirmed bugs that affect gameplay correctness.

**Tasks:**
1. BUG-1: Apply hp_mult in `main.gd._spawn_enemies_for_room()` (main.gd:187)
2. BUG-3: Either integrate Hurt state or remove it (character_controller.gd, hurt.gd)
3. BUG-4: Fix all timers to use `process_always` flag (screen_shake.gd, main.gd)
4. BUG-5: Centralize music track lists in MusicManager (music_manager.gd)
5. BUG-7: Update room_manager signal emission to Godot 4 (room_manager.gd:37)
6. BUG-9: Add timeout/skip to upgrade selection (main.gd:291)
7. BUG-10: Add FULLSCREEN_INDEX const (settings_manager.gd)
8. BUG-12: Call cleanup_effects() on run end (main.gd, arena_main.gd)
9. BUG-13: Fix or rename quit_to_main_menu (game_manager.gd:62)
10. BUG-14: Invalidate EnemyQueryCache on enemy_killed signal (enemy_query_cache.gd)

**Definition of Done:** All 10 fixes verified. No runtime errors in 10 full runs (5 campaign, 5 arena).
**Estimated effort:** 1 day

##### Phase 1 — Stability Hardening (No more crashes, all error states covered)

**Goal:** Eliminate crash risks, ensure clean lifecycle management, guard all edge cases.

**Tasks:**
1. STAB-1: Wire cleanup_effects() (already in Phase 0 — verified here)
2. STAB-2: Fix Engine.time_scale priority/stack (screen_shake.gd)
3. STAB-3: Implement atomic save writes (meta_progression.gd)
4. STAB-4: Add _transitioning guard to all scene changes (main.gd, arena_main.gd)
5. STAB-5: Implement ProjectilePool for weapon_base.gd
6. STAB-6: Guard StatusEffectComponent tick against freed entities
7. STAB-7: Clamp xp_multiplier to min 0.01 (xp_manager.gd)
8. STAB-8: Consistent Steam API guards (steam_manager.gd)
9. STAB-9: Bounds-check DungeonGenerator array access
10. STAB-10: Kill old tweens before creating new ones everywhere

**Definition of Done:** 50 consecutive runs (25 campaign, 25 arena) with no crashes. Zero `Invalid instance` errors in output log.
**Estimated effort:** 2–3 days

##### Phase 2 — Functionality Completion (All core flows working end-to-end)

**Goal:** Every feature that exists in code actually works. No placeholders.

**Tasks:**
1. FUNC-1: Implement shop system (main.gd, new shop_ui.gd)
2. FUNC-2: Wire difficulty setting to gameplay (settings_manager.gd, run_manager.gd)
3. FUNC-3: Campaign enemy HP scaling (already in Phase 0 — extended testing)
4. BUG-6: Difficulty mult applied (already in Phase 0)
5. BUG-11: Endless mode NCPF bonus (death_screen_controller.gd)
6. FUNC-6: Mid-run save/restore for campaigns (run_manager.gd)
7. FUNC-7: Telemetry resilience (telemetry.gd)
8. FUNC-8: Complete localization coverage (all UI scripts, loc_*.json)
9. FUNC-9: Character unlock condition display (character_select.gd)
10. FUNC-10: Rest room with cost/tradeoff (main.gd)

**Definition of Done:** All screens have functional features. Shop spends scrap. Difficulty changes enemy stats. Campaigns can be resumed after quit. All UI text uses Loc.t().
**Estimated effort:** 5–7 days

##### Phase 3 — Performance (Fast, smooth, memory-efficient)

**Goal:** Consistent 60fps on target hardware. No frame spikes above 16ms.

**Tasks:**
1. PERF-1: Preload enemy scenes at ready time
2. PERF-2: ProjectilePool implementation (links to STAB-5)
3. PERF-4: XP gem pooling or batch collection
4. PERF-5: Lazy StatusEffect icon creation
5. PERF-6: Don't instantiate RoomManager in arena mode
6. PERF-7: Options menu instantiated once
7. PERF-8: DamageResult as Dictionary or static instance
8. PERF-9: Camera in _physics_process with interpolation
9. Profile full endgame scenario (50+ enemies, 6 weapons, all effects)

**Definition of Done:** 60fps maintained in worst-case scenario (50 enemies, all weapons firing, all effects active) on min-spec hardware. No GC stalls > 5ms.
**Estimated effort:** 3–4 days

##### Phase 4 — UI/UX Polish (Production-grade look and feel)

**Goal:** Every screen feels complete. Players always know what's happening and what to do next.

**Tasks:**
1. UIUX-1: Loading/transition screens
2. UIUX-2: Cause of death on death screen
3. UIUX-3: Run map visualization for campaign
4. UIUX-4: Upgrade stat comparison
5. UIUX-5: Weapon cooldown indicators on HUD
6. UIUX-6: Pause menu run summary
7. UIUX-7: Controller button prompts
8. UIUX-8: Character select stat display
9. UIUX-9: Text size accessibility option
10. UIUX-10: Victory screen stat detail

**Definition of Done:** Every screen has loading, error, and empty states. Controller prompts visible. Death screen shows cause. Run map functional.
**Estimated effort:** 5–7 days

##### Phase 5 — Code Quality (Architecture, elegance, maintainability)

**Goal:** Clean, maintainable codebase. No 900-line files. Clear separation of concerns.

**Tasks:**
1. ELEG-1: Centralize music track lists (done in Phase 0)
2. ELEG-2: Extend ArenaBootstrap adoption
3. ELEG-3: UIFactory for programmatic UI components
4. ELEG-4: Named constants for combat math
5. ELEG-5: Typed EnemyConfig class
6. ELEG-6: Split UpgradeManager into 3 classes
7. ELEG-7: Auto-discover weapon/character Resources
8. ELEG-8: Clean up unused EventBus signals
9. ELEG-9: Split MetaProgression into focused managers
10. ELEG-10: Fix snake_case consistency

**Definition of Done:** No file exceeds 500 lines. All data structures are typed. Zero unused signals. GDScript style guide compliance.
**Estimated effort:** 4–5 days

---

#### 6. Module Breakdown

```mermaid
graph LR
    subgraph GameModes["Game Modes"]
        CAMP[Campaign<br/>main.gd]
        ARENA[Arena<br/>arena_main.gd]
        WAVE[Wave Arena<br/>wave_arena_main.gd]
    end

    subgraph Core["Core Singletons"]
        EB[EventBus]
        GM[GameManager]
        RM[RunManager]
        MP[MetaProgression]
        SM[SettingsManager]
    end

    subgraph Combat["Combat Systems"]
        WB[WeaponBase]
        WM[WeaponManager]
        HC[HealthComponent]
        HH[Hitbox / Hurtbox]
        SEC[StatusEffects]
        DC[DamageCalculator]
    end

    subgraph Progression["Progression"]
        UM[UpgradeManager]
        XP[XPManager]
        DG[DungeonGenerator]
    end

    subgraph UI["UI Layer"]
        HUD[HUD]
        DS[DeathScreen]
        VS[VictoryScreen]
        OPT[OptionsMenu]
        CS[CharacterSelect]
        SHOP[Shop ★]
        MAP[RunMap ★]
    end

    subgraph Audio["Audio"]
        MM[MusicManager]
        SFX[SFXManager]
        SFC[SFXConnector]
    end

    subgraph Platform["Platform Integration"]
        STM[SteamManager]
        AT[AchievementTracker]
        TM[Telemetry]
    end

    subgraph Entities["Entities"]
        PC[Player / CharacterController]
        EN[EnemyBase + Variants]
        PROJ[Projectile]
    end

    CAMP --> RM & UM & XP & DG
    ARENA --> RM & UM & XP
    WAVE --> RM & UM & XP

    PC --> WM --> WB --> PROJ
    WB --> DC
    PC --> HC --> HH
    EN --> HC --> HH
    EN --> SEC

    UM --> EB
    XP --> EB
    MP --> STM
    AT --> STM
    SFC --> EB & SFX

    HUD --> EB
    DS --> RM & MP
    OPT --> SM
    SHOP --> RM
    MAP --> DG
```

---

#### 7. Priority Stack Rank

| Rank | ID | Title | Impact | Effort | Phase |
|------|----|-------|--------|--------|-------|
| 1 | BUG-1 | Enemy HP mult not applied | High | Low | 0 |
| 2 | STAB-1 | cleanup_effects never called | High | Low | 0 |
| 3 | STAB-3 | Save corruption risk — no atomic write | High | Low | 1 |
| 4 | STAB-4 | Double scene transition guard | Medium | Low | 1 |
| 5 | BUG-4 | Time_scale conflict hit-freeze vs death | Medium | Low | 0 |
| 6 | BUG-9 | Upgrade UI hang no fallback | Medium | Low | 0 |
| 7 | BUG-12 | cleanup_effects() never called | Medium | Low | 0 |
| 8 | STAB-7 | XP multiplier division by zero | Medium | Low | 1 |
| 9 | STAB-6 | DoT tick on freed entity | Medium | Low | 1 |
| 10 | FUNC-3 | Campaign enemy HP scaling | High | Low | 0 |
| 11 | BUG-5 | Music tracks duplicated | Medium | Low | 0 |
| 12 | FUNC-2 | Difficulty setting non-functional | High | Medium | 2 |
| 13 | UIUX-1 | No loading indicator transitions | High | Medium | 4 |
| 14 | PERF-1 | Enemy scenes not preloaded | High | Medium | 3 |
| 15 | PERF-2 | No projectile pooling | High | Medium | 3 |
| 16 | PERF-4 | XP gems not pooled | High | Medium | 3 |
| 17 | UIUX-3 | No run map for campaign | High | High | 4 |
| 18 | FUNC-1 | Shop is placeholder | High | High | 2 |
| 19 | FUNC-6 | No mid-run save for campaigns | High | High | 2 |
| 20 | STAB-2 | Time_scale priority conflict | Medium | Low | 1 |
| 21 | STAB-8 | Steam API guards inconsistent | Medium | Low | 1 |
| 22 | STAB-9 | DungeonGenerator bounds check | Medium | Low | 1 |
| 23 | STAB-10 | Tween references not killed | Low | Low | 1 |
| 24 | BUG-3 | Hurt state never entered | Medium | Low | 0 |
| 25 | BUG-6 | Difficulty setting no effect | Medium | Medium | 0 |
| 26 | UIUX-2 | Death screen no cause of death | Medium | Low | 4 |
| 27 | UIUX-8 | Character select no stats | Medium | Low | 4 |
| 28 | UIUX-9 | No text size accessibility | Medium | Low | 4 |
| 29 | BUG-7 | Godot 3 signal emission | Low | Low | 0 |
| 30 | BUG-10 | Resolution fullscreen sentinel | Low | Low | 0 |
| 31 | BUG-13 | quit_to_main_menu no scene change | Low | Low | 0 |
| 32 | BUG-14 | Stale enemy cache mid-frame | Low | Low | 0 |
| 33 | ELEG-1 | Music tracks duplicated 3 files | Medium | Low | 5 |
| 34 | ELEG-4 | Magic numbers in combat math | Low | Low | 5 |
| 35 | ELEG-5 | DungeonGenerator untyped dicts | Low | Low | 5 |
| 36 | ELEG-7 | Weapon data arrays inline | Low | Low | 5 |
| 37 | ELEG-8 | Dead signals in EventBus | Low | Low | 5 |
| 38 | ELEG-10 | Inconsistent snake_case | Low | Low | 5 |
| 39 | FUNC-8 | Incomplete localization | Medium | Medium | 2 |
| 40 | FUNC-9 | Unlock conditions not shown | Medium | Medium | 2 |
| 41 | FUNC-7 | Telemetry no fallback | Medium | Medium | 2 |
| 42 | UIUX-4 | Upgrade stat comparison | Medium | Medium | 4 |
| 43 | UIUX-5 | Weapon cooldown HUD | Medium | Medium | 4 |
| 44 | UIUX-6 | Pause menu run summary | Medium | Medium | 4 |
| 45 | UIUX-7 | Controller button prompts | Medium | Medium | 4 |
| 46 | UIUX-10 | Victory screen minimal | Medium | Medium | 4 |
| 47 | ELEG-2 | ArenaBootstrap partial adoption | Medium | Medium | 5 |
| 48 | FUNC-4 | Event room limited variety | Medium | Medium | 2 |
| 49 | FUNC-5 | Secret room minimal | Medium | Medium | 2 |
| 50 | FUNC-10 | Rest room free heal | Low | Low | 2 |
| 51 | PERF-5 | StatusEffect lazy ColorRect | Low | Low | 3 |
| 52 | PERF-6 | RoomManager in arena mode | Low | Low | 3 |
| 53 | PERF-7 | OptionsMenu rebuild per open | Low | Low | 3 |
| 54 | PERF-8 | DamageResult GC churn | Low | Low | 3 |
| 55 | PERF-9 | Camera in _process | Low | Low | 3 |
| 56 | BUG-8 | Label parent fallback | Low | Low | 0 |
| 57 | BUG-11 | Endless NCPF no scale | Low | Low | 2 |
| 58 | STAB-5 | ProjectilePool (links to PERF-2) | Medium | Medium | 1/3 |
| 59 | ELEG-3 | Programmatic UI 100+ line methods | Medium | High | 5 |
| 60 | ELEG-6 | UpgradeManager 776 lines | Medium | High | 5 |
| 61 | ELEG-9 | MetaProgression 908 lines | Medium | High | 5 |
| 62 | PERF-3 | EnemyQueryCache manual list | Low | Medium | 3 |

---

#### 8. Production Readiness Checklist

- [ ] All known critical bugs fixed and verified (14 bugs documented)
- [ ] All screens have loading, error, and empty states
- [ ] No main thread blocking during scene loads (async loading with transition screen)
- [ ] All force-unwrap removed — all `get_node()` calls have `_or_null` variants or `@onready` verification
- [ ] App functions correctly without Steam (graceful degradation in SteamManager)
- [ ] Colorblind mode works on all screens (already partially implemented)
- [ ] Accessibility: minimum touch target size met, text size option available
- [ ] No API keys or secrets committed to source (check telemetry endpoint config)
- [ ] Save files are corruption-resistant (atomic write + backup)
- [ ] Export templates configured for target platforms (Windows, Linux)
- [ ] Godot version pinned in project (currently 4.6)
- [ ] No `Engine.time_scale` conflicts between systems
- [ ] All tweens properly lifecycle-managed (kill before create)
- [ ] Object pooling for high-frequency entities (projectiles, XP gems)
- [ ] All third-party integrations guarded (Steam, Telemetry)
- [ ] Localization complete for all supported languages
- [ ] Controller support verified on all screens with button prompts
- [ ] 60fps maintained in worst-case gameplay scenario
- [ ] Zero `Invalid instance` errors in 50-run stress test
- [ ] Save/load verified across 20 save/quit/resume cycles
- [ ] All upgrade effects clean up properly on run end

---

*Total: 14 bugs documented. 50+ improvement findings across 5 categories. 6 implementation phases. Production readiness checklist with 21 items.*

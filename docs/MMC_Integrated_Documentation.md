# MMC — Integrierte Dokumentation (Live Repo Stand)

> **Erstellt:** 2026-06-28  
> **Autor:** PRISM  
> **Quellen:** Live GitHub-Clone `AstroGolem224/MMC` (Commit `183f8b5`) + PM Tool SQLite (Stand 2026-06-25)  
> **Repo-Pfad:** `~/.hermes/workspace/projects/MMC`  
> **Godot-Projekt:** `meat-machine-cycle/`  
> **Version:** 0.29 · **Engine:** Godot 4.7 (GL Compatibility)

---

## 1) Executive Summary

MMC ist kein Prototyp mehr. Es ist ein **vollständig spielbarer, stark ausgebauter Roguelite** mit:

- **13 spielbaren Charakteren**
- **32 Waffen** (Data) / **130 Weapon-Scenes**
- **137 Enemy-Scenes** / **113 Enemy-Data** über **9 Biome**
- **25 Boss-Data-Einträge** (9 Biome × 2-3 Bosse)
- **10 Arena-Szenen** / **7 Biome im Campaign-Flow** (FINAL_ARENA_INDEX=7)
- **15 Status-Effekte**
- **177 Audio-Dateien** (159 MP3, 18 WAV)
- **562 GDScript-Dateien**, **399 Scenes**, **433 Resources**
- **122 Test-Dateien** in 22+ Verzeichnissen
- **Vollständiger Koop-Multiplayer-Stack** (WebRTC + Signaling)
- **In-Game Bug-Backend** (Supabase-Sync)
- **Telemetry / Profiling / Event Tracing**

**Release-Blocker liegen nicht an der Spielelogik, sondern an:**
- Steam App-ID/Depot-IDs noch Platzhalter (`XXXXXXX`)
- Codesigning/Notarization deaktiviert
- Master_Compendium seit April eingefroren
- Doku hinkt hinter Code hinterher (keine Koop-Architektur dokumentiert)

---

## 2) Codebase-Struktur

### Verzeichnis-Layout
```
MMC/
├── meat-machine-cycle/    # Godot-Projekt
│   ├── scripts/            # 562 .gd-Dateien
│   ├── scenes/             # 399 .tscn-Dateien
│   ├── resources/          # 433 .tres-Dateien
│   ├── assets/             # 860 PNGs, 177 Audio
│   ├── steam/              # SteamPipe-Templates
│   ├── tests/              # 122 Testdateien
│   ├── addons/             # GodotSteam, WebRTC, gdUnit
│   └── export_presets.cfg  # 6 Presets (Win/Linux/macOS)
├── docs/                   # 48 Dokumentationsdateien
├── tools/                  # Python-Tools
├── Master_Compendium.md    # 1.5MB, 32k Zeilen (Stand April)
└── README.md               # 5 Zeilen (→ Compendium)
```

### Script-Bereiche (Zeilen)
| Bereich | Dateien | Zeilen | Funktion |
|---------|---------|--------|----------|
| `scripts/core/` | 36 | 9.193 | Autoload-Singletons |
| `scripts/enemies/` | 114 | 12.855 | Gegner-KI / Verhalten |
| `scripts/rooms/` | 31 | 9.147 | Raum-Logik, Biome-Spezifika |
| `scripts/ui/` | 27 | 7.743 | HUD, Menüs, UI |
| `scripts/weapons/` | 63 | 6.572 | Waffen, Projektile, Zonen |
| `scripts/characters/` | 3 | 1.059 | Charakter-Logik |
| `scripts/upgrades/` | 3 | 1.045 | Upgrade-System |
| `scripts/coop/` | 3 | 824 | Koop-Multiplayer |
| `scripts/components/` | 7 | 726 | ECS-Komponenten |
| `scripts/passives/` | 16 | 895 | Passive Fähigkeiten |
| `scripts/vfx/` | 12 | 742 | VFX-Systeme |
| `scripts/npcs/` | 4 | 635 | NPC-Interaktion |
| `scripts/systems/` | 5 | 561 | Damage, ScreenFX, Shake |
| `scripts/main.gd` | 1 | 872 | Hauptszenen-Controller |
| `scripts/arena_main.gd` | 1 | 897 | Arena-Controller |

### Autoloads (29 Singletons)
DebugLogger, EventBus, SettingsManager, Loc, GameManager, RunManager, MetaProgression, SFX, SfxConnector, MusicManager, OptionsMenu, UITheme, ScreenShakeSystem, ScreenFX, GamepadManager, Achievements, SteamManager, Telemetry, EventTracer, ProfilingProbe, EnemyQueryCache, DecorationQueryCache, PlayerQueryCache, MMCFxOverlay, BlackscreenWatcher, BugReporter, BugUploader, BugFetcher, **CoopManager**

---

## 3) Content-Roster

### Spielbare Charaktere (13)
`albune` · `carmen` · `dr_fleisch` · `ingrid` · `jurgen` · `klaus` · `kosta` · `maxim` · `null` · `robert` · `roxy` · `sabine` · `unit_404`

### Waffen (32 Data / 130 Scenes)
32 `*_data.tres` Einträge. 130 Scenes inkl. Projektile, Zonen, Ground-FX.

### Gegner (137 Scenes / 113 Data)
| Biome | Scenes |
|-------|-------|
| 01_office | 16 |
| 02_server_room | 12 |
| 03_ceo | 17 |
| 04_cafeteria | 15 |
| 05_fleshtek_lab | 12 |
| 06_recycling | 16 |
| 07_fleshtek_outpost | 12 |
| 08_gym | 21 (größtes) |
| 09_cloud | 13 |
| shared | 3 |

### Bosse (25 Data-Einträge)
| Biome | Bosse |
|-------|-------|
| 01_office | printer_jam, abteilungsleiter, ceo_mech |
| 02_server_room | sr_rack_speicher, sr_rack_prozessor, sr_rack_kuehlsystem |
| 03_ceo | board_member_construct, merger_megalith, reorg_committee |
| 04_cafeteria | kantine_suppentopf, der_chefkoch |
| 05_fleshtek_lab | chief_wellbeing_officer, der_betriebsrat, agile_transformation |
| 06_recycling | fleischwolf_ki, pl_aktenvernichter, pl_schrottgolem |
| 07_fleshtek_outpost | inkubator, chef_biologin, rnd_prototyp |
| 08_gym | die_ago, gewichtheber, der_fitnessinstruktor |
| 09_cloud | server_cloud_boss_p1, server_cloud_boss_p3 (2 Phasen) |

### Status-Effekte (15)
bleed, burning, co2_deep_slowed, confused, corrupted, frozen, marked, overclocked, shock, silenced, slowed, toaster_burn, toxic_biohazard, toxic, weakened

### VFX (12 Scenes)
chain_lightning_runner, chain_lightning_segment, death_explosion, death_splatter_machine, death_splatter_meat, death_splatter_mix, ground_smoke, hit_overlay_vfx, impact_vfx, patch_tuesday_explosion, stack_overflow_cube_vfx, wischmopp_sweep

### Audio (177 Dateien)
- 159 MP3 (hauptsächlich `assets/music/biomes/<biome>/`)
- 18 WAV
- Pro Biome mehrere Tracks + Menu/Boss-Musik

---

## 4) Systeme — Implementierungsstatus

### Vollständig implementiert ✅
- **EventBus** — Signal-Hub, lose Kopplung
- **GameManager** — Zustands-Maschine (MAIN_MENU/RUN_ACTIVE/VICTORY), Pause, threaded Scene-Wechsel
- **RunManager** — Arena-Sequenz aus `campaign_data.json`, FINAL_ARENA_INDEX=7
- **MetaProgression** — MeatCoins™, HP/Reroll/Weapon-Upgrades, Schema v8, Backup, Cloud-Save
- **SteamManager** — Graceful-Degradation-Layer (AppID-Init, Auto-Disable ohne Plugin)
- **Achievements** — an SteamManager gekoppelt
- **Telemetry/EventTracer/ProfilingProbe** — instrumentiert
- **BugReporter/Uploader/Fetcher** — In-Game Bug-Backend mit Online-Sync (Supabase)
- **CoopManager + WebRTC** — Signaling-Client + WebRTC-Transport
- **Query-Caches** (Enemy/Player/Decoration) — Performance-Optimierung
- **SettingsManager** — umfangreich (777 Zeilen)
- **Loc / CardLocalization** — Lokalisierung (609 + 1.482 Zeilen)
- **MusicManager** — 336 Zeilen
- **SaveTransfer** — Integritäts-/Migrations-Logik
- **Endless Mode** — +25% HP/Welle, -7% Spawn-Intervall, max 90 Gegner
- **Branching Run-Map** — `run_map_data.gd`, `run_map_controller.gd`
- **Event-Raum-System** — `event_room.tscn`
- **Status-Effekt-System** — 15 Effekte
- **NPC Safe Zones** — `hanna_npc.gd`, `papierlose_npc.gd`, `kiosk_npc.gd`
- **Unique/Cursed Upgrades**
- **Steam Leaderboards / Rich Presence / Overlay**

### In Arbeit / Teilweise ⚠️
- **Performance & Stability** — 3 laufende EPIC-Audits (Runde 2+3), ~20 In-Progress-Tasks
- **Code-Audit** — Swarm Reviews vom 2026-05-06 und 2026-05-13 noch In Progress
- **Koop M1 Review-Fixes** — Smoke-Port, bidirektionaler Sync, Spawn-Flags
- **Koop M4-D.5** — Host-gegate Szenen-Transitions
- **Asset-Restructure** — 18 detaillierte Tasks im Repo-Doc, alle unchecked, **nicht im PM Tool getrackt**

### Offen / Blockiert ❌
- **Steam App-ID** — noch Platzhalter `XXXXXXX`
- **Steam Depot-IDs** — `YYYYYYY`, `ZZZZZZZ`
- **Codesigning** — in allen Export-Presets deaktiviert
- **Notarization** — deaktiviert (macOS)
- **Keine mobilen/Web-Presets**
- **Master_Compendium** — eingefroren seit 2026-04-22
- **Changelog** — fast leer (5 Zeilen)
- **Architektur-Doku** — kennt kein Koop-System
- **README** — nur 5 Zeilen, kein Setup-Runbook

---

## 5) Tests

- **122 `.gd`-Testdateien** in 22+ Verzeichnissen
- Headless-Runner: `tests/run_all.sh` mit Godot-Import-Cache-Warmup
- `addons/gdscript_test_agent`
- Externe Python-Tests in `tools/tests/`
- Test-Bereiche: run_manager, meta_unlocks, save_management, coop, ceo_boss, cloud_bosses, server_boss, weapon_data, weapons_softcap, passives, upgrades, hud, features, perf_stability_r3, biome_dashboard, design_review, boss_spec_fixes, projectile_vfx, time_scaling

---

## 6) Release-Readiness

### Export-Presets ✅
- 6 Presets: Windows x86_64, Linux/X11 x86_64, macOS universal
- Jeweils Debug + Release
- `embed_pck=true`, saubere `exclude_filter`

### SteamPipe ⚠️
- `steam/app_build.vdf` — Platzhalter-IDs
- `steam/build_local.sh` — automatisiert Export + optionalen Upload
- `SetLive="staging"` — nicht production-ready

### Codesigning ❌
- `codesign/enable=false` in allen Presets
- `notarization/enable=false`
- Muss für macOS/Windows-Release konfiguriert werden

### Steam Store Page ⚠️
- Repo-Doc sagt: "Draft — needs user review" (Stand 2026-03-20)
- PM Tool sagt: Task "[Steam] Steam Store Page Done" — **Done** (2026-03-18)
- **Direkter Widerspruch** — vermutlich war "Done" im PM Tool verfrüht

---

## 7) PM Tool Abgleich

### Projekt
- **Name:** MMC - Meat Machine Cycle
- **Beschreibung:** "Sprint 4 läuft — Steam Launch Ziel: Juni 2026"
- **Letzte Aktualisierung:** 2026-06-25

### Task-Verteilung
| Spalte | Anzahl |
|--------|--------|
| Backlog | 257 |
| In Progress | 20 |
| Review | 36 |
| Done | 612 |
| Declined | 50 |
| **Gesamt** | **975** |

### Offene Hauptthemen (In Progress + Review)
1. **Performance & Stability** — 3 EPIC-Audits, per-Frame-Optimierungen, VRAM-Audits
2. **Koop M1/M4** — Review-Fixes, Szenen-Transitions, Smoke-Port
3. **Code-Swarm-Reviews** — zwei Audits noch offen
4. **Bugfixes** — SFX-Pfade, current_scene-Guards, Offscreen-Indikator
5. **Refactor** — Upgrade-Registry, HUD, Run-State-Authority
6. **Rendering** — Glow-Mip-Stufen, Contrast-Overlay, Render-Scale
7. **Content** — neue Server-Room-Sheets, Bus-Pirate/Packet-Sniffer Animationen

### Diskrepanzen Repo vs. PM Tool
- **Master_Compendium eingefroren seit April** — Koop, Performance-Audits, Balance-Reviews nicht dokumentiert
- **Steam Store Page Status** — Repo: "Draft", PM Tool: "Done"
- **Asset-Restructure** — 18 Tasks im Repo-Doc, 0 im PM Tool
- **Architektur-Doku** — kennt kein Koop-System
- **Changelog** — fast leer, PM Tool ist einzige Change-Historie
- **Sprint-Label** — "Sprint 4" veraltet, Scope längst darüber hinaus
- **Launch-Datum Juni 2026** — verpasst, Launch nicht erfolgt

---

## 8) Dokumentenübersicht

### Im Repo (`docs/`)
- **`docs/compendium/`** (14 Dateien): Thematisch gegliedertes Compendium
- **`docs/world/`** (6 Dateien): Weapons, Enemies, Bosses, Biomes, Entity Bible
- **`docs/superpowers/specs/`** (5 Dateien): Design-Specs (Mai 2026)
- **`docs/superpowers/plans/`** (6 Dateien): Implementierungs-Pläne (Mai–Juni 2026)
- **`docs/01-09_*_entities_overhaul.md`** (9 Dateien): Pro-Biom-Entity-Overhaul
- **`Master_Compendium.md`** (1.5MB): Generiert am 2026-04-22 aus 151 Quellen — **veraltet**

### Im Obsidian Vault (`~/Documents/Prisms_Brain/Research/`)
- `MMC Codebase Analysis.md` — Repo-Stand April (veraltet)
- `MMC_Asset_Summary.md` — Asset-Backlog März (veraltet)
- `MMC_Entity_Bible.md` / `MMC_Entity_Bible_V2.md` — Design/Lore
- `MMC_Immovable_Objects.md` — Design für statische Objekte
- `MMC_Repository_Analysis_2026-03-07.md` — Historische Analyse (veraltet)

---

## 9) Feature-Übersicht: Implementiert vs. Offen

### ✅ Implementiert
- Core-Loop: Run → Biome → Waves → Boss → Reward → Meta → Next Run
- 13 spielbare Charaktere mit Passives
- 32 Waffen mit Projektilen/Zonen/VFX
- 137 Gegner über 9 Biome
- 25 Boss-Kämpfe über 9 Biome
- Endless Mode mit Skalierung
- Branching Run-Map
- Event-Räume
- Meta-Progression (MeatCoins™, Unlocks, Artefakte)
- Status-Effekt-System (15 Effekte)
- NPC Safe Zones
- Unique/Cursed Upgrades
- Koop-Multiplayer (WebRTC + Signaling)
- Steam-Integration (Leaderboards, Rich Presence, Overlay)
- Cloud Save
- In-Game Bug-Backend (Supabase)
- Telemetry / Profiling / Event Tracing
- Achievements
- Music Manager mit pro-Biom-Tracks
- Settings / Options / Accessibility
- 122 Test-Dateien
- 6 Export-Presets (Win/Linux/macOS)

### ⚠️ In Arbeit
- Performance-Optimierung (3 Audit-Runden offen)
- Stabilitäts-Fixes (current_scene-Guards, Crash-Pfade)
- Koop Review-Fixes (M1, M4-D.5)
- Asset-Folder-Restructure (18 Tasks, ungetrackt im PM Tool)
- Content für spätere Biome (Sprites, VFX, Audio)
- README / Setup-Runbook

### ❌ Offen / Blockiert
- Steam App-ID / Depot-IDs (Platzhalter)
- Codesigning / Notarization
- Steam Store Page (widersprüchlicher Status)
- Master_Compendium Update (eingefroren seit April)
- Architektur-Doku für Koop-System
- Changelog / Versionshistorie
- Marketing-Assets (Screenshots, GIF, Trailer, Press Kit)
- USK-Altersfreigabe
- Firmengründung Clay Machine Games (UG)
- Echter Release-Termin

---

## 10) Empfehlung

1. **Repo ist die Autorität für Code/Content** — PM Tool für Task-Tracking
2. **Master_Compendium neu generieren** — seit 2 Monaten eingefroren
3. **Koop-Architektur dokumentieren** — existiert im Code, nicht in der Doku
4. **Steam-Status klären** — App-ID, Codesigning, Store Page
5. **Asset-Restructure in PM Tool aufnehmen** — 18 ungetrackte Tasks
6. **Sprint-Label aktualisieren** — "Sprint 4" ist irreführend
7. **Launch-Ziel realistisch neu setzen** — Juni 2026 ist vorbei

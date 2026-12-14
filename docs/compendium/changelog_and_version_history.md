# MMC — Changelog & Version History

> Zeitraum: 2026-04-22 bis 2026-06-28
> Quellen: Git-Log (236 Commits ab 2026-06-09), PM-Tool Done-Tasks (Projekt-ID 819da552), Versions-Commits
> Letzte Version: **0.29** (2026-06-26)

---

## Versionssprünge seit April 2026

| Version | Datum | Codename | Anlass |
|---------|-------|----------|--------|
| 0.22 → 0.23 | 2026-06-10 | `meatcoin_scrapshop` | MeatCoin-Währung + Scrap-Shop-Integration |
| 0.23 → 0.24 | 2026-06-10 | `puss_economyfix` | PUSS Scrap-Shop-Redesign + Economy-Fix |
| 0.24 → 0.25 | 2026-06-16 | `vfx_destructibles` | Waffen-VFX + Destructibles |
| 0.25 → 0.26 | 2026-06-17 | `weapons_vfx_destructibles` | Koop M4 + Waffen-VFX-Politur |
| 0.26 → 0.27 | 2026-06-21 | `coop_multiplayer` | Vollständiger Koop-Multiplayer (LAN, 1–4 Spieler) |
| 0.27 → 0.28 | 2026-06-22 | `internet_coop` | Internet-Koop über WebRTC + Supabase-Signaling |
| 0.28 → 0.29 | 2026-06-26 | `time_pressure` | Zeit-basiertes Gegner-Scaling |

> **Hinweis:** Das Git-Repository beginnt am 2026-06-09 (Initial-Commit bei v0.22). Der Master-Compendium-Stand vom 2026-04-22 wurde als Vorab-State ohne Git-Historie übernommen. Alle Commits im Zeitraum 2026-04-22 bis 2026-06-08 wurden als initialer Repo-Stand am 2026-06-09 importiert.

---

## Features

### Economy & Shop
- **2026-06-09** — `feat(hud)`: Scrap-Anzeige am HUD-Rand
- **2026-06-09** — `feat(pickup)`: Neues globales Heal-Pickup-Sprite
- **2026-06-10** — `feat(shop)`: ScrapShopCardPager — PowerupCards mit Preis-Footer + Pagination
- **2026-06-10** — `feat(shop)`: RunStatsBar — Scrap/Meatcoins/Kills/Zeit-Leiste
- **2026-06-10** — `feat(shop)`: PUSS-Layout — Sidebar, PowerupCard-Pager, Stats-Bar, Quit mit Payout
- **2026-06-10** — `feat(shop)`: PUSS — Power-Up Scrap-Shop Redesign (Merge)

### Waffen & VFX
- **2026-06-14** — `feat(weapons)`: Toaster Arm entzündet Brennen-DoT pro Treffer + Flammen-VFX
- **2026-06-14** — `feat(weapons)`: Redacted File als sichtbares Projektil + Glitch-Schatten-Trail
- **2026-06-15** — `feat(weapons)`: Mikrowellen-Waffe auf v2-Assets (Gerät + Radioaktiv-Burst)
- **2026-06-15** — `feat(weapons)`: Mikrowellen-Zone — +25% Transparenz, langsameres Pulsieren, radialer Verlauf
- **2026-06-15** — `feat(weapons)`: 16 Gegner-Projektile aus 4x4-Sheet (en1)
- **2026-06-16** — `feat(weapons)`: Kältekegel/Flammenstrahl/Soundwave — 3x3 VFX-Sheets implementiert
- **2026-06-16** — `feat(weapons)`: CO2 deep-slow (2-Stack −50% Speed) + Megaphon-Knockback
- **2026-06-16** — `feat(weapons)`: Neue VFX-Sheets für CO2 + Flammenwerfer (768×432, gekeyt)
- **2026-06-16** — `feat(weapons)`: wpn_projectile_en3 — Sheet 3, Projektil-Trinität komplett
- **2026-06-16** — `feat(weapons)`: wpn_projectile_en2b — Sheet 2, 16 erweiterte Gegner-Projektile
- **2026-06-16** — `feat(weapons)`: en1-Projektile auf wpn_projectile_en1b.png (768px 4x4) switchen
- **2026-06-17** — `feat(weapons)`: Destructibles-Schaden + Megaphon-Cone-Größe (Fix)

### Biome & Content
- **2026-06-09** — `feat(05_fleshtek_lab)`: Animierte 3x3-Loop-Sheets für alle Lab-Gegner + Bosse
- **2026-06-12** — `feat(biome06)`: Animierte 3x3-Sheets eingebaut + Elites spawnen + Boss-Fixes
- **2026-06-12** — `feat(biome06)`: Elite-Roster 'Die Elite der Papierlosen' + is_elite-Schema + Doku
- **2026-06-12** — `feat(gym)`: 12 animierte Spritesheets eingebaut (Biom 08)
- **2026-06-14** — `feat(gym)`: Dumbbell-Werfer wirft jetzt echtes Projektil
- **2026-06-14** — `feat(cloud)`: Biom 09 auf animierte 3x3-Sheets umgestellt + alte Sprites entfernt
- **2026-06-14** — `feat(cloud)`: Korruption P1 — Schadenspfütze + Schutz-Sphären + I-Frame-Dither-Shader
- **2026-06-14** — `feat(cloud)`: Void P3 — Schwarzes Loch (Sog+Squash&Stretch) + Reality-Collapse-Nebel/Weiß-Kern
- **2026-06-14** — `feat(cloud)`: Der-Server Glitch-Teleport — Fade-out/in (0.1s) + radialer Daten-Flash
- **2026-06-14** — `feat(cloud)`: 9 Deko-Objekte aus cloud_decorations-Atlas ins Cloud-Biom
- **2026-06-14** — `feat(cloud)`: Neues Tile-Set + Blob-Cluster-Boden + plastische FX-Shader
- **2026-06-14** — `feat(cloud)`: Cloud-Boden-Tiles auf 138px (3x) vergrößert
- **2026-06-14** — `feat(cloud)`: Tile-Sheet auf überarbeitete 768er-Version aktualisiert
- **2026-06-15** — `feat(cloud)`: Biom-9 Boss-Sequenz (2-min-Pausen) + Victory→Credits + Turret-Projektil
- **2026-06-15** — `feat(cloud)`: Ruhigeres Tile-Set v2 für Biom 09
- **2026-06-15** — `feat(cloud)`: Cloud-Floor-Tiles um 25% verkleinert (138 → 103.5px)
- **2026-06-15** — `feat(server)`: Kühl aggregat (Biom-2 Server-Boss) verschießt CO2-Frost-Projektil
- **2026-06-15** — `feat(biom01)`: Biom-01 Spritesheet-Rollout + AktenDaemon-VFX-Cleanup
- **2026-06-15** — `feat(biom01)`: 7 Trash-Gegner auf neue 3x3-256px-Sheets umgestellt
- **2026-06-15** — `feat(biom01)`: 3 Boss-Szenen auf neue 3x3-Sheets + CEO-Mech Frame-Konstanten
- **2026-06-15** — `feat(biom01)`: Performance-Reviewer auf neues Elite-Sheet migriert
- **2026-06-15** — `feat(biom01)`: CEO-Mech + HR-Manager auf neue 3x3-256px-Sheets
- **2026-06-15** — `feat(biom01)`: Compliance-Officer auf neues Elite-Sheet migriert
- **2026-06-15** — `feat(biom01)`: HR-Tribunal in arena_main Spawn-Tabellen
- **2026-06-15** — `feat(biom01)`: VFX — CubicleDrone Y-Bobble + CorpoDrone Bewegungsschweif
- **2026-06-15** — `feat(biom01)`: VFX — SpamBot Paper-Shower + CorpoAgent Afterimages + Firewall Cyan-Flash
- **2026-06-16** — `feat(biom09+lab)`: cl_*-Eskalation, 3. Cloud-Boss, ft_debugger-Projektil
- **2026-06-11** — `feat(biomes)`: Outpost-Elites, Gym-Roster-Restrukturierung und Boden-VFX-Fixes
- **2026-06-11** — `feat(weapons)`: Schwebende Tabellenkalkulation als animiertes Hologramm

### UI & Menü
- **2026-06-14** — `feat(menu)`: Animierter Regen-Loop als Hauptmenü-Hintergrund
- **2026-06-14** — `feat(menu)`: Animierte Loop-Hintergründe für Biom- & Character-Select
- **2026-06-15** — `feat(ui)`: Hover-Namen + P-Inspect für alle Biome (2-9)
- **2026-06-14** — `feat(bosses)`: Office-Boss-Spec-Fixes + Decoration-Pass-through/50%-Slow

### Scaling (Time Pressure)
- **2026-06-24** — `feat(scaling)`: EnemyTimeScaler pure formula + unit tests
- **2026-06-24** — `feat(scaling)`: BalanceConfig time-scale tuning params
- **2026-06-24** — `feat(scaling)`: RunManager.enemy_time_scale_mult run-state field
- **2026-06-24** — `feat(scaling)`: EnemyBase idempotent apply_time_scale + deferred spawn stamp
- **2026-06-24** — `feat(scaling)`: WaveArenaMain drives per-minute time-scaling + per-biome reset
- **2026-06-24** — `feat(scaling)`: Wire time-scaling into Office arena (_ready reset + _process advance)
- **2026-06-24** — `feat(scaling)`: Replicate time-scale via run_state, clients apply idempotently

---

## Bugfixes

### Waffen & Combat
- **2026-06-09** — `fix(shop)`: Gültiger Reject-SFX im Scrap-Kauf
- **2026-06-09** — `fix(06_recycling)`: Toner-AOE-Zone — Feuer-Flackern entfernt
- **2026-06-10** — `fix(shop)`: Pager-Review-Findings — bought-Reset, deferred fit, Tween-Kill
- **2026-06-10** — `fix(shop)`: Quit-Payout-No-op entfernt (Victory bucht bereits), Dialog-Leak gefixt
- **2026-06-10** — `fix(economy)`: Run-Reward auf Delta-Booking — Biom 2+ zahlt wieder aus
- **2026-06-12** — `fix(lab)`: Betriebsrat-Sheet neu — Kabel oben komplett
- **2026-06-12** — `fix(lab)`: Biomasse-Blob lief rückwärts — Sheet blickt nativ nach links, default_flip_h=true
- **2026-06-12** — `fix(enemies)`: Bug-#42-Regression — NaN-Guard zentral in EnemyBase statt Megalith
- **2026-06-12** — `fix(gym)`: Doppelte _move_speed-Deklaration im KPI-Monster entfernt
- **2026-06-12** — `fix(ceo-mech)`: Aerial-Wave-Exits stellen Hurtbox/Visual/Speed immer wieder her
- **2026-06-12** — `fix(hud)`: Stats-Chips wachsen nach links statt über den rechten Rand
- **2026-06-12** — `fix(playtest)`: Zonen-Transparenz -30% + Boss-Despawn-Watchdog Biom 1
- **2026-06-14** — `fix(gym)`: Fitnessinstruktor-Boss Crash bei MORPH-Phase (_morph_target null)
- **2026-06-14** — `fix(cloud)`: Korruption P1 — .filter()-Laufzeitfehler beim Pfützen/Schild-Prune
- **2026-06-14** — `fix(cloud)`: Korruptions-Pfütze erkennt den Spieler nicht (collision_mask)
- **2026-06-14** — `fix(cafeteria)`: kantine_pfuetze erkennt den Spieler nicht (collision_mask)
- **2026-06-14** — `fix(cloud)`: cloud_floor compile error — PackedInt32Array-Const ist kein Const-Expr
- **2026-06-14** — `fix(cloud)`: Tiles dicht aneinander — Slices auf Panel-Bbox zugeschnitten
- **2026-06-15** — `fix(gym)`: KPI-Monster auf Klaus x1.5 Basisgröße skalieren
- **2026-06-15** — `fix(cloud)`: bevel-specular Shader — TEXTURE in Helper-Funktion unzulässig
- **2026-06-15** — `fix(weapons)`: MAX_WEAPONS 3→2, Waffen-Angebot alle 5 Level für alle Biome
- **2026-06-16** — `fix(weapons)`: Kegel-VFX Sprite→Polygon2D (CO2/Kanne/Megaphon) + CubicleDrone flip
- **2026-06-16** — `fix(weapons)`: Data-Wraith + Synapse-Spinne projectile_scene verdrahten
- **2026-06-16** — `fix(weapons)`: Kegel- und Orbiter-Waffen greifen Destructibles an
- **2026-06-16** — `feat/fix(weapons)`: Kegel-VFX als Sprites (90%) + Destructibles-Auto-Aim-Fix
- **2026-06-17** — `fix(weapons)`: Destructibles-Schaden + Megaphon-Cone-Größe
- **2026-06-26** — `fix(passives)`: Jürgens Falle zündet wieder wiederholt (typed-array filter crash)
- **2026-06-28** — `fix(bug41)`: DauerPräsentation-Bodenring statt Tornado-Look
- **2026-06-28** — `fix(bug41)`: v3-Textur behalten, nur Tornado-Rotation drosseln
- **2026-06-28** — `fix(boss)`: Decoration-Pass-through + 50%-Slow auf ALLE Bosse ziehen
- **2026-06-28** — `fix(levelup)`: Angebots-Warteschlange — Waffen-Angebot wird nicht mehr überschrieben
- **2026-06-28** — `fix(enemy)`: Stationärer Attack-State bewegt sich nur bei aktivem Knockback
- **2026-06-28** — `fix(printer-jam-boss)`: Decorations am Spawn entfernen (Boss nicht mehr dahinter)

### Swarm-Audit-Fixes (92 verifizierte Fixes am 2026-06-11)
- `SWARM-BUG-01` bis `SWARM-BUG-71` — 71 dokumentierte Bugs aus der Swarm-Codebase-Audit 2026-06-10
- `SWARM-UX-01` bis `SWARM-UX-15` — 15 UX/Usability-Fixes (Crit-Feedback, Onboarding, Font-Wildwuchs, Gamepad-Spezialfähigkeiten, etc.)
- `SWARM-PERF-02` bis `SWARM-PERF-04` — Performance-Fixes (Density-Scale, queue_redraw, PackedVector2Array-Allokation)
- `SWARM-ARCH-01` bis `SWARM-ARCH-05` — Architektur-Fixes (Autoload-Zyklus, Pool-Pattern, Dev-Script-Cleanup)

### Scaling-Fixes
- **2026-06-24** — `fix(scaling)`: Split/clone bosses inherit time-scale correctly (no double/under-scale)
- **2026-06-24** — `fix(scaling)`: Keep surviving board-member half in scaled HP frame

---

## Balance

- **2026-06-10** — `tweak(shop)`: Scrap-Preise x5 (25/50/75/150/250/165/250)
- **2026-06-11** — `feat(balance)`: ScrapShop-Preise verdoppelt + Biom-5-Sprites aktualisiert
- **2026-06-14** — `balance`: Schwierigkeitskurve geglättet (Median-Gegner, Treffer→Tod linear 7→30)
- **2026-06-14** — `balance`: Schwierigkeitskurve auf Biom 9 = 20 Treffer nachjustiert
- **2026-06-14** — `balance(gym)`: Biom 08 entschärft + 2 Crash-Fixes + Größen + Doku-Sync
- **2026-06-14** — `feat(cloud)`: -30% Decorations + combat-neutraler Per-Biom-XP-Faktor
- **2026-06-12** — `feat(lab)`: Agile-Transformation-Boss x2 (Root-Scale 0.65→1.3)
- **2026-06-12** — `feat(lab)`: Chief-Wellbeing-Officer-Boss x2 (Root-Scale 0.65→1.3)
- **2026-06-12** — `feat(lab)`: Betriebsrat-Boss x2 (Root-Scale 0.65→1.3, Collision skaliert mit)
- **2026-06-12** — `feat(outpost)`: Chef-Biologin-Boss x1.5 (Sprite 1.7594→2.6391, Collision 30/36→45/54)
- **2026-06-28** — `balance(printer-jam-boss)`: Boss 3x größer
- **2026-06-28** — `balance(abteilungsleiter-boss)`: Boss 2x größer
- **2026-06-28** — `balance(abteilungsleiter-boss)`: Auf eigenes Boss-Data (3000 HP) verdrahtet

---

## Content

### Spritesheets & Animationen
- **2026-06-09** — Lab: Animierte 3x3-Loop-Sheets für alle Lab-Gegner + Bosse
- **2026-06-12** — Biom 06: Animierte 3x3-Sheets eingebaut + Elites spawnen
- **2026-06-12** — Biom 06: Elite-Roster 'Die Elite der Papierlosen' + is_elite-Schema
- **2026-06-12** — Gym (Biom 08): 12 animierte Spritesheets eingebaut
- **2026-06-14** — Cloud (Biom 09): Auf animierte 3x3-Sheets umgestellt + alte Sprites entfernt
- **2026-06-14** — Cloud: 9 Deko-Objekte aus cloud_decorations-Atlas
- **2026-06-15** — Biom 01: 7 Trash-Gegner auf neue 3x3-256px-Sheets
- **2026-06-15** — Biom 01: 3 Boss-Szenen auf neue 3x3-Sheets + CEO-Mech Frame-Konstanten
- **2026-06-15** — Biom 01: CEO-Mech + HR-Manager auf neue 3x3-256px-Sheets

### Boss-Mechaniken (aus PM-Tool Done-Tasks)
- Printer Jam Boss — Implement Full Spec Mechanics
- Schrottgolem Boss — Scrap-Magnet P2 + Collapse P3
- Aktenvernichter Boss — Pull, Confetti, Overheating P3
- Board-Member Construct Boss — Divide Clone HP Fix
- Die AGO Boss — Resource File + SUBBOSS_POOL
- Inkubator Boss — Design Decision: Single Entity vs 3 Static Instances
- CEO-Mech: Lasercutter-Asset in Phase-1-Laser-Sweep
- CEO-Mech: Neue Bombe + Goldbarren-Projektil
- CEO-Mech: Paperstorm-Sprite ersetzt Laser-Beams

### Bestiarium & Doku
- Bestiarium: Alle 9 Biome + Deckblatt
- Server-Catacombs Gegner-Übersicht (HTML)
- Design-Docs Trash/Elite-Stats auf CSV-Ist-Stand synchronisiert

### Weitere Content-Tasks (PM-Tool)
- Biom 07: 3 Elite-Gegner (Quarantäne-Beauftragter, HR-Symbiont, Server-Parasit)
- Kosta-Waffe: Schwebende Tabellenkalkulation — 4x4-Loop-Spritesheet + Orbital
- Server-Boss-Features: Animierte Sprites + Verbund-Aura + Revive-Schild + Kühlfluid-Zonen
- 5 Server-Room-Gegner auf animierte Sheets umstellen
- Walk-Sheets: Bus-Pirate + Packet-Sniffer (Biom 02)
- Bit-Siphon (Biom 02): Animierte 3x3-Spritesheet
- Kantine: 12 animierte 3x3-Sheets in main-Repo
- Kantine-Boss Suppentopf: Animierte 5x5-Sheets + Loop-Animation
- AOE-Bodenzonen: Neue tkff-Texturen
- Projektil-Spreadsheets p1/p2/p3 slicen + benennen + ablegen
- Neue Projektil-Slices in Waffen verdrahten
- Cloud-Level (Datenstrom): Asset-Prompts + Batch-Generierung

---

## Refactor

- **2026-06-14** — `refactor(enemies)`: CSV als Single-Source-of-Truth für Balancing
- **2026-06-14** — `cleanup(arenas)`: Toten zweiten enemy_hp_multiplier-Block entfernt (Footgun)
- **2026-06-14** — `chore`: GDScript-Reload-Warnungen bereinigt
- **2026-06-14** — `chore`: Getrackte __pycache__/*.pyc aus Versionierung entfernen
- **2026-06-16** — `refactor(coop)`: M2-Gegner-Sync entkoppelt — Synchronizer programmatisch statt in Szene
- **2026-06-19** — `refactor(coop)`: Biom 01 (Office) als WaveArenaMain-Subklasse — SP bit-identisch (Phase 1)
- **2026-06-21** — `refactor(coop)`: M5 Projektil-Sichtbarkeit zentral in Projectile.launch (Spieler + Gegner)
- **2026-06-14** — `chore(tests)`: Verwaiste parse_check.gd.uid entfernen (Debug-Helfer gelöscht)
- **2026-06-16** — `chore(biom01)`: Godot-generierte UIDs + Dashboard-TRes für neue Biom01-Scripts

### Architektur (aus PM-Tool)
- CEO-Floor: 7 gecuttete Enemy-Defs archiviert + aus Code entfernen
- CEO-Floor Roster-Rebalance: 18→9 Trash, 1→3 Elite
- Server-Room Fixes: data_wraith/io_warden Flip, io_warden+kernel Größe, stack_overflow Sheet
- Doku-Cleanup: Healbot entfernen, Zecke→fleshtek_lab, Boss-Drifts umdokumentieren

---

## Performance

### Rendering & VRAM
- **2026-06-14** — `feat(cloud)`: Plastische FX-Shader
- **2026-06-15** — `feat(cloud)`: Cloud-Floor-Tiles um 25% verkleinert
- **2026-06-14** — `feat(cloud)`: Tile-Sheet auf überarbeitete 768er-Version aktualisiert

### PM-Tool Performance-Tasks (erledigt)
- `[PERF-201]` Per-Frame-Player-Lookup → gecachtes Target
- `[PERF-202]` Engine-Caps + low_processor_mode + max_fps-Option
- `[PERF-203]` PlayerQueryCache für Nicht-EnemyBase-Caller
- `[PERF-204]` Projektil-Pooling
- `[PERF-205]` Impact-VFX-Pooling
- `[PERF-206]` Projektil-Sprite-Node cachen + Split-Spawn-Alloc
- `[PERF-207]` Per-Enemy-Spawn-Allokationen reduzieren
- `[RENDER-301]` Renderer-Konfig bereinigen (hdr_2d/forward_plus)
- `[RENDER-302]` Postprocess-Stack (CRT+Glow) in Menüs abschaltbar
- `[RENDER-303]` Geteiltes Schatten-ShaderMaterial + Blur-Taps reduzieren
- `[RENDER-304]` Textur-VRAM-Kompression + Mipmaps für große BGs
- `[RENDER-305]` frosted_glass-Blur reduzieren
- `[RENDER-306]` Quality-Presets / abschaltbare Effekte im Optionsmenü
- `[LOAD-401]` Threaded Szenenwechsel + Loading-Screen
- `[LOAD-402]` SFX lazy/threaded statt 105 sync load()
- `[LOAD-403]` Gameplay-load() → Preload/threaded
- `[LOAD-404]` Idle-Last-Politur
- `[R2-REN-05]` Weiche VFX-Texturen VRAM-komprimieren + Mipmaps (konservativ)
- `[PERF-1]` Preload enemy scenes at _ready() statt on-demand instantiation
- `[STAB-103]` XPGem-Pool Quit/Reset-Sicherheit

### Swarm-Performance-Fixes
- `SWARM-PERF-02` — R3-LOW-01 Density-Scale No-Op fixen (alle 8 Biom-Arenen)
- `SWARM-PERF-03` — Boden-Zonen: unkonditionelles queue_redraw() pro Frame (6+ Skripte)
- `SWARM-PERF-04` — BossLinkAura: Per-Frame PackedVector2Array-Allokation + get_meta-Lookups

---

## Koop (Multiplayer)

### M0 — Transport + Lobby (2026-06-15)
- `feat(coop)`: CoopManager-Autoload-Skelett + SP-Schutz-Invariante + Tests
- `feat(coop)`: ENet host/join + Peer-Tracking über multiplayer-Signale
- `feat(coop)`: Koop-Menüpunkt im Hauptmenü
- `feat(coop)`: Lobby-Szene + Controller (Host/Join/Liste/Back)
- `feat(coop)`: Host-getriggerter synchroner Szenen-Load via authority-RPC

### M1 — Player-Sync (2026-06-16)
- `feat(coop)`: Roster-Broadcast + clientseitige Peer-Liste
- `feat(coop)`: MultiplayerSynchronizer in player.tscn (position/velocity/aim)
- `feat(coop)`: Player-Authority aus Name, lokale Kamera, Input-/Physics-Guards
- `feat(coop)`: StateMachine-Authority-Guard (keine Remote-Simulation)
- `feat(coop)`: Koop-Spielwiese + roster-getriebener Player-Spawn
- `feat(coop)`: Lobby-START lädt Koop-Spielwiese
- `fix(coop)`: M1 auf input-basierte Host-Authority — client→server-Sync-Bug umgangen

### M2 — Gegner-Sync (2026-06-16)
- `feat(coop)`: EnemyBase host-Authority + Remote-Guard
- `feat(coop)`: MultiplayerSynchronizer in cubicle_drone (position/velocity)
- `feat(coop)`: Gegner-Spawn in der Spielwiese
- `refactor(coop)`: M2-Gegner-Sync entkoppelt — Synchronizer programmatisch

### M3 — Combat-Replikation + HP-Scaling (2026-06-16)
- `feat(coop)`: Gegner-HP skaliert mit Spielerzahl, roster-konsistent
- `feat(coop)`: Schaden host-autoritativ — take_damage/Waffen/Loot gegated
- `feat(coop)`: HP + Tod host→client repliziert (HP-Bar + Despawn)
- `fix(coop)`: Spieler-Schadens-Intake host-gaten + Roster-Reset + HP-Sync

### M4 — Per-Player-XP + Progression (2026-06-17)
- `feat(coop)`: XPManager attributed-mode + per-Spieler gain_xp
- `feat(coop)`: XP-Gem-Attribution an einsammelnden Spieler im Koop
- `feat(coop)`: Level-Up-Overlay pausiert im Koop nicht global
- `feat(coop)`: Per-Spieler-UpgradeManager (attributed) + apply_chosen
- `feat(coop)`: Host-autoritativer Level-Up→Angebot→Wahl→Anwendung-Flow
- `fix(coop)`: M4-Review-Befunde — Level-Up-Race, XP-Mult, Magnet-Isolation, Offer-Queue

### M4-D — Echte Arena im Koop (2026-06-17)
- `feat(coop)`: RunManager-State host→client Sync (Cache) für echte Arena
- `feat(coop)`: Per-Peer-Player in echter Arena (wave_arena_main koop-aware)
- `feat(coop)`: Gegner-Spawn-Replikation in echter Arena (Spawn-RPC)
- `feat(coop)`: Level-Up-Overlay + HUD an Koop-Progressions-Flow verdrahtet
- `feat(coop)`: Host-gegate Szenen-Transitions (Wave-Complete/Tod/Victory synchron)
- `fix(coop)`: M4-D-Review — Suizid-Despawn, Load-Race-Ready-Gate, Boss-Replikation

### Phase 2 — Biom-Koop-Vollausbau (2026-06-19)
- `feat(coop)`: Boss-Replikations-Basis + CEO koop-vollständig (Muster validiert)
- `feat(coop)`: 6 Biome koop-vollständig — Trash+Boss-Replikation+Victory-Gating
- `feat(coop)`: Biom 01 (Office) koop-verdrahtet — Roster/Player/Spawn/Boss/Transitions

### Phase 3 — Multi-Arena-Run + Lobby (2026-06-19)
- `feat(coop)`: Phase 3.1 — Multi-Arena-Run-Progression (host-getrieben + per-Peer-Carry-Over)
- `feat(coop)`: Phase 3.2 — per-Spieler-Down-State + 'alle tot'→Run-Ende + Spectator
- `feat(coop)`: Phase 3.3 — Lobby-Charakterwahl + Kampagnen-Launch + per-Peer-Charakter
- `feat(coop)`: Phase 3.4 — Mitose-Klon-Replikation Basis + CEO-Reorg
- `feat(coop)`: Phase 3.4 Fan-out — Split-/Death-Spawn-Replikation 4 weitere Gegner + Arena-Gruppe

### M5 — Politur & Robustheit (2026-06-21)
- `feat(coop)`: M5 — Spieler-HP-Replikation host→client + per-Spieler-HUD-Gating
- `feat(coop)`: M5 — Projektil-Sichtbarkeit (Spieler-Schüsse) auf Clients
- `feat(coop)`: M5 #2 — Boss-Hazard-Sichtbarkeit Basis + corruption_puddle
- `feat(coop)`: M5 #2 — kantine_pfuetze-Hazard auf Clients sichtbar
- `feat(coop)`: M5 #3 — per-Client-Meta-Boni (jeder Spieler seine eigenen Meta-Upgrades)
- `feat(coop)`: M5 #4 — Disconnect-Handling (Client-Drop + Host-Drop)
- `feat(coop)`: M5-Politur Infra — Skript-Hazard/Boss-VFX/Scale-Replikations-Helfer
- `feat(coop)`: M5-Politur Ready-Gate-Timeout-Fallback
- `feat(coop)`: M5-Politur .new()-Boss-Hazards repliziert + Client-AI-Guard
- `feat(coop)`: M5-Politur Boss-VFX repliziert (Enrage-Tint, Reboot-Blitz, Verbund-Aura)
- `feat(coop)`: M5-Politur Mitose-Original-Scale-Schrumpf repliziert
- `feat(coop)`: M5-Politur Office-Endless-HP-Mult im Koop angewandt
- `feat(coop)`: M5-Politur Boss-Countdown auf Clients korrekt
- `feat(coop)`: M5-Politur Acquired-Mods-HUD im Koop befüllt
- `feat(coop)`: M5-Politur Aura-Hit-Flash auf Clients repliziert
- `feat(coop)`: M5-Politur Acquired-Mods-HUD Cross-Biom-Carry für Clients

### Internet-Koop (2026-06-22)
- `feat(coop)`: Internet-Koop über WebRTC + Supabase-Signaling (STUN-only, friends)
- `fix(coop)`: Charakter-Passives spawnen jetzt zuverlässig (SP + Koop)

### Koop-Tests
- `test(coop)`: Headless ENet-Integrations-Smoke (M0)
- `test(coop)`: Headless Player-Sync-Smoke (M1)
- `test(coop)`: Headless Enemy-Sync-Smoke (M2)
- `test(coop)`: Headless Enemy-Combat-Smoke — HP-Scale + HP/Tod-Replikation (M3)
- `test(coop)`: Progression-Spielwiese + per-Spieler-XP-Attribution-Test (M4-A.3)
- `test(coop)`: Mitose-Smoke prüft Original-Scale-Replikation
- `test(coop)`: .new()-Hazard-Replikations-Smoke + boss_hazard_visual.uid
- `test(coop)`: arena_load/arena_enemy-Smokes timing-robust
- `test(scaling)`: Coop replication contract test for time-scale factor

---

## Steam / Release

### Version-Releases
- **2026-06-10** — Version-Bump 0.22 → 0.23 (`meatcoin_scrapshop`)
- **2026-06-10** — Version-Bump 0.23 → 0.24 (`puss_economyfix`)
- **2026-06-16** — Version bump 0.24 → 0.25 (`vfx_destructibles`)
- **2026-06-17** — Version 0.25 → 0.26 (`weapons_vfx_destructibles`)
- **2026-06-21** — Version 0.27 (`coop_multiplayer`) — Koop-Multiplayer (LAN, 1–4 Spieler)
- **2026-06-22** — Version 0.28 (`internet_coop`) — Internet-Koop über WebRTC
- **2026-06-26** — Version 0.29 (`time_pressure`) — Zeit-basiertes Gegner-Scaling

### Builds
- Windows-Build v0.15 (`perf_stab_tray`)
- Build v0.17 (`r2_perfstab_charsheets`) — Windows + Linux

### Steam-spezifische Tasks (PM-Tool)
- `[Swarm S-04]` Keine Warnung bei Steam-Cloud-Quota-Überschreitung
- `[Swarm S-03]` SteamManager: kein _steam_ready-Flag nach Init-Failure
- `[Swarm S-10]` Leaderboard-Upload: kein Timeout/Retry
- `[Swarm B-01]` Steam-Leaderboard Lambda-Leak
- `[Swarm S-09]` MMCHud: duplicate Signal-Connections bei Re-Init
- `[Swarm S-11]` RunManager: Arena-Scene-Pfad nicht validiert vor load()
- `[Swarm S-12]` Telemetry-Buffer wächst unbegrenzt bei Upload-Fehler

### Save-Management (PM-Tool EPIC, 2026-06-04)
- `[SAVE-T1]` SaveManager-API: reset/export/import
- `[SAVE-T2]` Datei-Format & Integritäts-Check
- `[SAVE-T3]` UI: Textlink Hauptmenü unten rechts
- `[SAVE-T4]` UI: Save-Panel mit 3 Aktionen
- `[SAVE-T5]` Dialoge: Confirmation + FileDialog + Feedback
- `[SAVE-T6]` Edge-Cases & Härtung
- `[SAVE-T7]` Manuelle Checkliste & Doku

### Asset-Audit & Cleanup (2026-05-08, PM-Tool)
- Phase 1+2 Inventur+Report: 2475 Kandidaten / 895 MiB Einsparung
- Wellen A-1..A-4 + D-1: 2066 Dateien / 830.9 MiB / Commit 17a842aa
- Wellen C/D-2/D-3 + Hotfix-Rollback: 2322 Dateien gesamt verschoben
- Welle A-1 verschieben — assets/old_archived/ (385 + 384 Sidecars)

---

## Stabilität (PM-Tool, ausgewählte Tasks)

- `[STAB-101]` Signal-Leaks schliessen
- `[STAB-102]` Netz-/Cloud-IO der Autoloads absichern
- `[STAB-103]` XPGem-Pool Quit/Reset-Sicherheit
- `[STAB-1]` bis `[STAB-12]` — EventBus-Leaks, Transition-Guards, Timer-Callback-Lebenszeit-Checks
- `[GD-REV-2026-06-01]` Telemetrie- und EventBus-Observability (Phase 3 + 4)
- `[QUAL-001]` Working Directory enthält sechs vollständige Projektkopien
- `[WILD-001]` Keine CI-Workflow-Dateien trotz vorhandener Regressionstests
- `[BUG-001]` ElevenLabs-Schlüssel ist im Script hartcodiert

---

## Statistik

- **Gesamtanzahl Commits** (2026-04-22 bis 2026-06-28): 236
- **Erster Commit**: 2026-06-09 (Repo-Initialisierung bei v0.22)
- **Letzter Commit**: 2026-06-28 (`2860b9c`)
- **Versionssprünge**: 0.22 → 0.29 (7 Releases)
- **PM-Tool Done-Tasks**: ~250+ (inkl. 71 Swarm-BUGs, 15 Swarm-UX, 3 Swarm-PERF, 5 Swarm-ARCH)
- **Hauptthemengebiete**: Koop-Multiplayer (M0–M5 + Internet), Waffen-VFX, Spritesheet-Rollout (alle 9 Biome), Swarm-Codebase-Audit, Time-Pressure-Scaling, Economy/Shop-Redesign

---

*Generiert am 2026-06-28 aus Git-Log und PM-Tool SQLite-Datenbank.*

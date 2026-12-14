# MMC — Performance- & Stabilitäts-Plan — 2026-06-03

> **Methodik**: Statische Recon → 6-Experten-Panel (parallel, je Finding durch gelesene Datei:Zeile belegt) → adversariale Cross-Kritik jedes critical/high-Findings → Konsens → Impact×Aufwand-Ranking.
> **Quelle**: 55 Roh-Findings → 46 dedupliziert. Roh-Daten: `.audit/2026-06-03/panel_findings.json`, Hotspot-Karte: `.audit/2026-06-03/hotspots.md`.
> **Projektpfad (verifiziert)**: `meat-machine-cycle/` unter `/home/itiger013/Dokumente/Github/MMC`. Der im Auftrag genannte `/home/itiger013/Github/MMC` existiert nicht (veralteter Pfad). Alle Datei-Pfade unten sind relativ zu `meat-machine-cycle/`.
> **Status der Quelle**: Engine = Godot 4.6, Renderer-Default = GL Compatibility. Read-only-Audit — dieser Plan ändert keinen Quellcode.

---

## TL;DR

**Vermutete Haupt-Ursachen je Achse:**

- **Speed**: (1) Fast jeder Gegner walkt **pro Physik-Frame** den SceneTree nach dem Spieler (`get_first_node_in_group("player")`) statt den bereits in `EnemyBase.target` gecachten Node zu nutzen — bei `MAX_ENEMIES=86` bis ~5.000 Tree-Walks/s. (2) Kein FPS-Cap / `low_processor_mode` → iGPU rendert Menüs ungebremst, throttelt thermisch und drückt anschließend die Gameplay-FPS. (3) Global immer-aktiver Postprocess-Stack (CRT-Screen-Shader + WorldEnvironment-Glow) auf **jeder** Scene inkl. Menüs.
- **Smoothness**: (1) Kein Projektil-Pooling — `instantiate()`+`queue_free()` pro Schuss (×Multishot) erzeugt Heap-Alloc + deferred Tree-Mutation → Frame-Spikes im Late-Game. (2) Szenenwechsel komplett synchron (`change_scene_to_file`) → Blackscreen/Hitch beim Biome-Eintritt, v.a. HDD. (3) Impact-VFX allokiert `CPUParticles2D`+Tween+Node pro Treffer ohne Pool.
- **Stability**: (1) Signal-Asymmetrie (408 `connect` / 74 `disconnect`) mit mind. einem belegten Leak ohne `_exit_tree`-`disconnect` (`ft_revisions_loop`). (2) Synchroner Cloud-Download in `MetaProgression.load_progression()` — blockiert/risikoreich ohne Netz. (3) Netz-/IO-Autoloads ohne durchgängige Graceful Degradation.

**Größte Quick Wins** (hoher Effekt, S/M):
1. **PERF-202** — Engine-Caps (`max_fps`, `vsync`, `physics_ticks`) + `low_processor_mode` + Menü-FPS-Cap. Aufwand **S**, Low-End **hoch**.
2. **PERF-201** — Per-Frame-Player-Lookup → `_get_target()` in ~25 Gegnern/Bossen. Aufwand **M**, Low-End **hoch**.
3. **PERF-204** — Projektil-Pool analog vorhandenem `XPGem`-Muster. Aufwand **L**, aber **größter Late-Game-Smoothness-Win**.
4. **RENDER-301/302** — Renderer-Konfig bereinigen (`hdr_2d`/`forward_plus`-Inkonsistenz) + Postprocess in Menüs aus.

**Erwartete Gesamtwirkung**: Auf Low-End (iGPU/4 Kerne/8 GB/HDD) deutlich stabilere Frame-Times in Late-Game-Hordes, eliminierte Menü-Idle-Last/Throttling, drastisch reduzierte Szenenwechsel-Hitches/Blackscreens und niedrigerer Peak-VRAM. **Kein** Befund verschlechtert eine andere Achse (in Phase 3 der Diskussion geprüft).

---

## Diagnose-Zusammenfassung

Das Panel (CPU/GameLoop, GPU/Rendering, Memory/GC, Stability/Crash, Load/Startup, Low-End) lieferte 55 belegte Findings; nach Dedup 46. **Konsens: 32 bestätigt, 14 modifiziert, 0 verworfen.** Dass nichts komplett verworfen wurde, aber 14 Findings in der Cross-Kritik *geschärft* werden mussten, zeigt: Die Befunde sind real, aber mehrere Erst-Attributionen waren ungenau. Die Diskussion hat u.a. korrigiert:

- **STAB-4**: `game_manager.gd:70` ist **falsch** attribuiert (das ist `quit_to_main_menu()` → leichter UI-Screen). Der schwere synchrone Load sitzt in `biome_select_controller.gd:720` (`change_scene_to_file(BIOME_DATA[...]['scene'])`). Threaded-Loading-Treffer: **0** (verifiziert).
- **LOAD-1**: Severity überschätzt. Es sind exakt 105 SFX, aber Gesamtvolumen nur **8,2 MB** (IMA-ADPCM, größte Datei 65 KB). Lazy-Load bleibt sinnvoll, ist aber kein Boot-Killer → in Phase 4, nicht Phase 2.
- **GPU-3/LOAD-5**: Substanz bestätigt (große Backgrounds unkomprimiert, `compress/mode=0`, 0 Mipmaps), aber die Zählung war ungenau — **822 PNGs** `mode=0`, **0** `mode=2` (PNG-only); die ursprünglich genannten „753/843/18" mischten Nicht-PNG-`.import` ein. VRAM der 745 aktiven PNGs ≈ **868 MB** RGBA8.
- **CPU-1/STAB-1**: Scope korrigiert auf **alle 25 Treffer** (22 Standard-Gegner + 3 Bosse, nicht nur die 18 gelisteten); Null-Guard muss beim Ersetzen mitgezogen werden (Subklassen überschreiben `_physics_process` ohne `super()`).

**Dissens/Nuance**: PlayerQueryCache vs. `EnemyBase.target`. Konsens: Für EnemyBase-Gegner ist `_get_target()` (0 Walks/Frame) billiger als ein zentraler Cache (1 Walk/Frame). Ein schlanker `PlayerQueryCache` (3. Subklasse von `NodeGroupCache`) lohnt nur für die wenigen **Nicht**-EnemyBase-Caller (`ds_datenpaket`, `cl_ping_anomalie`, `ally_drone`, Room-Floors, HUD) → eigene Task PERF-203.

---

## Mess-Baseline (PFLICHT vor Umsetzung)

**Ohne Baseline keine Optimierung.** Vor Phase 1 einmalig erheben, nach jeder Task gegen die Baseline messen.

**Werkzeuge:**
- Godot-Editor **Profiler** (Frame-Time, Script Functions Self-Time, Physics) + **Monitors** (Object/Node Count, Video Memory Used, Texture Mem).
- In-Game-FPS/Frame-Time-Overlay (Monitor-Singleton / `--print-fps`).
- `RenderingServer.get_rendering_info(RENDER_INFO_DRAW_CALLS_IN_FRAME)` für Draw-Calls.
- Stoppuhr/`Time.get_ticks_msec()` für Boot- und Szenenwechsel-Wallclock.
- `EventBus.<signal>.get_connections().size()`-Logging für Signal-Leak-Nachweis.

**Repro-Szenarien** (für die gemeldeten Probleme):
- **R1 (Speed/Smoothness)**: Endless-Arena, Late-Game-Horde mit 40–86 Gegnern + Dauerfeuer Multishot → Frame-Time-Graph + Object-Count.
- **R2 (Smoothness)**: Biome-/Arena-Eintritt auf **HDD** → schwarzer-Frame-Dauer + BlackscreenWatcher-Recovery-Logs.
- **R3 (Stability)**: 30+ min Run mit vielen Spawns/Kills → `EventBus.enemy_killed.get_connections().size()` darf nicht monoton wachsen; Object-Count nach Welle zurück auf Baseline.
- **R4 (Stability)**: Start **ohne Netz** → MetaProgression/Bug-Autoloads dürfen nicht hängen/crashen.
- **R5 (Low-End)**: Hauptmenü-Idle → FPS + iGPU-Watt/Temperatur (Cap-Wirkung).

**Ziel-Metriken** (Referenz-Low-End: iGPU, 4 Kerne, 8 GB, HDD):
- ≥ 60 FPS in R1 mit ≥ 40 Gegnern.
- Frame-Time-Spikes < 16 ms im Dauerfeuer (keine Pool-/GC-Hitches).
- Szenenwechsel R2 ohne sichtbaren Blackscreen > 200 ms (mit Loading-Screen überbrückt).
- 0 Crashes in 30 min (R3) + Connection-Count stabil.
- Menü-Idle (R5): FPS hart auf gewähltem Cap (z.B. 60), nicht >1000.

---

## Umsetzungs-Phasen

### Phase 1 — Stabilität first (keine Crashes)
- **STAB-101** Signal-Leaks schließen
- **STAB-102** Netz-/Cloud-IO der Autoloads absichern
- **STAB-103** XPGem-Pool Quit/Reset-Sicherheit

### Phase 2 — Quick-Win-Performance (Caching, Caps, Pooling)
- **PERF-201** Per-Frame-Player-Lookup → gecachtes Target
- **PERF-202** Engine-Caps + `low_processor_mode` + `max_fps`-Option
- **PERF-203** PlayerQueryCache für Nicht-EnemyBase-Caller
- **PERF-204** Projektil-Pooling
- **PERF-205** Impact-VFX-Pooling
- **PERF-206** Projektil-Sprite-Node cachen + Split-Spawn-Alloc
- **PERF-207** Per-Enemy-Spawn-Allokationen reduzieren

### Phase 3 — Rendering & Low-End-Skalierung
- **RENDER-301** Renderer-Konfig bereinigen (`hdr_2d`/`forward_plus`)
- **RENDER-302** Postprocess-Stack (CRT+Glow) in Menüs/Low-End abschaltbar
- **RENDER-303** Geteiltes Schatten-ShaderMaterial + Blur-Taps reduzieren
- **RENDER-304** Textur-VRAM-Kompression + Mipmaps für große Backgrounds
- **RENDER-305** `frosted_glass`-Blur reduzieren
- **RENDER-306** Quality-Presets / abschaltbare Effekte im Optionsmenü

### Phase 4 — Lade-/Startup-Optimierung & Politur
- **LOAD-401** Threaded Szenenwechsel + Loading-Screen
- **LOAD-402** SFX lazy/threaded statt 105 sync `load()`
- **LOAD-403** Gameplay-`load()` → Preload/threaded
- **LOAD-404** Idle-Last-Politur

---

## Tasks

### [STAB-101] Signal-Leaks schließen · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/enemies/ft_revisions_loop.gd:31` · `scripts/weapons/projectile.gd:91` · `scripts/enemies/gym_personal_trainer.gd:135` · `scripts/core/telemetry.gd:50` (+ Audit der 408/74 connect/disconnect-Asymmetrie)
**Problem/Ursache**: Connections auf persistente Autoloads (`EventBus`, `SettingsManager`, `RunManager`) ohne `_exit_tree`-`disconnect`. `ft_revisions_loop` (MEM-3) verbindet `EventBus.enemy_killed` und trennt nie → nach `queue_free` feuert das Signal auf Stale-Instanzen. `projectile` (CPU-8) connectet `SettingsManager.vfx_alpha_changed` ohne Disconnect; `gym_personal_trainer` (MEM-4) trennt nur bedingt; `telemetry` (STAB-7) greift in Handlern ungeprüft zu.
**Umsetzung**: 1. Pro Datei `_exit_tree()` mit `is_connected`-Guard + `disconnect` ergänzen (Vorbild: `enemy_base.gd:88-95`, `passive_404_error.gd:53-57`). 2. Bei poolbaren Nodes (Projektil) nur **einmal** connecten (Flag wie `xp_gem.gd:58 _signal_connected`), nicht pro Reuse. 3. Restliche `connect`-Stellen auf persistente Emitter grep-auditieren und Leaks nachziehen.
**Akzeptanzkriterium (messbar)**: In R3 bleibt `EventBus.enemy_killed.get_connections().size()` über 30 min stabil (kein monotones Wachstum); keine „previously freed instance"-Fehler im Log.
**Verifikation**: Connection-Count-Logging vor/nach mehreren Spawn/Kill-Zyklen (R3).
**Rollback**: `_exit_tree`-Blöcke entfernen (rein additiv, isoliert pro Datei).
**Low-End-Relevanz**: mittel (Stabilität bei langen Runs).
**PMTool-Task-ID**: 90ca4155-d9a9-4a56-b6dc-b7c1ad038e94

### [STAB-102] Netz-/Cloud-IO der Autoloads absichern · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/core/meta_progression.gd:104-105,567-568,872` (+ `bug_uploader.gd`, `bug_fetcher.gd`, `telemetry.gd`, `steam_manager.gd`)
**Problem/Ursache**: `MetaProgression.load_progression()` ruft synchron `_download_from_cloud()` (LOAD-7) → blockiert/risikoreich ohne Netz. Mehrere Netz-/IO-Autoloads (24 Autoloads gesamt) ohne durchgängige Graceful Degradation bei fehlendem Netz/Steam.
**Umsetzung**: 1. Cloud-Download aus dem synchronen Boot-/Load-Pfad lösen (deferred/threaded; lokaler Save als sofortige Quelle). 2. Alle Netz-/IO-Aufrufe in `if`-Guards (Steam verfügbar? Netz?) + Fehler-Catch mit lokalem Fallback. 3. Boot-Reihenfolge prüfen: kein Autoload darf den ersten Frame an Netz-IO hängen.
**Akzeptanzkriterium (messbar)**: R4 — Start ohne Netz erreicht das Hauptmenü ohne Hang/Crash; Save lädt aus lokaler Datei.
**Verifikation**: Netz deaktivieren, kalt starten, Boot-Wallclock + Logs prüfen.
**Rollback**: Guards entfernen / synchronen Pfad wiederherstellen.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: bafbdca7-7c73-4cdc-8b8f-3d0817fc9c63

### [STAB-103] XPGem-Pool Quit/Reset-Sicherheit · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/pickups/xp_gem.gd:49`
**Problem/Ursache**: Parentlose Nodes im statischen `_pool` werden bei Quit/Reset nicht zuverlässig freigegeben (STAB-8) → Orphan-Nodes / Leak über Run-Grenzen.
**Umsetzung**: 1. Statischen Pool bei Run-Reset/Quit explizit leeren (`free()` aller geparkten Nodes). 2. Hook an `RunManager`-Reset / `tree_exiting`.
**Akzeptanzkriterium (messbar)**: Object-Count nach Run-Reset zurück auf Baseline; keine wachsenden Orphans über mehrere Runs.
**Verifikation**: Monitor Object/Node Count über 3 Run-Zyklen.
**Rollback**: Reset-Hook entfernen.
**Low-End-Relevanz**: gering.
**PMTool-Task-ID**: 4ee69d58-e355-4811-a722-101701be81c4

### [PERF-201] Per-Frame-Player-Lookup → gecachtes Target · Achse: speed · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/enemies/gy_cardio_zombie.gd:8` + **alle 25 Treffer** (22 Gegner + 3 Bosse): `gy_treadmill_victim:8`, `gy_weight_lifter:8`, `gy_lockerroom_brute:8`, `gy_reception_drone:14`, `gy_dumbbell_tosser:14`, `gy_towel_whipper:14`, `gy_mirror_clone:15`, `gy_yoga_weirdo:16`, `gy_crossfit_fanatic:19`, `gy_supplement_seller:27`, `gym_protein_shaker:31`, `gym_fitnessinstruktor:38`, `gym_betriebspruefer:44`, `gym_aktionaer:48`, `gym_personal_trainer:49`, `gym_kpi_monster:50` (auch Z.98 Shockwave), `gym_spinning_klasse:51`, `gy_sauna_ghost`, Bosse (`pl_schrottgolem_boss:316`, …). Cache-Quelle: `scripts/enemies/enemy_base.gd:29,82,372` (`target` / `_get_target()`).
**Problem/Ursache**: Jeder Standardgegner ruft pro Physik-Frame `get_tree().get_first_node_in_group("player")`, obwohl `EnemyBase` den Spieler in `target` cached und via `_get_target()` (Re-Resolve nur bei `is_instance_valid==false`) liefert. Bei `MAX_ENEMIES=86` (`arena_main.gd:34/44`) bis ~5.160 Tree-Walks/s.
**Umsetzung**: 1. Pro Fundstelle `get_tree().get_first_node_in_group("player")` durch `_get_target()` ersetzen — **fundstellen-basiert, nicht per Zeilennummer** (mehrere Treffer/Datei, teils in Hilfsmethoden). 2. **Null-Guard mitziehen**: bestehendes `if not player: return` auf `_get_target()`-Ergebnis umstellen (Subklassen überschreiben `_physics_process` ohne `super()`). 3. Bosse mit Mehrphasen-Logik einzeln prüfen, nicht blind `sed`-ersetzen.
**Akzeptanzkriterium (messbar)**: `get_first_node_in_group`-Self-Time in R1 ~0; FPS in R1 (40+ Gegner) auf iGPU messbar höher.
**Verifikation**: Profiler Script-Functions vorher/nachher; `grep -rn 'get_first_node_in_group("player")' scripts/enemies` → nur noch legitime Re-Resolves.
**Rollback**: Pro Datei isoliert revertierbar.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: d78b5bf7-3c99-4d5d-9195-b5e9d788496d

### [PERF-202] Engine-Caps + low_processor_mode + max_fps-Option · Achse: speed/smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `project.godot` (`[application]`/`[rendering]`/`[debug]`) · `scripts/core/settings_manager.gd:177-179,447-449` · `scripts/options/MMCOptions.gd:477`
**Problem/Ursache**: Kein `Engine.max_fps`, kein `low_processor_usage_mode`, keine expliziten `physics_ticks_per_second` (CPU-4, GPU-6, LOAD-10, LOWEND-1). iGPU rendert Menüs ungebremst → thermisches Throttling drückt die nachfolgende Gameplay-FPS, Spulenfiepen, Akkuverbrauch.
**Umsetzung**: 1. `settings_manager.gd`: `_max_fps`-Setting (Default 60; Optionen 30/60/120/144/Unbegrenzt) + `_apply_max_fps()` via `Engine.max_fps`. 2. In reinen Menü-Scenes `Engine.max_fps` hart auf 60 capen (optional `OS.low_processor_usage_mode=true` im Menü). 3. `physics_ticks_per_second` explizit setzen (Default 60 dokumentieren). 4. Option im `MMCOptions`-UI verdrahten.
**Akzeptanzkriterium (messbar)**: R5 — Menü-FPS hart auf Cap (z.B. 60 statt >1000); iGPU-Watt/Temp im Idle messbar niedriger.
**Verifikation**: FPS-Overlay im Hauptmenü vor/nach; Idle-Sensorwerte.
**Rollback**: Setting + Apply-Calls entfernen.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 4d213d92-f228-43b1-98d8-8a3a0d5638de

### [PERF-203] PlayerQueryCache für Nicht-EnemyBase-Caller · Achse: speed · Phase: 2 · Aufwand: M
**Datei(en)**: neu `scripts/core/player_query_cache.gd` (erbt `NodeGroupCache`, vgl. `scripts/core/enemy_query_cache.gd:37`) · Caller: `scripts/enemies/ds_datenpaket.gd:19`, `cl_ping_anomalie.gd:17`, `ally_drone.gd:121`, Room-Floors (`ceo_floor.gd:129`, `office_buero_floor.gd:41`, `server_biome_floor.gd:64`, `infinite_arena_floor.gd:82`, `infinite_floor.gd:96`, `kantine_floor.gd:202`), `hud/MMCHud.gd:252,683` (STAB-9), `scripts/ui/boss_indicator.gd:42` (MEM-8), Boss-AIs `server_rack_boss.gd:139` (CPU-7)
**Problem/Ursache**: Caller ohne `EnemyBase.target` walken pro Frame die `player`/`boss`-Gruppe. Ein schlanker `PlayerQueryCache` (Autoload, 1 Walk/Frame) reduziert das auf O(1) je Caller.
**Umsetzung**: 1. `PlayerQueryCache` als 3. `NodeGroupCache`-Subklasse (`_group_name()=&"player"`, `get_player()->Node2D`) + Autoload registrieren. 2. Caller auf `PlayerQueryCache.get_player()` umstellen; analog Boss-Walks (`get_nodes_in_group("boss")`) in HUD/`boss_indicator`. 3. Invalidate bei Szenenwechsel.
**Akzeptanzkriterium (messbar)**: `get_nodes_in_group("player"/"boss")`-Self-Time in R1 ~0 außerhalb des Cache-Refresh; `grep` zeigt 0 Per-Frame-Caller.
**Verifikation**: Profiler + grep.
**Rollback**: Autoload + Umstellungen entfernen.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: 6ac7f22e-54f2-43f6-9864-c6cf23b14fe4

### [PERF-204] Projektil-Pooling · Achse: smoothness · Phase: 2 · Aufwand: L
**Datei(en)**: `scripts/weapons/weapon_base.gd:154,173,184` · `scripts/weapons/projectile.gd:152,182,244,255,261,267` · Vorbild: `scripts/pickups/xp_gem.gd:46,58,70,83`
**Problem/Ursache**: Pro Schuss (×`projectile_count`, ×Split) wird ein Projektil `instantiate()`+`add_child`, bei Treffer/Timeout `queue_free()` (CPU-3, MEM-2, STAB-3, LOWEND-3). Heap-Alloc + deferred Tree-Mutation + 3 Signal-Connects pro Instanz → Frame-Spikes bei Dauerfeuer. `XPGem` hat bereits ein vollständiges Pool-Muster.
**Umsetzung**: 1. Statischen Pool pro `projectile_scene` (analog `XPGem.acquire/release_to_pool`, `_POOL_MAX_SIZE`). 2. `launch()` als Reset-Pfad (Position/Velocity/`_hit`/`_hit_rids`/`_traveled` zurücksetzen); beim Parken `monitoring=false`+`visible=false`+`set_physics_process(false)`. 3. `SettingsManager.vfx_alpha_changed` **einmalig** connecten (Flag), nicht pro Reuse. 4. `release_to_pool()` statt `queue_free()`.
**Akzeptanzkriterium (messbar)**: R1 — Object/Node-Count stabil über 60 s Dauerfeuer; keine `queue_free`-Spikes im Frame-Time-Graph.
**Verifikation**: Monitor Object-Count + Profiler Physics/Frame-Time vor/nach.
**Rollback**: Pool-Pfad hinter Flag; zurück auf `instantiate`/`queue_free`.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: cf41bdce-0d1b-4f30-bcd9-a4a4b54ff00d

### [PERF-205] Impact-VFX-Pooling · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/vfx/impact_vfx.gd:28-49` · Call-Site `scripts/weapons/projectile.gd:50,53` (von `:176`)
**Problem/Ursache**: `_ready()` baut pro Treffer `create_tween` + `CPUParticles2D.new()` (12 Properties) + `add_child`, dann `await timer 0.5` → `queue_free()` (STAB-2). Node-Alloc + Tree-Insert/Remove + GC-Druck pro Treffer.
**Umsetzung**: 1. Impact-VFX poolen (analog `xp_gem.gd` static `_pool`): `CPUParticles2D` einmal als Kind aufbauen, beim Reuse `restart()` + Tween neu. 2. Nach Ablauf `release_to_pool()` statt `queue_free()`.
**Akzeptanzkriterium (messbar)**: Object-Count + Frame-Time während Multishot-DPS-Burst stabil; keine Orphan-Nodes nach Welle.
**Verifikation**: Profiler/Monitor vor/nach (R1).
**Rollback**: Pool-Pfad entfernen.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 149e9643-1b72-4154-a055-289d1a8c1a9b

### [PERF-206] Projektil-Sprite-Node cachen + Split-Spawn-Alloc · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/weapons/projectile.gd:143` (LOWEND-6) · `scripts/weapons/projectile.gd:213` (CPU-6)
**Problem/Ursache**: Projektil holt seinen Sprite-Node jeden Physik-Frame per `get_node_or_null` statt gecachter Referenz; Split-Spawn allokiert pro Treffer `candidates`-Array + `sort_custom`.
**Umsetzung**: 1. Sprite-Node-Referenz in `_ready()`/beim Pool-Reset cachen (`@onready` bzw. Feld). 2. Split-Spawn: Allokation reduzieren (vorab dimensioniertes Array / kein `sort_custom` wenn vermeidbar).
**Akzeptanzkriterium (messbar)**: Profiler Self-Time `get_node_or_null` im Projektil-`_physics_process` ~0.
**Verifikation**: Profiler vor/nach (R1).
**Rollback**: Auf `get_node_or_null` zurück.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: 1bbca1da-ef8a-4275-9732-d28974c545d5

### [PERF-207] Per-Enemy-Spawn-Allokationen reduzieren · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/enemies/enemy_base.gd:83` (MEM-5)
**Problem/Ursache**: Pro Gegner-Spawn werden 2 `ColorRect` (HP-Bar) + `StatusEffectComponent` allokiert → Alloc-Spikes bei Wellen-Spawns.
**Umsetzung**: 1. HP-Bar lazy erzeugen (erst bei erstem Schaden) oder poolen. 2. `StatusEffectComponent` nur bei tatsächlichem Effekt instanziieren (Lazy, vgl. Vorbefund PERF-5 Lazy-StatusEffect-Icons).
**Akzeptanzkriterium (messbar)**: Frame-Time-Spike beim Spawn einer Welle (R1) reduziert; Object-Count pro Spawn niedriger.
**Verifikation**: Profiler beim Wellen-Spawn vor/nach.
**Rollback**: Eager-Erzeugung wiederherstellen.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 7f183f13-9dcf-494a-b023-be9b045930d0

### [RENDER-301] Renderer-Konfig bereinigen (hdr_2d/forward_plus) · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `project.godot:[rendering]` (Z.143-150)
**Problem/Ursache**: `renderer/rendering_method.mobile="forward_plus"` widerspricht dem GL-Compatibility-Default (CPU-5, GPU-5, LOAD-9, LOWEND-8); `viewport/hdr_2d=true` aktiviert den HDR-2D-Pfad — auf iGPU fragwürdiger Mehraufwand.
**Umsetzung**: 1. `rendering_method`/`.mobile` konsistent auf die tatsächlich genutzte Methode setzen (Compatibility). 2. `hdr_2d` gegen visuellen Nutzen messen; falls keine HDR-Effekte zwingend → deaktivieren (mind. als Low-End-Default).
**Akzeptanzkriterium (messbar)**: Frame-Time in R1/R5 mit `hdr_2d=false` ≤ vorher; keine visuelle Regression (Glow/CRT separat in RENDER-302).
**Verifikation**: Frame-Time + Sichtprüfung vor/nach.
**Rollback**: `project.godot`-Werte zurücksetzen.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: fb5d4353-868f-4ba1-a7b9-6873305051ca

### [RENDER-302] Postprocess-Stack (CRT+Glow) in Menüs/Low-End abschaltbar · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `hud/mmc_fx_overlay.gd:113-132,192-217` · `assets/.../mmc_environment.tres` (glow) · `assets/shaders/MMC_CRT_overlay.gdshader:11,42-43`
**Problem/Ursache**: `mmc_fx_overlay` (Autoload) hängt global eine `WorldEnvironment` mit Glow (7 Level) + einen Fullscreen-CRT-CanvasLayer (`layer=100`, `PROCESS_MODE_ALWAYS`) an — auf **jeder** Scene inkl. Menüs (GPU-1). CRT erzwingt einen Screen-Copy-Pass/Frame; Glow-Mip-Pyramide ist auf 2D-iGPU der teuerste Einzelposten (~1-4 ms/Frame).
**Umsetzung**: 1. CRT-Layer + WorldEnvironment-Glow nur im Gameplay aktiv (`visible=false` / `set_world_env_enabled(false)` in Menü-Scenes). 2. Beides per Setting abschaltbar (Low-End-Default aus). CRT komplett unsichtbar → kein BackBuffer-Pass.
**Akzeptanzkriterium (messbar)**: Menü-Frame-Time in R5 mit Overlay aus messbar niedriger (Ziel −1…4 ms iGPU).
**Verifikation**: `RenderingServer.viewport_get_render_info` / Frame-Time mit/ohne aktive Layer.
**Rollback**: Layer wieder global aktiv.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 3ec0e69d-7afc-477b-9ec6-8653e4d2f924

### [RENDER-303] Geteiltes Schatten-ShaderMaterial + Blur-Taps reduzieren · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `scripts/enemies/enemy_sprite.gd:31-37` (+ `walk_loop`, `hover_bob`, `office_drone`, `patch_tuesday_sprite`, `player_sprite`) · `scripts/rooms/destructible_decoration.gd:36` (MEM-6) · `assets/shaders/shadow_blur.gdshader:39-45`
**Problem/Ursache**: Pro Instanz wird ein frisches `ShaderMaterial.new()` ohne Sharing erzeugt (GPU-2) → N Material-State-Changes + N ungebatchte Schatten-Drawcalls. Shader macht 5×5=25-Tap-Gauss pro Fragment über die volle Sprite-Fläche.
**Umsetzung**: 1. `frame_uv` per `INSTANCE_CUSTOM`/Shader-Instance-Uniform setzen → **ein** geteiltes, preloaded `ShaderMaterial` für alle Schatten (batchbar). 2. Blur 25-Tap → 9-Tap (3×3) **oder** durch vorgebackenes Soft-Shadow-Sprite ersetzen. 3. `destructible_decoration` analog auf geteiltes Material.
**Akzeptanzkriterium (messbar)**: `RENDER_INFO_DRAW_CALLS_IN_FRAME` bei vollem Gegner-Spawn (R1) deutlich niedriger; Fragment-Last des Blurs ~halbiert.
**Verifikation**: Draw-Call-Count + Frame-Time vor/nach (R1).
**Rollback**: Zurück auf `ShaderMaterial.new()` pro Instanz.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: c57a059b-d401-4049-b1e0-e429cc38d55b

### [RENDER-304] Textur-VRAM-Kompression + Mipmaps für große Backgrounds · Achse: speed/smoothness · Phase: 3 · Aufwand: M
**Datei(en)**: `assets/ui/levels/06_fleshtek_lab2_endless_arena.png.import` (2912×1440, 16 MB RGBA8, `compress/mode=0`, `mipmaps/generate=false`) · `assets/ui/levels/02_serverraum_schlauch.png.import` · weitere ≥4 MB-Backgrounds (65 Texturen ≥4 MB; 822 PNGs `mode=0`)
**Problem/Ursache**: Große, statische Backgrounds unkomprimiert ohne Mipmaps (GPU-3, LOAD-5, LOWEND-4) → ~868 MB VRAM (RGBA8) der aktiven PNGs, Upload-Hitches beim Szenenwechsel auf iGPU mit geteiltem Speicher.
**Umsetzung**: 1. Große Photoreal-Backgrounds/Atlanten auf `compress/mode=2` (VRAM-Compressed; `import_etc2_astc=true` bereits gesetzt) + Mipmaps für skalierte Sprites. 2. **Pixel-Art-Sprites bei `mode=0` belassen** (Artefakte) — Trade-off pro Asset. 3. **Magenta-Chroma-Key (#FC00F9) erhalten** (MemPalace-Regel, nicht zu Alpha keyen). 4. Priorisiert: die ≥4 MB-Backgrounds zuerst.
**Akzeptanzkriterium (messbar)**: `Performance.RENDER_VIDEO_MEM_USED`/`RENDER_TEXTURE_MEM_USED` nach Re-Import deutlich niedriger; Szenenwechsel-Zeit auf HDD (R2) kürzer; keine sichtbaren Kompressionsartefakte auf Pixel-Art.
**Verifikation**: Editor-Monitors Video Memory vor/nach; Sichtprüfung der re-importierten Assets.
**Rollback**: `.import`-Werte (`compress/mode`) zurücksetzen + re-import.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 241ce460-3a83-4408-bd6c-dbebcbf83b69

### [RENDER-305] frosted_glass-Blur reduzieren · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `assets/shaders/frosted_glass.gdshader:12-18` (GPU-7)
**Problem/Ursache**: 49-Tap O(n²) `SCREEN_TEXTURE`-Blur, preloaded — teuer pro Fragment.
**Umsetzung**: Tap-Zahl reduzieren (z.B. separierbarer 2×7-Pass statt 7×7) oder günstigeres Blur; nur dort einsetzen, wo sichtbar nötig.
**Akzeptanzkriterium (messbar)**: Frame-Time in Scenes mit Frosted-Glass-Element messbar niedriger; keine sichtbare Qualitätsregression.
**Verifikation**: Frame-Time + Sichtprüfung.
**Rollback**: Shader-Version zurück.
**Low-End-Relevanz**: hoch (nur wenn Element sichtbar).
**PMTool-Task-ID**: e8567201-a32d-44da-904e-f8214475ce06

### [RENDER-306] Quality-Presets / abschaltbare Effekte im Optionsmenü · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `scripts/options/MMCOptions.gd` · `scripts/core/settings_manager.gd`
**Problem/Ursache**: Low-End-Advocate: keine konsolidierten Quality-Presets / abschaltbaren Effekte (HDR, Glow, CRT, ScreenShake, FX-Overlay, FPS-Cap) als Nutzer-Optionen.
**Umsetzung**: 1. „Quality"-Preset (Low/Medium/High) das die Schalter aus PERF-202/RENDER-301/302/304 bündelt. 2. Low-Preset = HDR aus, Glow/CRT aus, FPS-Cap 60, ggf. reduzierte Texturqualität. 3. In `SettingsManager` persistieren.
**Akzeptanzkriterium (messbar)**: Umschalten Low/High zeigt in R1/R5 reproduzierbaren Frame-Time-Unterschied; Settings überleben Neustart.
**Verifikation**: Frame-Time je Preset; Persistenz-Test.
**Rollback**: Preset-UI entfernen (Einzelschalter bleiben).
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 08e1433c-da9d-4fac-bcc4-93225b2f3f89

### [LOAD-401] Threaded Szenenwechsel + Loading-Screen · Achse: smoothness · Phase: 4 · Aufwand: L
**Datei(en)**: `scripts/ui/biome_select_controller.gd:720` (schwerer Load, **korrigiert** ggü. STAB-4) · `scripts/core/game_manager.gd` (Transition-API) · `scripts/core/arena_bootstrap.gd:109`
**Problem/Ursache**: Alle ~20 Szenenwechsel laufen synchron via `change_scene_to_file` (STAB-4); 0 `load_threaded`-Nutzung. Schwere Biome/Arena-Wechsel → Blackscreen/Freeze auf HDD. (`game_manager.gd:70` ist ein leichter Menü-Screen und darf synchron bleiben.)
**Umsetzung**: 1. Schwere Wechsel über `ResourceLoader.load_threaded_request` + Polling + Loading-Screen + `change_scene_to_packed`. 2. Leichte UI-Screens synchron lassen. 3. Gemeinsame Transition-Helper-API in `game_manager`.
**Akzeptanzkriterium (messbar)**: R2 — kein sichtbarer Blackscreen > 200 ms; BlackscreenWatcher-Recovery-Logs verschwinden.
**Verifikation**: Wallclock + Frame-Beobachtung auf HDD.
**Rollback**: Auf `change_scene_to_file` zurück.
**Low-End-Relevanz**: hoch (HDD).
**PMTool-Task-ID**: b294262a-c235-4736-add2-d65842c83c52

### [LOAD-402] SFX lazy/threaded statt 105 sync load() · Achse: speed · Phase: 4 · Aufwand: M
**Datei(en)**: `scripts/core/sfx_manager.gd:9,137,141-148`
**Problem/Ursache**: 105 SFX synchron in `_ready()` geladen (LOAD-1) — **Severity in Verifikation entschärft**: nur 8,2 MB gesamt (IMA-ADPCM). Trotzdem unnötig im Boot-Pfad, v.a. HDD.
**Umsetzung**: 1. Lazy-Load beim ersten `play(key)` (Dict-Miss → load + cache). 2. Alternativ globale/häufige SFX eager, Rest lazy; oder `load_threaded_request` in `_ready()` + Polling.
**Akzeptanzkriterium (messbar)**: Boot-Wallclock bis erster Frame messbar kürzer auf HDD; kein hörbarer First-Play-Hitch.
**Verifikation**: `Time.get_ticks_msec()` um Load vs. erster Frame.
**Rollback**: Eager-Load wiederherstellen.
**Low-End-Relevanz**: mittel (HDD).
**PMTool-Task-ID**: 26d56b0d-240b-4e11-aedf-8b0f30585792

### [LOAD-403] Gameplay-load() → Preload/threaded · Achse: smoothness · Phase: 4 · Aufwand: M
**Datei(en)**: `scripts/enemies/die_ago_boss.gd:92` (STAB-5) · `scripts/core/arena_bootstrap.gd:141,162` (LOAD-8, MEM-7) · `scripts/rooms/arena_room_decorator.gd:217-224` (GPU-8) · `scripts/rooms/cloud_floor.gd:49-56` & `gym_floor.gd:61` (LOAD-4) · `scripts/main.gd:16-36` (LOAD-3 Preload-Audit)
**Problem/Ursache**: Synchrone `load()` von Boss-/Waffen-/Floor-Texturen während Gameplay/Bootstrap → HDD-Hitches. `main.gd` preloadet ~18 Gegner-Szenen biome-übergreifend als `const` (LOAD-3) — zu breit.
**Umsetzung**: 1. Boss-/Waffen-Scenes preloaden bzw. `load_threaded` bei Spawn. 2. Floor-Tile-Texturen threaded/preload im Floor-Setup. 3. `main.gd`-Preloads auf das tatsächlich genutzte Biome eingrenzen (lazy pro Biome).
**Akzeptanzkriterium (messbar)**: Frame-Time-Spike bei Boss-Spawn / Floor-Setup (R2) reduziert; Boot-RAM durch eingegrenzte Preloads niedriger.
**Verifikation**: Profiler beim Boss-Spawn + Boot-RAM (Monitor).
**Rollback**: Auf `load()`/breites Preload zurück.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: 45c671c3-c432-44cd-9a3d-cc074d589308

### [LOAD-404] Idle-Last-Politur · Achse: smoothness · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/core/debug_logger.gd:45-50` (LOAD-6) · `scripts/core/blackscreen_watcher.gd:31` (STAB-6) · `scripts/pickups/xp_gem.gd:198` (MEM-11) · `scripts/ui/boss_indicator.gd:42` (MEM-8) · `hud/MMCHud.gd:252` (STAB-9)
**Problem/Ursache**: `DebugLogger.flush()` bei jedem `warn/error/info` (synchroner Disk-Sync); `BlackscreenWatcher` erzwingt alle 3 s `queue_redraw` auf allen Arena-Floors; untätige XP-Gems behalten `_physics_process` (leerer Per-Frame-Call); `boss_indicator`/HUD walken Gruppen auch ohne Boss.
**Umsetzung**: 1. DebugLogger: gepuffertes/intervallbasiertes Flush (nicht pro Zeile). 2. BlackscreenWatcher: Redraw-Intervall/Scope reduzieren oder ereignisbasiert. 3. XP-Gems: `set_physics_process(false)` wenn idle. 4. `boss_indicator`/HUD: über PERF-203-Cache + Early-Out ohne Boss.
**Akzeptanzkriterium (messbar)**: Idle-Frame-Time (R5) + Disk-IO im Log-Pfad niedriger; keine Per-Frame-Walks ohne Boss.
**Verifikation**: Profiler Idle + IO-Beobachtung.
**Rollback**: Pro Teil-Fix isoliert revertierbar.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: 19e400ed-8951-4498-a14d-64d9b4d5bc7e

---

## Verworfene/abgelehnte Vorschläge (mit Begründung)

**Keine** Findings wurden in der adversarialen Cross-Kritik vollständig verworfen (0/14 critical+high). **14** wurden *modifiziert* (Datei:Zeile/Severity/Scope korrigiert) — die Korrekturen sind in die Tasks eingearbeitet. Wesentliche Modifikationen:

| Finding | Korrektur in der Diskussion |
|---|---|
| STAB-4 | `game_manager.gd:70` falsch attribuiert (leichter Menü-Screen). Schwerer Load → `biome_select_controller.gd:720`. → LOAD-401. |
| LOAD-1 | Severity entschärft: nur 8,2 MB SFX (IMA-ADPCM), kein Boot-Killer. → Phase 4 (LOAD-402), nicht Phase 2. |
| GPU-3/LOAD-5 | Zählung ungenau: 822 PNG `mode=0` / 0 `mode=2` (nicht 753/843/18). Substanz (große BGs unkomprimiert) bestätigt. → RENDER-304. |
| CPU-1/STAB-1 | Scope auf **alle 25** Treffer (inkl. 3 Bosse); Null-Guard beim Ersetzen mitziehen. → PERF-201. |
| CPU-2 | PlayerQueryCache nur für Nicht-EnemyBase-Caller sinnvoll; EnemyBase-Gegner billiger via `target`. → Split PERF-201/PERF-203. |
| MEM-2 | Pfad-Label falsch (`projectile.gd`, nicht `entities/`); Zeilen/Inhalt korrekt. → PERF-204. |

---

## Anhang — Roh-Findings je Agent (gekürzt)

Vollständige 46 Findings inkl. `evidenz`, `fix`, `erwarteter_effekt`, `messbar_durch`, Verifikations-`begruendung` und Konsens: **`.audit/2026-06-03/panel_findings.json`**.

| Perspektive | Findings |
|---|---|
| CPU-&-GameLoop-Profiler | 8 |
| GPU-&-Rendering-Engineer | 8 |
| Memory-&-GC-Hunter | 11 |
| Stability-&-Crash-Engineer | 9 |
| Load-&-Startup-Optimizer | 10 |
| Low-End-Advocate | 9 |
| **Roh / Dedup / Final** | **55 / 46 / 46** |

**Verteilung final**: Severity high 14 · medium 22 · low 10 · (critical 0). Achse speed 19 · smoothness 18 · stability 9.

> **Hinweis PMTool**: Die API kennt kein `parent_id`/`labels`. Epic-Zugehörigkeit ist im Titel-Prefix `[<ID>]`, Achse/Phase/Severity/Labels in der Description kodiert. Epic: `7a91d2aa-4472-4035-9985-b432e18e2cc9`.

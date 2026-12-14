# MMC — Performance- & Stabilitäts-Plan — 2026-06-04 (Delta-Audit Runde 3)

> **Delta-Audit Runde 3.** Baseline = R1 (2026-06-03, 20 Tasks, in `main`) + R2 (2026-06-04, 26 `R2-*`
> Tasks, in diesem Branch). Dieser Plan adressiert **ausschließlich NEUE/verbliebene** Befunde im
> Post-R2-Code. Verifizierter Projektpfad: `meat-machine-cycle/` im Worktree `quizzical-colden-4e44af`.
> Roh-Findings: `./.audit/2026-06-04/panel_findings_r3.json` · Hotspot-Karte: `./.audit/2026-06-04/hotspots_r3.md`
> · PMTool-IDs: `./.audit/2026-06-04/pmtool_task_ids_r3.json` (Epic `8728d4bc-ed99-4c14-b70b-f411d38e6b17`).

## TL;DR
**Haupt-Ursachen je Achse (neu/verbliebend):**
- **Speed**: Der R2-LOW-04 **Entity-Density-Scale greift im echten Spiel NICHT** — er ist nur in der
  ungenutzten `arena_main.gd` verdrahtet, aber alle 8 spielbaren Biome laufen über `WaveArenaMain`,
  dessen `_spawn_enemy` das rohe Cap (60-90) ohne Skalierung nutzt. Der wichtigste Low-End-Hebel ist
  faktisch ein No-Op. Dazu Per-Biome-VRAM aus überwiegend unkomprimierten Sheets (mess-konditional).
- **Smoothness**: **Gegner-/Boss-Projektile umgehen den PERF-204-Pool** (instantiate/queue_free pro
  Schuss) → OBJECT_COUNT-/queue_free-Spikes in Boss-Bullet-Hell. **Office-Arena lädt 23 MP3s (~90MB)
  synchron** beim Enter (häufigster Run-Start). Per-Frame-Allocs in der Dauer-Waffe `spreadsheet_weapon`.
- **Stability**: Der R2-STAB-02 `current_scene`-Guard deckte nur `enemies/**` ab. **Timer-/expire-
  getriebene Zone-/Passive-Spawns** in `weapons/**` + `passives/**` (input-unabhängig) crashen weiterhin,
  wenn sie in den 1-Frame-Transition-Swap fallen.

**Größte Quick Wins (S-Aufwand, hoher Effekt):**
1. Density-Scale in `WaveArenaMain._spawn_enemy` verdrahten — *R3-LOW-01* (S, hoch) — macht R2-LOW-04 erst wirksam.
2. Office-Musik nicht 23 MP3 sync laden — *R3-LOAD-01* (S, hoch).
3. `current_scene`-Guard für timer-getriebene Zone/Passive-Spawns (SceneHelper) — *R3-STAB-01* (M, Crash-Klasse).
4. Gegner-Projektile poolen — *R3-PERF-01* (M, hoch).

**Erwartete Gesamtwirkung**: Der zentrale Low-End-Regler (Gegner-Dichte) wirkt erstmals im
ausgelieferten Spiel; spürbar glatterer Office-Start und Boss-Bullet-Hell; Schließen einer verbliebenen
Crash-Klasse beim Szenenwechsel.

## Diagnose-Zusammenfassung
6 Experten-Agenten lieferten **12 belegte Roh-Findings** (Verteilung CPU 2 · GPU 1 · MEM 2 · STAB 3 ·
LOAD 2 · LOWEND 2). Nach Adversarial-Review (Phase 3, jedes Finding vom Orchestrator in diesem Worktree
per Read/grep gegengeprüft) bleiben **11 konsolidierte Tasks**.

**Konsens / Dissens aus der Debatte:**
- **R2-LOW-04 unvollständig verdrahtet (bestätigt, hoch — wichtigster Befund):** Verifiziert via Lesen —
  `get_entity_density_scale()` wird nur in `arena_main.gd:363` genutzt; `grep` in `scripts/rooms/` ergibt
  **null** Treffer. Alle 8 Biome (`cloud/ceo/gym/kantine/server_room/server_biome/fleshtek(_outpost)/recycling`)
  `extends WaveArenaMain`; `wave_arena_main.gd:283` nutzt `_get_max_enemies()` roh. → der Low-End-Gegner-Cap
  ist im Gameplay wirkungslos. **Kein Baseline-Duplikat** (R2-LOW-04 scopte ausdrücklich nur `arena_main.gd`).
- **Gegner-Projektile ungepoolt (bestätigt, hoch):** `projectile.gd` hat `acquire()`/`release_to_pool()`
  (PERF-204), aber **kein** Enemy-File ruft `acquire()` (grep=0); 28 rohe `instantiate()`. PERF-204 war
  player-only. Der R2-STAB-02-`spawn_into_scene`-Guard ist gesetzt, das Pooling fehlt.
- **Office-MP3-Sync-Load (bestätigt, hoch):** `main.gd:182` ruft `use_global_fallback()` unbedingt; da
  `arena_tracks` leer ist (kein `_apply_biome_data` wie bei WaveArenaMain), lädt `_load_streams_from_paths`
  19+4 MP3 via sync `load()`. Andere Biome füllen `arena_tracks` vorher → dort No-op.
- **GPU-01 Sprite-VRAM (modifiziert/abgewertet):** 682 Sheets `compress/mode=0`. **Aber** R2-REN-05 hat
  blanket-Kompression bereits NO-ACTION'd (Pixel-Art-DXT-Artefakte). Das ~673MB-Aggregat ist die
  Gesamtsumme — **nicht** gleichzeitig im VRAM (per-Biome-Subset). → kein blanket-Fix, sondern
  **mess-konditionaler, per-Asset** Task (*R3-REN-01*), explizit auf große weiche/opake Texturen begrenzt.
- **board_member load() (modifiziert/abgewertet):** `ceo_arena_main.gd:42` preloadt die Scene bereits →
  `load()` ist Cache-Hit, kein echter Hitch. → reiner Konsistenz-Cleanup, *low* (*R3-LOAD-02*).
- **STAB-Guard-Lücken (bestätigt, gestaffelt):** timer/expire-getriebene Zone/Passive-Spawns
  (*R3-STAB-01*, erreichbar) vs. input-getriebene Fire-Pfade (*R3-STAB-02*, nur im exakten Feuer+Swap-Frame).

**Cross-Achsen-Check (Speed darf Stabilität nicht verschlechtern):** Alle Stabilitäts-Tasks sind additive
Null-Guards ohne Normalfall-Verhaltensänderung. R3-LOW-01/02 sind opt-out über Presets (HIGH/CUSTOM=1.0
unverändert). R3-PERF-01 (Pooling) ist hinter `USE_PROJECTILE_POOL` rollback-bar und nutzt denselben bereits
gehärteten Pool wie die Spieler-Projektile. Einzige Vorsicht: R3-PERF-01 — `acquire()` resettet aggressiv,
Boss-Felder müssen NACH `acquire()`/vor `launch()` gesetzt werden (im Task fixiert).

## Mess-Baseline (PFLICHT vor Umsetzung)
**Werkzeug vorhanden:** `ProfilingProbe` (Autoload, `scripts/core/profiling_probe.gd`) — F9-Toggle (Debug),
CSV nach `user://profiling/` (FPS / Frame-Zeit / Node-/Object-Count / Draw-Calls + weapon_fired/enemy_killed).
Ergänzend Godot-Monitore (`OBJECT_COUNT`, `MEMORY_TEXTURE`, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME`,
`Physics 2D/Active Objects`).

**Wie gemessen wird:** 1. Debug-Build, F9 → Baseline-CSV je Repro-Szenario (vor Fix). 2. Nach Fix dasselbe
Szenario, CSV vergleichen. 3. Für Stabilität: Repro ausführen, Log auf Crash/Error prüfen.

**Repro-Szenarien:**
- **Density-No-Op (R3-LOW-01):** LOW-Preset, `main_gym`/`main_recycling` Peak-Welle → `EnemyQueryCache.get_enemies().size()`
  vs. Cap; LOW vs. HIGH vergleichen (vor Fix identisch = Beleg für No-Op).
- **Boss-Bullet-Hell (R3-PERF-01):** Server-/CEO-Boss-Dauerbeschuss → `OBJECT_COUNT` + `max_frame_ms`.
- **Office-Enter-Hitch (R3-LOAD-01):** Character-Select → Office-Arena → `max_frame_ms` im `_ready`-Frame.
- **Szenenwechsel-Crash (R3-STAB-01):** Mikrowelle/Pager-Bombe werfen bzw. Gebäudemanagement-Trap-Timer
  aktiv, dann Arena-Advance/Portal auslösen → Log auf `add_child on null instance` prüfen.

**Ziel-Metriken:** Auf Referenz-Low-End (iGPU, 4 Kerne, 8 GB, HDD): LOW-Preset reduziert messbar den
gleichzeitigen Gegner-Cap; ≥60 FPS Standard-Gameplay; `max_frame_ms` < 33 ms bei Office-Enter & Boss-Beschuss;
**0 Crashes** in 30 min Mischspiel inkl. 10 Szenenwechseln unter Last; `OBJECT_COUNT` über 3 Runs nicht steigend.

## Umsetzungs-Phasen
### Phase 1 — Stabilität first (keine Crashes)
R3-STAB-01 (timer/expire Guard via SceneHelper) · R3-STAB-03 (_booked_run_ids).

### Phase 2 — Quick-Win-Performance
R3-PERF-01 (Gegner-Projektil-Pool) · R3-LOAD-01 (Office-MP3) · R3-PERF-02 (spreadsheet allocs) ·
R3-PERF-03 (presentation shape-write) · R3-LOAD-02 (board_member preload).

### Phase 3 — Rendering & Low-End-Skalierung
R3-LOW-01 (Density-Scale verdrahten — **größter Low-End-Hebel**) · R3-LOW-02 (deco density) ·
R3-REN-01 (per-Biome-VRAM, mess-konditional) · R3-STAB-02 (bulk input-fire Guards).

---

## Tasks

### [R3-STAB-01] current_scene-Guard für timer/expire-getriebene Zone/Passive-Spawns (SceneHelper) · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/weapons/mikrowelle_zone.gd:78` (+ `pager_bombe_projectile.gd:124`, `usb_granate_projectile.gd:117,128`, `biohazard_zone.gd:32`, `passives/passive_gebaeudemanagement.gd:48`, `weapons/spreadsheet_weapon.gd:208` Orbiter)
**Problem/Ursache**: R2-STAB-02 hob den Guard nur für `enemies/**` aus. Diese **input-unabhängigen** (timer/expire/collision-getriebenen) Spawns rufen roh `get_tree().current_scene.add_child()` → Crash, wenn sie genau in den 1-Frame-`change_scene_to_packed`-Swap fallen (Null-Fenster R2-bestätigt). Inkonsistenz belegt: `tacker_turret.gd:127`, `kabel_peitsche_weapon.gd:110`, `screen_fx.gd:38` sind bereits geguardet.
**Umsetzung**: 1. `EnemyBase.spawn_into_scene` → generischen `SceneHelper.spawn_into_scene(tree, node) -> bool` hochziehen (gleiche Logik). 2. Alle gelisteten timer/expire-Sites umstellen. 3. Bei `false` nur den **einzelnen** Spawn (`node.queue_free()` + return), nicht die Logik abbrechen. 4. Guard vor `global_position`/`configure()`.
**Akzeptanzkriterium (messbar)**: Zone/Trap im Transition-Frame → kein `add_child on null`-Crash; 20 min Mischspiel mit erzwungenen Wechseln crashfrei.
**Verifikation**: Repro „Szenenwechsel-Crash" (Mikrowelle/Pager kurz vor Arena-Advance werfen); Log sauber.
**Rollback**: Guards rein additiv entfernbar.
**Low-End-Relevanz**: hoch (HDD-Wechsel = größeres Race-Fenster).
**PMTool-Task-ID**: `17d264a9-4811-4508-b26c-327598b231c9`

### [R3-STAB-03] MetaProgression._booked_run_ids beim run_started zurückstutzen · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/core/meta_progression.gd:463`
**Problem/Ursache**: `_booked_run_ids[run_id] = true` ohne `clear()`; `run_id` monoton/Session → Dict wächst über Session-Runs (wenige KB, niedrige Prio).
**Umsetzung**: Bei `EventBus.run_started` das Dict auf den aktuellen `run_id` stutzen (Guard schützt nur **einen** Result-Screen).
**Akzeptanzkriterium (messbar)**: `_booked_run_ids.size() <= 1` über viele Runs.
**Verifikation**: Memory-Monitor / Dict-Größe über mehrere Runs.
**Rollback**: `clear`-Zeile entfernen.
**Low-End-Relevanz**: gering.
**PMTool-Task-ID**: `bd26377e-500b-4544-a163-a76f11bc39b0`

### [R3-PERF-01] Gegner-/Boss-Projektile auf Projectile.acquire()-Pool umstellen · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/enemies/ai_behaviors/ranged_attack.gd:44` (+ `states/enemy_attack_ranged.gd`, `states/enemy_attack_stationary.gd`, Boss-Spawn-Fns)
**Problem/Ursache**: Der PERF-204-Pool (`acquire`/`release_to_pool`, `USE_PROJECTILE_POOL=true`) wird **nur** von Spieler-Waffen genutzt; **kein** Gegner ruft `acquire()` (grep=0), 28 rohe `instantiate()`. Boss-Bullet-Hell churnt Heap + deferred Tree-Mutation pro Schuss.
**Umsetzung**: 1. **Vorprüfen**: `enemy_projectile.tscn`-Script ist `Projectile`/Subklasse. 2. `projectile_scene.instantiate()` → `Projectile.acquire(projectile_scene)` an den shared States + Boss-Fns. 3. Despawn nutzt `release_to_pool()` automatisch (sobald `_pool_scene_path` gesetzt; `clear_pool()` bei Run-Ende existiert). 4. Boss-Sonder-Setup **nach** `acquire()`/vor `launch()` belassen.
**Akzeptanzkriterium (messbar)**: stabiler `OBJECT_COUNT` in Boss-Bullet-Hell; keine `queue_free`-Spikes im Frame-Time-Graph bei Gegner-Dauerbeschuss.
**Verifikation**: ProfilingProbe `OBJECT_COUNT` + `max_frame_ms` (Server-/CEO-Boss) vor/nach.
**Rollback**: `USE_PROJECTILE_POOL` bzw. Call-Sites einzeln zurück.
**Low-End-Relevanz**: hoch. **Risiko**: `acquire()` resettet aggressiv — pro Call-Site Sonder-Setup prüfen.
**PMTool-Task-ID**: `ec3e2633-14af-4daf-8b8e-e844d85ef720`

### [R3-PERF-02] spreadsheet_weapon._process: Per-Frame Dict/Array-Allokationen eliminieren · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/weapons/spreadsheet_weapon.gd:107` (`_read_stats_snapshot` Z.116 Dict; `_tick_contact` `expired` Z.237 + `hitboxes` Z.246)
**Problem/Ursache**: ~3 Heap-Allokationen pro Frame über die ganze Run-Dauer (dauerhaft equippte Waffe via `kosta_data.tres`).
**Umsetzung**: 1. Snapshot-Dict → gecachte Member-Felder (atk_speed/aoe_scale/… direkt aus `st`). 2. `expired`/`hitboxes` als Member-Arrays mit `clear()` statt `new`. 3. `hitboxes` nur bei Orbiter-Änderung (in `_sync_orbiters`) neu befüllen.
**Akzeptanzkriterium (messbar)**: keine Per-Frame-Allocs mehr (Profiler GDScript-Memory); Logik identisch.
**Verifikation**: Frame-Time-Varianz mit equippter Waffe.
**Rollback**: trivial (Member→lokal).
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: `5e78a10b-cb32-4b6b-9c61-0b5778b740d1`

### [R3-PERF-03] presentation_weapon._process: CollisionShape-Radius + Glow-Scale cachen · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/weapons/presentation_weapon.gd:92` (Z.93 radius, Z.97 scale)
**Problem/Ursache**: PhysicsServer-Shape-Write + Scale-Write jeden Frame, obwohl nur von `st.aoe_size_scale` abhängig (ändert sich nur bei Upgrade).
**Umsetzung**: `_last_radius` cachen, `shape.radius`/`_glow_sprite.scale` nur bei `is_equal_approx`-Abweichung setzen. Pulse/Rotation bleiben per-Frame.
**Akzeptanzkriterium (messbar)**: kein Shape-Write/Frame (Profiler Physics 2D).
**Verifikation**: Frame-Time mit equippter Dauer-Präsentations-Waffe.
**Rollback**: Cache entfernen.
**Low-End-Relevanz**: gering.
**PMTool-Task-ID**: `cd22ab93-e397-4f77-91cb-6dd851c97bda`

### [R3-LOAD-01] Office-Arena: nicht 23 MP3s synchron laden · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/main.gd:182` (+ `scripts/core/music_manager.gd:64` `use_global_fallback` / `:53` `_load_streams_from_paths`)
**Problem/Ursache**: Office `_setup_music()` ruft unbedingt `use_global_fallback()`; da `arena_tracks` leer ist (kein `_apply_biome_data` wie bei WaveArenaMain) → sync `load()` von 19 Arena + 4 Boss MP3 (~90 MB komplette MP3-Bytes) in einem Frame. Großer Hitch beim häufigsten Run-Start.
**Umsetzung**: **Variante A (bevorzugt)**: Office-Tracks aus `buero.tres` setzen (wie `arena_main.gd:226`) → lädt nur ~6 Tracks + korrekter Office-Soundtrack. **Variante B**: `use_global_fallback()` threaded/lazy (nur aktuellen Track sofort, Rest beim Wechsel — vgl. `_ensure_global_streams`).
**Akzeptanzkriterium (messbar)**: kein mehrere-100ms-Hitch beim Office-Enter (ProfilingProbe `max_frame_ms` im `_ready`-Frame).
**Verifikation**: Frame-Spike Character-Select → `main.tscn`.
**Rollback**: `use_global_fallback()` zurück.
**Low-End-Relevanz**: hoch. **Risiko**: Variante A ändert den Office-Musik-Mix (mit Design abklären); Variante B risikoarm.
**PMTool-Task-ID**: `bda8ef7d-a21c-4606-8c82-77ad5e67b6da`

### [R3-LOAD-02] board_member_construct_boss: load() → preload-Const (Konsistenz) · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/board_member_construct_boss.gd:117`
**Problem/Ursache**: Einziger Boss mit `load()` statt `preload()` beim Divide. `ceo_arena_main.gd:42` preloadt dieselbe Scene bereits → Cache-Hit (Hitch schwach) — reiner Konsistenz-/Robustheits-Cleanup, garantiert keinen Kalt-Load falls der Arena-Preload je wegfällt.
**Umsetzung**: `const _CLONE_SCENE := preload("res://scenes/enemies/03_ceo/board_member_construct_boss.tscn")` am Kopf; Z.117 → `_CLONE_SCENE.instantiate()`.
**Akzeptanzkriterium (messbar)**: kein `load()` im Divide-Pfad (grep); kein Spike (ohnehin gecacht).
**Verifikation**: Code-Review + Divide-Repro Boss 2 CEO-Arena.
**Rollback**: trivial.
**Low-End-Relevanz**: gering.
**PMTool-Task-ID**: `455996c5-5173-4bf9-bc4b-3beb530b2649`

### [R3-LOW-01] Entity-Density-Scale in WaveArenaMain._spawn_enemy verdrahten · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `scripts/rooms/wave_arena_main.gd:278-285`
**Problem/Ursache**: Der R2-LOW-04 Density-Scale ist nur in `arena_main.gd:363` verdrahtet (Nicht-Gameplay-Scene). **Alle 8 spielbaren Biome** `extends WaveArenaMain`; `_spawn_enemy:283` nutzt `_get_max_enemies()` **roh** → der Low-End-Gegner-Cap ist im Auslieferungspfad ein **No-Op** (LOW/MED laufen mit vollem Cap 60-90). Verifiziert: `grep get_entity_density_scale scripts/rooms/` = leer.
**Umsetzung**: 1. Helper in `WaveArenaMain`: `func _scaled_cap(base: int) -> int: return maxi(1, int(round(base * (SettingsManager.get_entity_density_scale() if SettingsManager else 1.0))))`. 2. `_spawn_enemy:283` Cap = `_scaled_cap(_get_max_enemies())`. 3. Subklassen unverändert (liefern weiter die rohe base-Konstante).
**Akzeptanzkriterium (messbar)**: LOW → reduzierter `enemy_count`-Cap in `main_gym`/`main_recycling`; stabilere Frame-Time im Minute-8-Schwarm (ProfilingProbe `enemy_count` vs `frame_time`, LOW vs HIGH; vor Fix LOW==HIGH = Beleg für No-Op).
**Verifikation**: ProfilingProbe Peak-Welle, LOW vs HIGH; `EnemyQueryCache.get_enemies().size()`.
**Rollback**: Call-Site auf `_get_max_enemies()` zurück.
**Low-End-Relevanz**: hoch. **Risiko**: gering (HIGH/CUSTOM=1.0 unverändert; Spawn-Timing unberührt).
**PMTool-Task-ID**: `5ab29fb4-77a0-4f38-84e5-773957f5c55d`

### [R3-LOW-02] decoration_density an Quality-Preset koppeln (optional) · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `scripts/rooms/gym_arena_main.gd:108` (+ alle Biome-Arena-Setups)
**Problem/Ursache**: `deco.decoration_density` ist pro Biome hartkodiert (0.85-1.0), kein Preset-Bezug; kein Low-End-Hebel für die Deko-Grundlast (Nodes/Draw-Calls/Setup-Hitch).
**Umsetzung**: Beim Setzen von `deco.decoration_density` einen milden Preset-Faktor multiplizieren (LOW 0.7-0.85), konservativ/nur LOW. Niedrigere Prio als der Gegner-Cap (Facette von R3-LOW-01).
**Akzeptanzkriterium (messbar)**: `get_decoration_stats().active_decorations` LOW < HIGH; Setup-Hitch geringer.
**Verifikation**: Deko-Count + Draw-Calls nach Raum-Setup, LOW vs HIGH.
**Rollback**: Faktor entfernen.
**Low-End-Relevanz**: gering. **Risiko**: spürbar leerere Räume auf LOW → konservativ.
**PMTool-Task-ID**: `bd3ff92e-cc37-459a-9ba8-385ff71d7206`

### [R3-REN-01] (measure-gated) Per-Biome-VRAM-Audit großer Sheets, selektiv mode=2 · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `assets/**/*.png.import` (682× `compress/mode=0`; repräsentativ `assets/biomes/03_ceo/enemies/trash/ceo_enemies2.png.import` 2048²=16 MB)
**Problem/Ursache**: Viele aktive Sheets liegen lossless als RGBA8 im VRAM. **Aber**: R2-REN-05 hat blanket-Kompression bereits **NO-ACTION'd** (Pixel-Art-DXT-Artefakte). Das ~673 MB-Aggregat ist die **Gesamtsumme** — **nicht** gleichzeitig im VRAM (per-Biome-Subset lädt). `mipmaps=false` ist bei nearest-Pixel-Art korrekt.
**Umsetzung**: 1. **ZUERST** per-Biome `MEMORY_TEXTURE` messen (echter Peak, nicht Aggregat). 2. **Nur falls Druck**: selektiv **ausschließlich** große weiche/opake Texturen (Fog/Smoke/Hintergrund-artig) auf `compress/mode=2` umstellen, wo Block-Kompression unsichtbar ist. 3. **Nicht** pauschal die 682 Sheets; `process/size_limit` ist für `hframes`/`vframes`-Sheets **unsicher** (Frame-Grid bricht). 4. Pro Asset visuell verifizieren.
**Akzeptanzkriterium (messbar)**: reduzierter Per-Biome-VRAM-Peak ohne sichtbare Artefakte — **mess-konditional**: ohne gemessenen Druck Task als „nicht nötig" schließen.
**Verifikation**: `MEMORY_TEXTURE` vor/nach Re-Import, pro Biome + visueller Check.
**Rollback**: `.import` zurück + re-import.
**Low-End-Relevanz**: hoch. **Risiko**: ETC2/ASTC bricht Pixel-Art-Kanten — strikt per-Asset, mess-gated.
**PMTool-Task-ID**: `dd4b1230-db0f-4900-86a5-ccd8284b5d05`

### [R3-STAB-02] (bulk) Restliche input-getriebene weapon-fire current_scene.add_child guarden · Achse: stability · Phase: 3 · Aufwand: L
**Datei(en)**: `scripts/weapons/powerpoint_weapon.gd:45` (+ ~25 Fire-Sites: `spreadsheet_weapon.gd:346,371,399`, `ping_weapon`, `aktenkoffer_weapon`, `fallakte_weapon`, `kettensaege_weapon`, `papier_shuriken_weapon`, `locher_weapon`/`locher_shotgun_weapon`, `mainframe_stab_weapon`, `meeting_protokoll_weapon` u.a.)
**Problem/Ursache**: Gleiche `current_scene`-null-Crash-Klasse wie R3-STAB-01, aber **input-gebunden** → nur im exakten Transition-Frame **beim Feuern** erreichbar (geringere Reachability). Konsistenz-/Vollständigkeits-Fix.
**Umsetzung**: Nach R3-STAB-01 (SceneHelper existiert) alle Fire-Sites mechanisch auf `SceneHelper.spawn_into_scene` umstellen; Reihenfolge Guard vor `global_position`/`launch` prüfen.
**Akzeptanzkriterium (messbar)**: Headless-Suite grün + kein `null add_child` beim Feuern während `change_scene_to_packed`.
**Verifikation**: Headless-Suite + manueller Smoke (Feuern während Szenenwechsel).
**Rollback**: je Datei git-diff.
**Low-End-Relevanz**: mittel. **Risiko**: mittel (viele mechanische Edits).
**PMTool-Task-ID**: `84529767-6d78-4b92-bd50-38893ff31634`

---

## Verworfene/abgelehnte Vorschläge (mit Begründung)
- **GPU-01 blanket-Kompression der 682 Sheets**: **abgewertet → mess-konditional/per-Asset** (*R3-REN-01*).
  Das ~673MB-Aggregat ist nicht der gleichzeitige VRAM-Peak (per-Biome-Subset); R2-REN-05 hat blanket-mode=2
  für Pixel-Art bereits wegen DXT-Kanten-Artefakten NO-ACTION'd. `size_limit` bricht Frame-Grids.
- **board_member-Hitch als high**: **abgewertet → low** (*R3-LOAD-02*). `ceo_arena_main.gd:42` preloadt die
  Scene bereits → `load()` ist Cache-Hit, kein echter Hitch; bleibt als Konsistenz-Cleanup.
- **Tile-Floor sync-loads** (`server_room_floor.gd:89` 16×, outpost/fleshtek/recycling je 9×): kleine Bytes,
  einmal pro Arena, unter `buero.tres`-Schwelle → **kein Task** (Konsistenz-Schönheitsfehler).
- **Minion/Drone/Blob-Scenes ungepoolt**: niedrige Spawn-Frequenz, außerhalb PERF-204-Scope → **kein Task**.
- **enemy_suicide:36 / patch_tuesday:102,112** (nur Death-Handler), **enemy_looter:53** (per `SEARCH_INTERVAL=0.5s`
  gedrosselt), **arena_bootstrap:170** (by-design dokumentiert): bereits in Recon abgeklärt → **nicht gemeldet**.

## Anhang — Roh-Findings je Agent (gekürzt)
Vollständig in `./.audit/2026-06-04/panel_findings_r3.json`. **12 Roh-Findings** (CPU 2 · GPU 1 · MEM 2 ·
STAB 3 · LOAD 2 · LOWEND 2) → nach Adversarial-Review **11 Tasks** (7 bestätigt, 4 modifiziert/abgewertet).
Als sauber/verboten verifiziert (keine Findings): keine Light2D/Shadows; nur 4 `screen_texture`-Shader;
Autoload-Container bounded; Signal-connect→disconnect sauber; NaN-/Timer-Callback-Guards vorhanden.
**Wichtigster Befund: R3-LOW-01** — der R2-LOW-04 Low-End-Hebel greift im ausgelieferten Spiel nicht.

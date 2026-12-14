# MMC — Performance- & Stabilitäts-Plan — 2026-06-04 (Delta-Audit Runde 2)

> **Delta-Audit.** Runde 1 (2026-06-03, 20 Tasks: PERF-201..207, STAB-101..103, RENDER-301..306,
> LOAD-401..404) ist vollständig in `main`. Dieser Plan adressiert **ausschließlich NEUE/verbliebene**
> Befunde im Post-Fix-Code. Verifizierter Projektpfad: `meat-machine-cycle/` im Worktree.
> Roh-Findings: `./.audit/2026-06-04/panel_findings.json` · Hotspot-Karte: `./.audit/2026-06-04/hotspots.md`

## TL;DR
**Haupt-Ursachen je Achse (neu/verbliebend):**
- **Speed**: Render-Pfad auf Low-End nicht abgesichert — `renderer/rendering_method` (Desktop) fehlt als Basis-Key (nur `.mobile` gesetzt), keine Render-Scale-Option, Default-Preset = HIGH ohne HW-Auto-Detect. Glow-Mip-Pyramide (7 Stufen) + HDR-2D-Framebuffer (RGBA16F) sind die teuersten GPU-Posten.
- **Smoothness**: Per-Frame-Allokationen außerhalb der Hot-Loops, die Runde 1 nicht traf — HUD-Timer-String/Frame, `BugReporter` alloziert pro EventBus-Emission (ungate-ter Release-Autoload), `TackerTurret` umgeht `PlayerQueryCache`. Sync-`load()`-Hitches beim Klon-/Boss-Spawn und Charakter-Auswahl-Screen.
- **Stability**: Der in Runde 1 neu eingeführte **threaded Szenenwechsel** öffnet ein Fenster, in dem `get_tree().current_scene == null` ist — **51 ungeguardete `current_scene.add_child`-Stellen** (Projektile, Boss-Spawns) crashen, wenn ein Attack-Tick genau in diesen Frame fällt. Save-Thread-pro-Save in `MetaProgression`.

**Größte Quick Wins (S-Aufwand, hoher Effekt):**
1. `current_scene`-Null-Guard in `projectile.gd` (Crash-Klasse, hot path) — *R2-STAB-01*
2. `BugReporter` im Release gaten (Per-Frame-GC-Churn weg) — *R2-PERF-03*
3. HUD-Timer nur bei Sekundenwechsel updaten (98% String-Allocs/Frame weg) — *R2-PERF-02*
4. Glow-Mip-Stufen reduzieren (−1..3 ms GPU/Frame iGPU) — *R2-REN-01*
5. Desktop-`rendering_method` explizit setzen (Compatibility auf iGPU statt Forward+) — *R2-LOW-02*

**Erwartete Gesamtwirkung**: Eliminierung einer ganzen Crash-Klasse (Szenenwechsel × Spawn-Race); messbar glattere Frame-Times durch Wegfall der Per-Frame-Allokationen; deutlich niedrigere GPU-Last und sinnvolle Low-End-Defaults auf iGPU.

## Diagnose-Zusammenfassung
6 Experten-Agenten lieferten **38 belegte Findings** (jeweils gelesene Datei:Zeile). Nach Deduplizierung
und Adversarial-Review (Phase 3) bleiben **26 konsolidierte Tasks** (PMTool-IDs: `./.audit/2026-06-04/pmtool_task_ids.json`; Epic `9d3dc9e1-eb81-4c33-a748-d6fed2e17da7`).

**Konsens / Dissens aus der Debatte:**
- **Threaded Szenenwechsel als Crash-Quelle (bestätigt, high):** Der Stability-Agent fand das `current_scene`-Null-Race; Cross-Check ergab **51 Call-Sites** in ~29 Boss/Enemy-Files. Beleg: `projectile.gd:250` guardet den unmittelbar folgenden `spawn_on_impact`-Branch korrekt (`if spawn_parent:` + `is_instance_valid`-Lambda), die Impact-VFX-Zeile direkt darüber aber nicht — eindeutige Inkonsistenz, kein Halluzinations-Risiko.
- **`enemy_base._find_player` (LOAD-410) — Finding modifiziert/abgewertet:** Verifiziert via Lesen: `_find_player()` läuft am Spawn (Z.86) und aus `_get_target()` (Z.388) **nur bei `not is_instance_valid(target)`**, nicht per-Frame. `target` wird gecacht. Das ist **by-design** (Runde 1 scopte `PlayerQueryCache` explizit auf *Nicht-EnemyBase-Caller*). → optional, niedrigste Priorität, nur bei gemessenem Retarget-Burst.
- **`hdr_2d` global abschalten (verworfen) vs. strikt koppeln (bestätigt):** GPU-Agent zeigte RGBA16F-Kosten; Low-End-Agent zeigte, dass der Glow den HDR-Threshold (1.4) braucht. Naives globales `hdr_2d=false` würde den Glow stumm brechen → **verworfen**. Stattdessen: `hdr_2d` strikt an Glow/Postprocess-State koppeln + Default-Preset senken (*R2-REN-03*, *R2-LOW-01*).
- **Entity-Density-Skalierung (LOWEND-04) — bestätigt, aber konservativ:** Speed-Gewinn unstrittig (86 Gegner → ~50 auf LOW), aber Gameplay-Feel-Risiko. Projektleitlinie „Vibe > Mechanik" stützt eine moderate Reduktion; Verdikt: nur an LOW koppeln, konservativer Faktor, messen.
- **`StatusEffectData.duplicate()` pro Tick (MEM-03) — bestätigt, konditional:** Wiederverwendung einer geteilten Instanz nur sicher, wenn `StatusEffectComponent.apply_*` die Resource intern kopiert statt mutiert — vor Umsetzung prüfen (im Task vermerkt).
- **TackerTurret (CPU-01 ≡ MEM-02):** Zwei unabhängige Agenten, identische Datei:Zeile → hohe Konfidenz, dedupliziert.

**Cross-Achsen-Check (Speed darf Stabilität nicht verschlechtern):** Die Stabilitäts-Tasks (Phase 1) sind additive Null-Guards/Thread-Hardening ohne Verhaltensänderung im Normalfall. Die Render-/Low-End-Tasks sind opt-out (Presets) und brechen keine Stabilität. Einzige Vorsicht: *R2-STAB-02* (zentraler Spawn-Helper) darf bei `null`-Scene nur den **einzelnen Attack-Tick** abbrechen, nicht die AI — im Task als Akzeptanzkriterium fixiert.

## Mess-Baseline (PFLICHT vor Umsetzung)
**Werkzeug ist vorhanden:** `ProfilingProbe` (Autoload, `scripts/core/profiling_probe.gd`) — Opt-in CSV-Sampler,
**F9-Toggle im Debug-Build**, loggt sekündlich FPS / Frame-Zeit / Node- & Object-Count / Draw-Calls +
`weapon_fired`/`enemy_killed`-Raten nach `user://profiling/`. Ergänzend Godot-Monitore
(`RENDER_TOTAL_DRAW_CALLS_IN_FRAME`, `MEMORY_TEXTURE`, `OBJECT_COUNT`, `Physics 2D/Active Objects`).

**Wie gemessen wird:**
1. Debug-Build starten, F9 → Baseline-CSV je Repro-Szenario aufnehmen (vor jedem Fix).
2. Nach dem Fix dasselbe Szenario, CSV vergleichen (Mittel-FPS, `max_frame_ms`, `peak_nodes`, Draw-Calls).
3. Für Stabilität: Repro-Schritt ausführen, Crash/Error im Log prüfen; danach N min spielen.

**Repro-Szenarien für die gemeldeten Probleme:**
- **Stutter**: Late-Game-Schwarm (Minute 8+, MAX_ENEMIES nahe 86) mit hoher Feuerrate (Tacker/Heftmaschine + Mainframe-Stab-Build) → Frame-Time-Spikes & `peak_nodes`.
- **Szenenwechsel-Crash**: Bei Dauerfeuer / aktivem Boss-Attack das Portal/den Arena-Exit auslösen (threaded Wechsel im selben Frame wie ein `add_child`).
- **Menü-Hitch**: Hauptmenü → Charakter-Auswahl öffnen (sync Sheet-Load + BBox-Scan).
- **Low-End-Start**: Erststart ohne `settings.cfg` (Default-Preset-Verhalten) auf iGPU-Referenz.

**Ziel-Metriken:** ≥ 60 FPS auf Referenz-Low-End (iGPU, 4 Kerne, 8 GB, HDD) im Standard-Gameplay;
Frame-Time-Spikes < 33 ms (kein sichtbarer Hitch) bei Szenenwechsel & Klon-/Boss-Spawn;
**0 Crashes** in 30 min gemischter Spielzeit inkl. 10 Szenenwechseln unter Last; `peak_nodes`/`OBJECT_COUNT`
über 3 aufeinanderfolgende Runs **nicht steigend** (kein Leak).

> **Zuerst zu verifizieren (Mess-Gate vor R2-LOW-02):** Zur Laufzeit `RenderingServer.get_rendering_method()`
> / Adapter-API auf der Desktop-Zielhardware prüfen — bestätigt, ob der Desktop-Export trotz Feature-Tag
> tatsächlich auf Forward+ läuft. Erst dann den Basis-Key setzen.

## Umsetzungs-Phasen

### Phase 1 — Stabilität first (keine Crashes)
R2-STAB-01 · R2-STAB-02 · R2-STAB-03 · R2-STAB-05 — und die schnellen Hot-Path-Perf-/GC-Quick-Wins,
die als Stabilitäts-/Jitter-Verbesserung mitlaufen: R2-PERF-02 · R2-PERF-03.

### Phase 2 — Quick-Win-Performance (Caching, Pooling, Allokationen)
R2-PERF-01 · R2-PERF-05 · R2-PERF-06 · R2-STAB-04 · R2-STAB-06 · R2-LOAD-01 · R2-LOAD-02 · R2-LOAD-03.

### Phase 3 — Rendering & Low-End-Skalierung
R2-REN-01 · R2-REN-02 · R2-REN-03 · R2-REN-05 · R2-LOW-01 · R2-LOW-02 · R2-LOW-03 · R2-LOW-04 · R2-LOW-05.

### Phase 4 — Politur / Niedrigprio
R2-PERF-04 · R2-PERF-07 · R2-REN-04.

---

## Tasks

### [R2-STAB-01] Impact-VFX-Spawn gegen null `current_scene` absichern · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/weapons/projectile.gd:250`
**Problem/Ursache**: `_spawn_impact()` ruft `get_tree().current_scene.add_child(vfx)` ohne Null-Prüfung. Der threaded Szenenwechsel (Runde 1) erzeugt einen Frame, in dem `current_scene == null` ist; ein im selben Frame einschlagendes Projektil crasht. Der unmittelbar folgende `spawn_on_impact`-Branch guardet bereits korrekt — diese Zeile nicht.
**Umsetzung**: 1. `var root := get_tree().current_scene`. 2. `if root == null: vfx.release_to_pool() (bzw. queue_free) ; return`. 3. `root.add_child(vfx)`. 4. Gleiches Guard-Muster wie der `spawn_parent`-Branch darunter.
**Akzeptanzkriterium (messbar)**: Bei Dauerfeuer Arena-Exit auslösen → kein Crash/Error im Log; 15 min hohe Feuerrate + häufige Wechsel ohne Crash.
**Verifikation**: Repro-Szenario „Szenenwechsel-Crash"; Log sauber.
**Rollback**: Guard-Zeilen entfernen (rein additiv).
**Low-End-Relevanz**: hoch (HDD-Wechsel dauern länger → größeres Race-Fenster).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-STAB-02] Zentraler Spawn-Helper + `current_scene`-Guard für alle Boss/Enemy-`add_child` · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/enemies/enemy_base.gd` (neuer Helper) + 51 Call-Sites `current_scene.add_child` in `scripts/enemies/**` (u.a. `chef_biologin_boss.gd:141`, `mainframe_cluster_boss.gd`, `pl_aktenvernichter_boss.gd`, `board_member_construct_boss.gd:120`, `fleischwolf_ki.gd`, `states/enemy_attack_ranged.gd`, `ai_behaviors/ranged_attack.gd`)
**Problem/Ursache**: Flächendeckend `get_tree().current_scene.add_child(...)` ohne Null-Guard; bei threaded Szenenwechsel crasht ein im Transition-Frame feuernder Attack-/Divide-Tick. (Schließt STAB-204 ein.)
**Umsetzung**: 1. In `enemy_base` (oder einem Spawn-Util) `func spawn_into_scene(node: Node) -> bool` — prüft `current_scene`, sonst `node.queue_free()` + `return false`. 2. Alle Call-Sites umstellen (`grep 'current_scene.add_child' scripts/enemies`). 3. Bei `false` den **einzelnen** Attack/Spawn abbrechen — **nicht** die AI/State-Machine.
**Akzeptanzkriterium (messbar)**: Boss bei aktivem Attack-Tick + Phase-Split sofort weiterwechseln → kein Crash; 20 min Boss-Runs mit erzwungenen Wechseln crashfrei; Bosse verhalten sich sonst unverändert.
**Verifikation**: Repro „Szenenwechsel-Crash" an mehreren Bossen (CEO-Divide, Server-Bosse).
**Rollback**: Helper bleibt, Call-Sites einzeln zurückdrehbar (git-diff je Datei).
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-STAB-03] gy_mirror_clone: `get_parent()`-Guard + Klon-Szene preloaden · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/enemies/gy_mirror_clone.gd:23,28`
**Problem/Ursache**: `_on_died()` (a) lädt die Klon-Szene synchron via `load()` (Hitch, dedup CPU-06/MEM-04/LOAD-407) und (b) ruft `get_parent().add_child(c)` ohne Null-Guard — stirbt der Spiegel beim Run-Teardown, ist der Parent gelöst → Crash. Basisklasse `enemy_base._on_died` guardet, dieser Override nicht.
**Umsetzung**: 1. `const _CLONE_SCENE := preload("res://scenes/enemies/08_gym/gy_mirror_clone.tscn")`. 2. `var parent := get_parent(); if parent == null: return`. 3. Schleife über `parent.add_child(_CLONE_SCENE.instantiate())`.
**Akzeptanzkriterium (messbar)**: Im Gym (08_gym) bei lebenden Mirror-Gegnern Arena-Exit/Quit → kein Crash; kein Frame-Spike beim ersten Klon-Tod (ProfilingProbe `max_frame_ms`).
**Verifikation**: Repro Gym-Teardown + Klon-Tod.
**Rollback**: `load()` + ungeguardeten Pfad wiederherstellen.
**Low-End-Relevanz**: hoch (HDD-Load-Hitch + Teardown-Race).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-STAB-04] TackerTurret-Death-Partikel: `is_instance_valid`-Guard + Pooling · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/weapons/tacker_turret.gd:200,213`
**Problem/Ursache**: Death-Partikel werden via `get_tree().create_timer(0.6).timeout.connect(p.queue_free)` freigegeben — feuert der Timer nach Szenen-Teardown, läuft `queue_free` auf eine freed instance (Error). Zudem pro Tod ein frisches `CPUParticles2D` (dedup MEM-05), obwohl Runde 1 Impact-VFX poolte.
**Umsetzung**: 1. `timeout.connect(func(): if is_instance_valid(p): p.queue_free())`. 2. Prüfen ob der PERF-205-Impact-VFX-Pool wiederverwendbar ist; sonst kleiner statischer Pool.
**Akzeptanzkriterium (messbar)**: Turret-Tod kurz vor Arena-Wechsel → kein „freed instance"-Error in 10 min Turret-Spiel; `peak_nodes` bei wiederholtem Turret-Tod stabil.
**Verifikation**: Repro Turret-Tod + sofortiger Wechsel.
**Rollback**: Lambda/Pool zurückbauen.
**Low-End-Relevanz**: gering.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-STAB-05] MetaProgression: Save-Thread-pro-Save → WorkerThreadPool / Join-Sicherheit · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/core/meta_progression.gd:718`
**Problem/Ursache**: `_do_save_immediate()` startet bei jedem force/exit-Save ein neues `Thread.new()` nach blockierendem `_flush_save_thread()` (Main-Thread-Stall) und riskiert Thread-Leak/Warning bei abruptem Free ohne `wait_to_finish`. Force-Saves umgehen das Coalescing.
**Umsetzung**: 1. Save-IO über `WorkerThreadPool.add_task` (kein manuelles join) **oder** einen persistenten Save-Thread + Queue. 2. Force-Saves durchs Coalescing leiten (nur `_exit_tree` synchron). 3. In `NOTIFICATION_PREDELETE`/`_exit_tree` Thread garantiert joinen.
**Akzeptanzkriterium (messbar)**: Run-Ende mit mehreren gleichzeitigen Unlocks → kein Frame-Spike, keine Thread-Warning im Log; Save-Round-Trip (`.save`/`.bak`) verlustfrei.
**Verifikation**: Repro Multi-Unlock-Run-Ende; Save-Datei-Vergleich.
**Rollback**: Auf `Thread.new()`-Variante zurück.
**Low-End-Relevanz**: mittel (HDD: Save-IO langsamer → längerer Main-Thread-Stall).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-STAB-06] Threaded Texture-Loader: `load_threaded`-Status auswerten · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/rooms/arena_room_decorator.gd:228`
**Problem/Ursache**: `_load_textures_threaded()` ruft `load_threaded_get` ohne Status-/Fehlerprüfung; bei FAILED/INVALID_RESOURCE Engine-Error + kein Fallback. Blockiert zudem synchron pro Pfad.
**Umsetzung**: 1. Rückgabe von `load_threaded_request` prüfen (≠OK → sync Fallback + `DebugLogger.warn`). 2. `load_threaded_get_status` auswerten, FAILED/INVALID überspringen. 3. Null-Einträge konsequent filtern.
**Akzeptanzkriterium (messbar)**: Decorator mit absichtlich falschem Pfad → Warn statt Engine-Error, Raum startet sauber.
**Verifikation**: Repro fehlerhafter Asset-Pfad.
**Rollback**: Status-Checks entfernen.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-01] TackerTurret: `PlayerQueryCache` statt Per-Frame-Group-Walk · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/weapons/tacker_turret.gd:102-103`
**Problem/Ursache**: `_clamp_to_leash()` läuft jeden `_process`-Frame und macht `get_tree().get_nodes_in_group("player")` (Walk + Array-Alloc) statt `PlayerQueryCache` — Regression zur PERF-201-Strategie, multipliziert über bis zu MAX_TURRETS+. (CPU-01 ≡ MEM-02.)
**Umsetzung**: 1. `PlayerQueryCache.get_player()` nutzen, **oder** Owner-Player einmal in `setup()`/`_ready()` cachen (wie `intern_minion._owner_player`) und nur bei `!is_instance_valid` neu auflösen.
**Akzeptanzkriterium (messbar)**: Keine `get_nodes_in_group`-Aufrufe pro Turret/Frame mehr (Profiler-Sampling); Frame-Time bei 3 Turrets unverändert/besser.
**Verifikation**: Heftmaschinen-Build, ProfilingProbe Frame-Time + Walk-Rate.
**Rollback**: Auf `get_nodes_in_group` zurück.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-02] HUD-Timer: nur bei Sekundenwechsel updaten + Label-Node cachen · Achse: smoothness · Phase: 1 · Aufwand: S
**Datei(en)**: `hud/MMCHud.gd:318,333`
**Problem/Ursache**: `arena_main._process` ruft jeden Frame `set_elapsed_ms` → `_fmt_time` (String- + Format-Array-Alloc) + `get_node("VB/V")`-Traversal, obwohl die Anzeige nur Sekunden-Auflösung hat → ~59/60 Updates/s identisch & verschwendet.
**Umsetzung**: 1. Vorigen Sekundenwert cachen, nur bei `int(ms/1000)`-Wechsel updaten. 2. Label-Node `@onready` cachen statt `get_node`/Frame. 3. Gleiches für `set_next_boss_ms`/`_fmt_time` (Z.333).
**Akzeptanzkriterium (messbar)**: HUD-String-Allocs von 60/s → 1/s (Godot `Memory/Static`/`Object Count`); Anzeige visuell identisch.
**Verifikation**: ProfilingProbe Frame-Time mit/ohne Sekunden-Gate im Arena-Run.
**Rollback**: Gate/Cache entfernen.
**Low-End-Relevanz**: hoch (GC-Jitter trifft schwache CPU stärker).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-03] BugReporter im Release gaten + Alloc vor Coalescing vermeiden · Achse: smoothness · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/core/bug_reporter.gd:69` (+ Autoload `project.godot:46`)
**Problem/Ursache**: `BugReporter` ist ungate-ter Autoload (anders als `EventTracer`/`BugFetcher` mit Debug-Gate), verbindet ALLE EventBus-Signale; `_rec2/_rec3` allozieren `[a,b]` pro Emission **vor** der Coalescing-Prüfung → Per-Frame-Heap-Churn im Release bei `enemy_killed`/`weapon_fired`.
**Umsetzung**: 1. `_enabled := OS.is_debug_build() or OS.has_feature("qa")`; im Release `_connect_event_bus()` überspringen. 2. Falls Release-Tracing nötig: Coalescing-Prüfung vor die Array-Allokation ziehen; hochfrequente Signale nur als `sig_id`+count speichern.
**Akzeptanzkriterium (messbar)**: Kein Per-Frame-Heap-Alloc im Release; `OBJECT_COUNT`/Frame-Time-Varianz über 3 Kampf-Runs stabil.
**Verifikation**: ProfilingProbe `frame_ms`-Varianz + `OBJECT_COUNT`, mit/ohne Gate.
**Rollback**: Gate entfernen.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-04] arena_main: HUD typisiert casten statt `has_method()`/Frame · Achse: speed · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/arena_main.gd:318`
**Problem/Ursache**: `_process` prüft jeden Frame ~4× `_hud.has_method("…")` per StringName-Lookup, obwohl der HUD-Typ konstant `MMCHud` ist.
**Umsetzung**: 1. `_hud` als `MMCHud` typisieren. 2. Direktaufrufe ohne `has_method`. 3. `has_method` nur einmal beim Setup, falls Typ-Unsicherheit.
**Akzeptanzkriterium (messbar)**: Keine `has_method`-Calls/Frame (Profiler); Frame-Time minimal besser.
**Verifikation**: Profiler-Funktion-Sampling auf `Object.has_method`.
**Rollback**: Casts zurück.
**Low-End-Relevanz**: mittel. **Hinweis**: Micro-Optimierung (~0.02–0.05 ms) — Konsistenz-Cleanup, niedrigste Priorität.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-05] HoverNameProbe: Query drosseln + Param/Array wiederverwenden · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/systems/hover_name_probe.gd:86`
**Problem/Ursache**: Bei aktivem `show_asset_names_on_hover` jeden Frame ein `intersect_point`-Query (bis 32 Treffer) + `PhysicsPointQueryParameters2D.new()` + Array-Alloc, via `PROCESS_MODE_ALWAYS` auch pausiert. (Opt-in → medium.)
**Umsetzung**: 1. `PhysicsPointQueryParameters2D` einmal als Member, nur `.position`/Frame setzen. 2. Query nur bei Mausbewegung oder ~10–20 Hz drosseln. 3. `entities`-Array als Member `clear()`en.
**Akzeptanzkriterium (messbar)**: Bei aktivem Setting kein Per-Frame-Query/Alloc mehr (`Physics 2D/Active Objects`); Frame-Time stabil mit Cursor im Pulk.
**Verifikation**: ProfilingProbe mit Hover-Setting an, Cursor in Gegner-Pulk.
**Rollback**: Auf Per-Frame-Query zurück.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-06] AktenDaemon: doppelten Group-Walk halbieren + Aura-StatusEffect wiederverwenden · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/akten_daemon_ally.gd:257,284,324`
**Problem/Ursache**: (a) `_update_target` walkt `akten_daemon`-Gruppe zweimal pro Retarget (CPU-05/MEM-06, O(n²) über Daemons). (b) `_aura_damage_tick` ruft pro überlappendem Gegner pro Tick `_SLOWED_DATA.duplicate()` (MEM-03) → RefCounted-Churn.
**Umsetzung**: 1. Gruppe einmal in `_update_target` holen, an `_is_designated_roamer(daemons)` durchreichen. 2. **Vorprüfen**, ob `StatusEffectComponent.apply_*` die Resource intern kopiert; falls ja, eine vorkonfigurierte `_slowed_template` (einmal `duplicate()` im `_ready`, `duration=SLOW_DURATION`) wiederverwenden statt pro Gegner/Tick.
**Akzeptanzkriterium (messbar)**: Halbierte Walks/Retarget; `OBJECT_COUNT` pro Aura-Tick stabil bei dichtem Spawn.
**Verifikation**: ProfilingProbe `object_count`/Frame-Time mit Mainframe-Stab-Build + vielen Daemons.
**Rollback**: Auf doppelten Walk + `duplicate()`/Tick zurück.
**Low-End-Relevanz**: mittel. **Risiko**: geteilte StatusEffect-Instanz nur sicher wenn nicht mutiert (Schritt 2 zwingend prüfen).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-PERF-07] (optional/measure) EnemyBase-Retarget auf PlayerQueryCache · Achse: smoothness · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/enemies/enemy_base.gd:117`
**Problem/Ursache**: `_find_player()` walkt `get_nodes_in_group("player")` — **NICHT per-Frame** (nur Spawn + Retarget bei `!is_instance_valid(target)`), `target` ist gecacht. **By-design** (Runde 1 scopte PlayerQueryCache auf Nicht-EnemyBase). Nur relevant, falls ein Retarget-**Burst** (viele Gegner gleichzeitig nach Spieler-Reset/Respawn) als Spike messbar ist.
**Umsetzung**: NUR falls Spike gemessen: `target = PlayerQueryCache.get_player()`; Reset-Reihenfolge prüfen (Cache muss Player im selben Frame kennen; `is_instance_valid`-Guards fangen 1-Frame-Null ab).
**Akzeptanzkriterium (messbar)**: Kein Walk-Burst-Spike bei Spieler-Respawn/Run-Reset (ProfilingProbe); ohne gemessenen Spike → Task schließen als „by-design, nicht nötig".
**Verifikation**: ProfilingProbe Frame-Time bei Reset/Respawn.
**Rollback**: Auf `get_nodes_in_group` zurück.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-REN-01] WorldEnvironment-Glow: Mip-Stufen reduzieren · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `hud/mmc_environment.tres:11`
**Problem/Ursache**: Glow nutzt volle 7-Stufen-Mip-Pyramide über den 2404×1315-Viewport — teuerster 2D-Postprocess in Compatibility; nur die oberen Stufen tragen zum weichen Halo bei.
**Umsetzung**: 1. Im Medium-Preset Glow auf 4–5 aktive Stufen (1,2,3 = 0.0) reduzieren bzw. nur 4–6 nutzen. 2. Low-Preset hält Glow via `set_world_env_enabled(false)` aus (bereits korrekt).
**Akzeptanzkriterium (messbar)**: −1 bis −3 ms GPU/Frame iGPU im Gameplay; Glow-Look akzeptabel.
**Verifikation**: ProfilingProbe Frame-Time + `RENDER_TOTAL_DRAW_CALLS_IN_FRAME` mit/ohne reduzierte Levels.
**Rollback**: `.tres` Glow-Levels zurücksetzen (git).
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-REN-02] Contrast-Overlay an Postprocess-Master koppeln · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `hud/mmc_fx_overlay.gd:143`
**Problem/Ursache**: `MMC_contrast` ist ein zweiter Fullscreen-`SCREEN_TEXTURE`-Pass (eigener BackBufferCopy), dessen Sichtbarkeit nur an `contrast != 1.0` hängt — nicht am Postprocess-Master. Im Low-Preset läuft er trotzdem, sobald der Slider verstellt ist.
**Umsetzung**: 1. `_sync_overlay_visibility()` erweitern: `_contrast_layer.visible = _postprocess_active() and not is_equal_approx(contrast,1.0)`. 2. Contrast-Wert als Feld halten, beim Preset-Wechsel re-evaluieren.
**Akzeptanzkriterium (messbar)**: Im Low-Preset kein Contrast-Screen-Pass (−1 BackBufferCopy, `RENDER_TOTAL_DRAW_CALLS_IN_FRAME` vor/nach Slider).
**Verifikation**: Draw-Calls im Low-Preset bei Slider-Bewegung.
**Rollback**: Sichtbarkeits-Logik zurück. **Hinweis**: Kontrast-Slider wirkt im Low-Preset dann nicht — dokumentieren (konsistent mit „Effekte aus").
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-REN-03] hdr_2d strikt an Glow/Postprocess koppeln + Viewport-Konsistenz · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `project.godot:160` (`viewport/hdr_2d=true`), `scripts/core/settings_manager.gd:357`
**Problem/Ursache**: `hdr_2d=true` erzwingt RGBA16F-Framebuffer (doppelte Bandbreite); einziger Nutzer ist der Glow-HDR-Threshold (1.4). `_apply_hdr_2d()` setzt zudem ein ProjectSetting, das für bestehende Viewports wirkungslos ist (nur `RenderingServer.viewport_set_use_hdr_2d` greift live, nur auf aktuellen Viewport) → Inkonsistenz nach Szenenwechsel. **(Globales `hdr_2d=false` wurde verworfen — bräche den Glow.)**
**Umsetzung**: 1. `hdr_2d` zwingend an Glow/Postprocess-State koppeln (aus, wenn Postprocess/Glow aus). 2. Beim Szenenwechsel `_apply_hdr_2d()` auf den dann aktiven Root-Viewport re-applizieren (z.B. `tree_changed` / Loader-Callback). 3. `ProjectSettings.set_setting`-Pfad nur für Persistenz/Restart belassen, Kommentar „kein Live-Apply".
**Akzeptanzkriterium (messbar)**: Nach Low-Preset + Szenenwechsel RGBA8 statt RGBA16F (VRAM/`MEMORY_TEXTURE`); Glow bei HIGH unverändert sichtbar.
**Verifikation**: ProfilingProbe Frame-Time + VRAM mit hdr_2d an/aus auf iGPU.
**Rollback**: Kopplung entfernen.
**Low-End-Relevanz**: hoch. **Risiko**: HDR-Modulate-Labels bloomen nur noch bei aktivem Glow — gewollt.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-REN-04] Colorblind- in Contrast-Pass integrieren (Screen-Pass sparen) · Achse: speed · Phase: 4 · Aufwand: M
**Datei(en)**: `shaders/MMC_CRT_overlay.gdshader:11`, `shaders/MMC_contrast.gdshader`, `shaders/colorblind.gdshader`
**Problem/Ursache**: Vier Shader nutzen `hint_screen_texture`. Worst-Case (Postprocess + Contrast-Slider + Colorblind) = 3 separate Fullscreen-Layer/BackBufferCopies über 2404×1315.
**Umsetzung**: 1. Colorblind-Matrix in den Contrast-Shader integrieren (beide reine Farb-Transforms) → ein gemeinsamer Pass. 2. Optional CRT-Color-Grade dazu (Scanlines/RGB-Split bleiben separat wegen UV-Verzerrung). Transform-Reihenfolge erhalten.
**Akzeptanzkriterium (messbar)**: −1..−2 BackBufferCopy im kombinierten Worst-Case (`RENDER_TOTAL_DRAW_CALLS_IN_FRAME`); Farbergebnis identisch.
**Verifikation**: Draw-Calls + Frame-Time mit Colorblind+Contrast aktiv.
**Rollback**: Shader-Merge zurück (git).
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-REN-05] Große In-Play-VFX-Texturen komprimieren · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `assets/vfx/nebel1.png.import` (+ ähnliche große VFX/Sheets, z.B. `assets/weapons/aktendaemonattack.png.import`)
**Problem/Ursache**: RENDER-304 komprimierte nur Level-Backgrounds. Große aktiv genutzte Texturen bleiben `compress/mode=0` (lossless, unkomprimiert in VRAM) + `mipmaps=false` → hohe Textur-Bandbreite.
**Umsetzung**: 1. Weiche VFX (nebel1) → `compress/mode=2` (VRAM, Block-Kompression unsichtbar bei Fog) + Mipmaps. 2. Pixel-Art-Sheets bei nearest-Filter **nicht** zu DXT zwingen (Kanten-Artefakte) — prüfen ob Lossless nötig oder Lossy-WebP (mode=1) reicht. **Pro Asset bewerten.**
**Akzeptanzkriterium (messbar)**: Reduzierter VRAM-Footprint je Asset (`VIDEO_MEM_USED`/`MEMORY_TEXTURE` vor/nach Re-Import); keine sichtbaren Artefakte.
**Verifikation**: Godot-Monitor VRAM + visueller Check.
**Rollback**: `.import` zurücksetzen + re-import.
**Low-End-Relevanz**: mittel.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOW-01] Hardware-Auto-Detect + konservativer Default-Preset beim Erststart · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `scripts/core/settings_manager.gd:63,409` (+ First-Run-Hook `main.gd:138`)
**Problem/Ursache**: Default-Preset = `Quality.HIGH` (unlimited FPS, hdr_2d + Postprocess + Glow an), kein Auto-Detect. Low-End-HW bekommt beim Erststart den teuersten Pfad. (GPU-04 ≡ LOWEND-01.)
**Umsetzung**: 1. Beim First-Run (kein `settings.cfg`, `runs_completed==0`): `RenderingServer.get_video_adapter_name()` (bereits in `bug_reporter.gd` genutzt → Helper extrahieren) + `OS.get_processor_count()` prüfen → integrierte GPU (Intel/UHD/„Radeon Graphics") oder ≤4 Kerne ⇒ LOW vorbelegen, sonst MEDIUM. 2. Nur setzen wenn noch keine Config existiert; danach User-Wahl respektieren. 3. Default-Preset generell auf MEDIUM senken (max_fps=60 statt unlimited).
**Akzeptanzkriterium (messbar)**: Erststart auf iGPU-Referenz → gekapptes/MEDIUM-Profil (ProfilingProbe FPS) ohne manuelle Eingriffe; High-End unverändert wählbar.
**Verifikation**: Erststart ohne `settings.cfg` auf Referenz-iGPU.
**Rollback**: Default auf HIGH + Auto-Detect entfernen.
**Low-End-Relevanz**: hoch. **Risiko**: Heuristik konservativ (eher MEDIUM als LOW erzwingen).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOW-02] Desktop `renderer/rendering_method` explizit auf gl_compatibility · Achse: speed · Phase: 3 · Aufwand: S
**Datei(en)**: `project.godot` `[rendering]`
**Problem/Ursache**: Nur `renderer/rendering_method.mobile="gl_compatibility"` gesetzt; der Basis-Key `renderer/rendering_method` fehlt → Desktop-Export fällt potenziell auf Engine-Default Forward+ zurück. RENDER-301 griffe dann nur mobil, nicht auf iGPU-Desktop.
**Umsetzung**: **ZUERST messen** (`RenderingServer.get_rendering_method()` auf Zielhardware). Falls Forward+: `renderer/rendering_method="gl_compatibility"` als Basis-Key ergänzen (oder per-Platform `.windows`/`.linuxbsd`); Shader (CRT/Glow/frosted_glass) auf Compatibility neu validieren.
**Akzeptanzkriterium (messbar)**: `bug_reporter`-Snapshot/Runtime zeigt `gl_compatibility` auf Desktop-Referenz; niedrigerer Treiber/VRAM-Overhead.
**Verifikation**: Runtime-Renderer-Abfrage vor/nach.
**Rollback**: Basis-Key entfernen.
**Low-End-Relevanz**: hoch. **Hinweis**: Mess-Gate — wenn der Feature-Tag bereits Compatibility erzwingt, Task als „nicht nötig" schließen.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOW-03] Render-Scale / interne Auflösungs-Option · Achse: speed · Phase: 3 · Aufwand: L
**Datei(en)**: `project.godot:54`, `scripts/core/settings_manager.gd`, `options/MMCOptions.gd` (Video-Tab)
**Problem/Ursache**: Fullscreen + `stretch/mode=canvas_items`, aber keine Render-Scale-Option. Auf fillrate-limitierter iGPU ist das der größte Hebel — der Spieler kann ihn nicht ziehen.
**Umsetzung**: 1. `_render_scale: float` (0.75/1.0) in SettingsManager + get/set. 2. Für 2D-canvas_items über ein internes Render-Target (SubViewport) bzw. verkleinerte Viewport-Size + canvas_items-Hochskalierung umsetzen (`scaling_3d_scale` ist 3D-only). 3. Dropdown im Video-Tab, in LOW auf 0.75 bündeln.
**Akzeptanzkriterium (messbar)**: render_scale 0.75 → spürbarer FPS-Gewinn bei 1080p Fullscreen auf iGPU (ProfilingProbe FPS 1.0 vs 0.75).
**Verifikation**: FPS-Probe iGPU.
**Rollback**: Option/Viewport-Pfad entfernen.
**Low-End-Relevanz**: hoch. **Risiko**: Pixel-Art bei non-integer-Scale unscharf → ganzzahlige Scales oder eigener Upscale-Pass.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOW-04] Entity-Dichte-Skalierung über Quality-Preset · Achse: smoothness · Phase: 3 · Aufwand: M
**Datei(en)**: `scripts/arena_main.gd:34` (`MAX_ENEMIES=86`, `ENDLESS_MAX_ENEMIES=90`, `MAX_XP_GEMS=80`)
**Problem/Ursache**: Teuerste Gameplay-Last (gleichzeitige Gegner = N×`_process`/`_physics_process` + Draw-Calls + Kollisionspaare) ist hartkodiert, nicht über Preset reduzierbar. Low-Preset adressiert nur Render-Effekte.
**Umsetzung**: 1. `SettingsManager.get_entity_density_scale()` aus Preset (LOW=0.8, MED=0.9, HIGH=1.0 — **konservativ**). 2. `arena_main` Caps damit multiplizieren (gerundet). 3. Wave-/Boss-Logik mit reduzierter Dichte gegenchecken (Vibe > Mechanik).
**Akzeptanzkriterium (messbar)**: LOW → reduzierter `enemy_count`-Cap; stabilere Frame-Time im Minute-8-Schwarm auf 4-Kern-Referenz (ProfilingProbe `enemy_count` vs `frame_time`, LOW vs HIGH).
**Verifikation**: ProfilingProbe Schwarm-Szenario.
**Rollback**: Caps auf Konstanten zurück.
**Low-End-Relevanz**: hoch. **Risiko**: Spielgefühl — nur an LOW koppeln, konservativ.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOW-05] VFX-Alpha-Slider gated Spawning, nicht nur Opacity · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `scripts/weapons/megaphon_weapon.gd:66`, `scripts/enemies/akten_daemon_ally.gd` (+ weitere `get_vfx_alpha()`-Nutzer)
**Problem/Ursache**: `vfx_alpha` wird nur als `modulate:a` verwendet — Effekte werden transparenter, aber voll gerendert. Auf iGPU keine Fillrate-Entlastung; Spieler glaubt VFX zu reduzieren, zahlt aber dieselben Kosten.
**Umsetzung**: 1. Schwelle: `vfx_alpha <= 0.05` → Effekt-Node gar nicht spawnen (early return). 2. Optional separates „VFX-Detail"-Setting (Anzahl/Lebensdauer transienter VFX), an Preset gekoppelt. 3. Bei `vfx_alpha==0` Impact-VFX-Pool-Spawns überspringen.
**Akzeptanzkriterium (messbar)**: `vfx_alpha=0` → messbar weniger Fragment-Last/Frame-Time bei dichtem Beschuss (ProfilingProbe 1.0 vs 0.0).
**Verifikation**: ProfilingProbe Beschuss-Szenario.
**Rollback**: Auf reine Alpha-Multiplikation zurück.
**Low-End-Relevanz**: hoch. **Risiko**: Treffer-Klarheit bei stark reduzierten VFX prüfen.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOAD-01] Character-Select: BBox offline + Spritesheets threaded vorladen · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/ui/character_select_new_controller.gd:147`
**Problem/Ursache**: `_ready()` lädt pro Charakter Spritesheet + Card sync via `load()` und ruft `_compute_content_bbox()` → `sheet.get_image()` (VRAM→RAM-Download) + verschachtelte `get_pixel()`-Schleife über jeden Frame jedes Sheets — alles blockierend beim Screen-Öffnen.
**Umsetzung**: 1. BBox offline berechnen und in `CharacterData` (.tres) als `Rect2i` persistieren → `get_pixel`-Scan aus der Laufzeit entfernen. 2. Sheet-/Card-Texturen via `load_threaded_request` beim Verlassen des Hauptmenüs (oder beim Hover) vorladen, im `_ready` nur aus Cache holen. 3. Fallback: `get_image()`-Scan in `WorkerThreadPool`-Task.
**Akzeptanzkriterium (messbar)**: Kein mehrere-100ms-Hitch beim Öffnen der Charakter-Auswahl (ProfilingProbe `max_frame_ms`/Frame-Delta).
**Verifikation**: Frame-Time-Spike beim Wechsel ins Character-Select.
**Rollback**: Laufzeit-Scan + sync `load` zurück. **Risiko**: BBox-Werte müssen mit Sheets übereinstimmen (Pipeline-Schritt).
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOAD-02] Menü-BG-Texturen komprimieren + preloaden · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `assets/ui/char_select_bg.png.import`, `assets/ui/biome_select_bg.png.import`; Ladestellen `biome_select_controller.gd:226`, `character_select_new_controller.gd:214`
**Problem/Ursache**: Beide ~1,5 MB BGs sind `compress/mode=0` + `mipmaps=false` und werden sync via `load()` beim UI-Aufbau geholt.
**Umsetzung**: 1. `.import`: `compress/mode=2` + `mipmaps/generate=true`. 2. Texturen als `const … := preload(...)` binden statt `load()` im Aufbau.
**Akzeptanzkriterium (messbar)**: Geringerer Menü-VRAM (`MEMORY_TEXTURE`) + kein Disk-Load-Hitch beim Menü-Aufbau.
**Verifikation**: VRAM-Monitor / Menü-Startup-Zeit.
**Rollback**: `.import` zurück + re-import. **Hinweis**: BG hinter Dim-Overlay (alpha 0.35) → Block-Artefakte unkritisch.
**Low-End-Relevanz**: hoch.
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

### [R2-LOAD-03] Telemetry-Autoload im Release gaten · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/core/telemetry.gd:56`
**Problem/Ursache**: `_enabled` hart `true`; `_ready()` legt im Boot ein Verzeichnis an, öffnet eine Session-Datei und schreibt — ohne Build-Guard. Telemetrie-IO läuft auch im Release des Spielers (Boot-Kosten, dauerhafte Disk-Writes, Disk-voll-/Permission-Risiko).
**Umsetzung**: 1. `_enabled = OS.is_debug_build() or OS.has_feature("qa")` (wie `BugFetcher` via `OS.has_feature("editor")`). 2. `make_dir`/File-Open hinter dieses Gate. 3. Optional ProjectSettings-Flag `telemetry/enabled`, im Export false.
**Akzeptanzkriterium (messbar)**: Kein Telemetrie-Boot-IO/Disk-Write im Release; Startup-Zeit (Autoload-Init) geringer.
**Verifikation**: Disk-IO-Monitor + Autoload-Init-Zeit im Release-Build.
**Rollback**: Gate entfernen. **Hinweis**: Falls QA-Telemetrie aus Release nötig → expliziter Opt-in-Pfad statt Hart-aus.
**Low-End-Relevanz**: mittel (HDD: Boot-IO + Writes teurer).
**PMTool-Task-ID**: siehe `./.audit/2026-06-04/pmtool_task_ids.json` (Titel-Präfix `[<ID>]`, Epic `9d3dc9e1`)

---

## Verworfene/abgelehnte Vorschläge (mit Begründung)
- **Globales `viewport/hdr_2d=false`** (naive Lesart von GPU-03): **verworfen** — der WorldEnvironment-Glow nutzt `glow_hdr_threshold=1.4`; ohne HDR-Headroom kann kein Pixel >1.0 sein, der Glow bräche stumm. Ersetzt durch strikte Kopplung (*R2-REN-03*).
- **LOAD-410 (EnemyBase-Retarget pauschal auf PlayerQueryCache)**: **abgewertet → optional** (*R2-PERF-07*). Verifiziert: `_find_player()` läuft nicht per-Frame (Target gecacht, Re-Walk nur bei Invalidierung), Runde 1 scopte PlayerQueryCache bewusst auf Nicht-EnemyBase. Nur bei gemessenem Retarget-Burst sinnvoll.
- **R2-PERF-04 (`has_method`)**: nicht verworfen, aber bewusst auf Phase 4 / niedrigste Prio — Micro-Effekt (~0.02–0.05 ms), reiner Konsistenz-Cleanup.

## Anhang — Roh-Findings je Agent (gekürzt)
Vollständig in `./.audit/2026-06-04/panel_findings.json`. Verteilung: **38 Findings** →
CPU 6 · GPU 7 · MEM 6 · STAB 7 · LOAD 6 · LOWEND 6.
Achsen (Roh): Speed ~14 · Smoothness ~14 · Stability ~10.
Nach Dedup/Debatte: **26 konsolidierte Tasks** (bestätigt, 2 modifiziert, 1 verworfen).
Dedup-Cluster: TackerTurret (CPU-01≡MEM-02), gy_mirror_clone (CPU-06≡MEM-04≡LOAD-407≡STAB-201),
AktenDaemon (CPU-05≡MEM-06 + MEM-03), Default-Preset (GPU-04≡LOWEND-01),
hdr_2d/Glow (GPU-01/03/06 + LOWEND-06), board_member (STAB-204≡LOAD-408), Turret-Death (STAB-205≡MEM-05).

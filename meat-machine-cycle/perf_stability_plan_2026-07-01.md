# MMC -- Performance- & Stabilitaets-Plan -- 2026-07-01 (Delta-Audit Runde 4)

## TL;DR

**Top-3-Ursachen Speed (CPU):** (1) Multi-Boss-HUD-Update ohne Dirty-Check (`R4-CPU-01`, jedes Render-Frame bei ≥2 Bossen), (2) Printer-Jam-Boss-Projektilsalven ohne Pooling in der teuersten Phase (`LOWEND-R4-05`), (3) verstreute Call-Sites, die `PlayerQueryCache` umgehen (`R4-CPU-03`, architektonische Konsistenz statt Hard-Win).

**Top-3-Ursachen Smoothness (Ruckler/GPU/Ladehitches):** (1) Drei unkomprimierte 4K-Menü-Loop-Sheets im VRAM (`GPU-01`, ~95MB statt ~24MB), (2) projektweite Textur-Import-Policy ohne VRAM-Kompression bei 855/861 Assets (`GPU-02`), (3) Upgrade-Resource-Pool wird pro Arena-Load und pro Koop-Peer redundant alloziert (`GC-02`).

**Top-3-Ursachen Stability:** (1) `RunManager.bosses_killed` zählt durch Signal-Reihenfolge (`boss_died` vor `enemy_killed`) strukturell falsch (`SWARM-Followup`), (2) `CoopLobbyController` disconnected Autoload-Signale nie — Leak-Pfad bei jedem Lobby-Besuch (`GC-01`), (3) Koop-Client-Quality-Preset hat keinen Einfluss auf Entity-Dichte — schwache Peers bekommen die Gegnerlast des Hosts aufgezwungen (`LOWEND-R4-01`).

**Größte Quick Wins (S-Aufwand, hoher Hebel):** `GPU-01` (3 Zeilen .import-Änderung, ~70MB VRAM gespart), `GC-01` (1 Standardfunktion nach etabliertem Muster), `GPU-05` (preload statt load, eliminiert Boss-Phasenwechsel-Hitch), `STAB4-04` (Jürgen-Falle wirkungslos bei Multi-Segment-Gegnern), `SWARM-Followup` (zentraler Boss-Kill-Counter, betrifft Balance/Reward-Formel).

**Erwartete Gesamtwirkung:** Kein einzelner Fund ist ein harter Crash-Blocker; das Bild ist "viele kleine, echte Lecks/Ineffizienzen ohne dominanten Single-Point-of-Failure". Größter spürbarer Effekt für Spieler: GPU-01+GPU-02 (Menü-Flüssigkeit auf iGPU), LOWEND-R4-01/02 (Koop-Fairness auf schwacher Hardware), SWARM-Followup (korrekte Boss-Kill-Reward-Zählung). Reines Politur-/Tech-Debt-Volumen (Phase 4) ist diesmal ungewöhnlich groß — mehrere Findings wurden in der Debatte von "Perf-Fix" auf "Cosmetic/Konsistenz ohne Messwert" heruntergestuft.

---

## Diagnose-Zusammenfassung

Das Multi-Agenten-Panel (CPU/GPU/Speicher/Stabilität/Ladezeit/Low-End-Spezialist) hat 27 neue Findings (R4-CPU-01..05, GPU-01..05, GC-01..05, STAB4-01..05, LOAD4-01..05, LOWEND-R4-01..05) plus 5 Carryover-Items aus früheren Runden (SWARM-ARCH-02/06, SWARM-PERF-01, SWARM-UX-06, SWARM-Followup, PERF-003) debattiert. Ein Finding (Koop-Load-Cache-Erweiterung) wurde **verworfen** — Godots eingebauter `ResourceLoader`-Cache widerlegt den behaupteten Performance-Nutzen empirisch (Live-Test: Cache-Hit bereits ~450x schneller als Reload, zusätzlicher Dictionary-Cache spart nur ~750ns/Aufruf).

**Konsens:** Die Debatte hat durchgängig gegen reflexhaftes "Fix wie vorgeschlagen" gearbeitet — von 27 neuen Findings wurden **20 modifiziert** (Root Cause korrekt, aber Fix-Vorschlag zu riskant, zu grob, oder Priorisierung falsch justiert) und nur **7 unverändert bestätigt**. Wiederkehrendes Muster: mehrere Findings verwechselten reine Kosmetik-Konsistenz (Politur) mit echten Perf-/Stability-Problemen und wurden auf Phase 4 zurückgestuft (`GC-04`, `GC-05`, `STAB4-01/02`, `LOAD4-03/05`, `SWARM-ARCH-06`, `PERF-003`). Ein wiederkehrender Dissens-Typ: vorgeschlagene Fixes, die Signal-basiertes/reaktives Caching einführen wollten (`R4-CPU-01`, `STAB4-01`), wurden zugunsten von reinem Wert-Signatur-Polling modifiziert, weil die Codebasis wegen Boss-Mitose/Split-Klonen bereits bewusst gegen fragile Signal-Lifecycles entschieden hat.

**Wichtiges PMTool-Hygiene-Signal:** Von den geprüften Carryover-Items aus früheren Audit-Runden stellten sich **11 bereits als anderweitig gefixt oder obsolet** heraus (`PERF-08`, `STAB-8`, `PERF-4`, `PERF-03`, `PERF-04`, `PERF-05`, `PERF-06`, `PERF-10`, `PERF-11`, `PERF-12`, `PERF-15`, plus der CEO-Mech-Phase-3-Bug und zwei R2-Findings zu PlayerQueryCache/Telemetry-Gating). Das PMTool-Backlog trägt also spürbaren Karteileichen-Anteil — offene Tickets sollten vor jeder neuen Audit-Runde gegen den aktuellen Code-Stand re-verifiziert werden, bevor sie erneut in die Planung wandern. Empfehlung: die 11 zugehörigen PMTool-Tasks schließen (siehe Abschnitt "Carryover bereits anderweitig erledigt").

---

## Mess-Baseline (PFLICHT vor Umsetzung)

Vor Umsetzung von Phase 2/3-Tasks mit "mess-konditional"-Charakter (insbesondere `SWARM-PERF-01`) folgende Baseline erheben:

1. **Godot-Profiler (Debugger > Profiler > Script Functions + Monitors)** während:
   - Multi-Boss-Encounter (HR-Tribunal-Kampf oder Printer-Jam nach Split) — Zeit in `MMCHud._update_multi_boss()`/`_process()` (Baseline für `R4-CPU-01`).
   - 80-90-Gegner-Welle (Endless-Cap) — Physics-Zeit-Anteil isolieren (Baseline für `SWARM-PERF-01`; `profiling_probe.gd` muss dafür zuerst um `Performance.TIME_PHYSICS_PROCESS`-Sampling erweitert werden, siehe Task `SWARM-PERF-01`).
2. **Godot 'Video Memory'-Monitor** auf Hauptmenü/Char-Select/Biome-Select-Screens vor/nach `GPU-01`-Reimport (Baseline für GPU-Tasks).
3. **Frame-Time-Graph** beim Öffnen des Post-Biome-Screens und beim Scrap-Shop-Tab-Wechsel (Baseline für `LOAD4-01`/`LOAD4-02`).
4. **Repro-Szenarien:**
   - Koop-Session mit 2+ Peers, Client setzt LOW-Preset → `EnemyQueryCache.get_enemies().size()` loggen (Baseline für `LOWEND-R4-01`).
   - 5x hintereinander mit falschem Room-Code joinen → `CoopManager.lobby_changed.get_connections().size()` prüfen (Baseline für `GC-01`).
   - Boss-Kampf über 60s+ ziehen (1 Time-Scaling-Tick) → `boss_hp_changed`-Payload loggen (Baseline für `STAB4-01`/`STAB4-02`).

**Ziel-Metriken:** Keine neue Regression in bestehenden Suiten (`tests/ceo_boss`, `tests/cloud_bosses`, `tests/boss_spec_fixes`, `features`, `coop`, `meta_unlocks`); Frame-Time-Spikes in den o.g. Szenarien nach Fix messbar reduziert oder auf 0 zusätzliche ms.

---

## Umsetzungs-Phasen

### Phase 1 -- Stabilitaet first (keine Crashes)
1. `GC-01` — CoopLobbyController Signal-Leak (S, hoher Impact, triviales Muster)
2. `STAB4-03` — SignalingClient.clear_room() haengender Await-Guard (S)
3. `STAB4-04` — JurgenTrap._trigger fragiler Hurtbox-Lookup (S)
4. `SWARM-Followup` — RunManager.bosses_killed zentraler Signal-Fix (M, Reward-Formel-relevant)

### Phase 2 -- Quick-Win-Performance (Pooling, Caching, Tick-Raten)
1. `GPU-01` — 3 Menü-Loop-Sheets VRAM-Kompression (S, hoher GPU-Impact)
2. `GPU-05` — Screen-Invert-Shader preload statt load (S, eliminiert Boss-Phasenwechsel-Hitch)
3. `GPU-03` — Geteiltes ShaderMaterial für Enemy-Schatten (S, hoher Impact bei Wellen)
4. `LOWEND-R4-01` — Koop-Client-Preset beeinflusst Entity-Dichte (M, hohe Low-End-Fairness-Relevanz)
5. `LOWEND-R4-02` — Boss-Minion-Spawns respektieren Population-Cap (S, hohe Low-End-Relevanz)
6. `LOWEND-R4-05` — Printer-Jam-Projektil-Pooling (S)
7. `LOWEND-R4-03` — Boss-VFX-Alpha-Skalierung statt Draw-Skip (S)
8. `GC-02` — Upgrade-Resource-Pool-Cache vereinheitlichen (M, kleiner aber sauberer Gewinn)
9. `GC-03` — WebRTCTransport._conns Referenzzyklus-Fix (S)
10. `LOAD4-01` — Post-Biome-Waffenname ohne Szenen-Instanziierung (S)
11. `LOAD4-02` — Scrap-Shop Icon-Cache (S)
12. `R4-CPU-01` — MMCHud Multi-Boss Dirty-Check (S)
13. `R4-CPU-02` — CharacterController Input-RPC Dirty-Check + Keepalive (S, mit Koop-Smoke-Test)
14. `R4-CPU-03` — PlayerQueryCache Call-Site-Migration (S, architektonische Konsistenz)
15. `R4-CPU-04` — CoopManager Timer-Node statt await create_timer (S/M, deckt zusätzliches Stale-Timeout-Race ab)
16. `STAB4-05` — CoopManager Run-State-Sync current_scene-Guard (S)
17. `SWARM-PERF-01` — Enemy-Enemy-Kollision (mess-konditional, L falls nötig)

### Phase 3 -- Rendering & Low-End-Skalierung
1. `GPU-02` — Projektweite Textur-Import-Policy (M, Tranchen-Rollout)
2. `GPU-04` — Cloud-Floor Bevel-Shader Sobel-Reduktion (M)
3. `SWARM-UX-06` — HD-Hybrid-Stilentscheidung dokumentieren (S, Option A verworfen)

### Phase 4 -- Lade-/Startup-Optimierung & Politur
1. `R4-CPU-05` — Boss-Decoration-Overlap (nur nach Messung >1ms/Frame)
2. `STAB4-01` — Time-Scaling health_changed (Boss-only-Gate, Ein-Frame-Kosmetik)
3. `STAB4-02` — die_ago_boss HP-Prozentanzeige-Drift (Live-Summe statt Cache)
4. `GC-04` — BossLinkAura Line2D-Rebuild (trivial, max. 3 Objekte)
5. `GC-05` — SignalingClient HTTPRequest-Cleanup (abgespeckt, nur _poll_http)
6. `LOAD4-03` — Titelbildschirm-Video-Decoder-Start verzögern (kein Threaded-Umbau)
7. `LOAD4-05` — SVG-Icons zu PNG (reine Asset-Konsistenz, kein Perf-Bezug)
8. `LOWEND-R4-04` — Boss-Tweens reduced_motion-Gate
9. `SWARM-ARCH-02` — 29 Autoloads Dokumentation
10. `SWARM-ARCH-06` — gym_/gy_-Präfix-Vereinheitlichung (kein Perf-Nutzen, Politur)
11. `PERF-003` — SFX-Tooling-Script Timeout (Dev-Tooling, kein Runtime-Bezug)

---

## Task-Format

### [GC-01] CoopLobbyController disconnected Autoload-Signale nie · Achse: smoothness/stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/ui/coop_lobby_controller.gd:22-32`
**Problem/Ursache**: `_ready()` verbindet 4 Signale des Autoloads `CoopManager` (`lobby_changed`, `connection_succeeded`, `connection_failed`, `session_ended`). Kein `_exit_tree()` trennt diese Verbindungen — im Gegensatz zum etablierten STAB-101-Muster in `boss_indicator.gd:28-35` und `upgrade_selection_controller.gd:77-90`. Jeder Lobby-Besuch (Host/Join-Fail → Zurück → erneut Lobby) hängt eine weitere tote Control-Instanz + 4 Closures dauerhaft an `CoopManager`.
**Umsetzung**: 1. `_exit_tree()` in `coop_lobby_controller.gd` ergänzen. 2. Alle 4 Connections mit `is_connected`-Guard trennen (1:1 Muster aus `boss_indicator.gd:30-35`). 3. Keine weiteren Änderungen nötig (lokale Child-Nodes `_char_dd`/`_net_toggle` sterben automatisch mit der Szene).
**Akzeptanzkriterium (messbar)**: `CoopManager.lobby_changed.get_connections().size()` bleibt nach 5x Lobby betreten/verlassen (Host-Fail-Loop) konstant statt linear zu wachsen.
**Verifikation**: Manueller Test wie oben; bestehende Coop-Smoke-Suite muss weiterhin grün bleiben.
**Rollback**: Trivial — `_exit_tree()`-Block entfernen.
**Low-End-Relevanz**: mittel (Menü-/Lobby-Pfad, kein Dauerlast-Gameplay-Pfad, aber `lobby_changed` feuert häufig bei jedem Peer-Event).

### [STAB4-03] SignalingClient.clear_room() haengender Await-Guard · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/coop/coop_manager.gd:365-374,501`, `scripts/coop/signaling_client.gd:114-122`
**Problem/Ursache**: `clear_room()` awaitet `request_completed` ohne Guard danach. `coop_manager.gd:501` ruft `clear_room()` fire-and-forget auf; verlässt der Host die Session kurz danach, wird `_signaling` (und damit die laufende Coroutine + ihr HTTPRequest-Kind) per `queue_free()` zerstört — der Await kann nie sauber resumen.
**Umsetzung**: 1. In `clear_room()` nach dem `await http.request_completed`: `is_instance_valid(self) and is_instance_valid(http)`-Guard vor jedem weiteren Zugriff. 2. Beim `err != OK`-Frühausstieg ebenfalls `is_instance_valid(http)` vor `queue_free()` prüfen. 3. Kein Umbau von `_teardown_net()`/`host_start_session()` nötig (XL-Alternative verworfen, siehe Debatte).
**Akzeptanzkriterium (messbar)**: Internet-Koop-Host startet Runde und ruft binnen <1 Frame `leave()` auf — kein "Resumed after... freed"-Fehler/Zugriffsfehler im Godot-Log.
**Verifikation**: Manueller Schnelltest wie oben; Godot-Debugger/Log-Kontrolle.
**Rollback**: Guard-Zeilen entfernen, kein Verhaltensunterschied im Erfolgsfall.
**Low-End-Relevanz**: gering (reines Async/Timing-Problem, kein Hardware-Bezug).

### [STAB4-04] JurgenTrap._trigger fragiler Hurtbox-Lookup · Achse: stability · Phase: 1 · Aufwand: S
**Datei(en)**: `scripts/passives/jurgen_trap.gd:29-43`
**Problem/Ursache**: `_trigger` sucht per `target.get_node_or_null("Hurtbox")` erneut eine Hurtbox, obwohl `area` im aufrufenden `_on_area_entered` bereits als typgeprüfte Hurtbox vorliegt. Bei abweichender Node-Struktur (Multi-Segment-Gegner/Boss-Teile) liefert der Namenslookup still `null` — Schaden/Slowed entfällt, aber die Falle wird trotzdem konsumiert (`_triggered=true`, `queue_free()`).
**Umsetzung**: 1. `_trigger(target: Node, hurtbox: Hurtbox)`-Signatur einführen. 2. `_on_area_entered` ruft `_trigger(area.get_parent(), area as Hurtbox)` auf. 3. Im Body direkt `hurtbox.receive_hit(...)` ohne erneuten `get_node_or_null`-Call; `apply_status` bleibt am `target`-Parent hängen.
**Akzeptanzkriterium (messbar)**: Jürgen-Falle gegen Gegner mit Hurtbox-Kindnode ungleich exakt "Hurtbox" (z.B. verschachtelter Boss-Teil) triggern — Schaden/Slowed kommt an statt Falle wirkungslos zu verschwinden.
**Verifikation**: Manueller Test gegen Multi-Segment-Gegner (z.B. die_ago_boss-Aktionaere).
**Rollback**: Trivial, alte Signatur wiederherstellen.
**Low-End-Relevanz**: gering (reiner Gameplay-Correctness-Fix).

### [SWARM-Followup] RunManager.bosses_killed zaehlt nicht korrekt · Achse: stability · Phase: 1 · Aufwand: M
**Datei(en)**: `scripts/main.gd:375`, `scripts/core/telemetry.gd:181-182`, `scripts/enemies/hr_tribunal_boss.gd:57-60`, `scripts/enemies/tribunal_member.gd:110-116`, `scripts/rooms/room_manager.gd:58-66`, plus 7 Arena-Scripts (`ceo_arena_main.gd:306`, `fleshtek_arena_main.gd:271`, `gym_arena_main.gd:277`, `recycling_arena_main.gd:242`, `cloud_arena_main.gd:237`, `server_room_main.gd:378`, `fleshtek_outpost_arena_main.gd:270`)
**Problem/Ursache**: `EventBus.boss_died` feuert (z.B. bei HR-Tribunal) VOR `enemy_killed`/`room_cleared`, aber der eigentliche `RunManager.bosses_killed`-Inkrement hängt in `main.gd:375` an `_on_room_cleared` — zeitlich NACH `boss_died`. `Telemetry._on_boss_died()` liest den Counter daher immer einen Schritt zu früh (0 statt N). Strukturell in allen Biomen vorhanden (7 verstreute, unkoordinierte Inkrement-Stellen statt eines zentralen Mechanismus), verifiziert per Autoload-Connect-Reihenfolge (Telemetry verbindet sich vor allen Arena-Handlern).
**Umsetzung**: 1. `RunManager` verbindet sich selbst in `_ready()` synchron mit `EventBus.boss_died` und inkrementiert dort `bosses_killed += 1` (kein Coop-Gate nötig, da `boss_died` in Koop bereits ausschließlich host-seitig feuert). 2. Alle bisherigen manuellen `RunManager.bosses_killed += 1`-Aufrufe entfernen: `main.gd:375` (Sonderfall: hängt an `room_type==BOSS`, nicht an `boss_died` — zwingend entfernen, sonst zählt Office/Biom 1 doppelt) sowie die 7 Arena-Scripts. 3. Vor jedem Entfernen prüfen, dass `boss_died` dort tatsächlich 1:1 mit dem Boss-Tod korrespondiert (z.B. `cloud_arena_main.gd` hat 3 Bosse mit je eigenem Connect — bereits 1:1). 4. Neuen Test ergänzen, der `EventBus.boss_died.emit()` direkt aufruft und prüft, dass `RunManager.bosses_killed` VOR einem simulierten Telemetry-Log bereits korrekt inkrementiert ist (Connect-Order-Invariante: `RunManager` vor `Telemetry` in `project.godot`, aktuell bereits Zeile 26 vor Zeile 38 — als Kommentar im Code festhalten).
**Akzeptanzkriterium (messbar)**: `tests/manual/repro_ceo_arena.tscn` (oder neue Suite) tötet 4 Bosse — `RunManager.bosses_killed == 4` sofort nach jedem `boss_died`-Emit, nicht erst nach `room_cleared`.
**Verifikation**: Neuer Unit-/Repro-Test + Telemetry-Log-Kontrolle (`bosses_this_run` sollte nach Fix korrekten Wert zeigen statt 0).
**Rollback**: Zentrale Connect-Zeile entfernen, alte 8 Inkrement-Stellen wiederherstellen (Git-Revert empfohlen statt manuell).
**Low-End-Relevanz**: gering (reiner Bookkeeping-Fix, kein Performance-Pfad) — aber hohe Gameplay-Relevanz (Reward-/Bonus-Formeln).

### [GPU-01] Menue-Loop-Hintergruende unkomprimiert im VRAM · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `assets/ui/menu_bg_loop_3x3.png.import:18`, `assets/ui/char_select_loop_3x3.png.import:18`, `assets/ui/biome_select_loop_3x3.png.import:18`
**Problem/Ursache**: Alle 3 animierten Menü-Hintergrund-Sheets (3840x2160, 9-Frame) sind `compress/mode=0` (Lossless), während vergleichbare BGs (`char_select_bg.png`, `biome_select_bg.png`) bereits `compress/mode=2` (VRAM-komprimiert) nutzen. `sheet_anim_background.gd` hält das komplette Sheet als AtlasTexture dauerhaft im VRAM. Quell-PNGs sind RGB ohne Alpha — erlaubt sogar BC1/S3TC (8:1) statt nur BC7 (4:1).
**Umsetzung**: 1. `compress/mode` in allen 3 `.import`-Dateien auf 2 setzen. 2. Re-Import (`--editor --quit`). 3. Visueller Vergleichstest (Foto-Content verträgt 4:1-8:1-Kompression i.d.R. ohne sichtbare Artefakte).
**Akzeptanzkriterium (messbar)**: Godot-Profiler 'Video Memory' zeigt VRAM-Reduktion von ~95MB auf ~24MB (oder besser bei BC1) für die 3 Sheets kombiniert.
**Verifikation**: Video-Memory-Monitor vor/nach auf Hauptmenü/Char-Select/Biome-Select-Screen; visueller A/B-Vergleich.
**Rollback**: `compress/mode` zurück auf 0, Re-Import.
**Low-End-Relevanz**: hoch (iGPUs mit begrenztem VRAM, spürbar beim Screen-Wechsel Hauptmenü→Char-Select→Biome-Select).

### [GPU-05] Screen-Invert-Shader per Runtime-load() statt preload · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/systems/screen_fx.gd:46,61`
**Problem/Ursache**: `invert_flash()` lädt den Shader per `load(_INVERT_SHADER_PATH)` beim ERSTEN Aufruf zur Laufzeit statt als `const preload()` — anders als alle anderen Overlay-Shader in `MMCFxOverlay`. Der Compile/Load fällt exakt in den CEO-Mech Phase-3-Einstiegsmoment (zusammen mit Freeze-Frame), einen der wichtigsten Eskalations-Beats im Kampf.
**Umsetzung**: 1. `const _INVERT_SHADER: Shader = preload("res://assets/shaders/screen_invert.gdshader")` als Modul-Konstante. 2. `load()`-Aufruf in `invert_flash()` entfernen, `_INVERT_SHADER` direkt nutzen. 3. Totes null-Fallback (Zeile 62-64) kann optional entfernt werden.
**Akzeptanzkriterium (messbar)**: Kein Frame-Time-Spike beim ersten `invert_flash()`-Aufruf pro Session (0 zusätzliche ms vs. vorher).
**Verifikation**: Godot Profiler Frame-Time beim CEO-Mech-P3-Einstieg vor/nach Fix.
**Rollback**: Trivial, `preload` zurück zu `load`.
**Low-End-Relevanz**: gering (Shader ist trivial), aber Effekt fällt in kritischsten Kampfmoment.

### [GPU-03] Pro-Enemy-Instanz eigenes ShaderMaterial fuer Schatten-Blur · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/enemy_sprite.gd:31-34`, `hover_bob_sprite.gd:43-46`, `walk_loop_sprite.gd:42-45`, `office_drone_sprite.gd:37-40`, `patch_tuesday_sprite.gd:49-52`, `hover_loop_sprite.gd:48-51`
**Problem/Ursache**: Alle 6 Enemy-Sprite-Animator-Skripte erzeugen in `_ready()` je ein NEUES `ShaderMaterial` für denselben Schatten-Shader, statt ein gecachtes Material wiederzuverwenden. `frame_uv` (einziger variierender Parameter) hängt nur von `hframes`/`vframes` ab — klassen-/typkonstant. Godots 2D-Batcher gruppiert nach Material-RID, nicht nach Uniform-Gleichheit — N separate Instanzen verhindern Batching bei dichten Wellen (20-50+ Gegner).
**Umsetzung**: 1. Statisches Dictionary/Cache pro Skript-Klasse einführen (Key = `(hframes,vframes)`-Tupel), analog zum bereits genutzten `_get_frosted_material()`-Muster in `upgrade_selection_controller.gd:183-187`. 2. `_ready()` prüft Cache zuerst, erzeugt nur bei Cache-Miss ein neues `ShaderMaterial`. 3. In allen 6 Dateien identisch umsetzen.
**Akzeptanzkriterium (messbar)**: Draw-Call-Zahl in einer 20+-Gegner-Welle sinkt messbar (Godot Debug-Monitor 'Draw Calls' vor/nach).
**Verifikation**: RenderDoc-Capture zählt Material-Bind-Wechsel vor/nach; visueller Vergleich (Schatten identisch).
**Rollback**: Cache-Dictionary entfernen, alte `ShaderMaterial.new()`-Zeile wiederherstellen.
**Low-End-Relevanz**: hoch (Compatibility-Renderer-Pfad aktiv laut `project.godot`, Batching-Overhead ist CPU-seitig, relevant bei dichten Wellen auf schwacher CPU/iGPU).

### [LOWEND-R4-01] Koop-Client-Quality-Preset hat keinen Einfluss auf Entity-Dichte · Achse: stability · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/rooms/wave_arena_main.gd:428,455-462`, `scripts/coop/coop_manager.gd` (Peer-Meta-Infrastruktur, Zeilen 194-202)
**Problem/Ursache**: `_spawn_enemy()` läuft nur host-seitig, `_scaled_cap()` liest ausschließlich `SettingsManager.get_entity_density_scale()` des lokalen (Host-)Prozesses. Ein Client mit LOW-Preset (0.8x Cap) bekommt im Koop trotzdem die volle Host-Gegnerdichte aufgezwungen — sein Preset ist wirkungslos für die größte FPS-Kostenquelle (N-Gegner-Physics/Draw-Calls).
**Umsetzung**: 1. Density-Preset-Announce nach etabliertem `_peer_meta`-Muster (`coop_manager.gd:194-202`, `_rpc_set_peer_meta`) ergänzen — Client meldet sein Preset beim Beitritt/Änderung. 2. `CoopManager` bekommt einen Helper `get_min_density_scale()`, der über alle registrierten Peers aggregiert (worst-case-Peer bestimmt Dichte). 3. `wave_arena_main._scaled_cap()` nutzt diesen Helper statt direkt `SettingsManager.get_entity_density_scale()`, wenn Koop aktiv ist.
**Akzeptanzkriterium (messbar)**: Koop-Session mit 2 Peers, Client setzt LOW-Preset — `EnemyQueryCache.get_enemies().size()` beim Host-seitigen Spawn-Cap folgt danach dem LOW-Cap (0.8x) statt dem Host-Cap.
**Verifikation**: Debug-Overlay/Log-Vergleich vor/nach; bestehende Coop-Suiten müssen grün bleiben.
**Rollback**: `_scaled_cap()` zurück auf reinen `SettingsManager`-Call, Peer-Meta-Announce-Feld kann bestehen bleiben (harmlos ungenutzt).
**Low-End-Relevanz**: hoch (direkte Koop-Fairness für schwache Peers — größte verbleibende FPS-Kostenquelle).

### [LOWEND-R4-02] Neue Boss-Minion-Spawns ignorieren Arena-Population-Cap · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/abteilungsleiter_boss.gd:177-186`, `scripts/enemies/printer_jam_boss.gd:237-252`
**Problem/Ursache**: `_spawn_underlings()`/`_spawn_patch_tuesday()` instanziieren Minions unconditional, ohne den Cap-Check aus `wave_arena_main._spawn_enemy()` zu respektieren. Auf LOW-Preset (0.8x Cap) legen beide Bosse ihre 2-3 Minions pro Intervall trotzdem nach — der Zweck des LOW-Presets wird in Boss-Fights (genau den Momenten mit der höchsten Entity-Last) ausgehebelt.
**Umsetzung**: 1. Neuer Helper `wave_arena_main.free_enemy_slots() -> int` (`cap - EnemyQueryCache.get_enemies().size()`, geclamped auf 0, Fallback 999 wenn kein Cap aktiv). 2. In `abteilungsleiter_boss._spawn_underlings()`: `count = mini(count, arena.free_enemy_slots())` vor der Spawn-Schleife, `return` bei `count <= 0`. 3. In `printer_jam_boss._spawn_patch_tuesday()`: identisches Reduce-statt-Skip in BEIDEN Zweigen (SP-Loop und Koop-RPC-Loop).
**Akzeptanzkriterium (messbar)**: Boss-Fight auf LOW-Preset mit vielen Ambient-Gegnern nahe Cap ausgelöst — `EnemyQueryCache.get_enemies().size()` nach Minion-Spawn überschreitet `_scaled_cap(MAX_ENEMIES)` nicht.
**Verifikation**: Manueller Boss-Fight-Test auf LOW-Preset; Balance-Spieletest (Minion-Druck darf nicht abrupt auf 0 fallen).
**Rollback**: `mini()`-Clamp-Zeilen entfernen.
**Low-End-Relevanz**: hoch (Boss-Fights sind Peak-Entity-Last-Momente).

### [LOWEND-R4-05] Printer-Jam-Boss Phase-3-Projektile ohne Pooling · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/printer_jam_boss.gd:24-26,183-192`
**Problem/Ursache**: `_fire_spread()` instanziiert jedes Projektil per `_PROJ_SCENE.instantiate()` statt `Projectile.acquire()` — obwohl derselbe Projektiltyp (`en1_proj_cdrom.tscn`) in `enemy_attack_stationary.gd:62` bereits gepoolt wird. Phase 3 (12 Projektile/Sekunde) erzeugt so unnötigen Allocation-/GC-Druck genau in der Boss-Phase mit der höchsten gleichzeitigen Entity-Last.
**Umsetzung**: 1. `_fire_spread()`: `var proj: Node2D = Projectile.acquire(_PROJ_SCENE)` mit Fallback `if proj == null: proj = _PROJ_SCENE.instantiate()`. 2. Danach unverändert `spawn_into_scene()` + `global_position` + `launch()`. 3. **Keine** Kopplung von `SHOT_COUNT_P3` an `get_entity_density_scale()` — das würde Boss-Balance zwischen Quality-Presets unterscheiden (Fairness-Verschlechterung), verworfen in der Debatte.
**Akzeptanzkriterium (messbar)**: Godot-Profiler 'Object Count' während Phase-3-Salven sinkt (Instanziierungsrate) vor/nach Fix.
**Verifikation**: Profiler-Vergleich Phase 3 LOW vs. HIGH-Preset (nur Object-Count, nicht Schuss-Anzahl).
**Rollback**: `Projectile.acquire()`-Zeile zurück zu `instantiate()`.
**Low-End-Relevanz**: mittel (GC-Druck in Peak-Entity-Last-Phase).

### [LOWEND-R4-03] Neue Boss-VFX ignorieren vfx_alpha/vfx_disabled() · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/printer_jam_boss.gd:272-282`, `scripts/weapons/boss_hazard_visual.gd:33-37`
**Problem/Ursache**: `_TonerVisual._draw()` und `BossHazardVisual._draw()` zeichnen immer Kreis+Kern+24-Segment-Arc unabhängig vom VFX-Alpha-Setting — 16 andere Weapon-Dateien respektieren `vfx_disabled()`/`get_vfx_alpha()` bereits, diese beiden neuen Boss-Dateien nicht. ABER: Toner-Pfütze ist eine schadensrelevante DoT-Zone (Telegraph), kein rein kosmetischer Effekt — voller Draw-Skip würde `settings_manager.gd:147`-Dokumentation widersprechen (VFX-Regler ist NICHT für Gameplay-Telegraphs gedacht).
**Umsetzung**: 1. **Kein** Draw-Skip/`vfx_disabled()`-Early-Return. 2. In `_TonerVisual._draw()`: Farben (`_TONER_COLOR`, `_TONER_CORE_COLOR`, Ring-Farbe) mit `SettingsManager.get_vfx_alpha()` multiplizieren, Ring-Alpha auf Mindestwert clampen (z.B. `max(alpha, 0.3)`), damit der Telegraph nie komplett unsichtbar wird. 3. Analog in `BossHazardVisual._draw()`.
**Akzeptanzkriterium (messbar)**: `vfx_alpha` auf 0.0 setzen — Toner-Puddle-Sättigung sinkt sichtbar, Ring bleibt als Mindest-Telegraph erkennbar (kein Draw-Call-Ersparnis-Ziel, reine Konsistenz).
**Verifikation**: Visueller Test mit `vfx_alpha=0`, Gameplay-Lesbarkeit der Schadenszone bleibt erhalten.
**Rollback**: Alpha-Multiplikation entfernen.
**Low-End-Relevanz**: gering (max. 2-3 gleichzeitige Puddles, keine relevante Fillrate-Last) — Hauptnutzen ist UX-Konsistenz, nicht Performance.

### [GC-02] Voller Upgrade-Resource-Pool redundant alloziert · Achse: smoothness · Phase: 2 · Aufwand: M
**Datei(en)**: `scripts/upgrades/upgrade_registry.gd:173-184`, `scripts/upgrades/upgrade_manager.gd:92-99`, `scripts/core/arena_bootstrap.gd:65`, `scripts/characters/character_controller.gd:193-196`, `scripts/ui/upgrade_selection_controller.gd:119-123`
**Problem/Ursache**: `build_standard_pool()`/`build_unique_pool()` erzeugen bei jedem Call 43 frische `UpgradeData.new()`-Objekte. 3 Call-Sites (nicht 5, wie ursprünglich behauptet — `upgrade_selection_controller.gd` hat bereits eigenes `_coop_pool_built`-Caching): `arena_bootstrap.gd:65` (1x/Arena-Load), `character_controller.gd:193` (1x pro Koop-Spieler, nur Host), `upgrade_selection_controller.gd:121-122` (bereits gecacht, aber separater Mechanismus). `UpgradeData` ist verifiziert nie mutiert (reine `@export`-Datenklasse, Stack-Zustand liegt separat in `UpgradeManager._stack_counts`).
**Umsetzung**: 1. `static var _standard_cache: Array[UpgradeData] = []` (und analog `_unique_cache`) direkt in `UpgradeRegistry`. 2. `build_standard_pool()`/`build_unique_pool()` befüllen den Cache beim ersten Call, geben danach die Referenz zurück (kein `.duplicate()` nötig). 3. `upgrade_selection_controller.gd` entfernt sein eigenes `_coop_pool_built`-Caching und ruft direkt `UpgradeRegistry.build_standard_pool()`/`build_unique_pool()` auf (Vereinheitlichung zweier paralleler Cache-Mechanismen).
**Akzeptanzkriterium (messbar)**: Objektallokationen sinken von ~150 auf ~43 pro 4-Spieler-Koop-Arena-Load (Godot-Profiler 'Objects in use').
**Verifikation**: Profiler-Vergleich vor/nach Biom-Wechsel im 4-Spieler-Koop; Regressionstest, dass Stack-Zählung weiterhin korrekt funktioniert (separates `_stack_counts`-Dict unberührt).
**Rollback**: `static var`-Cache entfernen, alte Build-Logik ohne Cache wiederherstellen.
**Low-End-Relevanz**: mittel (realer, aber kleiner Cleanup-Gewinn — keine Textur-Payload, reine Resource-Felder).

### [GC-03] WebRTCTransport._conns akkumuliert Peer-Connections · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/coop/webrtc_transport.gd:23,58-65`, `scripts/coop/coop_manager.gd:356-372`
**Problem/Ursache**: `_conns`-Dictionary wird in `_make_conn()` befüllt (inkl. `.bind(remote_id)`-Signal-Closures, die zyklisch auf die `WebRTCTransport`-Instanz zurückverweisen), aber nirgends geleert. `_teardown_net()` ruft nur `queue_free()` auf die Node selbst — das ist ein ECHTER Referenzzyklus, den Godots einfaches Refcounting NIE auflöst (kein zyklenerkennender GC). Bei Join-Retry-Sequenzen (Internet-Koop, P4 laut Memory noch nicht real-getestet) akkumulieren so permanent tote `WebRTCPeerConnection`-Objekte bis Prozessende.
**Umsetzung**: 1. Neue Methode `teardown()` in `WebRTCTransport`: iteriert `_conns`, disconnected `session_description_created`/`ice_candidate_created` (mit `is_connected`-Guard), `_conns.clear()`, disconnected zusätzlich `_sig.signal_received` falls verbunden. 2. `coop_manager._teardown_net()`: ruft `_webrtc.teardown()` VOR `_webrtc.queue_free()` auf.
**Akzeptanzkriterium (messbar)**: `WebRTCTransport.join()` zweimal hintereinander mit simuliertem Timeout — `_conns.size()` bleibt 0 bzw. max. 1 (aktueller Versuch) statt kumulativ zu wachsen.
**Verifikation**: Unit-Test wie oben.
**Rollback**: `teardown()`-Aufruf entfernen, Verhalten identisch zu vorher (nur ohne Cleanup).
**Low-End-Relevanz**: mittel (8GB-RAM-Systeme, Leak wächst unbegrenzt über Session-Laufzeit bei wiederholten Retries).

### [LOAD4-01] Post-Biome-Waffenauswahl instanziiert volle Waffen-Szenen nur fuer Namen · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/ui/post_biome_selection_controller.gd:340-341,436-449`
**Problem/Ursache**: `_get_weapon_name()` lädt+instanziiert+freed eine komplette Waffen-Szene nur um `weapon_data.weapon_name` zu lesen — bis zu 6x pro Post-Biome-Screen-Aufruf, nach jedem der 9 Biome.
**Umsetzung**: 1. Bereits vorhandenes Muster aus `character_select_new_controller.gd:176-177` übernehmen: einmalig `by_id`-Dictionary aus `ArenaBootstrap.ALL_WEAPON_DATA` aufbauen (Key = `str(w.weapon_id)`). 2. `_get_weapon_name(weapon_id)` schlägt im Dict nach statt Szene zu instanziieren. 3. `ALL_WEAPON_DATA` liegt bereits preloaded im Speicher (mehrere Boot-Pfade nutzen es vorher) — reiner Dict-Zugriff, keine Disk-IO.
**Akzeptanzkriterium (messbar)**: Kein `scene.instantiate()`/`node.free()`-Zyklus mehr beim Öffnen des Post-Biome-Screens (Objekt-Zähler-Vergleich).
**Verifikation**: Godot-Profiler Frame-Zeit beim Öffnen des Screens vor/nach Fix.
**Rollback**: Zurück zu `load()+instantiate()+free()`.
**Low-End-Relevanz**: mittel (entfällt: Node-Baum-Aufbau inkl. Sprite/Collision/Child-Nodes, mehrfach pro Run).

### [LOAD4-02] Scrap-Shop laedt Item-Icons bei jedem Tab-Wechsel neu · Achse: smoothness · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/ui/unlock_shop_controller.gd:315-321,349-358`
**Problem/Ursache**: `_rebuild_items()` queue_freet bei jedem Tab-Wechsel alle Item-Cards; `_get_icon_texture()` hat keinen eigenen Cache. Da die letzte Referenz auf die Textur mit den TextureRects verschwindet, fällt sie aus Godots `ResourceCache` und wird beim nächsten Tab-Besuch real neu von Platte dekodiert (~800KB bei 32 Waffen-Icons).
**Umsetzung**: 1. `static var _icon_cache: Dictionary = {}` analog zum bestehenden `SPRITESHEETS`-Muster in `character_select_new_controller.gd`. 2. `_get_icon_texture()` prüft Cache zuerst, befüllt bei Miss.
**Akzeptanzkriterium (messbar)**: 2. und 3. Tab-Besuch deutlich schneller als der erste (Frame-Zeit-Vergleich im Profiler).
**Verifikation**: Frame-Zeit-Spike beim wiederholten Tab-Wechsel messen; Godot Debugger Resource-Anzahl/IO während Tab-Switch.
**Rollback**: Cache-Dictionary entfernen.
**Low-End-Relevanz**: mittel (HDD-Seek-Latenz + Decode-Overhead auf schwacher CPU).

### [R4-CPU-01] MMCHud._update_multi_boss() ungated bei ≥2 Bossen · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `hud/MMCHud.gd:733-778`
**Problem/Ursache**: Bei ≥2 lebenden Bossen läuft jedes Render-Frame ein Array-Alloc (`get_nodes_in_group`), ein gefiltertes zweites Array, ein `sort_custom()` mit Lambda-Closure und pro Boss zwei String-Formatierungen — ohne Dirty-Check. Der Solo-Boss-Pfad direkt darüber hat genau diesen Dirty-Check bereits (R2-PERF-02-Stil), der Multi-Boss-Pfad wurde davon nicht übernommen. Betrifft reale Encounter (HR-Tribunal, Printer-Jam-Mitose, CEO-Split).
**Umsetzung**: 1. Membervariablen `_multi_boss_hp_sig: float` und `_multi_boss_count_sig: int` ergänzen (reiner Wert-Signatur-Cache, **keine** Signal-Subscriptions — Boss-Lifecycle bei Split/Mitose macht Connect/Disconnect riskant). 2. Das bestehende `bosses`-Array (Zeile 748-751) bleibt (unvermeidbarer Preis, Godots GroupManager hat kein Change-Flag). 3. `sort_custom()` und String-Formatierung nur ausführen, wenn sich `bosses.size()` oder eine einfache HP-Summe/Tupel seit dem letzten Frame geändert hat.
**Akzeptanzkriterium (messbar)**: Godot-Profiler zeigt reduzierte Zeit in `_update_multi_boss()` während eines Multi-Boss-Encounters ohne HP-Änderung zwischen Frames.
**Verifikation**: `tests/ceo_boss`/HR-Tribunal-Suiten laufen lassen — Zeilen müssen nach Boss-Tod/Split weiterhin korrekt aktualisieren (BUG-25-Fall, Zeile 736-746 unverändert).
**Rollback**: Signatur-Cache-Felder entfernen, ungated zurück.
**Low-End-Relevanz**: mittel (Render-Frame-getrieben, kumulative Alloc/GC-Last in jeder Multi-Boss-Sequenz).

### [R4-CPU-02] CharacterController._send_net_input() ohne Dirty-Check + Keepalive · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/characters/character_controller.gd:140-141,391-394`
**Problem/Ursache**: `_send_net_input()` sendet jeden Physics-Tick (60/s) den Bewegungsvektor per RPC, auch bei Stillstand — ohne Vergleich zum letzten gesendeten Wert. Naiver Dirty-Check OHNE Keepalive wäre aber ein neuer, schwerer Netcode-Bug: bei Paketverlust (`unreliable_ordered`) ausgerechnet des Stop-Befehls bliebe der Host dauerhaft auf altem Bewegungsvektor stehen (Rubberbanding/Stuck-Movement).
**Umsetzung**: 1. `_last_sent_input: Vector2` und `_ticks_since_last_send: int` als Member-Variablen. 2. RPC nur senden wenn (a) Input-Vektor von `_last_sent_input` abweicht, ODER (b) `_ticks_since_last_send >= KEEPALIVE_TICKS` (z.B. 10-15 Ticks ≈ 165-250ms). 3. Bei jedem tatsächlichen Send: `_last_sent_input` aktualisieren, Zähler auf 0. 4. **Vor Merge zwingend**: Koop-Smoke-Test mit künstlichem Packet-Loss ergänzen, der prüft, dass Host nach simuliertem Verlust spätestens nach `KEEPALIVE_TICKS` wieder synchron ist.
**Akzeptanzkriterium (messbar)**: RPC-Call-Rate für `_rpc_set_input` sinkt bei Stillstand um >30%; Koop-Smoke-Test mit Packet-Loss bleibt grün.
**Verifikation**: Godot Profiler Network-Tab; neuer Packet-Loss-Smoke-Test.
**Rollback**: Dirty-Check-Bedingung entfernen, unconditional senden wie vorher.
**Low-End-Relevanz**: mittel (primär Bandbreite/WebRTC-Overhead, nicht CPU).

### [R4-CPU-03] PlayerQueryCache wird an 17+ Call-Sites umgangen · Achse: speed · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/enemies/pl_schrottgolem_boss.gd:146,291`, `der_server_boss.gd:169,217`, `pl_aktenvernichter_boss.gd:274`, `fleischwolf_ki.gd:169`, `kantine_reinigungskraft.gd:144`, `akten_daemon_ally.gd:158`, `intern_minion.gd:138`, `enemy_suicide.gd:46`, `patch_tuesday_sprite.gd:106`, `health_pickup.gd:86`, `upgrade_selection_controller.gd:97`, `kiosk_npc.gd:147`, `blackscreen_watcher.gd:42`, zusätzlich `enemy_base.gd:272` (`_find_player`, im ursprünglichen Finding nicht erfasst)
**Problem/Ursache**: `PlayerQueryCache` (Autoload, O(1)-Fastpath) existiert explizit als Ersatz für direkte `get_nodes_in_group("player")`-Aufrufe in Boss-AIs/Räumen/Allies, wird aber an 17 Stellen umgangen. Praktische Wirkung ist gering (Gruppe hat 1-4 Mitglieder, indizierter Array-Zugriff, kein Scene-Tree-Walk) — Hauptnutzen ist architektonische Konsistenz, nicht Performance.
**Umsetzung**: 1. Alle 17+ Call-Sites (inkl. `enemy_base.gd:272`) auf `PlayerQueryCache.get_player()` umstellen. 2. `der_server_boss.gd:169/217` sind Intervall-Events über die gesamte Boss-Lebenszeit (nicht Spawn-Fenster) — Migration dort ist reine Konsistenz, kein Perf-Fix.
**Akzeptanzkriterium (messbar)**: `grep -rn 'get_nodes_in_group("player")' scripts/` liefert 0 Treffer außerhalb `player_query_cache.gd`.
**Verifikation**: Grep-Regressionstest; Profiler-Vergleich Boss-Spawn-Phase (Effekt praktisch nicht messbar, aber kein Regressionsrisiko).
**Rollback**: Einzelne Call-Sites zurück zu direktem Gruppen-Aufruf.
**Low-End-Relevanz**: gering (Konsistenz-Fix, kein messbarer Performance-Gewinn zu erwarten).

### [R4-CPU-04] CoopManager Timer-Watchdogs via await create_timer statt Timer-Node · Achse: stability · Phase: 2 · Aufwand: S/M
**Datei(en)**: `scripts/coop/coop_manager.gd:330-335,475-479,377-392`
**Problem/Ursache**: `_arm_internet_connect_timeout()`/`_stop_signaling_after_grace()` nutzen `await get_tree().create_timer(...).timeout` ohne Cancel-Möglichkeit. Über das reine Scheduler-Rauschen hinaus (marginal) existiert ein echtes Stale-Timeout-Race: Joint ein Nutzer innerhalb von 25s zweimal (falscher Code, dann korrekter Code), kann der ALTE Timeout-Callback nach Ablauf fälschlich `leave()` auf der zweiten, ggf. erfolgreichen Verbindung auslösen.
**Umsetzung**: 1. Eigene Timer-Node (`one_shot=true`) je Watchdog statt `await create_timer`, Referenz in Member-Variable halten (analog `signaling_client.gd`-Poll-Timer-Muster). 2. Bei `leave()`, erfolgreichem Connect, oder vor jedem neuen `join_game_internet()`: alten Timer explizit `.stop()`+`queue_free()`. 3. Monoton steigende `_join_attempt_id: int` einführen, die bei jedem `join_game_internet()`-Aufruf erhöht und dem Timeout-Callback mitgegeben wird (per `bind()`) — Callback prüft zusätzlich zu `_awaiting_internet_connect`, ob seine erfasste `attempt_id` noch aktuell ist.
**Akzeptanzkriterium (messbar)**: 5x hintereinander mit falschem Room-Code joinen — keine verbleibenden aktiven SceneTreeTimer/Coroutinen im Profiler; simulierter Doppel-Join-Test löst kein fälschliches `connection_failed` mehr aus.
**Verifikation**: Manueller Retry-Test + neuer gezielter Test für das Doppel-Join-Race.
**Rollback**: Zurück zu `await create_timer`, `_join_attempt_id` entfernen.
**Low-End-Relevanz**: gering (Netzwerk-Timing-Problem, kein Hardware-Bezug) — Stabilitätsgewinn wiegt schwerer als der Perf-Aspekt.

### [STAB4-05] CoopManager Run-State-Sync ohne current_scene-Guard · Achse: stability · Phase: 2 · Aufwand: S
**Datei(en)**: `scripts/coop/coop_manager.gd:563-573`
**Problem/Ursache**: `_rpc_sync_run_state` hat nur einen `is_inside_tree()`-Guard, keinen `current_scene != null`-Guard, obwohl dieses Muster im selben Codebereich etabliert ist (`SceneHelper.spawn_into_scene`). Bei sehr schneller Chained-Biom-Progression könnte `get_nodes_in_group("enemy")` während eines laufenden Szenenwechsels eine leere Gruppe liefern. Praktisch folgenlos (neu gespawnte Gegner lesen Time-Scale selbst nach via `_apply_spawn_time_scale`), aber inkonsistent mit dem sonst etablierten Guard-Muster.
**Umsetzung**: `if not _is_host and is_inside_tree(): var tree := get_tree(); if tree != null and tree.current_scene != null: ...` — reiner zusätzlicher Guard, kein `call_deferred` (Konsistenz mit `SceneHelper`-Muster).
**Akzeptanzkriterium (messbar)**: Kein Verhalten ändert sich im Normalfall; Guard verhindert nur Arbeit auf halb abgebauter Szene.
**Verifikation**: Logging von `get_tree().get_nodes_in_group("enemy").size()` während schnellem Multi-Arena-Wechsel im Koop.
**Rollback**: Guard-Zeile entfernen.
**Low-End-Relevanz**: gering.

### [SWARM-PERF-01] Gegner kollidieren physisch untereinander (mess-konditional) · Achse: stability/speed · Phase: 2 · Aufwand: M (nach Messung ggf. L)
**Datei(en)**: `scenes/enemies/*/​*.tscn` (110 von 137 Enemy-Szenen mit `collision_mask=5`), `scripts/enemies/enemy_base.gd`
**Problem/Ursache**: 110 Enemy-Szenen setzen `collision_layer=4`+`collision_mask=5` — jedes `move_and_slide()` löst Kollisionen gegen alle Nachbar-Gegner aus. Bei Endless-Cap (bis 90 Gegner) potenziell teuerster verbleibender Physics-Posten. Kein Separation-Steering als Alternative vorhanden. `profiling_probe.gd` sampelt aktuell keine dedizierte Physics-Server-Zeit — Baseline-Messung erfordert Tool-Erweiterung.
**Umsetzung**: 1. `profiling_probe.gd` um `Performance.TIME_PHYSICS_PROCESS`-Sampling erweitern. 2. Baseline in 80-90-Gegner-Welle auf Low-End-Referenzhardware erheben. 3. Nur falls signifikant (>2-3ms/Frame): `collision_mask` der Nicht-Boss/Nicht-Elite-Szenen (~80 der 110 Treffer) von 5 auf 1 reduzieren (Player-/Boss-Kollision bleibt erhalten, da Godots Prüfung bidirektional ist — Player.mask=5 matcht weiterhin gegen Enemy.layer=4). 4. **Zwingend zusammen mit** einfachem Separation-Steering in `enemy_base.gd` (Repulsionsvektor gegen 3-5 nächste Gegner, additiv auf velocity vor `move_and_slide`) ausliefern, sonst sichtbare Klumpenbildung als optische Regression. 5. Bosse/Elites (29 Treffer) behalten `mask=5`.
**Akzeptanzkriterium (messbar)**: Physics-Zeit-Anteil in 80+-Gegner-Welle sinkt messbar; visueller Vorher/Nachher-Vergleich zeigt keine Klumpenbildung.
**Verifikation**: Profiler-Vergleich vor/nach; visueller Sichttest in dichter Welle vor Merge.
**Rollback**: `collision_mask` zurück auf 5, Separation-Steering-Code entfernen.
**Low-End-Relevanz**: mittel (4-Kern-CPU ist hier Physics-limitiert, kein GPU-Bottleneck betroffen) — **nur umsetzen falls Messung die Schwelle bestätigt**.

---

## Phase 3

### [GPU-02] Projektweite Textur-Import-Policy ohne VRAM-Kompression · Achse: stability · Phase: 3 · Aufwand: M
**Datei(en)**: 855/861 `*.png.import`-Dateien projektweit, u.a. `assets/vfx/nebel1.png.import`, `assets/biomes/01_office/enemies/bosses/of_boss_ceo_mech_3x3_256.png.import`
**Problem/Ursache**: `compress/mode=0` ist projektweiter De-facto-Standard, auch für große VFX-Texturen (`nebel1.png`, 3318x1248) und ~250 Enemy/Boss-Sheets. `project.godot` hat bereits `textures/vram_compression/import_etc2_astc=true` gesetzt, aber jede `.import`-Datei überschreibt das global per Einzeldatei-Pin auf `mode=0` — Batch-Reimport der Einzeldateien ist zwingend nötig.
**Umsetzung**: 1. Kategorisierung in 2 Klassen: (a) großflächige, farbverlaufsreiche VFX-/Hintergrund-Texturen ohne Gameplay-Alpha-Maskierung → `compress/mode=2` (BC7 für RGBA-Content); (b) alles mit hartkantigen Sprite-Outlines, Gameplay-Alpha-Kollisionsmasken oder kleiner Farbpalette bleibt explizit Lossless (inkl. aller Enemy/Boss-Sheets trotz hoher Farbzahl, wegen Kantenschärfe). 2. **Nicht** `compress/mode=1` (Lossy) verwenden — spart nur Disk-Größe, `vram_texture` bliebe `false`. 3. Vorab visuelle Stichprobe von 5-10 Boss-Sheets mit BC7-Testreimport, bevor die ganze Kategorie eingestuft wird. 4. Rollout in Tranchen (zuerst die 3 größten Loop-Sheets + `nebel1.png` — größter VRAM-Hebel, geringstes Sprite-Risiko), mit Vorher/Nachher-Screenshot-Vergleich je Tranche.
**Akzeptanzkriterium (messbar)**: Godot Video-Memory-Monitor je Biom-Load zeigt reduzierten VRAM-Peak für die größten 20 Nicht-Sprite-Texturen; keine sichtbaren Kompressionsartefakte an Sprite-Kanten in Stichprobe.
**Verifikation**: Video-Memory-Monitor vor/nach je Tranche; visueller Vergleich.
**Rollback**: `compress/mode` je Tranche einzeln auf 0 zurücksetzen (Tranchen-Ansatz erlaubt granulares Rollback).
**Low-End-Relevanz**: mittel (VRAM-Druck = System-RAM-Druck bei iGPU mit shared 8GB, zusätzlicher Nutzen: kleinere Disk-Dateien = weniger HDD-Ladezeit).

### [GPU-04] Cloud-Floor Bevel-Specular-Shader: 5 Texture-Samples/Fragment · Achse: speed · Phase: 3 · Aufwand: M
**Datei(en)**: `assets/shaders/cloud_bevel_specular.gdshader:22-34`, `scripts/rooms/cloud_floor.gd:33-34`
**Problem/Ursache**: Sobel-Pseudo-Normal-Gradient macht 5 Texture-Samples/Fragment (1 Basis + 4 Sobel-Taps), teuerster der 3 Cloud-Floor-Layer. Betrifft aber nur ~3.3% der Cloud-Floor-Fläche (Bevel-Gruppe = 1/3 von ~10% non-base-Tiles), nicht die gesamte sichtbare Bodenfläche wie ursprünglich suggeriert.
**Umsetzung**: 1. Sobel-Gradient von 4 orthogonalen Taps auf 2 diagonale Taps reduzieren (z.B. UV ± `vec2(ts.x, ts.y)` und UV ± `vec2(ts.x, -ts.y)`), macht 5 Samples zu 3. 2. **Keine** Normal-Map-Vorberechnung/Asset-Pipeline-Änderung (unnötiger Zusatzaufwand für Low-Severity-Fund).
**Akzeptanzkriterium (messbar)**: Godot GPU-Profiler 'Fragment Time' bei Biom-09-Arena mit Bevel-lastigem Cluster sinkt.
**Verifikation**: Fragment-Time-Vergleich vor/nach, analog zur dokumentierten RENDER-303-Praxis (akzeptierte geringe optische Abweichung).
**Rollback**: 4-Tap-Version wiederherstellen.
**Low-End-Relevanz**: mittel, aber kleine effektive Fläche — Severity bleibt "low", nicht anheben.

### [SWARM-UX-06] Basis-Viewport 2404x1315 mit fraktionalem Scaling · Achse: rendering/visual-consistency · Phase: 3 · Aufwand: S
**Datei(en)**: `project.godot:53-57`
**Problem/Ursache**: Viewport 2404x1315 ist kein Teiler von 1920x1080, `stretch/mode=canvas_items`+`aspect=expand`, kein `scale_mode=integer`, kein `snap_2d_transforms_to_pixel`. **Achse korrigiert von "stability" auf "rendering/visual-consistency"** — fraktionales Scaling verursacht keine Crashes/Hänger, ist reine Bildschärfe-Frage. Option A (echtes Pixel-Raster) würde 246 Szenendateien mit `scale=Vector2(...)`-Werten betreffen (Hitboxen/Kamera/Partikel/UI-Anker) — Aufwand realistisch XL, kein Perf/Stability-Nutzen.
**Umsetzung**: **Nur Option B umsetzen**: HD-Hybrid als offizielle Stilentscheidung dokumentieren (`docs/rendering_style_decision.md`). Viewport optional auf sauberes 16:9 korrigieren (z.B. 2400x1350 statt 2404x1315). `stretch/mode=canvas_items`+`aspect=expand` bleiben unverändert, `hdr_2d`/Glow bleibt aktiv. **Option A (Integer-Pixel-Raster) explizit nicht verfolgen.**
**Akzeptanzkriterium (messbar)**: Dokument existiert, Viewport-Werte sind exaktes 16:9 (falls Korrektur gewünscht).
**Verifikation**: Doku-Review.
**Rollback**: Viewport-Werte zurücksetzen (falls geändert).
**Low-End-Relevanz**: keine (kosmetisch, kein Crash/Perf-Bezug) — Severity von medium auf low korrigiert.

---

## Phase 4

### [R4-CPU-05] EnemyBase._update_boss_decoration_interaction Overlap-Test · Achse: speed · Phase: 4 · Aufwand: M
**Datei(en)**: `scripts/enemies/enemy_base.gd:297-321`
**Problem/Ursache**: Schleife iteriert bei jedem 0.1s-Tick pro Boss über den kompletten `DecorationQueryCache`-Snapshot ohne räumlichen Vorfilter. Bereits gedrosselt auf 10 Hz; Worst-Case-Rechnung (3 Bosse × 200-300 Decorations × 10 Hz) liegt unter der selbst gesetzten Aufnahme-Schwelle von >1ms/Frame — **keine Profiler-Messung liegt vor, die diese Schwelle überschreitet**.
**Umsetzung**: **Vor jeder Umsetzung**: Profiler-Messung während echtem Multi-Boss-Encounter in decoration-dichter Arena einholen. Nur falls >1ms/Frame bestätigt: **kein** Grid-Bucketing in `DecorationQueryCache` (zu hohes Risiko für geteilten Consumer-Cache + aktives Streaming-System). Stattdessen: (a) Check-Intervall bei mehreren Bossen dynamisch von 0.1s auf 0.2-0.3s strecken, und/oder (b) grober Bounding-Check pro Boss vor der Schleife, der bei 0 relevanten Decorations komplett überspringt.
**Akzeptanzkriterium (messbar)**: Nur falls Messung >1ms/Frame zeigt — dann Reduktion auf <1ms/Frame nach Fix.
**Verifikation**: Godot-Profiler während Multi-Boss-Encounter in decoration-reicher Arena.
**Rollback**: N/A (Umsetzung nur nach Messung).
**Low-End-Relevanz**: gering — Backlog, nicht sofort umsetzen.

### [STAB4-01] Time-Scaling mutiert HP ohne Signal · Achse: stability · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/enemies/enemy_base.gd:168-179`
**Problem/Ursache**: `apply_time_scale()` schreibt `health_component.max_hp`/`current_hp` direkt ohne Signal. **Korrektur gegenüber Original-Finding**: `MMCHud._process()`/`_update_multi_boss()` pollt bereits jeden Frame direkt aus dem `HealthComponent` — die Boss-HP-Bar zeigt den Sprung spätestens im nächsten Frame korrekt, **kein** Nachziehen erst beim nächsten Treffer wie ursprünglich behauptet. Real betroffen ist nur die generische Gegner-HP-Bar (`_on_health_changed`) + Koop-RPC-Sync.
**Umsetzung**: **Kein** pauschales `health_changed`-Emit (würde `_ensure_hp_bar()` für JEDEN Gegner auslösen und die PERF-207-Lazy-HP-Bar-Optimierung aushebeln — Alloc-Spike bei MAX_ENEMIES pro Time-Scaling-Tick). Stattdessen gezielt nur für Bosse: `if is_in_group("boss") and EventBus: EventBus.boss_hp_changed.emit(...)` ohne den generischen Signal-Pfad.
**Akzeptanzkriterium (messbar)**: Boss-HP-Bar zeigt Time-Pressure-Sprung ohne Verzögerung (ohnehin bereits durch Polling gegeben — dieser Fix ist nur Ein-Frame-Latenz-Kosmetik).
**Verifikation**: Manueller Test über 60s+ Kampfzeit.
**Rollback**: Emit-Zeile entfernen.
**Low-End-Relevanz**: gering.

### [STAB4-02] die_ago_boss HP-Prozentanzeige driftet ab · Achse: stability · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/enemies/die_ago_boss.gd:49-77,114-126`
**Problem/Ursache**: `_total_max_hp` ist einmaliger Spawn-Snapshot, wird von Time-Scaling UND von der "Goldene Aktie"-Mechanik (`_inherit_goldene_aktie()`, verdoppelt `max_hp` der Überlebenden) nicht nachgezogen — der bestehende `maxf()`-Fallback kaschiert das nur, indem er die Bar künstlich auf 100% klemmt statt den echten Anteil zu zeigen.
**Umsetzung**: `_total_max_hp` als gecachtes Feld entfernen. In `_on_aktionaer_hp_changed` zusätzlich zur `alive_hp`-Summe eine Live-Summe `total_max_hp` über `hc.max_hp` aller *lebenden* Aktionaere im selben Loop mitführen, `EventBus.boss_hp_changed.emit(alive_hp, total_max_hp)` ohne `maxf`-Krücke.
**Akzeptanzkriterium (messbar)**: Boss-HP-Bar bleibt während langem Kampf (>60s, Time-Scaling aktiv) prozentual korrekt statt auf/nahe 100% zu springen.
**Verifikation**: Boss "Die AGO" über >60s ziehen, `boss_hp_changed`-Payload mit tatsächlicher Summe vergleichen.
**Rollback**: Live-Summe-Loop entfernen, `_total_max_hp`-Cache wiederherstellen.
**Low-End-Relevanz**: gering (O(4)-Summierungsloop nur bei echten HP-Change-Events, keine Per-Frame-Kosten).

### [GC-04] BossLinkAura._refresh() rebuilded alle Line2D bei jedem Boss-Tod · Achse: smoothness · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/rooms/boss_link_aura.gd:54-81`
**Problem/Ursache**: Löscht ALLE Line2D-Kinder + rebuilded komplett bei jedem `notify_death()`. Bei nur 3 Bossen max. 3 Line2D-Objekte, max. 2 Todesevents pro Encounter — praktisch kein messbarer Effekt auf Low-End-Hardware. **Herabgestuft von Phase 2 auf Phase 4** (Code-Hygiene statt Performance-Fix).
**Umsetzung**: Nur betroffene Linien selektiv entfernen/neu bauen (Vergleich `_line_a`/`_line_b` gegen "alive"-Liste) statt pauschalem Full-Rebuild.
**Akzeptanzkriterium (messbar)**: Visuelles Ergebnis identisch, Objects-in-use-Delta beim Boss-Tod minimal reduziert.
**Verifikation**: Godot-Profiler 'Objects in use' beim Server-Rack-Boss-Tod.
**Rollback**: Full-Rebuild wiederherstellen.
**Low-End-Relevanz**: gering — kann bei Kapazitätsmangel ohne Verlust zurückgestellt werden.

### [GC-05] SignalingClient HTTPRequest-Cleanup bei Abbruch · Achse: stability · Phase: 4 · Aufwand: S (abgespeckt von M)
**Datei(en)**: `scripts/coop/coop_manager.gd:365-374`, `scripts/coop/signaling_client.gd:46-60`
**Problem/Ursache**: `_teardown_net()` ruft `queue_free()` ohne vorherigen Cancel laufender HTTPRequests. **Korrektur**: Godot propagiert `queue_free()` automatisch auf Kind-Nodes, kein echtes Leak/Crash-Risiko — nur der Callback feuert nicht mehr (funktional irrelevant, da Node ohnehin gelöscht wird). Volles Request-Tracking-Set (M-Aufwand) steht in keinem Verhältnis zum Nutzen.
**Umsetzung**: Kein neues Tracking-System. Nur den einen dauerhaft/wiederholt laufenden `_poll_http` explizit per `cancel_request()` vor `queue_free()` stoppen (3-Zeilen-Änderung in `stop_polling()`), da dieser im Gegensatz zu den kurzlebigen `post_signal`-Requests potenziell dauerhaft läuft.
**Akzeptanzkriterium (messbar)**: Keine verwaisten `_poll_http`-Requests im Remote-Debugger nach Abbruch während ICE-Austausch.
**Verifikation**: Internet-Join starten, während ICE-Austausch sofort "Zurück" drücken.
**Rollback**: `cancel_request()`-Zeile entfernen.
**Low-End-Relevanz**: gering.

### [LOAD4-03] Titelbildschirm-Video-Decoder-Start blockiert Main-Thread · Achse: speed · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/ui/epilepsy_warning_screen.gd:45`, `scenes/ui/title_screen.tscn:4-26`
**Problem/Ursache**: `game_manager.gd` dokumentiert explizit als bewusste Design-Entscheidung, dass leichte UI-Menüs synchron wechseln — voller Threaded-Loader-Umbau würde diese Architekturgrenze unnötig aufweichen für einen 1x-pro-Boot-Übergang. Der eigentliche Kosten-Treiber ist vermutlich der Theora-Decoder-Start durch `autoplay=true`, nicht das Scene-Loading selbst.
**Umsetzung**: `autoplay` in `title_screen.tscn` BgVideo-Node von `true` auf `false`. In `title_screen.gd::_ready()`: `bg_video.play()` explizit aufrufen, aber verzögert via `await get_tree().process_frame`, damit der Decoder-Start erst nach vollständigem Scene-Tree-Aufbau/erstem gerenderten Frame passiert.
**Akzeptanzkriterium (messbar)**: `OS.get_ticks_msec()`-Zeitstempel um `change_scene_to_file()` + ersten `play()`-Frame zeigt keinen Freeze mehr beim Tastendruck nach Epilepsie-Hinweis.
**Verifikation**: Zeitstempel-Log vor/nach Fix. Falls weiterhin spürbar: erst dann volleren Threaded-Ansatz erwägen.
**Rollback**: `autoplay=true` wiederherstellen.
**Low-End-Relevanz**: hoch laut Original-Finding, aber gezielter Fix statt vollem Architektur-Umbau.

### [LOAD4-05] SVG-Icons zur Laufzeit importiert statt PNG · Achse: asset-consistency · Phase: 4 · Aufwand: S
**Datei(en)**: `assets/ui/stat_icons/*.svg` (12 Dateien)
**Problem/Ursache**: **Korrektur**: Standard-Textur-Importer (kein Sonderfall gegenüber PNG), kein Laufzeit-SVG-Rendering (nur `load()` im Pause-Menü, lädt bereits vorgerasterte `.ctex`). Kein belegter Stabilitäts- oder Performance-Nutzen — reine Asset-Pipeline-Konsistenz.
**Umsetzung**: 12 SVGs zu PNG exportieren, Referenz in `pause_menu_controller.gd:84` von `.svg` auf `.png` umstellen.
**Akzeptanzkriterium (messbar)**: Visuell 1:1 identisch, Editor-Workflow einheitlicher.
**Verifikation**: Visueller Vergleich, Reimport-Lauf ohne Fehler.
**Rollback**: SVG-Referenzen wiederherstellen.
**Low-End-Relevanz**: keine.

### [LOWEND-R4-04] Neue Boss-Tweens ignorieren reduced_motion · Achse: smoothness · Phase: 4 · Aufwand: S
**Datei(en)**: `scripts/enemies/abteilungsleiter_boss.gd:140-167`
**Problem/Ursache**: `_play_charge_stretch()`/`_pop_on_phase()` starten unconditional Tweens ohne `SettingsManager.get_reduced_motion()`-Check — im Gegensatz zum etablierten Muster in `server_rack_boss.gd:163`. Performance-Wirkung selbst vernachlässigbar; eigentlicher Wert ist die übersehene Motion-Sickness-Option.
**Umsetzung**: Vor Tween-Start `SettingsManager.get_reduced_motion()` prüfen; bei `true` direkt auf Zielwert springen (`Sprite.scale = bs`) statt zu tweenen.
**Akzeptanzkriterium (messbar)**: `reduced_motion=true` — kein Tween wird erzeugt (Engine-Profiler Tween-Anzahl).
**Verifikation**: Abteilungsleiter-Boss chargen lassen mit `reduced_motion` aktiviert.
**Rollback**: Guard entfernen.
**Low-End-Relevanz**: gering (Accessibility-Fix, nicht Performance).

### [SWARM-ARCH-02] 29 Autoloads ohne Verantwortungs-Doku · Achse: stability · Phase: 4 · Aufwand: M
**Datei(en)**: `project.godot:19-49`
**Problem/Ursache**: 29 Autoloads ohne dokumentierte Verantwortung; Bug-System 3 Autoloads, Diagnose 4, Query-Caches 3, Audio 3; zwei UI-Szenen als Autoload (OptionsMenu, MMCFxOverlay) brechen die Schichtung.
**Umsetzung**: Dokumentation in `docs/` mit Verantwortungs-Übersicht je Autoload; Prüfung, ob OptionsMenu/MMCFxOverlay als UI-Szenen-Autoloads architektonisch vertretbar bleiben oder refactored werden sollten.
**Akzeptanzkriterium (messbar)**: `docs/autoload_responsibilities.md` existiert mit allen 29 Einträgen.
**Verifikation**: Doku-Review.
**Rollback**: N/A (reine Dokumentation).
**Low-End-Relevanz**: keine (Doku-Task).

### [SWARM-ARCH-06] Inkonsistente Biom-Präfixe gy_/gym_ · Achse: tech-debt · Phase: 4 · Aufwand: M
**Datei(en)**: `scripts/enemies/gym_*.gd` (8 Dateien) neben `gy_*.gd` (12 Dateien), analog `scenes/enemies/08_gym/*.tscn`
**Problem/Ursache**: **Korrektur**: Kein Perf/Stability-Nutzen (low_end_relevanz fälschlich als "mittel" behauptet, korrekt "keine"). Reine Namenskonvention/Tech-Debt-Frage. Severity von medium auf low herabgestuft.
**Umsetzung**: Falls umgesetzt (nur bei Leerlaufkapazität): `gy_` als Konvention für Biom 08 festlegen; 8 `gym_*.gd`/`.gd.uid` + `gym_*.tscn` per `git mv` umbenennen; `grep -rn 'gym_'` auf alle ~100 Fundstellen (inkl. `tests/swarm_*_regressions.py` mit hardcodierten Pfaden) anwenden; `godot --editor --quit` (Reimport, fängt kaputte `ext_resource`-Pfade) + volle Testsuite als Pflichtverifikation.
**Akzeptanzkriterium (messbar)**: Nur noch ein Präfix-Schema pro Biom, alle Tests grün.
**Verifikation**: Testsuite + Reimport-Lauf.
**Rollback**: `git mv` rückgängig machen.
**Low-End-Relevanz**: keine — nicht auf Kosten echter Perf/Stability-Tasks priorisieren.

### [PERF-003] SFX-HTTP-Request ohne Timeout (Dev-Tooling) · Achse: dev-tooling · Phase: 4 · Aufwand: S
**Datei(en)**: `generate_pp_sfx.js:17`
**Problem/Ursache**: **Korrektur**: Reines, manuell ausgeführtes Node.js-Buildtime-Tooling-Script (SFX-Asset-Generierung via ElevenLabs-API), läuft NIE zur Laufzeit des Spiels. `low_end_relevanz` fälschlich als "mittel" eingestuft — korrekt "keine" (Dev-Tooling, nicht Ship-Code).
**Umsetzung**: `req.setTimeout(30000, () => { req.destroy(); console.error('TIMEOUT ' + name); resolve(); });` nach dem `https.request`-Aufruf ergänzen. Kein Retry-Backoff nötig (nur 5 Sounds, manueller Re-Run bei Fehler ausreichend).
**Akzeptanzkriterium (messbar)**: Script hängt nicht mehr unbegrenzt bei Server-Nichtantwort.
**Verifikation**: Manueller Test mit blockiertem Endpoint.
**Rollback**: Timeout-Zeile entfernen.
**Low-End-Relevanz**: keine.

---

## Verworfene/abgelehnte Vorschlaege (mit Begruendung)

**Koop-Enemy/Split-Boss/Effekt-Spawns nutzen load() ohne Cache an vier weiteren Call-Sites** (`scripts/rooms/wave_arena_main.gd:253,537,634,667`) — Root-Cause-Lokalisierung korrekt, aber der behauptete Performance-Nutzen ist empirisch widerlegt: Godots `ResourceLoader` nutzt standardmäßig `CACHE_MODE_REUSE`. Live-Test in der Projekt-Engine (Godot 4.7.stable, headless): 2000x `load()` (Cache-Hit) = ~0.9µs/Aufruf vs. 2000x `ResourceLoader.load(path,'',CACHE_MODE_IGNORE)` (echter Reload) = ~398µs/Aufruf — Cache-Hit ist bereits ~450x schneller, kein erneutes Disk-Parsing. Ein zusätzlicher Dictionary-Cache spart gegenüber Godots eigenem Cache-Hit nur noch ~750ns/Aufruf — weit unterhalb jeder Wahrnehmungs- oder Frame-Spike-Schwelle. M-Aufwand (neuer zentraler Cache + Anpassung an 6 Call-Sites) steht einem nicht messbaren Nutzen gegenüber. Verworfen statt Phasenzuordnung.

---

## Weiterhin blockiert/measure-gated (Carryover, unveraendert)

- **R2-LOW-02** — BLOCKED: Geräte-Messung nötig.
- **R2-LOW-03** — BLOCKED: SubViewport-Umbau, ~1-2 Tage dediziert.
- **R3-REN-01** — measure-gated: ohne Profiling nicht entscheidbar.

---

## Carryover bereits anderweitig erledigt/obsolet (zur Doku, PMTool wird geschlossen)

| Titel | Status | Begründung (kurz) |
|---|---|---|
| [PERF-08] ServerCloudBossP1 _process spam + 16 Projektile/Stream | already_fixed | Bereits gefixt im aktuellen Code. |
| [STAB-8] Consistent Steam API guard | already_fixed | Zentraler Guard existiert bereits. |
| [PERF-4] XP gem pooling/area-based batch collection | already_fixed | Pooling bereits umgesetzt. |
| [PERF-03] InfiniteFloor draw_set_transform_matrix pro Tile | already_fixed | Bereits behoben. |
| [PERF-04] MMC_neon_glow.gdshader 96 Texture-Lookups | already_fixed | Bereits reduziert. |
| [PERF-05] MMC_CRT_overlay.gdshader 3x SCREEN_TEXTURE | already_fixed | Bereits behoben. |
| [PERF-06] Projectile._spawn_splits O(n×k) + Deferred-Lambdas | already_fixed | Bereits optimiert. |
| [PERF-10] Projectile Array-Filter + lineare Suche | already_fixed | Bereits behoben. |
| [PERF-11] ArenaRoomDecorator Nested Loops + Occupancy-Grid | already_fixed | Bereits optimiert. |
| [PERF-12] ServerCloudBossP3 await process_frame in Damage-Loop | already_fixed | Bereits behoben. |
| [PERF-15] CharacterController Label.new() pro Dodge-Effekt | already_fixed | Bereits gepoolt. |
| [SWARM-Followup] CEO-Mech Phase 3 unsichtbar+unverwundbar | already_fixed | `_end_aerial_wave()` als zentraler Exit-Punkt vorhanden, Despawn-Watchdog aktiv, Repro-Test (`repro_ceo_despawn.gd`) headless bestätigt: Bug tritt nicht mehr auf. |
| [PERF-001] Offscreen-Indikator sucht Player-Gruppe im Draw-Pfad | already_fixed | `_DirectionIndicators._draw()` nutzt bereits `PlayerQueryCache`/`EnemyQueryCache`. |
| [PERF-002] Floor-Scripts suchen Player in _process pro Frame | already_fixed | Alle Floor-Varianten nutzen bereits `PlayerQueryCache.get_player()` (O(1) statt Tree-Walk). |
| [R2-LOW-01] Hardware-Auto-Detect + konservativer Default-Preset | already_fixed | `_detect_default_preset()` vollständig umgesetzt und gemergt (Commit d9370cbf). |
| [R2-LOAD-03] Telemetry-Autoload im Release gaten | already_fixed | `_enabled = OS.is_debug_build() or OS.has_feature("qa")` bereits implementiert. |

**PMTool-Hygiene-Empfehlung**: Alle 16 oben gelisteten Items als "done/obsolete" in PMTool schließen, um Karteileichen im Backlog zu vermeiden.

---

## Anhang -- Roh-Findings je Agent (gekuerzt, nur Titel+Datei je Finding)

**CPU (quelle: cpu)**
- R4-CPU-01 — MMCHud._update_multi_boss() ungated — `hud/MMCHud.gd:733-778`
- R4-CPU-02 — CharacterController._send_net_input() ohne Dirty-Check — `scripts/characters/character_controller.gd:140-141`
- R4-CPU-03 — PlayerQueryCache Bypass an 19 Call-Sites — `scripts/enemies/pl_schrottgolem_boss.gd` u.a.
- R4-CPU-04 — CoopManager await create_timer statt Timer-Node — `scripts/coop/coop_manager.gd:330-335,475-479`
- R4-CPU-05 — Boss-Decoration-Overlap-Test ohne Fruehausstieg — `scripts/enemies/enemy_base.gd:297-321`

**GPU (quelle: gpu)**
- GPU-01 — Menue-Loop-Hintergruende unkomprimiert — `assets/ui/menu_bg_loop_3x3.png.import` u.a.
- GPU-02 — Projektweite Textur-Import-Policy — 855/861 `*.png.import`
- GPU-03 — Pro-Enemy-ShaderMaterial ohne Sharing — `scripts/enemies/enemy_sprite.gd` u.a.
- GPU-04 — Cloud-Floor Bevel-Specular 5 Samples/Fragment — `assets/shaders/cloud_bevel_specular.gdshader`
- GPU-05 — Screen-Invert-Shader Runtime-load() — `scripts/systems/screen_fx.gd:46,61`

**Speicher/GC (quelle: mem)**
- GC-01 — CoopLobbyController Signal-Leak — `scripts/ui/coop_lobby_controller.gd:22-32`
- GC-02 — Upgrade-Resource-Pool redundant alloziert — `scripts/upgrades/upgrade_registry.gd:173-184`
- GC-03 — WebRTCTransport._conns Referenzzyklus — `scripts/coop/webrtc_transport.gd:23,58-65`
- GC-04 — BossLinkAura Line2D-Rebuild — `scripts/rooms/boss_link_aura.gd:54-81`
- GC-05 — SignalingClient HTTPRequest-Cleanup — `scripts/coop/coop_manager.gd:365-374`

**Stabilitaet (quelle: stab)**
- STAB4-01 — Time-Scaling mutiert HP ohne Signal — `scripts/enemies/enemy_base.gd:168-179`
- STAB4-02 — die_ago_boss HP-Drift — `scripts/enemies/die_ago_boss.gd:49-77`
- STAB4-03 — SignalingClient.clear_room() haengender Await — `scripts/coop/signaling_client.gd:114-122`
- STAB4-04 — JurgenTrap fragiler Hurtbox-Lookup — `scripts/passives/jurgen_trap.gd:29-43`
- STAB4-05 — CoopManager Run-State-Sync ohne Guard — `scripts/coop/coop_manager.gd:563-573`

**Ladezeit (quelle: load)**
- LOAD4-01 — Post-Biome-Waffenname instanziiert Szene — `scripts/ui/post_biome_selection_controller.gd:436-449`
- LOAD4-02 — Scrap-Shop Icon-Reload pro Tab — `scripts/ui/unlock_shop_controller.gd:315-321`
- LOAD4-03 — Titelbildschirm-Video synchron geladen — `scripts/ui/epilepsy_warning_screen.gd:45`
- LOAD4-05 — SVG-Icons statt PNG — `assets/ui/stat_icons/*.svg`
- (LOAD4-04 nicht im Input enthalten)

**Low-End-Spezialist (quelle: lowend)**
- LOWEND-R4-01 — Koop-Client-Preset ohne Einfluss auf Entity-Dichte — `scripts/rooms/wave_arena_main.gd:428,455-462`
- LOWEND-R4-02 — Boss-Minion-Spawns ignorieren Population-Cap — `scripts/enemies/abteilungsleiter_boss.gd:177-185`
- LOWEND-R4-03 — Boss-VFX ignorieren vfx_alpha — `scripts/enemies/printer_jam_boss.gd:272-282`
- LOWEND-R4-04 — Boss-Tweens ignorieren reduced_motion — `scripts/enemies/abteilungsleiter_boss.gd:140-167`
- LOWEND-R4-05 — Printer-Jam-Projektile ohne Pooling — `scripts/enemies/printer_jam_boss.gd:24-26,183-192`

**Carryover (quelle: carryover)**
- SWARM-ARCH-02 — 29 Autoloads ohne Doku — `project.godot:19-49`
- SWARM-ARCH-06 — gy_/gym_-Präfix-Inkonsistenz — `scripts/enemies/gym_*.gd`
- SWARM-PERF-01 — Enemy-Enemy-Kollision — `scenes/enemies/**/*.tscn`
- SWARM-UX-06 — Viewport-Fraktional-Scaling — `project.godot:53-57`
- SWARM-Followup — RunManager.bosses_killed zählt nicht — `scripts/main.gd:375` u.a.
- PERF-003 — SFX-HTTP-Request ohne Timeout — `generate_pp_sfx.js:17`
# MMC — Performance- & Stabilitäts-Plan — 2026-07-07 (Delta-Audit Runde 5)

> **Für agentische Worker:** Umsetzung task-weise per Subagenten (Gruppen G1–G6 unten, Datei-Konflikte beachten). Finding-Details (Evidenz, Verifikations-Begründung, korrigierte Fixes): `.audit/2026-07-07/findings_confirmed.json`. Baseline/Abnahme: `tests/perf_stability_r5/bench_entity_density.gd`.

**Ziel:** Ruckeln bei hoher Entity-Dichte beheben — dauerhaft niedrige FPS (superlineare Sim-Skalierung) + Frame-Spikes (Massentod-/Spawn-Bursts).

**Ansatz:** 16 verifizierte Findings umsetzen (11 Phase 2 Quick-Win-Perf, 5 Phase 4 Politur), 2 deferred (mess-/A-B-konditional). Kein spekulatives Refactoring; etablierte Muster (Pooling, static Caches, Partial-Selection, Tick-Drosselung) nachrüsten wo sie umgangen werden.

**Stack:** Godot 4.7, GDScript. Branch: `claude/fervent-cannon-32aa96` (Worktree). Commits per Pathspec, KEIN stash, kein Push.

---

## Mess-Baseline (erhoben 2026-07-07, Ryzen 9 9900X3D, headless)

`tests/perf_stability_r5/bench_entity_density.gd` (office_drone-Ring + Fake-Player-Orbit, 300 Mess-Frames, 2 Läufe <7% Abweichung):

| N Gegner | avg ms/Frame | p95 | max |
|---|---|---|---|
| 0 | 0.003 | — | — |
| 60 | 0.456 | 0.576 | 0.670 |
| 120 | 1.112 | 1.452 | — |
| 240 | 2.636 | 3.392 | 3.824 |
| 480 | 6.665 | 8.342 | 9.306 |
| 120 + 200 Projektile | 1.311 | — | — |

**Befunde:** Skalierung superlinear ~O(N^1.25–1.3) (per-Gegner-Kosten 7.6→13.9 µs bei N=60→480) — passt zu Enemy-Enemy-Broadphase (R5-PHYS-01). Projektile linear + billig (~1 µs/Stück). Einzel-Spike 6.1 ms schon in nackter Sim. Nackte Sim erklärt Ruckeln auf dem 5090-Rig NICHT allein → Spike-Cluster im Kill-Frame (R5-ALLOC-01/02/04 + R5-VFX-02) + Waffen-/VFX-Pipeline sind Mitverursacher; auf schwacher Hardware skaliert alles 5–10×.

**Abnahme-Kriterium R5-PHYS-01:** Bench erneut fahren → Skalierung fällt Richtung linear.

---

## Umsetzungs-Phasen

### Phase 2 — Quick-Win-Perf (11)
| # | ID | Impact/Effort | Achse | Kurz |
|---|----|---------------|-------|------|
| 1 | R5-ALLOC-01 | high/S | speed | EnemyQueryCache.invalidate() pro Kill → Dirty-Flag, max 1 Rescan/Physics-Frame |
| 2 | R5-PHYS-01 | high/M | speed | Trash-Enemy collision_mask 5→1 + Separation-Steering in enemy_base.gd (Bosse/Elites unverändert) |
| 3 | R5-ALLOC-02 | high/M | smoothness | Death-Splatter-VFX: Pool (ImpactVFX-Muster PERF-205) oder Cap (Gruppe `death_vfx`), Boss-Splatter ausgenommen |
| 4 | R5-PROJ-01 | medium/S | speed | 5 Waffen (buro_tacker, powerpoint, locher_shotgun, papier_shuriken, kabel_peitsche): instantiate() → Projectile.acquire(); **Landmine:** hit_enemy-Lambda-Connects bei kabel_peitsche/powerpoint vor Pooling entschärfen |
| 5 | R5-VFX-01 | medium/S | speed | impact_vfx.gd: static Textur-Cache (Pattern projectile.gd:_get_puff_texture 1:1) |
| 6 | R5-ALLOC-03 | medium/S | speed | corpo_drone_trail: Gradient einmal in _ready() statt pro Sample |
| 7 | R5-VFX-02 | medium/S | smoothness | spam_bot.gd: Cap _MAX_ACTIVE (4–6) + static ParticleProcessMaterial + SceneHelper.spawn_into_scene-Guard |
| 8 | R5-SPAWN-01 | medium/S | smoothness | arena_main.gd: Spawn-Warteschlange, max 2–3 Spawns/Tick statt bis 15/Frame; Koop-Pfad profitiert mit |
| 9 | R5-PROJ-03 | medium/M | speed | Orbiter-Trio (fallakte/schluesselband/spreadsheet): get_overlapping-Polling auf 10–15 Hz drosseln + Array-Reuse; gemeinsamer Tick-Helper |
| 10 | R5-PROJ-05 | low/S | speed | tacker_klammer: Partial-Selection + 400px-Prefilter + _split_candidates-Reuse (Pattern projectile.gd) |
| 11 | R5-BUS-01 | low/S | speed | unique_rootkit: get_children()-Scan → EnemyBase.hurtbox-Feld + Re-Entrancy-Guard `_in_splash` |

### Phase 4 — Politur (5)
| # | ID | Kurz |
|---|----|------|
| 12 | R5-HUD-01 | MMCHud Enemy-Arrows: Partial-Selection statt Dict-Allocs+Vollsort |
| 13 | R5-VFX-03 | destructible_decoration: static ShaderMaterial-Cache (arena_room_decorator-Pattern) |
| 14 | R5-ALLOC-04 | Meatcoins über XPGem-Pool-Muster |
| 15 | R5-PHYS-02 | enemy_base knockback length()→length_squared() (Konsistenz) |
| 16 | R5-ENEMY-02 | Support-Auren distance_squared_to-Helper (ft_projektmanager, gym_personal_trainer, kantine_bewertungs_bot, ds_integritaet) |

### Deferred (NICHT in dieser Runde)
- **R5-REND-01** (GPU-02-Rest, 444 Enemy/Boss-Sheets): mess-konditional — erst VRAM-Peak-Messung auf Matthias-Hardware.
- **R5-PHYS-03** (physics_interpolation aktivieren): nur mit visuellem A/B + Koop-Regressionstest — Matthias-Playtest nötig.
- Verworfen: R5-ENEMY-01 (toter Code), R5-DELTA-01 (widerlegt).

---

## Ausführungs-Gruppen (Datei-Konflikt-Management)

Parallel nur zwischen Gruppen mit disjunkten Dateien; innerhalb Gruppe sequenziell:

- **G1 (sequenziell, enemy_base.gd-Cluster):** R5-ALLOC-02 → R5-ALLOC-04 → R5-PHYS-02. Danach erst G2.
- **G2 (allein, nach G1):** R5-PHYS-01 (enemy_base.gd Steering + ~80 .tscn Mask-Änderung). Größtes Risiko: Klumpenbildung → Steering zwingend im selben Commit.
- **G3 (allein):** R5-ALLOC-01 (enemy_query_cache.gd) — verändert Sichtbarkeits-Timing toter Nodes für alle get_enemies()-Nutzer; Call-Sites guarden bereits mit is_instance_valid (verifiziert).
- **G4 (parallel):** R5-VFX-01, R5-VFX-02, R5-VFX-03, R5-ALLOC-03 (4 disjunkte Dateien).
- **G5 (parallel):** R5-PROJ-01, R5-PROJ-03, R5-PROJ-05 (disjunkte Waffen-Dateien).
- **G6 (parallel):** R5-SPAWN-01, R5-HUD-01, R5-BUS-01, R5-ENEMY-02 (disjunkte Dateien).

**Spike-Cluster-Zusammenhang:** R5-ALLOC-01/02/04 + R5-VFX-02 feuern im selben Massentod-Frame — zusammen plausibelste Erklärung der „Spike bei Effekt-Wellen"-Symptomatik.

## Test-Strategie

1. Pro Fix: minimaler statischer Check (Source-Contains ODER Logik-Unit-Test als SceneTree-Script; Landmine: keine Laufzeit-Autoload-Aufrufe headless, keine fragilen Literal-Erwartungen).
2. Nach jeder Gruppe: betroffene Suiten (`tests/run_all.sh`-Subset).
3. Am Ende: volle Suiten (Failure-Set muss identisch zur main-Baseline sein: 3 pre-existing Fails), `godot --editor --quit` exit 0, Bench-Re-Run (Erwartung: N=480 deutlich unter 6.6 ms avg, Skalierung ~linear nach R5-PHYS-01).
4. Koop-Constraint: keine RPC-/Replikations-Änderungen in den Fixes (verifiziert pro Finding); Koop-Suite bei Verdacht.

## Commits

Pro Finding ein Commit `perf(r5): [<ID>] <Kurzbeschreibung>`, Pathspec-Commit (`git commit -m msg -- <files>`), index.lock-Retry, NIE stash.

# MMC2D v0.4 — Continuous Improvement Loop Log (2026-12-18 → 2026-12-19 09:00)

**Project:** Meat Machine Cycle (`MMC2D_v0.4`, Godot `4.8.stable.arch_linux.6b1d9928d`)  
**Branch:** `main` (starting from `9ae6ea7`, local atomic commits only — no push/deploy)  
**Scope:** Gameplay, Features/UX, Performance/Speed, Stability/Lifecycle, Biomes/Wrap-Maps, Combat/Balance, Audio/VFX, Co-op, Tests & Data Integrity.  
**Methodology:** Iterative Review → Document Measure → Implement → Verify (automated tests + benchmarks + runtime log checks) → Local Commit → Next Loop.

---

## Loop 0 — Baseline Health Check & Discovery (`2026-12-18 13:57–14:01 CET`)

### System & Resources
- RAM: 60 GiB total, ~41 GiB available
- GPU: NVIDIA GeForce RTX 5090 (32.6 GiB total, ~28.8 GiB free)
- Godot: `4.8.stable.arch_linux.6b1d9928d`

### Baseline Test Suite Status
| Suite Category | Passed | Failed | Notable Baseline Findings |
|---|---|---|---|
| Godot Scene Suites (20 suites) | **20** | **0** | `tests/coop/run_tests.tscn` emits `ERROR: Unable to start the timer because it's not inside the scene tree`; `tests/upgrades/test_selection_unlocks_and_merge.tscn` leaks `2 RIDs of type "CanvasItem"`. |
| Godot Script Suites (15 suites) | **13** | **2** | 1) `tests/design_review/run_tests.gd`: 3 new EventBus signals missing from `docs/eventbus_domain_map_2026-06-01.md` (`map_quest_progressed`, `weapon_swap_offered`, `weapon_swap_chosen`).<br>2) `tests/server_boss/run_tests.gd`: static assert checks literal `has_revive_shield = true` in `server_room_main.gd` (refactored to `_instantiate_rack` + `has_revive`). |
| Python Regression Scripts (10 scripts) | **7** | **3** | `bug_report_regressions.py` (stale deleted file ref), `glitch_404_regressions.py` (refactored upgrade registration), `swarm_enemies_regressions.py` (`gym_kpi_monster.gd` CSV-derived HP scaling formula updated). |
| Pytest (`test_*.py`) | **4** | **0** | Clean. |

### Baseline Benchmarks
1. **Full Gameplay Benchmark (`tests/perf_opt/bench_gameplay.tscn`, headless, `arena_main.tscn`, Q-Route ON):**
   - **90 enemies (`baseline_90`):** `avg_fps=145.0`, `1%low=96.9`, `frame_ms avg=6.89 / p95=8.91 / p99=10.32 / max=11.51`, `proc=1.76ms`, `phys=4.25ms (max=4.59ms)`, `nodes=1836`
   - **240 enemies (`baseline_240`):** `avg_fps=145.0`, `1%low=89.9`, `frame_ms avg=6.90 / p95=10.66 / p99=11.12 / max=11.30`, `proc=1.07ms`, `phys=4.46ms (max=4.57ms)`, `nodes=3740`
2. **Entity Density Micro-Benchmark (`tests/perf_stability_r5/bench_entity_density.gd`, headless, 60 tps):**
   - `n=0`: `physics-cb avg=0.127ms max=1.579ms`
   - `n=60`: `physics-cb avg=1.481ms max=4.646ms`
   - `n=120`: `physics-cb avg=1.988ms max=6.987ms`
   - `n=240`: `physics-cb avg=3.041ms max=14.990ms`
   - `n=480`: `physics-cb avg=9.087ms max=29.127ms` (**superlinear 3× jump from 240→480 + 29ms spikes!**)
   - `n=120, p=200`: `physics-cb avg=3.286ms max=17.370ms`

### Initial Static & Doc Audit Hits
- **Broken runtime `res://` references:**
  - `scenes/vfx/hit_overlay_vfx.tscn:4` → missing `res://assets/weapons/hit.png` (null-deref crash risk in `hit_overlay_vfx.gd:25`)
  - `scripts/rooms/fleshtek_arena_main.gd:90` → missing `res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_surgery_table.png`
- **Localization completeness:** All 558 `Loc` keys exist in all 5 languages (`de`, `en`, `fr`, `it`, `es`), 0 missing keys in code.
- **Open doc/bug items verified:** Bug #43 death-source attribution gaps (`RunManager._on_player_damaged` ignores `null`/freed sources + `BugReporter` lacks `death_source`), `merger_megalith_boss.gd` missing `super._physics_process(delta)`, `tests/coop/run_tests.tscn` Timer-outside-tree error, `2 RIDs of type CanvasItem` leak in `test_selection_unlocks_and_merge.tscn`, plus deep Biomes/Wrap-Map & Core Gameplay audits underway.

---

## Improvement Loops

### Loop 1 — `IMP-001` Runtime Asset Integrity, SignalingClient Tree-Safety & Test Baseline Alignment (`2026-12-18 14:02 CET`)
- **Category:** Stability / Lifecycle / Asset Integrity / Test Health
- **Discovery:**
  1. `SignalingClient.start_polling()`, `_do_poll()`, `post_signal()`, and `clear_room()` (`scripts/coop/signaling_client.gd`) started `Timer` / called `HTTPRequest.request()` without checking `is_inside_tree()`, producing `Unable to start the timer because it's not inside the scene tree` and `ERR_UNCONFIGURED` engine errors when invoked pre-tree or during teardown.
  2. `scenes/vfx/hit_overlay_vfx.tscn:4` pointed to missing `res://assets/weapons/hit.png`, and `scripts/vfx/hit_overlay_vfx.gd:25` dereferenced `sprite.texture.get_size()` with no null guard (instant crash if spawned).
  3. `scripts/rooms/fleshtek_arena_main.gd:90` listed nonexistent `decoration_lab_flesh_surgery_table.png`.
  4. `tests/upgrades/test_selection_unlocks_and_merge.gd:282-287` instantiated two unparented `WeaponBase` (`Node2D`) nodes without freeing them, leaking 2 `CanvasItem` RIDs.
  5. Baseline test drift: `docs/eventbus_domain_map_2026-06-01.md` lacked the 6 new Map Quest / Weapon Swap signals; `tests/fixtures/design_review_2026_06_01/upgrade_pool_snapshot.json` predated the v0.4 `Überdruck-Kaliber` card merge; `tests/server_boss/test_server_boss_features.gd` checked pre-co-op literal `has_revive_shield = true`.
- **Implementation:**
  - `meat-machine-cycle/scripts/coop/signaling_client.gd`: Added `is_inside_tree()` guards across `post_signal()`, `start_polling()`, `_do_poll()`, and `clear_room()`, plus `_enter_tree()` auto-resume when polling was armed before entering the scene tree.
  - `meat-machine-cycle/scenes/vfx/hit_overlay_vfx.tscn` & `scripts/vfx/hit_overlay_vfx.gd`: Pointed texture to existing `res://assets/sfx/vfx_hit_blood.png` and added null-safety guards for `enemy`, `sprite`, and `sprite.texture`.
  - `meat-machine-cycle/scripts/rooms/fleshtek_arena_main.gd`: Removed dead `decoration_lab_flesh_surgery_table.png` entry.
  - `meat-machine-cycle/docs/eventbus_domain_map_2026-06-01.md`: Documented all 6 Map Quest & Weapon Swap signals.
  - `meat-machine-cycle/tests/fixtures/design_review_2026_06_01/upgrade_pool_snapshot.json`, `tests/server_boss/test_server_boss_features.gd`, `tests/upgrades/test_selection_unlocks_and_merge.gd`: Synced snapshot & co-op revive assertion and parented dummy `WeaponBase` nodes to fix RID leak.
- **Verification:**
  - `tests/design_review/run_tests.gd`: **PASS 1035 / FAIL 0** (was 5 failed)
  - `tests/server_boss/run_tests.gd`: **30 passed, 0 failed** (was 1 failed)
  - `tests/coop/run_tests.tscn`: **PASS 50 / FAIL 0** with **0 `ERROR:` lines** (was 4 engine errors)
  - `tests/upgrades/test_selection_unlocks_and_merge.tscn`: **79 passed, 0 failed** with **0 `CanvasItem` RID leaks** (was 2 leaked)
  - All 35 Godot test suites (15 script + 20 scene) are now **100% GREEN**.


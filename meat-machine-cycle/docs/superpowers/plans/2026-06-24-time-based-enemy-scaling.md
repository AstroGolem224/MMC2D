# Zeit-basiertes Gegner-Scaling — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Gegner werden über Zeit stärker — alle 60s linear +10% (HP + Kontaktschaden), rückwirkend auf alle lebenden Gegner inkl. Bosse, mit konfigurierbarem Cap, Reset pro Biom/Arena-Load.

**Architecture:** Ein neuer, pro Biom auf 1.0 zurückgesetzter `RunManager.enemy_time_scale_mult` (gestuft pro Minute via reine Formel in `EnemyTimeScaler`). Die Arena treibt ihn host-/SP-seitig aus dem bestehenden `_wave_timer`/`_arena_timer`. Jeder lebende Gegner wird per **idempotenter** `EnemyBase.apply_time_scale(target)` auf den aktuellen Faktor korrigiert (rückwirkend beim Minuten-Tick + per deferred Spawn-Stempel für neue Gegner). Im Koop ist der Faktor host-autoritativ und wird über das bestehende `run_state`-Broadcast an Clients gespiegelt; Clients wenden denselben Ziel-Faktor lokal idempotent an — kein per-Gegner-HP-RPC.

**Tech Stack:** Godot 4.x, GDScript. Headless-Tests via `SceneTree`-Runner (`godot --headless --path . --script res://tests/.../run_tests.gd`).

**Worktree:** `/home/itiger013/MMC/upbeat-easley-c23d0d/meat-machine-cycle` (Branch `claude/recursing-sammet-4de1d3`). Alle Pfade unten sind relativ zu diesem Verzeichnis.

**Spec:** `/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/2026-06-24-time-based-enemy-scaling-design.md`

---

## Datei-Struktur (Überblick)

**Neu:**
- `scripts/core/enemy_time_scaler.gd` — reine Mult-Formel + Helper zum Anwenden auf eine Gegner-Liste. Eine Verantwortung, headless-testbar.
- `tests/time_scaling/test_enemy_time_scaler.gd` — Test-Suite (Formel behavioral + Verdrahtung source-contains).
- `tests/time_scaling/run_tests.gd` — SceneTree-Runner für die Suite.

**Modifiziert:**
- `scripts/core/run_manager.gd` — Feld `enemy_time_scale_mult` + Default.
- `scripts/core/balance_config.gd` — 3 Exports (`per_min`/`cap`/`interval_s`) + Validierung.
- `scripts/enemies/enemy_base.gd` — `_applied_time_scale`, `apply_time_scale()`, deferred Spawn-Stempel.
- `scripts/rooms/wave_arena_main.gd` — `_time_scale_step`, `_reset_time_scaling()`, `_advance_time_scaling()`, Aufrufe in `_ready`/`_process`.
- `scripts/arena_main.gd` — Reset in `_ready`, Advance in `_process` (Office überschreibt beide ohne `super`).
- `scripts/coop/coop_manager.gd` — Feld im `_build_run_state()`, Client-Anwendung in `_rpc_sync_run_state()`.
- `tests/run_all.sh` — neue Suite in `SUITES`.

**Wichtige Konvention (aus Projekt-Memory):** `--import` fängt GDScript-Parse-Fehler NICHT. Nach jeder Datei-Änderung mit `godot --headless --editor --quit --path .` verifizieren, dass kein Parse-/Compile-Fehler im Log steht.

---

### Task 1: `EnemyTimeScaler` — reine Formel + Anwenden auf Gegner-Liste

**Files:**
- Create: `scripts/core/enemy_time_scaler.gd`
- Create: `tests/time_scaling/test_enemy_time_scaler.gd`
- Create: `tests/time_scaling/run_tests.gd`

- [ ] **Step 1: Runner schreiben**

Create `tests/time_scaling/run_tests.gd`:

```gdscript
## Zeit-Scaling Regressions-Runner.
## Lauf: godot --headless --path meat-machine-cycle --script res://tests/time_scaling/run_tests.gd
extends SceneTree

const SUITES: Array[String] = [
	"res://tests/time_scaling/test_enemy_time_scaler.gd",
]

var _done := false


func _process(_delta: float) -> bool:
	if _done:
		return true
	_done = true
	var total_passed := 0
	var total_failed := 0
	var all_failures: Array = []
	for path in SUITES:
		var script: GDScript = load(path)
		if script == null:
			total_failed += 1
			all_failures.append("%s: KONNTE NICHT GELADEN WERDEN" % String(path).get_file())
			continue
		var suite: Object = script.new()
		if not suite.has_method("run"):
			total_failed += 1
			all_failures.append("%s: kein run()" % String(path).get_file())
			continue
		var result: Dictionary = suite.run()
		total_passed += int(result.get("passed", 0))
		total_failed += int(result.get("failed", 0))
		for f in result.get("failures", []):
			all_failures.append("%s: %s" % [String(path).get_file(), f])
	print("─".repeat(50))
	print("TIME-SCALING TESTS: %d passed, %d failed" % [total_passed, total_failed])
	for f in all_failures:
		print("  FAIL: ", f)
	print("RESULT: ", "ALL_GREEN" if total_failed == 0 else "FAILED")
	quit(1 if total_failed > 0 else 0)
	return true
```

- [ ] **Step 2: Failing test schreiben** (nur die reine Formel — Verdrahtungs-Asserts kommen in Task 8)

Create `tests/time_scaling/test_enemy_time_scaler.gd`:

```gdscript
extends RefCounted
## Zeit-basiertes Gegner-Scaling: reine Formel (compute_mult/step_for).
## Verdrahtungs-Asserts (RunManager/BalanceConfig/EnemyBase/Arena/Coop) → Task 8.

const TS := preload("res://scripts/core/enemy_time_scaler.gd")

var _passed := 0
var _failures: Array[String] = []

func _ok(cond: bool, msg: String) -> void:
	if cond: _passed += 1
	else: _failures.append(msg)

func _approx(a: float, b: float, msg: String) -> void:
	_ok(absf(a - b) < 0.0001, "%s (got %f, want %f)" % [msg, a, b])


func run() -> Dictionary:
	_test_compute_mult_linear()
	_test_compute_mult_stepped()
	_test_compute_mult_cap()
	_test_compute_mult_guards()
	_test_step_for()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_compute_mult_linear() -> void:
	# per_min=0.10, cap=3.0, interval=60
	_approx(TS.compute_mult(0.0, 0.10, 3.0, 60.0), 1.0, "min0 = 1.0x")
	_approx(TS.compute_mult(60.0, 0.10, 3.0, 60.0), 1.1, "min1 = 1.1x")
	_approx(TS.compute_mult(300.0, 0.10, 3.0, 60.0), 1.5, "min5 = 1.5x")
	_approx(TS.compute_mult(600.0, 0.10, 3.0, 60.0), 2.0, "min10 = 2.0x")

func _test_compute_mult_stepped() -> void:
	# Innerhalb einer Minute konstant (gestuft, kein glatter Ramp).
	_approx(TS.compute_mult(59.9, 0.10, 3.0, 60.0), 1.0, "59.9s noch 1.0x")
	_approx(TS.compute_mult(60.1, 0.10, 3.0, 60.0), 1.1, "60.1s = 1.1x")
	_approx(TS.compute_mult(119.9, 0.10, 3.0, 60.0), 1.1, "119.9s noch 1.1x")

func _test_compute_mult_cap() -> void:
	_approx(TS.compute_mult(1200.0, 0.10, 3.0, 60.0), 3.0, "min20 = Cap 3.0x")
	_approx(TS.compute_mult(6000.0, 0.10, 3.0, 60.0), 3.0, "min100 bleibt Cap 3.0x")

func _test_compute_mult_guards() -> void:
	_approx(TS.compute_mult(120.0, 0.10, 3.0, 0.0), 1.0, "interval<=0 -> 1.0x (kein DivBy0)")
	_approx(TS.compute_mult(-5.0, 0.10, 3.0, 60.0), 1.0, "negative elapsed -> 1.0x")

func _test_step_for() -> void:
	_ok(TS.step_for(0.0, 60.0) == 0, "step 0s = 0")
	_ok(TS.step_for(59.0, 60.0) == 0, "step 59s = 0")
	_ok(TS.step_for(61.0, 60.0) == 1, "step 61s = 1")
	_ok(TS.step_for(125.0, 60.0) == 2, "step 125s = 2")
	_ok(TS.step_for(10.0, 0.0) == 0, "interval<=0 -> step 0")
```

- [ ] **Step 3: Test laufen lassen, FAIL erwarten**

Run: `godot --headless --path . --script res://tests/time_scaling/run_tests.gd`
Expected: FAIL — `enemy_time_scaler.gd` existiert noch nicht → "KONNTE NICHT GELADEN WERDEN" oder Lade-Fehler. (Falls `godot` nicht im PATH: `GODOT=/pfad/zu/godot godot ...`.)

- [ ] **Step 4: `EnemyTimeScaler` implementieren**

Create `scripts/core/enemy_time_scaler.gd`:

```gdscript
class_name EnemyTimeScaler
extends RefCounted
## Zeit-basiertes Gegner-Scaling (Time Pressure).
## Reine, headless-testbare Formel + Helper zum rückwirkenden Anwenden auf eine
## Gegner-Liste. KEIN Zustand hier — der aktuelle Faktor lebt in
## RunManager.enemy_time_scale_mult (SP) bzw. im gecachten Koop-run_state.

## Gestufter, linearer, gedeckelter Multiplikator.
## T(step) = min(1 + per_min * floor(elapsed/interval), cap). Pure.
static func compute_mult(elapsed_s: float, per_min: float, cap: float, interval_s: float) -> float:
	if interval_s <= 0.0:
		return 1.0
	var step := step_for(elapsed_s, interval_s)
	return minf(1.0 + per_min * float(step), cap)


## Anzahl voller Intervalle (Minuten) in elapsed — für die Tick-Erkennung. Pure.
static func step_for(elapsed_s: float, interval_s: float) -> int:
	if interval_s <= 0.0:
		return 0
	return maxi(0, int(floor(elapsed_s / interval_s)))


## Bringt alle übergebenen (lebenden) Gegner per idempotenter apply_time_scale()
## auf den Ziel-Faktor. Race-sicher (Doppelanwendung wird intern korrigiert).
static func apply_target(enemies: Array, target: float) -> void:
	for e in enemies:
		if is_instance_valid(e) and e.has_method("apply_time_scale"):
			e.apply_time_scale(target)
```

- [ ] **Step 5: Test laufen lassen, PASS erwarten**

Run: `godot --headless --path . --script res://tests/time_scaling/run_tests.gd`
Expected: `0 failed` und `RESULT: ALL_GREEN` (passed-Zahl = Summe der `_ok`/`_approx`-Aufrufe, ~16 — nicht hart prüfen, nur `0 failed`).

- [ ] **Step 6: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|enemy_time_scaler" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/core/enemy_time_scaler.gd tests/time_scaling/
git commit -m "feat(scaling): EnemyTimeScaler pure formula + unit tests"
```

---

### Task 2: `BalanceConfig` — Tuning-Parameter

**Files:**
- Modify: `scripts/core/balance_config.gd:18-25` (Exports), `:46-65` (`is_valid`)

- [ ] **Step 1: Exports ergänzen**

In `scripts/core/balance_config.gd`, nach Zeile 25 (`@export var enemy_damage_arena_factor: float = 3.2`) einfügen:

```gdscript

## Zeit-basiertes Gegner-Scaling (Time Pressure): pro Intervall +per_min (linear),
## gedeckelt bei cap. Reset pro Biom/Arena-Load. Betrifft HP + Kontaktschaden.
@export var enemy_time_scale_per_min: float = 0.10
@export var enemy_time_scale_cap: float = 3.0
@export var enemy_time_scale_interval_s: float = 60.0
```

- [ ] **Step 2: Validierung ergänzen**

In `scripts/core/balance_config.gd`, in `is_valid()` vor `return true` (aktuell Zeile 65) einfügen:

```gdscript
	if enemy_time_scale_per_min < 0.0:
		return false
	if enemy_time_scale_cap < 1.0:
		return false
	if enemy_time_scale_interval_s <= 0.0:
		return false
```

- [ ] **Step 3: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|balance_config" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/core/balance_config.gd
git commit -m "feat(scaling): BalanceConfig time-scale tuning params"
```

---

### Task 3: `RunManager` — Run-State-Feld

**Files:**
- Modify: `scripts/core/run_manager.gd:46` (Feld), `:148` (Default)

- [ ] **Step 1: Feld ergänzen**

In `scripts/core/run_manager.gd`, nach Zeile 46 (`var biome_xp_multiplier: float = 1.0`) einfügen:

```gdscript
## Zeit-basiertes Gegner-Scaling (Time Pressure): aktueller Multiplikator, von allen
## Gegnern beim Spawn gelesen + per Minuten-Tick rückwirkend angewandt. Reset pro Biom
## in Arena._ready (zusätzlich zum Per-Run-Default unten). Im Koop host-autoritativ
## und via CoopManager-run_state an Clients gespiegelt.
var enemy_time_scale_mult: float = 1.0
```

- [ ] **Step 2: Default im Reset-Vertrag ergänzen**

In `scripts/core/run_manager.gd`, in `_RUN_STATE_DEFAULTS` nach Zeile 148 (`"biome_xp_multiplier": 1.0,`) einfügen:

```gdscript
	"enemy_time_scale_mult": 1.0,
```

- [ ] **Step 3: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|run_manager" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/core/run_manager.gd
git commit -m "feat(scaling): RunManager.enemy_time_scale_mult run-state field"
```

---

### Task 4: `EnemyBase` — idempotente Skalierung + deferred Spawn-Stempel

**Files:**
- Modify: `scripts/enemies/enemy_base.gd:50` (Feld), `:139` (deferred Call), neue Methoden nach `_sync_contact_hitbox`

**Hintergrund:** `apply_time_scale(target)` korrigiert RELATIV zum bereits angewandten Faktor (`_applied_time_scale`). Dadurch sind Spawn-Stempel und Minuten-Tick race-sicher: egal in welcher Reihenfolge sie einen Gegner treffen, das Endresultat ist `Natur-HP × target`. HP-Prozentsatz bleibt erhalten (max+current werden gleich skaliert → HP-Bar-Füllung unverändert, kein HP-RPC nötig).

- [ ] **Step 1: Feld ergänzen**

In `scripts/enemies/enemy_base.gd`, nach Zeile 50 (`var outgoing_damage_multiplier: float = 1.0`) einfügen:

```gdscript
## Zeit-Scaling: aktuell auf HP/Kontaktschaden angewandter Faktor. apply_time_scale()
## korrigiert relativ hierzu (idempotent + race-sicher gegen Spawn-Stempel vs. Minuten-Tick).
var _applied_time_scale: float = 1.0
```

- [ ] **Step 2: deferred Spawn-Stempel in `_ready` registrieren**

In `scripts/enemies/enemy_base.gd`, `_ready()` endet aktuell mit `_sync_contact_hitbox()` (Zeile 138) und `_find_player()` (Zeile 139). Direkt nach Zeile 139 (`_find_player()`) einfügen:

```gdscript
	# Zeit-Scaling: aktuellen Time-Pressure-Faktor nach dem vollständigen _ready-Chain
	# anwenden. call_deferred läuft NACH etwaigen Boss-HP-Overrides (set_max_hp nach
	# super._ready()) → erfasst Normal-Gegner UND Bosse uniform, ohne Boss-Script-Edits.
	call_deferred("_apply_spawn_time_scale")
```

- [ ] **Step 3: Methoden implementieren**

In `scripts/enemies/enemy_base.gd`, direkt nach `_sync_contact_hitbox()` (endet Zeile 154) und vor `_exit_tree()` (Zeile 157) einfügen:

```gdscript

## Zeit-Scaling (Time Pressure): bringt HP (max+current) und Kontaktschaden auf das
## Ziel-Niveau `target` (= RunManager.enemy_time_scale_mult). Idempotent: korrigiert
## relativ zum bereits angewandten Faktor → race-sicher gegen gleichzeitigen
## Spawn-Stempel + Minuten-Tick, und mehrfacher Aufruf mit gleichem target ist No-op.
func apply_time_scale(target: float) -> void:
	if target <= 0.0 or is_equal_approx(target, _applied_time_scale):
		return
	var correction: float = target / _applied_time_scale
	_applied_time_scale = target
	if health_component:
		health_component.max_hp *= correction
		health_component.current_hp *= correction
	var hb := get_node_or_null("Hitbox")
	if hb and "damage" in hb:
		hb.damage *= correction


## Deferred am Spawn: liest den aktuellen Time-Pressure-Faktor (SP: RunManager;
## Koop: gecachter Host-run_state, identisch auf allen Peers) und stempelt diesen
## Gegner darauf. Bei Faktor 1.0 (Biom-Start) ein No-op.
func _apply_spawn_time_scale() -> void:
	if not is_inside_tree():
		return
	var t: float
	if CoopManager.is_coop():
		t = CoopManager.run_state_value("enemy_time_scale_mult", 1.0)
	elif RunManager:
		t = RunManager.enemy_time_scale_mult
	else:
		t = 1.0
	apply_time_scale(t)
```

- [ ] **Step 4: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|enemy_base" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/enemies/enemy_base.gd
git commit -m "feat(scaling): EnemyBase idempotent apply_time_scale + deferred spawn stamp"
```

---

### Task 5: `WaveArenaMain` — Treiber (Reset + Minuten-Advance)

**Files:**
- Modify: `scripts/rooms/wave_arena_main.gd:26` (Feld), `:124` (Reset in `_ready`), `:386` (Advance in `_process`), neue Methoden

- [ ] **Step 1: Step-Tracker-Feld ergänzen**

In `scripts/rooms/wave_arena_main.gd`, nach Zeile 26 (`var _wave_timer: float = 0.0`) einfügen:

```gdscript
## Zeit-Scaling: zuletzt angewandte Minute (Tick-Guard). Reset pro Biom in _reset_time_scaling().
var _time_scale_step: int = 0
```

- [ ] **Step 2: Reset im Host-Block von `_ready`**

In `scripts/rooms/wave_arena_main.gd`, der Host-Block beginnt bei Zeile 124 (`if not CoopManager.is_coop() or CoopManager.is_host():`). Als ERSTE Anweisung im Block (vor Zeile 125 `var arena_scale`) einfügen:

```gdscript
				_reset_time_scaling()
```

(Tab-Einrückung: dieselbe Tiefe wie `var arena_scale := ...` darunter. Dadurch trägt der `host_broadcast_run_state()`-Aufruf in Zeile 135 bereits den zurückgesetzten Faktor 1.0.)

- [ ] **Step 3: Advance im `_process`**

In `scripts/rooms/wave_arena_main.gd`, in `_process` direkt nach Zeile 386 (`_wave_timer += delta`) einfügen:

```gdscript
		# Zeit-Scaling host-/SP-autoritativ aus dem (pause-sicheren) _wave_timer treiben.
		if CoopManager.should_simulate():
			_advance_time_scaling(_wave_timer)
```

- [ ] **Step 4: Methoden implementieren**

In `scripts/rooms/wave_arena_main.gd`, ans Ende der Datei anhängen:

```gdscript

## Zeit-Scaling (Time Pressure): Reset auf 1.0 pro Biom/Arena-Load. Host/SP setzen den
## autoritativen RunManager-Wert; im Koop trägt der direkt folgende
## host_broadcast_run_state() in _ready den Wert an die Clients.
func _reset_time_scaling() -> void:
	_time_scale_step = 0
	if RunManager:
		RunManager.enemy_time_scale_mult = 1.0


## Pro Frame (host/SP): bei überschrittener Minutengrenze den neuen Faktor setzen und
## rückwirkend auf alle lebenden Gegner anwenden. Im Koop zusätzlich re-broadcasten.
func _advance_time_scaling(elapsed: float) -> void:
	if RunManager == null:
		return
	var bc := BalanceConfig.get_config()
	var step := EnemyTimeScaler.step_for(elapsed, bc.enemy_time_scale_interval_s)
	if step <= _time_scale_step:
		return
	_time_scale_step = step
	var new_mult := EnemyTimeScaler.compute_mult(
		elapsed, bc.enemy_time_scale_per_min, bc.enemy_time_scale_cap, bc.enemy_time_scale_interval_s)
	if is_equal_approx(new_mult, RunManager.enemy_time_scale_mult):
		return  # Cap erreicht / keine Änderung → kein Broadcast-Spam.
	RunManager.enemy_time_scale_mult = new_mult
	EnemyTimeScaler.apply_target(EnemyQueryCache.get_enemies(), new_mult)
	if CoopManager.is_coop() and CoopManager.is_host():
		CoopManager.host_broadcast_run_state()
```

- [ ] **Step 5: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|wave_arena_main" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/rooms/wave_arena_main.gd
git commit -m "feat(scaling): WaveArenaMain drives per-minute time-scaling + per-biome reset"
```

---

### Task 6: `arena_main` (Office) — eigener `_ready`/`_process` (kein `super`)

**Files:**
- Modify: `scripts/arena_main.gd:111` (Reset in `_ready`), `:365` (Advance in `_process`)

**Hintergrund:** `arena_main` `extends WaveArenaMain`, überschreibt aber `_ready` und `_process` komplett ohne `super`. Es erbt `_time_scale_step`, `_reset_time_scaling()` und `_advance_time_scaling()` aus Task 5 — hier nur die zwei Aufrufe nachziehen. Es nutzt `_arena_timer` statt `_wave_timer`.

- [ ] **Step 1: Reset im Host-Block von `_ready`**

In `scripts/arena_main.gd`, der Host-Block ist Zeile 103-115. Nach Zeile 111 (`RunManager.biome_damage_bonus = 0.0`) einfügen:

```gdscript
				_reset_time_scaling()
```

(Tab-Tiefe wie `RunManager.biome_damage_bonus = 0.0` darüber — vor dem `host_broadcast_run_state()` in Zeile 114-115, damit der Broadcast den Reset trägt.)

- [ ] **Step 2: Advance im `_process`**

In `scripts/arena_main.gd`, `_process` berechnet `_coop_sim` in Zeile 365. Direkt nach Zeile 365 (`var _coop_sim := ...`) einfügen:

```gdscript

	# Zeit-Scaling host-/SP-autoritativ aus dem (pause-sicheren) _arena_timer treiben.
	if _coop_sim:
		_advance_time_scaling(_arena_timer)
```

- [ ] **Step 3: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|arena_main" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/arena_main.gd
git commit -m "feat(scaling): wire time-scaling into Office arena (_ready reset + _process advance)"
```

---

### Task 7: Koop — Broadcast-Feld + Client-Anwendung

**Files:**
- Modify: `scripts/coop/coop_manager.gd:548` (`_build_run_state`), `:563` (`_rpc_sync_run_state`)

- [ ] **Step 1: Feld ins Broadcast-Dict**

In `scripts/coop/coop_manager.gd`, in `_build_run_state()` nach Zeile 548 (`"biome_damage_bonus": RunManager.biome_damage_bonus,`) einfügen:

```gdscript
		"enemy_time_scale_mult": RunManager.enemy_time_scale_mult,
```

- [ ] **Step 2: Client-Anwendung in `_rpc_sync_run_state`**

In `scripts/coop/coop_manager.gd`, `_rpc_sync_run_state` ist aktuell (Zeile 562-564):

```gdscript
@rpc("authority", "call_local", "reliable")
func _rpc_sync_run_state(state: Dictionary) -> void:
	_run_state = state
```

Ersetzen durch:

```gdscript
@rpc("authority", "call_local", "reliable")
func _rpc_sync_run_state(state: Dictionary) -> void:
	_run_state = state
	# Zeit-Scaling rückwirkend auf gespiegelte Gegner anwenden (Host hat lokal in
	# _advance_time_scaling bereits skaliert; Clients ziehen hier nach). apply_target
	# ist idempotent → mehrfache/Re-Broadcasts sind harmlos. Reset (t<=1.0, neues Biom)
	# überspringen — neue Szene hat keine alten Gegner.
	if not _is_host and is_inside_tree():
		var t: float = _run_state.get("enemy_time_scale_mult", 1.0)
		if t > 1.0:
			EnemyTimeScaler.apply_target(get_tree().get_nodes_in_group(&"enemy"), t)
```

- [ ] **Step 3: Parse-Check + Commit**

Run: `godot --headless --editor --quit --path . 2>&1 | grep -iE "SCRIPT ERROR|Parse Error|coop_manager" || echo "no parse errors"`
Expected: `no parse errors`

```bash
git add scripts/coop/coop_manager.gd
git commit -m "feat(scaling): replicate time-scale via run_state, clients apply idempotently"
```

---

### Task 8: Verdrahtungs-Regression (source-contains) + run_all

**Files:**
- Modify: `tests/time_scaling/test_enemy_time_scaler.gd` (Asserts ergänzen)
- Modify: `tests/run_all.sh` (Suite eintragen)

**Hintergrund:** Die Integration (Felder/Aufrufe in 6 Dateien) lässt sich headless nicht behavioral instanziieren (CharacterBody2D + Autoloads beim Boot). Wir sichern sie über Source-Contains-Asserts — gleiche Technik wie `tests/cloud_bosses` / `swarm_integration_regressions.py`.

- [ ] **Step 1: Source-Contains-Asserts ergänzen**

In `tests/time_scaling/test_enemy_time_scaler.gd`, `run()` erweitern. Ersetze den aktuellen `run()`-Body durch:

```gdscript
func run() -> Dictionary:
	_test_compute_mult_linear()
	_test_compute_mult_stepped()
	_test_compute_mult_cap()
	_test_compute_mult_guards()
	_test_step_for()
	_test_wiring_run_manager()
	_test_wiring_balance_config()
	_test_wiring_enemy_base()
	_test_wiring_wave_arena()
	_test_wiring_office_arena()
	_test_wiring_coop()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}
```

Und folgende Helfer + Tests ans Ende der Datei anhängen:

```gdscript

func _src(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return ""
	return f.get_as_text()

func _contains(path: String, needle: String, msg: String) -> void:
	_ok(_src(path).find(needle) != -1, "%s: '%s' fehlt in %s" % [msg, needle, path.get_file()])


func _test_wiring_run_manager() -> void:
	var p := "res://scripts/core/run_manager.gd"
	_contains(p, "var enemy_time_scale_mult", "RunManager-Feld")
	_contains(p, "\"enemy_time_scale_mult\": 1.0", "RunManager-Default")

func _test_wiring_balance_config() -> void:
	var p := "res://scripts/core/balance_config.gd"
	_contains(p, "enemy_time_scale_per_min", "BalanceConfig per_min")
	_contains(p, "enemy_time_scale_cap", "BalanceConfig cap")
	_contains(p, "enemy_time_scale_interval_s", "BalanceConfig interval")

func _test_wiring_enemy_base() -> void:
	var p := "res://scripts/enemies/enemy_base.gd"
	_contains(p, "func apply_time_scale", "EnemyBase.apply_time_scale")
	_contains(p, "call_deferred(\"_apply_spawn_time_scale\")", "EnemyBase deferred-Stempel")
	_contains(p, "_applied_time_scale", "EnemyBase applied-Feld")

func _test_wiring_wave_arena() -> void:
	var p := "res://scripts/rooms/wave_arena_main.gd"
	_contains(p, "func _advance_time_scaling", "WaveArena advance")
	_contains(p, "func _reset_time_scaling", "WaveArena reset")
	_contains(p, "_advance_time_scaling(_wave_timer)", "WaveArena process-call")
	_contains(p, "EnemyTimeScaler.apply_target", "WaveArena apply_target")

func _test_wiring_office_arena() -> void:
	var p := "res://scripts/arena_main.gd"
	_contains(p, "_advance_time_scaling(_arena_timer)", "Office advance-call")
	_contains(p, "_reset_time_scaling()", "Office reset-call")

func _test_wiring_coop() -> void:
	var p := "res://scripts/coop/coop_manager.gd"
	_contains(p, "\"enemy_time_scale_mult\": RunManager.enemy_time_scale_mult", "Coop broadcast-Feld")
	_contains(p, "EnemyTimeScaler.apply_target(get_tree().get_nodes_in_group(&\"enemy\")", "Coop client-apply")
```

- [ ] **Step 2: Test laufen lassen, PASS erwarten**

Run: `godot --headless --path . --script res://tests/time_scaling/run_tests.gd`
Expected: `0 failed` und `RESULT: ALL_GREEN` (jetzt inkl. Verdrahtungs-Asserts).

- [ ] **Step 3: Suite in run_all.sh eintragen**

In `tests/run_all.sh`, im `SUITES`-Array nach `"res://tests/spreadsheet_weapon/run_tests.gd"` einfügen:

```bash
	"res://tests/time_scaling/run_tests.gd"
```

- [ ] **Step 4: run_all laufen lassen (Regression-Gate)**

Run: `bash tests/run_all.sh 2>&1 | tail -30`
Expected: Alle Suiten grün; `time_scaling`-Block zeigt `ALL_GREEN`. (Vorbestehende main-Failures laut Projekt-Memory: `design_review` Domain-Map/biome-count/features — diese gelten als bekannt und blockieren nicht. Neue Suite muss grün sein.)

- [ ] **Step 5: Commit**

```bash
git add tests/time_scaling/test_enemy_time_scaler.gd tests/run_all.sh
git commit -m "test(scaling): wiring regression asserts + register suite in run_all"
```

---

### Task 9: Koop-2-Peer-Smoke (rückwirkende Replikation)

**Files:**
- Verwendet bestehende Koop-Smoke-Harness unter `tests/coop/integration/` (z.B. `run_arena_enemy_smoke.sh`).

**Ziel:** Verifizieren, dass (a) der Host `enemy_time_scale_mult` nach einer Minute hochsetzt + broadcastet, (b) der Client den Faktor im `_run_state` sieht, (c) gespiegelte Gegner auf beiden Seiten konsistente HP haben.

- [ ] **Step 1: Vorhandene Smoke-Harness sichten**

Run: `ls tests/coop/integration/ && sed -n '1,40p' tests/coop/integration/run_arena_enemy_smoke.sh`
Zweck: Muster verstehen (2 headless-Peers, deterministischer Enemy-NodePath, Assert-Mechanik). Den Time-Scale-Check an dieses Muster anlehnen.

- [ ] **Step 2: Smoke laufen lassen (Baseline, unverändert)**

Run: `bash tests/coop/integration/run_arena_enemy_smoke.sh 2>&1 | tail -20`
Expected: `PASS` (bestätigt, dass die Harness im aktuellen Worktree grundsätzlich läuft, bevor Time-Scale geprüft wird).

- [ ] **Step 3: Time-Scale-Assertion ergänzen**

Im Smoke-Szenario (host + client headless) nach simulierten ≥61s `_wave_timer`/`_arena_timer`:
- Host-Assert: `RunManager.enemy_time_scale_mult >= 1.1`
- Client-Assert: `CoopManager.run_state_value("enemy_time_scale_mult", 1.0) >= 1.1`
- Konsistenz-Assert: für einen replizierten Gegner `Enemy_<seq>` gilt `host.HealthComponent.max_hp ≈ client.HealthComponent.max_hp` (innerhalb 1%).

Falls die bestehende Harness keine Zeit vorspulen kann, stattdessen ein fokussierter Headless-Check: auf dem Host `RunManager.enemy_time_scale_mult = 1.3; CoopManager.host_broadcast_run_state()` setzen, dann auf dem Client `run_state_value(...) == 1.3` und (nach `EnemyTimeScaler.apply_target`) konsistente Gegner-HP prüfen.

- [ ] **Step 4: Smoke laufen lassen, PASS erwarten**

Run: `bash tests/coop/integration/run_arena_enemy_smoke.sh 2>&1 | tail -20`
Expected: `PASS` inkl. der neuen Time-Scale-Asserts.

- [ ] **Step 5: Commit**

```bash
git add tests/coop/integration/
git commit -m "test(scaling): coop 2-peer smoke asserts time-scale broadcast + HP consistency"
```

---

## Verifikations-Checkliste (manuell, nach allen Tasks)

- [ ] Im Spiel ein Biom starten, 60s warten → ein sichtbarer Gegner-„Puls" (alle Gegner +10%), HP-Bars (falls beschädigt) springen im %-Wert NICHT (max+current gleich skaliert).
- [ ] Nach 2 Minuten neue Spawns spürbar zäher; bei Minute 20 Plateau (Cap 3.0×).
- [ ] Biom abschließen → nächstes Biom startet wieder leicht (Faktor 1.0).
- [ ] Pause/Shop/Upgrade-Screen → Faktor steigt während Pause NICHT (Timer eingefroren).
- [ ] Boss-Spawn nach mehreren Minuten: Boss-HP und Boss-Kontaktschaden mitskaliert; Boss-Projektilschaden NICHT (Scope).
- [ ] PMTool-Task `60fa3045-7610-448e-9db2-b038b0203fd6` nach Done verschieben.

---

## Spec-Coverage-Selbstcheck

| Spec-Anforderung | Task |
|---|---|
| Linear +10%/min, Cap 3.0×, Intervall 60s, gestuft | Task 1 (Formel) + Task 2 (Params) |
| HP + Kontaktschaden, NICHT Projektil/Tempo | Task 4 (`apply_time_scale` skaliert nur max_hp/current_hp + Hitbox.damage) |
| Rückwirkend auf alle lebenden Gegner | Task 5 (`apply_target` beim Tick) + Task 7 (Client) |
| Neue Spawns auf aktuellem Stand | Task 4 (deferred Stempel) |
| Bosse inkludiert, ohne Boss-Edits | Task 4 (deferred nach Boss-HP-Override; Bosse in Gruppe „enemy") |
| Reset pro Biom/Arena-Load | Task 5 + Task 6 (`_reset_time_scaling` in beiden `_ready`) |
| Koop host-autoritativ, ein Float repliziert | Task 7 (`_build_run_state` + `_rpc_sync_run_state`) |
| Pause-sicher | Task 5/6 (Treiber aus `_wave_timer`/`_arena_timer`, die bei `get_tree().paused` einfrieren) |
| Cap verhindert Broadcast-Spam | Task 5 (`is_equal_approx`-Guard) |
| Tunbar in BalanceConfig | Task 2 |
| Tests | Task 1 (Formel), Task 8 (Verdrahtung), Task 9 (Koop) |

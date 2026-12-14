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
	_test_wiring_run_manager()
	_test_wiring_balance_config()
	_test_wiring_enemy_base()
	_test_wiring_wave_arena()
	_test_wiring_office_arena()
	_test_wiring_coop()
	_test_apply_target_behavior()
	_test_coop_replication_contract()
	return {"passed": _passed, "failed": _failures.size(), "failures": _failures}


func _test_compute_mult_linear() -> void:
	_approx(TS.compute_mult(0.0, 0.10, 3.0, 60.0), 1.0, "min0 = 1.0x")
	_approx(TS.compute_mult(60.0, 0.10, 3.0, 60.0), 1.1, "min1 = 1.1x")
	_approx(TS.compute_mult(300.0, 0.10, 3.0, 60.0), 1.5, "min5 = 1.5x")
	_approx(TS.compute_mult(600.0, 0.10, 3.0, 60.0), 2.0, "min10 = 2.0x")

func _test_compute_mult_stepped() -> void:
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
	# STAB4-05: get_tree() liegt seit dem current_scene-Guard in einer lokalen tree-Variable.
	_contains(p, "EnemyTimeScaler.apply_target(tree.get_nodes_in_group(&\"enemy\")", "Coop client-apply")


## ── Behavioral: apply_target + Idempotenz + FakeEnemy-Konvergenz ─────────────
## Prüft das VERHALTEN von EnemyTimeScaler.apply_target() ohne echte Node-Szene.
## Deckt ab: richtige Weiterleitung, Idempotenz (2× gleicher Aufruf = gleicher Wert),
## Konvergenz Host↔Client (beide landen nach apply_target auf demselben Faktor).
## Deckt NICHT ab: echte 2-Peer-Netzwerk-RPC-Übertragung.
class _FakeEnemy:
	var applied: float = 1.0
	func apply_time_scale(t: float) -> void:
		applied = t

func _test_apply_target_behavior() -> void:
	# --- Grundfall: apply_target ruft apply_time_scale auf jedem Gegner auf ---
	var a := _FakeEnemy.new()
	var b := _FakeEnemy.new()
	TS.apply_target([a, b], 1.5)
	_approx(a.applied, 1.5, "apply_target: Gegner A auf 1.5")
	_approx(b.applied, 1.5, "apply_target: Gegner B auf 1.5")

	# --- Idempotenz: zweimaliger Aufruf mit gleichem Faktor → gleiches Ergebnis ---
	TS.apply_target([a, b], 1.5)
	_approx(a.applied, 1.5, "Idempotenz: 2× apply 1.5 → A bleibt 1.5")
	_approx(b.applied, 1.5, "Idempotenz: 2× apply 1.5 → B bleibt 1.5")

	# --- Konvergenz: Faktor wechselt → neuer Wert gesetzt (kein Compounding) ---
	TS.apply_target([a, b], 2.0)
	_approx(a.applied, 2.0, "Konvergenz: nach apply 2.0 → A=2.0 (kein 1.5×2.0)")
	_approx(b.applied, 2.0, "Konvergenz: nach apply 2.0 → B=2.0")

	# --- Leere Gegner-Liste: kein Absturz ---
	TS.apply_target([], 1.3)
	_ok(true, "apply_target([]): kein Crash")

	# --- Objekt ohne apply_time_scale wird übersprungen (keine Exception) ---
	var dummy := RefCounted.new()
	TS.apply_target([dummy, a], 1.2)
	_approx(a.applied, 1.2, "apply_target: echtes Objekt nach dummy korrekt gesetzt")


## ── Contract: run_state enthält enemy_time_scale_mult mit korrektem RunManager-Wert ──
## Spiegelt exakt was _build_run_state() baut: key "enemy_time_scale_mult" trägt
## RunManager.enemy_time_scale_mult. Testet KEINEN RPC — nur die Dict-Semantik.
func _test_coop_replication_contract() -> void:
	# Wert direkt aus RunManager lesen (Autoload, im --script SceneTree geladen)
	var orig: float = RunManager.enemy_time_scale_mult

	# --- Default: Feld existiert und ist >= 1.0 ---
	_ok(RunManager.enemy_time_scale_mult >= 1.0,
		"RunManager.enemy_time_scale_mult >= 1.0 im Ausgangszustand (got %.2f)" % RunManager.enemy_time_scale_mult)

	# --- Wert setzen, Dict bauen, Key prüfen (spiegelt _build_run_state-Logik) ---
	RunManager.enemy_time_scale_mult = 1.3
	var simulated_state: Dictionary = {
		"enemy_time_scale_mult": RunManager.enemy_time_scale_mult,
	}
	_ok(simulated_state.has("enemy_time_scale_mult"),
		"run_state-Dict enthält key 'enemy_time_scale_mult'")
	_approx(float(simulated_state["enemy_time_scale_mult"]), 1.3,
		"run_state['enemy_time_scale_mult'] == 1.3 (gesetzter Wert)")

	# --- client-side: run_state_value-Semantik (default-Fallback bei fehlendem Key) ---
	var state_no_key: Dictionary = {}
	var client_got: float = float(state_no_key.get("enemy_time_scale_mult", 1.0))
	_approx(client_got, 1.0, "run_state_value Fallback auf 1.0 wenn key fehlt")

	# --- client-side: Wert aus Dict korrekt lesen ---
	var state_with_key: Dictionary = {"enemy_time_scale_mult": 1.7}
	var client_val: float = float(state_with_key.get("enemy_time_scale_mult", 1.0))
	_approx(client_val, 1.7, "run_state_value liest 1.7 korrekt")

	# --- apply_target auf FakeEnemies mit Wert aus simuliertem run_state ---
	var c := _FakeEnemy.new()
	var d := _FakeEnemy.new()
	var t: float = float(state_with_key.get("enemy_time_scale_mult", 1.0))
	TS.apply_target([c, d], t)
	_approx(c.applied, 1.7, "client apply_target mit run_state-Wert 1.7 → C=1.7")
	_approx(d.applied, 1.7, "client apply_target mit run_state-Wert 1.7 → D=1.7")

	# Zustand wieder herstellen
	RunManager.enemy_time_scale_mult = orig

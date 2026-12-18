class_name EnemyTimeScaler
extends RefCounted
## Zeit-basiertes Gegner-Scaling (Time Pressure).
## Reine, headless-testbare Formel + Helper zum rückwirkenden Anwenden auf eine
## Gegner-Liste. KEIN Zustand hier — der aktuelle Faktor lebt in
## RunManager.enemy_time_scale_mult (SP) bzw. im gecachten Koop-run_state.

## Gestufter, linearer, gedeckelter Multiplikator.
## T(step) = min(1 + per_min * floor(elapsed/interval), cap). Pure.
static func compute_mult(elapsed_s: float, per_min: float, cap: float, interval_s: float) -> float:
	if not is_finite(elapsed_s) or not is_finite(per_min) or not is_finite(cap) or not is_finite(interval_s) or interval_s <= 0.0:
		return 1.0
	var safe_cap := maxf(1.0, cap)
	var step := step_for(elapsed_s, interval_s)
	return clampf(1.0 + maxf(0.0, per_min) * float(step), 1.0, safe_cap)


## Anzahl voller Intervalle (Minuten) in elapsed — für die Tick-Erkennung. Pure.
static func step_for(elapsed_s: float, interval_s: float) -> int:
	if not is_finite(elapsed_s) or not is_finite(interval_s) or interval_s <= 0.0 or elapsed_s <= 0.0:
		return 0
	var raw_steps: float = floorf(elapsed_s / interval_s)
	if not is_finite(raw_steps):
		return 0
	return maxi(0, int(minf(raw_steps, 1_000_000.0)))


## Bringt alle übergebenen (lebenden) Gegner per idempotenter apply_time_scale()
## auf den Ziel-Faktor. Race-sicher (Doppelanwendung wird intern korrigiert).
static func apply_target(enemies: Array, target: float) -> void:
	if not is_finite(target) or target <= 0.0:
		return
	for e in enemies:
		if is_instance_valid(e) and e.has_method("apply_time_scale"):
			e.apply_time_scale(target)

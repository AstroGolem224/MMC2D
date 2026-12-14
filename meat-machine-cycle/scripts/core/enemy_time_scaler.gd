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

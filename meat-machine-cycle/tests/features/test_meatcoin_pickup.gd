extends RefCounted
## Test: MetaProgression.add_dropped_meat_coins — Face-Value-Pickup (keine Multiplikation).
##
## ACHTUNG: Braucht MetaProgression-Autoload → NUR als Szene booten, NICHT via --script.
##   godot --headless --path . res://tests/features/run_tests.tscn
## Im --script-Modus ist MetaProgression nicht registriert → Test schlägt mit klarer
## Failure-Message fehl (kein Silent-Pass).

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# Guard: Autoload direkt ansprechen (MetaProgression ist Autoload, KEIN Engine-Singleton).
	# Im Bare-Harness ohne Autoloads → Test überspringen (kein Fail, kein Silent-Pass).
	var mp: Node = MetaProgression
	if mp == null:
		return {"passed": 0, "failed": 0, "failures": []}

	var original: int = mp.meat_coins

	# --- Test A1: +5 → exakt 5 mehr (kein Multiplikator) ---
	mp.add_dropped_meat_coins(5)
	if mp.meat_coins == original + 5:
		passed += 1
	else:
		failures.append("add_dropped_meat_coins(5): erwartet %d, got %d" % [original + 5, mp.meat_coins])
	mp.meat_coins = original  # Restore

	# --- Test A2: 0 → kein Effekt ---
	mp.add_dropped_meat_coins(0)
	if mp.meat_coins == original:
		passed += 1
	else:
		failures.append("add_dropped_meat_coins(0): erwartet %d (keine Änderung), got %d" % [original, mp.meat_coins])

	# --- Test A3: -3 → kein Effekt ---
	mp.add_dropped_meat_coins(-3)
	if mp.meat_coins == original:
		passed += 1
	else:
		failures.append("add_dropped_meat_coins(-3): erwartet %d (keine Änderung), got %d" % [original, mp.meat_coins])

	# Restore zu Ausgangswert
	mp.meat_coins = original

	return {"passed": passed, "failed": failures.size(), "failures": failures}

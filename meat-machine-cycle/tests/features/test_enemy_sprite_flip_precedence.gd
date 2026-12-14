extends RefCounted
## Regression: Bit-Siphon (und jeder andere Hover-/Walk-Loop-Gegner mit
## default_flip_h=true) flog rueckwaerts, weil EnemyBase._physics_process
## seit R5-PHYS-01 mit set_physics_process_priority(1) NACH den Sprite-Kindern
## laeuft und deren praezise default_flip_h-Berechnung mit einem naiven
## `flip_h = velocity.x < 0.0` ueberschrieb. Fix: der Fallback in enemy_base.gd
## darf nur greifen, wenn der Sprite KEIN eigenes default_flip_h fuehrt.


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var base_src: String = load("res://scripts/enemies/enemy_base.gd").source_code
	if "not (\"default_flip_h\" in sprite)" in base_src:
		passed += 1
	else:
		failures.append("enemy_base._physics_process: flip_h-Fallback ueberschreibt wieder Sprites mit eigenem default_flip_h")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

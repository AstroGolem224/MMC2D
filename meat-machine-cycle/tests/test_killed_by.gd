extends SceneTree
## TDD-Test für "killed by"-Attribution im HealthComponent.
## Lauf: godot --headless --path . --script tests/test_killed_by.gd
## Exit-Code = Anzahl Failures (0 = grün).

func _initialize() -> void:
	var failures := 0

	# --- API-Existenz ---
	var probe := HealthComponent.new()
	if not probe.has_signal("killed_by"):
		push_error("FAIL: HealthComponent hat kein Signal 'killed_by'")
		failures += 1
	if not probe.has_method("get_killer"):
		push_error("FAIL: HealthComponent hat keine Methode 'get_killer'")
		failures += 1
	probe.free()

	if failures == 0:
		# --- Verhalten 1: killed_by feuert mit dem Angreifer; get_killer liefert ihn ---
		var hc := HealthComponent.new()
		hc.max_hp = 50.0
		root.add_child(hc)  # triggert _ready -> current_hp = 50
		var attacker := Node.new()
		attacker.name = "Attacker"
		root.add_child(attacker)
		var cap := {"fired": false, "killer": null}
		hc.killed_by.connect(func(killer: Node) -> void:
			cap["fired"] = true
			cap["killer"] = killer)
		hc.take_damage(999.0, attacker)
		if not cap["fired"]:
			push_error("FAIL: killed_by ist nicht gefeuert")
			failures += 1
		elif cap["killer"] != attacker:
			push_error("FAIL: killed_by killer falsch (erwartet Attacker)")
			failures += 1
		if hc.get_killer() != attacker:
			push_error("FAIL: get_killer() liefert nicht den Angreifer")
			failures += 1
		hc.free()
		attacker.free()

		# --- Verhalten 2: sourceloser Tick überschreibt keinen bekannten Angreifer ---
		var hc2 := HealthComponent.new()
		hc2.max_hp = 100.0
		root.add_child(hc2)
		var atk2 := Node.new()
		root.add_child(atk2)
		hc2.take_damage(5.0, atk2)   # bekannte Quelle gesetzt
		hc2.take_damage(5.0, null)   # sourceloser Tick -> darf nicht überschreiben
		if hc2.get_killer() != atk2:
			push_error("FAIL: sourceloser Tick hat last_damage_source überschrieben")
			failures += 1
		hc2.free()
		atk2.free()

	print("RESULT: %d failures" % failures)
	quit(failures)

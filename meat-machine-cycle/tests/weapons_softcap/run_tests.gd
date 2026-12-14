## Soft-Cap-Tests für den Waffen-Kampfpfad (SWARM-BUG-55).
## Statisch, keine Laufzeit-Autoload-Aufrufe. weapon_base.gd referenziert Autoloads
## und ist daher im --script-Modus nicht ladbar — die Helper-Formel wird hier 1:1
## über DamageCalculator/CharacterStats geprüft, plus Quelltext-Drift-Scan:
## kein Waffen-Skript darf wieder rohe st.crit_chance/st.damage_multiplier nutzen.
## Invoke: godot --headless --path meat-machine-cycle --script res://tests/weapons_softcap/run_tests.gd
extends SceneTree

const WEAPONS_DIR := "res://scripts/weapons/"

func _init() -> void:
	var failures: Array[String] = []
	var passed := 0

	# --- Formel-Checks (identisch zu WeaponBase.get_effective_damage_multiplier) ---
	var cap := 1.0 + CharacterStats.DAMAGE_PERCENT_SOFT_CAP  # 2.5

	# Unter dem Cap: Rohwert unverändert
	if is_equal_approx(DamageCalculator.apply_soft_cap(2.0, cap, 0.5), 2.0):
		passed += 1
	else:
		failures.append("mult unter Cap darf nicht verändert werden")

	# Genau am Cap: unverändert
	if is_equal_approx(DamageCalculator.apply_soft_cap(cap, cap, 0.5), cap):
		passed += 1
	else:
		failures.append("mult am Cap darf nicht verändert werden")

	# Über dem Cap: Diminishing Returns — 4.5 → 2.5 + 2.0*0.5 = 3.5
	if is_equal_approx(DamageCalculator.apply_soft_cap(4.5, cap, 0.5), 3.5):
		passed += 1
	else:
		failures.append("mult über Cap muss soft-gecappt sein (erwartet 3.5): %f"
				% DamageCalculator.apply_soft_cap(4.5, cap, 0.5))

	# Monotonie: mehr roh = mehr effektiv
	if DamageCalculator.apply_soft_cap(5.0, cap, 0.5) > DamageCalculator.apply_soft_cap(4.5, cap, 0.5):
		passed += 1
	else:
		failures.append("Soft Cap muss monoton steigen")

	# Crit-Soft-Cap (CharacterStats): 0.9 roh → 0.5 + 0.4*0.5 = 0.7
	var st := CharacterStats.new()
	st.crit_chance = 0.9
	if is_equal_approx(st.get_effective_crit_chance(), 0.7):
		passed += 1
	else:
		failures.append("Crit-Soft-Cap (0.9 roh → 0.7 erwartet): %f" % st.get_effective_crit_chance())

	# --- Drift-Scan: keine Rohwert-Nutzung im Kampfpfad ---
	var offenders: Array[String] = []
	var dir := DirAccess.open(WEAPONS_DIR)
	if dir == null:
		failures.append("Waffen-Verzeichnis nicht lesbar: %s" % WEAPONS_DIR)
	else:
		for fname in dir.get_files():
			if not fname.ends_with(".gd"):
				continue
			var text := FileAccess.get_file_as_string(WEAPONS_DIR + fname)
			var line_no := 0
			var prev_line := ""
			for line in text.split("\n"):
				line_no += 1
				var stripped := line.strip_edges()
				if stripped.begins_with("#") or stripped.begins_with("##"):
					continue
				# weapon_base.gd darf st.damage_multiplier nur innerhalb des
				# Soft-Cap-Helpers (apply_soft_cap-Aufruf, ggf. mehrzeilig) verwenden.
				if "st.damage_multiplier" in line \
						and "apply_soft_cap" not in line and "apply_soft_cap" not in prev_line:
					offenders.append("%s:%d (st.damage_multiplier roh)" % [fname, line_no])
				prev_line = line
				if "st.crit_chance" in line and "get_effective_crit_chance" not in line:
					offenders.append("%s:%d (st.crit_chance roh)" % [fname, line_no])
		if offenders.is_empty():
			passed += 1
		else:
			failures.append("Rohwert-Nutzung im Waffen-Kampfpfad (SWARM-BUG-55): %s" % ", ".join(offenders))

	print("---")
	print("PASS %d / FAIL %d" % [passed, failures.size()])
	for f in failures:
		print("  FAIL: %s" % f)
	quit(1 if failures.size() > 0 else 0)

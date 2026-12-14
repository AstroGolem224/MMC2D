extends RefCounted
## Bug #27: SHOCK-Status + 1-DPS-DOT für die Kabelpeitsche.

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# SHOCK ans Enum-Ende angehängt (Index 11) — Stabilität für serialisierte .tres.
	if StatusEffectData.StatusType.SHOCK == 11:
		passed += 1
	else:
		failures.append("SHOCK enum index != 11: %d" % StatusEffectData.StatusType.SHOCK)

	var sd := load("res://resources/status_effects/shock_data.tres") as StatusEffectData
	if sd == null:
		failures.append("shock_data.tres failed to load")
	else:
		if sd.status_type == StatusEffectData.StatusType.SHOCK:
			passed += 1
		else:
			failures.append("shock_data status_type wrong: %d" % sd.status_type)
		if is_equal_approx(sd.dps, 1.0):
			passed += 1
		else:
			failures.append("shock dps != 1.0: %f" % sd.dps)
		if is_equal_approx(sd.tick_rate, 0.5):
			passed += 1
		else:
			failures.append("shock tick_rate != 0.5: %f" % sd.tick_rate)
		if is_equal_approx(sd.duration, 3.0):
			passed += 1
		else:
			failures.append("shock duration != 3.0: %f" % sd.duration)
		# DOT pro Tick = dps * tick_rate * stacks (siehe status_effect_component._apply_dot).
		# 1.0 * 0.5 * 1 = 0.5 → über 3s Dauer / 0.5s Tick = 6 Ticks = 3.0 Gesamtschaden ≈ "1 DPS".
		if is_equal_approx(sd.dps * sd.tick_rate * 1.0, 0.5):
			passed += 1
		else:
			failures.append("shock DOT/tick != 0.5")

	# Tint/Freq/Priority müssen SHOCK kennen, sonst kein Icon/Tint.
	if StatusEffectComponent.TINT_COLORS.has(StatusEffectData.StatusType.SHOCK):
		passed += 1
	else:
		failures.append("TINT_COLORS missing SHOCK")
	if StatusEffectComponent.TINT_FREQ.has(StatusEffectData.StatusType.SHOCK):
		passed += 1
	else:
		failures.append("TINT_FREQ missing SHOCK")
	if StatusEffectData.StatusType.SHOCK in StatusEffectComponent.TINT_PRIORITY:
		passed += 1
	else:
		failures.append("TINT_PRIORITY missing SHOCK")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

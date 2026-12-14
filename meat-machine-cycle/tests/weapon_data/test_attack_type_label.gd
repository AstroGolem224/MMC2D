extends RefCounted

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var w := WeaponData.new()

	w.attack_type = WeaponData.AttackType.PROJECTILE
	if w.attack_type_label() == "Projektil":
		passed += 1
	else:
		failures.append("PROJECTILE label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.AOE
	if w.attack_type_label() == "AOE":
		passed += 1
	else:
		failures.append("AOE label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.MINION
	if w.attack_type_label() == "Minion":
		passed += 1
	else:
		failures.append("MINION label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.MELEE
	if w.attack_type_label() == "Nahkampf":
		passed += 1
	else:
		failures.append("MELEE label wrong: '%s'" % w.attack_type_label())

	return {"passed": passed, "failed": failures.size(), "failures": failures}

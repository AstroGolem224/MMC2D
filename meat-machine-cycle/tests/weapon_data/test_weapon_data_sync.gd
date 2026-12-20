extends RefCounted
## Verifies all 32 WeaponData resources load cleanly and stay synced with
## weapon script constants / balance caps.

func run() -> Dictionary:
	var passed := 0
	var failures: Array[String] = []

	var dir := DirAccess.open("res://resources/weapons")
	if dir == null:
		return {"passed": 0, "failed": 1, "failures": ["Cannot open res://resources/weapons"]}

	var loaded := 0
	dir.list_dir_begin()
	var fname := dir.get_next()
	while fname != "":
		if not dir.current_is_dir() and fname.ends_with(".tres"):
			var w := load("res://resources/weapons/" + fname) as WeaponData
			if w == null:
				failures.append("Failed to load WeaponData: %s" % fname)
			else:
				loaded += 1
				if w.damage > 0.0 and is_finite(w.damage):
					passed += 1
				else:
					failures.append("%s has invalid damage: %s" % [fname, w.damage])
				if w.fire_rate >= 0.0 and is_finite(w.fire_rate):
					passed += 1
				else:
					failures.append("%s has invalid fire_rate: %s" % [fname, w.fire_rate])
		fname = dir.get_next()
	dir.list_dir_end()

	if loaded >= 32:
		passed += 1
	else:
		failures.append("Expected >= 32 WeaponData resources, found %d" % loaded)

	var sg := load("res://resources/weapons/locher_shotgun_data.tres") as WeaponData
	if sg and is_equal_approx(sg.damage, 18.0):
		passed += 1
	else:
		failures.append("locher_shotgun damage expected 18.0, got %s" % (str(sg.damage) if sg else "null"))

	var kp := load("res://resources/weapons/kabel_peitsche_data.tres") as WeaponData
	if kp and is_equal_approx(kp.damage, 10.0):
		passed += 1
	else:
		failures.append("kabel_peitsche damage expected 10.0, got %s" % (str(kp.damage) if kp else "null"))

	var ak := load("res://resources/weapons/aktenkoffer_data.tres") as WeaponData
	if ak and is_equal_approx(ak.damage, AktenkofferWeapon.MELEE_DMG):
		passed += 1
	else:
		failures.append("aktenkoffer damage (%s) != MELEE_DMG (%s)" % [str(ak.damage) if ak else "null", str(AktenkofferWeapon.MELEE_DMG)])

	var sb := load("res://resources/weapons/schluesselband_data.tres") as WeaponData
	if sb and is_equal_approx(sb.damage, SchluesselBandWeapon.CONTACT_DMG):
		passed += 1
	else:
		failures.append("schluesselband damage (%s) != CONTACT_DMG (%s)" % [str(sb.damage) if sb else "null", str(SchluesselBandWeapon.CONTACT_DMG)])

	return {"passed": passed, "failed": failures.size(), "failures": failures}

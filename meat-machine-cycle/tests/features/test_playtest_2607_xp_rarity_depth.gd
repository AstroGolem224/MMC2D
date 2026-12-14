extends RefCounted
## PT-04: XP-Ausbeute und Upgrade-Rarity skalieren mit der Biom-Tiefe.
##
## Hintergrund: Beides war vorher wirkungslos.
##  - Die Tiefen-Skalierung der XP lief über EventBus.xp_multiplier_changed, emittiert im
##    _ready der Arena — also BEVOR _setup_xp_manager() den Empfänger überhaupt erzeugt.
##    Das Signal ging ins Leere, xp_multiplier blieb 1.0. Zusätzlich hätte
##    upgrade_manager.gd denselben Slot beim ersten XP-Bonus-Upgrade überschrieben.
##  - Die Rarity hing nur an Luck und Common-Streak. Bei realistischem luck ≈ 0.3 war die
##    Verteilung in Biom 9 identisch zu Biom 1 ("Goodies als würde man von lvl1 anfangen").


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# ── XP-Tiefenfaktor läuft über biome_xp_multiplier, nicht über das Signal ──
	for path: String in [
		"res://scripts/rooms/wave_arena_main.gd",
		"res://scripts/arena_main.gd",
		"res://scripts/main.gd",
	]:
		var src := FileAccess.get_file_as_string(path)
		var fname := path.get_file()
		if src.is_empty():
			failures.append("%s nicht lesbar" % fname)
			continue
		if "xp_multiplier_changed.emit(arena_scale)" in src:
			failures.append("PT-04: %s emittiert die Tiefen-Skalierung wieder als Signal (No-op, XPManager existiert noch nicht)" % fname)
		else:
			passed += 1
		if "RunManager.biome_xp_multiplier = arena_scale" in src:
			passed += 1
		else:
			failures.append("PT-04: %s setzt biome_xp_multiplier nicht aus arena_scale" % fname)

	# Cloud darf den Basiswert nicht überschreiben.
	var cloud := FileAccess.get_file_as_string("res://scripts/rooms/cloud_arena_main.gd")
	if "RunManager.biome_xp_multiplier *= 1.5" in cloud:
		passed += 1
	else:
		failures.append("PT-04: cloud_arena_main überschreibt den Biom-Tiefen-Faktor statt ihn zu multiplizieren")

	# XPManager muss im Koop den host-gebroadcasteten Wert lesen.
	var xpm := FileAccess.get_file_as_string("res://scripts/pickups/xp_manager.gd")
	if "run_state_value(\"biome_xp_multiplier\"" in xpm:
		passed += 1
	else:
		failures.append("PT-04: xp_manager liest biome_xp_multiplier im Koop nicht aus dem run_state")

	# ── Rarity-Tiefen-Shift ──
	var um_script: Script = load("res://scripts/upgrades/upgrade_manager.gd")
	var consts := um_script.get_script_constant_map()
	for key in ["DEPTH_COMMON_FALLOFF", "DEPTH_RARE_GAIN"]:
		if consts.has(key) and float(consts[key]) > 0.0:
			passed += 1
		else:
			failures.append("PT-04: UpgradeManager.%s fehlt oder <= 0" % key)

	var um_src := um_script.source_code
	if "func set_biome_depth(" in um_src:
		passed += 1
	else:
		failures.append("PT-04: UpgradeManager.set_biome_depth() fehlt")

	# Jeder Erzeugungspfad muss die Tiefe setzen (SP-Bootstrap + Koop-Attributed).
	var boot := FileAccess.get_file_as_string("res://scripts/core/arena_bootstrap.gd")
	if "um.set_biome_depth(" in boot and "func current_biome_depth(" in boot:
		passed += 1
	else:
		failures.append("PT-04: arena_bootstrap setzt die Biom-Tiefe beim UpgradeManager nicht")
	var cc := FileAccess.get_file_as_string("res://scripts/characters/character_controller.gd")
	if "_coop_upgrades.set_biome_depth(" in cc:
		passed += 1
	else:
		failures.append("PT-04: Koop-UpgradeManager bekommt keine Biom-Tiefe")

	# ── Verhaltensprobe: Gewichte müssen sich mit der Tiefe verschieben ──
	# Gegen die echte Funktion, nicht gegen einen Nachbau der Formel — ein Nachbau
	# bliebe grün, wenn jemand den Tiefen-Shift aus _get_rarity_weight entfernt.
	# _owner_stats ist null → luck = 0, _common_streak = 0 → kein Pity.
	var um: UpgradeManager = um_script.new()
	um.set_biome_depth(0)
	var common_d0: float = um._get_rarity_weight(UpgradeData.Rarity.COMMON)
	var rare_d0: float = um._get_rarity_weight(UpgradeData.Rarity.RARE)
	um.set_biome_depth(8)
	var common_d8: float = um._get_rarity_weight(UpgradeData.Rarity.COMMON)
	var rare_d8: float = um._get_rarity_weight(UpgradeData.Rarity.RARE)
	var common_base: float = common_d0
	um.free()
	if common_d8 < common_d0 and rare_d8 > rare_d0:
		passed += 1
	else:
		failures.append("PT-04: Tiefen-Shift wirkt nicht (COMMON %.2f→%.2f, RARE %.2f→%.2f)" % [common_d0, common_d8, rare_d0, rare_d8])

	# COMMON darf nicht unter den Boden fallen und nicht negativ werden.
	if common_d8 >= common_base * 0.4 - 0.001:
		passed += 1
	else:
		failures.append("PT-04: COMMON-Boden (40%%) unterschritten: %.2f" % common_d8)

	return {"passed": passed, "failed": failures.size(), "failures": failures}

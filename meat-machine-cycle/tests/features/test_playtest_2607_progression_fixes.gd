extends RefCounted
## Playtest-Fixes 20.07.26 (Report Unedjis) — Contract-Tests gegen Rückfall.
##
## Abgedeckt:
##  PT-01  CEO-Arena: Boss-Wellen-Index darf nur bei erfolgreichem Spawn hochzählen,
##         plus Watchdog gegen einen verwaisten Boss-Zähler (Hard-Lock im Penthouse).
##  PT-03  Kein zeitbasiertes Auto-Upgrade mehr in den Wave-Arenen — Upgrades kommen
##         ausschließlich aus Level-Ups.
##  PT-05/06 PUSS-Carry-Over: nur gekaufte Upgrades wandern ins nächste Biom, und
##         zwar mit genau EINEM Stack statt der kompletten Stufenkette.


func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# ── PT-03: Auto-Upgrade-Timer ist raus ──
	var wave_src := FileAccess.get_file_as_string("res://scripts/rooms/wave_arena_main.gd")
	if wave_src.is_empty():
		failures.append("wave_arena_main.gd nicht lesbar")
	else:
		# Der Konstantenname darf im Kommentar stehen (dokumentiert warum er weg ist),
		# aber es darf keine Deklaration und keinen Timer mehr geben.
		if "const UPGRADE_OFFER_INTERVAL" in wave_src:
			failures.append("PT-03: UPGRADE_OFFER_INTERVAL wieder deklariert — Auto-Upgrade-Timer zurück")
		else:
			passed += 1
		if "_upgrade_timer" in wave_src:
			failures.append("PT-03: _upgrade_timer wieder da — Upgrades müssen aus Level-Ups kommen")
		else:
			passed += 1

	# ── PT-01: CEO-Boss-Wellen ──
	var ceo_src := FileAccess.get_file_as_string("res://scripts/rooms/ceo_arena_main.gd")
	if ceo_src.is_empty():
		failures.append("ceo_arena_main.gd nicht lesbar")
	else:
		if "func _spawn_boss_wave(idx: int) -> bool:" in ceo_src:
			passed += 1
		else:
			failures.append("PT-01: _spawn_boss_wave meldet keinen Erfolg zurück (-> bool)")
		if "if _spawn_boss_wave(_boss_wave_index):" in ceo_src:
			passed += 1
		else:
			failures.append("PT-01: _boss_wave_index zählt wieder unbedingt hoch — fehlgeschlagener Spawn verbrennt die Welle")
		if "func _watchdog_bosses_alive(" in ceo_src and "get_nodes_in_group(\"boss\")" in ceo_src:
			passed += 1
		else:
			failures.append("PT-01: Watchdog gegen verwaisten Boss-Zähler fehlt")

	# ── PT-05/06: PUSS-Carry-Over ──
	var puss_src := FileAccess.get_file_as_string("res://scripts/ui/post_biome_selection_controller.gd")
	if puss_src.is_empty():
		failures.append("post_biome_selection_controller.gd nicht lesbar")
	else:
		# Die alte Fassung erase-te NUR bei nicht gekauften Upgrades und liess damit
		# jeden Stack eines gekauften Upgrades stehen.
		var old_pattern := "if not _bought.has(ud.upgrade_id):\n\t\t\t\tRunManager.applied_upgrade_ids.erase("
		if old_pattern in puss_src:
			failures.append("PT-05/06: alter Carry-Over zurück — gekaufte Upgrades behalten alle Stacks")
		else:
			passed += 1
		if "_readded" in puss_src and "RunManager.applied_upgrade_ids.append(ud.upgrade_id)" in puss_src:
			passed += 1
		else:
			failures.append("PT-05: gekaufte Upgrades werden nicht mit genau einem Stack neu eingetragen")

	# ── Verhaltensprobe für die Carry-Over-Regel (reine Listenlogik, ohne Szene) ──
	# Biom-Drops: 3x "projektil" (gekauft), 2x "tempo" (nicht gekauft).
	# Zusätzlich ein Alt-Upgrade aus einem früheren Biom, das unangetastet bleiben muss.
	var applied: Array[StringName] = [&"altes_upgrade", &"projektil", &"tempo", &"projektil", &"tempo", &"projektil"]
	var drops: Array[StringName] = [&"projektil", &"tempo", &"projektil", &"tempo", &"projektil"]
	var bought := {&"projektil": true}
	for uid in drops:
		applied.erase(uid)
	var readded := {}
	for uid in drops:
		if bought.has(uid) and not readded.has(uid):
			readded[uid] = true
			applied.append(uid)
	var expected: Array[StringName] = [&"altes_upgrade", &"projektil"]
	if applied == expected:
		passed += 1
	else:
		failures.append("PT-05/06: Carry-Over-Regel liefert %s statt [altes_upgrade, projektil]" % str(applied))

	return {"passed": passed, "failed": failures.size(), "failures": failures}

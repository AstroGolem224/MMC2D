## Tests für RunManager.biome_drops — prüft Tracking und Reset.
## Ohne Autoload-Kontext: RunManager wird direkt instanziiert.
extends RefCounted

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- Setup: RunManager-Instanz direkt, kein Autoload ---
	var rm := Node.new()
	rm.set_script(load("res://scripts/core/run_manager.gd"))
	# _reset_state() über direkte Methode aufrufen
	rm.call("_reset_state")

	# --- Test 1: biome_drops leer nach Reset ---
	var drops: Array = rm.get("biome_drops")
	if drops != null and drops.is_empty():
		passed += 1
	else:
		failures.append("biome_drops not empty after _reset_state: %s" % str(drops))

	# --- Test 2: _on_upgrade_collected trägt UpgradeData ein ---
	var ud := UpgradeData.new()
	ud.upgrade_id = &"test_upgrade"
	ud.rarity = UpgradeData.Rarity.COMMON
	rm.call("_on_upgrade_collected", ud)
	var drops2: Array = rm.get("biome_drops")
	if drops2.size() == 1 and drops2[0] == ud:
		passed += 1
	else:
		failures.append("biome_drops should have 1 entry after collect, got: %d" % drops2.size())

	# --- Test 3: applied_upgrade_ids auch befüllt ---
	var ids: Array = rm.get("applied_upgrade_ids")
	if ids.has(&"test_upgrade"):
		passed += 1
	else:
		failures.append("applied_upgrade_ids missing test_upgrade: %s" % str(ids))

	# --- Test 4: Reset leert biome_drops ---
	rm.call("_reset_state")
	var drops3: Array = rm.get("biome_drops")
	if drops3.is_empty():
		passed += 1
	else:
		failures.append("biome_drops not cleared after second _reset_state")

	rm.free()
	return {"passed": passed, "failed": failures.size(), "failures": failures}

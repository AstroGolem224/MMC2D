extends RefCounted
## Tests der deterministischen Roster-Logik (CoopManager.build_roster/roster_index).
## Als Szene booten (run_tests.tscn), nicht via --script.

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# build_roster sortiert deterministisch + int-konvertiert.
	var r: Array = CoopManager.build_roster([783142327, 1, 42])
	if r == [1, 42, 783142327]:
		passed += 1
	else:
		failures.append("build_roster: erwartet [1,42,783142327], got %s" % str(r))

	# Leerer Input → leerer Roster.
	if CoopManager.build_roster([]).is_empty():
		passed += 1
	else:
		failures.append("build_roster([]) sollte leer sein")

	# Host immer Slot 0 (kleinste ID = 1).
	var r2: Array = CoopManager.build_roster([55, 1, 9])
	if r2.size() == 3 and r2[0] == 1:
		passed += 1
	else:
		failures.append("build_roster: Host (1) sollte Slot 0 sein, got %s" % str(r2))

	# SP-Schutz: ohne Session ist der Roster leer, local_peer_id == 1.
	if CoopManager.get_roster().is_empty() and CoopManager.local_peer_id() == 1:
		passed += 1
	else:
		failures.append("SP-Schutz: leerer Roster + local_peer_id==1 erwartet")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

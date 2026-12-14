extends RefCounted
## Unit-Tests für die REINE Koop-Logik (CoopManager).
## Testet statische Pure-Funktionen + die Singleplayer-Schutz-Invariante.
## Booten als Szene (run_tests.tscn), NICHT via --script — CoopManager ist Autoload.

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- HP-Skalierungsformel: +1 Spieler = +100 % HP ---
	var cases := {1: 1.0, 2: 2.0, 3: 3.0, 4: 4.0}
	for n: int in cases:
		var got: float = CoopManager.compute_hp_scale_factor(n)
		if is_equal_approx(got, cases[n]):
			passed += 1
		else:
			failures.append("hp_scale_factor(%d): erwartet %.1f, got %.2f" % [n, cases[n], got])

	# --- Untergrenze: 0 oder negative Spielerzahl → Faktor 1.0 (nie < 1) ---
	if is_equal_approx(CoopManager.compute_hp_scale_factor(0), 1.0):
		passed += 1
	else:
		failures.append("hp_scale_factor(0): erwartet 1.0, got %.2f" % CoopManager.compute_hp_scale_factor(0))

	# --- Versions-Kompatibilität ---
	if CoopManager.is_version_compatible(CoopManager.PROTOCOL_VERSION):
		passed += 1
	else:
		failures.append("is_version_compatible(eigene Version) sollte true sein")
	if not CoopManager.is_version_compatible("fremde-version-xyz"):
		passed += 1
	else:
		failures.append("is_version_compatible(fremde Version) sollte false sein")

	# --- SINGLEPLAYER-SCHUTZ-INVARIANTE (kritisch) ---
	# Frischer Autoload, keine Session: is_coop()==false, should_simulate()==true,
	# player_count()==1, hp_scale_factor()==1.0.
	if CoopManager.is_coop() == false:
		passed += 1
	else:
		failures.append("SP-Schutz: is_coop() sollte ohne Session false sein")
	if CoopManager.should_simulate() == true:
		passed += 1
	else:
		failures.append("SP-Schutz: should_simulate() sollte ohne Session true sein")
	if CoopManager.player_count() == 1:
		passed += 1
	else:
		failures.append("SP-Schutz: player_count() sollte ohne Session 1 sein, got %d" % CoopManager.player_count())
	if is_equal_approx(CoopManager.hp_scale_factor(), 1.0):
		passed += 1
	else:
		failures.append("SP-Schutz: hp_scale_factor() sollte ohne Session 1.0 sein")

	# --- Roster-basierte player_count() + hp_scale_factor() ---
	# Simuliert: Session aktiv (_active), Roster von Host broadcast erhalten ([1, 2]).
	# _roster und _active sind GDScript-"private" aber von außen erreichbar — direktes Setzen
	# ist der sauberste Weg ohne Netz-Infrastruktur im headless Test aufzubauen.
	var saved_active: bool = CoopManager._active
	var saved_roster: Array[int] = CoopManager._roster.duplicate()
	CoopManager._active = true
	CoopManager._roster = [1, 2]
	var pc: int = CoopManager.player_count()
	var hf: float = CoopManager.hp_scale_factor()
	CoopManager._active = saved_active
	CoopManager._roster = saved_roster
	if pc == 2:
		passed += 1
	else:
		failures.append("roster player_count(): erwartet 2, got %d" % pc)
	if is_equal_approx(hf, 2.0):
		passed += 1
	else:
		failures.append("roster hp_scale_factor(): erwartet 2.0, got %.2f" % hf)

	# --- M5-Politur: Arena-Ready-Gate Timeout-Fallback ---
	# Host, Roster [1,2], nur Peer 1 (Host) hat ack'ed; Peer 2 meldet nie.
	var s_active: bool = CoopManager._active
	var s_host: bool = CoopManager._is_host
	var s_roster: Array[int] = CoopManager._roster.duplicate()
	var s_ready: Dictionary = CoopManager._arena_ready_peers.duplicate()
	var s_deadline: int = CoopManager._arena_ready_deadline_ms
	CoopManager._active = true
	CoopManager._is_host = true
	CoopManager._roster = [1, 2]
	CoopManager._arena_ready_peers = {1: true}
	# Vor Deadline: nicht alle ready → false.
	CoopManager._arena_ready_deadline_ms = Time.get_ticks_msec() + 60000
	var before_deadline: bool = CoopManager.all_peers_arena_ready()
	# Nach Deadline: fehlender Peer 2 wird erzwungen → true, Deadline genullt.
	CoopManager._arena_ready_deadline_ms = Time.get_ticks_msec() - 1
	var after_deadline: bool = CoopManager.all_peers_arena_ready()
	var forced_peer2: bool = CoopManager._arena_ready_peers.has(2)
	var deadline_cleared: bool = CoopManager._arena_ready_deadline_ms == 0
	# SP-Invariante: ohne Session immer true.
	CoopManager._active = false
	var sp_true: bool = CoopManager.all_peers_arena_ready()
	CoopManager._active = s_active
	CoopManager._is_host = s_host
	CoopManager._roster = s_roster
	CoopManager._arena_ready_peers = s_ready
	CoopManager._arena_ready_deadline_ms = s_deadline
	if not before_deadline:
		passed += 1
	else:
		failures.append("ready-gate: vor Deadline sollte false sein (Peer 2 fehlt)")
	if after_deadline:
		passed += 1
	else:
		failures.append("ready-gate: nach Deadline sollte true sein (Timeout-Fallback)")
	if forced_peer2:
		passed += 1
	else:
		failures.append("ready-gate: fehlender Peer 2 sollte nach Timeout erzwungen ready sein")
	if deadline_cleared:
		passed += 1
	else:
		failures.append("ready-gate: Deadline sollte nach Timeout-Fallback auf 0 stehen (one-shot)")
	if sp_true:
		passed += 1
	else:
		failures.append("ready-gate: SP (not _active) muss all_peers_arena_ready()==true liefern")

	# --- Room-Code-Generator (Internet-Lobby): 6 Zeichen, nur erlaubtes Alphabet, variabel ---
	var alphabet := "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
	var codes := {}
	var code_ok := true
	for _i in 50:
		var code: String = CoopManager.generate_room_code()
		codes[code] = true
		if code.length() != 6:
			code_ok = false
		for ch in code:
			if not alphabet.contains(ch):
				code_ok = false
	if code_ok:
		passed += 1
	else:
		failures.append("generate_room_code: erwartet 6 Zeichen aus '%s'" % alphabet)
	if codes.size() > 1:
		passed += 1
	else:
		failures.append("generate_room_code: 50 Codes alle identisch (kein Zufall)")

	return {"passed": passed, "failed": failures.size(), "failures": failures}

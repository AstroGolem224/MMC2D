extends RefCounted
## Logik-Test für [R4-CPU-02]: CharacterController._net_input_send_due() — Dirty-Check
## + Keepalive für den Input-RPC. Echter Packet-Loss ist headless nicht simulierbar;
## stattdessen wird hier die Keepalive-GARANTIE geprüft: nach spätestens
## NET_INPUT_KEEPALIVE_TICKS unveränderten Ticks wird erneut gesendet — d.h. ein
## verlorenes Stop-Paket (unreliable_ordered) wird garantiert re-sendet, der Host
## bleibt nie dauerhaft auf altem Bewegungsvektor. Der Controller wird NICHT in den
## Tree gehängt (kein _ready/_enter_tree, kein Multiplayer-Peer nötig).

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var keepalive: int = CharacterController.NET_INPUT_KEEPALIVE_TICKS
	if keepalive >= 10 and keepalive <= 15:
		passed += 1
	else:
		failures.append("NET_INPUT_KEEPALIVE_TICKS sollte 10-15 sein (Plan), got %d" % keepalive)

	var c := CharacterController.new()

	# --- 1. Erster Tick sendet garantiert (auch bei Stillstand ZERO) ---
	if c._net_input_send_due(Vector2.ZERO):
		passed += 1
	else:
		failures.append("erster Tick: Initial-Send muss durchgehen")

	# --- 2. Dirty-Check: unveränderter Input direkt danach wird unterdrückt ---
	if not c._net_input_send_due(Vector2.ZERO):
		passed += 1
	else:
		failures.append("unveränderter Input direkt nach Send darf nicht senden")

	# --- 3. Keepalive-Garantie: Ticks 2..K-1 still, Tick K sendet erneut ---
	# (Tick 1 nach dem Send war Check 2.) Simuliert den Packet-Loss-Fall: spätestens
	# nach K unveränderten Ticks geht der Vektor erneut raus.
	var quiet_ok := true
	for i in range(2, keepalive):
		if c._net_input_send_due(Vector2.ZERO):
			quiet_ok = false
	if quiet_ok:
		passed += 1
	else:
		failures.append("Ticks 2..%d: kein Send vor Ablauf des Keepalive erwartet" % (keepalive - 1))
	if c._net_input_send_due(Vector2.ZERO):
		passed += 1
	else:
		failures.append("Tick %d: Keepalive-Re-Send muss feuern" % keepalive)

	# --- 4. Input-Änderung sendet SOFORT (Zähler frisch nach Keepalive-Send) ---
	if c._net_input_send_due(Vector2.RIGHT):
		passed += 1
	else:
		failures.append("geänderter Input muss sofort senden (Dirty-Check)")

	# --- 5. Stop-Befehl (RIGHT → ZERO) sendet sofort ---
	if c._net_input_send_due(Vector2.ZERO):
		passed += 1
	else:
		failures.append("Stop-Befehl (Änderung auf ZERO) muss sofort senden")

	# --- 6. Ratenreduktion: 10*K unveränderte Ticks → genau 10 Sends statt 10*K ---
	var sends := 0
	for i in 10 * keepalive:
		if c._net_input_send_due(Vector2.ZERO):
			sends += 1
	if sends == 10:
		passed += 1
	else:
		failures.append("Stillstand-Rate: erwartet 10 Sends in %d Ticks, got %d" % [10 * keepalive, sends])

	c.free()
	return {"passed": passed, "failed": failures.size(), "failures": failures}

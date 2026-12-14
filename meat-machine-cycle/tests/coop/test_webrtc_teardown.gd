extends RefCounted
## Unit-Test für [GC-03]: WebRTCTransport.teardown() muss die in _make_conn() verdrahteten
## .bind()-Signal-Closures lösen und _conns leeren — sonst akkumulieren bei Join-Retries
## (Internet-Koop-Timeout → neuer Versuch) tote WebRTCPeerConnection-Objekte bis Prozessende.
## Booten als Szene (run_tests.tscn) — braucht die webrtc-GDExtension, aber keine Autoloads.
## Kein echtes Signaling: SignalingClient zeigt auf eine tote localhost-Adresse. Die Nodes
## bleiben bewusst AUSSERHALB des Trees (root ist während _ready busy) — die dadurch
## geloggten Timer-/HTTPRequest-Fehler aus start_polling() sind erwartet und harmlos.

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var sig := SignalingClient.new()
	sig.configure("http://127.0.0.1:9", "test-key")

	# --- 1. Join-Versuch: genau eine Verbindung (Offerer → Host, Peer 1) ---
	var t1 := WebRTCTransport.new()
	t1.join(sig, "GC03TEST")
	var conn1: WebRTCPeerConnection = t1._conns.get(1)
	if t1._conns.size() == 1 and conn1 != null:
		passed += 1
	else:
		failures.append("join(): erwartet _conns.size()==1, got %d" % t1._conns.size())
	if conn1 != null and conn1.session_description_created.is_connected(t1._on_session.bind(1)):
		passed += 1
	else:
		failures.append("join(): session_description_created sollte verbunden sein")

	# --- Simulierter Timeout: teardown() wie in coop_manager._teardown_net() vor queue_free() ---
	t1.teardown()
	if t1._conns.is_empty():
		passed += 1
	else:
		failures.append("teardown(): _conns sollte leer sein, got %d" % t1._conns.size())
	if conn1 != null and not conn1.session_description_created.is_connected(t1._on_session.bind(1)):
		passed += 1
	else:
		failures.append("teardown(): session_description_created sollte getrennt sein")
	if conn1 != null and not conn1.ice_candidate_created.is_connected(t1._on_ice.bind(1)):
		passed += 1
	else:
		failures.append("teardown(): ice_candidate_created sollte getrennt sein")
	if not sig.signal_received.is_connected(t1._on_signal):
		passed += 1
	else:
		failures.append("teardown(): _sig.signal_received sollte getrennt sein")
	# Idempotenz: zweiter Aufruf darf dank is_connected-Guards nicht crashen.
	t1.teardown()
	passed += 1

	# --- 2. Join-Versuch (Retry = frischer Transport wie in _setup_net): max. 1 Verbindung ---
	var t2 := WebRTCTransport.new()
	t2.join(sig, "GC03TEST")
	var conn2: WebRTCPeerConnection = t2._conns.get(1)
	if t2._conns.size() == 1:
		passed += 1
	else:
		failures.append("retry-join(): erwartet _conns.size()==1, got %d" % t2._conns.size())
	# Signaling trägt nur die Verbindung des aktuellen Versuchs (keine Akkumulation).
	var sig_conns: int = sig.signal_received.get_connections().size()
	if sig_conns == 1:
		passed += 1
	else:
		failures.append("retry-join(): signal_received sollte genau 1 Verbindung haben, got %d" % sig_conns)
	t2.teardown()

	# Sauber schließen: ICE-/Datachannel-Threads der webrtc-GDExtension beenden, BEVOR die
	# Engine herunterfährt (sonst Segfault beim headless Exit), dann deterministisch freigeben.
	if conn1 != null:
		conn1.close()
	if conn2 != null:
		conn2.close()
	t1._mp.close()
	t2._mp.close()
	sig.stop_polling()
	t1.free()
	t2.free()
	sig.free()

	return {"passed": passed, "failed": failures.size(), "failures": failures}

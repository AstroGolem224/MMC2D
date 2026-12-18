class_name WebRTCTransport
extends Node
## Baut die WebRTC-P2P-Verbindung (Star-Topologie: Host = Peer 1) auf und verdrahtet den
## Offer/Answer/ICE-Handshake über einen SignalingClient (Supabase). Liefert einen
## WebRTCMultiplayerPeer zurück, den CoopManager als multiplayer.multiplayer_peer setzt —
## das Gameplay (High-Level-RPC/Replikation) bleibt transport-agnostisch unverändert.
##
## Konvention gegen "Glare" (gleichzeitige Offers): der joinende CLIENT ist Offerer, der
## HOST ist Answerer. Das Offer doppelt als Anwesenheits-Meldung — der Host lernt die
## Client-Peer-ID aus from_id. Routing via SignalingClient from_id/to_id (Host = 1).

signal failed(msg: String)

## Öffentlicher Google-STUN (gratis). TURN-Relay später per zusätzlichem iceServers-Eintrag
## nachrüstbar — KEIN Code-Umbau, nur Config (Steam-Release-Härte).
const ICE_CONFIG := {"iceServers": [{"urls": ["stun:stun.l.google.com:19302"]}]}

var _sig: SignalingClient
var _room := ""
var _my_id := 1
var _is_host := false
var _mp: WebRTCMultiplayerPeer
var _conns: Dictionary = {}  ## remote_peer_id -> WebRTCPeerConnection

func host(sig: SignalingClient, room: String) -> WebRTCMultiplayerPeer:
	_sig = sig
	_room = room
	_is_host = true
	_my_id = 1
	_mp = WebRTCMultiplayerPeer.new()
	var err := _mp.create_server()
	if err != OK:
		failed.emit("WebRTC create_server err=%d" % err)
		teardown()
		return null
	_sig.signal_received.connect(_on_signal)
	_sig.start_polling(room, _my_id, 0.3)
	return _mp

func join(sig: SignalingClient, room: String) -> WebRTCMultiplayerPeer:
	_sig = sig
	_room = room
	_is_host = false
	# Eigene Peer-ID (≠ 1, eindeutig). ponytail: zufällig — Kollision erst relevant bei vielen
	# gleichzeitigen Joins; für 2-4 Freunde vernachlässigbar, sonst Host-vergebene IDs nachrüsten.
	_my_id = randi_range(2, 2147483646)
	_mp = WebRTCMultiplayerPeer.new()
	var err := _mp.create_client(_my_id)
	if err != OK:
		failed.emit("WebRTC create_client err=%d" % err)
		teardown()
		return null
	_sig.signal_received.connect(_on_signal)
	_sig.start_polling(room, _my_id, 0.3)
	# Client ist Offerer: Verbindung zum Host (Peer 1) anlegen + Offer erzeugen.
	var conn := _make_conn(1)
	if conn == null:
		teardown()
		return null
	var oerr := conn.create_offer()
	if oerr != OK:
		failed.emit("WebRTC create_offer err=%d" % oerr)
		teardown()
		return null
	return _mp

## GC-03: Löst alle in _make_conn() verdrahteten Signal-Verbindungen und leert _conns.
## Die .bind(remote_id)-Closures verweisen zyklisch auf diese Instanz zurück — ein echter
## Referenzzyklus, den Godots Refcounting nie abräumt. Ohne teardown() akkumulieren bei
## Join-Retries tote WebRTCPeerConnection-Objekte bis Prozessende. Vor queue_free() aufrufen.
func _exit_tree() -> void:
	teardown()


func teardown() -> void:
	for remote_id: int in _conns.keys():
		remove_peer(remote_id)
	_conns.clear()
	if is_instance_valid(_sig) and _sig.signal_received.is_connected(_on_signal):
		_sig.signal_received.disconnect(_on_signal)


## Entfernt einen getrennten Peer sauber aus _conns & _mp, damit der Slot wieder frei wird
## und keine Signal-Referenzzyklen leaken.
func remove_peer(remote_id: int) -> void:
	if not _conns.has(remote_id):
		return
	var conn: WebRTCPeerConnection = _conns[remote_id]
	_conns.erase(remote_id)
	if conn != null:
		var session_cb := _on_session.bind(remote_id)
		if conn.session_description_created.is_connected(session_cb):
			conn.session_description_created.disconnect(session_cb)
		var ice_cb := _on_ice.bind(remote_id)
		if conn.ice_candidate_created.is_connected(ice_cb):
			conn.ice_candidate_created.disconnect(ice_cb)
		conn.close()
	if _mp != null and _mp.has_peer(remote_id):
		_mp.remove_peer(remote_id)


func _make_conn(remote_id: int) -> WebRTCPeerConnection:
	var conn := WebRTCPeerConnection.new()
	var init_err := conn.initialize(ICE_CONFIG)
	if init_err != OK:
		failed.emit("WebRTC initialize err=%d" % init_err)
		conn.close()
		return null
	conn.session_description_created.connect(_on_session.bind(remote_id))
	conn.ice_candidate_created.connect(_on_ice.bind(remote_id))
	var add_err := _mp.add_peer(conn, remote_id)
	if add_err != OK:
		failed.emit("WebRTC add_peer err=%d" % add_err)
		var session_cb := _on_session.bind(remote_id)
		if conn.session_description_created.is_connected(session_cb):
			conn.session_description_created.disconnect(session_cb)
		var ice_cb := _on_ice.bind(remote_id)
		if conn.ice_candidate_created.is_connected(ice_cb):
			conn.ice_candidate_created.disconnect(ice_cb)
		conn.close()
		return null
	_conns[remote_id] = conn
	return conn

## Lokale SDP (offer/answer) entstand → lokal setzen + an die Gegenseite signalisieren.
func _on_session(type: String, sdp: String, remote_id: int) -> void:
	var conn: WebRTCPeerConnection = _conns.get(remote_id)
	if conn == null or not is_instance_valid(_sig):
		return
	conn.set_local_description(type, sdp)
	_sig.post_signal(_room, _my_id, remote_id, type, {"sdp": sdp})

## Lokaler ICE-Candidate getrickelt → an die Gegenseite signalisieren.
func _on_ice(media: String, index: int, sdp_name: String, remote_id: int) -> void:
	if not is_instance_valid(_sig):
		return
	_sig.post_signal(_room, _my_id, remote_id, "ice", {"media": media, "index": index, "name": sdp_name})

## Signaling-Nachricht der Gegenseite verarbeiten.
func _on_signal(from_id: int, kind: String, payload: Dictionary) -> void:
	if from_id <= 0 or from_id == _my_id:
		return
	match kind:
		"offer":
			if not _is_host:
				return
			var sdp_offer: String = str(payload.get("sdp", ""))
			if sdp_offer.is_empty():
				return
			# Host-Seite: neuer Client meldet sich per Offer → Answerer-Verbindung anlegen.
			# set_remote_description("offer") erzeugt automatisch die Answer (session_description_created).
			var conn: WebRTCPeerConnection = _conns.get(from_id)
			if conn == null:
				# Host selbst zählt als 1 von MAX_PLAYERS → max. MAX_PLAYERS - 1 Remote-Peers.
				if _conns.size() >= CoopManager.MAX_PLAYERS - 1:
					return
				conn = _make_conn(from_id)
				if conn == null:
					return
			conn.set_remote_description("offer", sdp_offer)
		"answer":
			var sdp_answer: String = str(payload.get("sdp", ""))
			if sdp_answer.is_empty():
				return
			var c: WebRTCPeerConnection = _conns.get(from_id)
			if c != null:
				c.set_remote_description("answer", sdp_answer)
		"ice":
			# Reihenfolge sicher: der Offerer postet sein Offer (via session_description_created) STRIKT
			# vor seinen ICE-Zeilen (ICE-Gathering startet erst nach set_local_description). Da Polling
			# nach id.asc sortiert + der Poll-Cursor erst nach dem Offer weiterläuft, ist die conn beim
			# ICE-Eintreffen immer schon angelegt + remote-description gesetzt. add_ice_candidate vor
			# remote-desc puffert libdatachannel ohnehin.
			var ci: WebRTCPeerConnection = _conns.get(from_id)
			if ci != null:
				ci.add_ice_candidate(str(payload.get("media", "")), int(payload.get("index", 0)), str(payload.get("name", "")))

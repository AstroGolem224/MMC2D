## CoopManager — zentraler Multiplayer-Koop-Einstiegspunkt (Autoload "CoopManager").
## Host-Authority über Godot High-Level-Multiplayer (ENet/LAN). Bewusst schlank.
## Singleplayer-Schutz: ohne aktive Session ist is_coop()==false und
## should_simulate()==true → jeder Aufrufer verhält sich exakt wie heute.
extends Node

# ── Konstanten ──────────────────────────────────────────────────────────────
const DEFAULT_PORT: int = 9080
const MAX_PLAYERS: int = 4
## Protocol-Version: bei Mismatch wird ein joinender Peer abgewiesen (kein Desync).
const PROTOCOL_VERSION: String = "mmc-coop-1"
const PER_PLAYER_HP_BONUS: float = 1.0  # +100 % Gegner-HP je zusätzlichem Spieler
## M5-Politur: Host-Fallback. Meldet ein Peer nach so vielen Sekunden seine Arena nicht ready
## (Lade-Crash / verlorenes RPC), behandelt der Host ihn als ready → der Run stallt nicht ewig.
const ARENA_READY_TIMEOUT_S: float = 20.0
## Koop-Internet: ein Client-Join muss binnen dieser Zeit verbunden sein, sonst connection_failed
## (Code falsch / Host weg / NAT blockiert). Ohne diesen Watchdog hinge der Join still (kein ENet-Fehler).
## var (nicht const) → in Tests auf kleinen Wert setzbar.
var internet_connect_timeout_s: float = 25.0
## Grace-Period nach Connect, bevor der Client das Signaling-Polling stoppt — fängt trailing
## ICE-Candidates (NAT-Traversal auf langsamen Netzen), damit ein Sofort-Stopp keinen besseren
## Verbindungspfad verhindert.
const INTERNET_ICE_GRACE_S: float = 5.0

# ── Signale ─────────────────────────────────────────────────────────────────
signal peer_joined(peer_id: int)
signal peer_left(peer_id: int)
signal lobby_changed()
signal session_started()
signal session_ended(reason: String)
signal connection_succeeded()
signal connection_failed(reason: String)
## Phase 3.2: Host emittiert, sobald ALLE Roster-Spieler down sind → Arena löst Run-Ende aus.
signal all_players_down()
## Phase 3.2: emittiert (host + clients), wenn sich der Down-Status eines Peers ändert
## (für Spectator-/HUD-Anzeige). peer_id + neuer Down-Zustand.
signal player_down_changed(peer_id: int, is_down: bool)

# ── Zustand ─────────────────────────────────────────────────────────────────
var _active: bool = false
var _is_host: bool = false
## peer_id -> { "name": String, "ready": bool }
var _peers: Dictionary = {}
var local_player_name: String = "Spieler"
## Phase 3.3: lokal gewählte Charakter-ID (Lobby). Wird an den Host gemeldet + an alle gespiegelt.
var local_character_id: String = "klaus"
## Geordnete Peer-Liste (Spawn-Slots). Vom Host gebaut + an alle gebroadcastet.
var _roster: Array[int] = []
## M4-D: gecachter Host-Run-State (RunManager ist per-Instanz, nicht repliziert).
## Auf allen Peers via _rpc_sync_run_state gesetzt; Code liest im Koop hieraus statt
## aus dem (auf Clients falschen) lokalen RunManager.
var _run_state: Dictionary = {}
## M4-D-Review FIX 2: Arena-Ready-Gate — peer_id-Set der Peers, die ihre Arena geladen haben.
## Nur host-seitig befüllt. Host gilt direkt nach notify_arena_ready() als bereit.
## Wird bei jedem host_start_session zurückgesetzt (neues Laden = neues Gate).
var _arena_ready_peers: Dictionary = {}  ## peer_id -> true
## M5-Politur: Host-Deadline (Time.get_ticks_msec) für das Arena-Ready-Gate. 0 = inaktiv.
## Bei host_start_session gesetzt, einmalig beim Timeout-Fallback in all_peers_arena_ready genullt.
var _arena_ready_deadline_ms: int = 0
## Phase 3.1 Multi-Arena: per-Peer-Carry-Over-State über den Biom-Wechsel (HOST-seitig).
## peer_id -> {hp_fraction, weapon_ids, xp_level, xp_current, upgrade_ids}. Beim Advance vom
## Host gefüllt, im nächsten Biom (Host) restauriert; überlebt host_start_session bewusst.
## Clients nutzen das nicht (Host simuliert alle Spieler-Stats).
var _player_carry: Dictionary = {}
## M5: per-Peer-Meta-Boni-Snapshot (HOST-seitig). peer_id -> Snapshot (get_meta_bonus_snapshot).
## Clients senden ihren beim Connect; der Host wendet ihn auf den Spieler des Peers an.
var _peer_meta: Dictionary = {}
## LOWEND-R4-01: per-Peer-Entity-Density-Scale (HOST-seitig). peer_id -> Scale (0.8/0.9/1.0).
## Clients melden ihren beim Connect + bei Preset-Änderung; der schwächste Peer bestimmt
## das host-seitige Spawn-Cap (get_min_density_scale).
var _peer_density: Dictionary = {}
## M5-Politur: Acquired-Mod-IDs des LOKALEN Peers (für die HUD-Anzeige in Biom 2+). Der Host sendet
## jedem Peer seine Carry-Upgrade-IDs vor dem Szenen-Load (Clients tracken Picks nicht lokal — die
## laufen am Host). Leer = Biom 1 / keine Carry. PackedStringArray (RPC-serialisierbar).
var _acquired_mods: PackedStringArray = PackedStringArray()
## Koop-Internet (WebRTC + Supabase-Signaling). Nur im Internet-Modus belegt; LAN/ENet nutzt sie nicht.
var _signaling: SignalingClient = null
var _webrtc: WebRTCTransport = null
var _net_room: String = ""  ## aktueller Signaling-Raum-Code (für Cleanup); "" = LAN/kein Internet
var _awaiting_internet_connect: bool = false  ## Client-Join läuft → Watchdog scharf
## R4-CPU-04: Watchdog-Timer als eigene Nodes (one_shot) statt await create_timer — dadurch
## bei leave()/Connect-Erfolg/neuem Join stoppbar (analog signaling_client.gd-Poll-Timer).
var _connect_timeout_timer: Timer = null
var _signaling_grace_timer: Timer = null
## R4-CPU-04: monoton steigende Join-Versuchs-ID. Der Timeout-Callback trägt seine ID per bind();
## nur der aktuelle Versuch darf leave()/connection_failed auslösen (Stale-Timeout-Race bei
## Doppel-Join binnen Timeout-Fenster, z.B. falscher Code → sofort korrekter Code).
var _join_attempt_id: int = 0

# ── Reine Abfragen (Singleplayer-sicher) ────────────────────────────────────
func store_player_carry(peer_id: int, data: Dictionary) -> void:
	_player_carry[peer_id] = data

func get_player_carry(peer_id: int) -> Dictionary:
	return _player_carry.get(peer_id, {})

func clear_player_carry() -> void:
	_player_carry.clear()

## Phase 3.2: Down-State pro Peer (HP→0). Host-autoritativ befüllt; an Clients gespiegelt
## (für Spectator/HUD). Wird pro Arena geleert (host_start_session) → Spieler reviven beim
## nächsten Biom. Solange NICHT alle down sind, läuft der Run weiter (kein Erst-Tod-Ende mehr).
var _down_peers: Dictionary = {}  ## peer_id -> true

## Vom Host aufgerufen, wenn ein (host-simulierter) Spieler stirbt. Markiert den Peer down,
## spiegelt es an die Clients und löst bei „alle down" das Run-Ende-Signal aus.
func notify_player_down(peer_id: int) -> void:
	if not _active or not _is_host:
		return
	if _down_peers.has(peer_id):
		return
	_down_peers[peer_id] = true
	emit_signal("player_down_changed", peer_id, true)
	rpc("_rpc_set_player_down", peer_id)
	if are_all_players_down():
		emit_signal("all_players_down")

@rpc("authority", "call_remote", "reliable")
func _rpc_set_player_down(peer_id: int) -> void:
	_down_peers[peer_id] = true
	emit_signal("player_down_changed", peer_id, true)

func is_peer_down(peer_id: int) -> bool:
	return _down_peers.has(peer_id)

## True wenn alle Roster-Peers down sind (Run-Ende). Leeres Roster/keine Session → false.
func are_all_players_down() -> bool:
	if _roster.is_empty():
		return false
	for pid in _roster:
		if not _down_peers.has(pid):
			return false
	return true

## Lebende (nicht-down) Roster-Peers — für Spectator-Kamera-Ziel.
func living_peers() -> Array[int]:
	var out: Array[int] = []
	for pid in _roster:
		if not _down_peers.has(pid):
			out.append(pid)
	return out

func clear_down_peers() -> void:
	_down_peers.clear()

# ── Phase 3.3: Lobby — per-Peer-Charakter + Namen/Ready-Sync ──────────────────
## Lokale Charakter-Wahl setzen (Lobby). Host: direkt + broadcast; Client: an Host melden.
func set_local_character(character_id: String) -> void:
	local_character_id = character_id
	if not _active:
		return
	if _is_host:
		var me := multiplayer.get_unique_id()
		if _peers.has(me):
			_peers[me]["character_id"] = character_id
		_broadcast_peer_list()
	else:
		rpc_id(1, "_rpc_register_peer", local_player_name, character_id)

## Lokalen Ready-Status setzen (Lobby, Client). Host gilt immer als ready.
func set_local_ready(is_ready: bool) -> void:
	if not _active or _is_host:
		return
	rpc_id(1, "_rpc_set_peer_ready", is_ready)

## Host empfängt Namen+Charakter eines Clients (Connect/Wechsel) → aktualisiert + broadcastet.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_register_peer(peer_name: String, character_id: String) -> void:
	if not _is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	var safe_name := peer_name.strip_edges().substr(0, 32)
	if safe_name.is_empty():
		safe_name = "Spieler %d" % sender
	var safe_cid := character_id.strip_edges()
	if safe_cid.is_empty() or safe_cid.contains("/") or safe_cid.contains("\\") or safe_cid.contains(".."):
		safe_cid = "klaus"
	if not _peers.has(sender):
		_peers[sender] = {"name": safe_name, "ready": false, "character_id": safe_cid}
	else:
		_peers[sender]["name"] = safe_name
		_peers[sender]["character_id"] = safe_cid
	_broadcast_peer_list()

@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_peer_ready(is_ready: bool) -> void:
	if not _is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if _peers.has(sender):
		_peers[sender]["ready"] = is_ready
	_broadcast_peer_list()

## Host broadcastet die volle Peer-Liste an alle Clients (Namen/Ready/Charakter) + lokal lobby_changed.
func _broadcast_peer_list() -> void:
	if not _is_host:
		return
	if multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty():
		rpc("_rpc_sync_peer_list", _peers)
	emit_signal("lobby_changed")

@rpc("authority", "call_remote", "reliable")
func _rpc_sync_peer_list(peers: Dictionary) -> void:
	_peers = peers
	emit_signal("lobby_changed")

## Charakter-ID eines Peers (für per-Peer apply_character_data in der Arena). "" = Default.
func get_peer_character(peer_id: int) -> String:
	var e: Dictionary = _peers.get(peer_id, {})
	return e.get("character_id", "")

## M5: Host empfängt den Meta-Boni-Snapshot eines Clients (beim Connect gesendet).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_peer_meta(snap: Dictionary) -> void:
	if not _is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0:
		return
	_peer_meta[sender] = snap

## Meta-Boni-Snapshot eines Peers (host-seitig; leer = keine Meta / Default).
func get_peer_meta(peer_id: int) -> Dictionary:
	return _peer_meta.get(peer_id, {})

## LOWEND-R4-01: Host empfängt den Entity-Density-Scale eines Clients (Connect/Preset-Änderung).
@rpc("any_peer", "call_remote", "reliable")
func _rpc_set_peer_density(scale: float) -> void:
	if not _is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	if sender <= 0 or not is_finite(scale):
		return
	_peer_density[sender] = clampf(scale, 0.5, 1.0)

## LOWEND-R4-01: Meldet den lokalen Entity-Density-Scale (Quality-Preset) an den Host.
## Client-only; im SP/als Host no-op (der Host-Wert geht direkt über SettingsManager ein).
func announce_density_scale() -> void:
	if not _active or _is_host:
		return
	if SettingsManager:
		rpc_id(1, "_rpc_set_peer_density", SettingsManager.get_entity_density_scale())

## LOWEND-R4-01: Worst-Case-Entity-Density über alle registrierten Peers — der schwächste
## Peer bestimmt die Gegnerdichte (sein Preset wäre sonst im Koop wirkungslos, weil nur der
## Host spawnt). Basis ist der lokale Wert; nicht gemeldete Peers zählen als 1.0 (Default).
func get_min_density_scale() -> float:
	var scale: float = clampf(SettingsManager.get_entity_density_scale(), 0.5, 1.0) if SettingsManager else 1.0
	for pid in _peers:
		var raw_p := float(_peer_density.get(pid, 1.0))
		if is_finite(raw_p):
			scale = minf(scale, clampf(raw_p, 0.5, 1.0))
	return scale

## M5-Politur: Host → ein Peer; setzt dessen Acquired-Mod-IDs für die HUD-Anzeige.
@rpc("authority", "call_remote", "reliable")
func _rpc_set_acquired_mods(ids: PackedStringArray) -> void:
	_acquired_mods = ids

## Acquired-Mod-IDs des lokalen Peers (für das HUD-Powerup-Panel in Biom 2+). Leer = keine Carry.
func get_acquired_mods() -> PackedStringArray:
	return _acquired_mods

## True wenn alle Peers ready sind (Start-Gate). Host gilt immer als ready (Eintrag ready=true).
func all_peers_ready() -> bool:
	if _peers.is_empty():
		return false
	for pid in _peers:
		if not _peers[pid].get("ready", false):
			return false
	return true

func is_coop() -> bool:
	return _active

func is_host() -> bool:
	return _active and _is_host

## Darf dieser Knoten autoritativ simulieren? Im SP immer true; im Koop nur Host.
func should_simulate() -> bool:
	return (not _active) or _is_host

func player_count() -> int:
	if not _active:
		return 1
	# In einer gestarteten Session ist _roster auf ALLEN Peers gesetzt (reliable broadcast
	# vor dem Szenen-Load) → deterministisch & konsistent. _peers ist nur host-seitig befüllt.
	if not _roster.is_empty():
		return _roster.size()
	return maxi(_peers.size(), 1)

func hp_scale_factor() -> float:
	return compute_hp_scale_factor(player_count())

## Wert aus dem gecachten Host-Run-State (default wenn nicht gesetzt / nicht im Koop).
func run_state_value(key: String, default_value):
	return _run_state.get(key, default_value)

func has_run_state() -> bool:
	return not _run_state.is_empty()

# ── Statische Pure-Funktionen (headless testbar, ohne Zustand) ──────────────
static func compute_hp_scale_factor(count: int) -> float:
	var n: int = maxi(count, 1)
	return 1.0 + float(n - 1) * PER_PLAYER_HP_BONUS

static func is_version_compatible(remote_version: String) -> bool:
	return remote_version == PROTOCOL_VERSION

## Alphabet ohne verwechselbare Zeichen (kein 0/O/1/I/L) — Spieler tippen den Code ab.
const ROOM_CODE_ALPHABET: String = "ABCDEFGHJKMNPQRSTUVWXYZ23456789"
const ROOM_CODE_LEN: int = 6

## Erzeugt einen kurzen, gut tippbaren Raum-Code für die Internet-Lobby (Signaling-Channel-Name).
static func generate_room_code() -> String:
	var s := ""
	for _i in ROOM_CODE_LEN:
		s += ROOM_CODE_ALPHABET[randi() % ROOM_CODE_ALPHABET.length()]
	return s

# ── Godot-Multiplayer-Signale verbinden ─────────────────────────────────────
func _ready() -> void:
	# Autoload muss auch bei get_tree().paused weiterlaufen (Verbindungs-Events).
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(_on_connected_to_server)
	multiplayer.connection_failed.connect(_on_connection_failed)
	multiplayer.server_disconnected.connect(_on_server_disconnected)


func _exit_tree() -> void:
	_teardown_net()
	if multiplayer:
		if multiplayer.peer_connected.is_connected(_on_peer_connected):
			multiplayer.peer_connected.disconnect(_on_peer_connected)
		if multiplayer.peer_disconnected.is_connected(_on_peer_disconnected):
			multiplayer.peer_disconnected.disconnect(_on_peer_disconnected)
		if multiplayer.connected_to_server.is_connected(_on_connected_to_server):
			multiplayer.connected_to_server.disconnect(_on_connected_to_server)
		if multiplayer.connection_failed.is_connected(_on_connection_failed):
			multiplayer.connection_failed.disconnect(_on_connection_failed)
		if multiplayer.server_disconnected.is_connected(_on_server_disconnected):
			multiplayer.server_disconnected.disconnect(_on_server_disconnected)
		if multiplayer.multiplayer_peer != null:
			multiplayer.multiplayer_peer.close()
			multiplayer.multiplayer_peer = null

# ── Session-Lifecycle ───────────────────────────────────────────────────────
## Startet einen Host (Server + lokaler Spieler). Gibt true bei Erfolg.
func host_game(port: int = DEFAULT_PORT) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(port, MAX_PLAYERS)
	if err != OK:
		emit_signal("connection_failed", "Server konnte nicht starten (Fehler %d)" % err)
		return false
	_begin_host(peer)
	return true

## Verbindet als Client zu einem Host. Gibt true, wenn der Verbindungsversuch
## gestartet wurde (Erfolg/Fehlschlag folgt asynchron über Signale).
func join_game(ip: String, port: int = DEFAULT_PORT) -> bool:
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(ip, port)
	if err != OK:
		emit_signal("connection_failed", "Verbindung fehlgeschlagen (Fehler %d)" % err)
		return false
	_begin_client(peer)
	return true

## ── Koop-Internet: WebRTC + Supabase-Signaling (kein Steam, kein LAN nötig) ──
## Hostet übers Internet. room_code teilen Spieler manuell (Lobby/P3). Transport = WebRTC-P2P,
## Signaling = Supabase. Gibt true, wenn der Aufbau startete (Verbindung folgt asynchron).
func host_game_internet(room_code: String) -> bool:
	var clean_code := room_code.strip_edges().to_upper()
	if clean_code.is_empty():
		emit_signal("connection_failed", "Kein Room-Code angegeben")
		return false
	var cfg := SignalingClient.load_config()
	if cfg.is_empty():
		emit_signal("connection_failed", "Keine Supabase-Config (res://coop_net_config.cfg)")
		return false
	_setup_net(cfg)
	_net_room = clean_code
	var peer := _webrtc.host(_signaling, clean_code)
	if peer == null:
		_teardown_net()
		return false
	_begin_host(peer)
	return true

## Joint einen Internet-Host per room_code (WebRTC, Signaling über Supabase).
func join_game_internet(room_code: String) -> bool:
	var clean_code := room_code.strip_edges().to_upper()
	if clean_code.is_empty():
		emit_signal("connection_failed", "Kein Room-Code angegeben")
		return false
	var cfg := SignalingClient.load_config()
	if cfg.is_empty():
		emit_signal("connection_failed", "Keine Supabase-Config (res://coop_net_config.cfg)")
		return false
	_setup_net(cfg)
	_net_room = clean_code
	var peer := _webrtc.join(_signaling, clean_code)
	if peer == null:
		_teardown_net()
		return false
	_begin_client(peer)
	_join_attempt_id += 1
	_awaiting_internet_connect = true
	_arm_internet_connect_timeout()
	return true

## Watchdog: hängt der WebRTC-Handshake (kein connection_succeeded), bricht er nach Timeout
## sauber ab statt still zu hängen. Wird durch _on_connected_to_server / leave() entschärft.
## R4-CPU-04: Timer-Node statt await create_timer — stoppbar; die per bind() erfasste
## attempt_id neutralisiert Stale-Timeouts früherer Join-Versuche.
func _arm_internet_connect_timeout() -> void:
	_connect_timeout_timer = _kill_watchdog(_connect_timeout_timer)
	_connect_timeout_timer = Timer.new()
	_connect_timeout_timer.one_shot = true
	_connect_timeout_timer.wait_time = internet_connect_timeout_s
	_connect_timeout_timer.timeout.connect(_on_internet_connect_timeout.bind(_join_attempt_id))
	add_child(_connect_timeout_timer)
	_connect_timeout_timer.start()

func _on_internet_connect_timeout(attempt_id: int) -> void:
	# Stale-Timeout eines früheren Join-Versuchs (inzwischen neuer Join) → ignorieren.
	if attempt_id != _join_attempt_id or not _awaiting_internet_connect:
		return
	_awaiting_internet_connect = false
	leave()
	emit_signal("connection_failed", "Internet-Verbindung fehlgeschlagen (Timeout — Code falsch, Host offline oder NAT blockiert)")

## R4-CPU-04: Stoppt + entsorgt einen Watchdog-Timer (null-sicher). Gibt immer null zurück,
## damit der Aufrufer die Member-Referenz in einer Zeile zurücksetzen kann.
func _kill_watchdog(timer: Timer) -> Timer:
	if timer != null:
		timer.stop()
		timer.queue_free()
	return null

## Gemeinsame Post-Peer-Buchhaltung (Host). Transport-agnostisch — ENet wie WebRTC.
func _begin_host(peer: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = peer
	_active = true
	_is_host = true
	_peers.clear()
	_roster.clear()
	_run_state.clear()
	_arena_ready_peers.clear()
	_arena_ready_deadline_ms = 0
	_player_carry.clear()
	_down_peers.clear()
	_peer_meta.clear()
	_peer_density.clear()
	_acquired_mods = PackedStringArray()
	# Host trägt sich selbst ein (eigene unique_id, im Server immer 1).
	_peers[multiplayer.get_unique_id()] = {"name": local_player_name, "ready": true, "character_id": local_character_id}
	emit_signal("lobby_changed")

## Gemeinsame Post-Peer-Buchhaltung (Client). Transport-agnostisch.
func _begin_client(peer: MultiplayerPeer) -> void:
	multiplayer.multiplayer_peer = peer
	_active = true
	_is_host = false
	_peers.clear()
	_roster.clear()
	_run_state.clear()
	_arena_ready_peers.clear()
	_arena_ready_deadline_ms = 0
	_player_carry.clear()
	_down_peers.clear()
	_peer_meta.clear()
	_peer_density.clear()
	_acquired_mods = PackedStringArray()

## Erzeugt SignalingClient + WebRTCTransport (als Kinder, damit sie prozessieren/HTTP machen).
func _setup_net(cfg: Dictionary) -> void:
	_teardown_net()
	_signaling = SignalingClient.new()
	add_child(_signaling)
	_signaling.configure(cfg["url"], cfg["key"])
	_webrtc = WebRTCTransport.new()
	add_child(_webrtc)
	_webrtc.failed.connect(func(msg: String) -> void: emit_signal("connection_failed", msg))

func _teardown_net() -> void:
	# R4-CPU-04: Watchdog-Timer stoppen — deckt leave() und jeden neuen Join ab (via _setup_net).
	_connect_timeout_timer = _kill_watchdog(_connect_timeout_timer)
	_signaling_grace_timer = _kill_watchdog(_signaling_grace_timer)
	if _signaling != null:
		_signaling.stop_polling()
		_signaling.queue_free()
		_signaling = null
	if _webrtc != null:
		# GC-03: Referenzzyklus der .bind()-Signal-Closures explizit lösen — queue_free() allein
		# reicht nicht, sonst leben die WebRTCPeerConnection-Objekte bei Join-Retries bis Prozessende.
		_webrtc.teardown()
		_webrtc.queue_free()
		_webrtc = null
	_net_room = ""
	_awaiting_internet_connect = false

## Trennt die Session sauber (Host wie Client) und kehrt in den SP-Zustand zurück.
func leave() -> void:
	_teardown_net()
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = null
	_active = false
	_is_host = false
	_peers.clear()
	_roster.clear()
	_run_state.clear()
	_arena_ready_peers.clear()
	_arena_ready_deadline_ms = 0
	_player_carry.clear()
	_down_peers.clear()
	_peer_meta.clear()
	_peer_density.clear()
	_acquired_mods = PackedStringArray()
	emit_signal("lobby_changed")

# ── M4-D-Review FIX 2: Arena-Ready-Gate ────────────────────────────────────
## Jeder Peer (inkl. Host) ruft dies in WaveArenaMain._ready() auf.
## Client: sendet Ack an Host. Host: trägt sich selbst sofort ein.
## SP: keine Aktion (Gate-Logik nie aktiv wenn is_coop()==false).
func notify_arena_ready() -> void:
	if not _active:
		return
	if _is_host:
		_arena_ready_peers[multiplayer.get_unique_id()] = true
	else:
		rpc_id(1, "_rpc_arena_ready", multiplayer.get_unique_id())

## Gegenstück auf dem Host — reliable, nur vom Client zum Host.
@rpc("any_peer", "call_remote", "reliable")
func _rpc_arena_ready(peer_id: int) -> void:
	if not _is_host:
		return
	var sender := multiplayer.get_remote_sender_id()
	_arena_ready_peers[sender if sender > 0 else peer_id] = true

## Host-Gate: true wenn alle Roster-Peers + Host ihre Arena-_ready() gemeldet haben.
## Im SP immer true (Aufrufer prüft is_coop() davor, aber Fallback-Sicherheit).
func all_peers_arena_ready() -> bool:
	if not _active:
		return true
	var all_present := true
	for pid in _roster:
		if not _arena_ready_peers.has(pid):
			all_present = false
			break
	if all_present:
		return true
	# M5-Politur: Timeout-Fallback (nur Host). Nach ARENA_READY_TIMEOUT_S fehlende Peers als ready
	# behandeln, damit ein nie-ack'ender Peer (Lade-Crash / verlorenes RPC) den Run nicht ewig
	# blockiert. Einmalig (Deadline → 0). Ein spät eintreffendes _rpc_arena_ready ist idempotent.
	if _is_host and _arena_ready_deadline_ms > 0 and Time.get_ticks_msec() >= _arena_ready_deadline_ms:
		var forced: Array[int] = []
		for pid in _roster:
			if not _arena_ready_peers.has(pid):
				_arena_ready_peers[pid] = true
				forced.append(pid)
		_arena_ready_deadline_ms = 0
		push_warning("[CoopManager] Arena-Ready-Gate Timeout — fehlende Peers erzwungen ready: %s" % str(forced))
		return true
	return false

# ── Signal-Handler ──────────────────────────────────────────────────────────
func _on_peer_connected(id: int) -> void:
	# Host: neuen Peer vormerken (Name/Ready folgen per RPC in Task 5/6).
	if _is_host:
		_peers[id] = {"name": "Spieler %d" % id, "ready": false, "character_id": "klaus"}
		emit_signal("peer_joined", id)
		# Phase 3.3: aktualisierte Peer-Liste an alle Clients spiegeln (Lobby-Anzeige).
		_broadcast_peer_list()

func _on_peer_disconnected(id: int) -> void:
	if _peers.has(id):
		_peers.erase(id)
	_peer_meta.erase(id)
	_peer_density.erase(id)
	_player_carry.erase(id)
	if is_instance_valid(_webrtc):
		_webrtc.remove_peer(id)
	# M5 Disconnect: Peer faellt mitten im Spiel weg. Host markiert ihn als arena-ready (blockiert
	# das Spawn-Gate nicht mehr) UND als down (all-dead-Logik/Spectator zaehlen ihn nicht mehr als
	# lebend) → der Run laeuft mit den verbleibenden Spielern weiter, der Geister-Spieler ist inert.
	if _is_host and _active:
		if id in _roster:
			_arena_ready_peers[id] = true
			notify_player_down(id)
		# Verbleibende Clients über den Wegfall informieren (Lobby-Liste bleibt sonst veraltet).
		_broadcast_peer_list()
	else:
		emit_signal("lobby_changed")
	emit_signal("peer_left", id)

func _on_connected_to_server() -> void:
	# Client erfolgreich verbunden.
	# Phase 3.3: Namen + gewählten Charakter beim Host registrieren (für Lobby + per-Peer-Setup).
	rpc_id(1, "_rpc_register_peer", local_player_name, local_character_id)
	# M5: eigenen Meta-Boni-Snapshot an den Host senden (per-Client-Meta-Boni).
	if MetaProgression:
		rpc_id(1, "_rpc_set_peer_meta", MetaProgression.get_meta_bonus_snapshot())
	# LOWEND-R4-01: eigenen Entity-Density-Scale an den Host melden (Koop-Spawn-Cap).
	announce_density_scale()
	# Koop-Internet: Client verbunden → Connect-Watchdog entschärfen + Signaling nach Grace-Period
	# stoppen (trailing ICE-Candidates). Kein Effekt im LAN (_signaling == null).
	_awaiting_internet_connect = false
	_connect_timeout_timer = _kill_watchdog(_connect_timeout_timer)
	if _signaling != null:
		_stop_signaling_after_grace()
	emit_signal("connection_succeeded")

## Stoppt das Signaling-Polling INTERNET_ICE_GRACE_S nach dem Connect (trailing ICE).
## R4-CPU-04: Timer-Node statt await create_timer — bei leave() vor Ablauf sauber gestoppt.
func _stop_signaling_after_grace() -> void:
	_signaling_grace_timer = _kill_watchdog(_signaling_grace_timer)
	_signaling_grace_timer = Timer.new()
	_signaling_grace_timer.one_shot = true
	_signaling_grace_timer.wait_time = INTERNET_ICE_GRACE_S
	_signaling_grace_timer.timeout.connect(_on_signaling_grace_timeout)
	add_child(_signaling_grace_timer)
	_signaling_grace_timer.start()

func _on_signaling_grace_timeout() -> void:
	if _signaling != null:
		_signaling.stop_polling()

func _on_connection_failed() -> void:
	leave()
	emit_signal("connection_failed", "Host nicht erreichbar")

func _on_server_disconnected() -> void:
	# Host weg → Session endet für Clients (keine Host-Migration im MVP).
	leave()
	emit_signal("session_ended", "Host hat die Sitzung beendet")

# ── Host-gesteuerter Szenenwechsel ──────────────────────────────────────────
## Nur der Host ruft dies. Setzt den Koop-HP-Faktor und broadcastet den
## Szenenpfad an ALLE Peers (inkl. sich selbst via call_local).
func host_start_session(scene_path: String) -> void:
	if not is_host():
		push_warning("[CoopManager] host_start_session nur als Host erlaubt")
		return
	# Koop-Internet: Lobby geschlossen, Run startet → Signaling-Polling stoppen + Handshake-Zeilen
	# aufräumen (spart Supabase-Requests; niemand joint mehr mitten im Run). Kein Effekt im LAN.
	if _signaling != null:
		_signaling.stop_polling()
		if _net_room != "":
			_signaling.clear_room(_net_room)
	# M4-D-Review FIX 2: Arena-Ready-Gate zurücksetzen, damit jeder neue Szenen-Load
	# wieder auf alle Peers wartet. BEVOR _rpc_set_roster, damit Roster-Build und
	# Gate-Reset atomar aus Host-Sicht passieren.
	_arena_ready_peers.clear()
	# M5-Politur: Ready-Gate-Deadline für diesen Szenen-Load setzen (jedes Biom neu).
	_arena_ready_deadline_ms = Time.get_ticks_msec() + int(ARENA_READY_TIMEOUT_S * 1000.0)
	# Phase 3.2: Down-State pro Arena zurücksetzen — beim nächsten Biom reviven alle Spieler.
	_down_peers.clear()
	_roster = build_roster(_peers.keys())
	rpc("_rpc_set_roster", _roster)
	# Phase 3.3: Peer-Liste (inkl. Charakter-IDs) an alle spiegeln, bevor die Arena lädt →
	# per-Peer apply_character_data in _setup_koop_players hat die richtige Wahl vorliegen.
	_broadcast_peer_list()
	# M4-D.1: Run-State vom Host an alle Peers broadcasten (vor dem Szenen-Load).
	# RunManager ist per-Instanz-Autoload (nicht repliziert); Clients haben nur Defaults.
	if RunManager:
		rpc("_rpc_sync_run_state", _build_run_state())
	# M5-Politur: jedem Peer seine Carry-Acquired-Mod-IDs schicken (HUD-Anzeige der in früheren
	# Biomen erworbenen Mods). Reliable + VOR _rpc_load_scene → liegt vor dem HUD-_ready vor.
	# Biom 1 / kein Carry → leere Liste. Eigener Peer (Host) nutzt seinen lokalen Manager, bekommt
	# die Liste aber als Fallback gegen die deferred-restore-Race ebenfalls gesetzt.
	for pid: int in _roster:
		var carry: Dictionary = _player_carry.get(pid, {})
		var ids := PackedStringArray(carry.get("upgrade_ids", []))
		if pid == multiplayer.get_unique_id():
			_acquired_mods = ids
		elif multiplayer.has_multiplayer_peer() and pid in multiplayer.get_peers():
			rpc_id(pid, "_rpc_set_acquired_mods", ids)
	emit_signal("session_started")
	rpc("_rpc_load_scene", scene_path)


## Host-Szenenwechsel aus UI-Screens (Death-Retry, Victory, PUSS-Shop, EventRoom).
## Validiert Pfad & Host-Rolle, löscht optional Carry-State (z.B. bei Retry) und delegiert
## an host_start_session(), sodass Roster, Down-State, Ready-Gate und RunState synchron bleiben.
func broadcast_load_scene(scene_path: String, clear_carry: bool = false) -> void:
	if not is_host():
		push_warning("[CoopManager] broadcast_load_scene nur als Host erlaubt")
		return
	if scene_path.is_empty() or not scene_path.begins_with("res://") or scene_path.contains(".."):
		push_warning("[CoopManager] broadcast_load_scene ungültiger Pfad: '%s'" % scene_path)
		return
	if clear_carry:
		_player_carry.clear()
		_acquired_mods = PackedStringArray()
	host_start_session(scene_path)

## M4-D.2: Host re-broadcastet den aktuellen RunManager-State (z.B. nachdem die Arena
## enemy_hp_multiplier in _ready berechnet hat). Nur Host.
func host_broadcast_run_state() -> void:
	if not is_host() or RunManager == null:
		return
	rpc("_rpc_sync_run_state", _build_run_state())

## Baut das Run-State-Dict aus dem aktuellen RunManager-Zustand. Nur auf dem Host sinnvoll.
func _build_run_state() -> Dictionary:
	return {
		"run_id": RunManager.run_id,
		"arena_index": RunManager.arena_index,
		"enemy_hp_multiplier": RunManager.enemy_hp_multiplier,
		"enemy_damage_multiplier": RunManager.enemy_damage_multiplier,
		"biome_xp_multiplier": RunManager.biome_xp_multiplier,
		"biome_damage_bonus": RunManager.biome_damage_bonus,
		"enemy_time_scale_mult": RunManager.enemy_time_scale_mult,
		"selected_biome_scene": RunManager.selected_biome_scene,
		"applied_upgrade_ids": Array(RunManager.applied_upgrade_ids).duplicate(),
	}

## Setzt den Roster auf allen Peers (call_local → Host inklusive). Reliable +
## vor _rpc_load_scene gesendet → liegt vor dem Szenen-_ready vor (CoopManager
## ist Autoload, überlebt den Szenenwechsel).
@rpc("authority", "call_local", "reliable")
func _rpc_set_roster(roster: Array) -> void:
	_roster = build_roster(roster)
	# Phase 3.2: Down-State auch auf Clients je neuem Biom zurücksetzen, sonst bleibt
	# _update_spectator_camera() bei einem im Vor-Biom gefallenen Client permanent hängen.
	_down_peers.clear()

## M4-D.1: Cacht den Host-Run-State auf allen Peers (inkl. Host selbst via call_local).
## Reliable + vor _rpc_load_scene → liegt in CoopManager vor dem Arena-_ready vor.
@rpc("authority", "call_local", "reliable")
func _rpc_sync_run_state(state: Dictionary) -> void:
	_run_state = state
	# Keep Client RunManager floor index synced with Host so Death/Victory/PUSS screens
	# render the true biome backdrop and detect FINAL_ARENA_INDEX accurately.
	if not _is_host and RunManager != null:
		if _run_state.has("arena_index"):
			var raw_idx: int = int(_run_state.get("arena_index", RunManager.arena_index))
			RunManager.arena_index = clampi(raw_idx, 0, RunManager.FINAL_ARENA_INDEX)
		if _run_state.has("selected_biome_scene"):
			var raw_scene: String = String(_run_state.get("selected_biome_scene", ""))
			if not raw_scene.is_empty():
				RunManager.selected_biome_scene = raw_scene
	# Zeit-Scaling rückwirkend auf gespiegelte Gegner anwenden (Host hat lokal in
	# _advance_time_scaling bereits skaliert; Clients ziehen hier nach). apply_target
	# ist idempotent → mehrfache/Re-Broadcasts sind harmlos. Reset (t<=1.0, neues Biom)
	# überspringen — neue Szene hat keine alten Gegner.
	# STAB4-05: zusaetzlicher current_scene-Guard (SceneHelper-Muster) — waehrend eines
	# laufenden Szenenwechsels keine Arbeit auf halb abgebauter Szene; neu gespawnte
	# Gegner ziehen den Time-Scale selbst nach (_apply_spawn_time_scale).
	if not _is_host and is_inside_tree():
		var tree := get_tree()
		if tree != null and tree.current_scene != null:
			var t: float = float(_run_state.get("enemy_time_scale_mult", 1.0))
			if is_finite(t) and t > 1.0:
				EnemyTimeScaler.apply_target(tree.get_nodes_in_group(&"enemy"), t)

## Läuft auf Host (call_local) UND allen Clients. Jeder lädt dieselbe Szene.
@rpc("authority", "call_local", "reliable")
func _rpc_load_scene(scene_path: String) -> void:
	if scene_path.is_empty() or not scene_path.begins_with("res://") or scene_path.contains("..") or not ResourceLoader.exists(scene_path):
		push_warning("[CoopManager] _rpc_load_scene rejected invalid path: '%s'" % scene_path)
		return
	if OptionsMenu and OptionsMenu.has_method("close_immediate") and (OptionsMenu.visible or bool(OptionsMenu.get("_is_closing"))):
		OptionsMenu.close_immediate(false)
	var tree := get_tree()
	if tree:
		tree.paused = false
		tree.change_scene_to_file(scene_path)


## Host -> Clients: repliziert gedroppte Meatcoin-Pickups (Elite/Boss-Piñata), damit
## Co-op-Clients ebenfalls ihren Meta-Fortschritt erhalten.
func broadcast_dropped_meat_coins(n: int) -> void:
	if not _active or not _is_host or n <= 0:
		return
	if multiplayer == null or multiplayer.multiplayer_peer == null:
		return
	rpc("_rpc_dropped_meat_coins", clampi(n, 1, 100))


@rpc("authority", "call_remote", "reliable")
func _rpc_dropped_meat_coins(n: int) -> void:
	if _is_host:
		return
	var safe_n := clampi(n, 0, 100)
	if safe_n > 0 and MetaProgression:
		MetaProgression.add_dropped_meat_coins(safe_n)

# ── Roster-Helfer (Spawn-Slot-Logik, headless testbar) ──────────────────────
## Aktuelle geordnete Peer-Liste (Kopie). Slot-Index = Position in dieser Liste.
func get_roster() -> Array[int]:
	return _roster.duplicate()

## Eigene Peer-ID (1 = Host, im SP ebenfalls 1).
func local_peer_id() -> int:
	if not _active:
		return 1
	return multiplayer.get_unique_id()

## Spawn-Slot-Index einer peer_id im aktuellen Roster (-1 wenn nicht enthalten).
func roster_index(peer_id: int) -> int:
	return _roster.find(peer_id)

## Baut aus einer Peer-ID-Menge eine deterministisch geordnete Roster-Liste.
static func build_roster(peer_ids: Array) -> Array[int]:
	var out: Array[int] = []
	for pid in peer_ids:
		out.append(int(pid))
	out.sort()
	return out

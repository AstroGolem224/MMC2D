class_name SignalingClient
extends Node
## WebRTC-Signaling über Supabase REST (PostgREST). Tauscht Offer/Answer/ICE zwischen Peers
## via der `signals`-Tabelle aus — NUR Handshake, KEIN Game-Traffic (das läuft über WebRTC-P2P).
## Latenz-unkritisch (One-Shot-Connect), daher REST-Polling statt Realtime-WebSocket.
## ponytail: REST-Poll statt Phoenix-Realtime — Upgrade nur falls Handshake je zu langsam (tut er nicht).
##
## Config (URL + anon-Key) aus gitignored res://coop_net_config.cfg via load_config().

signal signal_received(from_id: int, kind: String, payload: Dictionary)
signal post_failed(msg: String)

const CONFIG_PATH := "res://coop_net_config.cfg"
const HTTP_TIMEOUT_SEC: float = 10.0

var _rest := ""          # <base>/rest/v1/signals
var _key := ""
var _room := ""
var _my_id := 0
var _last_id := 0        # höchste bereits gesehene Zeilen-id (Poll-Cursor)
var _polling := false
var _poll_inflight := false
var _poll_http: HTTPRequest
var _poll_timer: Timer

## Liest Supabase-URL + anon-Key aus der gitignored Config. Leeres Dict = nicht konfiguriert.
static func load_config() -> Dictionary:
	var cf := ConfigFile.new()
	if cf.load(CONFIG_PATH) != OK:
		return {}
	var url := str(cf.get_value("supabase", "url", ""))
	var key := str(cf.get_value("supabase", "anon_key", ""))
	if url == "" or key == "":
		return {}
	return {"url": url, "key": key}

func configure(base_url: String, anon_key: String) -> void:
	_rest = base_url.rstrip("/") + "/rest/v1/signals"
	_key = anon_key

func _headers(extra: PackedStringArray = PackedStringArray()) -> PackedStringArray:
	var h := PackedStringArray(["apikey: " + _key, "Authorization: Bearer " + _key])
	h.append_array(extra)
	return h

func _enter_tree() -> void:
	if _polling and _poll_timer != null and _poll_timer.is_inside_tree() and _poll_timer.is_stopped():
		_poll_timer.start()
		_do_poll()


func _exit_tree() -> void:
	stop_polling()


## Schreibt eine Signaling-Zeile (hello/offer/answer/ice) an einen Ziel-Peer.
func post_signal(room: String, from_id: int, to_id: int, kind: String, payload: Dictionary) -> void:
	if not is_inside_tree():
		post_failed.emit("post kind=%s not_in_tree" % kind)
		return
	var http := HTTPRequest.new()
	http.timeout = HTTP_TIMEOUT_SEC
	add_child(http)
	http.request_completed.connect(func(_res: int, code: int, _h: PackedStringArray, _b: PackedByteArray) -> void:
		if is_instance_valid(http):
			http.queue_free()
		if is_instance_valid(self) and (code < 200 or code >= 300):
			post_failed.emit("post kind=%s code=%d" % [kind, code]))
	var body := JSON.stringify({
		"room": room, "from_id": from_id, "to_id": to_id, "kind": kind, "payload": payload,
	})
	var hdr := _headers(PackedStringArray(["Content-Type: application/json", "Prefer: return=minimal"]))
	var err := http.request(_rest, hdr, HTTPClient.METHOD_POST, body)
	if err != OK:
		http.queue_free()
		post_failed.emit("post request err=%d" % err)

## Startet das Polling für an `my_id` adressierte Zeilen in `room`. Emittet signal_received pro neuer Zeile.
func start_polling(room: String, my_id: int, interval_sec: float = 0.5) -> void:
	_room = room
	_my_id = my_id
	_last_id = 0
	_polling = true
	if _poll_http == null:
		_poll_http = HTTPRequest.new()
		_poll_http.timeout = HTTP_TIMEOUT_SEC
		add_child(_poll_http)
		_poll_http.request_completed.connect(_on_poll_completed)
	if _poll_timer == null:
		_poll_timer = Timer.new()
		_poll_timer.one_shot = false
		add_child(_poll_timer)
		_poll_timer.timeout.connect(_do_poll)
	_poll_timer.wait_time = max(0.1, interval_sec)
	if is_inside_tree() and _poll_timer.is_inside_tree():
		_poll_timer.start()
		_do_poll()

func stop_polling() -> void:
	_polling = false
	if _poll_timer != null:
		_poll_timer.stop()
	if _poll_http != null:
		_poll_http.cancel_request()
	## cancel_request() emittiert KEIN request_completed — Flag manuell zuruecksetzen,
	## sonst blockiert ein haengendes _poll_inflight jedes spaetere start_polling() dauerhaft.
	_poll_inflight = false

func _do_poll() -> void:
	if not _polling or _poll_inflight or not is_inside_tree() or _poll_http == null or not _poll_http.is_inside_tree():
		return
	_poll_inflight = true
	var q := "%s?room=eq.%s&to_id=eq.%d&id=gt.%d&order=id.asc" % [_rest, _room.uri_encode(), _my_id, _last_id]
	var err := _poll_http.request(q, _headers(), HTTPClient.METHOD_GET)
	if err != OK:
		_poll_inflight = false

func _on_poll_completed(_result: int, code: int, _h: PackedStringArray, body: PackedByteArray) -> void:
	_poll_inflight = false
	if code < 200 or code >= 300:
		return
	var rows: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (rows is Array):
		return
	for row: Variant in rows:
		if not (row is Dictionary):
			continue
		var rid := int(row.get("id", 0))
		if rid > _last_id:
			_last_id = rid
		var payload: Variant = row.get("payload", {})
		if not (payload is Dictionary):
			payload = {}
		signal_received.emit(int(row.get("from_id", 0)), str(row.get("kind", "")), payload)

## Löscht alle Signaling-Zeilen eines Raums (nach erfolgreichem Connect). Awaitable.
func clear_room(room: String) -> void:
	if not is_inside_tree():
		return
	var http := HTTPRequest.new()
	http.timeout = HTTP_TIMEOUT_SEC
	add_child(http)
	var err := http.request("%s?room=eq.%s" % [_rest, room.uri_encode()], _headers(), HTTPClient.METHOD_DELETE)
	if err != OK:
		if is_instance_valid(http):
			http.queue_free()
		return
	await http.request_completed
	# STAB4-03: Aufrufer (coop_manager) feuert clear_room() fire-and-forget — wird der
	# SignalingClient währenddessen per queue_free() abgeräumt (Host verlässt Session),
	# darf die resumte Coroutine weder self noch das HTTPRequest-Kind anfassen.
	if not is_instance_valid(self) or not is_instance_valid(http):
		return
	http.queue_free()

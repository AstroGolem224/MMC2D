extends Node
## Headless WebRTC-Internet-Harness — CLIENT-Seite.
## Verbindet nach Vorlauf über WebRTC (Signaling via LIVE Supabase) zum Host im selben
## Raum und bestätigt die Verbindung (connection_succeeded + eigene Peer-ID != 1).
## Bleibt LINGER Sekunden verbunden, damit der Host registriert. Gegenstück: webrtc_host_harness.gd.
## Keine Supabase-Config → SKIP. Exit 0 = verbunden/SKIP, 1 = Fehler/Timeout.

const TIMEOUT: float = 40.0
const JOIN_DELAY: float = 3.0
const LINGER: float = 8.0
var _elapsed: float = 0.0
var _connected: bool = false
var _failed: bool = false
var _confirmed: bool = false
var _confirm_at: float = -1.0

func _room() -> String:
	var r := OS.get_environment("MMC_COOP_ROOM")
	return r if r != "" else "webrtc_smoke_default"

func _ready() -> void:
	if SignalingClient.load_config().is_empty():
		print("WEBRTC_SKIP no_config")
		get_tree().quit(0)
		return
	CoopManager.connection_succeeded.connect(_on_connected)
	CoopManager.connection_failed.connect(_on_failed)
	await get_tree().create_timer(JOIN_DELAY).timeout
	var ok: bool = CoopManager.join_game_internet(_room())
	if not ok:
		print("WEBRTC_CLIENT_FAIL join_game_internet()==false")
		get_tree().quit(1)
		return
	print("WEBRTC_CLIENT_JOINING room=%s" % _room())

func _on_connected() -> void:
	_connected = true

func _on_failed(reason: String) -> void:
	_failed = true
	print("WEBRTC_CLIENT_FAIL connection_failed: %s" % reason)

func _process(delta: float) -> void:
	_elapsed += delta
	if _failed:
		get_tree().quit(1)
		return
	if not _confirmed and _connected and multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != 1:
		_confirmed = true
		_confirm_at = _elapsed
		print("WEBRTC_CLIENT_OK unique_id=%d is_host=%s" % [multiplayer.get_unique_id(), str(CoopManager.is_host())])
	if _confirmed:
		if _elapsed - _confirm_at >= LINGER:
			get_tree().quit(0)
	elif _elapsed > TIMEOUT + JOIN_DELAY:
		print("WEBRTC_CLIENT_FAIL timeout connected=%s" % str(_connected))
		get_tree().quit(1)

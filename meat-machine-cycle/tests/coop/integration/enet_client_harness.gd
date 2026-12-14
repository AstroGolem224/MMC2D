extends Node
## Headless ENet-Integrations-Harness — CLIENT-Seite.
## Bootet als Szene (eigener Prozess), verbindet nach kurzer Vorlaufzeit zum Host
## auf 127.0.0.1 und bestätigt die Verbindung (connection_succeeded + eigene
## Peer-ID != 1). Bleibt nach der Bestätigung LINGER Sekunden verbunden, damit
## der Host die Verbindung zuverlässig registrieren kann (peer_connected →
## player_count==2), bevor der Client-Prozess endet. Gegenstück: enet_host_harness.gd.
## Exit 0 = verbunden, 1 = Fehler/Timeout.

const TIMEOUT: float = 15.0
const JOIN_DELAY: float = 2.0
const LINGER: float = 6.0
var _elapsed: float = 0.0
var _connected: bool = false
var _failed: bool = false
var _confirmed: bool = false
var _confirm_at: float = -1.0

func _ready() -> void:
	CoopManager.connection_succeeded.connect(_on_connected)
	CoopManager.connection_failed.connect(_on_failed)
	# Vorlauf, damit der Host-Prozess garantiert lauscht.
	await get_tree().create_timer(JOIN_DELAY).timeout
	var ok: bool = CoopManager.join_game("127.0.0.1")
	if not ok:
		print("CLIENT_FAIL join_game()==false")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING ...")

func _on_connected() -> void:
	_connected = true

func _on_failed(reason: String) -> void:
	_failed = true
	print("CLIENT_FAIL connection_failed: %s" % reason)

func _process(delta: float) -> void:
	_elapsed += delta
	if _failed:
		get_tree().quit(1)
		return
	if not _confirmed and _connected and multiplayer.has_multiplayer_peer() and multiplayer.get_unique_id() != 1:
		_confirmed = true
		_confirm_at = _elapsed
		print("CLIENT_OK unique_id=%d is_host=%s" % [multiplayer.get_unique_id(), str(CoopManager.is_host())])
	if _confirmed:
		# Verbunden bleiben, damit der Host registriert; dann sauber beenden.
		if _elapsed - _confirm_at >= LINGER:
			get_tree().quit(0)
	elif _elapsed > TIMEOUT + JOIN_DELAY:
		print("CLIENT_FAIL timeout connected=%s" % str(_connected))
		get_tree().quit(1)

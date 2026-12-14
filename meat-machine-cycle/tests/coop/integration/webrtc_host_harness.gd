extends Node
## Headless WebRTC-Internet-Harness — HOST-Seite.
## Startet einen WebRTC-Host (Signaling über LIVE Supabase), wartet auf genau einen
## Client und prüft player_count()==2. Gegenstück: webrtc_client_harness.gd.
## Raum-Code aus env MMC_COOP_ROOM (Runner setzt ihn eindeutig pro Lauf).
## Keine Supabase-Config → SKIP. Exit 0 = verbunden/SKIP, 1 = Fehler/Timeout.

const TIMEOUT: float = 40.0
var _elapsed: float = 0.0

func _room() -> String:
	var r := OS.get_environment("MMC_COOP_ROOM")
	return r if r != "" else "webrtc_smoke_default"

func _ready() -> void:
	if SignalingClient.load_config().is_empty():
		print("WEBRTC_SKIP no_config")
		get_tree().quit(0)
		return
	var ok: bool = CoopManager.host_game_internet(_room())
	if not ok:
		print("WEBRTC_HOST_FAIL host_game_internet()==false")
		get_tree().quit(1)
		return
	print("WEBRTC_HOST_UP room=%s id=%d" % [_room(), multiplayer.get_unique_id()])

func _process(delta: float) -> void:
	_elapsed += delta
	if CoopManager.player_count() >= 2:
		print("WEBRTC_HOST_OK player_count=%d is_host=%s" % [CoopManager.player_count(), str(CoopManager.is_host())])
		get_tree().quit(0)
	elif _elapsed > TIMEOUT:
		print("WEBRTC_HOST_FAIL timeout player_count=%d" % CoopManager.player_count())
		get_tree().quit(1)

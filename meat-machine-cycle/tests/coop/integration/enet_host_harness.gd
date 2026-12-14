extends Node
## Headless ENet-Integrations-Harness — HOST-Seite.
## Bootet als Szene (eigener Prozess), startet den Host, wartet auf genau einen
## Client und prüft player_count()==2. Gegenstück: enet_client_harness.gd.
## Wird vom Runner run_enet_smoke.sh als separater godot-Prozess gestartet.
## Exit 0 = Verbindung bestätigt, 1 = Fehler/Timeout.

const TIMEOUT: float = 15.0
var _elapsed: float = 0.0

func _ready() -> void:
	var ok: bool = CoopManager.host_game()
	if not ok:
		print("HOST_FAIL host_game()==false")
		get_tree().quit(1)
		return
	print("HOST_UP unique_id=%d, warte auf Client..." % multiplayer.get_unique_id())

func _process(delta: float) -> void:
	_elapsed += delta
	if CoopManager.player_count() >= 2:
		print("HOST_OK player_count=%d is_host=%s" % [CoopManager.player_count(), str(CoopManager.is_host())])
		get_tree().quit(0)
	elif _elapsed > TIMEOUT:
		print("HOST_FAIL timeout player_count=%d" % CoopManager.player_count())
		get_tree().quit(1)

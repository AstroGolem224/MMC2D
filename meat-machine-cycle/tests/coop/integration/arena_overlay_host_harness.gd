extends Node
## Headless Arena-Overlay-Smoke — HOST (M4-D.4).
## Prueft: Level-Up-Overlay oeffnet sich im Koop-Modus fuer den lokalen Host-Spieler.
## Ablauf:
##   1. Host startet (solo, kein Client noetig — is_coop() true nach host_game()).
##   2. Echte Server-Room-Arena laden.
##   3. Host-eigenen Spieler (Player_1) mit gain_xp(99999) zum Level-Up zwingen.
##   4. Pollt: UpgradeSelection.visible == true UND _choices.size() > 0.
## Port 9090 (M4-D.4-Smoke, kein Konflikt mit anderen Smokes).
const TIMEOUT := 60.0
const PORT := 9090
const ARENA_SCENE := "res://scenes/arenas/main_server_room.tscn"

@export var _obs := false
var _e := 0.0
var _scene_loaded := false
var _xp_injected := false
var _done := false


func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_overlay_host_harness.gd")).new()
		o._obs = true
		o.name = "ArenaOverlayHostObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	## Solo-Host: is_coop() wird true, CoopManager._active = true.
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	## Arena laden ohne auf einen Client zu warten — der Host-eigene Player_1
	## zaehlt als lokaler Spieler (_coop_peer_id == 1 == local_peer_id).
	if RunManager and not RunManager._run_active:
		if GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
	CoopManager.host_start_session(ARENA_SCENE)
	print("HOST_UP port=%d arena_load_started" % PORT)


func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)


func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if _e > TIMEOUT:
		print("HOST_FAIL timeout scene_loaded=%s xp_injected=%s" % [str(_scene_loaded), str(_xp_injected)])
		_done = true
		get_tree().quit(1)
		return

	## Szene geladen wenn Player_1 erscheint.
	if not _scene_loaded:
		if _find_node("Player_1") != null:
			_scene_loaded = true
			print("HOST_SCENE_LOADED t=%.2f" % _e)
		return

	## Einmalig XP injizieren sobald die Szene fertig ist.
	if not _xp_injected:
		var player := _find_node("Player_1")
		if player == null or not player.has_method("gain_xp"):
			return
		## Warten bis _coop_xp existiert (wird in _coop_setup_upgrades deferred erstellt).
		if not player.has_method("get_coop_xp_manager") or player.get_coop_xp_manager() == null:
			return
		print("HOST_XP_INJECT player=Player_1 xp=99999")
		player.gain_xp(99999)
		_xp_injected = true
		return

	## Overlay suchen und sichtbar + Choices pruefen.
	var overlay := _find_node("UpgradeSelection")
	if overlay == null:
		## Erneut suchen — Node-Name koennte variieren.
		overlay = get_tree().root.find_child("UpgradeSelection*", true, false)
	if overlay == null:
		if _e > TIMEOUT * 0.5:
			print("HOST_FAIL overlay_node_not_found after %.1fs" % _e)
			_done = true
			get_tree().quit(1)
		return

	## _coop_local_player muss verbunden sein (deferred connect).
	var coop_player = overlay.get("_coop_local_player")
	if coop_player == null:
		## Noch nicht verbunden — weiter warten.
		return

	## Pruefen ob Overlay offen + Choices vorhanden.
	if overlay.visible:
		var choices = overlay.get("_choices")
		var choices_size: int = choices.size() if choices != null else 0
		print("HOST_OVERLAY_OPEN visible=true choices=%d coop_player=%s" % [choices_size, str(coop_player.name)])
		if choices_size > 0:
			print("HOST_PASS overlay_wired=true coop_player_connected=true choices_populated=true")
			_done = true
			get_tree().quit(0)
		else:
			## Overlay offen aber leer — kann kurz nach dem Oeffnen passieren (wait).
			pass
	## Sonst: weiter warten bis visible.

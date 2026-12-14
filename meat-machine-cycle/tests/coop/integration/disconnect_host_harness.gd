extends Node
## Headless Disconnect-Smoke — HOST (M5 #4). Laedt Arena, der Client disconnectet nach dem Load.
## Prueft: Host markiert den weggefallenen Peer als down, der Run laeuft weiter (NICHT alle down,
## immer noch in der Arena — kein vorzeitiges Run-Ende durch einen Geister-Spieler). Port 9101.
const TIMEOUT := 50.0
const PORT := 9101
const ARENA := "res://scenes/arenas/main_server_room.tscn"
@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _other := 0
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/disconnect_host_harness.gd")).new()
		o._obs = true; o.name = "DcHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	if not CoopManager.host_game(PORT): print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active and GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA)
		for pid in CoopManager.get_roster():
			if pid != 1: _other = pid; break
		print("HOST_STARTED other=%d" % _other)
	if _started and not _loaded and _other != 0 and _find_node("Player_%d" % _other) != null:
		_loaded = true; print("HOST_LOADED t=%.2f" % _e)
	# Auf den Client-Disconnect warten → Host sollte den Peer down markiert haben.
	if _loaded and CoopManager.is_peer_down(_other):
		_done = true
		var alldown := CoopManager.are_all_players_down()
		var cs := get_tree().current_scene
		var still: bool = cs != null and cs.scene_file_path == ARENA
		print("HOST_DISCONNECT_HANDLED down=%s alldown=%s still_in_arena=%s" % [str(CoopManager.is_peer_down(_other)), str(alldown), str(still)])
		if not alldown and still:
			print("HOST_PASS ghost_marked_down_run_continues=true"); get_tree().quit(0)
		else:
			print("HOST_FAIL alldown=%s still=%s" % [str(alldown), str(still)]); get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s peer_down=%s" % [str(_loaded), str(CoopManager.is_peer_down(_other))]); _done = true; get_tree().quit(1)

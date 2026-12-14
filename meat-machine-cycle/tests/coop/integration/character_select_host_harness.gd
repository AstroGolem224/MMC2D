extends Node
## Headless Per-Peer-Charakter-Koop-Smoke — HOST (Phase 3.3).
## Host wählt 'dr_fleisch', Client 'null'. Host wartet bis die Client-Wahl registriert ist,
## startet die echte Kampagne (start_run + arena[0]). Prüft: Player_1 = dr_fleisch-Szene,
## Player_<client> = null-Szene (per-Peer apply_character_data). Distinkte scene_file_path. Port 9095.
const TIMEOUT := 70.0
const PORT := 9095
const HOST_CHAR := "dr_fleisch"
const CLIENT_CHAR := "null"
const HOST_SCENE_SUFFIX := "dr_fleisch.tscn"
const CLIENT_SCENE_SUFFIX := "null.tscn"
const PASS_DELAY := 4.0

@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _other := 0
var _load_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/character_select_host_harness.gd")).new()
		o._obs = true
		o.name = "CharSelHostObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	CoopManager.set_local_character(HOST_CHAR)
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	print("HOST_UP port=%d char=%s" % [PORT, HOST_CHAR])

func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)

func _other_peer() -> int:
	for pid in CoopManager._peers:
		if pid != 1:
			return pid
	return 0

func _scene_suffix(nm: String) -> String:
	var n := _find_node(nm)
	return n.scene_file_path if n else ""

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	# Warten, bis der Client verbunden ist UND seine Charakter-Wahl beim Host registriert wurde.
	if not _started and CoopManager.player_count() >= 2:
		_other = _other_peer()
		if _other != 0 and CoopManager.get_peer_character(_other) == CLIENT_CHAR:
			_started = true
			if RunManager and not RunManager._run_active:
				RunManager.start_run(StringName(HOST_CHAR))
			var first: String = RunManager.get_next_arena_scene() if RunManager else ""
			if first.is_empty():
				first = "res://scenes/arenas/arena_main.tscn"
			CoopManager.host_start_session(first)
			print("HOST_STARTED other=%d first=%s" % [_other, first])
	if _started and not _loaded:
		if _find_node("Player_1") != null and _find_node("Player_%d" % _other) != null:
			_loaded = true
			_load_t = _e
			print("HOST_LOADED t=%.2f" % _e)
	if _loaded and (_e - _load_t) > PASS_DELAY:
		_done = true
		var h := _scene_suffix("Player_1")
		var c := _scene_suffix("Player_%d" % _other)
		print("HOST_SCENES host_player=%s client_player=%s" % [h, c])
		if h.ends_with(HOST_SCENE_SUFFIX) and c.ends_with(CLIENT_SCENE_SUFFIX):
			print("HOST_PASS per_peer_character=true")
			get_tree().quit(0)
		else:
			print("HOST_FAIL falsche Charakter-Szenen (erwartet %s / %s)" % [HOST_SCENE_SUFFIX, CLIENT_SCENE_SUFFIX])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s other_char=%s" % [str(_started), str(_loaded), CoopManager.get_peer_character(_other_peer())])
		_done = true
		get_tree().quit(1)

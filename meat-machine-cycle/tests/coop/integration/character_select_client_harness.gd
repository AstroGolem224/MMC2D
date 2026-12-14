extends Node
## Headless Per-Peer-Charakter-Koop-Smoke — CLIENT (Phase 3.3).
## Client wählt 'null' VOR dem Join (→ via _rpc_register_peer beim Host registriert).
## Prüft nach Kampagnen-Load: Player_1 = dr_fleisch-Szene (Host), Player_<self> = null-Szene
## (eigene Wahl, korrekt repliziert). Port 9095.
const TIMEOUT := 70.0
const PORT := 9095
const CLIENT_CHAR := "null"
const HOST_SCENE_SUFFIX := "dr_fleisch.tscn"
const CLIENT_SCENE_SUFFIX := "null.tscn"
const JOIN_DELAY := 1.0
const PASS_DELAY := 3.0

@export var _obs := false
var _e := 0.0
var _loaded := false
var _load_t := 0.0
var _me := 0  ## früh festgehalten — nach Host-Quit liefert get_unique_id() sonst 1 (Disconnect)
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/character_select_client_harness.gd")).new()
		o._obs = true
		o.name = "CharSelClientObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	# Charakter VOR dem Join setzen → _on_connected_to_server registriert ihn beim Host.
	CoopManager.set_local_character(CLIENT_CHAR)
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING port=%d char=%s" % [PORT, CLIENT_CHAR])

func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)

func _scene_suffix(nm: String) -> String:
	var n := _find_node(nm)
	return n.scene_file_path if n else ""

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _loaded:
		var me := CoopManager.local_peer_id()
		if _find_node("Player_1") != null and me != 0 and me != 1 and _find_node("Player_%d" % me) != null:
			_loaded = true
			_load_t = _e
			_me = me  # früh festhalten (vor möglichem Host-Quit/Disconnect)
			print("CLIENT_LOADED me=%d t=%.2f" % [me, _e])
	if _loaded and (_e - _load_t) > PASS_DELAY:
		_done = true
		var h := _scene_suffix("Player_1")
		var c := _scene_suffix("Player_%d" % _me)
		print("CLIENT_SCENES me=%d host_player=%s self_player=%s" % [_me, h, c])
		if h.ends_with(HOST_SCENE_SUFFIX) and c.ends_with(CLIENT_SCENE_SUFFIX):
			print("CLIENT_PASS per_peer_character_replicated=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL falsche Charakter-Szenen (erwartet %s / %s)" % [HOST_SCENE_SUFFIX, CLIENT_SCENE_SUFFIX])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_loaded))
		_done = true
		get_tree().quit(1)

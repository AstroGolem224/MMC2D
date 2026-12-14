extends Node
## Headless Arena-Transition-Smoke — CLIENT (M4-D.5).
## Verbindet mit dem Host, wartet auf Arena-Load, dann auf den synchronen
## Szenen-Wechsel den der Host per host_start_session() ausloest.
## Prueft: aktuelle Szene ist nicht mehr die Arena (= synchroner Wechsel angekommen).
const TIMEOUT := 70.0
const PORT := 9091
const JOIN_DELAY := 1.0
const ARENA_SCENE := "res://scenes/arenas/main_server_room.tscn"
## Maximale Zeit ab Arena-Load bis der Szenen-Wechsel den Client erreicht haben muss.
## Host triggert Wave-Complete nach ~5s; Wechsel dauert ~2s; RPC-Overhead headless ~2s.
const TRANSITION_WAIT := 25.0

@export var _obs := false
var _e := 0.0
var _arena_loaded := false
var _arena_load_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_transition_client_harness.gd")).new()
		o._obs = true
		o.name = "ArenaTransitionClientObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING port=%d" % PORT)

func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	# Szene geladen wenn Player_1 erscheint (host_start_session broadcastet).
	if not _arena_loaded:
		if _find_node("Player_1") != null:
			_arena_loaded = true
			_arena_load_t = _e
			print("CLIENT_ARENA_LOADED t=%.2f" % _e)
	# Pruefe Szenen-Wechsel: Host erzwingt Wave-Complete ca. 5s nach Load.
	# Client darf KEINEN eigenen change_scene ausfuehren — nur den vom Host per RPC.
	if _arena_loaded and not _done:
		var elapsed := _e - _arena_load_t
		if elapsed > TRANSITION_WAIT:
			_done = true
			var cur := get_tree().current_scene
			var cur_path := cur.scene_file_path if cur else ""
			print("CLIENT_RESULT current_scene=%s elapsed_since_arena=%.2f" % [cur_path, elapsed])
			if cur_path != ARENA_SCENE and cur_path != "":
				print("CLIENT_PASS transition_received=true target=%s" % cur_path)
				get_tree().quit(0)
			else:
				print("CLIENT_FAIL still_in_arena (path=%s) — host_start_session RPC nicht angekommen?" % cur_path)
				get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_arena_loaded))
		_done = true
		get_tree().quit(1)

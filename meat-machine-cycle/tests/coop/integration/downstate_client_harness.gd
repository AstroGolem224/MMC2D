extends Node
## Headless Down-State-Koop-Smoke — CLIENT (Phase 3.2).
## Verbindet, wartet auf die Arena, dann auf das host-getriebene Run-Ende (death_screen),
## das erst kommt, wenn ALLE Spieler down sind. Port 9094.
const TIMEOUT := 70.0
const PORT := 9094
const JOIN_DELAY := 1.0

@export var _obs := false
var _e := 0.0
var _arena_loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/downstate_client_harness.gd")).new()
		o._obs = true
		o.name = "DownstateClientObs"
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

func _scene_path() -> String:
	var c := get_tree().current_scene
	return c.scene_file_path if c else ""

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _arena_loaded and _find_node("Player_1") != null:
		_arena_loaded = true
		print("CLIENT_ARENA_LOADED t=%.2f" % _e)
	if _arena_loaded and _scene_path().ends_with("death_screen.tscn"):
		_done = true
		print("CLIENT_RUN_ENDED")
		print("CLIENT_PASS")
		get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL no_run_end scene=%s" % _scene_path())
		_done = true
		get_tree().quit(1)

extends Node
## Headless Multi-Arena-Koop-Smoke — CLIENT (Phase 3.1).
## Verbindet, wartet auf Biom A (Office), dann auf den host-getriebenen Wechsel zu Biom B.
## Prüft: current_scene wechselt weg von Biom A + Player_1 vorhanden (synchroner Load). Port 9093.
const TIMEOUT := 60.0
const PORT := 9093
const JOIN_DELAY := 1.0

@export var _obs := false
var _e := 0.0
var _a_loaded := false
var _a_path := ""
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/multiarena_client_harness.gd")).new()
		o._obs = true
		o.name = "MultiArenaClientObs"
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
	if not _a_loaded:
		if _find_node("Player_1") != null and get_tree().current_scene != null:
			_a_loaded = true
			_a_path = get_tree().current_scene.scene_file_path
			print("CLIENT_BIOME_A_LOADED path=%s t=%.2f" % [_a_path, _e])
		return
	# Auf Wechsel zu Biom B warten.
	var cur := get_tree().current_scene
	var cur_path := cur.scene_file_path if cur else ""
	if cur_path != "" and cur_path != _a_path and _find_node("Player_1") != null:
		_done = true
		print("CLIENT_BIOME_B_LOADED path=%s" % cur_path)
		print("CLIENT_PASS advanced=true")
		get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL no_advance a=%s cur=%s" % [_a_path, cur_path])
		_done = true
		get_tree().quit(1)

extends Node
## Headless CEO-Boss-Replikations-Smoke — CLIENT (Phase 2).
## Verbindet mit dem Host, wartet auf den replizierten Boss (Room-Child mit Boss-Szene).
## Boss-Detektion ueber scene_file_path → unterscheidet Boss von Trash-Enemy_<seq>.
## Port 9090.
const TIMEOUT := 60.0
const PORT := 9090
const JOIN_DELAY := 1.0
const BOSS_SCENE_SUFFIX := "merger_megalith_boss.tscn"

@export var _obs := false
var _e := 0.0
var _scene_loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/ceo_boss_client_harness.gd")).new()
		o._obs = true
		o.name = "CeoBossClientObs"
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

func _find_boss() -> Node:
	var room := _find_node("Room")
	if room == null:
		return null
	for c in room.get_children():
		if c.scene_file_path.ends_with(BOSS_SCENE_SUFFIX):
			return c
	return null

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _scene_loaded:
		if _find_node("Player_1") != null:
			_scene_loaded = true
			print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	if _scene_loaded:
		var boss := _find_boss()
		if boss != null:
			_done = true
			print("CLIENT_BOSS_FOUND name=%s" % boss.name)
			print("CLIENT_PASS boss_replicated=true")
			get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL boss_not_replicated loaded=%s" % str(_scene_loaded))
		_done = true
		get_tree().quit(1)

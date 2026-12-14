extends Node
## Headless Passive-Replikations-Smoke — CLIENT. Wartet auf den replizierten
## Passive-Floating-Text (FloatingCombatText "AKTE GESCHLOSSEN") im Room. Port 9097.
## Gegenstück: passive_repl_host_harness.gd.
const TIMEOUT := 50.0
const PORT := 9097
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _loaded := false
var _done := false


func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/passive_repl_client_harness.gd")).new()
		o._obs = true; o.name = "PrClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	CoopManager.local_character_id = "klaus"
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING port=%d" % PORT)


func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)


func _has_floating_text() -> bool:
	var room := _find_node("Room")
	if room == null:
		return false
	for c in room.get_children():
		if c is FloatingCombatText:
			return true
	return false


func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _loaded and _find_node("Player_1") != null:
		_loaded = true; print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	if _loaded and _has_floating_text():
		_done = true; print("CLIENT_PASS text_replicated=true t=%.2f" % _e); get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL kein replizierter Text loaded=%s" % str(_loaded))
		_done = true; get_tree().quit(1)

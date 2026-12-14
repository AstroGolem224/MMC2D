extends Node
## Headless Boss-Hazard-Sichtbarkeits-Smoke — CLIENT (M5 #2). Wartet auf die replizierte
## visuelle Hazard-Kopie (corruption_puddle) im Room. Port 9099.
const TIMEOUT := 50.0
const PORT := 9099
const FX_SUFFIX := "corruption_puddle.tscn"
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _loaded := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/effect_client_harness.gd")).new()
		o._obs = true; o.name = "FxClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
func _has_fx() -> bool:
	var room := _find_node("Room")
	if room:
		for c in room.get_children():
			if c.scene_file_path.ends_with(FX_SUFFIX): return true
	return false
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _loaded and _find_node("Player_1") != null:
		_loaded = true; print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	if _loaded and _has_fx():
		_done = true; print("CLIENT_PASS effect_replicated=true t=%.2f" % _e); get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL kein replizierter Hazard loaded=%s" % str(_loaded)); _done = true; get_tree().quit(1)

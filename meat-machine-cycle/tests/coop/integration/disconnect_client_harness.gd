extends Node
## Headless Disconnect-Smoke — CLIENT (M5 #4). Joint, wartet bis die Arena geladen ist, und
## disconnectet dann (quit) → simuliert einen Mid-Game-Disconnect. Port 9101.
const TIMEOUT := 50.0
const PORT := 9101
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _loaded := false
var _load_t := 0.0
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/disconnect_client_harness.gd")).new()
		o._obs = true; o.name = "DcClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _loaded and _find_node("Player_1") != null:
		_loaded = true; _load_t = _e; print("CLIENT_LOADED t=%.2f" % _e)
	# Nach kurzem In-Arena-Aufenthalt disconnecten (Prozess beenden → ENet-Disconnect beim Host).
	if _loaded and (_e - _load_t) > 2.0:
		_done = true; print("CLIENT_PASS disconnecting=true"); get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_loaded)); _done = true; get_tree().quit(1)

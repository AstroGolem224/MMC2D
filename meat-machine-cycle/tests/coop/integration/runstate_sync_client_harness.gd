extends Node
## Headless RunState-Sync-Smoke — CLIENT (M4-D.1).
## Verbindet mit dem Host. Pollt bis CoopManager.has_run_state().
## Prueft: run_state_value("enemy_hp_multiplier") ~= 2.5.
const TIMEOUT := 20.0
const PORT := 9087
const JOIN_DELAY := 1.0
const EXPECTED_HP_MULT := 2.5
@export var _obs := false
var _e := 0.0
var _joined := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/runstate_sync_client_harness.gd")).new()
		o._obs = true; o.name = "RunStateSyncClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING port=%d" % PORT)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _joined and CoopManager.is_coop() and not CoopManager.is_host():
		_joined = true
		print("CLIENT_JOINED t=%.2f" % _e)
	if CoopManager.has_run_state():
		var cached: float = CoopManager.run_state_value("enemy_hp_multiplier", -1.0)
		var ok: bool = is_equal_approx(cached, EXPECTED_HP_MULT)
		print("CLIENT_run_state_cached=%.2f ok=%s t=%.2f" % [cached, str(ok), _e])
		_done = true
		if ok:
			print("CLIENT_RESULT run_state_ok=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL run_state mismatch expected=%.1f got=%.2f" % [EXPECTED_HP_MULT, cached])
			get_tree().quit(1)
		return
	if _e > TIMEOUT:
		print("CLIENT_RESULT has_run_state=%s" % str(CoopManager.has_run_state()))
		print("CLIENT_FAIL timeout")
		_done = true
		get_tree().quit(1)

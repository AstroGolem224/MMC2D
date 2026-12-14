extends Node
## Headless RunState-Sync-Smoke — HOST (M4-D.1).
## Setzt RunManager.enemy_hp_multiplier = 2.5, startet Host, wartet auf Client,
## ruft host_start_session (broadcastet den Run-State via _rpc_sync_run_state).
## Prueft lokal: CoopManager.run_state_value("enemy_hp_multiplier") == 2.5 (call_local).
const TIMEOUT := 20.0
const PORT := 9087
const EXPECTED_HP_MULT := 2.5
@export var _obs := false
var _e := 0.0
var _started := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/runstate_sync_host_harness.gd")).new()
		o._obs = true; o.name = "RunStateSyncHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if RunManager:
		RunManager.enemy_hp_multiplier = EXPECTED_HP_MULT
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	print("HOST_UP port=%d enemy_hp_multiplier=%.1f" % [PORT, EXPECTED_HP_MULT])
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		CoopManager.host_start_session("res://scenes/ui/coop_playground.tscn")
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
		# Pruefe call_local: Host cached sich selbst
		var cached: float = CoopManager.run_state_value("enemy_hp_multiplier", -1.0)
		var ok: bool = is_equal_approx(cached, EXPECTED_HP_MULT)
		print("HOST_run_state_cached=%.2f ok=%s" % [cached, str(ok)])
		if ok:
			print("HOST_RESULT run_state_local_ok=true")
			_done = true
			get_tree().quit(0)
		else:
			print("HOST_FAIL run_state_cached mismatch expected=%.1f got=%.2f" % [EXPECTED_HP_MULT, cached])
			_done = true
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout (player_count=%d)" % CoopManager.player_count())
		_done = true
		get_tree().quit(1)

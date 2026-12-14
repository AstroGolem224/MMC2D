extends Node
## Headless Player-Sync-Harness — HOST (input-basierte Host-Authority).
## Observer-an-root überlebt change_scene. Wartet auf Client, startet Spielwiese, drückt
## dann move_left → Player_1 (host-eigen) bewegt sich nach -x. Prüft: Player_1 hat sich
## bewegt UND der Client-Player hat sich bewegt (dessen Input kam per RPC, Host simuliert).
const TIMEOUT := 30.0
const PORT := 9081
const MOVE_AT := 8.0
const CHECK_AFTER := 5.0
@export var _obs := false
var _e := 0.0
var _started := false
var _moving := false
var _p1_spawn := Vector2.ZERO
var _cli_spawn := Vector2.ZERO
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/player_sync_host_harness.gd")).new()
		o._obs = true; o.name = "HostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if not CoopManager.host_game(PORT): print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP")
func _pl(nm: String) -> Node2D:
	return get_tree().root.find_child(nm, true, false) as Node2D
func _cli() -> Node2D:
	var r := CoopManager.get_roster()
	return _pl("Player_%d" % r[1]) if r.size() > 1 else null
func _process(d: float) -> void:
	if not _obs: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		CoopManager.host_start_session("res://scenes/ui/coop_playground.tscn")
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	if _started and not _moving and _e > MOVE_AT:
		var p1 := _pl("Player_1"); var cli := _cli()
		if p1 and cli:
			_moving = true; _p1_spawn = p1.global_position; _cli_spawn = cli.global_position
			Input.action_press(&"move_left")
			print("HOST_INPUT move_left p1_spawn=%s cli_spawn=%s" % [str(_p1_spawn), str(_cli_spawn)])
	if _moving and _e > MOVE_AT + CHECK_AFTER:
		Input.action_release(&"move_left")
		var p1 := _pl("Player_1"); var cli := _cli()
		var p1_moved := p1 != null and p1.global_position.distance_to(_p1_spawn) > 30.0
		var cli_moved := cli != null and cli.global_position.distance_to(_cli_spawn) > 30.0
		print("HOST_RESULT p1_moved=%s cli_moved=%s (p1 %s→%s, cli %s→%s)" % [str(p1_moved), str(cli_moved), str(_p1_spawn), str(p1.global_position) if p1 else "n/a", str(_cli_spawn), str(cli.global_position) if cli else "n/a"])
		get_tree().quit(0 if (p1_moved and cli_moved) else 1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout"); get_tree().quit(1)

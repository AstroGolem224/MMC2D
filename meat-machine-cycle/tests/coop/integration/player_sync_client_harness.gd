extends Node
## Headless Player-Sync-Harness — CLIENT (input-basiert). Verbindet, lädt Spielwiese,
## drückt move_right → der eigene Input geht per RPC an den Host, der simuliert. Prüft:
## Player_1 (host) hat sich bewegt (host→client repliziert) UND der eigene Player hat sich
## bewegt (vom Host simuliert, host→client repliziert).
const TIMEOUT := 30.0
const PORT := 9081
const JOIN_DELAY := 1.0
const MOVE_AT := 8.0
const CHECK_AFTER := 5.0
@export var _obs := false
var _e := 0.0
var _moving := false
var _p1_spawn := Vector2.ZERO
var _own_spawn := Vector2.ZERO
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/player_sync_client_harness.gd")).new()
		o._obs = true; o.name = "ClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING")
func _pl(nm: String) -> Node2D:
	return get_tree().root.find_child(nm, true, false) as Node2D
func _own() -> Node2D:
	return _pl("Player_%d" % CoopManager.local_peer_id())
func _process(d: float) -> void:
	if not _obs: return
	_e += d
	if not _moving and _e > MOVE_AT:
		var own := _own(); var p1 := _pl("Player_1")
		if own and p1:
			_moving = true; _own_spawn = own.global_position; _p1_spawn = p1.global_position
			Input.action_press(&"move_right")
			print("CLIENT_INPUT move_right own_spawn=%s p1_spawn=%s" % [str(_own_spawn), str(_p1_spawn)])
	if _moving and _e > MOVE_AT + CHECK_AFTER:
		Input.action_release(&"move_right")
		var own := _own(); var p1 := _pl("Player_1")
		var p1_moved := p1 != null and p1.global_position.distance_to(_p1_spawn) > 30.0
		var own_moved := own != null and own.global_position.distance_to(_own_spawn) > 30.0
		print("CLIENT_RESULT p1_moved=%s own_moved=%s" % [str(p1_moved), str(own_moved)])
		get_tree().quit(0 if (p1_moved and own_moved) else 1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout"); get_tree().quit(1)

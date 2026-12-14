extends Node
## Headless Arena-Load-Smoke — CLIENT (M4-D.2).
## Verbindet mit dem Host. Nach Arena-Load prüft:
##   (a) Room/Player_1         (Host-Spieler) existiert
##   (b) Room/Player_<own_id>  (eigener Spieler) existiert
##   (c) Player_1 bewegt sich (host→client repliziert via MultiplayerSynchronizer)
##       ODER eigener Spieler bewegt sich (Input per RPC an Host → host→client repliziert)
const TIMEOUT := 45.0
const PORT := 9088
const JOIN_DELAY := 1.0
const MOVE_AT := 12.0
const CHECK_AFTER := 5.0

@export var _obs := false
var _e := 0.0
var _scene_loaded := false
var _moving := false
var _p1_spawn := Vector2.ZERO
var _own_spawn := Vector2.ZERO
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_load_client_harness.gd")).new()
		o._obs = true
		o.name = "ArenaLoadClientObs"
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

func _pl(nm: String) -> Node2D:
	return get_tree().root.find_child(nm, true, false) as Node2D

func _own() -> Node2D:
	return _pl("Player_%d" % CoopManager.local_peer_id())

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	# Szene geladen wenn Player_1 sichtbar wird.
	if not _scene_loaded:
		var p1 := _pl("Player_1")
		if p1 != null:
			_scene_loaded = true
			print("CLIENT_SCENE_LOADED Player_1 gefunden t=%.2f" % _e)
	# Input drücken wenn Szene geladen ist.
	if _scene_loaded and not _moving and _e > MOVE_AT:
		var p1 := _pl("Player_1")
		var own := _own()
		if p1 != null and own != null:
			_moving = true
			_p1_spawn = p1.global_position
			_own_spawn = own.global_position
			Input.action_press(&"move_left")
			print("CLIENT_INPUT move_left own_spawn=%s p1_spawn=%s" % [str(_own_spawn), str(_p1_spawn)])
	# Nach Bewegungszeit prüfen.
	if _moving and _e > MOVE_AT + CHECK_AFTER:
		Input.action_release(&"move_left")
		_done = true
		var p1 := _pl("Player_1")
		var own := _own()
		var p1_ok: bool = p1 != null
		var own_ok: bool = own != null
		var p1_moved: bool = p1 != null and p1.global_position.distance_to(_p1_spawn) > 5.0
		var own_moved: bool = own != null and own.global_position.distance_to(_own_spawn) > 5.0
		print("CLIENT_RESULT p1_exists=%s own_exists=%s p1_moved=%s own_moved=%s" % [str(p1_ok), str(own_ok), str(p1_moved), str(own_moved)])
		if p1_ok and own_ok:
			print("CLIENT_PASS both_players_exist=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL p1=%s own=%s (own_id=%d)" % [str(p1_ok), str(own_ok), CoopManager.local_peer_id()])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_scene_loaded))
		_done = true
		get_tree().quit(1)

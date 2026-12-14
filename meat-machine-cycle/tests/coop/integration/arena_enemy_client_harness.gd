extends Node
## Headless Arena-Enemy-Smoke — CLIENT (M4-D.3).
## Verbindet mit dem Host, wartet auf replizierten Gegner (Room/Enemy_<n>).
## Prueft: Enemy_<n> existiert client-seitig (Spawn-RPC repliziert).
const TIMEOUT := 60.0
const PORT := 9089
const JOIN_DELAY := 1.0
## Grosszuegiges Fenster: Warten bis Host spawnt + RPC-Propagation.
const ENEMY_WAIT := 35.0

@export var _obs := false
var _e := 0.0
var _scene_loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_enemy_client_harness.gd")).new()
		o._obs = true
		o.name = "ArenaEnemyClientObs"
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

func _find_enemy() -> Node:
	for i in range(1, 20):
		var e := _find_node("Enemy_%d" % i)
		if e != null:
			return e
	return null

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	# Szene geladen wenn Player_1 erscheint.
	if not _scene_loaded:
		if _find_node("Player_1") != null:
			_scene_loaded = true
			print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	# Warte bis Host Gegner gespawnt hat + RPC propagiert ist.
	if _scene_loaded and _e > ENEMY_WAIT:
		_done = true
		var enemy := _find_enemy()
		if enemy != null:
			var pos := (enemy as Node2D).global_position if enemy is Node2D else Vector2.ZERO
			print("CLIENT_ENEMY_FOUND name=%s pos=%s" % [enemy.name, str(pos)])
			print("CLIENT_PASS enemy_replicated=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL enemy_not_found after %.1fs — Spawn-RPC nicht angekommen?" % _e)
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_scene_loaded))
		_done = true
		get_tree().quit(1)

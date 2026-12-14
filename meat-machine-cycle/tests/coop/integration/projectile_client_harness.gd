extends Node
## Headless Projektil-Sichtbarkeits-Smoke — CLIENT (M5).
## Verbindet, wartet auf die replizierte visuelle Projektil-Kopie im Room (host-autoritativer
## Schuss → _rpc_spawn_projectile). Ohne die Replikation sähe der Client NIE ein Projektil. Port 9098.
const TIMEOUT := 70.0
const PORT := 9098
const JOIN_DELAY := 1.0

@export var _obs := false
var _e := 0.0
var _loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/projectile_client_harness.gd")).new()
		o._obs = true
		o.name = "ProjClientObs"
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

func _has_projectile() -> bool:
	var room := _find_node("Room")
	if room:
		for c in room.get_children():
			if c is Projectile:
				return true
	var cs := get_tree().current_scene
	if cs:
		for c in cs.get_children():
			if c is Projectile:
				return true
	return false

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _loaded and _find_node("Player_1") != null:
		_loaded = true
		print("CLIENT_SCENE_LOADED t=%.2f" % _e)
	if _loaded and _has_projectile():
		_done = true
		print("CLIENT_PASS projectile_replicated=true t=%.2f" % _e)
		get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_FAIL kein repliziertes Projektil loaded=%s" % str(_loaded))
		_done = true
		get_tree().quit(1)

extends Node
## Headless Spieler-HP-Replikations-Smoke — CLIENT (M5).
## Verbindet, merkt sich früh seine peer_id + die volle Start-HP seines Spielers, und prüft,
## dass die HP nach dem host-seitigen Schaden auf dem Replikat SINKT (host→client-Sync). Port 9097.
const TIMEOUT := 60.0
const PORT := 9097
const JOIN_DELAY := 1.0
const PASS_DELAY := 3.0

@export var _obs := false
var _e := 0.0
var _loaded := false
var _load_t := 0.0
var _me := 0
var _start_hp := -1.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/player_hp_client_harness.gd")).new()
		o._obs = true
		o.name = "PlayerHpClientObs"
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

func _hc() -> Node:
	var p := _find_node("Player_%d" % _me)
	return p.get_node_or_null("HealthComponent") if p else null

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _loaded:
		var me := CoopManager.local_peer_id()
		if me != 0 and me != 1 and _find_node("Player_%d" % me) != null:
			_me = me
			var hc := _hc()
			if hc:
				_loaded = true
				_load_t = _e
				_start_hp = hc.current_hp
				print("CLIENT_LOADED me=%d start_hp=%.1f t=%.2f" % [_me, _start_hp, _e])
	if _loaded and (_e - _load_t) > PASS_DELAY:
		_done = true
		var hc := _hc()
		var hp: float = hc.current_hp if hc else -1.0
		var mx: float = hc.max_hp if hc else -1.0
		print("CLIENT_HP hp=%.1f max=%.1f start=%.1f" % [hp, mx, _start_hp])
		if hp >= 0.0 and mx > 0.0 and hp < mx and hp < _start_hp:
			print("CLIENT_PASS hp_replicated=true")
			get_tree().quit(0)
		else:
			print("CLIENT_FAIL HP nicht gesunken (Sync fehlt?) hp=%.1f start=%.1f max=%.1f" % [hp, _start_hp, mx])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("CLIENT_FAIL timeout loaded=%s" % str(_loaded))
		_done = true
		get_tree().quit(1)

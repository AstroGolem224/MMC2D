extends Node
## Headless Enemy-Combat-Harness — CLIENT.
## Verbindet, laedt Spielwiese (vom Host gestartet). Pollt Enemy_0:
##   hp_dropped: current_hp < max_hp (und max_hp > 0) — HP-Replikation via _rpc_sync_hp
##   despawned:  Enemy_0 nicht mehr im Baum — Tod-Replikation via _rpc_die
## Erfolg wenn hp_dropped AND despawned. M3-Abnahmetest.
const TIMEOUT := 25.0
const PORT := 9083
const JOIN_DELAY := 1.0
@export var _obs := false
var _e := 0.0
var _saw_enemy := false
var _hp_dropped := false
var _despawned := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/enemy_combat_client_harness.gd")).new()
		o._obs = true; o.name = "EnemyCombatClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("CLIENT_JOINING port=%d" % PORT)
func _enemy() -> Node:
	return get_tree().root.find_child("Enemy_0", true, false)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	var en := _enemy()
	if en:
		if not _saw_enemy:
			_saw_enemy = true
			print("CLIENT_SAW_ENEMY t=%.2f" % _e)
		if not _hp_dropped:
			var hc = en.get_node_or_null("HealthComponent")
			if hc:
				var cur: float = hc.current_hp
				var mx: float = hc.max_hp
				if mx > 0.0 and cur < mx:
					_hp_dropped = true
					print("CLIENT_hp_dropped current_hp=%.1f max_hp=%.1f t=%.2f" % [cur, mx, _e])
	else:
		if _saw_enemy and not _despawned:
			_despawned = true
			print("CLIENT_despawned t=%.2f" % _e)
	if _hp_dropped and _despawned:
		_done = true
		print("CLIENT_RESULT hp_dropped=true despawned=true")
		get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_RESULT hp_dropped=%s despawned=%s saw_enemy=%s" % [str(_hp_dropped), str(_despawned), str(_saw_enemy)])
		print("CLIENT_FAIL timeout")
		get_tree().quit(1)

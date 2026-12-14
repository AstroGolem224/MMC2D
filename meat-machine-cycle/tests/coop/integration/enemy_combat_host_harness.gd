extends Node
## Headless Enemy-Combat-Harness — HOST.
## Observer-an-root ueberlebt change_scene. Wartet auf Client, startet Spielwiese.
## Prueft: (a) max_hp == base*2 (HP-Scaling), (b) Enemy_0 stirbt (Tod-Replikation host-seitig).
## M3-Abnahmetest: HP-Scaling + HP/Tod-Replikation.
const TIMEOUT := 25.0
const PORT := 9083
## Muss mit resources/enemies/01_office/cubicle_drone_data.tres (max_health) synchron bleiben —
## bei Balance-Aenderung der cubicle_drone-Basis-HP hier nachziehen.
const BASE_HP := 30.0
const EXPECTED_MAX_HP := BASE_HP * 2.0  # 2 Spieler (Host+Client) -> hp_scale_factor()==2.0
@export var _obs := false
var _e := 0.0
var _started := false
var _saw_enemy := false
var _hp_scale_ok := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/enemy_combat_host_harness.gd")).new()
		o._obs = true; o.name = "EnemyCombatHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	print("HOST_UP port=%d" % PORT)
func _enemy() -> Node:
	return get_tree().root.find_child("Enemy_0", true, false)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		CoopManager.host_start_session("res://scenes/ui/coop_playground.tscn")
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	if _started:
		var en := _enemy()
		if en:
			if not _saw_enemy:
				_saw_enemy = true
				var hc = en.get_node_or_null("HealthComponent")
				if hc:
					var mhp: float = hc.max_hp
					_hp_scale_ok = is_equal_approx(mhp, EXPECTED_MAX_HP)
					print("HOST_max_hp=%.1f (erwartet=%.1f ok=%s)" % [mhp, EXPECTED_MAX_HP, str(_hp_scale_ok)])
					if not _hp_scale_ok:
						print("HOST_FAIL hp_scale mismatch max_hp=%.1f expected=%.1f" % [mhp, EXPECTED_MAX_HP])
						_done = true
						get_tree().quit(1)
						return
				else:
					print("HOST_WARN HealthComponent nicht gefunden")
		else:
			if _saw_enemy and _hp_scale_ok:
				_done = true
				print("HOST_RESULT hp_scale_ok=true enemy_dead=true")
				get_tree().quit(0)
	if _e > TIMEOUT:
		var en2 := _enemy()
		print("HOST_RESULT hp_scale_ok=%s enemy_dead=%s saw_enemy=%s" % [str(_hp_scale_ok), str(en2 == null and _saw_enemy), str(_saw_enemy)])
		print("HOST_FAIL timeout")
		get_tree().quit(1)

extends Node
## Headless Progression-LevelUp-Harness — HOST (M4-C.2).
## Ablauf:
##   Phase 1 (Isolation):
##     1. Host startet, wartet auf Client.
##     2. Spielwiese laden (coop_playground).
##     3. Client-Spieler mit gain_xp(99999) zum Level-Up zwingen.
##     4. Host pollt: client_upgrades.get_collected_count() > 0 (Upgrade angewendet).
##     5. Isolation: host_upgrades.get_collected_count() == 0.
##   Phase 2 (Mehrfach-Level-Up / Offer-Queue — Fix 4):
##     6. Client-Spieler mit gain_xp(99999) nochmals 3 Level-Ups erzwingen (genug XP).
##     7. Pollt bis client_upgrades.get_collected_count() == PHASE1_COUNT + 3.
##        Beweist: alle 3 Level-Ups wurden sequenziell angeboten und vom Client gepickt.
## Erwartet: PROGRESSION-LEVELUP_PASS

const TIMEOUT := 60.0
const PORT := 9086
const XP_INJECT := 99999
const MULTI_LEVELS := 3
const MULTI_XP_INJECT := 99999 * MULTI_LEVELS

@export var _obs := false
var _e := 0.0
var _started := false
var _xp_injected := false
var _phase1_done := false
var _multi_xp_injected := false
var _phase1_count := 0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/progression_levelup_host_harness.gd")).new()
		o._obs = true
		o.name = "ProgressionLevelupHostObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if not CoopManager.host_game(PORT):
		print("PROGRESSION-LEVELUP_FAIL host_game fehlgeschlagen")
		get_tree().quit(1)
		return
	print("PROGRESSION-LEVELUP_HOST_UP port=%d" % PORT)


func _host_player() -> Node:
	return get_tree().root.find_child("Player_1", true, false)


func _client_player() -> Node:
	var roster: Array = CoopManager.get_roster() if CoopManager.has_method("get_roster") else []
	for pid in roster:
		if pid != 1:
			return get_tree().root.find_child("Player_%d" % pid, true, false)
	return null


func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if _e > TIMEOUT:
		var cp := _client_player()
		var hp := _host_player()
		var cc: int = cp._coop_upgrades.get_collected_count() if (cp and cp._coop_upgrades) else -1
		var hc: int = hp._coop_upgrades.get_collected_count() if (hp and hp._coop_upgrades) else -1
		print("PROGRESSION-LEVELUP_RESULT client_upgrades=%d host_upgrades=%d" % [cc, hc])
		print("PROGRESSION-LEVELUP_FAIL timeout")
		_done = true
		get_tree().quit(1)
		return
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		CoopManager.host_start_session("res://scenes/ui/coop_playground.tscn")
		print("PROGRESSION-LEVELUP_STARTED roster=%s" % str(CoopManager.get_roster()))
		return
	if not _started:
		return

	## Phase 1: erstes XP-Inject
	if not _xp_injected:
		var cp := _client_player()
		if cp == null:
			return
		if not cp.has_method("gain_xp"):
			return
		var um = cp.get_coop_upgrade_manager() if cp.has_method("get_coop_upgrade_manager") else null
		if um == null:
			return
		print("PROGRESSION-LEVELUP_XP_INJECT player=%s xp=%d" % [cp.name, XP_INJECT])
		cp.gain_xp(XP_INJECT)
		_xp_injected = true
		return

	## Phase 1 abwarten
	if not _phase1_done:
		var cp := _client_player()
		var hp := _host_player()
		if cp == null or hp == null:
			return
		var um_client = cp.get_coop_upgrade_manager() if cp.has_method("get_coop_upgrade_manager") else null
		var um_host = hp.get_coop_upgrade_manager() if hp.has_method("get_coop_upgrade_manager") else null
		if um_client == null:
			return
		var client_count: int = um_client.get_collected_count()
		var host_count: int = um_host.get_collected_count() if um_host else 0
		if client_count > 0:
			print("PROGRESSION-LEVELUP_RESULT client_upgrades=%d host_upgrades=%d" % [client_count, host_count])
			if host_count != 0:
				_done = true
				print("PROGRESSION-LEVELUP_FAIL host_also_upgraded=%d (Isolation verletzt)" % host_count)
				get_tree().quit(1)
				return
			_phase1_count = client_count
			_phase1_done = true
			print("PROGRESSION-LEVELUP_PHASE1_PASS client_upgraded=true host_isolated=true")
		return

	## Phase 2: Mehrfach-Level-Up-Inject (Fix 4 Beweis)
	if not _multi_xp_injected:
		var cp := _client_player()
		if cp == null:
			return
		print("PROGRESSION-LEVELUP_MULTI_INJECT player=%s xp=%d levels=%d" % [cp.name, MULTI_XP_INJECT, MULTI_LEVELS])
		## Genug XP fuer mehrere Level-Ups auf einmal — loest N leveled_up-Signale aus.
		cp.gain_xp(MULTI_XP_INJECT)
		_multi_xp_injected = true
		return

	## Phase 2 abwarten: client muss _phase1_count + MULTI_LEVELS Upgrades gesammelt haben.
	var cp := _client_player()
	if cp == null:
		return
	var um_client = cp.get_coop_upgrade_manager() if cp.has_method("get_coop_upgrade_manager") else null
	if um_client == null:
		return
	var client_count: int = um_client.get_collected_count()
	var expected: int = _phase1_count + MULTI_LEVELS
	if client_count >= expected:
		print("PROGRESSION-LEVELUP_MULTI_RESULT client_upgrades=%d expected=%d" % [client_count, expected])
		print("PROGRESSION-LEVELUP_PASS client_upgraded=true host_isolated=true multi_levelup=true")
		_done = true
		get_tree().quit(0)

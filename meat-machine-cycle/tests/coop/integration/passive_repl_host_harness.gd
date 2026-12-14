extends Node
## Headless Passive-Replikations-Smoke — HOST. Beweist zweierlei in einer ECHTEN
## 2-Peer-Koop-Session:
##   (1) Das Charakter-Passive spawnt host-seitig (Init-Order-Fix greift im echten
##       Koop-Pfad _setup_koop_players, nicht nur im SP-Unit-Test).
##   (2) Der Passive-Floating-Text repliziert zu Clients (FloatingCombatText via
##       _coop_spawn_effect_class).
## Charakter: Albune (Passive blutrote_buerokratie → minion_died spawnt "AKTE GESCHLOSSEN").
## Port 9097. Gegenstück: passive_repl_client_harness.gd.
const TIMEOUT := 50.0
const PORT := 9097
const ARENA := "res://scenes/arenas/main_server_room.tscn"
@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _fired := false
var _fire_t := 0.0
var _last_emit := -1.0
var _emit_count := 0
var _done := false


func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/passive_repl_host_harness.gd")).new()
		o._obs = true; o.name = "PrHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	CoopManager.local_character_id = "albune"
	if GameManager:
		GameManager.selected_character = preload("res://resources/characters/albune_data.tres")
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP port=%d" % PORT)


func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)


func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active:
			RunManager.start_run(StringName("albune"))
		CoopManager.host_start_session(ARENA)
		print("HOST_STARTED")
	if _started and not _loaded and _find_node("Player_1") != null:
		_loaded = true; print("HOST_SCENE_LOADED t=%.2f" % _e)
	if _loaded and CoopManager.all_peers_arena_ready():
		var p1 := _find_node("Player_1")
		if not _fired:
			# (1) Passive muss host-seitig gespawnt sein (echter Koop-Pfad).
			var has_passive: bool = p1 != null and ("_passive" in p1) and p1._passive != null
			if not has_passive:
				print("HOST_FAIL passive_null"); _done = true; get_tree().quit(1); return
			print("HOST_PASSIVE_ACTIVE")
		# (2) Passive periodisch triggern → Floating-Text (lokal + RPC an Client).
		# Mehrfach, damit der Client trotz Selbst-Free des Texts zuverlässig einen erwischt.
		if (_last_emit < 0.0 or _e - _last_emit >= 0.4) and _emit_count < 6:
			var pos: Vector2 = (p1 as Node2D).global_position if p1 is Node2D else Vector2.ZERO
			EventBus.minion_died.emit(pos, &"test")
			_last_emit = _e; _emit_count += 1
			if not _fired:
				_fired = true; _fire_t = _e; print("HOST_PASSIVE_FIRED t=%.2f" % _e)
	if _fired and (_e - _fire_t) > 3.0:
		_done = true; print("HOST_PASS"); get_tree().quit(0)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s fired=%s" % [str(_loaded), str(_fired)])
		_done = true; get_tree().quit(1)

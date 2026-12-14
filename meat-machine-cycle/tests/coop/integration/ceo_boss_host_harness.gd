extends Node
## Headless CEO-Boss-Replikations-Smoke — HOST (Phase 2).
## Host laedt die CEO-Arena, triggert nach Arena-Ready EINE Boss-Welle (_spawn_boss_wave(0))
## und prueft, dass der Boss host-seitig existiert (Replikation an Client via _rpc_spawn_boss).
## Boss-Detektion ueber scene_file_path → unterscheidet Boss von Trash-Enemy_<seq>.
## Port 9090 (kein Konflikt mit arena_enemy 9089).
const TIMEOUT := 60.0
const PORT := 9090
const ARENA_SCENE := "res://scenes/arenas/main_ceo_arena.tscn"
const BOSS_SCENE_SUFFIX := "merger_megalith_boss.tscn"
const PASS_DELAY := 4.0   # Sekunden nach Boss-Trigger fuer Propagation + Check

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _boss_triggered := false
var _trigger_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/ceo_boss_host_harness.gd")).new()
		o._obs = true
		o.name = "CeoBossHostObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	print("HOST_UP port=%d" % PORT)

func _find_node(nm: String) -> Node:
	return get_tree().root.find_child(nm, true, false)

func _find_boss() -> Node:
	var room := _find_node("Room")
	if room == null:
		return null
	for c in room.get_children():
		if c.scene_file_path.ends_with(BOSS_SCENE_SUFFIX):
			return c
	return null

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	# Auf Client warten, dann Arena synchron laden.
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA_SCENE)
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	if _started and not _scene_loaded:
		if _find_node("Player_1") != null:
			_scene_loaded = true
			print("HOST_SCENE_LOADED t=%.2f" % _e)
	# Nach Ready + allen Peers bereit: genau EINE Boss-Welle triggern.
	if _scene_loaded and not _boss_triggered and CoopManager.all_peers_arena_ready():
		var arena := get_tree().current_scene
		if arena and arena.has_method("_spawn_boss_wave"):
			arena.call("_spawn_boss_wave", 0)
			_boss_triggered = true
			_trigger_t = _e
			print("HOST_BOSS_TRIGGERED t=%.2f" % _e)
	# Nach Propagation: host-seitigen Boss bestaetigen.
	if _boss_triggered and (_e - _trigger_t) > PASS_DELAY:
		_done = true
		var boss := _find_boss()
		if boss != null:
			print("HOST_BOSS_FOUND name=%s" % boss.name)
			print("HOST_PASS boss_spawned=true")
			get_tree().quit(0)
		else:
			print("HOST_FAIL boss_not_found")
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s triggered=%s" % [str(_started), str(_scene_loaded), str(_boss_triggered)])
		_done = true
		get_tree().quit(1)

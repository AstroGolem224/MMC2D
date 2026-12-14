extends Node
## Headless Mitose-Klon-Koop-Smoke — HOST (Phase 3.4).
## Lädt CEO-Arena, spawnt die Reorg-Committee-Boss-Welle (Index 2), forciert _split() am Boss.
## Prüft: nach dem Split existieren >=2 Reorg-Bosse host-seitig (Original + replizierter Klon).
## Reorg-Detektion über scene_file_path. Port 9096.
const TIMEOUT := 70.0
const PORT := 9096
const ARENA := "res://scenes/arenas/main_ceo_arena.tscn"
const REORG_SUFFIX := "reorg_committee_boss.tscn"
const PASS_DELAY := 4.0

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _boss_spawned := false
var _split_done := false
var _split_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/mitosis_host_harness.gd")).new()
		o._obs = true
		o.name = "MitosisHostObs"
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

func _reorg_bosses() -> Array:
	var out: Array = []
	var room := _find_node("Room")
	if room == null:
		return out
	for c in room.get_children():
		if c.scene_file_path.ends_with(REORG_SUFFIX):
			out.append(c)
	return out

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA)
		print("HOST_STARTED")
	if _started and not _scene_loaded and _find_node("Player_1") != null:
		_scene_loaded = true
		print("HOST_SCENE_LOADED t=%.2f" % _e)
	# Reorg-Boss-Welle (Index 2) spawnen, sobald bereit.
	if _scene_loaded and not _boss_spawned and CoopManager.all_peers_arena_ready():
		var arena := get_tree().current_scene
		if arena and arena.has_method("_spawn_boss_wave"):
			arena.call("_spawn_boss_wave", 2)
			_boss_spawned = true
			print("HOST_BOSS_SPAWNED t=%.2f" % _e)
	# Sobald der Boss existiert: _split() forcieren.
	if _boss_spawned and not _split_done:
		var bosses := _reorg_bosses()
		if bosses.size() >= 1 and bosses[0].has_method("_split"):
			bosses[0].call("_split")
			_split_done = true
			_split_t = _e
			print("HOST_SPLIT_FORCED count_before=%d t=%.2f" % [bosses.size(), _e])
	# Nach Propagation: >=2 Reorg-Bosse host-seitig.
	if _split_done and (_e - _split_t) > PASS_DELAY:
		_done = true
		var n := _reorg_bosses().size()
		if n >= 2:
			print("HOST_REORG_COUNT=%d" % n)
			print("HOST_PASS clone_spawned=true")
			get_tree().quit(0)
		else:
			print("HOST_FAIL nur %d Reorg-Boss(e) nach Split" % n)
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s boss=%s split=%s" % [str(_scene_loaded), str(_boss_spawned), str(_split_done)])
		_done = true
		get_tree().quit(1)

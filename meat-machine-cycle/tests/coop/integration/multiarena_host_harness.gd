extends Node
## Headless Multi-Arena-Koop-Smoke — HOST (Phase 3.1).
## Host lädt Biom A (Office, arena[0]), triggert nach Ready _coop_advance_to_next_biome().
## Prüft: (a) Snapshot lief (CoopManager.get_player_carry(1) nicht leer),
##        (b) Szene wechselte zum nächsten Biom (current_scene != Office),
##        (c) Player_1 (Restore-Ziel) im neuen Biom vorhanden.
## Port 9093.
const TIMEOUT := 60.0
const PORT := 9093
const ARENA_A := "res://scenes/arenas/arena_main.tscn"
const PASS_DELAY := 4.0
const READY_SETTLE := 0.35

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _ready_at := -1.0
var _advanced := false
var _advance_t := 0.0
var _a_path := ""
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/multiarena_host_harness.gd")).new()
		o._obs = true
		o.name = "MultiArenaHostObs"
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

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA_A)
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	if _started and not _scene_loaded:
		if _find_node("Player_1") != null and get_tree().current_scene != null:
			_scene_loaded = true
			_a_path = get_tree().current_scene.scene_file_path
			print("HOST_BIOME_A_LOADED path=%s t=%.2f" % [_a_path, _e])
	# Nach Ready + kurzem Settle-Fenster (damit Client-Observer Biom A sicher sieht): Advance triggern.
	if _scene_loaded and not _advanced and CoopManager.all_peers_arena_ready():
		if _ready_at < 0.0:
			_ready_at = _e
		elif (_e - _ready_at) >= READY_SETTLE:
			var arena := get_tree().current_scene
			if arena and arena.has_method("_coop_advance_to_next_biome"):
				arena.call("_coop_advance_to_next_biome")
				_advanced = true
				_advance_t = _e
				print("HOST_ADVANCE_TRIGGERED carry_stored=%s t=%.2f" % [str(not CoopManager.get_player_carry(1).is_empty()), _e])
	# Nach Propagation: nächstes Biom bestätigen.
	if _advanced and (_e - _advance_t) > PASS_DELAY:
		_done = true
		var cur := get_tree().current_scene
		var cur_path := cur.scene_file_path if cur else ""
		var p1 := _find_node("Player_1")
		var carry_ok := not CoopManager.get_player_carry(1).is_empty()
		if cur_path != "" and cur_path != _a_path and p1 != null and carry_ok:
			print("HOST_BIOME_B_LOADED path=%s player1=%s carry=%s" % [cur_path, str(p1 != null), str(carry_ok)])
			print("HOST_PASS advanced=true")
			get_tree().quit(0)
		else:
			print("HOST_FAIL cur=%s a=%s player1=%s carry=%s" % [cur_path, _a_path, str(p1 != null), str(carry_ok)])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s advanced=%s" % [str(_started), str(_scene_loaded), str(_advanced)])
		_done = true
		get_tree().quit(1)

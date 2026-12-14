extends Node
## Headless Down-State-Koop-Smoke — HOST (Phase 3.2).
## Lädt Server-Room (Koop), tötet Player_1 → prüft: Peer 1 down, NICHT alle down, Run läuft
## weiter (noch in Arena). Tötet dann den 2. Spieler → prüft: alle down → Run endet (death_screen).
## Tötung host-seitig via HealthComponent.take_damage (bypasst Revive/Gates). Port 9094.
const TIMEOUT := 70.0
const PORT := 9094
const ARENA := "res://scenes/arenas/main_server_room.tscn"
const STEP_DELAY := 2.5

@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _other := 0
var _killed_first := false
var _kill1_t := 0.0
var _checked_first := false
var _killed_second := false
var _kill2_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/downstate_host_harness.gd")).new()
		o._obs = true
		o.name = "DownstateHostObs"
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

func _scene_path() -> String:
	var c := get_tree().current_scene
	return c.scene_file_path if c else ""

func _kill(peer_id: int) -> bool:
	var p := _find_node("Player_%d" % peer_id)
	if p == null:
		return false
	var hc := p.get_node_or_null("HealthComponent")
	if hc == null:
		return false
	hc.take_damage(hc.max_hp * 100.0)
	return true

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
		for pid in CoopManager.get_roster():
			if pid != 1:
				_other = pid
				break
		print("HOST_STARTED roster=%s other=%d" % [str(CoopManager.get_roster()), _other])
	if _started and not _loaded:
		if _find_node("Player_1") != null and _other != 0 and _find_node("Player_%d" % _other) != null:
			_loaded = true
			print("HOST_LOADED t=%.2f" % _e)
	# Ersten Spieler töten (nach Ready-Gate).
	if _loaded and not _killed_first and CoopManager.all_peers_arena_ready():
		if _kill(1):
			_killed_first = true
			_kill1_t = _e
			print("HOST_KILLED_FIRST peer=1 t=%.2f" % _e)
	# Nach erstem Tod: einer down, Run läuft weiter.
	if _killed_first and not _checked_first and (_e - _kill1_t) > STEP_DELAY:
		_checked_first = true
		var down1 := CoopManager.is_peer_down(1)
		var alldown := CoopManager.are_all_players_down()
		var still := _scene_path() == ARENA
		print("HOST_AFTER_FIRST down1=%s alldown=%s still_in_arena=%s" % [str(down1), str(alldown), str(still)])
		if not (down1 and not alldown and still):
			print("HOST_FAIL erster Tod falsch behandelt (Run müsste weiterlaufen)")
			_done = true
			get_tree().quit(1)
			return
		if _kill(_other):
			_killed_second = true
			_kill2_t = _e
			print("HOST_KILLED_SECOND peer=%d t=%.2f" % [_other, _e])
		else:
			print("HOST_FAIL Player_%d nicht gefunden" % _other)
			_done = true
			get_tree().quit(1)
			return
	# Nach zweitem Tod: alle down → Run endet (death_screen).
	if _killed_second and (_e - _kill2_t) > STEP_DELAY:
		_done = true
		var path := _scene_path()
		if path.ends_with("death_screen.tscn"):
			print("HOST_RUN_ENDED path=%s" % path)
			print("HOST_PASS")
			get_tree().quit(0)
		else:
			print("HOST_FAIL kein Run-Ende nach allen Toden, scene=%s alldown=%s" % [path, str(CoopManager.are_all_players_down())])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s k1=%s k2=%s" % [str(_loaded), str(_killed_first), str(_killed_second)])
		_done = true
		get_tree().quit(1)

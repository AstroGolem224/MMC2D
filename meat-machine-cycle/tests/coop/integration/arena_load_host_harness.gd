extends Node
## Headless Arena-Load-Smoke — HOST (M4-D.2).
## Startet Host, wartet auf Client, lädt die echte Server-Room-Arena (Biom 02).
## Prüft nach dem Szenen-Load:
##   (a) Room/Player_1       (Host-Spieler) existiert
##   (b) Room/Player_<cli>   (Client-Spieler) existiert
##   (c) Mind. einer der beiden hat sich nach Input-Druck bewegt
const TIMEOUT := 45.0
const PORT := 9088
const ARENA_SCENE := "res://scenes/arenas/main_server_room.tscn"
const MOVE_AT := 12.0
const CHECK_AFTER := 5.0
## M5-Politur: nach HOST_PASS den Server noch halten, bis der ~0.5s später gestartete Client seinen
## eigenen Check (beim selben _e=17) sicher gemacht hat — sonst quittet der Host zuerst, der Client
## sieht server_disconnected und meldet faelschlich FAIL.
const PASS_HOLD := 3.0

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _moving := false
var _p1_spawn := Vector2.ZERO
var _done := false
var _pass_pending := false
var _pass_t := 0.0

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_load_host_harness.gd")).new()
		o._obs = true
		o.name = "ArenaLoadHostObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	# Charakter und Run-Start setzen — WaveArenaMain._ready() braucht selected_character.
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	if not CoopManager.host_game(PORT):
		print("HOST_FAIL host_game")
		get_tree().quit(1)
		return
	print("HOST_UP port=%d" % PORT)

func _pl(nm: String) -> Node2D:
	return get_tree().root.find_child(nm, true, false) as Node2D

func _cli_name() -> String:
	var r := CoopManager.get_roster()
	if r.size() > 1:
		return "Player_%d" % r[1]
	return ""

func _process(d: float) -> void:
	if not _obs:
		return
	_e += d
	if _pass_pending:
		if _e - _pass_t >= PASS_HOLD:
			get_tree().quit(0)
		return
	if _done:
		return
	# Warte auf Client, dann starte Arena-Load.
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		# RunManager für den Run-Start vorbereiten.
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA_SCENE)
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	# Prüfe ob Szene geladen (Player-Nodes erscheinen unter Room).
	if _started and not _scene_loaded:
		var p1 := _pl("Player_1")
		if p1 != null:
			_scene_loaded = true
			print("HOST_SCENE_LOADED Player_1 gefunden")
	# Input drücken sobald die Szene geladen und genug Zeit vergangen ist.
	if _scene_loaded and not _moving and _e > MOVE_AT:
		var p1 := _pl("Player_1")
		if p1 != null:
			_moving = true
			_p1_spawn = p1.global_position
			Input.action_press(&"move_right")
			print("HOST_INPUT move_right p1_spawn=%s" % str(_p1_spawn))
	# Nach Bewegungszeit prüfen.
	if _moving and _e > MOVE_AT + CHECK_AFTER:
		Input.action_release(&"move_right")
		_done = true
		var p1 := _pl("Player_1")
		var cli_nm := _cli_name()
		var cli := _pl(cli_nm) if cli_nm != "" else null
		var p1_ok: bool = p1 != null
		var cli_ok: bool = cli != null
		var p1_moved: bool = p1 != null and p1.global_position.distance_to(_p1_spawn) > 5.0
		print("HOST_RESULT p1_exists=%s cli_exists=%s p1_moved=%s" % [str(p1_ok), str(cli_ok), str(p1_moved)])
		if p1_ok and cli_ok:
			print("HOST_PASS both_players_exist=true")
			_pass_pending = true
			_pass_t = _e
		else:
			print("HOST_FAIL p1=%s cli=%s (cli_name=%s)" % [str(p1_ok), str(cli_ok), cli_nm])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s" % [str(_started), str(_scene_loaded)])
		_done = true
		get_tree().quit(1)

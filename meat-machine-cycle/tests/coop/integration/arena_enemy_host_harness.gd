extends Node
## Headless Arena-Enemy-Smoke — HOST (M4-D.3).
## Startet Host, wartet auf Client, laedt die echte Server-Room-Arena.
## Prueft: Nach Wellen-Spawn existiert mind. Enemy_1 host-seitig.
## Port 9089 (D.3-Smoke, kein Konflikt mit D.2-Smoke auf 9088).
const TIMEOUT := 60.0
const PORT := 9089
const ARENA_SCENE := "res://scenes/arenas/main_server_room.tscn"
## Wellen-Timer startet bei ~2s Spawn-Interval; grosszuegiges Fenster fuer headless.
const ENEMY_WAIT := 30.0
## M5-Politur: nach HOST_PASS (bei _e=30) den Server halten, bis der Client seinen Check (bei _e=35,
## +~0.5s Prozess-Versatz ≈ 5.5s spaeter in Wall-Clock) sicher gemacht hat — sonst quittet der Host
## zuerst, der Client sieht server_disconnected und meldet faelschlich FAIL.
const PASS_HOLD := 8.0

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _done := false
var _pass_pending := false
var _pass_t := 0.0

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_enemy_host_harness.gd")).new()
		o._obs = true
		o.name = "ArenaEnemyHostObs"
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

func _find_enemy() -> Node:
	# Suche Enemy_1 und weiter (deterministischer Name)
	for i in range(1, 20):
		var e := _find_node("Enemy_%d" % i)
		if e != null:
			return e
	return null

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
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session(ARENA_SCENE)
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	# Szene geladen wenn Player_1 erscheint.
	if _started and not _scene_loaded:
		if _find_node("Player_1") != null:
			_scene_loaded = true
			print("HOST_SCENE_LOADED t=%.2f" % _e)
	# Warte auf Gegner-Spawn.
	if _scene_loaded and _e > ENEMY_WAIT:
		_done = true
		var enemy := _find_enemy()
		if enemy != null:
			print("HOST_ENEMY_FOUND name=%s pos=%s" % [enemy.name, str(enemy.global_position)])
			print("HOST_PASS enemy_spawned=true")
			_pass_pending = true
			_pass_t = _e
		else:
			print("HOST_FAIL enemy_not_found after %.1fs" % _e)
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s" % [str(_started), str(_scene_loaded)])
		_done = true
		get_tree().quit(1)

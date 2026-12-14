extends Node
## Headless Arena-Transition-Smoke — HOST (M4-D.5).
## Startet Host, laedt die echte Server-Room-Arena, erzwingt Wave-Complete
## direkt nach Szenen-Load, prueft synchronen Szenen-Wechsel auf dem Host.
## Port 9091 (kein Konflikt mit anderen Smokes).
const TIMEOUT := 60.0
const PORT := 9091
const ARENA_SCENE := "res://scenes/arenas/main_server_room.tscn"
const VICTORY_SCENE := "res://scenes/ui/victory_screen.tscn"
## Wartezeit nach Szenen-Load bevor Wave-Complete erzwungen wird (Ticks settling).
const FORCE_AFTER := 5.0
## Wartezeit nach Trigger bis der Szenen-Wechsel abgeschlossen sein muss.
## _on_wave_complete hat await create_timer(2.0) + host_start_session-Overhead.
const TRANSITION_WAIT := 15.0

@export var _obs := false
var _e := 0.0
var _started := false
var _scene_loaded := false
var _triggered := false
var _trigger_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/arena_transition_host_harness.gd")).new()
		o._obs = true
		o.name = "ArenaTransitionHostObs"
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

func _find_arena() -> Node:
	## Sucht die aktuelle Szenen-Root (= Arena). Nach host_start_session ist
	## current_scene der geladene Arena-Node ("Main" fuer main_server_room).
	var cur := get_tree().current_scene
	if cur and cur.has_method("_on_wave_complete"):
		return cur
	## Fallback: WaveArenaMain-Subklasse irgendwo im Baum.
	return get_tree().root.find_child("Main", true, false)

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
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
	# Wave-Complete erzwingen: direkt nach dem Szenen-Load + kurzer Settling-Zeit.
	if _scene_loaded and not _triggered and _e > _trigger_t + FORCE_AFTER:
		_triggered = true
		_trigger_t = _e
		var arena := _find_arena()
		# Server-Room ist eine Boss-Arena (_on_wave_complete=pass, _get_wave_duration=9999) → den
		# host-gegateten Tod-Uebergang triggern (Basis _on_player_died → host_start_session(death)).
		if arena != null and arena.has_method("_on_player_died"):
			print("HOST_TRIGGER player_died arena=%s is_coop=%s is_host=%s" % [arena.name, str(CoopManager.is_coop()), str(CoopManager.is_host())])
			arena.call("_on_player_died")   # Coroutine: host-gegated → await 1.5s → synchroner Szenen-Wechsel
		else:
			print("HOST_FAIL arena_not_found (find_child=MainServerRoom)")
			_done = true
			get_tree().quit(1)
			return
	# Pruefe ob Szenen-Wechsel abgeschlossen (aktuelle Szene != Arena-Szene).
	if _triggered and not _done:
		var elapsed_since_trigger := _e - _trigger_t
		# Laufend melden damit wir sehen ob/wann der Wechsel passiert.
		if fmod(elapsed_since_trigger, 2.0) < 0.05:
			var cur := get_tree().current_scene
			var arena2 := _find_arena()
			var wt = arena2.get("_wave_timer") if arena2 else -1.0
			var wa = arena2.get("_wave_active") if arena2 else false
			var tr = arena2.get("_transitioning") if arena2 else false
			print("HOST_TICK t=%.2f cur=%s wave_t=%.1f active=%s transitioning=%s" % [_e, cur.scene_file_path if cur else "null", wt, str(wa), str(tr)])
		if elapsed_since_trigger > TRANSITION_WAIT:
			_done = true
			var cur := get_tree().current_scene
			var cur_path := cur.scene_file_path if cur else ""
			print("HOST_RESULT current_scene=%s" % cur_path)
			if cur_path != ARENA_SCENE and cur_path != "":
				print("HOST_PASS transition_done=true target=%s" % cur_path)
				get_tree().quit(0)
			else:
				print("HOST_FAIL still_in_arena (path=%s)" % cur_path)
				get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout started=%s loaded=%s triggered=%s" % [str(_started), str(_scene_loaded), str(_triggered)])
		_done = true
		get_tree().quit(1)

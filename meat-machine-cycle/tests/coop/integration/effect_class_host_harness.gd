extends Node
## Headless .new()-Hazard-Replikations-Smoke — HOST (M5-Politur). Lädt Server-Room, ruft nach Ready
## den neuen _coop_spawn_effect_class direkt auf: einmal mit CoolingFluidZone (visual_only=true),
## einmal mit BossHazardVisual. Der Client prüft, dass beide Skript-basierten Kopien ankommen und
## die CoolingFluidZone-Replik visual-only ist (collision_mask==0). Port 9102.
const TIMEOUT := 50.0
const PORT := 9102
const COOLING := "res://scripts/weapons/cooling_fluid_zone.gd"
const HAZARD := "res://scripts/weapons/boss_hazard_visual.gd"
@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _sent := false
var _send_t := 0.0
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/effect_class_host_harness.gd")).new()
		o._obs = true; o.name = "FxClassHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	if not CoopManager.host_game(PORT): print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active and GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session("res://scenes/arenas/main_server_room.tscn"); print("HOST_STARTED")
	if _started and not _loaded and _find_node("Player_1") != null:
		_loaded = true; print("HOST_SCENE_LOADED t=%.2f" % _e)
	if _loaded and not _sent and CoopManager.all_peers_arena_ready():
		var arena := get_tree().current_scene
		var p1 := _find_node("Player_1")
		var pos: Vector2 = (p1 as Node2D).global_position if p1 is Node2D else Vector2.ZERO
		if arena and arena.has_method("_coop_spawn_effect_class"):
			arena.call("_coop_spawn_effect_class", COOLING, pos, {"visual_only": true})
			arena.call("_coop_spawn_effect_class", HAZARD, pos + Vector2(60, 0), {"radius": 55.0, "lifetime": 30.0})
			_sent = true; _send_t = _e; print("HOST_EFFECT_CLASS_SENT t=%.2f" % _e)
	if _sent and (_e - _send_t) > 3.0:
		_done = true; print("HOST_PASS effect_class_sent=true"); get_tree().quit(0)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s sent=%s" % [str(_loaded), str(_sent)]); _done = true; get_tree().quit(1)

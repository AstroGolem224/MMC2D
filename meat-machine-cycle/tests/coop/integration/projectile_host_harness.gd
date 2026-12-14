extends Node
## Headless Projektil-Sichtbarkeits-Smoke — HOST (M5).
## Lädt Server-Room (Koop). Der Host feuert host-autoritativ, sobald Gegner in Reichweite sind.
## Prüft: host-seitig existiert mind. ein Projectile (der Host hat gefeuert). Der Client prüft
## separat, dass die replizierte visuelle Kopie bei ihm ankommt. Port 9098.
const TIMEOUT := 70.0
const PORT := 9098

@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/projectile_host_harness.gd")).new()
		o._obs = true
		o.name = "ProjHostObs"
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

func _has_projectile() -> bool:
	var cs := get_tree().current_scene
	if cs:
		for c in cs.get_children():
			if c is Projectile:
				return true
	var room := _find_node("Room")
	if room:
		for c in room.get_children():
			if c is Projectile:
				return true
	return false

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		if RunManager and not RunManager._run_active:
			if GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
		CoopManager.host_start_session("res://scenes/arenas/main_server_room.tscn")
		print("HOST_STARTED")
	if _started and not _loaded and _find_node("Player_1") != null:
		_loaded = true
		print("HOST_SCENE_LOADED t=%.2f" % _e)
	if _loaded and _has_projectile():
		_done = true
		print("HOST_PASS projectile_fired=true t=%.2f" % _e)
		get_tree().quit(0)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s (kein Projektil — Gegner nicht in Reichweite?)" % str(_loaded))
		_done = true
		get_tree().quit(1)

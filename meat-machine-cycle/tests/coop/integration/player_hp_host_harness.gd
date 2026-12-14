extends Node
## Headless Spieler-HP-Replikations-Smoke — HOST (M5).
## Lädt Server-Room (Koop), fügt dem Client-Spieler host-seitig Schaden zu (HealthComponent.
## take_damage). Prüft: HP des Client-Spielers ist host-seitig gesunken (Host-Autorität).
## Der Client prüft separat, dass sein Replikat den Abfall sieht (Sync). Port 9097.
const TIMEOUT := 60.0
const PORT := 9097
const ARENA := "res://scenes/arenas/main_server_room.tscn"
const DAMAGE := 30.0
const PASS_DELAY := 4.0

@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _other := 0
var _damaged := false
var _dmg_t := 0.0
var _done := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/player_hp_host_harness.gd")).new()
		o._obs = true
		o.name = "PlayerHpHostObs"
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

func _hp_of(peer_id: int) -> float:
	var p := _find_node("Player_%d" % peer_id)
	if p == null:
		return -1.0
	var hc := p.get_node_or_null("HealthComponent")
	return hc.current_hp if hc else -1.0

func _maxhp_of(peer_id: int) -> float:
	var p := _find_node("Player_%d" % peer_id)
	if p == null:
		return -1.0
	var hc := p.get_node_or_null("HealthComponent")
	return hc.max_hp if hc else -1.0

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
		print("HOST_STARTED other=%d" % _other)
	if _started and not _loaded and _other != 0 and _find_node("Player_%d" % _other) != null:
		_loaded = true
		print("HOST_LOADED t=%.2f" % _e)
	# Client-Spieler host-seitig Schaden zufügen.
	if _loaded and not _damaged and CoopManager.all_peers_arena_ready():
		var p := _find_node("Player_%d" % _other)
		var hc := p.get_node_or_null("HealthComponent") if p else null
		if hc:
			hc.take_damage(DAMAGE)
			_damaged = true
			_dmg_t = _e
			print("HOST_DAMAGED peer=%d hp=%.1f/%.1f t=%.2f" % [_other, _hp_of(_other), _maxhp_of(_other), _e])
	if _damaged and (_e - _dmg_t) > PASS_DELAY:
		_done = true
		var hp := _hp_of(_other)
		var mx := _maxhp_of(_other)
		if hp >= 0.0 and mx > 0.0 and hp < mx:
			print("HOST_PASS player_hp_dropped hp=%.1f/%.1f" % [hp, mx])
			get_tree().quit(0)
		else:
			print("HOST_FAIL hp=%.1f max=%.1f" % [hp, mx])
			get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s damaged=%s" % [str(_loaded), str(_damaged)])
		_done = true
		get_tree().quit(1)

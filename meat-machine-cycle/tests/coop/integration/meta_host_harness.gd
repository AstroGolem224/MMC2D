extends Node
## Headless per-Client-Meta-Smoke — HOST (M5 #3). Host hat KEINEN sicherheitsausweis; der Client
## setzt ihn (+7 Armor) vor dem Join. Prüft: der Host appliziert die CLIENT-Meta auf den
## Client-Spieler → dessen Armor liegt ~7 über dem Host-Spieler. Port 9100.
const TIMEOUT := 55.0
const PORT := 9100
@export var _obs := false
var _e := 0.0
var _started := false
var _loaded := false
var _other := 0
var _load_t := 0.0
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/meta_host_harness.gd")).new()
		o._obs = true; o.name = "MetaHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o); return
	if GameManager and GameManager.selected_character == null:
		GameManager.selected_character = preload("res://resources/characters/klaus_data.tres")
	if MetaProgression: MetaProgression.artefakt_sicherheitsausweis = false
	if not CoopManager.host_game(PORT): print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP port=%d" % PORT)
func _find_node(nm: String) -> Node: return get_tree().root.find_child(nm, true, false)
func _armor(peer_id: int) -> float:
	var p := _find_node("Player_%d" % peer_id)
	if p == null: return -1.0
	var st = p.get("stats")
	return st.armor if st else -1.0
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		if _other == 0:
			for pid in CoopManager._peers:
				if pid != 1: _other = pid; break
		# Auf die Client-Meta warten (im echten Lobby-Flow lange vor dem manuellen Start da).
		if _other != 0 and not CoopManager.get_peer_meta(_other).is_empty():
			_started = true
			if RunManager and not RunManager._run_active and GameManager and GameManager.selected_character:
				RunManager.start_run(StringName(GameManager.selected_character.character_id))
			CoopManager.host_start_session("res://scenes/arenas/main_server_room.tscn")
			print("HOST_STARTED other=%d meta_ausweis=%s" % [_other, str(CoopManager.get_peer_meta(_other).get("artefakt_sicherheitsausweis", "?"))])
	if _started and not _loaded and _other != 0 and _find_node("Player_%d" % _other) != null and _find_node("Player_1") != null:
		_loaded = true; _load_t = _e; print("HOST_LOADED t=%.2f" % _e)
	if _loaded and (_e - _load_t) > 2.0:
		_done = true
		var ah := _armor(1)
		var ac := _armor(_other)
		print("HOST_ARMOR host=%.1f client=%.1f diff=%.1f" % [ah, ac, ac - ah])
		if ac >= 0.0 and ah >= 0.0 and (ac - ah) >= 5.0:
			print("HOST_PASS per_client_meta=true"); get_tree().quit(0)
		else:
			print("HOST_FAIL Client-Meta nicht angewandt (Armor-Diff %.1f)" % (ac - ah)); get_tree().quit(1)
	if _e > TIMEOUT:
		print("HOST_FAIL timeout loaded=%s" % str(_loaded)); _done = true; get_tree().quit(1)

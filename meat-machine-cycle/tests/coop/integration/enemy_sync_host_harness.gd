extends Node
## Headless Enemy-Sync-Harness — HOST (host-authoritative Gegner-AI).
## Observer-an-root überlebt change_scene. Wartet auf Client, startet Spielwiese.
## Der Gegner (Enemy_0) gehört dem Host (enemy_base setzt Authority=1) und verfolgt
## einen Player → bewegt sich SOFORT vom Spawn weg (Idle bewegt immer Richtung Player,
## kein Input nötig). Pollt: sobald Enemy_0 sich > 30px von ENEMY_SPAWN wegbewegt hat →
## PASS (Host simuliert die AI). M2 = reiner Bewegungs-/Positions-Sync; HP/Tod-Sync ist
## M3. Da der Host auch die Spieler-Waffe simuliert, stirbt der Test-Gegner nach ~3s —
## Polling fängt das Bewegungs-Fenster davor zuverlässig.
const TIMEOUT := 30.0
const PORT := 9082
const MOVE_THRESHOLD := 30.0
const ENEMY_SPAWN := Vector2(0, -220)
@export var _obs := false
var _e := 0.0
var _started := false
var _saw_enemy := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/enemy_sync_host_harness.gd")).new()
		o._obs = true; o.name = "EnemyHostObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if not CoopManager.host_game(PORT): print("HOST_FAIL host_game"); get_tree().quit(1); return
	print("HOST_UP")
func _enemy() -> Node2D:
	return get_tree().root.find_child("Enemy_0", true, false) as Node2D
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	if not _started and CoopManager.player_count() >= 2:
		_started = true
		CoopManager.host_start_session("res://scenes/ui/coop_playground.tscn")
		print("HOST_STARTED roster=%s" % str(CoopManager.get_roster()))
	if _started:
		var en := _enemy()
		if en:
			if not _saw_enemy:
				_saw_enemy = true
				print("HOST_SAW_ENEMY t=%.2f pos=%s" % [_e, str(en.global_position)])
			if en.global_position.distance_to(ENEMY_SPAWN) > MOVE_THRESHOLD:
				_done = true
				print("HOST_RESULT enemy_present=true enemy_moved=true (enemy %s→%s)" % [str(ENEMY_SPAWN), str(en.global_position)])
				get_tree().quit(0)
	if _e > TIMEOUT:
		print("HOST_RESULT enemy_present=%s enemy_moved=false saw_enemy=%s" % [str(_enemy() != null), str(_saw_enemy)])
		print("HOST_FAIL timeout"); get_tree().quit(1)

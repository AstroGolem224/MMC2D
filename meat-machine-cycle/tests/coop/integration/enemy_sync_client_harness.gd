extends Node
## Headless Enemy-Sync-Harness — CLIENT (host→client Gegner-Replikation).
## Verbindet, lädt die Spielwiese (vom Host gestartet). Der Gegner Enemy_0 wird
## host-authoritativ simuliert; der MultiplayerSynchronizer repliziert seine Position
## host→client. Pollt: sobald Enemy_0 sichtbar ist UND seine replizierte Position sich
## > 30px von ENEMY_SPAWN entfernt hat → PASS (die Host-Bewegung kam beim Client an).
## Polling statt fixem Zeitpunkt, weil der Test-Gegner nach ~3s an der Spieler-Waffe
## stirbt (HP/Tod-Sync ist M3); das Bewegungs-Fenster davor reicht für den Sync-Nachweis.
const TIMEOUT := 30.0
const PORT := 9082
const JOIN_DELAY := 1.0
const MOVE_THRESHOLD := 30.0
const ENEMY_SPAWN := Vector2(0, -220)
@export var _obs := false
var _e := 0.0
var _saw_enemy := false
var _done := false
func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/enemy_sync_client_harness.gd")).new()
		o._obs = true; o.name = "EnemyClientObs"; o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r): print("CLIENT_FAIL connect"); get_tree().quit(1))
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT): print("CLIENT_FAIL join"); get_tree().quit(1); return
	print("CLIENT_JOINING")
func _enemy() -> Node2D:
	return get_tree().root.find_child("Enemy_0", true, false) as Node2D
func _process(d: float) -> void:
	if not _obs or _done: return
	_e += d
	var en := _enemy()
	if en:
		if not _saw_enemy:
			_saw_enemy = true
			print("CLIENT_SAW_ENEMY t=%.2f pos=%s" % [_e, str(en.global_position)])
		if en.global_position.distance_to(ENEMY_SPAWN) > MOVE_THRESHOLD:
			_done = true
			print("CLIENT_RESULT enemy_present=true enemy_moved=true (enemy %s→%s)" % [str(ENEMY_SPAWN), str(en.global_position)])
			get_tree().quit(0)
	if _e > TIMEOUT:
		print("CLIENT_RESULT enemy_present=%s enemy_moved=false saw_enemy=%s" % [str(en != null), str(_saw_enemy)])
		print("CLIENT_FAIL timeout"); get_tree().quit(1)

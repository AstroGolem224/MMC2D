extends Node
## Headless Progression-LevelUp-Harness — CLIENT (M4-C.2).
## Verbindet mit dem Host. Pollt bis der eigene Player-Node erscheint.
## Haengt sich an coop_upgrade_offered. Bei JEDEM Angebot: coop_pick_upgrade(ids[0]).
## Phase 1: erstes Angebot → pick.
## Phase 2 (Fix 4 Beweis): weitere Angebote aus Mehrfach-Level-Up ebenfalls gepickt.
## Erfolg: mind. 1 Angebot received + gepickt (Host entscheidet ueber Gesamterfolg).

const TIMEOUT := 60.0
const PORT := 9086
const JOIN_DELAY := 1.0
## Phase 1 (1 Pick) + Phase 2 (MULTI_LEVELS Picks) = mindestens diese Anzahl Picks erwartet.
const EXPECTED_PICKS := 1 + 3

@export var _obs := false
var _e := 0.0
var _done := false
var _pick_count := 0
var _my_player: Node = null
var _signal_hooked := false

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/progression_levelup_client_harness.gd")).new()
		o._obs = true
		o.name = "ProgressionLevelupClientObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	CoopManager.connection_failed.connect(func(_r):
		print("PROGRESSION-LEVELUP_CLIENT_FAIL connect")
		get_tree().quit(1)
	)
	await get_tree().create_timer(JOIN_DELAY).timeout
	if not CoopManager.join_game("127.0.0.1", PORT):
		print("PROGRESSION-LEVELUP_CLIENT_FAIL join")
		get_tree().quit(1)
		return
	print("PROGRESSION-LEVELUP_CLIENT_JOINING port=%d" % PORT)


## Wird bei JEDEM coop_upgrade_offered aufgerufen — auch bei mehreren in Folge (Fix 4).
func _on_upgrade_offered(ids: PackedStringArray) -> void:
	if _done:
		return
	print("PROGRESSION-LEVELUP_CLIENT_OFFERED pick=%d ids=%s" % [_pick_count + 1, str(ids)])
	if ids.is_empty():
		print("PROGRESSION-LEVELUP_CLIENT_FAIL leeres Angebot bei pick=%d" % (_pick_count + 1))
		_done = true
		get_tree().quit(1)
		return
	_my_player.coop_pick_upgrade(ids[0])
	_pick_count += 1
	print("PROGRESSION-LEVELUP_CLIENT_PICKED pick=%d id=%s" % [_pick_count, ids[0]])
	## Sobald alle erwarteten Picks erledigt sind, Client-Seite als erfolgreich markieren.
	if _pick_count >= EXPECTED_PICKS:
		print("PROGRESSION-LEVELUP_CLIENT_RESULT picks=%d expected=%d" % [_pick_count, EXPECTED_PICKS])
		print("PROGRESSION-LEVELUP_CLIENT_PASS alle Angebote sequenziell gepickt")
		_done = true
		get_tree().quit(0)


## Wird bei JEDEM coop_weapon_offered (Level % 5) aufgerufen → Recycle zu Upgrade-Offer testen.
func _on_weapon_offered(ids: PackedStringArray) -> void:
	if _done:
		return
	print("PROGRESSION-LEVELUP_CLIENT_WEAPON_OFFERED ids=%s" % str(ids))
	if ids.is_empty():
		print("PROGRESSION-LEVELUP_CLIENT_FAIL leeres Waffen-Angebot")
		_done = true
		get_tree().quit(1)
		return
	_my_player.coop_pick_weapon("")


func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if _e > TIMEOUT:
		print("PROGRESSION-LEVELUP_CLIENT_RESULT picks=%d player=%s" % [_pick_count, str(_my_player != null)])
		print("PROGRESSION-LEVELUP_CLIENT_FAIL timeout")
		_done = true
		get_tree().quit(1)
		return
	if not _signal_hooked:
		var pid := CoopManager.local_peer_id()
		if pid <= 1:
			return
		var candidate: Node = get_tree().root.find_child("Player_%d" % pid, true, false)
		if candidate != null:
			_my_player = candidate
			if _my_player.has_signal("coop_upgrade_offered"):
				_my_player.coop_upgrade_offered.connect(_on_upgrade_offered)
				if _my_player.has_signal("coop_weapon_offered"):
					_my_player.coop_weapon_offered.connect(_on_weapon_offered)
				_signal_hooked = true
				print("PROGRESSION-LEVELUP_CLIENT_HOOKED player=%s" % _my_player.name)
			else:
				print("PROGRESSION-LEVELUP_CLIENT_FAIL kein coop_upgrade_offered-Signal")
				_done = true
				get_tree().quit(1)

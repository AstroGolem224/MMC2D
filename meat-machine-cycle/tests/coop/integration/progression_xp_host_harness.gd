extends Node
## Headless Progression-XP-Harness — SINGLE PROCESS (kein echter Client nötig).
##
## Beweist: Im Koop bekommt NUR der einsammelnde Spieler XP (unabhängige per-Spieler-Konten).
## Ablauf:
##   1. CoopManager.host_game() -> Koop aktiv (is_coop()==true, is_host()==true).
##   2. Zwei Spieler deterministisch instanziiert (Player_1 / Player_2).
##   3. XP-Gem via _collect(player_a) DIREKT gesammelt.
##      HINWEIS: Der echte Magnet-Flug (Area2D-Overlap->start_magnetize->_physics_process)
##      wird NICHT mitgetestet — Area2D-Signale feuern headless ohne vollen Physics-Loop
##      unzuverlässig. Was hier getestet wird: der _collect()-Pfad, also ob gain_xp() korrekt
##      dem RICHTIGEN Spieler gutgeschrieben wird und nicht dem anderen. Das ist der
##      sicherheits-kritische Pfad (falsche Attribution). Magnet-Integration ist via
##      Spielwiesen-Nutzung im echten Spiel vertrauenswürdig (Setup analog ArenaBootstrap).
##
## Erwartet: player_a.get_coop_xp_manager().current_xp > 0
##            player_b.get_coop_xp_manager().current_xp == 0

const TIMEOUT := 10.0
const PORT := 9085
const PLAYER_SCENE := preload("res://scenes/characters/player.tscn")
const GEM_SCENE := preload("res://scenes/pickups/xp_gem.tscn")

@export var _obs := false
var _e := 0.0
var _done := false
var _player_a: Node = null
var _player_b: Node = null
var _phase: int = 0  # 0=init 1=waiting_ready 2=collect 3=assert

func _ready() -> void:
	if not _obs:
		var o = (load("res://tests/coop/integration/progression_xp_host_harness.gd")).new()
		o._obs = true
		o.name = "ProgressionXPObs"
		o.process_mode = Node.PROCESS_MODE_ALWAYS
		get_tree().root.call_deferred("add_child", o)
		return
	if not CoopManager.host_game(PORT):
		print("PROGRESSION-XP_FAIL host_game fehlgeschlagen")
		get_tree().quit(1)
		return
	print("PROGRESSION-XP_HOST_UP port=%d is_coop=%s" % [PORT, str(CoopManager.is_coop())])
	_phase = 1
	call_deferred("_setup_players")

func _setup_players() -> void:
	## Zwei Spieler direkt instantiieren (kein Szenen-Wechsel nötig — Spielwiese ist
	## nur für echte Sitzungen; hier reicht rohe Instanz + Node-Name).
	## Player_1 = Host-Peer (peer_id 1), Player_2 = fiktiver zweiter Spieler.
	## Namen "Player_<id>" wählen, damit _peer_id_from_name() eine Zahl liefert,
	## aber _is_my_coop_player() wird headless nie echt ausgewertet (kein Camera2D-Konflikt).
	_player_a = PLAYER_SCENE.instantiate()
	_player_a.name = "Player_1"
	_player_b = PLAYER_SCENE.instantiate()
	_player_b.name = "Player_2"
	get_tree().root.add_child(_player_a)
	get_tree().root.add_child(_player_b)
	_player_a.global_position = Vector2(0.0, 0.0)
	_player_b.global_position = Vector2(2000.0, 0.0)  # weit genug, kein versehentliches Overlap
	print("PROGRESSION-XP_PLAYERS_ADDED pa=%s pb=%s" % [_player_a.name, _player_b.name])

func _process(d: float) -> void:
	if not _obs or _done:
		return
	_e += d
	if _e > TIMEOUT:
		print("PROGRESSION-XP_FAIL timeout phase=%d" % _phase)
		get_tree().quit(1)
		return
	if _phase == 1:
		## Warten bis beide Spieler _ready() durchlaufen haben (_coop_xp gesetzt).
		if _player_a == null or _player_b == null:
			return
		if not is_instance_valid(_player_a) or not is_instance_valid(_player_b):
			print("PROGRESSION-XP_FAIL Player-Instanzen ungültig")
			get_tree().quit(1)
			return
		var xm_a = _player_a.get_coop_xp_manager() if _player_a.has_method("get_coop_xp_manager") else null
		var xm_b = _player_b.get_coop_xp_manager() if _player_b.has_method("get_coop_xp_manager") else null
		if xm_a == null or xm_b == null:
			## Noch nicht bereit — einen Frame warten.
			return
		print("PROGRESSION-XP_XM_READY xm_a=%s xm_b=%s" % [str(xm_a != null), str(xm_b != null)])
		_phase = 2
		call_deferred("_do_collect")
	elif _phase == 2:
		pass  # Warten auf deferred _do_collect
	elif _phase == 3:
		_assert_xp()

func _do_collect() -> void:
	## XP-Gem instanziieren und direkt an player_a gutschreiben.
	var gem: XPGem = XPGem.acquire(XPGem.GemSize.SMALL, GEM_SCENE)
	get_tree().root.add_child(gem)
	gem.global_position = Vector2(0.0, 0.0)  # bei player_a
	## Direktaufruf _collect(player_a): testet den XP-Attributions-Pfad (CoopManager.is_coop()
	## == true -> player_a.gain_xp(_xp_value) statt EventBus). Der Magnet-Flug selbst
	## (Area2D physics) ist hier NICHT Prüfgegenstand — s. HINWEIS oben.
	gem._collect(_player_a)
	print("PROGRESSION-XP_GEM_COLLECTED gem_xp_value=%d" % gem._xp_value)
	_phase = 3

func _assert_xp() -> void:
	var xm_a: XPManager = _player_a.get_coop_xp_manager()
	var xm_b: XPManager = _player_b.get_coop_xp_manager()
	if xm_a == null:
		print("PROGRESSION-XP_FAIL xm_a ist null nach collect")
		_done = true
		get_tree().quit(1)
		return
	if xm_b == null:
		print("PROGRESSION-XP_FAIL xm_b ist null nach collect")
		_done = true
		get_tree().quit(1)
		return
	var xp_a: int = xm_a.current_xp
	var xp_b: int = xm_b.current_xp
	print("PROGRESSION-XP_RESULT a.xp=%d b.xp=%d" % [xp_a, xp_b])
	_done = true
	if xp_a > 0 and xp_b == 0:
		print("PROGRESSION-XP_PASS a.xp>0=%s b.xp==0=%s" % [str(xp_a), str(xp_b)])
		get_tree().quit(0)
	else:
		print("PROGRESSION-XP_FAIL a.xp=%d (erwartet>0) b.xp=%d (erwartet==0)" % [xp_a, xp_b])
		get_tree().quit(1)

## WaveArenaMain — gemeinsame Basis fuer alle Wave-Arenen.
## Subklassen implementieren:
##   _get_wave_duration() -> float
##   _get_spawn_interval_start() -> float
##   _get_spawn_interval_min() -> float
##   _get_enemy_scenes() -> Dictionary
##   _create_floor() -> InfiniteArenaFloor
##
## Run-Flow:
##   _ready() -> _setup_camera/walls/floor/upgrade/xp/player
##   _process() -> wave timer, spawn timer, upgrade offer timer
##   _on_wave_complete() -> save state, victory_screen
##   _on_player_died() -> death_screen

class_name WaveArenaMain
extends Node2D

const WALL_TOP_Y: float = -100.0
const WALL_BOTTOM_Y: float = 393.0
const WALL_HALF_WIDTH: float = 100000.0
const WALL_THICKNESS: float = 32.0
## Playtest 20.07.26: Hier stand UPGRADE_OFFER_INTERVAL = 30.0 — jede Arena schenkte alle
## 30 Sekunden ein Upgrade, unabhängig von XP, Level und eingesammelten Kristallen.
## Über einen Multi-Biom-Run summierte sich das auf "irgendwann hat man einfach alles".
## Upgrades kommen jetzt ausschließlich aus Level-Ups (_on_player_leveled_up), wie im
## raumbasierten Pfad (main.gd), der diesen Timer nie hatte.
const _ARENA_FONT := preload("res://assets/fonts/iceland_regular.ttf")
const _PLAYER_SCENE := preload("res://scenes/characters/player.tscn")

var _wave_timer: float = 0.0
## Zeit-Scaling: zuletzt angewandte Minute (Tick-Guard). Reset pro Biom in _reset_time_scaling().
var _time_scale_step: int = 0
var _spawn_timer: float = 0.0
var _upgrade_manager: UpgradeManager
var _xp_manager: XPManager
var _wave_active: bool = false
var _transitioning: bool = false
## M4-D.3: fortlaufender Sequenz-Zaehler fuer deterministische Gegner-Namen im Koop.
var _coop_enemy_seq: int = 0
## M5-Politur: Boss-Countdown-Sync. Host broadcastet throttled die absolute nächste Boss-Zeit;
## der Client cacht sie hier und rechnet die verbleibende Zeit mit seinem eigenen (mitlaufenden)
## Wellen-Timer aus → tickt flüssig statt einzufrieren. -1 = kein anstehender Boss.
var _coop_boss_next_t: float = -1.0
var _coop_boss_cd_accum: float = 0.0

var _wrap_map_data: WrapMapData = null
var _wrap_renderer: WrapMapRenderer = null
var _wrap_controller: WrapWorldController = null
var _wrap_flow_field: WrapFlowField = null
var _wrap_router: WrapMapRouter = null
var _route_guide: RouteGuide2D = null
var _wrap_minimap: WrapMinimap = null
var _quest_spawner: MapQuestSpawner = null
var _loaded_scene_cache: Dictionary = {}
var _enemy_scene_keys: Array = []
var _enemy_scene_keys_count: int = -1

@onready var player: CharacterBody2D = $Room/Player
@onready var room: Node2D = $Room
@onready var hud_layer: CanvasLayer = $UI
## MMCHud ist ein CanvasLayer (nicht Control) — Typ muss Node bleiben, damit die
## Zuweisung nicht an Type-Mismatch scheitert.
@onready var _hud: Node = get_node_or_null("UI/HUD")


## Override in biome subclasses to activate the new seamless wrap-around map.
func _get_wrap_map_id() -> String:
	return ""


## Load BiomeData sidecar for this arena and push tracks to MusicManager.
## Subklassen sollten das in _ready() aufrufen, bevor sie ihr eigenes Setup machen.
func _apply_biome_data(biome_id: StringName) -> void:
	var path := "res://data/biome_dashboard/biomes/%s.tres" % String(biome_id)
	if not ResourceLoader.exists(path):
		push_warning("[WaveArenaMain] BiomeData missing for %s — MusicManager not configured." % biome_id)
		return
	var bd = ResourceLoader.load(path)
	if bd == null:
		return
	MusicManager.arena_tracks = bd.arena_tracks.duplicate()
	MusicManager.boss_tracks = bd.boss_tracks.duplicate()


## ─── Subklasse-Hooks ───

func _get_wave_duration() -> float:
	return 90.0

func _get_spawn_interval_start() -> float:
	return 2.0

func _get_spawn_interval_min() -> float:
	return 0.8

## Gibt Dictionary {name: PackedScene} zurueck. Muss ueberschrieben werden.
func _get_enemy_scenes() -> Dictionary:
	return {}

## Erzeugt den Floor-Node. Muss ueberschrieben werden.
func _create_floor() -> Node2D:
	return null

## Optionaler Hook nach _ready()-Setup.
func _on_arena_ready() -> void:
	pass

## Gibt einen konfigurierten ArenaRoomDecorator zurück, oder null für kein Objekt-Spawning.
func _create_decorator() -> ArenaRoomDecorator:
	return null

## Virtuelle Getter fuer Arena-Bounds — in Subklassen ueberschreiben fuer individuelle Hoehe.
func _get_wall_top_y() -> float:
	return WALL_TOP_Y

func _get_wall_bottom_y() -> float:
	return WALL_BOTTOM_Y


## Wave-Zeitpunkt (in Sekunden seit Wave-Start) an dem der naechste Boss spawnt.
## Subklassen ueberschreiben das. -1.0 = kein anstehender Boss-Spawn → HUD blendet aus.
func _get_next_boss_time() -> float:
	return -1.0


## ─── Setup ───

func _ready() -> void:
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# Phase 3.4: Arena in Gruppe "wave_arena" → aufteilende Bosse/Death-Spawn-Mobs finden sie für
	# die Koop-Klon-Replikation (_coop_spawn_split_boss). Idempotent (CEO fügt sie auch in _on_arena_ready).
	add_to_group("wave_arena")
	if GameManager:
		if GameManager.game_mode != "random" and GameManager.game_mode != "endless":
			GameManager.game_mode = "campaign"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	if RunManager and not RunManager._run_active:
		## SWARM-ARCH-05: character_id von der Szenen-Ebene injizieren (bricht
		## den Autoload-Zyklus GameManager <-> RunManager).
		if GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		else:
			push_warning("Cannot start run: No character selected")
	# M4-D.2: HP-Multiplier-Berechnung ist host-autoritativ (nutzt lokales SettingsManager).
	# Im Koop: nur Host berechnet und broadcastet; Clients überspringen (lesen via D.1-Cache).
	# Im SP: unveränderter Pfad.
	if RunManager and EventBus:
		if not CoopManager.is_coop() or CoopManager.is_host():
			_reset_time_scaling()
			var arena_scale := 1.0 + RunManager.arena_index * 0.25
			var diff_mult := SettingsManager.get_difficulty_mult() if SettingsManager else 1.0
			RunManager.enemy_hp_multiplier = arena_scale * diff_mult * RunManager.enemy_hp_arena_factor * RunManager.BALANCE_ENEMY_THREAT_MULT
			RunManager.enemy_damage_multiplier = diff_mult
			const _BIOME_DMG_BONUS := [0.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0]
			RunManager.biome_damage_bonus = _BIOME_DMG_BONUS[clampi(RunManager.arena_index, 0, 8)]
			# XP skaliert mit der Biom-Tiefe, nicht mit der Schwierigkeit (haerter != mehr XP).
			# PT-04: Das lief frueher ueber EventBus.xp_multiplier_changed und war ein No-op —
			# der XPManager wird erst in _setup_xp_manager() erzeugt und verbindet sich erst in
			# seinem eigenen _ready(), also NACH diesem emit. Das Signal ging ins Leere und
			# xp_multiplier blieb auf 1.0. Zweitens haette upgrade_manager.gd denselben Slot
			# beim ersten XP-Bonus-Upgrade wieder ueberschrieben. Jetzt ueber
			# biome_xp_multiplier, das add_xp() direkt liest (kein Signal-Timing) und das im
			# Koop bereits Teil des host-gebroadcasteten run_state ist.
			# Subklassen duerfen darauf aufsetzen (Cloud multipliziert 1.5 drauf).
			RunManager.biome_xp_multiplier = arena_scale
			if CoopManager.is_coop():
				# Re-broadcast: Clients cachen den arena-korrekten enemy_hp_multiplier.
				CoopManager.host_broadcast_run_state()
	# M4-D.2: Koop-Pfad spawnt Roster-Player; SP-Pfad bleibt unverändert.
	if CoopManager.is_coop():
		_setup_koop_players()
	else:
		_apply_character_data()
		_setup_upgrade_manager()
		# SEC-03: debug overrides only in debug builds — prevents production cheats.
		if OS.is_debug_build() and RunManager and (RunManager.debug_weapon_slots.size() > 0 or RunManager.debug_powerups.size() > 0):
			RunManager.apply_debug_overrides(player, _upgrade_manager)
		_setup_xp_manager()
		_setup_magnet()
		var is_arena_transition := RunManager != null and RunManager.is_arena_transition
		if not is_arena_transition and player is CharacterController:
			if MetaProgression:
				MetaProgression.apply_meta_bonuses(player as CharacterController)
				if MetaProgression.has_start_upgrade():
					get_tree().create_timer(0.8).timeout.connect(_offer_upgrade, CONNECT_ONE_SHOT)
		else:
			# Meta-Boni auch bei Arena-Transition anwenden: jede Arena instanziiert einen frischen
			# Player mit Basis-Stats — sonst gehen alle Scrap-Shop-Käufe ab Biom 2 verloren.
			# Reihenfolge wichtig: VOR _restore_player_state(), damit die HP-Fraktion auf das
			# bereits erhöhte max_hp wirkt. Start-Upgrade-Angebot bleibt auf Run-Start begrenzt.
			if player is CharacterController and MetaProgression:
				MetaProgression.apply_meta_bonuses(player as CharacterController)
			_restore_player_state()
	_setup_camera()
	_setup_walls()
	_setup_floor()
	_setup_music()
	if EventBus:
		EventBus.player_died.connect(_on_player_died)
		EventBus.player_leveled_up.connect(_on_player_leveled_up)
		EventBus.weapon_chosen.connect(_on_weapon_chosen)
		EventBus.weapon_choice_recycled.connect(_offer_upgrade)
	# Phase 3.2 Koop: Run-Ende erst bei „alle Spieler down" (statt Erst-Tod). Der CoopManager
	# emittiert all_players_down, sobald der letzte Spieler stirbt → _on_player_died (host-gegatet).
	if CoopManager.is_coop() and not CoopManager.all_players_down.is_connected(_on_player_died):
		CoopManager.all_players_down.connect(_on_player_died)
	# M5 Disconnect: Host weg → zurück ins Hauptmenü (Client haengt sonst in der toten Arena).
	if CoopManager.is_coop() and not CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.connect(_on_coop_session_ended)
	_on_arena_ready()
	# M4-D-Review FIX 2: Arena-Ready-Ack — alle Peers (inkl. Host) melden dem Host
	# dass die Arena-_ready() abgeschlossen ist. Der Host wartet mit dem ersten Spawn
	# bis alle Roster-Peers bereit sind (Gate in _process). Im SP: kein Effekt.
	CoopManager.notify_arena_ready()
	_wave_active = true
	_spawn_timer = _get_spawn_interval_start()
	var _hover_probe := preload("res://scripts/systems/hover_name_probe.gd").new()
	_hover_probe.name = "HoverNameProbe"
	add_child(_hover_probe)
	if _hud is MMCHud:
		_hover_probe.setup(_hud as MMCHud)
	_setup_map_quests()


func _exit_tree() -> void:
	if EventBus:
		if EventBus.player_died.is_connected(_on_player_died):
			EventBus.player_died.disconnect(_on_player_died)
		if EventBus.player_leveled_up.is_connected(_on_player_leveled_up):
			EventBus.player_leveled_up.disconnect(_on_player_leveled_up)
		if EventBus.weapon_chosen.is_connected(_on_weapon_chosen):
			EventBus.weapon_chosen.disconnect(_on_weapon_chosen)
		if EventBus.weapon_choice_recycled.is_connected(_offer_upgrade):
			EventBus.weapon_choice_recycled.disconnect(_offer_upgrade)
	if CoopManager.all_players_down.is_connected(_on_player_died):
		CoopManager.all_players_down.disconnect(_on_player_died)
	if CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.disconnect(_on_coop_session_ended)
	_loaded_scene_cache.clear()
	_enemy_scene_keys.clear()
	_enemy_scene_keys_count = -1
	if _wrap_router != null and WrapMapRouter.active == _wrap_router:
		WrapMapRouter.active = null
	_wrap_router = null


func _load_packed_scene(scene_path: String) -> PackedScene:
	if _loaded_scene_cache.has(scene_path):
		return _loaded_scene_cache[scene_path] as PackedScene
	var scene := load(scene_path) as PackedScene
	if scene != null:
		_loaded_scene_cache[scene_path] = scene
	return scene


## M5 Disconnect: Koop-Session beendet (Host weg / Verbindung verloren) → zurück ins Hauptmenü.
func _on_coop_session_ended(_reason: String) -> void:
	if not is_inside_tree():
		return
	get_tree().paused = false
	_transitioning = true
	_wave_active = false
	if RunManager:
		RunManager.force_reset_run()
	if MusicManager:
		MusicManager.stop_all()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _apply_character_data() -> void:
	var char_data: CharacterData = GameManager.selected_character if GameManager and GameManager.selected_character else preload("res://resources/characters/klaus_data.tres")
	player = ArenaBootstrap.apply_character_data(room, player, char_data)


## Phase 3.3: CharacterData für die Lobby-Wahl eines Peers (oder null → Default-Klaus via _PLAYER_SCENE).
func _coop_character_for(peer_id: int) -> CharacterData:
	var cid := CoopManager.get_peer_character(peer_id)
	if cid.is_empty():
		return null
	for cd: CharacterData in ArenaBootstrap.ALL_CHARACTER_DATA:
		if cd and cd.character_id == cid:
			return cd
	return null


## Stellt sicher, dass jeder Koop-Charakter (auch die 12 Nicht-Klaus-Szenen) einen
## MultiplayerSynchronizer fuer position/velocity/AimDirection:rotation besitzt.
static func _ensure_coop_synchronizer(p: CharacterBody2D) -> void:
	if not is_instance_valid(p) or p.get_node_or_null("MultiplayerSynchronizer") != null:
		return
	var sync := MultiplayerSynchronizer.new()
	sync.name = "MultiplayerSynchronizer"
	var cfg := SceneReplicationConfig.new()
	for prop_path: NodePath in [NodePath(".:position"), NodePath(".:velocity"), NodePath("AimDirection:rotation")]:
		cfg.add_property(prop_path)
		cfg.property_set_spawn(prop_path, false)
		cfg.property_set_sync(prop_path, true)
	sync.replication_config = cfg
	p.add_child(sync)


## M4-D.2: Spawnt einen Player_<peer_id> je Roster-Eintrag in $Room.
## Entfernt den festen $Room/Player aus der Szene und ersetzt ihn durch deterministisch
## benannte Instanzen (gleiche Pfade auf ALLEN Peers → M1-MultiplayerSynchronizer matcht).
## self.player wird auf den lokalen Spieler gesetzt (für Kamera/Arena-Logik).
func _setup_koop_players() -> void:
	# Festen Szenen-Player entfernen — er ist nur Platzhalter für SP.
	var scene_player := room.get_node_or_null("Player")
	if scene_player:
		room.remove_child(scene_player)
		scene_player.queue_free()
	var roster := CoopManager.get_roster()
	if roster.is_empty():
		roster = [CoopManager.local_peer_id()]
	var local_id := CoopManager.local_peer_id()
	# Spawn-Slots: verteilt horizontal, zentriert um die ursprüngliche Player-Position.
	var base_pos := Vector2(0.0, 0.0)
	var first_player: CharacterBody2D = null
	for i in roster.size():
		var peer_id: int = roster[i]
		# Phase 3.3: per-Peer gewählten Charakter instanziieren (Szene trägt Startwaffe + Look),
		# Fallback _PLAYER_SCENE (Klaus). Stats aus CharacterData wie SP (apply_character_data).
		var char_data := _coop_character_for(peer_id)
		var scene: PackedScene = _PLAYER_SCENE
		if char_data and not char_data.scene_path.is_empty() and ResourceLoader.exists(char_data.scene_path):
			var cs := load(char_data.scene_path) as PackedScene
			if cs:
				scene = cs
		var p := scene.instantiate() as CharacterBody2D
		p.name = "Player_%d" % peer_id
		# Alle 12 Nicht-Klaus-Charakterszenen haben keinen MultiplayerSynchronizer — dynamisch
		# vor add_child anhaengen, damit _enter_tree() Authority=1 rekursiv setzt und pos/vel/aim replizieren.
		_ensure_coop_synchronizer(p)
		room.add_child(p)
		if p is CharacterController and char_data and (p as CharacterController).stats:
			var ctrl := p as CharacterController
			ctrl.stats.init_from_character_data(char_data)
			ctrl.sync_health_from_stats(true)
			# Passive nach Stats-Init spawnen (_ready lief mit leerer ID). Das
			# should_simulate()-Gate in _spawn_passive sorgt dafür, dass NUR der Host
			# spawnt — Clients erhalten die Effekte über die normale Replikation.
			ctrl._spawn_passive()
		# M5 Koop: per-Spieler-Meta-Boni (host-seitig — Host simuliert Stats). Eigener Spieler nutzt
		# lokale Meta; Client-Spieler bekommen ihren gesendeten Snapshot. Leerer Snapshot → KEINE Meta
		# (nicht die Host-Meta — der is_empty→self-Fallback gilt nur für den eigenen Spieler/SP).
		if CoopManager.is_host() and p is CharacterController and MetaProgression:
			if peer_id == local_id:
				MetaProgression.apply_meta_bonuses(p as CharacterController)
			else:
				var _psnap := CoopManager.get_peer_meta(peer_id)
				if not _psnap.is_empty():
					MetaProgression.apply_meta_bonuses(p as CharacterController, _psnap)
		# Versetzt auf x-Achse, damit Spieler nicht übereinander stehen.
		p.global_position = base_pos + Vector2(i * 80.0, 0.0)
		# MagnetArea analog coop_playground._spawn_player.
		var magnet := MagnetArea.new()
		magnet.magnet_radius = 100.0
		p.add_child(magnet)
		if first_player == null:
			first_player = p
		if peer_id == local_id:
			player = p
		# Phase 3.1 Multi-Arena: Host stellt den Carry-Over-State (HP/Waffen/XP/Upgrades) wieder
		# her. Deferred, damit der frische Player seine _ready-Kette (Stats/HC/WM) abschließt.
		if CoopManager.is_host():
			var carry := CoopManager.get_player_carry(peer_id)
			if not carry.is_empty():
				p.call_deferred("coop_carry_restore", carry)
	# Fallback: ist der lokale Peer nicht im Roster, zeigt self.player noch auf den bereits
	# freigegebenen Szenen-Player → Null-Deref in _setup_camera/_get_spawn_position. Auf den
	# ersten Roster-Spieler ausweichen, damit die Arena-Logik immer einen gültigen Player hat.
	if player == null or not is_instance_valid(player) or player.is_queued_for_deletion():
		player = first_player


func _setup_magnet() -> void:
	ArenaBootstrap.setup_magnet(player)


func _setup_upgrade_manager() -> void:
	_upgrade_manager = ArenaBootstrap.setup_upgrade_manager(self, player)


func _setup_xp_manager() -> void:
	_xp_manager = ArenaBootstrap.setup_xp_manager(self)


func _restore_player_state() -> void:
	ArenaBootstrap.restore_player_state(player, _upgrade_manager, _xp_manager)


func _setup_camera() -> void:
	if not _get_wrap_map_id().is_empty():
		return
	ArenaBootstrap.setup_camera(player, int(_get_wall_top_y()), int(_get_wall_bottom_y()), -100000, 100000)


func _setup_walls() -> void:
	if not _get_wrap_map_id().is_empty():
		return
	# Wand-z_index folgt dem y-Sort der Charaktere (z = int(y * 0.25)).
	# Top-Wand: z eine Stufe UNTER dem Player am inneren Wandrand → Player zeichnet
	# immer davor, auch in tiefen Korridoren wie Kantine (top_y = -420).
	# Bottom-Wand symmetrisch: z eine Stufe ÜBER dem Player am inneren Wandrand.
	var top_y := _get_wall_top_y()
	var bot_y := _get_wall_bottom_y()
	var top_z := clampi(int(top_y * 0.25) - 1, -4095, 4096)
	var bot_z := clampi(int(bot_y * 0.25) + 1, -4095, 4096)
	_add_wall(Vector2(0.0, top_y - WALL_THICKNESS * 0.5), Color(0.15, 0.15, 0.2), top_z)
	_add_wall(Vector2(0.0, bot_y + WALL_THICKNESS * 0.5), Color(0.15, 0.15, 0.2), bot_z)


func _add_wall(pos: Vector2, color: Color, z: int) -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	body.position = pos
	body.z_index = z
	room.add_child(body)

	var shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(WALL_HALF_WIDTH * 2.0, WALL_THICKNESS)
	shape.shape = rect
	body.add_child(shape)

	var sprite := ColorRect.new()
	sprite.size = Vector2(WALL_HALF_WIDTH * 2.0, WALL_THICKNESS)
	sprite.position = Vector2(-WALL_HALF_WIDTH, -WALL_THICKNESS * 0.5)
	sprite.color = color
	body.add_child(sprite)


func _setup_music() -> void:
	## Falls Subklasse keine Biome-spezifischen Tracks via _apply_biome_data()
	## gesetzt hat, lade Fallback-Tracks aus assets/music/global/ + bosses/.
	MusicManager.use_global_fallback()
	MusicManager.play_arena()


func _setup_wrap_map(biome_id: String) -> bool:
	var data := WrapMapData.load_for_biome(biome_id)
	if not data:
		return false
	for old_name in ["Floor", "RoomDecorator", "Walls"]:
		var old_n := room.get_node_or_null(old_name)
		if old_n:
			old_n.visible = false
			room.remove_child(old_n)
			old_n.queue_free()
	_wrap_map_data = data
	_wrap_renderer = WrapMapRenderer.new()
	_wrap_renderer.name = "WrapMapRenderer"
	room.add_child(_wrap_renderer)
	_wrap_renderer.setup_from_data(_wrap_map_data)
	_wrap_controller = WrapWorldController.new()
	_wrap_controller.name = "WrapWorldController"
	room.add_child(_wrap_controller)
	_wrap_controller.setup(room, player, _wrap_map_data, _wrap_renderer)
	_wrap_flow_field = WrapFlowField.new()
	_wrap_flow_field.name = "WrapFlowField"
	add_child(_wrap_flow_field)
	_wrap_flow_field.setup(player, _wrap_map_data)
	return true


## Returns a living player anchor for trash/boss spawns (falls back to P2 when Host P1 is down in Co-op).
func _get_living_anchor_player() -> Node2D:
	if EnemyBase.is_live_player(player):
		return player
	var live := EnemyBase.get_live_players()
	if not live.is_empty():
		return live[0]
	return player if is_instance_valid(player) else null


func _get_wrap_spawn_position() -> Vector2:
	var anchor := _get_living_anchor_player()
	if not _wrap_map_data or not is_instance_valid(anchor):
		return Vector2.ZERO
	var cam := anchor.get_node_or_null("Camera2D") as Camera2D
	var vp := get_viewport().get_visible_rect().size
	var zoom_x := cam.zoom.x if cam else 2.2
	var zoom_y := cam.zoom.y if cam else 2.2
	var half_w := (vp.x / maxf(0.1, zoom_x)) * 0.5
	var half_h := (vp.y / maxf(0.1, zoom_y)) * 0.5
	return _wrap_map_data.find_safe_spawn_position(anchor.global_position, half_w, half_h)


## Returns a guaranteed walkable boss spawn position near `anchor + preferred_offset`
## on wrap-maps (falling back to a safe ring around the living player if blocked by walls/voids).
func _get_boss_spawn_position(preferred_offset: Vector2 = Vector2(0.0, -300.0), margin: float = 48.0) -> Vector2:
	var anchor := _get_living_anchor_player()
	if not is_instance_valid(anchor):
		return _wrap_map_data.player_spawn if _wrap_map_data else Vector2.ZERO
	var desired := anchor.global_position + preferred_offset
	if _wrap_map_data != null:
		if _wrap_map_data.is_point_walkable(desired, margin):
			return desired
		var pref_dist := clampf(preferred_offset.length(), 220.0, 420.0)
		return _wrap_map_data.find_safe_near_position(anchor.global_position, maxf(180.0, pref_dist * 0.7), pref_dist + 140.0, margin)
	return desired


func _setup_floor() -> void:
	var wrap_id := _get_wrap_map_id()
	if not wrap_id.is_empty() and _setup_wrap_map(wrap_id):
		return
	var old_floor := room.get_node_or_null("Floor")
	if old_floor:
		old_floor.visible = false
		room.remove_child(old_floor)
		old_floor.queue_free()
	var old_deco := room.get_node_or_null("RoomDecorator")
	if old_deco:
		old_deco.queue_free()
	var old_walls := room.get_node_or_null("Walls")
	if old_walls:
		old_walls.queue_free()
	var floor_node := _create_floor()
	if floor_node:
		room.add_child(floor_node)
		if floor_node.has_method("setup"):
			floor_node.call("setup", _get_wall_top_y(), _get_wall_bottom_y())
	var deco := _create_decorator()
	if deco:
		deco.name = "RoomDecorator"
		room.add_child(deco)


## ─── Wave Loop ───

func _process(delta: float) -> void:
	_update_spectator_camera()
	if not _wave_active:
		return

	_wave_timer += delta
	# Zeit-Scaling host-/SP-autoritativ aus dem (pause-sicheren) _wave_timer treiben.
	if CoopManager.should_simulate():
		_advance_time_scaling(_wave_timer)
	var debug_spawn_mult: float = BalanceDebugOverlay.get_spawn_rate_mult() if BalanceDebugOverlay else 1.0
	if debug_spawn_mult > 0.0:
		_spawn_timer += delta * debug_spawn_mult

	if _hud and _hud.has_method("set_timer"):
		_hud.set_timer(_wave_timer)

	if _hud:
		# M5-Politur: Im Koop liest der Client die host-gebroadcastete next-boss-time (sein lokales
		# _get_next_boss_time liest host-only-State und wäre falsch); SP/Host unverändert.
		var next_boss_t: float
		if CoopManager.is_coop() and not CoopManager.is_host():
			next_boss_t = _coop_boss_next_t
		else:
			next_boss_t = _get_next_boss_time()
			if CoopManager.is_coop() and CoopManager.is_host():
				_coop_boss_cd_accum += delta
				if _coop_boss_cd_accum >= 0.5:
					_coop_boss_cd_accum = 0.0
					rpc("_rpc_sync_boss_countdown", next_boss_t)
		var cd := next_boss_t - _wave_timer
		if next_boss_t >= 0.0 and cd > 0.0 and _hud.has_method("set_boss_countdown"):
			_hud.set_boss_countdown(cd)
		elif _hud.has_method("hide_boss_countdown"):
			_hud.hide_boss_countdown()

	var wave_dur := maxf(1.0, _get_wave_duration())
	var progress := clampf(_wave_timer / wave_dur, 0.0, 1.0)
	var current_interval := lerpf(_get_spawn_interval_start(), _get_spawn_interval_min(), progress)

	if debug_spawn_mult > 0.0 and _spawn_timer >= current_interval:
		_spawn_timer = 0.0
		# M4-D.2: Spawn-Gate — im Koop nur der Host spawnt (Clients überspringen).
		# M4-D-Review FIX 2: zusätzlich wartet der Host mit dem ersten Spawn bis alle
		# Roster-Peers ihre Arena-_ready() gemeldet haben (Arena-Ready-Gate).
		# Dadurch erreichen keine Spawn-RPCs den Client, solange er noch lädt.
		# Im SP (is_coop=false): Gate ist nie aktiv, all_peers_arena_ready() gibt true.
		if not CoopManager.is_coop() or (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
			_spawn_enemy(progress)

	if _wave_timer >= wave_dur:
		_on_wave_complete()


## Override um das Population-Cap pro Subklasse anzupassen.
func _get_max_enemies() -> int:
	return 45


## R3-LOW-01: Pure Density-Skalierung. base<=0 bedeutet "kein Cap/unlimited" und bleibt 0;
## sonst maxi(1, round(base*scale)), damit ein positives Cap nie auf 0 (unlimited) faellt.
static func scale_cap(base: int, density_scale: float) -> int:
	if base <= 0:
		return base
	return maxi(1, int(round(float(base) * density_scale)))


## R3-LOW-01: Wendet den Quality-Preset-Density-Scale (R2-LOW-04) auf das rohe Subklassen-Cap an.
## R2-LOW-04 war nur in arena_main.gd verdrahtet — der echte Gameplay-Pfad laeuft aber ueber
## WaveArenaMain, weshalb der Low-End-Hebel bisher wirkungslos blieb.
func _scaled_cap(base: int) -> int:
	var spawn_cap_mult: float = BalanceDebugOverlay.get_spawn_cap_mult() if BalanceDebugOverlay else 1.0
	# LOWEND-R4-01: Im Koop bestimmt der schwaechste Peer die Dichte (worst-case ueber alle
	# Peers) — das Client-Preset waere sonst wirkungslos, weil nur der Host spawnt.
	if CoopManager.is_coop():
		return scale_cap(base, CoopManager.get_min_density_scale() * spawn_cap_mult)
	var density_scale: float = SettingsManager.get_entity_density_scale() if SettingsManager else 1.0
	return scale_cap(base, density_scale * spawn_cap_mult)


func get_balance_debug_snapshot() -> Dictionary:
	var wave_dur := maxf(1.0, _get_wave_duration())
	var progress := clampf(_wave_timer / wave_dur, 0.0, 1.0)
	var base_interval := lerpf(_get_spawn_interval_start(), _get_spawn_interval_min(), progress)
	var spawn_mult := BalanceDebugOverlay.get_spawn_rate_mult() if BalanceDebugOverlay else 1.0
	return {
		"elapsed_s": _wave_timer,
		"base_interval_s": base_interval,
		"eff_interval_s": (base_interval / spawn_mult) if spawn_mult > 0.0 else INF,
		"enemies_alive": EnemyQueryCache.get_enemies().size() if EnemyQueryCache else 0,
		"enemy_cap": _scaled_cap(_get_max_enemies()),
		"xp_level": _xp_manager.current_level if is_instance_valid(_xp_manager) else 1,
		"xp_current": _xp_manager.current_xp if is_instance_valid(_xp_manager) else 0,
		"xp_needed": _xp_manager.xp_to_next_level if is_instance_valid(_xp_manager) else 1,
		"arena_index": RunManager.arena_index if RunManager else 0,
	}


## LOWEND-R4-02: Freie Slots unterhalb des Population-Caps — Boss-Minion-Spawns clampen
## ihre Anzahl darauf, damit das LOW-Preset auch in Boss-Fights greift.
## Ohne aktives Cap (base<=0 = unlimited) Fallback 999.
func free_enemy_slots() -> int:
	var max_e := _scaled_cap(_get_max_enemies())
	if max_e <= 0:
		return 999
	return maxi(0, max_e - EnemyQueryCache.get_enemies().size())


func _spawn_enemy(_progress: float) -> void:
	var max_e := _scaled_cap(_get_max_enemies())
	if max_e > 0 and EnemyQueryCache.get_enemies().size() >= max_e:
		return
	var scenes := _get_enemy_scenes()
	if scenes.is_empty():
		return
	if _enemy_scene_keys_count != scenes.size():
		_enemy_scene_keys = scenes.keys()
		_enemy_scene_keys_count = scenes.size()
	var type_name: String = _enemy_scene_keys[randi() % _enemy_scene_keys.size()]
	# M4-D.3: Im Koop delegiert der Host an _spawn_enemy_coop (RPC + deterministischer Name).
	# Clients kommen hier nie an (D.2-Gate in _process).
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	# SP: unveraenderter Pfad.
	var scene: PackedScene = scenes.get(type_name)
	if not scene:
		return
	var enemy: Node = scene.instantiate()
	# Position VOR add_child setzen — _ready() der Gegner sieht so bereits die echte
	# Spawn-Position (Patrol-Router etc. cachen sie dort, vgl. pl_mahnschreiben_swarm_spawner).
	enemy.global_position = _get_spawn_position()
	room.add_child(enemy)
	EnemyQueryCache.invalidate()


## M4-D.3: Host spawnt lokal + repliziert per RPC an alle Clients.
func _spawn_enemy_coop(type_name: String, pos: Vector2, seq: int) -> void:
	_instantiate_synced_enemy(type_name, pos, seq)
	rpc("_rpc_spawn_enemy", type_name, pos, seq)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_enemy(type_name: String, pos: Vector2, seq: int) -> void:
	_instantiate_synced_enemy(type_name, pos, seq)


## Optional per-arena scale override for Co-op synced trash/elite enemies (matches SP scale).
func _get_coop_enemy_scale() -> Vector2:
	return Vector2.ONE


## Baut den Gegner auf JEDEM Peer identisch (Name Enemy_<seq>, Synchronizer), haengt ihn an room.
## Deterministischer Pfad Room/Enemy_<seq> auf allen Peers → M2/M3-Sync greift unveraendert.
func _instantiate_synced_enemy(type_name: String, pos: Vector2, seq: int) -> void:
	if not is_instance_valid(room):
		return
	var scenes := _get_enemy_scenes()
	if not scenes.has(type_name):
		return
	var scene: PackedScene = scenes.get(type_name)
	if not scene:
		return
	var enemy: Node = scene.instantiate()
	enemy.name = "Enemy_%d" % seq
	var enemy_scale := _get_coop_enemy_scale()
	if enemy is Node2D and enemy_scale != Vector2.ONE:
		(enemy as Node2D).scale = enemy_scale
	# Synchronizer VOR add_child anhängen → enemy_base._enter_tree setzt Authority=1 recursive
	# und erfasst den Synchronizer. Position/velocity werden host→client repliziert.
	enemy.add_child(_make_enemy_sync())
	room.add_child(enemy)
	# Position nach add_child (global_position braucht Scene-Tree-Kontext).
	enemy.global_position = pos
	EnemyQueryCache.invalidate()


## ─── Generischer Enemy-Szenen-Spawn (M5-Politur, für Boss-Minions) ───
## Wie _spawn_enemy_coop, aber für eine beliebige Szene (nicht aus _get_enemy_scenes). Host
## instanziiert lokal mit Synchronizer + repliziert deterministisch (Enemy_<seq>). Für host-
## autoritative Boss-Minion-Spawns (Kühlausfall/Patch-Tuesday), damit Clients sie sehen statt
## nur Phantom-Schaden zu kassieren. Gibt den host-seitigen Node zurück (für Aufrufer).
func _coop_spawn_enemy_scene(scene_path: String, pos: Vector2) -> Node:
	_coop_enemy_seq += 1
	var seq := _coop_enemy_seq
	var node := _instantiate_synced_enemy_scene(scene_path, pos, seq)
	rpc("_rpc_spawn_enemy_scene", scene_path, pos, seq)
	return node


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_enemy_scene(scene_path: String, pos: Vector2, seq: int) -> void:
	_instantiate_synced_enemy_scene(scene_path, pos, seq)


func _instantiate_synced_enemy_scene(scene_path: String, pos: Vector2, seq: int) -> Node:
	if not is_instance_valid(room):
		return null
	var scene := _load_packed_scene(scene_path)
	if scene == null:
		return null
	var enemy: Node = scene.instantiate()
	enemy.name = "Enemy_%d" % seq
	enemy.add_child(_make_enemy_sync())
	room.add_child(enemy)
	if enemy is Node2D:
		(enemy as Node2D).global_position = pos
	EnemyQueryCache.invalidate()
	return enemy


## M4-D.3: programmatischer Synchronizer (position/velocity host->client) — analog Spielwiese.
func _make_enemy_sync() -> MultiplayerSynchronizer:
	var sync := MultiplayerSynchronizer.new()
	sync.name = "MultiplayerSynchronizer"
	var cfg := SceneReplicationConfig.new()
	for prop in [NodePath(".:position"), NodePath(".:velocity")]:
		cfg.add_property(prop)
		cfg.property_set_sync(prop, true)
		cfg.property_set_spawn(prop, false)
	sync.replication_config = cfg
	return sync


## ─── Boss-Replikation (Phase 2) ───
## Generischer Koop-Boss-Spawn: Host instanziiert lokal (mit HP-Mult/Scale) + repliziert
## an alle Clients (deterministischer Enemy_<seq>-Name + Synchronizer). Der died-/Victory-
## Callback wird vom AUFRUFER nur host-seitig verbunden — der Client-Boss synct HP/Tod über
## die EnemyBase-M3-RPCs (_rpc_sync_hp/_rpc_die, Authority=1=Host). hp_mult wird NUR host-
## seitig angewandt (Client erhält die HP via Sync). scale_val repliziert (rein visuell).
## Gibt den host-seitig instanziierten Boss zurück (für died-Connect/Glow), bzw. null.
func _coop_spawn_boss(type_name: String, pos: Vector2, scale_val: float, hp_mult: float) -> Node:
	_coop_enemy_seq += 1
	var seq := _coop_enemy_seq
	var boss := _instantiate_synced_boss(type_name, pos, seq, scale_val)
	if boss and hp_mult != 1.0 and boss.has_node("HealthComponent"):
		var hc := boss.get_node("HealthComponent") as HealthComponent
		if hc:
			hc.set_max_hp(roundi(hc.max_hp * hp_mult), true)
	rpc("_rpc_spawn_boss", type_name, pos, seq, scale_val)
	return boss


## Client-RPC: baut den Boss identisch (Enemy_<seq> + Synchronizer), OHNE HP-Mult (kommt
## via Sync) und OHNE died-/Victory-Connect (Client zählt keine Bosse, host-autoritativ).
@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_boss(type_name: String, pos: Vector2, seq: int, scale_val: float) -> void:
	var boss := _instantiate_synced_boss(type_name, pos, seq, scale_val)
	if boss != null and MusicManager:
		MusicManager.play_boss()


## Synchronisiert Boss-/Arena-Musik von Host auf alle Clients (SP: lokal wie gehabt).
func _coop_sync_boss_music(is_boss: bool) -> void:
	if MusicManager:
		if is_boss:
			MusicManager.play_boss()
		else:
			MusicManager.play_arena()
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_set_boss_music", is_boss)


@rpc("authority", "call_remote", "reliable")
func _rpc_set_boss_music(is_boss: bool) -> void:
	if not is_inside_tree() or not MusicManager:
		return
	if is_boss:
		MusicManager.play_boss()
	else:
		MusicManager.play_arena()


var _in_remote_banner: bool = false


## Broadcastet Boss-Ankuendigungs-/Defeat-Banner von Host an Clients.
func _coop_broadcast_boss_banner(text: String) -> void:
	if _in_remote_banner or text.is_empty():
		return
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_show_boss_banner", text)


@rpc("authority", "call_remote", "reliable")
func _rpc_show_boss_banner(text: String) -> void:
	if text.is_empty() or not is_inside_tree():
		return
	if has_method("_show_boss_label"):
		_in_remote_banner = true
		call("_show_boss_label", text)
		_in_remote_banner = false


## Baut einen Boss auf JEDEM Peer identisch (Name Enemy_<seq>, Synchronizer, Scale), haengt
## ihn an room. Deterministischer Pfad Room/Enemy_<seq> → M2/M3-Sync greift unveraendert.
func _instantiate_synced_boss(type_name: String, pos: Vector2, seq: int, scale_val: float) -> Node:
	if not is_instance_valid(room):
		return null
	var scenes := _get_enemy_scenes()
	if not scenes.has(type_name):
		return null
	var scene: PackedScene = scenes.get(type_name)
	if not scene:
		return null
	var boss: Node = scene.instantiate()
	boss.name = "Enemy_%d" % seq
	boss.add_child(_make_enemy_sync())
	room.add_child(boss)
	boss.global_position = pos
	if is_finite(scale_val) and scale_val > 0.0 and scale_val != 1.0 and boss is Node2D:
		(boss as Node2D).scale = Vector2(scale_val, scale_val)
	EnemyQueryCache.invalidate()
	return boss


## ─── Boss-Mitose/Split-Klon-Replikation (Phase 3.4) ───
## Repliziert einen Split-/Mitose-Boss-Klon host→client. Der Host instanziiert den Klon mit
## seinem Klon-State (init_props werden VOR dem _ready gesetzt — der Boss liest sie dort),
## hängt einen Synchronizer an, registriert ihn beim Boss-Counter (register_extra_boss, falls
## die Subklasse das hat) und repliziert via RPC. Aufrufer (Boss-Script) übergibt die
## host-berechnete Position, damit Klon-Pos auf allen Peers identisch ist. Gibt host-Klon zurück.
func _coop_spawn_split_boss(scene_path: String, pos: Vector2, init_props: Dictionary) -> Node:
	_coop_enemy_seq += 1
	var seq := _coop_enemy_seq
	var clone := _instantiate_split_boss(scene_path, pos, seq, init_props)
	rpc("_rpc_spawn_split_boss", scene_path, pos, seq, init_props)
	# Host-seitige Victory-Registrierung: der Klon zählt zum Boss-Counter (nur echte Bosse, nur Host).
	if clone and clone.is_in_group("boss") and has_method("register_extra_boss"):
		call("register_extra_boss", clone)
	return clone


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_split_boss(scene_path: String, pos: Vector2, seq: int, init_props: Dictionary) -> void:
	_instantiate_split_boss(scene_path, pos, seq, init_props)


## Baut den Klon auf JEDEM Peer identisch: Klon-State (init_props) VOR add_child, Name Enemy_<seq>,
## Synchronizer, an room gehängt, Position. KEIN register_extra_boss (nur Host trackt Victory).
func _instantiate_split_boss(scene_path: String, pos: Vector2, seq: int, init_props: Dictionary) -> Node:
	if not is_instance_valid(room):
		return null
	var scene := _load_packed_scene(scene_path)
	if scene == null:
		return null
	var clone: Node = scene.instantiate()
	for k in init_props:
		clone.set(k, init_props[k])
	clone.name = "Enemy_%d" % seq
	clone.add_child(_make_enemy_sync())
	room.add_child(clone)
	if clone is Node2D:
		(clone as Node2D).global_position = pos
	EnemyQueryCache.invalidate()
	return clone


## ─── Projektil-Sichtbarkeit (M5) ───
## Der Host feuert ALLE Waffen (host-autoritativ) → Clients sähen ohne dies KEINE Projektile.
## Hier repliziert der Host jeden Schuss als VISUAL-ONLY-Kopie auf den Clients: keine Kollision,
## kein Schaden (bleibt host-autoritativ), bewegt sich selbst (deterministische Gerade via launch).
## UNRELIABLE: ein verlorenes Projektil ist rein kosmetisch — kein Reliability-Overhead bei hoher Frequenz.
##
## M5-Politur (Homing/komplexe Projektile, geprüft 2026-06-21): Es EXISTIERT kein in-flight-Homing —
## jedes Projektil fliegt strikt geradeaus (Projectile._physics_process: pos += dir*speed*delta),
## Auto-Aim wird nur beim Abschuss berechnet. Die Gerade ist also bahn-treu. Sekundär-Effekte
## (Split/Impact-Gaswolke/Hit-Overlay) sind alle KOLLISIONS-getriggert (_on_area_entered) — die hier
## genullte Client-Kollision unterdrückt sie, daher KEINE Doppel-Zonen/Doppel-Splits auf dem Client.
## Sollte je ein kurvendes Projektil dazukommen: Ziel-Node-Namen mitschicken + client-seitig homen.
func _coop_spawn_projectile(scene_path: String, pos: Vector2, dir: Vector2, speed: float, size_scale: float) -> void:
	rpc("_rpc_spawn_projectile", scene_path, pos, dir, speed, size_scale)


@rpc("authority", "call_remote", "unreliable")
func _rpc_spawn_projectile(scene_path: String, pos: Vector2, dir: Vector2, speed: float, size_scale: float) -> void:
	if not is_instance_valid(room):
		return
	if not is_finite(pos.x) or not is_finite(pos.y) or not is_finite(dir.x) or not is_finite(dir.y) or not is_finite(speed) or not is_finite(size_scale):
		return
	var scene := _load_packed_scene(scene_path)
	if scene == null:
		return
	var proj: Node = scene.instantiate()
	room.add_child(proj)
	if proj is Node2D:
		(proj as Node2D).global_position = pos
	if size_scale != 1.0 and size_scale > 0.0 and proj.has_method("apply_size_scale"):
		proj.call("apply_size_scale", clampf(size_scale, 0.1, 10.0))
	if proj.has_method("launch"):
		# dmg=0; launch setzt Collision je nach Owner → danach deferred auf 0 (visual-only).
		proj.call("launch", dir, 0.0, maxf(0.0, speed))
	if proj is CollisionObject2D:
		(proj as CollisionObject2D).set_deferred("collision_layer", 0)
		(proj as CollisionObject2D).set_deferred("collision_mask", 0)


## ─── Boss-Hazard/Effekt-Sichtbarkeit (M5) ───
## Repliziert einen host-autoritativen Boss-Hazard/Effekt (Korruptions-Pfütze, Kühlzone,
## Toner-Pfütze …) als VISUAL-ONLY-Kopie auf den Clients: keine Kollision, kein Schaden
## (bleibt host-autoritativ über die normale Overlap-Damage + Spieler-HP-Sync), self-expired
## per eigener Lifetime. init_props (z.B. Radius/Dauer) werden VOR add_child gesetzt. Reliable,
## da Hazards langlebig + selten sind (ein verlorener = unsichtbare Schadenszone).
func _coop_spawn_effect(scene_path: String, pos: Vector2, init_props: Dictionary) -> void:
	rpc("_rpc_spawn_effect", scene_path, pos, init_props)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_effect(scene_path: String, pos: Vector2, init_props: Dictionary) -> void:
	if not is_instance_valid(room) or not is_finite(pos.x) or not is_finite(pos.y):
		return
	var scene := _load_packed_scene(scene_path)
	if scene == null:
		return
	var fx: Node = scene.instantiate()
	for k in init_props:
		fx.set(k, init_props[k])
	room.add_child(fx)
	if fx is Node2D:
		(fx as Node2D).global_position = pos
	# Visual-only: keine Kollision/kein Schaden (host-autoritativ).
	if fx is CollisionObject2D:
		(fx as CollisionObject2D).set_deferred("collision_layer", 0)
		(fx as CollisionObject2D).set_deferred("collision_mask", 0)


## ─── Skript-basierte Boss-Hazard-Replikation (M5-Politur) ───
## Wie _coop_spawn_effect, aber für .new()-gebaute Hazards OHNE eigene .tscn (CoolingFluidZone,
## sowie draw-only-Replikate via BossHazardVisual). load(script_path).new() statt Scene.instantiate().
## init_props werden VOR add_child gesetzt (greifen also im _ready, z.B. CoolingFluidZone.visual_only).
## Reliable, visual-only — Kollision wird genullt, Schaden/Slow bleibt host-autoritativ.
func _coop_spawn_effect_class(script_path: String, pos: Vector2, init_props: Dictionary) -> void:
	rpc("_rpc_spawn_effect_class", script_path, pos, init_props)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_effect_class(script_path: String, pos: Vector2, init_props: Dictionary) -> void:
	if not is_instance_valid(room) or not is_finite(pos.x) or not is_finite(pos.y):
		return
	if not script_path.begins_with("res://") or script_path.contains("..") or not ResourceLoader.exists(script_path):
		return
	var scr := load(script_path) as Script
	if scr == null:
		return
	var fx: Node = scr.new()
	for k in init_props:
		fx.set(k, init_props[k])
	room.add_child(fx)
	if fx is Node2D:
		(fx as Node2D).global_position = pos
	if fx is CollisionObject2D:
		(fx as CollisionObject2D).set_deferred("collision_layer", 0)
		(fx as CollisionObject2D).set_deferred("collision_mask", 0)


## ─── Node-adressierte Boss-VFX-Replikation (M5-Politur) ───
## Der Host triggert ein rein visuelles Boss-VFX (Enrage-Tint, Reboot-Blitz …) auf der replizierten
## Boss-Instanz. Adressierung über den deterministischen Node-Namen (Enemy_<seq>/Rack_<i>, identisch
## auf allen Peers). Der Ziel-Node führt apply_coop_vfx(vfx_id, params) aus (has_method-geschützt).
## Self-gated: in SP/auf Clients no-op. Gameplay (Speed/HP) bleibt host-autoritativ.
func _coop_boss_vfx(node_name: String, vfx_id: StringName, params: Dictionary = {}) -> void:
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_boss_vfx", node_name, vfx_id, params)


@rpc("authority", "call_remote", "reliable")
func _rpc_boss_vfx(node_name: String, vfx_id: StringName, params: Dictionary) -> void:
	if not is_instance_valid(room):
		return
	var n := room.get_node_or_null(node_name)
	if n and n.has_method("apply_coop_vfx"):
		n.call("apply_coop_vfx", vfx_id, params)


## ─── Boss-Countdown-Sync (M5-Politur) ───
## Host → Client: die absolute nächste Boss-Zeit (in Wellen-Timer-Einheiten). Selten/throttled;
## der Client rechnet die Anzeige mit seinem eigenen Timer aus. unreliable_ordered — ein
## verlorenes Paket korrigiert sich beim nächsten selbst.
@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_sync_boss_countdown(next_boss_t: float) -> void:
	if is_finite(next_boss_t):
		_coop_boss_next_t = next_boss_t


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	var anchor := _get_living_anchor_player()
	if not is_instance_valid(anchor):
		return Vector2.ZERO
	var cam := anchor.get_node_or_null("Camera2D") as Camera2D
	var half_w := 500.0
	var vp := get_viewport()
	if cam and vp:
		half_w = (vp.get_visible_rect().size.x / maxf(0.1, cam.zoom.x)) * 0.5 + 80.0
	var side := 1 if randi() % 2 == 0 else -1
	var spawn_x := anchor.global_position.x + side * randf_range(half_w, half_w + 120.0)
	var spawn_y := randf_range(_get_wall_top_y() + 20.0, _get_wall_bottom_y() - 20.0)
	return Vector2(spawn_x, spawn_y)


func _offer_upgrade() -> void:
	if _transitioning or not is_inside_tree():
		return
	if _upgrade_manager and EventBus:
		var choices: Array[Resource] = []
		for c in _upgrade_manager.generate_choices(3):
			choices.append(c)
		if choices.is_empty():
			return
		EventBus.upgrade_choice_offered.emit(choices)


func _on_player_leveled_up(new_level: int) -> void:
	if _transitioning or not is_inside_tree():
		return
	# BUG-33 (Doppelkarten-Reset) ist mit dem 30s-Auto-Upgrade-Timer entfallen —
	# es gibt keine zweite Angebotsquelle mehr, die kollidieren könnte.
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager if is_instance_valid(player) else null
	var weapon_count := wm.get_weapon_count() if wm else 0
	var want_weapon := RunManager.should_offer_weapon(new_level, weapon_count) if RunManager else (new_level % 5 == 0 and weapon_count < WeaponManager.MAX_WEAPONS)
	if want_weapon:
		if not _can_offer_weapon_choice():
			_offer_upgrade()
		else:
			_offer_weapon_choice()
	else:
		_offer_upgrade()


func _offer_weapon_choice() -> void:
	if _transitioning or not is_inside_tree():
		return
	if not is_instance_valid(player) or not _can_offer_weapon_choice():
		_offer_upgrade()
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	var owned: Array[StringName] = wm.get_weapon_ids() if wm else []
	var available: Array[Resource] = []
	for wd: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		if wd.weapon_id in owned:
			continue
		# Meta-Progression gilt strikt: nur im Unlock-Shop freigeschaltete Waffen
		# (bzw. Starter freigeschalteter Charaktere). Gesperrte Waffen sind tabu.
		if MetaProgression and not MetaProgression.has_weapon_unlocked(wd.weapon_id):
			continue
		available.append(wd)
	if available.is_empty():
		_offer_upgrade()
		return
	var shuffled := available.duplicate()
	shuffled.shuffle()
	var to_offer: Array[Resource] = []
	for i in mini(3, shuffled.size()):
		to_offer.append(shuffled[i])
	if EventBus:
		EventBus.weapon_choice_offered.emit(to_offer)


func _can_offer_weapon_choice() -> bool:
	return true


func _on_weapon_chosen(weapon_data: Resource) -> void:
	if not is_instance_valid(player):
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	if not wm or not weapon_data is WeaponData:
		return
	var wd := weapon_data as WeaponData
	var scene_path := "res://scenes/weapons/%s.tscn" % wd.weapon_id
	if not ResourceLoader.exists(scene_path):
		push_error("Weapon scene not found: " + scene_path)
		return
	var scene := load(scene_path) as PackedScene
	if not scene:
		push_error("Weapon scene not found: " + scene_path)
		return
	var weapon := scene.instantiate() as WeaponBase
	if not weapon:
		return
	wm.add_weapon(weapon)


func _on_wave_complete() -> void:
	if _transitioning:
		return
	# M4-D.5: Im Koop entscheidet nur der Host den Uebergang.
	# Clients warten — der Host ruft host_start_session() und laedt alle Peers synchron.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	_wave_active = false
	if RunManager:
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
		RunManager.save_player_state(player)
	if MetaProgression and RunManager:
		var next_biome := mini(RunManager.arena_index + 1, RunManager.FINAL_ARENA_INDEX)
		if next_biome > MetaProgression.max_unlocked_biome:
			MetaProgression.max_unlocked_biome = next_biome
			MetaProgression.save_progression()
	if GameManager:
		GameManager.set_state(GameManager.GameState.VICTORY)
	if RunManager:
		# VOR end_run() zaehlen, damit das finale Biom in die Run-Stats
		# (Final-Victory-Reward = biomes×25) eingeht.
		RunManager.biomes_completed += 1
		if RunManager.is_final_arena():
			RunManager.is_victory = true
			RunManager.end_run()
		else:
			RunManager.is_victory = false
			RunManager.complete_arena()
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(2.0, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	get_tree().paused = false
	_coop_or_local_change_scene("res://scenes/ui/victory_screen.tscn")


func _on_player_died() -> void:
	if _transitioning:
		return
	# M4-D.5: Im Koop entscheidet nur der Host den Tod-Uebergang.
	# MVP-Vereinfachung: der erste Player-Died-Event den der Host sieht loest den Run-End
	# aus (auch wenn der Client-Spieler stirbt, ignoriert der Client den Event lokal).
	# Volle "alle Spieler tot"-Logik (per-Spieler-Down-State, Spectator) = M5.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	_wave_active = false
	if GameManager:
		GameManager.set_state(GameManager.GameState.DEAD)
	if RunManager:
		RunManager.is_victory = false
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
		RunManager.end_run()
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(1.5, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	get_tree().paused = false
	_coop_or_local_change_scene("res://scenes/ui/death_screen.tscn")


## M4-D.5: Szenen-Wechsel-Helfer — im Koop broadcastet der Host synchron via CoopManager;
## im SP unveraenderter Pfad (change_scene_to_file direkt).
func _coop_or_local_change_scene(target: String) -> void:
	if CoopManager.is_coop() and CoopManager.is_host():
		# Phase 3.1 Multi-Arena: Sieg in nicht-finalem Biom → direkt das nächste Biom laden
		# (statt Victory-Screen), host-getrieben mit per-Peer-State-Carry-Over. Death/Finale
		# unverändert (Death-Screen bzw. finaler Victory-Screen).
		if target == "res://scenes/ui/victory_screen.tscn" and RunManager and not RunManager.is_final_arena():
			_coop_advance_to_next_biome()
			return
		CoopManager.host_start_session(target)
	else:
		get_tree().change_scene_to_file(target)


## Phase 3.1: Host snapshottet alle Roster-Spieler, schaltet die Arena weiter (advance_arena)
## und lädt synchron das nächste Biom. Carry-Over wird im nächsten _setup_koop_players restauriert.
func _coop_advance_to_next_biome() -> void:
	_snapshot_coop_players()
	if RunManager:
		RunManager.advance_arena()
	var next_scene := RunManager.get_next_arena_scene() if RunManager else ""
	if next_scene.is_empty():
		CoopManager.host_start_session("res://scenes/ui/victory_screen.tscn")
		return
	CoopManager.host_start_session(next_scene)


## Phase 3.1: Host liest den Carry-Over-State jedes Roster-Spielers (Player_<peer_id>) und legt
## ihn in CoopManager ab. Wird vom alten Biom VOR dem advance_arena aufgerufen.
func _snapshot_coop_players() -> void:
	if not CoopManager.is_host() or not is_instance_valid(room):
		return
	CoopManager.clear_player_carry()
	for peer_id: int in CoopManager.get_roster():
		var p := room.get_node_or_null("Player_%d" % peer_id)
		if p and p.has_method("coop_carry_snapshot"):
			CoopManager.store_player_carry(peer_id, p.coop_carry_snapshot())


## Phase 3.2: Spectator — ist der LOKALE Spieler down, folgt die aktive Kamera einem lebenden
## Teamkollegen. Im SP / solange der lokale Spieler lebt: No-op. get_camera_2d() = aktive Kamera.
func _update_spectator_camera() -> void:
	if not CoopManager.is_coop() or not is_instance_valid(room):
		return
	if not CoopManager.is_peer_down(CoopManager.local_peer_id()):
		return
	var living := CoopManager.living_peers()
	if living.is_empty():
		return
	var target := room.get_node_or_null("Player_%d" % living[0]) as Node2D
	if target == null or not is_instance_valid(target):
		return
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if cam:
		cam.global_position = target.global_position


## Zeigt ein cinematic Intro-Banner fuer die Arena (Biom-Name + Untertitel).
## Wird von Subklassen in _on_arena_ready() aufgerufen.
func _show_arena_intro(title: String, subtitle: String, accent: Color) -> void:
	var font: FontFile = _ARENA_FONT
	if not font:
		return

	var overlay := ColorRect.new()
	overlay.color = Color(0.0, 0.0, 0.0, 0.0)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var container := VBoxContainer.new()
	container.alignment = BoxContainer.ALIGNMENT_CENTER
	container.add_theme_constant_override("separation", 10)
	container.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	container.offset_left = -400.0
	container.offset_right = 400.0
	container.offset_top = -60.0
	container.offset_bottom = 60.0

	var line_top := ColorRect.new()
	line_top.color = accent
	line_top.custom_minimum_size = Vector2(0.0, 2.0)
	line_top.modulate.a = 0.6
	container.add_child(line_top)

	var title_lbl := Label.new()
	title_lbl.text = title
	title_lbl.add_theme_font_override("font", font)
	title_lbl.add_theme_font_size_override("font_size", 52)
	title_lbl.add_theme_color_override("font_color", accent)
	title_lbl.add_theme_constant_override("outline_size", 4)
	title_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	container.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = subtitle
	sub_lbl.add_theme_font_override("font", font)
	sub_lbl.add_theme_font_size_override("font_size", 22)
	sub_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.8))
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	container.add_child(sub_lbl)

	var line_bot := ColorRect.new()
	line_bot.color = accent
	line_bot.custom_minimum_size = Vector2(0.0, 2.0)
	line_bot.modulate.a = 0.6
	container.add_child(line_bot)

	overlay.add_child(container)
	if hud_layer:
		hud_layer.add_child(overlay)
		hud_layer.move_child(overlay, 0)
	else:
		add_child(overlay)

	# Animate: fade in overlay bg, scale-in container (disabled under Reduced Motion), hold, fade out
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	overlay.modulate.a = 0.0
	container.scale = Vector2.ONE if reduced_motion else Vector2(0.85, 0.85)
	var tw := overlay.create_tween()
	tw.tween_property(overlay, "modulate:a", 1.0, 0.3).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(overlay, "color:a", 0.55, 0.3)
	if not reduced_motion:
		tw.parallel().tween_property(container, "scale", Vector2.ONE, 0.35).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(2.0)
	tw.tween_property(overlay, "modulate:a", 0.0, 0.5).set_ease(Tween.EASE_IN)
	tw.tween_callback(overlay.queue_free)


func _unhandled_input(event: InputEvent) -> void:
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed(&"pause"):
		if GameManager:
			if GameManager.is_paused:
				GameManager.resume_game()
			elif not GameManager.has_blocking_modal():
				GameManager.pause_game()


## Zeit-Scaling (Time Pressure): Reset auf 1.0 pro Biom/Arena-Load. Host/SP setzen den
## autoritativen RunManager-Wert; im Koop trägt der direkt folgende
## host_broadcast_run_state() in _ready den Wert an die Clients.
func _reset_time_scaling() -> void:
	_time_scale_step = 0
	if RunManager:
		RunManager.enemy_time_scale_mult = 1.0


## Pro Frame (host/SP): bei überschrittener Minutengrenze den neuen Faktor setzen und
## rückwirkend auf alle lebenden Gegner anwenden. Im Koop zusätzlich re-broadcasten.
func _advance_time_scaling(elapsed: float) -> void:
	if RunManager == null:
		return
	var bc := BalanceConfig.get_config()
	var step := EnemyTimeScaler.step_for(elapsed, bc.enemy_time_scale_interval_s)
	if step <= _time_scale_step:
		return
	_time_scale_step = step
	var new_mult := EnemyTimeScaler.compute_mult(
		elapsed, bc.enemy_time_scale_per_min, bc.enemy_time_scale_cap, bc.enemy_time_scale_interval_s)
	if is_equal_approx(new_mult, RunManager.enemy_time_scale_mult):
		return  # Cap erreicht / keine Änderung → kein Broadcast-Spam.
	RunManager.enemy_time_scale_mult = new_mult
	EnemyTimeScaler.apply_target(EnemyQueryCache.get_enemies(), new_mult)
	if CoopManager.is_coop() and CoopManager.is_host():
		CoopManager.host_broadcast_run_state()


## Optional side objectives + tactical navigation (minimap & Q-route chevrons) share the arena lifecycle.
func _setup_map_quests() -> void:
	if is_instance_valid(_quest_spawner):
		return
	var ui_root := hud_layer if is_instance_valid(hud_layer) else (get_node_or_null("UI") as CanvasLayer)
	var local_player: Node2D = player
	if CoopManager and CoopManager.is_coop():
		var local_coop := get_node_or_null("Room/Player_%d" % CoopManager.local_peer_id()) as Node2D
		if is_instance_valid(local_coop):
			local_player = local_coop

	# 1) Walkable wrap-map router & Q-triggered glowing floor chevrons (all 9 wrap-around biomes)
	if _wrap_map_data != null:
		_wrap_router = WrapMapRouter.new(_wrap_map_data)
		WrapMapRouter.active = _wrap_router
		_route_guide = RouteGuide2D.new()
		_route_guide.name = "RouteGuide2D"
		add_child(_route_guide)
		_route_guide.setup(local_player, _wrap_map_data, _wrap_router)

	var indicator: QuestIndicator = null
	if is_instance_valid(ui_root):
		if _wrap_map_data != null:
			_wrap_minimap = WrapMinimap.new()
			_wrap_minimap.name = "WrapMinimap"
			ui_root.add_child(_wrap_minimap)
			# Keep HUD minimap behind modal overlays (UpgradeSelection / PauseMenu / WeaponSwapPanel).
			ui_root.move_child(_wrap_minimap, 0)
			var hud_ref: Node = _hud if is_instance_valid(_hud) else ui_root.get_node_or_null("HUD")
			_wrap_minimap.setup(local_player, _wrap_map_data, _route_guide, hud_ref)

		indicator = load("res://scripts/ui/quest_indicator.gd").new() as QuestIndicator
		indicator.name = "QuestIndicator"
		ui_root.add_child(indicator)
		if _wrap_router != null:
			indicator.setup_navigation(_wrap_router, _wrap_minimap)

		var panel: Control = load("res://scenes/ui/weapon_swap_panel.tscn").instantiate()
		panel.name = "WeaponSwapPanel"
		ui_root.add_child(panel)
		panel.setup(local_player)

	if _wrap_router != null:
		for bind_raw: Variant in get_tree().get_nodes_in_group("boss_indicator"):
			if is_instance_valid(bind_raw) and (bind_raw as Object).has_method("setup_navigation"):
				(bind_raw as Object).call("setup_navigation", _wrap_router, _wrap_minimap)

	_quest_spawner = MapQuestSpawner.new()
	_quest_spawner.name = "MapQuestSpawner"
	add_child(_quest_spawner)
	_quest_spawner.setup(local_player, _get_wall_top_y(), _get_wall_bottom_y())


func _coop_spawn_quest_poi(quest_type: int, pos: Vector2, seq: int, is_golden: bool = false) -> void:
	rpc("_rpc_spawn_quest_poi", quest_type, pos, seq, is_golden)


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_quest_poi(quest_type: int, pos: Vector2, seq: int, is_golden: bool = false) -> void:
	if not is_finite(pos.x) or not is_finite(pos.y):
		return
	if _quest_spawner:
		_quest_spawner.receive_spawn(quest_type, pos, seq, is_golden)


func _coop_broadcast_quest_progress(seq: int, fraction: float) -> void:
	rpc("_rpc_quest_poi_progress", seq, fraction)


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_quest_poi_progress(seq: int, fraction: float) -> void:
	if not is_finite(fraction):
		return
	if _quest_spawner:
		_quest_spawner.receive_progress(seq, clampf(fraction, 0.0, 1.0))


func _spawn_quest_elite(scene_path: String, pos: Vector2) -> Node:
	if CoopManager and not CoopManager.should_simulate():
		return null
	if not is_finite(pos.x) or not is_finite(pos.y):
		return null
	_coop_enemy_seq += 1
	var enemy := _instantiate_quest_elite(scene_path, pos, _coop_enemy_seq)
	if CoopManager and CoopManager.is_coop() and enemy != null:
		rpc("_rpc_spawn_quest_elite", scene_path, pos, _coop_enemy_seq)
	return enemy


@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_quest_elite(scene_path: String, pos: Vector2, seq: int) -> void:
	_instantiate_quest_elite(scene_path, pos, seq)


func _instantiate_quest_elite(scene_path: String, pos: Vector2, seq: int) -> Node:
	if not is_finite(pos.x) or not is_finite(pos.y):
		return null
	var scene := _load_packed_scene(scene_path)
	if scene == null:
		return null
	var enemy := scene.instantiate() as EnemyBase
	if enemy == null:
		return null
	enemy.name = "Enemy_%d" % seq
	enemy.scale *= EliteScaling.VISUAL_SCALE
	enemy.set_meta("map_quest_elite", true)
	var beacon := QuestEliteBeacon.new()
	enemy.add_child(beacon)
	if CoopManager and CoopManager.is_coop():
		enemy.add_child(_make_enemy_sync())
	var parent_room := room if is_instance_valid(room) else (get_node_or_null("Room") as Node2D)
	if is_instance_valid(parent_room):
		parent_room.add_child(enemy)
	else:
		add_child(enemy)
	enemy.global_position = pos
	if EnemyQueryCache:
		EnemyQueryCache.invalidate()
	# Apply to initialized per-instance values; shared EnemyData remains untouched.
	if enemy.health_component:
		enemy.health_component.set_max_hp(EliteScaling.scaled_max_hp(enemy.health_component.max_hp), true)
	enemy.outgoing_damage_multiplier *= EliteScaling.DMG_MULT
	var hitbox := enemy.get_node_or_null("Hitbox")
	if hitbox and "damage" in hitbox:
		hitbox.damage *= EliteScaling.DMG_MULT
	return enemy


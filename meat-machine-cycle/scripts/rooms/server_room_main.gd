## Server-Katakomben Arena — Biom 2.
## Schlauch-Arena (640px Hoehe), infinite horizontal scrolling.
## Boden: ServerRoomFloor — Kabelleitungs-Spalten + Gitter-Nachbarn + Zone-System.
## Dekorationen: ArenaRoomDecorator mit server_room/decorations + destructibles.
## Endboss: Mainframe-Cluster (3 Mainframe-Bosse) nach 240s.
##   Mainframes bilden Dreieck-Formation; Tod eines Mainframes enragt die verbleibenden.
##   Victory erst wenn alle 3 Mainframes zerstoert.
extends WaveArenaMain

const ENEMY_SCENES: Dictionary = {
	"sr_bit_siphon":        preload("res://scenes/enemies/02_server_room/sr_bit_siphon.tscn"),
	"sr_logic_bomb":        preload("res://scenes/enemies/02_server_room/sr_logic_bomb.tscn"),
	"sr_data_wraith":       preload("res://scenes/enemies/02_server_room/sr_data_wraith.tscn"),
	"sr_packet_sniffer":    preload("res://scenes/enemies/02_server_room/sr_packet_sniffer.tscn"),
	"sr_io_warden":         preload("res://scenes/enemies/02_server_room/sr_io_warden.tscn"),
	"sr_bus_pirate":        preload("res://scenes/enemies/02_server_room/sr_bus_pirate.tscn"),
	"sr_stack_overflow":    preload("res://scenes/enemies/02_server_room/sr_stack_overflow.tscn"),
	"sr_garbage_collector": preload("res://scenes/enemies/02_server_room/sr_garbage_collector.tscn"),
	"sr_kernel_crasher":    preload("res://scenes/enemies/02_server_room/sr_kernel_crasher.tscn"),
}

## Server-Rack Triplex Szenen — 3 Rack-Bosse mit distinkten Angriffen:
##   DATENSPEICHER: 8-Spread + Datensicherung (Ring + Invuln)
##   PROZESSOR:     Triple-Burst + Übertaktung (3× 5-Salvo)
##   KUEHLSYSTEM:   8-Ring + Kühlausfall (Minion-Spawn) + Escape-Teleport <40%
const _RACK_SPEICHER_SCENE  := preload("res://scenes/enemies/02_server_room/server_rack_speicher.tscn")
const _RACK_PROZESSOR_SCENE := preload("res://scenes/enemies/02_server_room/server_rack_prozessor.tscn")
const _RACK_KUEHL_SCENE     := preload("res://scenes/enemies/02_server_room/server_rack_kuehlsystem.tscn")

const BOSS_SPAWN_TIME: float = 240.0
const MAX_ENEMIES: int = 60


func _get_max_enemies() -> int:
	return MAX_ENEMIES


## Server-Raum: doppelte Gegner-Spawnrate — Intervalle ggü. WaveArenaMain-Default (2.0/0.8s) halbiert.
func _get_spawn_interval_start() -> float:
	return 1.0


func _get_spawn_interval_min() -> float:
	return 0.4

var _boss_spawned: bool = false
var _rack_refs: Array[Node] = []
var _racks_alive: int = 0
var _primary_rack: Node = null
var _triplex_max_hp_total: float = 0.0
var _aura: BossLinkAura = null


func _ready() -> void:
	## Server-Raum-spezifische Musik laden (ersetzt den Global-Fallback).
	_apply_biome_data(&"server_biome")
	super._ready()


func _get_wave_duration() -> float:
	return 9999.0


func _get_next_boss_time() -> float:
	return BOSS_SPAWN_TIME if not _boss_spawned else -1.0


func _on_wave_complete() -> void:
	pass


func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES


func _create_floor() -> Node2D:
	return ServerRoomFloor.new()


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig
	deco.asset_paths = [
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_01.png",
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_02.png",
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_04.png",
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_05.png",
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_06.png",
		"res://assets/biomes/02_server_room/decorations/server_room_props_a_obj_08.png",
		## Grid 1
		"res://assets/biomes/02_server_room/decorations/sr_server_rack.png",
		"res://assets/biomes/02_server_room/decorations/sr_cooling_unit.png",
		"res://assets/biomes/02_server_room/decorations/sr_broken_hdd.png",
		"res://assets/biomes/02_server_room/decorations/sr_crt_monitor.png",
		"res://assets/biomes/02_server_room/decorations/sr_power_box.png",
		"res://assets/biomes/02_server_room/decorations/sr_floor_hatch.png",
		"res://assets/biomes/02_server_room/decorations/sr_tool_cart.png",
		"res://assets/biomes/02_server_room/decorations/sr_robo_arm_crate.png",
		## Grid 2
		"res://assets/biomes/02_server_room/decorations/sr_tape_drive.png",
		"res://assets/biomes/02_server_room/decorations/sr_uptime_sign.png",
		"res://assets/biomes/02_server_room/decorations/sr_coffee_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_firewall.png",
		"res://assets/biomes/02_server_room/decorations/sr_dead_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_cloud_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_mushroom_board.png",
		"res://assets/biomes/02_server_room/decorations/sr_ups_9000.png",
	]
	## Destructibles: HDD-Racks → HEALTH, Daten-Kanister → XP
	deco.destructible_paths = [
		"res://assets/biomes/02_server_room/destructibles/buero_object_hdd.png",
		"res://assets/biomes/02_server_room/destructibles/unsliced1_v2_asset_09.png",
	]
	deco.water_dispenser_files = PackedStringArray(["buero_object_hdd"])
	deco.snack_machine_files   = PackedStringArray(["unsliced1_v2_asset_09"])
	## Größen (längste Achse in px) — Server-Racks deutlich größer als Kleinteile.
	deco.world_size_overrides = {
		"server_room_props_a_obj_01":     80,
		"server_room_props_a_obj_02":     80,
		"server_room_props_a_obj_04":     75,
		"server_room_props_a_obj_05":     80,
		"server_room_props_a_obj_06":     75,
		"server_room_props_a_obj_08":     78,
		"buero_object_hdd":                80,
		"unsliced1_v2_asset_09":           80,
		## Rack-Wand
		"sr_rack_wall":                   160,
		## Grid 1
		"sr_server_rack":                  90,
		"sr_cooling_unit":                 68,
		"sr_broken_hdd":                   30,
		"sr_crt_monitor":                  52,
		"sr_power_box":                    75,
		"sr_floor_hatch":                  55,
		"sr_tool_cart":                    72,
		"sr_robo_arm_crate":               58,
		## Grid 2
		"sr_tape_drive":                   85,
		"sr_uptime_sign":                  72,
		"sr_coffee_server":                78,
		"sr_firewall":                     70,
		"sr_dead_server":                  70,
		"sr_cloud_server":                 95,
		"sr_mushroom_board":               55,
		"sr_ups_9000":                     68,
	}
	## Rack-Wand-Generator: läuft mit Vorrang, alle ~650px eine Wand, nutzt Occupancy-Grid.
	deco.priority_asset_paths = [
		"res://assets/biomes/02_server_room/decorations/sr_rack_wall.png",
	]
	deco.priority_grid_size = 650.0
	deco.priority_density   = 1
	deco.sort_line_fraction = 0.75
	deco.sort_line_overrides = {
		"sr_server_rack": 0.40,  ## Rack-Frontkante: Hitline höher, näher an der sichtbaren Front
		"sr_rack_wall":   0.62,  ## Wand-Rack (Prioritäts-Asset): Hitline an der sichtbaren Frontkante
	}
	deco.sort_rotation_overrides = {
		"sr_rack_wall": -30.0,  ## Isometrische Diagonale: Racks laufen von links-unten nach rechts-oben
	}
	deco.target_world_size    = 64.0
	deco.decoration_density   = 0.85
	deco.spawn_radius         = 1000.0
	## Korridor-Begrenzung: Decos nur zwischen Top- und Bottom-Rack-Reihe spawnen.
	## Top-Rack-Unterkante ≈ _get_wall_top_y + tile_size/2 + 80 (aus ServerRoomFloor.setup).
	## Bottom-Rack-Oberkante ≈ _get_wall_bottom_y - rack_halbhoehe (~60).
	deco.spawn_y_min = _get_wall_top_y() + 120.0  ## ≈ -200
	deco.spawn_y_max = _get_wall_bottom_y() - 60.0  ## ≈ 260
	return deco


## Schlauch-Hoehe: 20 Tiles a 32px = 640px, symmetrisch um y=0.
func _get_wall_top_y() -> float:
	return -320.0

func _get_wall_bottom_y() -> float:
	return 320.0

func _get_wrap_map_id() -> String:
	return "02_server"


## Server-Racks oben und unten als dunkle Teal-Barrieren (gemaess GDD-Schlauch-Design).
func _setup_walls() -> void:
	if not _get_wrap_map_id().is_empty():
		return
	var top_y := _get_wall_top_y()
	var bot_y := _get_wall_bottom_y()
	var top_z := clampi(int(top_y * 0.25) - 1, -4095, 4096)
	var bot_z := clampi(int(bot_y * 0.25) + 1, -4095, 4096)
	_add_wall(Vector2(0.0, top_y - WALL_THICKNESS * 0.5), Color(0.06, 0.18, 0.20), top_z)
	_add_wall(Vector2(0.0, bot_y + WALL_THICKNESS * 0.5), Color(0.06, 0.18, 0.20), bot_z)


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_2_NAME"),
		Loc.t("BIOME_2_SUBTITLE"),
		Color(0.1, 0.9, 0.45)
	)


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active or _boss_spawned:
		return
	# M4-D.2: Boss-Spawn auf Host gaten.
	# M4-D-Review FIX 2: auch das Ready-Gate beachten (kein Boss-Spawn vor allen Peers bereit).
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _wave_timer >= BOSS_SPAWN_TIME:
		_spawn_rack_triplex()


## ─── Boss-Encounter: Server-Rack Triplex (3 distinkte Rack-Bosse) ───

## M4-D-Review FIX 3: Deterministischer Rack-Index → Szene (für Spawn-RPC).
## Reihenfolge muss auf Host + Client identisch sein.
const _RACK_SCENES: Array = [null, null, null]  ## Placeholder — wird in _get_rack_scene() aufgelöst
func _get_rack_scene(rack_idx: int) -> PackedScene:
	match rack_idx:
		0: return _RACK_SPEICHER_SCENE
		1: return _RACK_PROZESSOR_SCENE
		2: return _RACK_KUEHL_SCENE
	return null


func _spawn_rack_triplex() -> void:
	_boss_spawned = true
	MusicManager.play_boss()
	var base := player.global_position if is_instance_valid(player) else Vector2.ZERO
	## Dreieck-Formation: Speicher oben, Prozessor Mitte (spitze), Kuehlung unten.
	var configs: Array = [
		{"scene": _RACK_SPEICHER_SCENE,  "type": ServerRackBoss.RackType.DATENSPEICHER, "offset": Vector2(340.0, -140.0)},
		{"scene": _RACK_PROZESSOR_SCENE, "type": ServerRackBoss.RackType.PROZESSOR,     "offset": Vector2(400.0,    0.0)},
		{"scene": _RACK_KUEHL_SCENE,     "type": ServerRackBoss.RackType.KUEHLSYSTEM,   "offset": Vector2(340.0,  140.0)},
	]
	_rack_refs.clear()
	_racks_alive = 0
	_triplex_max_hp_total = 0.0
	## M4-D-Review FIX 3: Revive-Rack vor dem Instanziieren festlegen (deterministisch,
	## damit der RPC den richtigen rack_idx trägt).
	var revive_idx: int = randi() % configs.size()
	for i in configs.size():
		var cfg = configs[i]
		var offset := cfg["offset"] as Vector2
		var spawn_pos: Vector2
		if _wrap_map_data != null:
			spawn_pos = _get_boss_spawn_position(offset, 48.0)
		else:
			spawn_pos = base + offset
			spawn_pos.y = clampf(spawn_pos.y, _get_wall_top_y() + 80.0, _get_wall_bottom_y() - 80.0)
		var rack_name := "Rack_%d" % i
		var rack_type: int = cfg["type"]
		var has_revive: bool = (i == revive_idx)
		## Host instanziiert lokal.
		var rack: Node = _instantiate_rack(i, rack_type, spawn_pos, rack_name, has_revive)
		if not rack:
			continue
		_rack_refs.append(rack)
		_racks_alive += 1
		## Sieg-Logik-Connections NUR auf dem Host.
		if rack.has_node("HealthComponent"):
			var hc := rack.get_node("HealthComponent") as HealthComponent
			if hc:
				_triplex_max_hp_total += hc.max_hp
				hc.died.connect(_on_rack_died.bind(rack))
				hc.health_changed.connect(_on_triplex_hp_changed)
		else:
			rack.tree_exiting.connect(_on_rack_died.bind(rack))
		## M4-D-Review FIX 3: Replikation per RPC an alle Clients.
		if CoopManager.is_coop():
			rpc("_rpc_spawn_rack", i, rack_type, spawn_pos, rack_name, has_revive)
	## Primärer Rack trägt den Boss-HP-Bar-Event (stellvertretend für Gesamt-HP).
	_primary_rack = _rack_refs[1] if _rack_refs.size() > 1 else (_rack_refs[0] if not _rack_refs.is_empty() else null)
	if EventBus and _primary_rack:
		EventBus.boss_spawned.emit(_primary_rack, _triplex_max_hp_total, "MAINFRAME-CLUSTER")
	_show_boss_label(Loc.t("BOSS_BANNER_SERVER_CLUSTER") if Loc else "MAINFRAME-CLUSTER — ONLINE")
	if is_instance_valid(room):
		_aura = BossLinkAura.new()
		room.add_child(_aura)
		_aura.setup(_rack_refs)
	# M5-Politur: Clients ihre eigene visual-only Aura + Triplex Boss-Bar + Musik/Banner senden.
	# Reliable + nach den Rack-RPCs gesendet → die Racks liegen client-seitig schon vor.
	if CoopManager.is_coop():
		rpc("_rpc_setup_aura")
		rpc("_rpc_triplex_boss_bar", _triplex_max_hp_total)


## Instanziiert ein Rack lokal (Host oder Client — gemeinsamer Pfad).
## Connections + Aura-Setup nur auf dem Host.
func _instantiate_rack(rack_idx: int, rack_type: int, spawn_pos: Vector2, rack_name: String, has_revive: bool) -> Node:
	if not is_instance_valid(room) or not is_finite(spawn_pos.x) or not is_finite(spawn_pos.y):
		return null
	var scene: PackedScene = _get_rack_scene(rack_idx)
	if not scene:
		return null
	var rack: Node = scene.instantiate()
	rack.name = rack_name
	if rack is Node2D:
		(rack as Node2D).position = spawn_pos
	if rack is ServerRackBoss:
		var srb := rack as ServerRackBoss
		srb._rack_type = rack_type as ServerRackBoss.RackType
		if _wrap_map_data != null:
			srb.arena_top_y = 96.0
			srb.arena_bottom_y = _wrap_map_data.height - 96.0
		else:
			## Spielbereich-Grenzen (innen, hinter den Rack-Wänden) statt Physik-Wand-Grenzen.
			srb.arena_top_y = _get_wall_top_y() + 120.0
			srb.arena_bottom_y = _get_wall_bottom_y() - 60.0
		srb.has_revive_shield = has_revive
	## M4-D-Review FIX 3: MultiplayerSynchronizer anhängen (position/velocity host→client).
	## Analog _instantiate_synced_enemy in der Basisklasse.
	if CoopManager.is_coop():
		rack.add_child(_make_enemy_sync())
	room.add_child(rack)
	if is_instance_valid(rack) and rack is Node2D:
		(rack as Node2D).global_position = spawn_pos
	return rack


## M4-D-Review FIX 3: Client-RPC — instanziiert die 3 Racks ohne Sieg-Logik-Connections.
## HP-Sync/Tod laufen über M3 (_rpc_sync_hp/_rpc_die aus EnemyBase, Authority=1=Host).
## M5-TODO: Revive-Schild-Zustand (has_revive_shield) wird repliziert, aber der Reboot-
## Effekt läuft nur host-seitig (revive_handler). Client sieht HP-Sprung via _rpc_sync_hp.
## M5-TODO: enrage()-Aufruf durch Host nicht repliziert (Client sieht kein Enrage-VFX).
## M5-TODO: BossLinkAura nur host-seitig (Aura-Verbindungs-VFX fehlt auf dem Client).
@rpc("authority", "call_remote", "reliable")
func _rpc_spawn_rack(rack_idx: int, rack_type: int, spawn_pos: Vector2, rack_name: String, has_revive: bool) -> void:
	if not is_finite(spawn_pos.x) or not is_finite(spawn_pos.y):
		return
	_instantiate_rack(rack_idx, rack_type, spawn_pos, rack_name, has_revive)


## M5-Politur: Client baut seine visual-only Aura aus den lokalen Rack_<i>-Nodes (DR + Hit-Flash
## bleiben host-seitig; der Client zeichnet nur die Verbund-Linien).
@rpc("authority", "call_remote", "reliable")
func _rpc_setup_aura() -> void:
	if is_instance_valid(_aura) or not is_instance_valid(room):
		return
	var racks: Array[Node] = []
	for i in 3:
		var r := room.get_node_or_null("Rack_%d" % i)
		if r:
			racks.append(r)
	if racks.is_empty():
		return
	_aura = BossLinkAura.new()
	_aura.visual_only = true
	room.add_child(_aura)
	_aura.setup(racks)


@rpc("authority", "call_remote", "reliable")
func _rpc_triplex_boss_bar(max_hp_total: float) -> void:
	if not is_inside_tree() or not is_finite(max_hp_total) or max_hp_total <= 0.0:
		return
	_triplex_max_hp_total = max_hp_total
	if is_instance_valid(room):
		var primary := room.get_node_or_null("Rack_1")
		if primary == null:
			primary = room.get_node_or_null("Rack_0")
		if primary != null and EventBus:
			EventBus.boss_spawned.emit(primary, max_hp_total, "MAINFRAME-CLUSTER")
	MusicManager.play_boss()
	_show_boss_label(Loc.t("BOSS_BANNER_SERVER_CLUSTER") if Loc else "MAINFRAME-CLUSTER — ONLINE")


@rpc("authority", "call_remote", "unreliable_ordered")
func _rpc_triplex_hp(alive_hp: float, max_hp_total: float) -> void:
	if not is_inside_tree() or not is_finite(alive_hp) or not is_finite(max_hp_total) or max_hp_total <= 0.0:
		return
	if EventBus:
		EventBus.boss_hp_changed.emit(clampf(alive_hp, 0.0, max_hp_total), max_hp_total)


## M5-Politur: Client-Aura nach einem Rack-Tod neu aufbauen (tote Racks fallen via _alive raus).
@rpc("authority", "call_remote", "reliable")
func _rpc_aura_refresh() -> void:
	if is_instance_valid(_aura):
		_aura.notify_death()


## M5-Politur: Vom Host-Aura-_on_boss_hit aufgerufen → Hit-Flash an Clients broadcasten.
func coop_broadcast_aura_flash(rack_name: String) -> void:
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_aura_flash", rack_name)


## Client lässt die Verbund-Linien des getroffenen Racks aufblitzen (unreliable — pro-Treffer-
## Kosmetik, ein verlorener Flash ist egal).
@rpc("authority", "call_remote", "unreliable")
func _rpc_aura_flash(rack_name: String) -> void:
	if is_instance_valid(_aura) and is_instance_valid(room):
		var r := room.get_node_or_null(rack_name)
		if r:
			_aura.flash_for(r)


func _on_triplex_hp_changed(_old: float, _new: float, _max: float) -> void:
	if not EventBus or _triplex_max_hp_total <= 0.0:
		return
	var alive_hp: float = 0.0
	for r in _rack_refs:
		if not is_instance_valid(r):
			continue
		var hc := r.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			alive_hp += hc.current_hp
	EventBus.boss_hp_changed.emit(alive_hp, _triplex_max_hp_total)
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_triplex_hp", alive_hp, _triplex_max_hp_total)


func _on_rack_died(dead: Node) -> void:
	if _transitioning or not is_inside_tree():
		return
	_racks_alive -= 1
	if is_instance_valid(_aura):
		_aura.notify_death()
	# M5-Politur: Client-Aura ebenfalls refreshen (tote Verbund-Linie entfernen).
	if CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_aura_refresh")
	for r in _rack_refs:
		if is_instance_valid(r) and not r.is_queued_for_deletion() and r != dead and r.has_method("enrage"):
			r.call("enrage")
	if _racks_alive <= 0:
		_coop_sync_boss_music(false)
		if CoopManager.is_coop() and CoopManager.is_host() and _triplex_max_hp_total > 0.0:
			rpc("_rpc_triplex_hp", 0.0, _triplex_max_hp_total)
		# SWARM-Followup: bosses_killed zaehlt zentral RunManager._on_boss_died via boss_died-Emit.
		if EventBus:
			EventBus.boss_died.emit()
		_on_triplex_defeated()


func _on_triplex_defeated() -> void:
	if _transitioning:
		return
	# M4-D.5: Im Koop entscheidet nur der Host den Victory-Uebergang; alle Peers laden synchron.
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
	await tree.create_timer(2.5, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	get_tree().paused = false
	# M4-D.5: im Koop synchron via Host broadcasten (sonst haengen Clients in der Arena).
	_coop_or_local_change_scene("res://scenes/ui/victory_screen.tscn")


func _show_boss_label(text: String) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Color(0.1, 0.9, 0.45))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchors_preset = Control.PRESET_CENTER_TOP
	label.position = Vector2(-300.0, 50.0)
	label.custom_minimum_size = Vector2(600.0, 0.0)
	if hud_layer:
		hud_layer.add_child(label)
	else:
		add_child(label)
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	label.scale = Vector2.ONE if reduced_motion else Vector2(0.5, 0.5)
	var tween := label.create_tween()
	if not reduced_motion:
		tween.tween_property(label, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(3.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


## Progressives Spawn-System: Schwerere Enemies ab 60s/120s/180s.
func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return
	var types: Array[String] = ["sr_bit_siphon", "sr_data_wraith"]
	if _wave_timer > 30.0:  types.append("sr_logic_bomb")
	if _wave_timer > 60.0:  types.append("sr_bus_pirate")
	if _wave_timer > 90.0:  types.append("sr_packet_sniffer")
	if _wave_timer > 120.0: types.append("sr_io_warden")
	if _wave_timer > 150.0:
		types.append("sr_garbage_collector")
		types.append("sr_stack_overflow")
	if _wave_timer > 180.0: types.append("sr_kernel_crasher")
	var type_name: String = types[randi() % types.size()]
	# M4-D.3: Im Koop delegiert der Host an die Basis-Hilfsroutine (RPC + deterministischer Name).
	# Clients kommen hier nie an (D.2-Gate in _process).
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	# SP: unveraenderter Pfad.
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene or not is_instance_valid(room):
		return
	var spawn_pos := _get_spawn_position()
	var enemy: Node = scene.instantiate()
	## HP-Skalierung passiert zentral in EnemyBase._ready()
	## (enemy_data.max_health * enemy_hp_multiplier). Frueher stand hier ein
	## zweiter "hc.max_hp *= enemy_hp_multiplier"-Block — der war TOTER CODE
	## (lief vor add_child, wurde von set_max_hp ueberschrieben) und ein Footgun.
	if enemy is Node2D:
		(enemy as Node2D).position = spawn_pos
	room.add_child(enemy)
	if is_instance_valid(enemy) and enemy is Node2D:
		(enemy as Node2D).global_position = spawn_pos

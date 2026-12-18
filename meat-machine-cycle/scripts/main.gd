## Zentrale Run-Loop-Logik: Biom-Sequenz, Raum-Start, Enemy-Spawn, Upgrade-Angebot, Tod/Victory.
## Abhängigkeiten: DungeonGenerator, RoomManager, UpgradeManager, RunManager, GameManager, EventBus.
## Szene: scenes/main.tscn. Room als Child mit Player und RoomManager.
extends Node2D

const _FIRST_RUN_OVERLAY := preload("res://scripts/ui/first_run_overlay.gd")

const _EVENT_FONT_BODY := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const _EVENT_FONT_TITLE := preload("res://assets/fonts/orbitron_bold.woff2")
const _EVENT_CYAN := Color(0.051, 0.910, 0.961, 1.0)

var _event_pool: Array[Dictionary] = []

const ENEMY_SCENES: Dictionary = {
	# Bürohoelle (biome 0)
	"cubicle_drone":   preload("res://scenes/enemies/01_office/cubicle_drone.tscn"),
	"office_drone":    preload("res://scenes/enemies/01_office/office_drone.tscn"),
	"spam_bot":        preload("res://scenes/enemies/01_office/spam_bot.tscn"),
	"patch_tuesday":   preload("res://scenes/enemies/01_office/patch_tuesday.tscn"),
	"hr_tribunal":     preload("res://scenes/enemies/03_ceo/hr_tribunal.tscn"),
	# FleshTek (biome 4)
	"ft_umstrukturierung_gross":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_gross.tscn"),
	"ft_umstrukturierung_mittel": preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_mittel.tscn"),
	"ft_umstrukturierung_klein":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_klein.tscn"),
	"ft_debugger":                preload("res://scenes/enemies/05_fleshtek_lab/ft_debugger.tscn"),
	"ft_projektmanager":          preload("res://scenes/enemies/05_fleshtek_lab/ft_projektmanager.tscn"),
	"ft_biomasse_blob":           preload("res://scenes/enemies/05_fleshtek_lab/ft_biomasse_blob.tscn"),
	"ft_revisions_loop":          preload("res://scenes/enemies/05_fleshtek_lab/ft_revisions_loop.tscn"),
	# recycling (biome 5)
	"pl_ausgestossener": preload("res://scenes/enemies/06_recycling/pl_ausgestossener.tscn"),
	"pl_schrottsammler": preload("res://scenes/enemies/06_recycling/pl_schrottsammler.tscn"),
	"pl_flickmacher":    preload("res://scenes/enemies/06_recycling/pl_flickmacher.tscn"),
	# Der Server (biome 6)
	"ds_datenpaket":  preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn"),
	"ds_korrumpiert": preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn"),
	"ds_integritaet": preload("res://scenes/enemies/09_cloud/ds_integritaet.tscn"),
	"der_server_boss": preload("res://scenes/enemies/shared/der_server_boss.tscn"),
}


var _biome_rooms: Array[DungeonGenerator.RoomType] = []
var _current_room_index: int = 0
var _biome_index: int = 0
var _upgrade_manager: UpgradeManager
var _xp_manager: XPManager
var _run_time: float = 0.0
var _transitioning: bool = false


func _load_event_pool() -> void:
	const PATH := "res://data/event_pool.json"
	if not FileAccess.file_exists(PATH):
		push_error("[main] data/event_pool.json not found")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Array:
		push_error("[main] event_pool.json: root must be an array")
		return
	for i in parsed.size():
		var item = parsed[i]
		if not item is Dictionary:
			push_warning("[main] event_pool.json: entry[%d] is not an object — skipped" % i)
			continue
		var missing: Array = []
		if not item.has("title") or not item["title"] is String:
			missing.append("title")
		if not item.has("flavor") or not item["flavor"] is String:
			missing.append("flavor")
		if not item.has("choices") or not item["choices"] is Array:
			missing.append("choices")
		if missing.size() > 0:
			push_warning("[main] event_pool.json: entry[%d] missing fields %s — skipped" % [i, missing])
			continue
		var valid := true
		var choices: Array = item["choices"]
		for j in choices.size():
			var ch = choices[j]
			if not ch is Dictionary:
				push_warning("[main] event_pool.json: entry[%d].choices[%d] is not an object — skipped entry" % [i, j])
				valid = false
				break
			var ch_missing: Array = []
			if not ch.has("text") or not ch["text"] is String:
				ch_missing.append("text")
			if not ch.has("effects") or not ch["effects"] is Array:
				ch_missing.append("effects")
			if not ch.has("result") or not ch["result"] is String:
				ch_missing.append("result")
			if ch_missing.size() > 0:
				push_warning("[main] event_pool.json: entry[%d].choices[%d] missing fields %s — skipped entry" % [i, j, ch_missing])
				valid = false
				break
		if valid:
			_event_pool.append(item)

@onready var room: Node2D = $Room
@onready var player: CharacterBody2D = $Room/Player
@onready var room_manager: RoomManager = $Room/RoomManager
@onready var _hud: Node = get_node_or_null("UI/HUD")

func _process(delta: float) -> void:
	if _transitioning:
		return
	_run_time += delta
	if _hud and _hud.has_method("set_timer"):
		_hud.set_timer(_run_time)


func _ready() -> void:
	_load_event_pool()
	_setup_music()
	var is_arena_transition := RunManager != null and RunManager.is_arena_transition
	if RunManager and not is_arena_transition:
		## SWARM-ARCH-05: character_id von der Szenen-Ebene injizieren (bricht
		## den Autoload-Zyklus GameManager <-> RunManager).
		if GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		else:
			push_warning("Cannot start run: No character selected")
	if RunManager:
		var arena_scale := 1.0 + float(RunManager.arena_index) * 0.25
		var diff_mult := SettingsManager.get_difficulty_mult() if SettingsManager else 1.0
		RunManager.enemy_hp_multiplier = arena_scale * diff_mult * RunManager.enemy_hp_arena_factor * RunManager.BALANCE_ENEMY_THREAT_MULT
		# Schadensmodell wie WaveArenaMain: multiplikativ nur diff_mult, Biom-Haerte
		# additiv via biome_damage_bonus (Biom 1 = Index 0 = +0). Das alte multiplikative
		# Modell (~2.9x) machte Biom 1 haerter als alle folgenden Biome.
		RunManager.enemy_damage_multiplier = diff_mult
		RunManager.biome_damage_bonus = 0.0
		# PT-04: siehe wave_arena_main — der emit war ein No-op (XPManager existiert zu
		# diesem Zeitpunkt noch nicht). biome_xp_multiplier wird von add_xp() direkt gelesen.
		RunManager.biome_xp_multiplier = arena_scale
	if GameManager:
		if GameManager.game_mode != "endless" and GameManager.game_mode != "random":
			GameManager.game_mode = "campaign"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	_apply_character_data()
	_setup_upgrade_manager()
	_setup_xp_manager()
	ArenaBootstrap.setup_magnet(player)
	# Meta-Boni auch bei Arena-Transition anwenden (frischer Player = Basis-Stats),
	# und zwar VOR _restore_player_state(), damit die HP-Fraktion aufs erhöhte max_hp wirkt.
	if player is CharacterController and MetaProgression:
		MetaProgression.apply_meta_bonuses(player as CharacterController)
	if is_arena_transition:
		_restore_player_state()
	elif GameManager and GameManager.game_mode == "random":
		_apply_random_start_weapon()
	if RunManager:
		_biome_index = RunManager.selected_biome_index
	ArenaBootstrap.setup_camera(player, -100000, 100000, -100000, 100000)
	# First-Run Tutorial Overlay and start-upgrade: never show simultaneously
	var is_first_run := MetaProgression != null and MetaProgression.runs_completed == 0
	var has_start_upgrade := not is_arena_transition and (player is CharacterController) \
		and MetaProgression != null and MetaProgression.has_start_upgrade()
	if is_first_run:
		var fro: CanvasLayer = _FIRST_RUN_OVERLAY.new()
		add_child(fro)
		if has_start_upgrade:
			# Delay upgrade offer until FRO has faded out (tree_exiting fires on queue_free)
			fro.tree_exiting.connect(_offer_upgrade_choice, CONNECT_ONE_SHOT)
	elif has_start_upgrade:
		get_tree().create_timer(0.8).timeout.connect(_offer_upgrade_choice, CONNECT_ONE_SHOT)
	_biome_rooms = DungeonGenerator.generate_biome(_biome_index)
	# SEC-03: debug overrides only in debug builds — prevents production cheats.
	if OS.is_debug_build() and RunManager and (RunManager.debug_weapon_slots.size() > 0 or RunManager.debug_powerups.size() > 0):
		RunManager.apply_debug_overrides(player, _upgrade_manager)
	_start_room(_current_room_index)
	_setup_decorator()
	if EventBus:
		EventBus.player_died.connect(_on_player_died)
		EventBus.advance_room_requested.connect(_advance_to_next_room)
		EventBus.player_leveled_up.connect(_on_player_leveled_up)
		EventBus.weapon_chosen.connect(_on_weapon_chosen)
		EventBus.weapon_choice_recycled.connect(_offer_upgrade_choice)
		EventBus.npc_reroll_requested.connect(_offer_upgrade_choice)


func _exit_tree() -> void:
	if EventBus:
		if EventBus.player_died.is_connected(_on_player_died):
			EventBus.player_died.disconnect(_on_player_died)
		if EventBus.advance_room_requested.is_connected(_advance_to_next_room):
			EventBus.advance_room_requested.disconnect(_advance_to_next_room)
		if EventBus.player_leveled_up.is_connected(_on_player_leveled_up):
			EventBus.player_leveled_up.disconnect(_on_player_leveled_up)
		if EventBus.weapon_chosen.is_connected(_on_weapon_chosen):
			EventBus.weapon_chosen.disconnect(_on_weapon_chosen)
		if EventBus.weapon_choice_recycled.is_connected(_offer_upgrade_choice):
			EventBus.weapon_choice_recycled.disconnect(_offer_upgrade_choice)
		if EventBus.npc_reroll_requested.is_connected(_offer_upgrade_choice):
			EventBus.npc_reroll_requested.disconnect(_offer_upgrade_choice)
		if EventBus.upgrade_collected.is_connected(_on_secret_room_upgrade_collected):
			EventBus.upgrade_collected.disconnect(_on_secret_room_upgrade_collected)


func _setup_music() -> void:
	# R3-LOAD-01: Office-Biome-Tracks gezielt aus buero.tres laden (~6 statt 23 MP3 sync).
	# use_global_fallback() nur als Sicherheitsnetz, falls die Ressource fehlt.
	var bd = ResourceLoader.load("res://data/biome_dashboard/biomes/buero.tres")
	if bd and bd.get("arena_tracks") and not (bd.arena_tracks as Array).is_empty():
		MusicManager.arena_tracks = (bd.arena_tracks as Array).duplicate()
		if bd.get("boss_tracks") and not (bd.boss_tracks as Array).is_empty():
			MusicManager.boss_tracks = (bd.boss_tracks as Array).duplicate()
	else:
		MusicManager.use_global_fallback()
	MusicManager.play_arena()


func _setup_decorator() -> void:
	var old_deco := room.get_node_or_null("RoomDecorator")
	if old_deco:
		room.remove_child(old_deco)
		old_deco.queue_free()
	var deco := ArenaRoomDecorator.new()
	deco.name = "RoomDecorator"
	## Snack-Automat (unsliced1_v2_asset_09) → HEAL | Wasserspender (unsliced1_v2_asset_03) → XP
	deco.swap_special_drops = true
	## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig
	deco.asset_paths = [
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_01.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_02.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_04.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_05.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_06.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_07.png",
		"res://assets/biomes/01_office/decorations/buero_assets_01_obj_08.png",
		"res://assets/biomes/01_office/decorations/new_office_tileset_obj_04.png",
		"res://assets/biomes/01_office/decorations/new_office_tileset_obj_05.png",
		"res://assets/biomes/01_office/decorations/new_office_tileset_obj_06.png",
		"res://assets/biomes/01_office/decorations/new_office_tileset_obj_08.png",
		"res://assets/biomes/01_office/decorations/new_office_tileset_obj_09.png",
		"res://assets/biomes/01_office/decorations/potted_plant.png",
		"res://assets/biomes/01_office/decorations/unsliced1_rotated_v2_asset_15.png",
		"res://assets/biomes/01_office/decorations/unsliced1_v2_asset_05.png",
		"res://assets/biomes/01_office/decorations/unsliced1_v2_asset_06.png",
		"res://assets/biomes/01_office/decorations/unsliced1_v2_asset_10.png",
		"res://assets/biomes/01_office/decorations/unsliced1_v2_asset_11.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_03.png",
		"res://assets/biomes/01_office/destructibles/unsliced1_v2_asset_09.png",
	]
	## Schreibtisch-Cluster — nur im Büro
	deco.desk_asset_paths = [
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_01.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_02.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_03.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_04.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_05.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_06.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_07.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_08.png",
		"res://assets/biomes/01_office/decorations/schreibtische_sliced/schreibtische2_obj_09.png",
	]
	room.add_child(deco)


func _setup_upgrade_manager() -> void:
	_upgrade_manager = ArenaBootstrap.setup_upgrade_manager(self, player)


func _setup_xp_manager() -> void:
	_xp_manager = ArenaBootstrap.setup_xp_manager(self)


func _start_room(index: int) -> void:
	_current_room_index = index
	if RunManager:
		RunManager.current_room_index = index
	_clear_enemies()
	var room_type := _biome_rooms[index] if index < _biome_rooms.size() else DungeonGenerator.RoomType.COMBAT
	room_manager.setup_room(room_type)

	# CONNECT_ONE_SHOT: verhindert mehrfache Auslösung falls Signal mehrfach gefeuert wird
	if room_manager.room_cleared.is_connected(_on_room_cleared):
		room_manager.room_cleared.disconnect(_on_room_cleared)
	room_manager.room_cleared.connect(_on_room_cleared, CONNECT_ONE_SHOT)

	match room_type:
		DungeonGenerator.RoomType.COMBAT:
			_spawn_enemies_for_room(index)
		DungeonGenerator.RoomType.BOSS:
			_spawn_boss()
		DungeonGenerator.RoomType.SHOP:
			_show_shop()
		DungeonGenerator.RoomType.EVENT:
			_show_event()
		DungeonGenerator.RoomType.REST:
			_do_rest()
		DungeonGenerator.RoomType.SECRET:
			_show_secret_room()
		_:
			_spawn_enemies_for_room(index)

	if EventBus:
		EventBus.room_entered.emit(index, DungeonGenerator.get_room_type_name(room_type))


func _spawn_enemies_for_room(room_index: int) -> void:
	var config := DungeonGenerator.get_enemy_config(room_index, _biome_index)
	var base_count: int = config["count"]
	var player_level: int = _xp_manager.current_level if _xp_manager else 1
	var count: int = int(ceil(base_count * (1.0 + (player_level - 1) * 0.25)))
	var types: Array = config["types"]
	var hp_mult: float = config.get("hp_mult", 1.0)
	var spawns: Node = room.get_node_or_null("SpawnPoints")
	var spawn_positions: Array[Vector2] = []

	if spawns:
		for c: Node in spawns.get_children():
			if c is Marker2D:
				spawn_positions.append((c as Marker2D).global_position)

	# Fallback-Position wenn keine SpawnPoints — Debug: SpawnPoints hinzufügen für echte Räume
	if types.is_empty() or not is_instance_valid(room):
		push_warning("[main] Empty enemy type list for room in biome — auto-completing room")
		if is_instance_valid(room_manager):
			room_manager.complete_room()
		return

	var spawned: int = 0
	for i in range(count):
		var type_name: String = types.pick_random()
		var scene: PackedScene = ENEMY_SCENES.get(type_name)
		if not scene:
			push_warning("[main] Enemy type '%s' fehlt in ENEMY_SCENES — Spawn uebersprungen" % type_name)
			continue
		var enemy: Node = scene.instantiate()
		room.add_child(enemy)
		if hp_mult != 1.0:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.set_max_hp(hc.max_hp * hp_mult, true)
		# Leichte Streuung um Spawnpunkt — verhindert Überlappung bei gleichem Index
		if spawn_positions.size() > 0:
			var base_pos: Vector2 = spawn_positions[i % spawn_positions.size()]
			enemy.global_position = base_pos + Vector2(randf_range(-40, 40), randf_range(-40, 40))
		else:
			enemy.global_position = Vector2(randf_range(100, 500), randf_range(100, 400))
		spawned += 1

	if is_instance_valid(room_manager):
		if spawned == 0:
			room_manager.complete_room()
		else:
			room_manager.set_enemy_count(spawned)


func _spawn_boss() -> void:
	var boss_key: String
	match _biome_index:
		5: boss_key = "hr_tribunal"
		6: boss_key = "der_server_boss"
		_: boss_key = "hr_tribunal"
	var boss_scene: PackedScene = ENEMY_SCENES.get(boss_key)
	if not boss_scene or not is_instance_valid(room):
		printerr("Boss Scene nicht gefunden: ", boss_key)
		if is_instance_valid(room_manager):
			room_manager.complete_room()
		return
	var boss: Node = boss_scene.instantiate()
	if boss is DerServerBoss:
		(boss as DerServerBoss).arena_top_y    = 0.0
		(boss as DerServerBoss).arena_bottom_y = 400.0
	room.add_child(boss)
	var spawns: Node = room.get_node_or_null("SpawnPoints")
	if spawns and spawns.get_child_count() > 0:
		var spawn_point: Marker2D = spawns.get_child(0) as Marker2D
		if spawn_point:
			boss.global_position = spawn_point.global_position
	else:
		boss.global_position = Vector2(320, 150)
	if is_instance_valid(room_manager):
		room_manager.set_enemy_count(1)


func _clear_enemies() -> void:
	for enemy: Node in EnemyQueryCache.get_enemies():
		if is_instance_valid(enemy):
			enemy.queue_free()
	var tree := get_tree()
	if tree:
		for boss in tree.get_nodes_in_group("boss"):
			if is_instance_valid(boss):
				boss.queue_free()
	if is_instance_valid(room):
		for child in room.get_children():
			if is_instance_valid(child) and child is NpcBase:
				child.queue_free()
	EnemyQueryCache.invalidate()


func _on_room_cleared() -> void:
	if _transitioning or not is_inside_tree():
		return
	# Lineare Biom-Progression: Raum-Typ aus den vorgenerierten Biom-Raeumen.
	var room_type: DungeonGenerator.RoomType = _biome_rooms[_current_room_index] if _current_room_index < _biome_rooms.size() else DungeonGenerator.RoomType.COMBAT

	# SWARM-Followup: bosses_killed zaehlt zentral RunManager._on_boss_died (EventBus.boss_died) —
	# der fruehere room_type==BOSS-Inkrement hier wuerde Biom-1-Bosse doppelt zaehlen.

	if RunManager:
		RunManager.advance_to_next_room()

	# Letzter Raum (Boss) abgeschlossen -> Biom fertig.
	if _current_room_index >= _biome_rooms.size() - 1:
		_on_biome_complete()
		return

	# Nach Combat/Elite/Boss-Räumen Upgrade anbieten; Rest/Shop/Event → direkt weiter
	var is_combat_type := room_type == DungeonGenerator.RoomType.COMBAT \
		or room_type == DungeonGenerator.RoomType.BOSS \
		or room_type == DungeonGenerator.RoomType.ELITE
	if is_combat_type:
		_offer_upgrade_choice()
	elif room_type == DungeonGenerator.RoomType.SECRET:
		pass  # upgrade_selection_controller fires advance_room_requested after pick
	else:
		_advance_to_next_room()


func _offer_upgrade_choice() -> void:
	if _transitioning or not is_inside_tree():
		return
	if EventBus:
		var choices: Array[Resource] = _generate_upgrade_choices()
		if choices.is_empty():
			return
		EventBus.upgrade_choice_offered.emit(choices)


func _generate_upgrade_choices() -> Array[Resource]:
	if _upgrade_manager:
		var choices := _upgrade_manager.generate_choices(3)
		var result: Array[Resource] = []
		for c in choices:
			result.append(c)
		return result
	return []


func _advance_to_next_room() -> void:
	if _transitioning or not is_inside_tree():
		return
	# Mid-combat Level-Up / Start-Upgrade / NPC-Reroll emittieren ebenfalls advance_room_requested —
	# nur weiterrücken, wenn der aktuelle Raum tatsächlich abgeschlossen ist.
	if is_instance_valid(room_manager) and not room_manager.is_cleared():
		return
	_current_room_index += 1
	if _current_room_index < _biome_rooms.size():
		call_deferred("_start_room", _current_room_index)


## 4 Bioms = Arena-Ende. In Endlosmodus: Wave++ und neu starten. Sonst: Inter-Arena oder Final-Victory.
func _on_biome_complete() -> void:
	_biome_index += 1
	if _biome_index >= 4:
		if RunManager:
			RunManager.biomes_completed += 1
		if GameManager and GameManager.game_mode == "endless":
			# Endlosmodus: neue Welle, zurueck zu Biom 0, Schwierigkeit steigt pro Zyklus
			if RunManager:
				RunManager.endless_waves_survived += 1
				RunManager.enemy_hp_multiplier *= 1.25
			_biome_index = 0
			_current_room_index = 0
			_biome_rooms = DungeonGenerator.generate_biome(_biome_index)
			_heal_player_partial()
			call_deferred("_start_room", 0)
			return
		if RunManager and not RunManager.is_final_arena():
			_on_arena_complete()
		else:
			_on_victory()
		return
	_current_room_index = 0
	_biome_rooms = DungeonGenerator.generate_biome(_biome_index)
	_heal_player_partial()
	call_deferred("_start_room", 0)


func _on_arena_complete() -> void:
	if _transitioning:
		return
	_transitioning = true
	if RunManager:
		RunManager.save_player_state(player)
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
	if MetaProgression and RunManager:
		var next_biome := mini(RunManager.arena_index + 1, RunManager.FINAL_ARENA_INDEX)
		if next_biome > MetaProgression.max_unlocked_biome:
			MetaProgression.max_unlocked_biome = next_biome
			MetaProgression.save_progression()
	if GameManager:
		GameManager.set_state(GameManager.GameState.BETWEEN_ARENAS)
	if RunManager:
		RunManager.complete_arena()
	elif EventBus:
		EventBus.arena_complete.emit(0)
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(2.0, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")


func _apply_character_data() -> void:
	var char_data: CharacterData = GameManager.selected_character if GameManager else null
	player = ArenaBootstrap.apply_character_data(room, player, char_data)


func _restore_player_state() -> void:
	ArenaBootstrap.restore_player_state(player, _upgrade_manager, _xp_manager)


func _apply_random_start_weapon() -> void:
	ArenaBootstrap.apply_random_start_weapon(player)


func _heal_player_partial() -> void:
	if is_instance_valid(player) and player.has_method("heal"):
		var max_hp: float = 100.0
		if player is CharacterController and (player as CharacterController).stats:
			max_hp = (player as CharacterController).stats.max_hp
		player.heal(max_hp * 0.25)


func _build_modal_layer() -> Dictionary:
	var layer := CanvasLayer.new()
	layer.layer = 10
	add_child(layer)

	var overlay := ColorRect.new()
	overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.0, 0.0, 0.0, 0.70)
	layer.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.04, 0.04, 0.10, 0.95)
	panel_style.border_color = _EVENT_CYAN
	panel_style.set_border_width_all(1)
	panel_style.set_corner_radius_all(6)
	panel_style.content_margin_left = 28
	panel_style.content_margin_right = 28
	panel_style.content_margin_top = 22
	panel_style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	panel.add_child(vbox)
	return {"layer": layer, "vbox": vbox}


func _create_modal_button(btn_text: String, tone: int = 0) -> Button:
	# tone: -1 = negative (red), 0 = neutral, +1 = positive (green)
	var btn := Button.new()
	btn.text = btn_text
	btn.add_theme_font_override("font", _EVENT_FONT_BODY)
	btn.add_theme_font_size_override("font_size", 12)
	var font_col: Color
	if tone < 0:
		font_col = Color(0.95, 0.30, 0.30)
	elif tone > 0:
		font_col = Color(0.35, 0.90, 0.45)
	else:
		font_col = Color(0.85, 0.85, 0.95)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", _EVENT_CYAN)
	var btn_n := StyleBoxFlat.new()
	btn_n.bg_color = Color(0.04, 0.04, 0.12, 0.85)
	btn_n.border_color = Color(0.18, 0.18, 0.30)
	btn_n.set_border_width_all(1)
	btn_n.set_corner_radius_all(4)
	btn_n.content_margin_left = 12
	btn_n.content_margin_right = 12
	btn_n.content_margin_top = 8
	btn_n.content_margin_bottom = 8
	btn.add_theme_stylebox_override("normal", btn_n)
	var btn_h := btn_n.duplicate() as StyleBoxFlat
	btn_h.border_color = _EVENT_CYAN
	btn_h.shadow_color = Color(_EVENT_CYAN.r, _EVENT_CYAN.g, _EVENT_CYAN.b, 0.4)
	btn_h.shadow_size = 5
	btn.add_theme_stylebox_override("hover", btn_h)
	return btn


func _add_modal_title(vbox: VBoxContainer, title_text: String) -> void:
	var title_lbl := Label.new()
	title_lbl.text = "// " + title_text.to_lower()
	title_lbl.add_theme_font_override("font", _EVENT_FONT_TITLE)
	title_lbl.add_theme_font_size_override("font_size", 14)
	title_lbl.add_theme_color_override("font_color", _EVENT_CYAN)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title_lbl)

	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color(_EVENT_CYAN.r, _EVENT_CYAN.g, _EVENT_CYAN.b, 0.25))
	vbox.add_child(sep)


func _show_shop() -> void:
	var modal = _build_modal_layer()
	var layer = modal["layer"]
	var vbox = modal["vbox"]

	_add_modal_title(vbox, "schwarzmarkt")

	var flavor_lbl := Label.new()
	flavor_lbl.text = "// shop befindet sich im aufbau.\nwaren werden angeliefert."
	flavor_lbl.add_theme_font_override("font", _EVENT_FONT_BODY)
	flavor_lbl.add_theme_font_size_override("font_size", 12)
	flavor_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.85))
	flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	flavor_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(flavor_lbl)

	var btn = _create_modal_button("weiter")
	vbox.add_child(btn)
	btn.pressed.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
		if is_instance_valid(room_manager):
			room_manager.complete_room()
	)


func _show_event() -> void:
	if _event_pool.is_empty():
		push_warning("[main] _show_event: event pool is empty, auto-completing room")
		if is_instance_valid(room_manager):
			room_manager.complete_room()
		return
	var event: Dictionary = _event_pool[randi() % _event_pool.size()]

	var required_keys: Array[String] = ["title", "flavor", "choices"]
	for key: String in required_keys:
		if not event.has(key):
			push_warning("[main] _show_event: event missing key '%s', skipping" % key)
			if is_instance_valid(room_manager):
				room_manager.complete_room()
			return
	if not (event["choices"] is Array):
		push_warning("[main] _show_event: event 'choices' is not an Array, skipping")
		if is_instance_valid(room_manager):
			room_manager.complete_room()
		return

	var modal = _build_modal_layer()
	var layer = modal["layer"]
	var vbox = modal["vbox"]
	vbox.add_theme_constant_override("separation", 10)

	_add_modal_title(vbox, str(event["title"]))

	var flavor_lbl := Label.new()
	flavor_lbl.text = str(event["flavor"])
	flavor_lbl.add_theme_font_override("font", _EVENT_FONT_BODY)
	flavor_lbl.add_theme_font_size_override("font_size", 12)
	flavor_lbl.add_theme_color_override("font_color", Color(0.75, 0.75, 0.85))
	flavor_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	vbox.add_child(flavor_lbl)

	var result_lbl := Label.new()
	result_lbl.add_theme_font_override("font", _EVENT_FONT_BODY)
	result_lbl.add_theme_font_size_override("font_size", 11)
	result_lbl.add_theme_color_override("font_color", Color(0.55, 0.90, 0.55))
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD
	result_lbl.visible = false

	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 6)
	vbox.add_child(btn_box)
	vbox.add_child(result_lbl)

	for choice: Dictionary in (event["choices"] as Array):
		if not (choice is Dictionary) or not choice.has("text"):
			continue
		var _has_neg := false
		var _has_pos := false
		for _eff: Dictionary in (choice.get("effects", []) as Array):
			var amt: float = _eff.get("amount", 0.0)
			if amt < 0.0:
				_has_neg = true
			elif amt > 0.0:
				_has_pos = true
		var _tone := 0
		if _has_neg and not _has_pos:
			_tone = -1
		elif _has_pos and not _has_neg:
			_tone = 1

		var btn = _create_modal_button(str(choice["text"]), _tone)
		btn_box.add_child(btn)
		btn.pressed.connect(_on_event_choice.bind(layer, btn_box, result_lbl, choice))


func _on_event_choice(layer: CanvasLayer, btn_box: VBoxContainer, result_lbl: Label, choice: Dictionary) -> void:
	if not is_instance_valid(btn_box) or not btn_box.visible:
		return
	btn_box.visible = false
	_apply_event_effects(choice.get("effects", []))
	if is_instance_valid(result_lbl):
		result_lbl.text = str(choice.get("result", "// erledigt."))
		result_lbl.visible = true
	var tree := get_tree()
	if not is_inside_tree() or not tree:
		return
	await tree.create_timer(1.8).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if is_instance_valid(layer):
		layer.queue_free()
	if is_instance_valid(room_manager):
		room_manager.complete_room()


func _apply_event_effects(effects: Array) -> void:
	for fx in effects:
		if not (fx is Dictionary):
			continue
		match str(fx.get("type", "")):
			"scrap":
				if EventBus:
					EventBus.scrap_gained.emit(int(fx.get("amount", 0)))
			"hp_frac":
				if not is_instance_valid(player) or not (player is CharacterController):
					continue
				var cc := player as CharacterController
				var max_hp: float = cc.stats.max_hp if cc.stats else 100.0
				var delta_hp: float = float(fx.get("amount", 0.0)) * max_hp
				if delta_hp >= 0.0:
					cc.heal(delta_hp)
				else:
					cc.take_damage(-delta_hp)


func _do_rest() -> void:
	_heal_player_partial()
	_spawn_safe_zone_npcs()
	_show_rest_exit_button()


func _show_rest_exit_button() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 9
	add_child(layer)

	var anchor := Control.new()
	anchor.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	anchor.offset_left = -200.0
	anchor.offset_top = -60.0
	anchor.offset_right = -16.0
	anchor.offset_bottom = -16.0
	layer.add_child(anchor)

	var btn = _create_modal_button("ausgang")
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	anchor.add_child(btn)
	btn.pressed.connect(func() -> void:
		if is_instance_valid(layer):
			layer.queue_free()
		if is_instance_valid(room_manager):
			room_manager.complete_room()
	)


func _show_secret_room() -> void:
	if EventBus:
		EventBus.secret_room_entered.emit()
	# Einmaliges Upgrade als Belohnung
	var choices: Array[Resource] = _generate_upgrade_choices()
	if EventBus and not choices.is_empty():
		if not EventBus.upgrade_collected.is_connected(_on_secret_room_upgrade_collected):
			EventBus.upgrade_collected.connect(_on_secret_room_upgrade_collected, CONNECT_ONE_SHOT)
		EventBus.upgrade_choice_offered.emit(choices)
	elif is_instance_valid(room_manager):
		room_manager.complete_room()


func _on_secret_room_upgrade_collected(_data: Resource) -> void:
	if is_instance_valid(room_manager):
		room_manager.complete_room()


func _spawn_safe_zone_npcs() -> void:
	if not is_instance_valid(room):
		return
	# Waehle 1-2 zufaellige NPC-Typen VOR dem Instanziieren (sonst leaken ungenutzte NpcBase-Nodes!)
	var npc_classes: Array = [HannaNpc, PapierloserNpc, KioskNpc]
	npc_classes.shuffle()
	var count: int = 1 + randi() % 2  # 1 oder 2 NPCs
	var base_pos: Vector2 = player.global_position if is_instance_valid(player) else Vector2(300, 200)
	var offsets: Array[Vector2] = [Vector2(-120, 60), Vector2(120, 60)]

	for i in range(mini(count, npc_classes.size())):
		var npc: NpcBase = npc_classes[i].new()
		npc.global_position = base_pos + offsets[i]
		room.add_child(npc)


## Kurze Verzögerung vor Death-Screen — Spieler soll Tod kurz sehen
func _on_player_died() -> void:
	if _transitioning:
		return
	_transitioning = true
	if GameManager:
		GameManager.set_state(GameManager.GameState.DEAD)
	if _upgrade_manager:
		_upgrade_manager.cleanup_effects()
	if RunManager:
		RunManager.is_victory = false
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
		RunManager.end_run()
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(1.5, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_show_death_screen()


func _show_death_screen() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/death_screen.tscn")


func _on_victory() -> void:
	if _transitioning:
		return
	_transitioning = true
	if GameManager:
		GameManager.set_state(GameManager.GameState.VICTORY)
	if RunManager and RunManager.is_final_arena() and _upgrade_manager:
		_upgrade_manager.cleanup_effects()
	if RunManager:
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
		RunManager.save_player_state(player)
		if RunManager.is_final_arena():
			RunManager.is_victory = true
			RunManager.end_run()
		else:
			RunManager.is_victory = false
			RunManager.complete_arena()
	if MetaProgression and RunManager:
		var next_biome := mini(RunManager.arena_index + 1, RunManager.FINAL_ARENA_INDEX)
		if next_biome > MetaProgression.max_unlocked_biome:
			MetaProgression.max_unlocked_biome = next_biome
			MetaProgression.save_progression()
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(2.0, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	_show_victory_screen()


func _show_victory_screen() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")


func _on_player_leveled_up(new_level: int) -> void:
	if _transitioning or not is_inside_tree():
		return
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager if is_instance_valid(player) else null
	var weapon_count := wm.get_weapon_count() if wm else 0
	var want_weapon := RunManager.should_offer_weapon(new_level, weapon_count) if RunManager else (new_level % 5 == 0 and weapon_count < WeaponManager.MAX_WEAPONS)
	if want_weapon:
		if not _can_offer_weapon_choice():
			_offer_upgrade_choice()
		else:
			_offer_weapon_choice()
	else:
		_offer_upgrade_choice()


func _offer_weapon_choice() -> void:
	if _transitioning or not is_inside_tree():
		return
	if not is_instance_valid(player) or not _can_offer_weapon_choice():
		_offer_upgrade_choice()
		return
	var owned := _get_owned_weapon_ids()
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
		_offer_upgrade_choice()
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


func _get_owned_weapon_ids() -> Array[StringName]:
	if not is_instance_valid(player):
		return []
	var wm := player.get_node_or_null("WeaponManager") as WeaponManager
	if not wm:
		return []
	return wm.get_weapon_ids()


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


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		if GameManager:
			if GameManager.is_paused:
				GameManager.resume_game()
			elif not GameManager.has_blocking_modal():
				GameManager.pause_game()

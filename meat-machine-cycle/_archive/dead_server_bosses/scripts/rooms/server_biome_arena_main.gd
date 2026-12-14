## server_biome_arena_main.gd
## Der Server-Schlauch -- Biom 02 Arena.
## Phase 1: 180s Wave-Run mit DS-Gegnern (Datenpaket, Korrumpiert, Integritaet).
## Phase 2: Mainframe-Cluster — synchronisiertes 3-Rack-Burst-Muster, 3 Phasen.

extends WaveArenaMain

## Wellenphase endet nach 180s, dann Boss-Spawn
const WAVE_PHASE_DURATION: float = 180.0
## _get_wave_duration() auf "unendlich" setzen — letzter Boss-Kill beendet die Arena
const WAVE_DURATION: float = 9999.0

const ENEMY_SCENES: Dictionary = {
	"ds_datenpaket":  preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn"),
	"ds_korrumpiert": preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn"),
	"ds_integritaet": preload("res://scenes/enemies/09_cloud/ds_integritaet.tscn"),
}

const _KUEHL_SCENE     := preload("res://scenes/enemies/02_server_room/server_kuehl_boss.tscn")
const _REDUNDANZ_SCENE := preload("res://scenes/enemies/02_server_room/server_redundanz_boss.tscn")
const _RELAIS_SCENE    := preload("res://scenes/enemies/02_server_room/server_relais_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 420.0
const SPAWN_DISTANCE_MAX: float = 620.0
const MAX_ENEMIES: int = 60

var _boss_spawned: bool = false
var _bosses_alive: int  = 0


func _ready() -> void:
	_apply_biome_data(&"server_biome")
	super._ready()


func _get_wave_duration() -> float:
	return WAVE_DURATION

func _get_spawn_interval_start() -> float:
	return 0.63

func _get_spawn_interval_min() -> float:
	return 0.19

func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _get_max_enemies() -> int:
	return MAX_ENEMIES

## WaveArenaMain._setup_music() würde use_global_fallback() aufrufen und die
## via _apply_biome_data() gesetzten Tracks überschreiben. Override verhindert das.
func _setup_music() -> void:
	MusicManager.play_arena()

func _create_floor() -> Node2D:
	return ServerBiomeFloor.new()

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
		"res://assets/biomes/02_server_room/decorations/sr_server_rack.png",
		"res://assets/biomes/02_server_room/decorations/sr_cooling_unit.png",
		"res://assets/biomes/02_server_room/decorations/sr_broken_hdd.png",
		"res://assets/biomes/02_server_room/decorations/sr_crt_monitor.png",
		"res://assets/biomes/02_server_room/decorations/sr_power_box.png",
		"res://assets/biomes/02_server_room/decorations/sr_floor_hatch.png",
		"res://assets/biomes/02_server_room/decorations/sr_tool_cart.png",
		"res://assets/biomes/02_server_room/decorations/sr_robo_arm_crate.png",
		"res://assets/biomes/02_server_room/decorations/sr_tape_drive.png",
		"res://assets/biomes/02_server_room/decorations/sr_uptime_sign.png",
		"res://assets/biomes/02_server_room/decorations/sr_coffee_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_firewall.png",
		"res://assets/biomes/02_server_room/decorations/sr_dead_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_cloud_server.png",
		"res://assets/biomes/02_server_room/decorations/sr_mushroom_board.png",
		"res://assets/biomes/02_server_room/decorations/sr_ups_9000.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/02_server_room/destructibles/buero_object_hdd.png",
		"res://assets/biomes/02_server_room/destructibles/unsliced1_v2_asset_09.png",
	]
	## HDD → HEALTH-Drop, unsliced1_v2_asset_09 → XP-Drop
	deco.water_dispenser_files = PackedStringArray(["buero_object_hdd"])
	deco.snack_machine_files   = PackedStringArray(["unsliced1_v2_asset_09"])
	deco.target_world_size   = 72.0
	deco.decoration_density  = 0.9
	deco.spawn_radius        = 1400.0
	return deco


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_7_NAME"),
		Loc.t("BIOME_7_SUBTITLE"),
		Color(0.0, 0.90, 1.0)
	)


func _get_next_boss_time() -> float:
	return WAVE_PHASE_DURATION if not _boss_spawned else -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active or _boss_spawned:
		return
	if _wave_timer >= WAVE_PHASE_DURATION:
		_spawn_trinity()


func _spawn_trinity() -> void:
	_boss_spawned = true
	_bosses_alive = 3
	MusicManager.play_boss()

	var center: Vector2 = player.global_position if player else Vector2.ZERO
	const TRINITY_DIST := 280.0
	var scenes := [_KUEHL_SCENE, _REDUNDANZ_SCENE, _RELAIS_SCENE]
	var bosses: Array[Node] = []

	for i in 3:
		var angle := (TAU / 3.0) * float(i)
		var boss: Node = scenes[i].instantiate()
		room.add_child(boss)
		boss.global_position = center + Vector2(cos(angle), sin(angle)) * TRINITY_DIST
		if boss.has_node("HealthComponent"):
			var hc := boss.get_node("HealthComponent") as HealthComponent
			if hc:
				hc.died.connect(_on_single_boss_died)
		bosses.append(boss)

	## bosses[0]=Kuehl, bosses[1]=Redundanz, bosses[2]=Relais
	## Relais bekommt Revive-Shield; Redundanz kennt sein Ziel
	if bosses[2] is ServerRelaisBoss:
		(bosses[2] as ServerRelaisBoss).revive_shield = true
	if bosses[1] is ServerRedundanzBoss:
		(bosses[1] as ServerRedundanzBoss).revive_target = bosses[2]

	_show_boss_label("MAINFRAME-CLUSTER — ONLINE")


func _on_single_boss_died() -> void:
	_bosses_alive = maxi(_bosses_alive - 1, 0)
	if RunManager:
		RunManager.bosses_killed += 1

	if _bosses_alive > 0:
		return

	_wave_active = false
	if RunManager:
		RunManager.save_player_state(player)
	if MetaProgression and RunManager:
		var next_biome := RunManager.arena_index + 1
		if next_biome > MetaProgression.max_unlocked_biome:
			MetaProgression.max_unlocked_biome = next_biome
			MetaProgression.save_progression()
	if GameManager:
		GameManager.set_state(GameManager.GameState.VICTORY)
	if RunManager:
		RunManager.is_victory = true
		if RunManager.is_final_arena():
			RunManager.end_run()
		else:
			RunManager.complete_arena()
	await get_tree().create_timer(2.5).timeout
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/ui/victory_screen.tscn")


func _show_boss_label(text: String) -> void:
	var font: FontFile = _ARENA_FONT
	var label := Label.new()
	label.text = text
	if font:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(0.0, 0.90, 1.0))
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.anchors_preset = Control.PRESET_CENTER_TOP
	label.position = Vector2(-300.0, 55.0)
	label.custom_minimum_size = Vector2(600.0, 0.0)
	if hud_layer:
		hud_layer.add_child(label)
	else:
		add_child(label)
	label.scale = Vector2(0.5, 0.5)
	## Tween an Label binden — beim Freeing des Labels wird der Tween automatisch gekillt,
	## Callback feuert nie auf freigegebener Capture.
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(3.5)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func _on_wave_complete() -> void:
	pass


func _spawn_enemy(_progress: float) -> void:
	if _boss_spawned:
		return
	if EnemyQueryCache.get_enemies().size() >= MAX_ENEMIES:
		return
	var types: Array[String] = ["ds_datenpaket", "ds_korrumpiert"]
	if _wave_timer > 45.0:
		types.append("ds_integritaet")
	if _wave_timer > 90.0:
		types.append("ds_integritaet")
	if _wave_timer > 120.0:
		types.append("ds_datenpaket")

	var type_name: String = types[randi() % types.size()]
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		return
	var enemy: Node = scene.instantiate()
	if RunManager and RunManager.enemy_hp_multiplier != 1.0:
		var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.max_hp *= RunManager.enemy_hp_multiplier
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()


func _get_spawn_position() -> Vector2:
	if not player:
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist

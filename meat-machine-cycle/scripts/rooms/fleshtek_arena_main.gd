## fleshtek_arena_main.gd
## FleshTek Labors -- Biom 05 Arena.
## 3 sequenzielle Boss-Wellen, alle wave_timer-getrieben (HUD-Countdown bleibt sichtbar):
##   Welle 1 (BETRIEBSRAT_SPAWN_TIME): Der Betriebsrat (Single-Sprite Boss)
##   Welle 2: Chief Wellbeing Officer (BOSS_COOLDOWN nach Betriebsrat-Tod)
##   Welle 3: Agile Transformation (BOSS_COOLDOWN nach CWO-Tod)
extends WaveArenaMain

const WAVE_DURATION: float = 9999.0
const BETRIEBSRAT_SPAWN_TIME: float = 180.0
const BOSS_COOLDOWN: float = 120.0  ## 2 Minuten Pause zwischen Bosses

const ENEMY_SCENES: Dictionary = {
	"ft_debugger":                preload("res://scenes/enemies/05_fleshtek_lab/ft_debugger.tscn"),
	"ft_projektmanager":          preload("res://scenes/enemies/05_fleshtek_lab/ft_projektmanager.tscn"),
	"ft_biomasse_blob":           preload("res://scenes/enemies/05_fleshtek_lab/ft_biomasse_blob.tscn"),
	"ft_revisions_loop":          preload("res://scenes/enemies/05_fleshtek_lab/ft_revisions_loop.tscn"),
	"ft_autonomer_arm":           preload("res://scenes/enemies/05_fleshtek_lab/ft_autonomer_arm.tscn"),
	"hopper_zecke":               preload("res://scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn"),
	"ft_umstrukturierung_klein":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_klein.tscn"),
	"ft_umstrukturierung_mittel": preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_mittel.tscn"),
	"ft_umstrukturierung_gross":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_gross.tscn"),
	## Bosse — von den _spawn_*_coop-Varianten ueber _coop_spawn_boss/_instantiate_synced_boss
	## aufgeloest (Lookup via _get_enemy_scenes). Im SP referenzieren die _spawn_*-Methoden die
	## _*_SCENE-Konstanten direkt; der Trash-Spawn-Pool (_spawn_enemy) baut seinen types-Array
	## explizit und zieht NIE aus diesen Keys → Bosse spawnen nie als Trash.
	"der_betriebsrat_boss":          preload("res://scenes/enemies/05_fleshtek_lab/der_betriebsrat_boss.tscn"),
	"chief_wellbeing_officer_boss":  preload("res://scenes/enemies/05_fleshtek_lab/chief_wellbeing_officer_boss.tscn"),
	"agile_transformation_boss":     preload("res://scenes/enemies/05_fleshtek_lab/agile_transformation_boss.tscn"),
}

const _BETRIEBSRAT_SCENE := preload("res://scenes/enemies/05_fleshtek_lab/der_betriebsrat_boss.tscn")
const _CWO_SCENE := preload("res://scenes/enemies/05_fleshtek_lab/chief_wellbeing_officer_boss.tscn")
const _AGILE_SCENE := preload("res://scenes/enemies/05_fleshtek_lab/agile_transformation_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 600.0
const MAX_ENEMIES: int = 75

var _fleshtek_floor: FleshTekLabFloor = null
var _boss_wave: int = 0  ## 0=none, 1=betriebsrat, 2=cwo, 3=agile
var _next_boss_spawn_time: float = BETRIEBSRAT_SPAWN_TIME  ## wave_timer-Zeitpunkt; -1.0 = Boss aktiv (kein Countdown)


func _ready() -> void:
	_apply_biome_data(&"fleshtek")
	super._ready()


## Endless arena — keine Korridorwände, Kamera frei in alle Richtungen.
func _get_wall_top_y() -> float:
	return -100000.0

func _get_wall_bottom_y() -> float:
	return 100000.0

func _setup_walls() -> void:
	pass

func _get_wave_duration() -> float:
	return WAVE_DURATION

func _get_spawn_interval_start() -> float:
	return 2.0

func _get_spawn_interval_min() -> float:
	return 0.6

func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _get_max_enemies() -> int:
	return MAX_ENEMIES

func _create_floor() -> Node2D:
	_fleshtek_floor = FleshTekLabFloor.new()
	return _fleshtek_floor


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	deco.asset_paths = [
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_surgery_table.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_centrifuge.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_robot_arm.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_cryo_chamber.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_microscope_station.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_server_tower.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_instrument_tray.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_eyeball_tank.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_microscope.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_pod.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_server.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_robot_arm.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_slime_whiteboard.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_centrifuge.png",
		"res://assets/biomes/05_fleshtek_lab/decorations/decoration_lab_flesh_instrument_tray.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/05_fleshtek_lab/destructibles/fleshtek_objects_01_obj_04.png",
		"res://assets/biomes/05_fleshtek_lab/destructibles/fleshtek_objects_01_obj_09.png",
		"res://assets/biomes/05_fleshtek_lab/destructibles/decoration_lab_bio_tank.png",
		"res://assets/biomes/05_fleshtek_lab/destructibles/decoration_lab_dna_hologram.png",
	]
	deco.water_dispenser_files = PackedStringArray(["fleshtek_objects_01_obj_04", "decoration_lab_bio_tank"])
	deco.snack_machine_files   = PackedStringArray(["fleshtek_objects_01_obj_09", "decoration_lab_dna_hologram"])
	deco.target_world_size   = 90.0
	deco.spawn_radius        = 1400.0
	deco.tile_size           = 200.0
	deco.decoration_density  = 1.0
	return deco


func _on_wave_complete() -> void:
	pass


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_10_NAME"),
		Loc.t("BIOME_10_SUBTITLE"),
		Color(0.1, 0.9, 0.45)
	)


func _get_next_boss_time() -> float:
	return _next_boss_spawn_time


func _process(delta: float) -> void:
	super._process(delta)
	if _wave_timer > 0.0:
		var corr := minf(_wave_timer / 540.0, 1.0)
		if is_instance_valid(_fleshtek_floor):
			_fleshtek_floor.set_corruption(corr)
		if is_instance_valid(_wrap_renderer):
			_wrap_renderer.set_corruption(corr)
	if not _wave_active:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer Bosse.
	# Der gesamte Boss-Sequenz-State (_boss_wave, _next_boss_spawn_time, _on_boss_died) ist
	# host-autoritativ; Clients erhalten die Bosse via _rpc_spawn_boss. Im SP nie aktiv.
	# Floor-Korruption oben bleibt all-Peer (rein visuell).
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _next_boss_spawn_time >= 0.0 and _wave_timer >= _next_boss_spawn_time:
		_advance_boss_wave()


func _advance_boss_wave() -> void:
	## Spawnt den nächsten Boss in der Sequenz; setzt _next_boss_spawn_time nur bei Erfolg auf -1.
	var spawned := false
	match _boss_wave:
		0:
			spawned = _spawn_betriebsrat()
		1:
			spawned = _spawn_cwo()
		2:
			spawned = _spawn_agile_transformation()
	if spawned:
		_next_boss_spawn_time = -1.0


func _connect_boss_died() -> void:
	if EventBus == null:
		return
	if EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	EventBus.boss_died.connect(_on_boss_died, CONNECT_ONE_SHOT)


func _spawn_betriebsrat() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_betriebsrat_coop()
	if not _BETRIEBSRAT_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _BETRIEBSRAT_SCENE.instantiate()
	if not boss:
		return false
	_boss_wave = 1
	MusicManager.play_boss()
	_connect_boss_died()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_show_boss_label(Loc.t("BOSS_BANNER_FT_BETRIEBSRAT") if Loc else "DER BETRIEBSRAT — TAGESORDNUNG")
	return true


## Phase 2: Koop-Variante von _spawn_betriebsrat. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Sequenz-State/Musik/Tod-Connect/Label
## bleiben host-seitig (Clients zaehlen keine Bosse → host-autoritative Sequenz/Victory).
## Tod laeuft wie im SP ueber EventBus.boss_died → _on_boss_died (host-seitig via _connect_boss_died).
func _spawn_betriebsrat_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("der_betriebsrat_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 1
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_FT_BETRIEBSRAT") if Loc else "DER BETRIEBSRAT — TAGESORDNUNG")
	return true


func _on_boss_died() -> void:
	if _transitioning or not is_inside_tree():
		return
	match _boss_wave:
		1:
			_coop_sync_boss_music(false)
			_next_boss_spawn_time = _wave_timer + BOSS_COOLDOWN
		2:
			_coop_sync_boss_music(false)
			_next_boss_spawn_time = _wave_timer + BOSS_COOLDOWN
		3:
			_wave_active = false
			_trigger_victory()


func _spawn_cwo() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_cwo_coop()
	if not _CWO_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _CWO_SCENE.instantiate()
	if not boss:
		return false
	_boss_wave = 2
	MusicManager.play_boss()
	_connect_boss_died()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_show_boss_label(Loc.t("BOSS_BANNER_FT_CWO") if Loc else "CHIEF WELLBEING OFFICER — HEILPROTOKOLL")
	return true


## Phase 2: Koop-Variante von _spawn_cwo (host-only, Boss-Gate in _process). Siehe _spawn_betriebsrat_coop.
func _spawn_cwo_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("chief_wellbeing_officer_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 2
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_FT_CWO") if Loc else "CHIEF WELLBEING OFFICER — HEILPROTOKOLL")
	return true


func _spawn_agile_transformation() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_agile_transformation_coop()
	if not _AGILE_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _AGILE_SCENE.instantiate()
	if not boss:
		return false
	_boss_wave = 3
	MusicManager.play_boss()
	_connect_boss_died()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_show_boss_label(Loc.t("BOSS_BANNER_FT_AGILE") if Loc else "AGILE TRANSFORMATION — SPRINT GESTARTET")
	return true


## Phase 2: Koop-Variante von _spawn_agile_transformation (host-only, Boss-Gate in _process).
## Siehe _spawn_betriebsrat_coop.
func _spawn_agile_transformation_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("agile_transformation_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 3
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_FT_AGILE") if Loc else "AGILE TRANSFORMATION — SPRINT GESTARTET")
	return true


func _trigger_victory() -> void:
	if _transitioning:
		return
	# Phase 2: Im Koop entscheidet nur der Host den Victory-Uebergang; Clients laden synchron.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	if MetaProgression and RunManager:
		var next_biome := mini(RunManager.arena_index + 1, RunManager.FINAL_ARENA_INDEX)
		if next_biome > MetaProgression.max_unlocked_biome:
			MetaProgression.max_unlocked_biome = next_biome
			MetaProgression.save_progression()
	if RunManager:
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
		RunManager.save_player_state(player)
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
	await tree.create_timer(2.0, true, false, true).timeout
	if not is_instance_valid(self) or not is_inside_tree():
		return
	get_tree().paused = false
	# Phase 2: im Koop synchron via Host broadcasten (sonst haengen Clients in der Arena).
	_coop_or_local_change_scene("res://scenes/ui/victory_screen.tscn")


func _exit_tree() -> void:
	if EventBus and EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	super._exit_tree()


func _show_boss_label(text: String) -> void:
	_coop_broadcast_boss_banner(text)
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


func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return
	var types: Array[String] = ["ft_debugger", "hopper_zecke"]
	if _wave_timer > 30.0:
		types.append("ft_umstrukturierung_klein")
	if _wave_timer > 45.0:
		types.append("ft_biomasse_blob")
	if _wave_timer > 60.0:
		types.append("ft_umstrukturierung_mittel")
	if _wave_timer > 90.0:
		types.append("ft_autonomer_arm")
		types.append("hopper_zecke")
	if _wave_timer > 120.0:
		types.append("ft_projektmanager")
		types.append("ft_umstrukturierung_gross")
	if _wave_timer > 180.0:
		types.append("ft_revisions_loop")

	var type_name: String = types[randi() % types.size()]
	# Phase 2: Koop — Host repliziert Trash via Basis-Helfer; Clients erreichen das nie
	# (Spawn-Gate in WaveArenaMain._process). SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene or not is_instance_valid(room):
		return
	var spawn_pos := _get_spawn_position()
	var enemy: Node = scene.instantiate()
	if enemy is Node2D:
		(enemy as Node2D).position = spawn_pos
	room.add_child(enemy)
	if is_instance_valid(enemy) and enemy is Node2D:
		(enemy as Node2D).global_position = spawn_pos


func _get_wrap_map_id() -> String:
	return "06_fleshtek"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist

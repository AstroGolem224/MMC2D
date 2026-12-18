## recycling_arena_main.gd
## Recycling -- Biom 04 Arena.
## 6 Minuten Wave-Run. 3 Gegner-Typen: Ausgestossener, Schrottsammler, Flickmacher.
## 3 Boss-Wellen: Fleischwolf-KI (2min) → Schrottgolem (4min) → Aktenvernichter (6min).
extends WaveArenaMain

const WAVE_DURATION: float = 9999.0
const BOSS_WAVE_TIMES:     Array[float]  = [120.0, 240.0, 360.0]
const BOSS_WAVE_TYPES:     Array[String] = ["fleischwolf_ki", "pl_schrottgolem", "pl_aktenvernichter"]
const BOSS_ANNOUNCE_KEYS: Array[String] = [
	"BOSS_BANNER_RECYC_0",
	"BOSS_BANNER_RECYC_1",
	"BOSS_BANNER_RECYC_2",
]

const ENEMY_SCENES: Dictionary = {
	"pl_ausgestossener": preload("res://scenes/enemies/06_recycling/pl_ausgestossener.tscn"),
	"pl_schrottsammler": preload("res://scenes/enemies/06_recycling/pl_schrottsammler.tscn"),
	"pl_flickmacher":    preload("res://scenes/enemies/06_recycling/pl_flickmacher.tscn"),
	"pl_akten_zombie":   preload("res://scenes/enemies/06_recycling/pl_akten_zombie.tscn"),
	"pl_toner_anomalie": preload("res://scenes/enemies/06_recycling/pl_toner_anomalie.tscn"),
	"pl_festplatten_spucker": preload("res://scenes/enemies/06_recycling/pl_festplatten_spucker.tscn"),
	"pl_ergonomie_reiter":    preload("res://scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn"),
	"pl_mahnschreiben_swarm": preload("res://scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn"),
	"pl_schrott_raeuber":     preload("res://scenes/enemies/06_recycling/pl_schrott_raeuber.tscn"),
	"pl_altlast_manager":     preload("res://scenes/enemies/06_recycling/pl_altlast_manager.tscn"),
	"pl_daten_maertyrer":     preload("res://scenes/enemies/06_recycling/pl_daten_maertyrer.tscn"),
	"pl_schrottpresse":       preload("res://scenes/enemies/06_recycling/pl_schrottpresse.tscn"),
	"fleischwolf_ki":    preload("res://scenes/enemies/shared/fleischwolf_ki.tscn"),
	"pl_schrottgolem":   preload("res://scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn"),
	"pl_aktenvernichter": preload("res://scenes/enemies/06_recycling/pl_aktenvernichter_boss.tscn"),
}

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 600.0
const MAX_ENEMIES: int = 75

var _boss_wave_index: int = 0
var _bosses_alive: int = 0
var _victory_done: bool = false
var _boss_music_active: bool = false


func _ready() -> void:
	_apply_biome_data(&"recycling")
	super._ready()


func _get_wall_top_y() -> float:
	return -100000.0

func _get_wall_bottom_y() -> float:
	return 100000.0

func _setup_walls() -> void:
	pass

func _get_wave_duration() -> float:
	return WAVE_DURATION

func _get_spawn_interval_start() -> float:
	return 1.8

func _get_spawn_interval_min() -> float:
	return 0.55

func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _get_max_enemies() -> int:
	return MAX_ENEMIES

func _create_floor() -> Node2D:
	return RecyclingFloor.new()


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig
	deco.asset_paths = [
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_paper_shredder.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_computer_junk_pile.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_burning_trash_bin.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_junk_car.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_control_panel.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_leaking_pipe.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_paper_stack.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_signal_tower.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_scrap_robot.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_newspaper_pile.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_coffee_machine.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_remote_tower.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_crushed_cube.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_shopping_cart.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_saw_blade.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_oil_drum.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_water_dispenser.png",
		"res://assets/biomes/06_recycling/decorations/decoration_recycling_skull_billboard.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/06_recycling/destructibles/pl_floor_router.png",
		"res://assets/biomes/06_recycling/destructibles/rusted_water_dispenser.png",
	]
	deco.water_dispenser_files = PackedStringArray(["rusted_water_dispenser"])
	deco.snack_machine_files   = PackedStringArray(["pl_floor_router"])
	deco.target_world_size   = 90.0
	deco.spawn_radius        = 1400.0
	deco.tile_size           = 200.0
	deco.decoration_density  = 1.0
	return deco


func _on_wave_complete() -> void:
	pass


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_4_NAME"),
		Loc.t("BIOME_4_SUBTITLE"),
		Color(0.82, 0.40, 0.10)
	)


func _get_next_boss_time() -> float:
	if _boss_wave_index < BOSS_WAVE_TIMES.size() and _bosses_alive == 0:
		return BOSS_WAVE_TIMES[_boss_wave_index]
	return -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer Bosse.
	# Clients erhalten die Bosse via _rpc_spawn_boss; _boss_wave_index inkrementiert so nur
	# host-seitig. Kein zusaetzlicher all-Peer-Code folgt → frueher Return ist sicher.
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _boss_wave_index < BOSS_WAVE_TIMES.size():
		## Sequenziert: nächster Boss erst, wenn der vorige tot ist — sonst
		## überlappen Fleischwolf-KI und Schrottgolem (und die HP-Leiste auch).
		if _bosses_alive == 0 and _wave_timer >= BOSS_WAVE_TIMES[_boss_wave_index]:
			if _spawn_boss_wave(_boss_wave_index):
				_boss_wave_index += 1


func _spawn_boss_wave(idx: int) -> bool:
	# Phase 2: Koop — Host spawnt + repliziert Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_boss_wave_coop(idx)
	var scene: PackedScene = ENEMY_SCENES.get(BOSS_WAVE_TYPES[idx])
	if not scene or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = scene.instantiate()
	if not boss:
		return false
	_bosses_alive += 1
	MusicManager.play_boss()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_boss_music_active = true
	if boss.has_node("HealthComponent"):
		var hc := boss.get_node("HealthComponent") as HealthComponent
		if hc:
			hc.died.connect(_on_boss_died)
	## Sicherheitsnetz unabhängig vom died-Signal: fängt auch jeden Abgang ohne
	## sauberen Tod (free/despawn) — sonst hängt das Biom auf ewig im Boss-Wait.
	boss.tree_exiting.connect(_schedule_victory_check)
	_show_boss_label(Loc.t(BOSS_ANNOUNCE_KEYS[idx]) if Loc else BOSS_ANNOUNCE_KEYS[idx])
	return true


## Phase 2: Koop-Variante von _spawn_boss_wave. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Sieg-Bookkeeping/Label nur host.
## Clients bauen den Boss via _rpc_spawn_boss (ohne died/tree_exiting-Connect) → host-autoritative
## Victory. Gleiche Boss-Position/Scale/HP-Mult wie SP (kein Scale/HP-Mult in diesem Biom → 1.0).
func _spawn_boss_wave_coop(idx: int) -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss(BOSS_WAVE_TYPES[idx], pos, 1.0, 1.0)
	if not boss:
		return false
	_bosses_alive += 1
	MusicManager.play_boss()
	_boss_music_active = true
	if boss.has_node("HealthComponent"):
		var hc := boss.get_node("HealthComponent") as HealthComponent
		if hc:
			hc.died.connect(_on_boss_died)
	## Sicherheitsnetz analog SP: fängt host-seitig jeden Abgang ohne sauberen Tod.
	boss.tree_exiting.connect(_schedule_victory_check)
	_show_boss_label(Loc.t(BOSS_ANNOUNCE_KEYS[idx]) if Loc else BOSS_ANNOUNCE_KEYS[idx])
	return true


func _on_boss_died() -> void:
	if _transitioning or not is_inside_tree():
		return
	_bosses_alive = maxi(_bosses_alive - 1, 0)
	_schedule_victory_check()


func _schedule_victory_check() -> void:
	## Deferred: beim died/tree_exiting-Signal steckt der sterbende Boss noch im
	## Tree bzw. in der "boss"-Gruppe — sofortiges Zählen sähe ihn als lebendig.
	## Guard verhindert Deferred-Calls während des Szenen-Teardowns (Victory/Tod).
	if _transitioning or _victory_done or not is_inside_tree():
		return
	call_deferred("_victory_check")


func _victory_check() -> void:
	if _transitioning or not is_inside_tree() or _victory_done:
		return
	var tree := get_tree()
	if not tree:
		return
	## Wahrheit aus der "boss"-Gruppe statt fragiler Zähler-Buchhaltung —
	## alle Biom-06-Bosse (inkl. Fleischwolf-KI) sind Mitglied.
	var alive := 0
	for b in tree.get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			alive += 1
	_bosses_alive = alive
	if alive > 0:
		return
	if _boss_wave_index >= BOSS_WAVE_TIMES.size():
		_victory_done = true
		_wave_active = false
		_trigger_victory()
	elif _boss_music_active:
		_boss_music_active = false
		_coop_sync_boss_music(false)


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


func _show_boss_label(text: String) -> void:
	_coop_broadcast_boss_banner(text)
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 36)
	label.add_theme_color_override("font_color", Color(0.82, 0.40, 0.10))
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
	var types: Array[String] = ["pl_ausgestossener", "pl_akten_zombie"]
	if _wave_timer > 20.0:
		types.append("pl_toner_anomalie")
	if _wave_timer > 30.0:
		types.append("pl_schrottsammler")
	if _wave_timer > 45.0:
		types.append("pl_festplatten_spucker")
	if _wave_timer > 75.0:
		types.append("pl_mahnschreiben_swarm")
	if _wave_timer > 90.0:
		types.append("pl_flickmacher")
		types.append("pl_ergonomie_reiter")
	if _wave_timer > 100.0:
		types.append("pl_altlast_manager")  ## Elite Support/Tank
	if _wave_timer > 120.0:
		types.append("pl_schrott_raeuber")
	if _wave_timer > 140.0:
		types.append("pl_schrottpresse")    ## Elite Chaser
	if _wave_timer > 170.0:
		types.append("pl_daten_maertyrer")  ## Elite Heavy/AoE
	if _wave_timer > 180.0:
		types.append("pl_schrottsammler")
		types.append("pl_flickmacher")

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
	## HP-Skalierung passiert zentral in EnemyBase._ready()
	## (enemy_data.max_health * enemy_hp_multiplier). Frueher stand hier ein
	## zweiter "hc.max_hp *= enemy_hp_multiplier"-Block — der war TOTER CODE
	## (lief vor add_child, wurde von set_max_hp ueberschrieben) und ein Footgun.
	if enemy is Node2D:
		(enemy as Node2D).position = spawn_pos
	room.add_child(enemy)
	if is_instance_valid(enemy) and enemy is Node2D:
		(enemy as Node2D).global_position = spawn_pos


func _get_wrap_map_id() -> String:
	return "05_recycling"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist

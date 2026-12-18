## gym_arena_main.gd
## Das Firmenfitnessstudio — Biom 08 Arena.
## Restrukturiertes Roster: exakt 6 Trash-Archetypen (Tank/Ranged/Support/
## Hazard/Swarm/Rusher) + 3 Elites (probabilistisch, Kantine-Pattern).
## 3 sequenzielle Boss-Wellen:
##   Welle 1 (180s): Der Fitnessinstruktor (phase-shifting)
##   Welle 2: Der Gewichtheber (nach Fitnessinstruktor-Tod)
##   Welle 3 (Endboss): Die A.G.O. — 4 Aktionaere (nach Gewichtheber-Tod)
extends WaveArenaMain

const WAVE_DURATION: float = 9999.0
const BOSS1_SPAWN_TIME: float = 180.0

const ENEMY_SCENES: Dictionary = {
	## 6 Kern-Archetypen (Roster-Restrukturierung)
	"gy_treadmill_victim":   preload("res://scenes/enemies/08_gym/gy_treadmill_victim.tscn"),   # Rusher
	"gy_mirror_clone":       preload("res://scenes/enemies/08_gym/gy_mirror_clone.tscn"),       # Swarm
	"gy_dumbbell_tosser":    preload("res://scenes/enemies/08_gym/gy_dumbbell_tosser.tscn"),    # Ranged
	"gy_sauna_ghost":        preload("res://scenes/enemies/08_gym/gy_sauna_ghost.tscn"),        # Hazard
	"gy_lockerroom_brute":   preload("res://scenes/enemies/08_gym/gy_lockerroom_brute.tscn"),   # Tank
	"gy_supplement_seller":  preload("res://scenes/enemies/08_gym/gy_supplement_seller.tscn"),  # Support
	## 3 Elites
	"gym_kpi_monster":       preload("res://scenes/enemies/08_gym/gym_kpi_monster.tscn"),
	"gym_personal_trainer":  preload("res://scenes/enemies/08_gym/gym_personal_trainer.tscn"),
	"gym_betriebspruefer":   preload("res://scenes/enemies/08_gym/gym_betriebspruefer.tscn"),
	## Bosse — von _spawn_*_coop ueber _coop_spawn_boss/_instantiate_synced_boss aufgeloest
	## (Lookup via _get_enemy_scenes). Im SP referenzieren die _spawn_*-Funktionen die
	## _*_SCENE-Konstanten direkt; der Trash-Spawn-Pool baut seinen types-Array explizit
	## (+ ELITE_TYPES) und zieht NIE aus diesen Keys.
	"der_fitnessinstruktor_boss": preload("res://scenes/enemies/08_gym/der_fitnessinstruktor_boss.tscn"),
	"gewichtheber_boss":          preload("res://scenes/enemies/08_gym/gewichtheber_boss.tscn"),
	"die_ago_boss":               preload("res://scenes/enemies/08_gym/die_ago_boss.tscn"),
}

## Elites: probabilistischer Spawn (Kantine-Pattern) ab ELITE_UNLOCK_TIME.
const ELITE_TYPES: Array[String] = ["gym_kpi_monster", "gym_personal_trainer", "gym_betriebspruefer"]
const ELITE_CHANCE: float = 0.12
const ELITE_UNLOCK_TIME: float = 90.0

const _INSTRUKTOR_SCENE: PackedScene = preload("res://scenes/enemies/08_gym/der_fitnessinstruktor_boss.tscn")
const _AGO_SCENE: PackedScene = preload("res://scenes/enemies/08_gym/die_ago_boss.tscn")
const _GEWICHTHEBER_SCENE: PackedScene = preload("res://scenes/enemies/08_gym/gewichtheber_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 420.0
const SPAWN_DISTANCE_MAX: float = 640.0
const MAX_ENEMIES: int = 75

var _boss_wave: int = 0  ## 0=none, 1=instruktor, 2=gewichtheber, 3=ago


func _ready() -> void:
	_apply_biome_data(&"gym")
	super._ready()


## -- WaveArenaMain overrides --

func _get_wall_top_y() -> float:
	return -100000.0

func _get_wall_bottom_y() -> float:
	return 100000.0

func _setup_walls() -> void:
	pass

func _create_floor() -> Node2D:
	return GymFloor.new()


func _get_max_enemies() -> int:
	return MAX_ENEMIES

func _get_wave_duration() -> float:
	return WAVE_DURATION


func _get_spawn_interval_start() -> float:
	return 1.6


func _get_spawn_interval_min() -> float:
	return 0.45


func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES


func _get_coop_enemy_scale() -> Vector2:
	return Vector2(0.75, 0.75)


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	deco.asset_paths = [
		"res://assets/biomes/08_gym/decorations/decoration_gym_bench_press.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_broken_mirror.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_dumbbell.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_dumbbell_rack.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_hamster_wheel.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_kettlebell.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_lockers.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_punching_bag.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_skull_poster.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_spinning_bike.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_treadmill.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_vending_machine.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_vr_headset.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_weight_plates.png",
		"res://assets/biomes/08_gym/decorations/decoration_gym_yoga_mat.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/08_gym/destructibles/decoration_gym_water_cooler.png",
		"res://assets/biomes/08_gym/destructibles/decoration_gym_protein_shaker.png",
	]
	deco.water_dispenser_files = PackedStringArray(["decoration_gym_water_cooler"])
	deco.snack_machine_files   = PackedStringArray(["decoration_gym_protein_shaker"])
	deco.target_world_size   = 90.0
	deco.spawn_radius        = 1400.0
	deco.tile_size           = 200.0
	deco.decoration_density  = 1.0
	return deco


func _on_wave_complete() -> void:
	pass


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_8_NAME"),
		Loc.t("BIOME_8_SUBTITLE"),
		Color(1.0, 0.55, 0.1)
	)


func _get_next_boss_time() -> float:
	return BOSS1_SPAWN_TIME if _boss_wave == 0 else -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active or _wave_timer <= 0.0:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer Bosse.
	# Nur der Boss-Spawn-Teil unten ist host-autoritativ; die all-Peer-Logik (super._process,
	# Trash-Spawn-Loop) laeuft oberhalb weiter. Clients erhalten die Bosse via _rpc_spawn_boss.
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _boss_wave == 0 and _wave_timer >= BOSS1_SPAWN_TIME:
		_spawn_fitnessinstruktor()


func _connect_boss_died() -> void:
	if EventBus == null:
		return
	if EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	EventBus.boss_died.connect(_on_boss_died, CONNECT_ONE_SHOT)


func _spawn_fitnessinstruktor() -> void:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_spawn_fitnessinstruktor_coop()
		return
	if not _INSTRUKTOR_SCENE or not is_instance_valid(room):
		return
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -340.0), 52.0)
	var boss: Node = _INSTRUKTOR_SCENE.instantiate()
	if not boss:
		return
	_boss_wave = 1
	MusicManager.play_boss()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_FIT") if Loc else "DER FITNESSINSTRUKTOR — KURS BEGINNT")


## Phase 2: Koop-Variante von _spawn_fitnessinstruktor. Laeuft NUR host-seitig (Boss-Gate in
## _process). Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Sieg-Connect/Label
## host-seitig. Clients bauen den Boss via _rpc_spawn_boss (ohne died-Connect) → host-autoritativ.
func _spawn_fitnessinstruktor_coop() -> void:
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -340.0), 52.0)
	var boss := _coop_spawn_boss("der_fitnessinstruktor_boss", spawn_pos, 1.0, 1.0)
	if not boss:
		return
	_boss_wave = 1
	MusicManager.play_boss()
	# gym meldet Boss-Tod ueber das globale EventBus.boss_died (nicht ueber den Boss-Node) —
	# host-seitig identisch zum SP-Pfad verbinden (Client zaehlt keine Bosse, host-autoritativ).
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_FIT") if Loc else "DER FITNESSINSTRUKTOR — KURS BEGINNT")


func _on_boss_died() -> void:
	if _transitioning or not is_inside_tree():
		return
	var tree := get_tree()
	match _boss_wave:
		1:
			_boss_wave = 2
			_coop_sync_boss_music(false)
			if not tree:
				return
			await tree.create_timer(2.5, true, false, true).timeout
			if not is_instance_valid(self) or not is_inside_tree() or _transitioning or not _wave_active:
				return
			_spawn_gewichtheber()
		2:
			_boss_wave = 3
			_coop_sync_boss_music(false)
			if not tree:
				return
			await tree.create_timer(2.5, true, false, true).timeout
			if not is_instance_valid(self) or not is_inside_tree() or _transitioning or not _wave_active:
				return
			_spawn_ago()
		3:
			_wave_active = false
			_trigger_victory()


func _spawn_gewichtheber() -> void:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_spawn_gewichtheber_coop()
		return
	if not _GEWICHTHEBER_SCENE or not is_instance_valid(room):
		return
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _GEWICHTHEBER_SCENE.instantiate()
	if not boss:
		return
	MusicManager.play_boss()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_WEIGHT") if Loc else "DER GEWICHTHEBER — KETTLEBELL-PROTOKOLL")


## Phase 2: Koop-Variante von _spawn_gewichtheber. Wird host-seitig aus _on_boss_died (nach dem
## Instruktor-Tod) aufgerufen → _boss_wave ist bereits auf 2 gesetzt. Spawn/Repl via _coop_spawn_boss,
## Tod-Connect host-seitig ueber EventBus.boss_died (analog SP).
func _spawn_gewichtheber_coop() -> void:
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("gewichtheber_boss", spawn_pos, 1.0, 1.0)
	if not boss:
		return
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_WEIGHT") if Loc else "DER GEWICHTHEBER — KETTLEBELL-PROTOKOLL")


func _spawn_ago() -> void:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_spawn_ago_coop()
		return
	if not _AGO_SCENE or not is_instance_valid(room):
		return
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _AGO_SCENE.instantiate()
	if not boss:
		return
	MusicManager.play_boss()
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_AGO") if Loc else "DIE A.G.O. — DIE AKTIONÄRE TAGEN")


## Phase 2: Koop-Variante von _spawn_ago. Wird host-seitig aus _on_boss_died (nach Gewichtheber-Tod)
## aufgerufen → _boss_wave ist bereits auf 3 gesetzt. Ein _coop_spawn_boss-Aufruf spiegelt die eine
## SP-Instanziierung; etwaige interne 4-Aktionaer-Struktur kapselt die Boss-Szene selbst.
## PHASE-3-TODO (Koop): Spaltet/spawnt die A.G.O. intern eigene Aktionaer-Sub-Nodes (NICHT ueber
## _coop_spawn_boss), replizieren diese nicht zu Clients (kein Enemy_<seq>/Synchronizer) — analog
## Split-/Klon-Bosse. Host-Tod-Zaehlung via EventBus.boss_died bleibt korrekt; volle Replikation = Phase 3.
func _spawn_ago_coop() -> void:
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("die_ago_boss", spawn_pos, 1.0, 1.0)
	if not boss:
		return
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_GYM_AGO") if Loc else "DIE A.G.O. — DIE AKTIONÄRE TAGEN")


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
	label.add_theme_color_override("font_color", Color(1.0, 0.55, 0.1))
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


func _get_wrap_map_id() -> String:
	return "08_gym"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist


func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return

	## 6 Kern-Archetypen, zeitlich gestaffelt
	var types: Array[String] = ["gy_treadmill_victim", "gy_mirror_clone"]
	if _wave_timer > 20.0:
		types.append("gy_dumbbell_tosser")
	if _wave_timer > 45.0:
		types.append("gy_sauna_ghost")
	if _wave_timer > 70.0:
		types.append("gy_lockerroom_brute")
		types.append("gy_supplement_seller")

	var type_name: String = types[randi() % types.size()]
	if _wave_timer > ELITE_UNLOCK_TIME and randf() < ELITE_CHANCE:
		type_name = ELITE_TYPES[randi() % ELITE_TYPES.size()]
	# Phase 2: Koop — Host repliziert Trash via Basis-Helfer; Clients erreichen das nie
	# (Spawn-Gate in WaveArenaMain._process). SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene or not is_instance_valid(room):
		return
	var enemy: Node = scene.instantiate()
	## HP-Skalierung passiert zentral in EnemyBase._ready()
	## (enemy_data.max_health * enemy_hp_multiplier). Frueher stand hier ein
	## zweiter "hc.max_hp *= enemy_hp_multiplier"-Block — der war TOTER CODE
	## (lief vor add_child, wurde von set_max_hp ueberschrieben) und ein Footgun.
	if enemy is Node2D:
		(enemy as Node2D).scale = Vector2(0.75, 0.75)
		## Position VOR add_child setzen — _ready() der Gegner sieht so bereits die echte
		## Spawn-Position (Personal-Trainer cached dort sein initiales Patrol-Target).
		(enemy as Node2D).position = _get_spawn_position()
	room.add_child(enemy)

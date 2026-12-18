## fleshtek_outpost_arena_main.gd
## FleshTek Außenposten -- Biom 07 Arena.
## 3 sequenzielle Boss-Wellen, alle wave_timer-getrieben (HUD-Countdown bleibt sichtbar):
##   Welle 1 (BOSS1_SPAWN_TIME): R&D-Prototyp (overclocked, biohazard trail)
##   Welle 2: Chef-Biologin (BOSS_COOLDOWN nach R&D-Tod)
##   Welle 3: Der Inkubator (BOSS_COOLDOWN nach Chef-Biologin-Tod)
extends WaveArenaMain

const WAVE_DURATION: float = 9999.0
const BOSS1_SPAWN_TIME: float = 150.0
const BOSS_COOLDOWN: float = 120.0  ## 2 Minuten Pause zwischen Bosses

## Native Outpost-Gegner (Zone 07). Vorher lud dieses Dict fälschlich Lab-Trash
## aus Biom 05 — die eigenen ft_o_*-Gegner waren definiert, aber nie gespawnt.
const ENEMY_SCENES: Dictionary = {
	"ft_o_bohr_laeufer":   preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_bohr_laeufer.tscn"),
	"ft_o_synapse_spinne": preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_synapse_spinne.tscn"),
	"ft_o_drohne":         preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_drohne.tscn"),
	"ft_o_forscher":       preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_forscher.tscn"),
	"ft_o_kortex_glob":    preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_kortex_glob.tscn"),
	"ft_o_testsubjekt":    preload("res://scenes/enemies/07_fleshtek_outpost/ft_o_testsubjekt.tscn"),
	"ft_elite_quarantaene":    preload("res://scenes/enemies/07_fleshtek_outpost/ft_elite_quarantaene.tscn"),
	"ft_elite_hr_symbiont":    preload("res://scenes/enemies/07_fleshtek_outpost/ft_elite_hr_symbiont.tscn"),
	"ft_elite_server_parasit": preload("res://scenes/enemies/07_fleshtek_outpost/ft_elite_server_parasit.tscn"),
	## Bosse — von _coop_spawn_boss ueber _get_enemy_scenes() aufgeloest (Koop-Replikation).
	## Im SP referenzieren die _spawn_*-Funktionen die _RND/_BIO/_INK_SCENE-Konstanten direkt;
	## der Trash-Spawn-Pool in _spawn_enemy baut seinen types-Array explizit, zieht NIE aus diesen Keys.
	"rnd_prototyp_boss":  preload("res://scenes/enemies/07_fleshtek_outpost/rnd_prototyp_boss.tscn"),
	"chef_biologin_boss": preload("res://scenes/enemies/07_fleshtek_outpost/chef_biologin_boss.tscn"),
	"inkubator_boss":     preload("res://scenes/enemies/07_fleshtek_outpost/inkubator_boss.tscn"),
}

## Elites: probabilistischer Spawn (Kantine-Pattern) ab ELITE_UNLOCK_TIME.
const ELITE_TYPES: Array[String] = ["ft_elite_quarantaene", "ft_elite_hr_symbiont", "ft_elite_server_parasit"]
const ELITE_CHANCE: float = 0.12
const ELITE_UNLOCK_TIME: float = 120.0

const _RND_SCENE    := preload("res://scenes/enemies/07_fleshtek_outpost/rnd_prototyp_boss.tscn")
const _BIO_SCENE    := preload("res://scenes/enemies/07_fleshtek_outpost/chef_biologin_boss.tscn")
const _INK_SCENE    := preload("res://scenes/enemies/07_fleshtek_outpost/inkubator_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 600.0
const MAX_ENEMIES: int = 75

var _fleshtek_floor: OutpostFloor = null
var _boss_wave: int = 0  ## 0=none, 1=rnd_prototyp, 2=chef_biologin, 3=inkubator
var _next_boss_spawn_time: float = BOSS1_SPAWN_TIME  ## wave_timer-Zeitpunkt; -1.0 = Boss aktiv (kein Countdown)


func _ready() -> void:
	_apply_biome_data(&"fleshtek_outpost")
	super._ready()


## ─── WaveArenaMain Overrides ───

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
	_fleshtek_floor = OutpostFloor.new()
	return _fleshtek_floor

func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	deco.asset_paths = [
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_cracked_tank.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_surgery_table.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_machine.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_containment_pod.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_mutation_whiteboard.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_container.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_server.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_chair.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_hanging_body.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_flesh_pod.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_infected_computer.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_toxic_barrel.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_brain_growth.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_surgery_arm.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_eyeball_pile.png",
		"res://assets/biomes/07_fleshtek_outpost/decorations/decoration_outpost_tentacle_cage.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/07_fleshtek_outpost/destructibles/decoration_outpost_biohazard_bin.png",
		"res://assets/biomes/07_fleshtek_outpost/destructibles/decoration_outpost_dna_monitor.png",
	]
	deco.water_dispenser_files = PackedStringArray(["decoration_outpost_biohazard_bin"])
	deco.snack_machine_files   = PackedStringArray(["decoration_outpost_dna_monitor"])
	deco.target_world_size   = 90.0
	deco.spawn_radius        = 1400.0
	deco.tile_size           = 200.0
	deco.decoration_density  = 1.0
	return deco


func _on_wave_complete() -> void:
	pass


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_6_NAME"),
		Loc.t("BIOME_6_SUBTITLE"),
		Color(0.1, 0.9, 0.45)
	)


func _get_next_boss_time() -> float:
	return _next_boss_spawn_time


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active:
		return
	## OutpostFloor nutzt statisches Tier-Clustering, kein Corruption-Level mehr.
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer Bosse.
	# Der gesamte Boss-Sequenz-State (_boss_wave, _next_boss_spawn_time) ist host-autoritativ;
	# Clients erhalten die Bosse via _rpc_spawn_boss. Im SP ist das Gate nie aktiv.
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _next_boss_spawn_time >= 0.0 and _wave_timer >= _next_boss_spawn_time:
		_advance_boss_wave()


func _advance_boss_wave() -> void:
	## Spawnt den nächsten Boss in der Sequenz; setzt _next_boss_spawn_time nur bei Erfolg auf -1.
	var spawned := false
	match _boss_wave:
		0:
			spawned = _spawn_rnd_prototyp()
		1:
			spawned = _spawn_chef_biologin()
		2:
			spawned = _spawn_inkubator()
	if spawned:
		_next_boss_spawn_time = -1.0


func _connect_boss_died() -> void:
	if EventBus == null:
		return
	if EventBus.boss_died.is_connected(_on_boss_died):
		EventBus.boss_died.disconnect(_on_boss_died)
	EventBus.boss_died.connect(_on_boss_died, CONNECT_ONE_SHOT)


func _spawn_rnd_prototyp() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_rnd_prototyp_coop()
	if not _RND_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _RND_SCENE.instantiate()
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
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_RND") if Loc else "R&D-PROTOTYP — ÜBERTAKTUNG AKTIV")
	return true


## Phase 2: Koop-Variante von _spawn_rnd_prototyp. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Tod-Connect/Musik/Label nur host.
## Clients bauen den Boss via _rpc_spawn_boss (ohne died-Connect) → host-autoritative Sequenz.
func _spawn_rnd_prototyp_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("rnd_prototyp_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 1
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_RND") if Loc else "R&D-PROTOTYP — ÜBERTAKTUNG AKTIV")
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


func _spawn_chef_biologin() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_chef_biologin_coop()
	if not _BIO_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = _BIO_SCENE.instantiate()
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
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_BIO") if Loc else "CHEF-BIOLOGIN — TENTAKEL-PROTOKOLL")
	return true


## Phase 2: Koop-Variante von _spawn_chef_biologin. Laeuft NUR host-seitig (Boss-Gate in _process).
func _spawn_chef_biologin_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss("chef_biologin_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 2
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_BIO") if Loc else "CHEF-BIOLOGIN — TENTAKEL-PROTOKOLL")
	return true


func _spawn_inkubator() -> bool:
	# Phase 2: Koop — Host spawnt + repliziert den Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_inkubator_coop()
	if not _INK_SCENE or not is_instance_valid(room):
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -280.0), 52.0)
	var boss: Node = _INK_SCENE.instantiate()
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
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_INC") if Loc else "DER INKUBATOR — BRUTSEQUENZ GESTARTET")
	return true


## Phase 2: Koop-Variante von _spawn_inkubator. Laeuft NUR host-seitig (Boss-Gate in _process).
func _spawn_inkubator_coop() -> bool:
	var pos := _get_boss_spawn_position(Vector2(0.0, -280.0), 52.0)
	var boss := _coop_spawn_boss("inkubator_boss", pos, 1.0, 1.0)
	if not boss:
		return false
	_boss_wave = 3
	MusicManager.play_boss()
	_connect_boss_died()
	_show_boss_label(Loc.t("BOSS_BANNER_OUTPOST_INC") if Loc else "DER INKUBATOR — BRUTSEQUENZ GESTARTET")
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
	var types: Array[String] = ["ft_o_bohr_laeufer", "ft_o_synapse_spinne"]
	if _wave_timer > 30.0:
		types.append("ft_o_drohne")
	if _wave_timer > 60.0:
		types.append("ft_o_forscher")
	if _wave_timer > 100.0:
		types.append("ft_o_kortex_glob")
		types.append("ft_o_testsubjekt")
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
	var spawn_pos := _get_spawn_position()
	var enemy: Node = scene.instantiate()
	## HP-Skalierung passiert zentral in EnemyBase._ready()
	## (enemy_data.max_health * enemy_hp_multiplier). Frueher stand hier ein
	## zweiter "hc.max_hp *= enemy_hp_multiplier"-Block — der war TOTER CODE
	## (lief vor add_child, wurde von set_max_hp ueberschrieben) und ein Footgun.
	## Position VOR add_child setzen, damit FtEliteQuarantaene._ready() das echte _last_pos cacht.
	if enemy is Node2D:
		(enemy as Node2D).position = spawn_pos
	room.add_child(enemy)
	if is_instance_valid(enemy) and enemy is Node2D:
		(enemy as Node2D).global_position = spawn_pos


func _get_wrap_map_id() -> String:
	return "07_fleshtek_outpost"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist

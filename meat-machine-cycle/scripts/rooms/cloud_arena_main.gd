## cloud_arena_main.gd
## Die Cloud — Biom 09 Arena (Final Level).
## Wave-Run. DS-Basis-Pool + cl_*-Eskalation ab 120s. 3 Bosse: Korruption (240s) →
## Void-Protokoll (+120s) → Der Server (+120s).
extends WaveArenaMain

const WAVE_PHASE_DURATION: float = 240.0
const WAVE_DURATION: float = 9999.0

const ENEMY_SCENES: Dictionary = {
	"ds_datenpaket":          preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn"),
	"ds_korrumpiert":         preload("res://scenes/enemies/09_cloud/ds_korrumpiert.tscn"),
	"ds_integritaet":         preload("res://scenes/enemies/09_cloud/ds_integritaet.tscn"),
	"cl_krypto_miner":        preload("res://scenes/enemies/09_cloud/cl_krypto_miner.tscn"),
	"cl_trojaner_huelle":     preload("res://scenes/enemies/09_cloud/cl_trojaner_huelle.tscn"),
	"cl_bandbreiten_vampir":  preload("res://scenes/enemies/09_cloud/cl_bandbreiten_vampir.tscn"),
	"cl_ping_anomalie":       preload("res://scenes/enemies/09_cloud/cl_ping_anomalie.tscn"),
	"cl_ransomware_waechter": preload("res://scenes/enemies/09_cloud/cl_ransomware_waechter.tscn"),
	"cl_ddos_kaskade":        preload("res://scenes/enemies/09_cloud/cl_ddos_kaskade.tscn"),
	## Bosse — von _spawn_boss_coop ueber _coop_spawn_boss/_instantiate_synced_boss aufgeloest
	## (Lookup via _get_enemy_scenes). Im SP referenziert _spawn_boss die _BOSS_*_SCENE-Konstanten
	## direkt; der Trash-Spawn-Pool baut seinen types-Array explizit, zieht NIE aus diesen Keys.
	"server_cloud_boss_p1":   preload("res://scenes/enemies/09_cloud/server_cloud_boss_p1.tscn"),
	"server_cloud_boss_p3":   preload("res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn"),
	"der_server_boss":        preload("res://scenes/enemies/shared/der_server_boss.tscn"),
}
const _BOSS_P1_SCENE := preload("res://scenes/enemies/09_cloud/server_cloud_boss_p1.tscn")
const _BOSS_P3_SCENE := preload("res://scenes/enemies/09_cloud/server_cloud_boss_p3.tscn")
const _BOSS_SERVER_SCENE := preload("res://scenes/enemies/shared/der_server_boss.tscn")

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 620.0
const MAX_ENEMIES: int = 69

## Boss-Sequenz: P1 bei WAVE_PHASE_DURATION, danach je BOSS_PAUSE (2 min) eine Welle
## bis zum naechsten Boss. Waehrend der Pausen spawnen weiter regulaere Gegner.
const BOSS_PAUSE: float = 120.0
enum Stage { WAVE, BOSS1, PAUSE1, BOSS2, PAUSE2, BOSS3, DONE }
var _stage: int = Stage.WAVE
var _pause_timer: float = 0.0
var _boss_died_cb: Callable = Callable()


func _exit_tree() -> void:
	if EventBus and _boss_died_cb.is_valid() and EventBus.boss_died.is_connected(_boss_died_cb):
		EventBus.boss_died.disconnect(_boss_died_cb)
	_boss_died_cb = Callable()
	super._exit_tree()


func _connect_boss_died(n: int) -> void:
	if not EventBus:
		return
	if _boss_died_cb.is_valid() and EventBus.boss_died.is_connected(_boss_died_cb):
		EventBus.boss_died.disconnect(_boss_died_cb)
	_boss_died_cb = _on_boss_down.bind(n)
	EventBus.boss_died.connect(_boss_died_cb, CONNECT_ONE_SHOT)


func _ready() -> void:
	_apply_biome_data(&"cloud")
	super._ready()
	## XP-Normalisierung: Cloud-Trash ist überwiegend Low-HP (<50) → fällt ins niedrigste
	## Gem-Bracket und gäbe sonst ~1.5× weniger XP als frühere Biome. Combat-neutraler
	## Per-Biom-Faktor gleicht das aus, ohne die Gegner tankiger zu machen.
	## PT-04: multiplikativ statt zuweisend — super._ready() hat hier bereits den
	## Biom-Tiefen-Faktor gesetzt, ein "=" haette den ueberschrieben.
	## Host-Gate wie in wave_arena_main: im Koop rechnet nur der Host, Clients lesen
	## den run_state-Cache.
	if RunManager and (not CoopManager.is_coop() or CoopManager.is_host()):
		RunManager.biome_xp_multiplier *= 1.5
		if CoopManager.is_coop():
			## super._ready() hat den run_state VOR diesem *= 1.5 gebroadcastet; ohne
			## Re-Broadcast steht das Endbiom im Koop auf 3.0 statt 4.5 (xp_manager liest
			## im Koop ausschliesslich den Cache, auch auf dem Host — _rpc_sync_run_state
			## ist call_local).
			CoopManager.host_broadcast_run_state()


func _get_wall_top_y() -> float:
	return -100000.0

func _get_wall_bottom_y() -> float:
	return 100000.0

func _setup_walls() -> void:
	pass

func _get_wave_duration() -> float:
	return WAVE_DURATION


func _get_spawn_interval_start() -> float:
	return 1.4


func _get_spawn_interval_min() -> float:
	return 0.42


func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _get_max_enemies() -> int:
	return MAX_ENEMIES


func _create_floor() -> Node2D:
	return CloudFloor.new()


func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	deco.asset_paths = [
		"res://assets/biomes/09_cloud/decorations/cloud_tiles1_obj_07.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_circuit_cube.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_cables.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_glass_bin.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_satellite_server.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_fan_server.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_padlock.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_gas_capsule.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_error404_graph.png",
		"res://assets/biomes/09_cloud/decorations/cloud_deco_warning_icon.png",
	]
	deco.destructible_paths = [
		"res://assets/biomes/09_cloud/decorations/cloud_object_server_node.png",
	]
	deco.water_dispenser_files = PackedStringArray(["cloud_object_server_node"])
	## Accent-Decos (Error-Graph + Warnsymbol) seltener als die strukturellen Objekte —
	## sonst wirkt der "CRITICAL ERROR 404"-Text als Bodenstreu spammy.
	deco.spawn_weight_overrides = {
		"cloud_tiles1_obj_07": 3,
		"cloud_deco_circuit_cube": 3,
		"cloud_deco_cables": 3,
		"cloud_deco_glass_bin": 3,
		"cloud_deco_satellite_server": 3,
		"cloud_deco_fan_server": 3,
		"cloud_deco_padlock": 3,
		"cloud_deco_gas_capsule": 3,
		"cloud_deco_error404_graph": 1,
		"cloud_deco_warning_icon": 1,
	}
	deco.target_world_size = 90.0
	deco.spawn_radius = 1400.0
	## ~30% weniger Decorations: Deko-Anzahl skaliert mit 1/tile_size² (eine Deko pro Tile
	## im spawn_radius-Disc), also tile_size = 200 / sqrt(0.7) ≈ 239 → ~0.70× Dichte.
	deco.tile_size = 239.0
	return deco


func _on_arena_ready() -> void:
	_show_arena_intro(
		Loc.t("BIOME_9_NAME"),
		Loc.t("BIOME_9_SUBTITLE"),
		Color(0.0, 0.85, 1.0)
	)


func _get_next_boss_time() -> float:
	match _stage:
		Stage.WAVE:
			return WAVE_PHASE_DURATION
		Stage.PAUSE1, Stage.PAUSE2:
			return _wave_timer + maxf(0.0, BOSS_PAUSE - _pause_timer)
	return -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room/CEO) — sonst spawnt JEDER Peer Bosse.
	# Der gesamte Boss-/Pause-State (Stage-Uebergaenge, _pause_timer) ist host-autoritativ;
	# Clients erhalten die Bosse via _rpc_spawn_boss. Im SP ist das Gate nie aktiv.
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	match _stage:
		Stage.WAVE:
			if _wave_timer >= WAVE_PHASE_DURATION:
				_spawn_boss(1)
		Stage.PAUSE1, Stage.PAUSE2:
			_pause_timer += delta
			if _pause_timer >= BOSS_PAUSE:
				_spawn_boss(2 if _stage == Stage.PAUSE1 else 3)


## Spawnt Boss n (1=Korruption, 2=Void-Protokoll, 3=Der Server) + verdrahtet Tod-Erkennung.
## P1 meldet seinen Tod via phase_transition_ready (emittiert KEIN boss_died); P3 und
## Der Server via EventBus.boss_died. Tod-Connects sind ONE_SHOT — pro Boss genau einmal.
func _spawn_boss(n: int) -> void:
	# Phase 2: Koop — Host spawnt + repliziert die Bosse via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_spawn_boss_coop(n)
		return
	if not is_instance_valid(room):
		return
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	match n:
		1:
			if not _BOSS_P1_SCENE:
				return
			var b1: Node = _BOSS_P1_SCENE.instantiate()
			if not b1:
				return
			_stage = Stage.BOSS1
			MusicManager.play_boss()
			if b1 is Node2D:
				(b1 as Node2D).position = spawn_pos
			room.add_child(b1)
			if is_instance_valid(b1) and b1 is Node2D:
				(b1 as Node2D).global_position = spawn_pos
			if is_instance_valid(b1) and b1.has_signal("phase_transition_ready"):
				b1.phase_transition_ready.connect(_on_boss_down.bind(1), CONNECT_ONE_SHOT)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_1") if Loc else "BOSS 1: DIE KORRUPTION")
		2:
			if not _BOSS_P3_SCENE:
				return
			var b2: Node = _BOSS_P3_SCENE.instantiate()
			if not b2:
				return
			_stage = Stage.BOSS2
			MusicManager.play_boss()
			if b2 is Node2D:
				(b2 as Node2D).position = spawn_pos
			room.add_child(b2)
			if is_instance_valid(b2) and b2 is Node2D:
				(b2 as Node2D).global_position = spawn_pos
			_connect_boss_died(2)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_2") if Loc else "BOSS 2: DAS VOID-PROTOKOLL")
		3:
			if not _BOSS_SERVER_SCENE:
				return
			var b3: Node = _BOSS_SERVER_SCENE.instantiate()
			if not b3:
				return
			_stage = Stage.BOSS3
			MusicManager.play_boss()
			# Endloses Cloud-Level: Glitch-Teleport-Y-Clamp weiten, sonst klammert sich
			# Der Server bei weit vom Ursprung entferntem Spieler aus dem Bild (Default ±320).
			if b3 is DerServerBoss:
				(b3 as DerServerBoss).arena_top_y = -100000.0
				(b3 as DerServerBoss).arena_bottom_y = 100000.0
			if b3 is Node2D:
				(b3 as Node2D).position = spawn_pos
			room.add_child(b3)
			if is_instance_valid(b3) and b3 is Node2D:
				(b3 as Node2D).global_position = spawn_pos
			_connect_boss_died(3)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_3") if Loc else "BOSS 3: DER SERVER")


## Phase 2: Koop-Variante von _spawn_boss. Laeuft NUR host-seitig (Boss-Gate in _process).
## Spawnt + repliziert pro Stage GENAU EINEN Boss (analog der SP-match), repliziert dasselbe
## host-seitige Bookkeeping (Stage, Musik, Label) und verbindet die Tod-Erkennung host-seitig
## am zurueckgegebenen Boss-Node. Clients bauen den Boss via _rpc_spawn_boss (ohne died-Connect)
## → host-autoritative Stage-Uebergaenge/Victory. HP-Skalierung bleibt zentral in EnemyBase._ready().
func _spawn_boss_coop(n: int) -> void:
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	match n:
		1:
			var b1 := _coop_spawn_boss("server_cloud_boss_p1", spawn_pos, 1.0, 1.0)
			if not b1:
				return
			_stage = Stage.BOSS1
			MusicManager.play_boss()
			# P1 meldet seinen Tod via phase_transition_ready (custom Boss-Signal, KEIN boss_died)
			# → host-seitig am Boss-Node verbinden (Client zaehlt keine Bosse).
			if is_instance_valid(b1) and b1.has_signal("phase_transition_ready"):
				b1.phase_transition_ready.connect(_on_boss_down.bind(1), CONNECT_ONE_SHOT)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_1") if Loc else "BOSS 1: DIE KORRUPTION")
		2:
			var b2 := _coop_spawn_boss("server_cloud_boss_p3", spawn_pos, 1.0, 1.0)
			if not b2:
				return
			_stage = Stage.BOSS2
			MusicManager.play_boss()
			_connect_boss_died(2)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_2") if Loc else "BOSS 2: DAS VOID-PROTOKOLL")
		3:
			var b3 := _coop_spawn_boss("der_server_boss", spawn_pos, 1.0, 1.0)
			if not b3:
				return
			_stage = Stage.BOSS3
			MusicManager.play_boss()
			# Y-Clamp-Weitung wie im SP-Pfad — rein host-seitige Mechanik (Clients syncen Position).
			if is_instance_valid(b3) and b3 is DerServerBoss:
				(b3 as DerServerBoss).arena_top_y = -100000.0
				(b3 as DerServerBoss).arena_bottom_y = 100000.0
			_connect_boss_died(3)
			_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_3") if Loc else "BOSS 3: DER SERVER")


## Ein Boss wurde besiegt. Boss 1+2 -> 2-min-Welle (PAUSE), dann naechster Boss.
## Boss 3 -> Sieg. HP-Skalierung passiert zentral in EnemyBase._ready().
func _on_boss_down(n: int) -> void:
	if _transitioning or not is_inside_tree():
		return
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	# SWARM-Followup: Boss 2+3 zaehlt zentral RunManager._on_boss_died (EventBus.boss_died).
	# Boss 1 (Korruption/P1) emittiert KEIN boss_died (nur phase_transition_ready) —
	# nur fuer ihn bleibt der manuelle Inkrement, sonst wuerde er ungezaehlt bleiben.
	if n == 1 and RunManager:
		RunManager.bosses_killed += 1
	if n < 3:
		_stage = Stage.PAUSE1 if n == 1 else Stage.PAUSE2
		_pause_timer = 0.0
		_coop_sync_boss_music(false)
		_show_boss_label(Loc.t("BOSS_BANNER_CLOUD_REGROUP") if Loc else "SYSTEM REGROUPING …")
		return
	_finish_victory()


func _finish_victory() -> void:
	if _transitioning:
		return
	# Phase 2: Im Koop entscheidet nur der Host den Victory-Uebergang; Clients laden synchron.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	_stage = Stage.DONE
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
	# Phase 2: im Koop synchron via Host broadcasten (sonst haengen Clients in der Arena).
	_coop_or_local_change_scene("res://scenes/ui/victory_screen.tscn")


func _show_boss_label(text: String) -> void:
	_coop_broadcast_boss_banner(text)
	var font: FontFile = _ARENA_FONT
	var label := Label.new()
	label.text = text
	if font:
		label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(0.0, 0.85, 1.0))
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
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	label.scale = Vector2.ONE if reduced_motion else Vector2(0.5, 0.5)
	var tween := label.create_tween()
	if not reduced_motion:
		tween.tween_property(label, "scale", Vector2.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(3.5)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func _on_wave_complete() -> void:
	pass


func _spawn_enemy(_progress: float) -> void:
	# Regulaere Gegner laufen in WAVE + den beiden PAUSE-Phasen weiter, nicht im Boss-Kampf.
	if _stage == Stage.BOSS1 or _stage == Stage.BOSS2 or _stage == Stage.BOSS3 or _stage == Stage.DONE:
		return
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return
	var types: Array[String] = ["ds_datenpaket", "ds_korrumpiert"]
	if _wave_timer > 30.0:
		types.append("ds_integritaet")
	if _wave_timer > 80.0:
		types.append("ds_integritaet")
	# cl_*-Eskalation: Area-Denial-Tank als erstes, dann Trojaner (spawnt DDoS-Fragments on death)
	if _wave_timer > 120.0:
		types.append("cl_krypto_miner")
	if _wave_timer > 130.0:
		types.append("ds_datenpaket")
		types.append("ds_korrumpiert")
	if _wave_timer > 150.0:
		types.append("cl_trojaner_huelle")
	# Ranged Leech + Stealth-Assassin + Attack-Speed-Debuffer verschaerfen die letzte Phase vor Boss 1
	if _wave_timer > 170.0:
		types.append("cl_bandbreiten_vampir")
	if _wave_timer > 180.0:
		types.append("ds_integritaet")
	if _wave_timer > 200.0:
		types.append("cl_ping_anomalie")
	if _wave_timer > 210.0:
		types.append("cl_ransomware_waechter")
	# DDoS-Kaskaden (Ultra-Speed-Rusher) nur in Pause-Phasen zwischen den Boessen
	if _stage == Stage.PAUSE1 or _stage == Stage.PAUSE2:
		types.append("cl_ddos_kaskade")
		types.append("cl_ddos_kaskade")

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
	## Position VOR add_child setzen, damit DsDatenpaket._glitch_spawn() nicht ueberschrieben wird.
	if enemy is Node2D:
		(enemy as Node2D).position = spawn_pos
	room.add_child(enemy)


func _get_wrap_map_id() -> String:
	return "09_cloud"


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist

## Penthouse-Etage Arena — Wie Buero-Arena (arena_main-Format) mit CEO-Tiles.
## 9 Minuten, 3 Boss-Wellen: CEO-Mech (3min) / HR-Tribunal (6min) / Fleischwolf-KI (9min).
## Kamera frei alle 4 Seiten, 360-Grad-Spawn, voller Gegner-Pool.
## Victory nur durch Abschluss der finalen Boss-Welle (nicht durch Timer).
extends WaveArenaMain

const BOSS_WAVE_TIMES:     Array[float]  = [180.0, 360.0, 540.0]
const BOSS_WAVE_TYPES:     Array[String] = ["merger_megalith_boss", "board_member_construct_boss", "reorg_committee_boss"]
const BOSS_WAVE_HP_MULT:   Array[float]  = [1.0, 1.0, 1.0]
const BOSS_WAVE_SCALE:     Array[float]  = [1.0, 1.0, 1.0]
const BOSS_ANNOUNCE_KEYS: Array[String] = [
	"BOSS_BANNER_CEO_0",
	"BOSS_BANNER_CEO_1",
	"BOSS_BANNER_CEO_2",
]

const ENEMY_SCENES: Dictionary = {
	## Trash-Pool (9) — Ranged / Melee / Tank / Support, je distinkt, keine Dubletten
	"ceo_exec_assistant":    preload("res://scenes/enemies/03_ceo/ceo_exec_assistant.tscn"),  # Ranged-Starter
	"ceo_luxury_drone":      preload("res://scenes/enemies/03_ceo/ceo_luxury_drone.tscn"),     # Ranged, flink
	"ceo_shareholder":       preload("res://scenes/enemies/03_ceo/ceo_shareholder.tscn"),      # Ranged, Glass-Cannon-Sniper
	"ceo_lobbyist":          preload("res://scenes/enemies/03_ceo/ceo_lobbyist.tscn"),         # Ranged, Heavy-Laser
	"ceo_hr_inquisitor":     preload("res://scenes/enemies/03_ceo/ceo_hr_inquisitor.tscn"),    # Melee-Basis
	"ceo_corporate_espion":  preload("res://scenes/enemies/03_ceo/ceo_corporate_espion.tscn"), # Melee, flink
	"ceo_portfolio":         preload("res://scenes/enemies/03_ceo/ceo_portfolio.tscn"),        # Tank, leicht
	"ceo_boardroom_bouncer": preload("res://scenes/enemies/03_ceo/ceo_boardroom_bouncer.tscn"),# Tank, Wand (HP420)
	"ceo_profit_prophet":    preload("res://scenes/enemies/03_ceo/ceo_profit_prophet.tscn"),   # Support (einziger Buffer)
	## Elite (3) — Spreizung: langsam-fern / aggressiv-nah / flink-ausweichend
	"ceo_kapitalblock":      preload("res://scenes/enemies/03_ceo/ceo_kapitalblock.tscn"),     # Slow-Artillerie
	"ceo_bodyguard":         preload("res://scenes/enemies/03_ceo/ceo_bodyguard.tscn"),        # Enforcer-Tank
	"ceo_tax_evader":        preload("res://scenes/enemies/03_ceo/ceo_tax_evader.tscn"),       # flinker Melee-Enforcer
	## Bosse
	"merger_megalith_boss":        preload("res://scenes/enemies/03_ceo/merger_megalith_boss.tscn"),
	"board_member_construct_boss": preload("res://scenes/enemies/03_ceo/board_member_construct_boss.tscn"),
	"reorg_committee_boss":        preload("res://scenes/enemies/03_ceo/reorg_committee_boss.tscn"),
}

const SPAWN_DISTANCE_MIN: float = 400.0
const SPAWN_DISTANCE_MAX: float = 600.0
const MAX_ENEMIES: int = 75


func _get_max_enemies() -> int:
	return MAX_ENEMIES

## Abstand der Watchdog-Prüfung gegen einen verwaisten Boss-Zähler (siehe _watchdog_bosses_alive).
const BOSS_WATCHDOG_INTERVAL: float = 2.0

var _boss_wave_index: int = 0
var _bosses_alive: int = 0
var _boss_watchdog_accum: float = 0.0
var _ceo_floor: CeoFloor = null
var _glow_tween: Tween = null


func _ready() -> void:
	_apply_biome_data(&"ceo")
	super._ready()


## ─── WaveArenaMain Overrides ───

func _get_wave_duration() -> float:
	return 9999.0  # Kein Auto-Complete — Victory nur durch Boss-Kill

func _get_spawn_interval_start() -> float:
	return 1.8

func _get_spawn_interval_min() -> float:
	return 0.5

func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES

func _create_floor() -> Node2D:
	_ceo_floor = CeoFloor.new()
	return _ceo_floor

func _create_decorator() -> ArenaRoomDecorator:
	var deco := ArenaRoomDecorator.new()
	## Explizite Pfade — DirAccess-Listing für res:// in Godot-4-Release-Builds unzuverlässig
	## Dekorationen: CEO Props-Set A (Möbel, Relikte, Deko-Objekte)
	deco.asset_paths = [
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_01.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_02.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_03.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_04.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_06.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_07.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_08.png",
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_a_sliced/ceo_props_a_obj_09.png",
	]
	## Destructibles: obj_05 aus beiden Sets (A→HEALTH, B→XP)
	deco.destructible_paths = [
		"res://assets/biomes/03_ceo/destructibles/ceo_props_a_obj_05.png",
		"res://assets/biomes/03_ceo/destructibles/ceo_props_b_obj_05.png",
	]
	deco.water_dispenser_files = PackedStringArray(["ceo_props_a_obj_05"])
	deco.snack_machine_files   = PackedStringArray(["ceo_props_b_obj_05"])
	deco.target_world_size    = 72.0
	deco.decoration_density   = 0.85
	deco.spawn_radius         = 1400.0
	## CEO-Schreibtisch-Cluster: isometrischer Mahagoni-Schreibtisch (646×596px → ~130px breit)
	## density=2: jede zweite Zone bekommt einen Cluster (öfter als Büro mit 3)
	## row_range=(1,2): hauptsächlich 1–2 Reihen für raumhohe Tisch-Reihen
	## col_range=(3,8): 3–8 Tische nebeneinander pro Reihe
	deco.desk_asset_paths  = [
		"res://assets/biomes/03_ceo/tiles/slices/ceo_props_b_sliced/ceo_props_b_obj_03.png",
	]
	deco.desk_cluster_grid_size = 950.0   ## CEO: größere Zonen = sparsamer, exklusiver Look
	deco.desk_cluster_density   = 2
	deco.desk_spacing         = 95.0    ## CEO-Desk: ~109px Breite bei scale_mult=1.5 → leicht überlappend
	deco.desk_scale_mult      = 1.5
	## Isometrische Diagonale: iso_y_step = spacing * 0.5 (2:1-Verhältnis)
	deco.desk_iso_y_step      = 47.0
	deco.desk_col_range       = Vector2i(3, 8)
	deco.desk_row_range       = Vector2i(1, 2)
	return deco


func _on_arena_ready() -> void:
	add_to_group("wave_arena")  # damit aufteilende Bosse (Reorg-Mitose) sich registrieren koennen
	if _ceo_floor:
		_ceo_floor.generate_patsys()
	_show_arena_intro(
		Loc.t("BIOME_3_NAME"),
		Loc.t("BIOME_3_SUBTITLE"),
		Color(1.0, 0.78, 0.1)
	)


## Keine physischen Waende — offene Arena wie Buero-Komplex.
func _setup_walls() -> void:
	pass


## Kamera frei alle 4 Seiten (kein Top/Bottom-Limit).
func _setup_camera() -> void:
	if not _get_wrap_map_id().is_empty():
		return
	ArenaBootstrap.setup_camera(player, -100000, 100000, -100000, 100000)


## 360-Grad-Spawn um den Spieler herum (wie Buero-Arena).
func _get_wrap_map_id() -> String:
	return "03_ceo"


func _exit_tree() -> void:
	if is_instance_valid(_glow_tween):
		_glow_tween.kill()
		_glow_tween = null
	super._exit_tree()


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	if not is_instance_valid(player):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return player.global_position + Vector2(cos(angle), sin(angle)) * dist


## Progressives Spawn-System: 9 Trash (bis t=200) + 3 Elite (ab t=280), 3 Boss-Wellen bis 540s.
func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= _scaled_cap(MAX_ENEMIES):
		return
	var types: Array[String] = ["ceo_exec_assistant", "ceo_hr_inquisitor"]  # Ranged + Melee Starter
	if _wave_timer > 45.0:
		types.append("ceo_luxury_drone")     # flinker Ranged-Harasser
		types.append("ceo_corporate_espion") # flinker Melee-Rusher
	if _wave_timer > 90.0:
		types.append("ceo_shareholder")      # Glass-Cannon-Sniper
		types.append("ceo_profit_prophet")   # Support
	if _wave_timer > 135.0:
		types.append("ceo_lobbyist")         # Heavy-Laser
		types.append("ceo_portfolio")        # leichter Tank
	if _wave_timer > 200.0:
		types.append("ceo_boardroom_bouncer")# Wand-Tank (HP420)
	if _wave_timer > 280.0:
		## Elite-Trio — spät gated, analog ehemals Kapitalblock
		types.append("ceo_kapitalblock")
		types.append("ceo_bodyguard")
		types.append("ceo_tax_evader")
	var type_name: String = types[randi() % types.size()]
	# Phase 2: Koop — Host repliziert Trash via Basis-Helfer (deterministischer Enemy_<seq> + RPC);
	# Clients erreichen das nie (Spawn-Gate in WaveArenaMain._process). SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		_coop_enemy_seq += 1
		_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
		return
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene or not is_instance_valid(room):
		return
	var enemy: Node = scene.instantiate()
	room.add_child(enemy)  # EnemyBase._ready() applies enemy_hp_multiplier
	enemy.global_position = _get_spawn_position()


## Kein Auto-Complete — Victory wird durch _on_boss_died() ausgeloest.
func _on_wave_complete() -> void:
	pass


## ─── Boss-Wellen-System ───

func _get_next_boss_time() -> float:
	if _boss_wave_index < BOSS_WAVE_TIMES.size() and _bosses_alive == 0:
		return BOSS_WAVE_TIMES[_boss_wave_index]
	return -1.0


func _process(delta: float) -> void:
	super._process(delta)
	if not _wave_active:
		return
	# Phase 2: Boss-Spawn host-gaten (analog server_room) — sonst spawnt JEDER Peer eine
	# eigene Boss-Welle. Clients erhalten die Bosse via _rpc_spawn_boss. Auch _boss_wave_index
	# inkrementiert so nur host-seitig (Clients zaehlen keine Wellen).
	if CoopManager.is_coop() and not (CoopManager.is_host() and CoopManager.all_peers_arena_ready()):
		return
	if _boss_wave_index < BOSS_WAVE_TIMES.size():
		if _wave_timer >= BOSS_WAVE_TIMES[_boss_wave_index]:
			# Playtest 20.07.26 "Penthouse-Endboss spawnt nicht": der Index wurde frueher
			# UNBEDINGT hochgezaehlt. Schlug der Spawn fehl (fehlende Szene, im Koop ein
			# fehlgeschlagener _coop_spawn_boss), galt die Welle trotzdem als abgehandelt.
			# Passierte das bei der LETZTEN Welle waehrend kein Boss mehr lebte, konnte
			# _on_boss_died() nie wieder feuern — die Arena lief endlos weiter, ohne
			# Boss und ohne Victory. Jetzt zaehlt nur ein tatsaechlicher Spawn hoch,
			# ein Fehlschlag wird im naechsten Frame erneut versucht.
			if _spawn_boss_wave(_boss_wave_index):
				_boss_wave_index += 1
	elif _bosses_alive > 0:
		_watchdog_bosses_alive(delta)


## Zweite Absicherung gegen den Hard-Lock: Victory haengt ausschliesslich am
## tree_exiting-Callback der Bosse. Geht ein Boss-Node verloren, ohne dass der Callback
## den Zaehler auf 0 bringt (Split-Klone, die ueber register_extra_boss mitgezaehlt
## werden, sind hier die Risikoquelle), bleibt die Arena unabschliessbar.
## Deshalb periodisch gegen den echten Szenenbaum abgleichen.
func _watchdog_bosses_alive(delta: float) -> void:
	_boss_watchdog_accum += delta
	if _boss_watchdog_accum < BOSS_WATCHDOG_INTERVAL:
		return
	_boss_watchdog_accum = 0.0
	var tree := get_tree()
	if not tree:
		return
	for node in tree.get_nodes_in_group("boss"):
		if is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion():
			return
	push_warning("[CeoArena] Boss-Zaehler stand auf %d, aber kein Boss mehr im Baum — Victory erzwungen." % _bosses_alive)
	_bosses_alive = 0
	_wave_active = false
	_trigger_victory()


## Gibt true zurueck, wenn tatsaechlich ein Boss gespawnt wurde.
func _spawn_boss_wave(idx: int) -> bool:
	# Phase 2: Koop — Host spawnt + repliziert Boss via Basis-Helfer; SP-Pfad unten unveraendert.
	if CoopManager.is_coop():
		return _spawn_boss_wave_coop(idx)
	var scene: PackedScene = ENEMY_SCENES.get(BOSS_WAVE_TYPES[idx])
	if not scene or not is_instance_valid(room):
		push_error("[CeoArena] Boss-Szene fehlt: %s" % BOSS_WAVE_TYPES[idx])
		return false
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss: Node = scene.instantiate()
	if not boss:
		return false
	if boss is Node2D:
		(boss as Node2D).position = spawn_pos
	room.add_child(boss)
	_bosses_alive += 1
	MusicManager.play_boss()
	if is_instance_valid(boss) and boss is Node2D:
		(boss as Node2D).global_position = spawn_pos
	var scale_val: float = BOSS_WAVE_SCALE[idx]
	if scale_val != 1.0:
		boss.scale = Vector2(scale_val, scale_val)
	# EnemyBase._ready() already scales max_hp by RunManager.enemy_hp_multiplier.
	# Here we apply only the per-wave boss multiplier on top.
	var hp_mult: float = BOSS_WAVE_HP_MULT[idx]
	if hp_mult != 1.0 and boss.has_node("HealthComponent"):
		var hc := boss.get_node("HealthComponent") as HealthComponent
		if hc:
			hc.set_max_hp(hc.max_hp * hp_mult, true)
	# Counter exakt ueber tree_exiting (feuert genau einmal beim Tod/Entfernen). KEIN zusaetzliches
	# hc.died → sonst Doppel-Decrement, was mit aufteilenden Bossen (Reorg-Mitose) bricht.
	boss.tree_exiting.connect(_on_boss_died)
	_apply_boss_glow(boss)
	_show_boss_label(Loc.t(BOSS_ANNOUNCE_KEYS[idx]) if Loc else BOSS_ANNOUNCE_KEYS[idx])
	return true


## Phase 2: Koop-Variante von _spawn_boss_wave. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert den Boss (Basis _coop_spawn_boss); Sieg-Connect/Glow nur host.
## Clients bauen den Boss via _rpc_spawn_boss (ohne died-Connect) → host-autoritative Victory.
func _spawn_boss_wave_coop(idx: int) -> bool:
	var spawn_pos := _get_boss_spawn_position(Vector2(0.0, -300.0), 52.0)
	var boss := _coop_spawn_boss(BOSS_WAVE_TYPES[idx], spawn_pos, BOSS_WAVE_SCALE[idx], BOSS_WAVE_HP_MULT[idx])
	if not boss:
		return false
	_bosses_alive += 1
	MusicManager.play_boss()
	boss.tree_exiting.connect(_on_boss_died)
	_apply_boss_glow(boss)
	_show_boss_label(Loc.t(BOSS_ANNOUNCE_KEYS[idx]) if Loc else BOSS_ANNOUNCE_KEYS[idx])
	return true


func _apply_boss_glow(boss: Node) -> void:
	var spr := boss.get_node_or_null("Sprite") as Node2D
	if not spr:
		spr = boss.get_node_or_null("Sprite2D") as Node2D
	if not spr:
		return
	if is_instance_valid(_glow_tween):
		_glow_tween.kill()
		_glow_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		(spr as CanvasItem).modulate = Color(1.3, 0.75, 0.12, 1.0)
		return
	_glow_tween = (spr as CanvasItem).create_tween().set_loops()
	_glow_tween.tween_property(spr, "modulate", Color(1.6, 0.9, 0.2, 1.0), 0.7).set_ease(Tween.EASE_IN_OUT)
	_glow_tween.tween_property(spr, "modulate", Color(1.1, 0.6, 0.05, 1.0), 0.7).set_ease(Tween.EASE_IN_OUT)


## Von aufteilenden Bossen (Reorg-Mitose) aufgerufen: Klon in den Boss-Counter aufnehmen,
## damit Victory erst feuert, wenn ALLE Klone tot sind.
## PHASE-3-TODO (Koop): Der Mitose-Klon wird host-seitig via EnemyBase.spawn_into_scene erzeugt
## (NICHT ueber _coop_spawn_boss) → er repliziert NICHT zu Clients (kein Enemy_<seq>/Synchronizer).
## Der Host zaehlt ihn korrekt → host-autoritative Victory bleibt richtig; Clients sehen den
## Split-Klon aber nicht. Volle Klon-Replikation = Phase 3.
func register_extra_boss(boss: Node) -> void:
	if not is_instance_valid(boss):
		return
	_bosses_alive += 1
	boss.tree_exiting.connect(_on_boss_died)


func _on_boss_died() -> void:
	if _transitioning or not is_inside_tree():
		return
	_bosses_alive = maxi(_bosses_alive - 1, 0)
	if _bosses_alive > 0:
		return
	if is_instance_valid(_glow_tween):
		_glow_tween.kill()
		_glow_tween = null
	if _boss_wave_index >= BOSS_WAVE_TIMES.size():
		_wave_active = false
		_trigger_victory()
	else:
		_coop_sync_boss_music(false)
		var rem_min := maxi(1, int(ceilf(maxf(0.0, BOSS_WAVE_TIMES[_boss_wave_index] - _wave_timer) / 60.0)))
		_show_boss_label((Loc.t("BOSS_BANNER_CEO_DEFEATED") if Loc else "CHEF BESIEGT! NAECHSTE WELLE IN %d MIN") % rem_min)


func _trigger_victory() -> void:
	if _transitioning:
		return
	# Phase 2: Im Koop entscheidet nur der Host den Victory-Uebergang; alle Peers laden synchron.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	if MetaProgression and MetaProgression.max_unlocked_biome < 3:
		MetaProgression.max_unlocked_biome = 3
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
	await tree.create_timer(5.0, true, false, true).timeout  # 5s nach letztem Reorg-Klon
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
	label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.1))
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

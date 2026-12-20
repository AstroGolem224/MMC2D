## Arena-Modus: Vampire Survivors Style — ein Raum, Wellen, 3 Boss-Zyklen.
## Boss-Wellen: 3 Min (1 Boss), 6 Min (2 Bosse), 9 Min (3 Bosse).
## Letzte Boss-Welle besiegt → Endless Mode (Endlos-Wellen mit steigender Schwierigkeit).
##
## Subklasse von WaveArenaMain (wie alle Biome). Überschreibt _ready/_process KOMPLETT
## (ruft KEIN super) → das bespoke Office-Gameplay (offene Arena, 360°-Spawn, 3 Boss-Wellen,
## Endless-Mode) bleibt unverändert. Geerbte Koop-Helfer (_setup_koop_players,
## _spawn_enemy_coop, _coop_or_local_change_scene …) werden erst in der Koop-Phase verdrahtet.
extends WaveArenaMain

const ENEMY_SCENES: Dictionary = {
	"cubicle_drone": preload("res://scenes/enemies/01_office/cubicle_drone.tscn"),
	"office_drone": preload("res://scenes/enemies/01_office/office_drone.tscn"),
	"spam_bot": preload("res://scenes/enemies/01_office/spam_bot.tscn"),
	"patch_tuesday": preload("res://scenes/enemies/01_office/patch_tuesday.tscn"),
	"firewall": preload("res://scenes/enemies/01_office/firewall.tscn"),
	"clipboard_karen": preload("res://scenes/enemies/01_office/clipboard_karen.tscn"),
	"corpo_agent": preload("res://scenes/enemies/01_office/corpo_agent.tscn"),
	"ceo_mech": preload("res://scenes/enemies/01_office/ceo_mech.tscn"),
	"abteilungsleiter": preload("res://scenes/enemies/01_office/abteilungsleiter.tscn"),
	"printer_elite": preload("res://scenes/enemies/01_office/printer_elite.tscn"),
	"printer_jam_boss": preload("res://scenes/enemies/01_office/printer_jam_boss.tscn"),
	"abteilungsleiter_boss": preload("res://scenes/enemies/01_office/abteilungsleiter_boss.tscn"),
	"corpo_drone": preload("res://scenes/enemies/01_office/corpo_drone.tscn"),
	"hr_manager": preload("res://scenes/enemies/01_office/hr_manager.tscn"),
	"compliance_officer": preload("res://scenes/enemies/01_office/compliance_officer.tscn"),
	"performance_reviewer": preload("res://scenes/enemies/01_office/performance_reviewer.tscn"),
	"hopper_zecke": preload("res://scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn"),
	"fleischwolf_ki": preload("res://scenes/enemies/shared/fleischwolf_ki.tscn"),
}


## 3 Boss-Wellen: Welle 1 = 1 Boss normal, Welle 2 = 1 Boss +50% HP, Welle 3 = 2 Bosse normal
const BOSS_WAVE_TIMES: Array[float]  = [180.0, 360.0, 540.0]
const BOSS_WAVE_COUNTS: Array[int]   = [1, 1, 2]
const BOSS_WAVE_HP_MULT: Array[float] = [1.0, 1.5, 1.0]
const BOSS_WAVE_TYPES: Array[String] = ["printer_jam_boss", "abteilungsleiter_boss", "ceo_mech"]

## Spawn-Skalierung ueber 9 Minuten
const SPAWN_INTERVAL_START: float = 1.8
const SPAWN_INTERVAL_MIN: float   = 0.5
const MAX_ENEMIES: int            = 86
const CLIPBOARD_KAREN_MAX_ALIVE: int = 3
const SPAWN_DISTANCE_MIN: float   = 400.0
const SPAWN_DISTANCE_MAX: float   = 600.0
const MAX_XP_GEMS: int            = 80

## Endless Mode: nach finalem Boss
const ENDLESS_WAVE_INTERVAL: float       = 40.0   # Neue Schwierigkeitsstufe alle 40s
const ENDLESS_HP_SCALE_PER_WAVE: float   = 0.25   # +25% HP pro Welle
const ENDLESS_SPAWN_BOOST_PER_WAVE: float = 0.07  # Spawn-Intervall -7% pro Welle
const ENDLESS_MAX_ENEMIES: int           = 90     # Mehr Gegner moeglich
## R5-SPAWN-01: Max. Instanziierungen pro Frame — der Rest der Welle wandert in
## _pending_wave_spawns und wird in den Folge-Frames nachgezogen (Burst-Spike weg,
## Wellen-Gesamtgroesse unveraendert).
const MAX_SPAWNS_PER_FRAME: int = 3
const ENDLESS_ELITE_TYPES: Array[String] = [
	"abteilungsleiter", "clipboard_karen", "corpo_agent", "printer_elite",
	"hr_manager", "compliance_officer", "performance_reviewer"
]

const _FIRST_RUN_OVERLAY := preload("res://scripts/ui/first_run_overlay.gd")
## _ARENA_FONT von WaveArenaMain geerbt.

var _gem_cleanup_timer: float = 0.0
var _arena_timer: float       = 0.0
## _spawn_timer von WaveArenaMain geerbt.
var _boss_wave_index: int     = 0   # Index der naechsten Boss-Welle
var _bosses_alive: int        = 0   # Aktuell lebende Bosse
var _enemies_killed: int      = 0
var _current_wave: int        = 0
## _upgrade_manager / _xp_manager von WaveArenaMain geerbt.
## Ankuendigungs-Schwellen zwischen Boss-Wellen
var _wave_thresholds: Array[float] = [0.0, 90.0, 270.0, 450.0]

## R5-SPAWN-01: Rest-Warteschlange der aktuellen Spawn-Welle (wird pro Frame
## mit max. MAX_SPAWNS_PER_FRAME abgebaut; naechster Timer-Tick ueberschreibt).
var _pending_wave_spawns: int = 0

## Endless Mode State
var _endless_mode: bool          = false
var _endless_wave: int           = 0
var _endless_wave_timer: float   = 0.0
var _endless_hp_multiplier: float = 1.0

## _transitioning (Guard gegen Victory/Death-Race) von WaveArenaMain geerbt.

## Despawn-Watchdog (Playtest 2026-06-12: CEO-Mech verschwand ohne zu sterben und
## _bosses_alive blieb haengen — Biom war nicht abschliessbar). Die "boss"-Gruppe
## ist die Wahrheit; haengt der Zaehler, wird er nach 2s Leere resynct.
var _boss_watchdog_timer: float = 0.0

## room / player von WaveArenaMain geerbt ($Room bzw. $Room/Player).
@onready var room_manager: RoomManager = $Room/RoomManager
var _hover_probe: Node2D


func _ready() -> void:
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# Phase 3.4: Arena in Gruppe "wave_arena" → Death-Spawn-Mobs/Split-Bosse finden sie für die
	# Koop-Klon-Replikation (_coop_spawn_split_boss).
	add_to_group("wave_arena")
	if RunManager:
		## SWARM-ARCH-05: character_id von der Szenen-Ebene injizieren (bricht
		## den Autoload-Zyklus GameManager <-> RunManager).
		if GameManager and GameManager.selected_character:
			RunManager.start_run(StringName(GameManager.selected_character.character_id))
		else:
			push_warning("Cannot start run: No character selected")
		if EventBus:
			# Phase 2 Koop: HP/Schaden host-autoritativ berechnen + broadcasten; Clients lesen Cache.
			if not CoopManager.is_coop() or CoopManager.is_host():
				var arena_scale := 1.0 + RunManager.arena_index * 0.25
				var diff_mult := SettingsManager.get_difficulty_mult() if SettingsManager else 1.0
				RunManager.enemy_hp_multiplier = arena_scale * diff_mult * RunManager.enemy_hp_arena_factor * RunManager.BALANCE_ENEMY_THREAT_MULT
				# Schadensmodell wie WaveArenaMain: multiplikativ nur diff_mult, Biom-Haerte
				# additiv via biome_damage_bonus (Biom 1 = Index 0 = +0). Das alte multiplikative
				# Modell (~2.9x) machte Biom 1 haerter als alle folgenden Biome.
				RunManager.enemy_damage_multiplier = diff_mult
				RunManager.biome_damage_bonus = 0.0
				_reset_time_scaling()
				# PT-04: siehe wave_arena_main — der emit war ein No-op (XPManager existiert
				# zu diesem Zeitpunkt noch nicht). biome_xp_multiplier wird von add_xp()
				# direkt gelesen.
				RunManager.biome_xp_multiplier = arena_scale
				if CoopManager.is_coop():
					CoopManager.host_broadcast_run_state()
	if GameManager:
		if GameManager.game_mode != "random" and GameManager.game_mode != "endless":
			GameManager.game_mode = "arena"
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	# Phase 2 Koop: Roster-Player (per-Spieler-Progression via M4); SP-Setup nur im SP.
	if CoopManager.is_coop():
		_setup_koop_players()
	else:
		_setup_player()
		if GameManager and GameManager.game_mode == "random":
			_apply_random_start_weapon()
		_setup_upgrade_manager()
		# SEC-03: debug overrides only in debug builds — prevents production cheats.
		if OS.is_debug_build() and RunManager and (RunManager.debug_weapon_slots.size() > 0 or RunManager.debug_powerups.size() > 0):
			RunManager.apply_debug_overrides(player, _upgrade_manager)
		_setup_xp_manager()
		_setup_magnet()
	_setup_music()
	_setup_floor()
	_setup_decorator()
	ArenaBootstrap.setup_camera(player, -100000, 100000, -100000, 100000)
	# First-Run Tutorial Overlay
	if MetaProgression and MetaProgression.runs_completed == 0:
		var overlay: Node = _FIRST_RUN_OVERLAY.new()
		add_child(overlay)
	if EventBus:
		EventBus.player_died.connect(_on_player_died)
		EventBus.enemy_killed.connect(_on_enemy_killed)
		EventBus.advance_room_requested.connect(_on_upgrade_chosen)
		EventBus.player_leveled_up.connect(_on_player_leveled_up)
		EventBus.weapon_chosen.connect(_on_weapon_chosen)
		EventBus.weapon_choice_recycled.connect(_offer_upgrade)
	# Phase 3.2 Koop: Run-Ende erst bei „alle Spieler down" (statt Erst-Tod).
	if CoopManager.is_coop() and not CoopManager.all_players_down.is_connected(_on_player_died):
		CoopManager.all_players_down.connect(_on_player_died)
	# M5 Disconnect: Host weg → zurück ins Hauptmenü.
	if CoopManager.is_coop() and not CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.connect(_on_coop_session_ended)
	_show_arena_intro(Loc.t("BIOME_1_NAME"), Loc.t("BIOME_1_SUBTITLE"), Color(0.25, 0.55, 1.0))
	_hover_probe = preload("res://scripts/systems/hover_name_probe.gd").new()
	_hover_probe.name = "HoverNameProbe"
	add_child(_hover_probe)
	var hud_node := find_child("HUD", true, false)
	if hud_node and hud_node is MMCHud:
		_hover_probe.setup(hud_node)
	# Phase 2 Koop: Arena-Ready an Host melden (Spawn-Gate). Im SP No-op.
	CoopManager.notify_arena_ready()
	_setup_map_quests()


func _exit_tree() -> void:
	if EventBus:
		if EventBus.enemy_killed.is_connected(_on_enemy_killed):
			EventBus.enemy_killed.disconnect(_on_enemy_killed)
		if EventBus.advance_room_requested.is_connected(_on_upgrade_chosen):
			EventBus.advance_room_requested.disconnect(_on_upgrade_chosen)
	super()


func _show_arena_intro(title: String, subtitle: String, accent: Color) -> void:
	var font: FontFile = _ARENA_FONT
	if not font:
		return
	var ui_layer := get_node_or_null("UI") as CanvasLayer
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
	if ui_layer:
		ui_layer.add_child(overlay)
		ui_layer.move_child(overlay, 0)
	else:
		add_child(overlay)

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


func _apply_random_start_weapon() -> void:
	ArenaBootstrap.apply_random_start_weapon(player)


func _setup_upgrade_manager() -> void:
	_upgrade_manager = ArenaBootstrap.setup_upgrade_manager(self, player)


func _setup_xp_manager() -> void:
	_xp_manager = ArenaBootstrap.setup_xp_manager(self)


func _setup_magnet() -> void:
	ArenaBootstrap.setup_magnet(player)


func _setup_music() -> void:
	## Globale Fallback-Tracks (insb. boss_tracks) zuerst befuellen, dann Büro-spezifische
	## Overrides aus buero.tres anwenden (analog wave_arena_main.gd).
	MusicManager.use_global_fallback()
	var bd = ResourceLoader.load("res://data/biome_dashboard/biomes/buero.tres")
	if bd and bd.get("arena_tracks") and not (bd.arena_tracks as Array).is_empty():
		MusicManager.arena_tracks = (bd.arena_tracks as Array).duplicate()
	if bd and bd.get("boss_tracks") and not (bd.boss_tracks as Array).is_empty():
		MusicManager.boss_tracks = (bd.boss_tracks as Array).duplicate()
	MusicManager.play_arena()


func _get_wrap_map_id() -> String:
	return "01_buero"


func _setup_floor() -> void:
	if _setup_wrap_map("01_buero"):
		return
	## Alten Floor-Node entfernen falls vorhanden (z.B. statischer Szene-Floor).
	var old_floor := room.get_node_or_null("Floor")
	if old_floor:
		old_floor.visible = false
		room.remove_child(old_floor)
		old_floor.queue_free()
	var floor_node := OfficeBueroFloor.new()
	floor_node.name = "BueroFloor"
	room.add_child(floor_node)


func _setup_decorator() -> void:
	if _wrap_map_data != null:
		var old_d := room.get_node_or_null("RoomDecorator")
		if old_d:
			room.remove_child(old_d)
			old_d.queue_free()
		return
	var old_deco := room.get_node_or_null("RoomDecorator")
	if old_deco:
		room.remove_child(old_deco)
		old_deco.queue_free()
	var deco := ArenaRoomDecorator.new()
	deco.name = "RoomDecorator"
	## Snack-Automat (unsliced1_v2_asset_09) → HEAL | Wasserspender (unsliced1_v2_asset_03) → XP
	deco.swap_special_drops = true
	## Explizite Pfade — DirAccess-Listing für res:// ist in Godot-4-Release-Builds unzuverlässig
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
	deco.desk_cluster_grid_size = 800.0   ## Zone pro 800px → ~20 Cluster in spawn_radius
	deco.desk_cluster_density   = 1       ## jede Zone bekommt einen Cluster
	deco.desk_col_range         = Vector2i(4, 9)
	deco.desk_row_range         = Vector2i(2, 5)
	deco.desk_spacing           = 90.0
	deco.desk_row_gap           = 85.0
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


func _setup_player() -> void:
	var char_data: CharacterData = GameManager.selected_character if GameManager and GameManager.selected_character else preload("res://resources/characters/klaus_data.tres")
	player = ArenaBootstrap.apply_character_data(room, player, char_data)
	if player is CharacterController and MetaProgression:
		MetaProgression.apply_meta_bonuses(player as CharacterController)
		if MetaProgression.has_start_upgrade():
			get_tree().create_timer(0.8).timeout.connect(_offer_upgrade, CONNECT_ONE_SHOT)



@onready var _office_hud: MMCHud = get_node_or_null("UI/HUD") as MMCHud

func _process(delta: float) -> void:
	_update_spectator_camera()
	if _transitioning:
		return
	_arena_timer += delta
	# Phase 2 Koop: Simulation (Spawn/Boss/Endless/Watchdog) host-autoritativ + erst nach Ready-Gate.
	# Clients erhalten Gegner/Bosse via RPC; HUD/Visuals laufen all-Peer. Im SP immer true.
	var _coop_sim := not CoopManager.is_coop() or (CoopManager.is_host() and CoopManager.all_peers_arena_ready())

	# Zeit-Scaling host-/SP-autoritativ aus dem (pause-sicheren) _arena_timer treiben.
	if _coop_sim:
		_advance_time_scaling(_arena_timer)

	if _endless_mode:
		if _office_hud:
			_office_hud.set_endless_wave(_endless_wave)
		_endless_wave_timer += delta
		if _coop_sim and _endless_wave_timer >= ENDLESS_WAVE_INTERVAL:
			_endless_wave_timer = 0.0
			_advance_endless_wave()
	else:
		if _office_hud:
			_office_hud.set_timer(_arena_timer)
		_check_wave_progression()
		# Naechste Boss-Welle pruefen (Phase 2 Koop: nur Host spawnt/zaehlt Boss-Wellen)
		if _coop_sim and _boss_wave_index < BOSS_WAVE_TIMES.size():
			if _arena_timer >= BOSS_WAVE_TIMES[_boss_wave_index]:
				_spawn_boss_wave(_boss_wave_index)
				_boss_wave_index += 1
		# Boss-Countdown (M5-Politur: Client nutzt host-gebroadcastete next-boss-time, da
		# _boss_wave_index/_bosses_alive nur host-seitig fortschreiten; SP/Host unverändert).
		if _office_hud:
			var next_t: float
			if CoopManager.is_coop() and not CoopManager.is_host():
				next_t = _coop_boss_next_t
			else:
				if _bosses_alive > 0 or _boss_wave_index >= BOSS_WAVE_TIMES.size():
					next_t = -1.0
				else:
					next_t = BOSS_WAVE_TIMES[_boss_wave_index]
				if CoopManager.is_coop() and CoopManager.is_host():
					_coop_boss_cd_accum += delta
					if _coop_boss_cd_accum >= 0.5:
						_coop_boss_cd_accum = 0.0
						rpc("_rpc_sync_boss_countdown", next_t)
			if next_t < 0.0:
				_office_hud.hide_boss_countdown()
			else:
				_office_hud.set_boss_countdown(next_t - _arena_timer)
		# Despawn-Watchdog: verschwindet ein Boss ohne hc.died (Playtest 2026-06-12,
		# CEO-Welle), bleibt _bosses_alive haengen und die Arena ist unabschliessbar.
		if _coop_sim and _bosses_alive > 0 and not _transitioning:
			_boss_watchdog_timer += delta
			if _boss_watchdog_timer >= 2.0:
				_boss_watchdog_timer = 0.0
				if _count_living_bosses() == 0:
					push_warning("ArenaMain: %d Boss(e) ohne Tod verschwunden (t=%.1f) — Zaehler resync, Welle wird abgeschlossen." % [_bosses_alive, _arena_timer])
					_bosses_alive = 1
					_on_boss_died()
		else:
			_boss_watchdog_timer = 0.0

	_gem_cleanup_timer += delta
	if _gem_cleanup_timer >= 2.0:
		_gem_cleanup_timer = 0.0
		_cleanup_gems()

	# Gegner-Spawn laeuft immer (Phase 2 Koop: nur Host spawnt; Clients erhalten Replikate)
	var debug_spawn_mult: float = BalanceDebugOverlay.get_spawn_rate_mult() if BalanceDebugOverlay else 1.0
	if debug_spawn_mult > 0.0:
		_spawn_timer -= delta * debug_spawn_mult
		if _spawn_timer <= 0.0:
			if _coop_sim:
				_spawn_enemy_wave()
			if _endless_mode:
				var boost_factor := clampf(1.0 - _endless_wave * ENDLESS_SPAWN_BOOST_PER_WAVE, 0.2, 1.0)
				_spawn_timer = maxf(0.2, SPAWN_INTERVAL_MIN * boost_factor)
			else:
				var progress := clampf(_arena_timer / BOSS_WAVE_TIMES.back(), 0.0, 1.0)
				_spawn_timer = lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_MIN, pow(progress, 0.5))
		elif _coop_sim and _pending_wave_spawns > 0:
			# R5-SPAWN-01: Rest der Welle ueber Folge-Frames nachziehen (max. 3/Frame)
			_drain_spawn_queue()


# R2-LOW-04 (LOWEND-04): Entity-Dichte-Skalierung am Quality-Preset. Kapselt den
# SettingsManager-Zugriff mit Null-Guard (1.0 = unverändert, falls Autoload fehlt,
# z.B. in isolierten Tests). Skaliert NUR die gleichzeitig-aktiv-Caps (Gegner,
# XP-Gems), kein Spawn-Timing. HIGH/CUSTOM → 1.0 (Caps exakt wie Basiswerte).
# LOWEND-R4-01: Im Koop bestimmt der schwaechste Peer die Dichte (worst-case ueber
# alle Peers, wie WaveArenaMain._scaled_cap) — das Office-Biom laeuft ueber diesen
# eigenen _process-Pfad und wuerde das Client-Preset sonst ignorieren.
func _density_scale() -> float:
	if CoopManager and CoopManager.is_coop():
		return CoopManager.get_min_density_scale()
	return SettingsManager.get_entity_density_scale() if SettingsManager else 1.0


func get_balance_debug_snapshot() -> Dictionary:
	var base_interval: float
	if _endless_mode:
		var boost_factor := clampf(1.0 - _endless_wave * ENDLESS_SPAWN_BOOST_PER_WAVE, 0.2, 1.0)
		base_interval = maxf(0.2, SPAWN_INTERVAL_MIN * boost_factor)
	else:
		var progress := clampf(_arena_timer / BOSS_WAVE_TIMES.back(), 0.0, 1.0)
		base_interval = lerpf(SPAWN_INTERVAL_START, SPAWN_INTERVAL_MIN, pow(progress, 0.5))
	var spawn_mult := BalanceDebugOverlay.get_spawn_rate_mult() if BalanceDebugOverlay else 1.0
	var base_cap := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
	var cap_mult := BalanceDebugOverlay.get_spawn_cap_mult() if BalanceDebugOverlay else 1.0
	return {
		"elapsed_s": _arena_timer,
		"base_interval_s": base_interval,
		"eff_interval_s": (base_interval / spawn_mult) if spawn_mult > 0.0 else INF,
		"enemies_alive": EnemyQueryCache.get_enemies().size() if EnemyQueryCache else 0,
		"enemy_cap": maxi(1, int(round(base_cap * _density_scale() * cap_mult))),
		"xp_level": _xp_manager.current_level if is_instance_valid(_xp_manager) else 1,
		"xp_current": _xp_manager.current_xp if is_instance_valid(_xp_manager) else 0,
		"xp_needed": _xp_manager.xp_to_next_level if is_instance_valid(_xp_manager) else 1,
		"arena_index": RunManager.arena_index if RunManager else 0,
	}


## Phase 2 Koop: Bridge fuer die geerbten Koop-Spawn-Helfer — _spawn_enemy_coop/_coop_spawn_boss
## loesen Szenen via _get_enemy_scenes() auf. Office-Trash UND -Bosse liegen in ENEMY_SCENES.
## Im SP ungenutzt (Office instanziiert direkt via ENEMY_SCENES.get(...)).
func _get_enemy_scenes() -> Dictionary:
	return ENEMY_SCENES


func _count_alive_of_scene(scene_path: String) -> int:
	var n: int = 0
	for e in EnemyQueryCache.get_enemies():
		if is_instance_valid(e) and e.scene_file_path == scene_path:
			n += 1
	return n


func _spawn_enemy_wave() -> void:
	# R5-SPAWN-01: Wellen-Groesse nur noch bestimmen und in die Warteschlange legen —
	# die eigentlichen Instanziierungen zieht _drain_spawn_queue() mit max.
	# MAX_SPAWNS_PER_FRAME pro Frame nach (statt bis zu 15 add_child im selben Frame).
	# Wellen-Groesse: normal skaliert ueber 9 Min; in Endless +2 pro Welle (max 15)
	if _endless_mode:
		_pending_wave_spawns = clampi(7 + _endless_wave, 7, 15)
	else:
		_pending_wave_spawns = clampi(roundi((1 + int(_arena_timer / 90.0)) * 1.375), 1, 11)
	_drain_spawn_queue()


## R5-SPAWN-01: Baut _pending_wave_spawns mit max. MAX_SPAWNS_PER_FRAME Spawns pro
## Aufruf (= pro Frame) ab. Cap-/Player-Guards verhalten sich wie der fruehere
## break/return-Pfad: Rest der Welle verfaellt (kein Nachholen sobald der Cap frei wird).
func _drain_spawn_queue() -> void:
	if _pending_wave_spawns <= 0:
		return
	var alive := EnemyQueryCache.get_enemies().size()
	var base_cap := ENDLESS_MAX_ENEMIES if _endless_mode else MAX_ENEMIES
	var spawn_cap_mult := BalanceDebugOverlay.get_spawn_cap_mult() if BalanceDebugOverlay else 1.0
	var max_e := maxi(1, int(round(base_cap * _density_scale() * spawn_cap_mult)))
	if alive >= max_e:
		_pending_wave_spawns = 0
		return
	if not player or not is_instance_valid(player):
		_pending_wave_spawns = 0
		return

	# Neue Gegner-Typen erscheinen ueber die ersten ~3.5 Minuten
	var types: Array[String] = ["cubicle_drone", "office_drone"]
	if _arena_timer > 45.0:
		types.append("spam_bot")
	if _arena_timer > 60.0:
		types.append("corpo_drone")
	if _arena_timer > 90.0:
		types.append("corpo_agent")
	if _arena_timer > 135.0:
		types.append("patch_tuesday")
	if _arena_timer > 165.0:
		types.append("firewall")
	if _arena_timer > 210.0:
		types.append("clipboard_karen")
	if _arena_timer > 270.0:
		types.append("abteilungsleiter")
		types.append("printer_elite")

	# In Endless Mode: alle Elite-Typen
	if _endless_mode:
		for elite in ENDLESS_ELITE_TYPES:
			if not types.has(elite):
				types.append(elite)

	## Clipboard-Karen darf nie mehr als CLIPBOARD_KAREN_MAX_ALIVE gleichzeitig spawnen.
	var karen_alive: int = _count_alive_of_scene(ENEMY_SCENES["clipboard_karen"].resource_path)

	var batch := mini(_pending_wave_spawns, MAX_SPAWNS_PER_FRAME)
	for i in range(batch):
		if alive >= max_e:
			_pending_wave_spawns = 0
			break
		_pending_wave_spawns -= 1
		var pool: Array[String] = types
		if karen_alive >= CLIPBOARD_KAREN_MAX_ALIVE and types.has("clipboard_karen"):
			pool = types.duplicate()
			pool.erase("clipboard_karen")
		if pool.is_empty():
			_pending_wave_spawns = 0
			break
		var type_name: String = pool.pick_random()
		var scene: PackedScene = ENEMY_SCENES.get(type_name)
		if not scene:
			continue
		if type_name == "clipboard_karen":
			karen_alive += 1
		# Phase 2 Koop: Host repliziert Trash via Basis-Helfer; Clients erreichen das nie
		# (Spawn-Gate in _process). SP-Pfad darunter unveraendert. (Endless-HP-Mult im Koop = Phase-3.)
		if CoopManager.is_coop():
			_coop_enemy_seq += 1
			_spawn_enemy_coop(type_name, _get_spawn_position(), _coop_enemy_seq)
			# M5-Politur: Endless-HP-Mult host-seitig auf den replizierten Gegner anwenden — der
			# Koop-Zweig sprang bisher per continue über den SP-Block unten. HP erreicht die Clients
			# via _rpc_sync_hp beim ersten Treffer. Nur host-relevant (Spawn-Gate ⇒ host-only).
			if _endless_mode and _endless_hp_multiplier > 1.0:
				var spawned := room.get_node_or_null("Enemy_%d" % _coop_enemy_seq)
				if spawned:
					var hc := spawned.get_node_or_null("HealthComponent") as HealthComponent
					if hc:
						hc.set_max_hp(roundi(hc.max_hp * _endless_hp_multiplier), true)
			alive += 1
			continue
		var enemy: Node = scene.instantiate()
		## HP-Skalierung zentral in EnemyBase._ready(); kein zweiter Faktor hier
		## (frueherer hc.max_hp *= enemy_hp_multiplier war toter Code vor add_child).
		room.add_child(enemy)
		enemy.global_position = _get_spawn_position()
		if _endless_mode and _endless_hp_multiplier > 1.0:
			var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
			if hc:
				hc.set_max_hp(roundi(hc.max_hp * _endless_hp_multiplier), true)
		alive += 1
	EnemyQueryCache.invalidate()


func _check_wave_progression() -> void:
	if _current_wave >= _wave_thresholds.size():
		return
	if _arena_timer >= _wave_thresholds[_current_wave]:
		_current_wave += 1
		if _current_wave > 1:
			_show_wave_announcement(_current_wave)


func _show_wave_announcement(wave: int) -> void:
	var texts: Dictionary = {
		2: Loc.t("ARENA_WAVE_2"),
		3: Loc.t("ARENA_WAVE_3"),
		4: Loc.t("ARENA_WAVE_4"),
	}
	var text: String = texts.get(wave, Loc.t("ARENA_WAVE_N") % wave)
	_show_label(text, 28, Color(1.0, 0.85, 0.2), false)


func _spawn_boss_wave(wave_idx: int) -> void:
	# Phase 2 Koop: Host spawnt + repliziert Bosse; SP-Pfad darunter unveraendert.
	if CoopManager.is_coop():
		_spawn_boss_wave_coop(wave_idx)
		return
	var count: int = BOSS_WAVE_COUNTS[wave_idx]
	var hp_mult: float = BOSS_WAVE_HP_MULT[wave_idx]
	var boss_type: String = BOSS_WAVE_TYPES[wave_idx]
	var boss_scene: PackedScene = ENEMY_SCENES.get(boss_type)
	if not boss_scene or not is_instance_valid(room):
		return
	var spawned: int = 0
	for i in range(count):
		var boss: Node = boss_scene.instantiate()
		if boss == null:
			continue
		room.add_child(boss)
		boss.global_position = _get_spawn_position()
		spawned += 1
		if boss.has_node("HealthComponent"):
			var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
			if hc:
				if hp_mult != 1.0:
					hc.set_max_hp(roundi(hc.max_hp * hp_mult), true)
				hc.died.connect(_on_boss_died)
				# Diagnose CEO-Mech-Despawn (Playtest 2026-06-12): loggen, wenn ein
				# Boss den Tree LEBEND verlaesst — der Watchdog repariert den Zaehler,
				# das Log liefert den Zeitpunkt fuer die Ursachensuche.
				boss.tree_exiting.connect(_on_boss_vanished.bind(boss, hc))
		else:
			boss.tree_exiting.connect(_on_boss_died)
	if spawned > 0:
		_bosses_alive += spawned
		MusicManager.play_boss()
		_show_boss_announcement(wave_idx, spawned)


## Phase 2: Koop-Variante von _spawn_boss_wave. Laeuft NUR host-seitig (Boss-Gate in _process).
## Host spawnt + repliziert jeden Boss via Basis _coop_spawn_boss (HP-Mult host-only); died-/
## Watchdog-Connect nur host. Clients bauen Bosse via _rpc_spawn_boss → host-autoritative Victory.
func _spawn_boss_wave_coop(wave_idx: int) -> void:
	var count: int = BOSS_WAVE_COUNTS[wave_idx]
	var hp_mult: float = BOSS_WAVE_HP_MULT[wave_idx]
	var boss_type: String = BOSS_WAVE_TYPES[wave_idx]
	var spawned: int = 0
	for i in range(count):
		# _coop_spawn_boss wendet hp_mult host-seitig an + repliziert; hier NICHT erneut anwenden.
		var boss := _coop_spawn_boss(boss_type, _get_spawn_position(), 1.0, hp_mult)
		if boss == null:
			continue
		spawned += 1
		if boss.has_node("HealthComponent"):
			var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
			if hc:
				hc.died.connect(_on_boss_died)
				boss.tree_exiting.connect(_on_boss_vanished.bind(boss, hc))
		else:
			boss.tree_exiting.connect(_on_boss_died)
	if spawned > 0:
		_bosses_alive += spawned
		MusicManager.play_boss()
		_show_boss_announcement(wave_idx, spawned)


func _count_living_bosses() -> int:
	var tree := get_tree()
	if not tree:
		return 0
	var n := 0
	for b in tree.get_nodes_in_group("boss"):
		if is_instance_valid(b) and not b.is_queued_for_deletion():
			n += 1
	return n


func _on_boss_vanished(boss: Node, hc: HealthComponent) -> void:
	if _transitioning or not is_inside_tree():
		return  # regulaerer Szenenwechsel/Teardown
	if is_instance_valid(hc) and hc.is_dead:
		return  # regulaerer Tod (via died gezaehlt)
	var bname := String(boss.name) if is_instance_valid(boss) else "<freed>"
	push_warning("ArenaMain: Boss '%s' verlaesst den Tree LEBEND (t=%.1f, alive=%d)" % [
		bname, _arena_timer, _bosses_alive])


func _show_boss_announcement(wave_idx: int, _count: int) -> void:
	var keys: Array[String] = ["ARENA_BOSS_1", "ARENA_BOSS_2", "ARENA_BOSS_3"]
	var text: String
	if wave_idx < keys.size():
		text = Loc.t(keys[wave_idx])
	else:
		text = Loc.t("ARENA_BOSS_N") % (wave_idx + 1)
	_show_label(text, 36, Color(1, 0.2, 0.1), true)
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_office_label", text, 36, Color(1, 0.2, 0.1), true)


func _show_label(text: String, font_size: int, color: Color, is_boss: bool) -> void:
	var label := Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_constant_override("outline_size", 3)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	if is_boss:
		label.anchors_preset = Control.PRESET_CENTER_TOP
		label.position = Vector2(-300, 50)
		label.custom_minimum_size = Vector2(600, 0)
	else:
		label.anchors_preset = Control.PRESET_CENTER
		label.position = Vector2(-200, -50)
		label.custom_minimum_size = Vector2(400, 0)
	var ui := get_node_or_null("UI")
	if ui:
		ui.add_child(label)
	else:
		add_child(label)
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	label.scale = Vector2.ONE if reduced_motion else Vector2(0.5, 0.5)
	var tween := label.create_tween()
	if not reduced_motion:
		tween.tween_property(label, "scale", Vector2.ONE, 0.2).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tween.tween_interval(2.5 if is_boss else 2.0)
	tween.tween_property(label, "modulate:a", 0.0, 0.5)
	tween.tween_callback(label.queue_free)


func _cleanup_gems() -> void:
	var tree := get_tree()
	if not tree:
		return
	var gems := tree.get_nodes_in_group("xp_gem")
	var gem_cap := maxi(1, int(round(MAX_XP_GEMS * _density_scale())))
	if gems.size() <= gem_cap:
		return
	var to_remove: int = gems.size() - gem_cap
	for i in range(to_remove):
		var g: Node = gems[i]
		if is_instance_valid(g):
			if g.has_method("release_to_pool"):
				g.call("release_to_pool")
			else:
				g.queue_free()


func _get_spawn_position() -> Vector2:
	if _wrap_map_data:
		return _get_wrap_spawn_position()
	var anchor := _get_living_anchor_player()
	if not is_instance_valid(anchor):
		return Vector2.ZERO
	var angle := randf() * TAU
	var dist := randf_range(SPAWN_DISTANCE_MIN, SPAWN_DISTANCE_MAX)
	return anchor.global_position + Vector2(cos(angle), sin(angle)) * dist


func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	_enemies_killed += 1


func _on_player_leveled_up(new_level: int) -> void:
	if _transitioning or not is_inside_tree():
		return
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


func _offer_upgrade() -> void:
	if _transitioning or not is_inside_tree() or not _upgrade_manager:
		return
	var choices := _upgrade_manager.generate_choices(3)
	if choices.is_empty():
		return
	var res_choices: Array[Resource] = []
	for c in choices:
		res_choices.append(c)
	if EventBus:
		EventBus.upgrade_choice_offered.emit(res_choices)


func _offer_weapon_choice() -> void:
	if _transitioning or not is_inside_tree():
		return
	if not is_instance_valid(player) or not _can_offer_weapon_choice():
		_offer_upgrade()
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


func _on_upgrade_chosen() -> void:
	pass


func _on_boss_died() -> void:
	if _transitioning:
		return  # Spieler bereits tot / Victory laeuft — kein Endless-Start/Label mehr
	if _bosses_alive <= 0:
		return  # Guard: bereits abgehandelt (z.B. HR Tribunal multi-member)
	_bosses_alive -= 1
	if _bosses_alive > 0:
		return  # Noch Bosse dieser Welle am Leben

	# Alle Bosse dieser Welle besiegt
	if _boss_wave_index >= BOSS_WAVE_TIMES.size():
		for enemy_raw: Variant in EnemyQueryCache.get_enemies():
			if not is_instance_valid(enemy_raw) or not (enemy_raw is Node):
				continue
			var enemy := enemy_raw as Node
			# Lebende Bosse nie wegsweepen — falls der Zaehler je zu frueh 0 erreicht,
			# darf der Trash-Sweep keinen Boss despawnen (Playtest 2026-06-12).
			if enemy.is_in_group("boss") and not enemy.is_queued_for_deletion():
				continue
			enemy.queue_free()
		# Endlosmodus nur wenn explizit gewählt, sonst Victory
		if GameManager and GameManager.game_mode == "endless":
			_start_endless_mode()
		else:
			_on_victory()
	else:
		# Zwischenwelle: Arena-Musik + kurze Pause
		_coop_sync_boss_music(false)
		var next_time := int(BOSS_WAVE_TIMES[_boss_wave_index] / 60.0)
		var defeated_txt := Loc.t("ARENA_BOSS_DEFEATED") % next_time
		_show_label(defeated_txt, 26, Color(0.4, 1.0, 0.5), false)
		if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
			rpc("_rpc_office_label", defeated_txt, 26, Color(0.4, 1.0, 0.5), false)


func _on_player_died() -> void:
	if _transitioning:
		return
	# Phase 2 Koop: nur Host entscheidet den Tod-Uebergang; Clients laden synchron via Host.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	if _endless_mode:
		if RunManager:
			RunManager.endless_waves_survived = _endless_wave
	if GameManager:
		GameManager.set_state(GameManager.GameState.DEAD)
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
	get_tree().paused = false
	_coop_or_local_change_scene("res://scenes/ui/death_screen.tscn")


func _start_endless_mode() -> void:
	_endless_mode = true
	_endless_wave = 0
	_endless_wave_timer = 0.0
	_endless_hp_multiplier = 1.0
	_coop_sync_boss_music(false)
	_show_label(Loc.t("ARENA_ENDLESS"), 36, Color(1.0, 0.5, 0.0), true)
	if _office_hud:
		_office_hud.set_endless_wave(0)
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_sync_endless", 0)


func _advance_endless_wave() -> void:
	_endless_wave += 1
	_endless_hp_multiplier = 1.0 + _endless_wave * ENDLESS_HP_SCALE_PER_WAVE
	if RunManager:
		RunManager.endless_waves_survived = _endless_wave
	var diff_pct := int(_endless_wave * ENDLESS_HP_SCALE_PER_WAVE * 100.0)
	_show_label(Loc.t("ARENA_ENDLESS_WAVE") % [
		_endless_wave,
		diff_pct,
		int(_endless_wave * ENDLESS_SPAWN_BOOST_PER_WAVE * 100.0)
	], 24, Color(1.0, 0.3, 0.2), false)
	if _office_hud:
		_office_hud.set_endless_wave(_endless_wave)
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		rpc("_rpc_sync_endless", _endless_wave)


@rpc("authority", "call_remote", "reliable")
func _rpc_office_label(text: String, font_size: int, color: Color, pulse: bool) -> void:
	if text.is_empty() or not is_inside_tree():
		return
	_show_label(text, clampi(font_size, 14, 48), color, pulse)


@rpc("authority", "call_remote", "reliable")
func _rpc_sync_endless(wave: int) -> void:
	if wave < 0 or not is_inside_tree():
		return
	_endless_mode = true
	_endless_wave = wave
	if RunManager:
		RunManager.endless_waves_survived = wave
	if wave == 0:
		if MusicManager:
			MusicManager.play_arena()
		_show_label(Loc.t("ARENA_ENDLESS"), 36, Color(1.0, 0.5, 0.0), true)
	else:
		var diff_pct := int(wave * ENDLESS_HP_SCALE_PER_WAVE * 100.0)
		_show_label(Loc.t("ARENA_ENDLESS_WAVE") % [
			wave,
			diff_pct,
			int(wave * ENDLESS_SPAWN_BOOST_PER_WAVE * 100.0)
		], 24, Color(1.0, 0.3, 0.2), false)
	if _office_hud:
		_office_hud.set_endless_wave(wave)


func _on_victory() -> void:
	if _transitioning:
		return
	# Phase 2 Koop: nur Host entscheidet den Victory-Uebergang; Clients laden synchron via Host.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_transitioning = true
	if GameManager:
		GameManager.set_state(GameManager.GameState.VICTORY)
	if RunManager:
		if _xp_manager:
			RunManager.xp_level = _xp_manager.current_level
			RunManager.xp_current = _xp_manager.current_xp
		RunManager.save_player_state(player)
		# VOR end_run() zaehlen, damit das Biom in die Run-Stats (Final-Reward biomes×25) eingeht.
		RunManager.biomes_completed += 1
		if RunManager.is_final_arena():
			RunManager.is_victory = true
			RunManager.end_run()
		else:
			RunManager.is_victory = false
			RunManager.complete_arena()
	# Naechstes Biom freischalten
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
	get_tree().paused = false
	_coop_or_local_change_scene("res://scenes/ui/victory_screen.tscn")


func _unhandled_input(event: InputEvent) -> void:
	# inspect_freeze (P) wird in HoverNameProbe gehandhabt (PROCESS_MODE_ALWAYS),
	# damit der Freeze auch im pausierten Zustand mit P wieder aufgehoben werden kann.
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed(&"pause"):
		if GameManager:
			if GameManager.is_paused:
				GameManager.resume_game()
			elif not GameManager.has_blocking_modal():
				GameManager.pause_game()

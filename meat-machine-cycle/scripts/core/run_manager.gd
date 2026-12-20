## RunManager — Pro-Run-Logik: Räume, Statistik, Boss/Miniboss-Rhythmus, Arena-Sequenz
## Zweck: Verwaltet einen Run über mehrere Arenen hinweg. Persistiert als Autoload über Scene-Changes.
## Abhängigkeiten: EventBus (Autoload).

extends Node

# ---- Arena-Sequenz (aus data/campaign_data.json geladen) ----
var ARENA_SEQUENCE: Array[String] = []
var ARENA_NAMES: Array[String] = []
const EVENT_ROOM_SCENE: String = "res://scenes/rooms/event_room.tscn"
var FINAL_ARENA_INDEX: int = 7

# ---- Run-State ----
var _run_active: bool = false
## GD-REV P2.2: stabile Run-Kennung (Session-monoton), gesetzt in start_run().
## Result-Screens verbuchen Rewards als Delta pro run_id (book_run_reward zahlt
## nur den Zuwachs der kumulativen Formel — Biom 2+ zahlt damit korrekt aus).
var run_id: int = 0
var current_room_index: int = 0
var rooms_cleared: int = 0
var kills_this_run: int = 0
var kills_this_room: int = 0
var bosses_killed: int = 0
var biomes_completed: int = 0
var run_start_time: float = 0.0
var total_damage_dealt: float = 0.0

# ---- Arena-State (persistiert über Scene-Changes) ----
var arena_index: int = 0
var hp_fraction_on_exit: float = 1.0
var applied_upgrade_ids: Array[StringName] = []
var biome_drops: Array[UpgradeData] = []
var xp_level: int = 1
var xp_current: int = 0

# ---- Economy (run-scoped) ----
var scrap: int = 0
var npc_rerolls_used: int = 0

# ---- Modifier (gesetzt durch Upgrades wie Hostile Takeover) ----
var enemy_hp_multiplier: float = 1.0
var enemy_damage_multiplier: float = 1.0
var biome_damage_bonus: float = 0.0
## Per-Biom-XP-Faktor (gesetzt vom Arena-Script). Normalisiert die XP-Ausbeute in Biomen
## mit vielen schwachen Low-HP-Gegnern (z.B. Cloud = 1.5), ohne Tankiness/Combat zu ändern.
var biome_xp_multiplier: float = 1.0
## Zeit-basiertes Gegner-Scaling (Time Pressure): aktueller Multiplikator, von allen
## Gegnern beim Spawn gelesen + per Minuten-Tick rückwirkend angewandt. Reset pro Biom
## in Arena._ready (zusätzlich zum Per-Run-Default unten). Im Koop host-autoritativ
## und via CoopManager-run_state an Clients gespiegelt.
var enemy_time_scale_mult: float = 1.0

## GD-REV P3.2: Balance-Faktoren aus BalanceConfig (einzige Quelle), in _ready() gesetzt.
## Defaults entsprechen den bisherigen Hardcodes; Arena-Scripts lesen die Faktoren von hier.
var BALANCE_ENEMY_THREAT_MULT: float = 0.9
var BALANCE_XP_FROM_GEMS_MULT: float = 1.1
var enemy_hp_arena_factor: float = 1.2
var enemy_damage_arena_factor: float = 3.2

# ---- Endless Mode ----
var endless_waves_survived: int = 0

# ---- Death Tracking ----
var last_damage_source: String = ""

# ---- Unlock Tracking (pro Run) ----
var ally_kills_this_run: int = 0
var event_rooms_this_run: int = 0
var max_combo_this_run: int = 0
var quests_completed_this_run: int = 0
var quest_elites_killed_this_run: int = 0
var selected_character_id: StringName = &""
var is_victory: bool = false

# ---- Biome-Selektion (nicht in start_run() resettet) ----
var selected_biome_scene: String = ""
var selected_biome_index: int = 0

# ---- Transitions-Flag: true nur bei echtem Inter-Arena-Übergang (advance_arena) ----
var is_arena_transition: bool = false

# ---- Waffen-Persistenz (Arena-Transition) ----
var saved_weapon_ids: Array[String] = []
## Nach „Waffe vergessen" (PUSS) auf true -> naechstes Level-Up bietet sofort Ersatzwaffe an.
var weapon_offer_pending: bool = false
var last_weapon_offer_level: int = 0

# ---- Debug Overrides (Editor/Debug-Builds, nicht in start_run() resettet) ----
var debug_override_character: String = ""
var debug_weapon_slots: Array[String] = []
var debug_powerups: Array[Dictionary] = []   # [{id: String, count: int}]

# GDD: Mini-Boss alle 5 Räume, Boss alle 10
const MINIBOSS_INTERVAL: int = 5
const BOSS_INTERVAL: int = 10


func _load_campaign_data() -> void:
	const PATH := "res://data/campaign_data.json"
	if not FileAccess.file_exists(PATH):
		push_error("[RunManager] data/campaign_data.json not found")
		return
	var parsed = JSON.parse_string(FileAccess.get_file_as_string(PATH))
	if not parsed is Dictionary:
		push_error("[RunManager] campaign_data.json: root must be an object")
		return
	if not parsed.has("arenas"):
		push_error("[RunManager] campaign_data.json: missing required key 'arenas'")
		return
	var arenas = parsed["arenas"]
	if not arenas is Array:
		push_error("[RunManager] campaign_data.json: 'arenas' must be an array")
		return
	ARENA_SEQUENCE.clear()
	ARENA_NAMES.clear()
	for i in arenas.size():
		var entry = arenas[i]
		if not entry is Dictionary:
			push_warning("[RunManager] campaign_data.json: arenas[%d] is not an object — skipped" % i)
			continue
		var scene: String = entry.get("scene", "")
		var name_val: String = entry.get("name", "")
		if scene.is_empty():
			push_warning("[RunManager] campaign_data.json: arenas[%d] missing 'scene' — skipped" % i)
			continue
		if name_val.is_empty():
			push_warning("[RunManager] campaign_data.json: arenas[%d] missing 'name' — skipped" % i)
			continue
		if not ResourceLoader.exists(scene):
			push_error("[RunManager] campaign_data.json: arenas[%d] scene not found: '%s' — skipped" % [i, scene])
			continue
		ARENA_SEQUENCE.append(scene)
		ARENA_NAMES.append(name_val)
	if ARENA_SEQUENCE.size() > 0:
		FINAL_ARENA_INDEX = ARENA_SEQUENCE.size() - 1
	else:
		push_error("[RunManager] campaign_data.json: no valid arena entries found")


## Scalar run-state defaults. Variablen hier eintragen, dann resettet _reset_state()
## sie automatisch — verhindert vergessene Resets beim Hinzufügen neuer Felder.
const _RUN_STATE_DEFAULTS: Dictionary = {
	"is_arena_transition": false,
	"current_room_index": 0,
	"rooms_cleared": 0,
	"kills_this_run": 0,
	"kills_this_room": 0,
	"bosses_killed": 0,
	"biomes_completed": 0,
	"arena_index": 0,
	"hp_fraction_on_exit": 1.0,
	"xp_level": 1,
	"xp_current": 0,
	"scrap": 0,
	"npc_rerolls_used": 0,
	"enemy_hp_multiplier": 1.0,
	"enemy_damage_multiplier": 1.0,
	"biome_damage_bonus": 0.0,
	"biome_xp_multiplier": 1.0,
	"enemy_time_scale_mult": 1.0,
	"endless_waves_survived": 0,
	"total_damage_dealt": 0.0,
	"ally_kills_this_run": 0,
	"event_rooms_this_run": 0,
	"max_combo_this_run": 0,
	"quests_completed_this_run": 0,
	"quest_elites_killed_this_run": 0,
	"is_victory": false,
	"last_damage_source": "",
	"weapon_offer_pending": false,
	"last_weapon_offer_level": 0,
}


func _reset_state() -> void:
	for key in _RUN_STATE_DEFAULTS:
		set(key, _RUN_STATE_DEFAULTS[key])
	applied_upgrade_ids.clear()
	biome_drops.clear()
	saved_weapon_ids.clear()
	if MetaProgression:
		MetaProgression.golden_parachute_active = false


func _ready() -> void:
	# GD-REV P3.2: volatile Balance-Faktoren aus der zentralen BalanceConfig beziehen.
	var _bc := BalanceConfig.get_config()
	BALANCE_ENEMY_THREAT_MULT = _bc.enemy_threat_mult
	BALANCE_XP_FROM_GEMS_MULT = _bc.xp_from_gems_mult
	enemy_hp_arena_factor = _bc.enemy_hp_arena_factor
	enemy_damage_arena_factor = _bc.enemy_damage_arena_factor
	_load_campaign_data()
	if EventBus:
		if not EventBus.enemy_killed.is_connected(_on_enemy_killed):
			EventBus.enemy_killed.connect(_on_enemy_killed)
		if not EventBus.room_cleared.is_connected(_on_room_cleared):
			EventBus.room_cleared.connect(_on_room_cleared)
		## SWARM-Followup: bosses_killed zentral hier zaehlen (statt 8 verstreuter manueller
		## Inkremente in main.gd/Arena-Scripts). Connect-Order-Invariante: RunManager steht
		## in project.godot VOR Telemetry (Zeile 26 vor 38) → dieser Handler feuert vor
		## Telemetry._on_boss_died, damit dessen "bosses_this_run"-Log den frischen Wert liest.
		## Kein Coop-Gate noetig: boss_died feuert im Koop ausschliesslich host-seitig.
		if not EventBus.boss_died.is_connected(_on_boss_died):
			EventBus.boss_died.connect(_on_boss_died)
		if not EventBus.upgrade_collected.is_connected(_on_upgrade_collected):
			EventBus.upgrade_collected.connect(_on_upgrade_collected)
		if not EventBus.scrap_gained.is_connected(_on_scrap_gained):
			EventBus.scrap_gained.connect(_on_scrap_gained)
		if not EventBus.damage_dealt.is_connected(_on_damage_dealt):
			EventBus.damage_dealt.connect(_on_damage_dealt)
		if not EventBus.ally_enemy_killed.is_connected(_on_ally_enemy_killed):
			EventBus.ally_enemy_killed.connect(_on_ally_enemy_killed)
		if not EventBus.event_room_complete.is_connected(_on_event_room_complete):
			EventBus.event_room_complete.connect(_on_event_room_complete)
		if not EventBus.player_damaged.is_connected(_on_player_damaged):
			EventBus.player_damaged.connect(_on_player_damaged)
		if not EventBus.player_killed_by.is_connected(_on_player_killed_by):
			EventBus.player_killed_by.connect(_on_player_killed_by)
		if not EventBus.map_quest_progressed.is_connected(_on_map_quest_progressed):
			EventBus.map_quest_progressed.connect(_on_map_quest_progressed)


func _exit_tree() -> void:
	# STAB-103: Statische Pools bei Quit leeren (Autoloads verlassen den Tree beim
	# App-Shutdown) — parentlose geparkte Nodes werden sonst nicht gefreet → Orphans.
	_clear_static_pools()
	if EventBus:
		if EventBus.enemy_killed.is_connected(_on_enemy_killed):
			EventBus.enemy_killed.disconnect(_on_enemy_killed)
		if EventBus.room_cleared.is_connected(_on_room_cleared):
			EventBus.room_cleared.disconnect(_on_room_cleared)
		if EventBus.boss_died.is_connected(_on_boss_died):
			EventBus.boss_died.disconnect(_on_boss_died)
		if EventBus.upgrade_collected.is_connected(_on_upgrade_collected):
			EventBus.upgrade_collected.disconnect(_on_upgrade_collected)
		if EventBus.scrap_gained.is_connected(_on_scrap_gained):
			EventBus.scrap_gained.disconnect(_on_scrap_gained)
		if EventBus.damage_dealt.is_connected(_on_damage_dealt):
			EventBus.damage_dealt.disconnect(_on_damage_dealt)
		if EventBus.ally_enemy_killed.is_connected(_on_ally_enemy_killed):
			EventBus.ally_enemy_killed.disconnect(_on_ally_enemy_killed)
		if EventBus.event_room_complete.is_connected(_on_event_room_complete):
			EventBus.event_room_complete.disconnect(_on_event_room_complete)
		if EventBus.player_damaged.is_connected(_on_player_damaged):
			EventBus.player_damaged.disconnect(_on_player_damaged)
		if EventBus.player_killed_by.is_connected(_on_player_killed_by):
			EventBus.player_killed_by.disconnect(_on_player_killed_by)
		if EventBus.map_quest_progressed.is_connected(_on_map_quest_progressed):
			EventBus.map_quest_progressed.disconnect(_on_map_quest_progressed)


## character_id wird von den Call-Sites injiziert (GameManager-Zugriff gehört auf
## UI-/Szenen-Ebene) — bricht den Autoload-Zyklus GameManager <-> RunManager.
## SWARM-ARCH-05: alle Call-Sites migriert, der GameManager-Fallback ist entfernt.
func start_run(character_id: StringName) -> void:
	if _run_active:
		return
	if character_id == &"":
		push_warning("Cannot start run: No character selected")
		return
	_run_active = true
	run_id += 1   # GD-REV P2.2: neue Run-Kennung für idempotente Reward-Verbuchung
	_reset_state()
	arena_index = selected_biome_index  # preserve retry/biome-select target across _reset_state()
	selected_character_id = character_id
	run_start_time = float(Time.get_ticks_msec()) / 1000.0
	if EventBus:
		EventBus.run_started.emit()
	if SteamManager:
		SteamManager.set_rich_presence("status", "Im Einsatz")
		SteamManager.set_rich_presence("character", selected_character_id)

func _on_enemy_killed(_enemy: Node, _position: Vector2) -> void:
	kills_this_run += 1
	kills_this_room += 1

func _on_map_quest_progressed(kind: StringName) -> void:
	match kind:
		&"zone_completed", &"chest_opened", &"shrine_activated":
			quests_completed_this_run += 1
		&"elite_killed":
			quest_elites_killed_this_run += 1

func record_combo(combo: int) -> void:
	if combo > max_combo_this_run:
		max_combo_this_run = combo

func _on_room_cleared() -> void:
	rooms_cleared += 1
	kills_this_room = 0

## SWARM-Followup: zentraler Boss-Kill-Zaehler. Einzige Ausnahme bleibt Cloud-Boss 1
## (server_cloud_boss_p1 emittiert KEIN boss_died, nur phase_transition_ready) —
## den zaehlt cloud_arena_main._on_boss_down weiterhin manuell.
func _on_boss_died() -> void:
	bosses_killed += 1

func _on_damage_dealt(amount: float, _pos: Vector2, _is_crit: bool) -> void:
	if is_finite(amount) and amount > 0.0:
		total_damage_dealt += amount

## Resolves a human-readable killer/damage source name from an enemy, hitbox child,
## projectile, or hazard node (ignoring auto-generated @Node@1234 names).
func resolve_damage_source_name(source: Node) -> String:
	if not source or not is_instance_valid(source):
		return ""
	# Check source and (if it's a Hitbox/component child) its parent for metadata or enemy_data
	var candidates: Array[Node] = [source]
	var parent_node := source.get_parent()
	if is_instance_valid(parent_node):
		candidates.append(parent_node)
	for cand in candidates:
		if cand.has_meta("source_name"):
			var meta_name := str(cand.get_meta("source_name", "")).strip_edges()
			if not meta_name.is_empty():
				return meta_name
		var explicit_name = cand.get("source_name")
		if explicit_name != null and str(explicit_name).strip_edges() != "":
			return str(explicit_name).strip_edges()
		var ed = cand.get("enemy_data")
		if ed != null and (ed is Resource or ed is Dictionary):
			var dname = ed.get("display_name")
			if dname != null and str(dname).strip_edges() != "":
				return str(dname).strip_edges()
	var raw_name := str(source.name).strip_edges()
	if not raw_name.is_empty() and not raw_name.begins_with("@") and raw_name != "Hitbox":
		return raw_name
	if is_instance_valid(parent_node) and (raw_name == "Hitbox" or parent_node.is_in_group("enemy") or parent_node.is_in_group("boss")):
		var p_name := str(parent_node.name).strip_edges()
		if not p_name.is_empty() and not p_name.begins_with("@") and p_name != "Room" and p_name != "root":
			return p_name
	if source is Projectile:
		return "Enemy Projectile"
	return ""

func record_damage_source(source: Node) -> void:
	var resolved := resolve_damage_source_name(source)
	if not resolved.is_empty():
		last_damage_source = resolved

func _on_player_damaged(_amount: float, source: Node) -> void:
	if CoopManager and CoopManager.is_coop() and EventBus:
		var ep: Node = EventBus.active_event_player
		if is_instance_valid(ep) and ep.has_method("_is_my_coop_player") and not ep.call("_is_my_coop_player"):
			return
	record_damage_source(source)

func _on_player_killed_by(killer: Node) -> void:
	record_damage_source(killer)

func advance_to_next_room() -> void:
	current_room_index += 1

func is_miniboss_room() -> bool:
	# Raum 0 ist kein Boss/Miniboss; Modulo erst ab Raum 5/10 relevant
	return current_room_index > 0 and current_room_index % MINIBOSS_INTERVAL == 0

func is_boss_room() -> bool:
	# Boss überschreibt Miniboss, falls beides zutrifft (z.B. Raum 10)
	return current_room_index > 0 and current_room_index % BOSS_INTERVAL == 0

func get_run_stats() -> Dictionary:
	return {
		"rooms_cleared": rooms_cleared,
		"kills": kills_this_run,
		"bosses_killed": bosses_killed,
		"biomes_completed": biomes_completed,
		"time_seconds": maxf(0.0, (float(Time.get_ticks_msec()) / 1000.0) - run_start_time),
		"endless_waves": endless_waves_survived,
		"total_damage": total_damage_dealt,
		"ally_kills": ally_kills_this_run,
		"event_rooms": event_rooms_this_run,
		"max_combo": max_combo_this_run,
		"quests_completed": quests_completed_this_run,
		"quest_elites_killed": quest_elites_killed_this_run,
		"character_id": selected_character_id,
		"applied_upgrade_ids": applied_upgrade_ids.duplicate(),
		"is_victory": is_victory,
	}

func complete_arena() -> void:
	# Geparkte Pool-Nodes zwischen Biomen freigeben (kein Orphan-Bestand waehrend PostBiome/EventRoom).
	_clear_static_pools()
	if SteamManager:
		SteamManager.clear_rich_presence()
	if EventBus:
		EventBus.arena_complete.emit(arena_index)


func end_run() -> void:
	if not _run_active:
		return
	_run_active = false
	# STAB-103: geparkte Pool-Nodes am Run-Ende freigeben, damit die statischen Pools
	# nicht über Run-Grenzen wachsen (Object-Count zurück auf Baseline).
	_clear_static_pools()
	if SteamManager:
		SteamManager.clear_rich_presence()
	if EventBus:
		EventBus.run_ended.emit(get_run_stats())


func force_reset_run() -> void:
	_run_active = false
	# STAB-103: Reset/Retry leert ebenfalls alle statischen Pools (Orphan-Schutz).
	_clear_static_pools()
	_reset_state()


## SWARM-ARCH-03: Gemeinsamer Pool-Lebenszyklus-Vertrag (STAB-103/PERF-204/PERF-205/
## SWARM-BUG-60). Jede Klasse mit `static var _pool` MUSS:
##   1. geparkte Nodes parentlos + unsichtbar halten (release: visible=false,
##      remove_child, Cap-Check sonst queue_free),
##   2. eine `static func clear_pool()` anbieten (free() der parentlosen Nodes),
##   3. HIER eingetragen werden — das ist die EINZIGE Stelle, die Pools leert
##      (Quit/_exit_tree, end_run, force_reset_run rufen alle diesen Helper).
## Der statische Test tests/swarm_integration_regressions.py erzwingt 2.+3.
## für jedes Vorkommen von `static var _pool` unter scripts/.
func _clear_static_pools() -> void:
	XPGem.clear_pool()
	Projectile.clear_pool()
	ImpactVFX.clear_pool()
	DamageNumber.clear_pool()
	MeatcoinPickup.clear_pool()
	Gas9Cloud.clear_pool()
	BiohazardZone.clear_pool()
	BiohazardPuddle.clear_pool()
	# Kein Pool, aber statische Zaehler: gegen Vergiftung ueber Run-/Biom-Grenzen.
	SpamBot._active_paper_showers = 0
	SpreadsheetWeapon._active_roi_bursts = 0
	PlSchrottRaeuber._active_count = 0
	BurnFlames._active_count = 0
	ChainLightningSegment._active_count = 0
	GroundSmoke._active_count = 0
	WeaponBase._firing_depth = 0
	EnemyBase.clear_frame_caches()
	AktenDaemonAlly.clear_registry()
	PagerSlowZone.clear_registry()
	PagerBombeProjectile._active_exp_vfx = 0
	KantinePfuetze.clear_registry()
	PlTonerPuddle.clear_registry()
	ClKryptoMinerZone.clear_registry()
	PagerBeepOverlay.clear_all()
	KaffekanneWeapon._active_cones = 0
	PingPulseOverlay.clear_all()
	PingWeapon._active_beams = 0
	BurnFlamesOverlay.clear_all()
	KantinePfuetzeOverlay.clear_all()
	Co2FeuerloscherWeapon._active_cones = 0
	MegaphonWeapon._active_cones = 0
	AktenkofferWeapon._active_swing_vfx = 0


# ---- Arena-Sequenz ----

func is_final_arena() -> bool:
	return arena_index >= FINAL_ARENA_INDEX


func get_next_arena_scene() -> String:
	# advance_arena() hat arena_index bereits inkrementiert — kein +1 mehr noetig
	if ARENA_SEQUENCE.is_empty():
		return ""
	return ARENA_SEQUENCE[clampi(arena_index, 0, ARENA_SEQUENCE.size() - 1)]


func advance_arena() -> void:
	arena_index += 1
	current_room_index = 0
	is_arena_transition = true
	is_victory = false
	# Neues Biom startet wieder bei Level 1 (0 XP), damit der Charakter normal weiterlevelt;
	# bestehende Power-Ups (applied_upgrade_ids), Waffen & weapon_offer_pending bleiben erhalten.
	xp_level = 1
	xp_current = 0
	last_weapon_offer_level = 0
	selected_biome_index = arena_index
	if arena_index < ARENA_SEQUENCE.size():
		selected_biome_scene = ARENA_SEQUENCE[arena_index]


## Retry-Helper: Reset + Ziel-State setzen. Caller ändert danach nur noch die Scene.
func prepare_retry(scene: String, arena_idx: int = 0) -> void:
	force_reset_run()
	arena_index = arena_idx
	selected_biome_index = arena_idx
	selected_biome_scene = scene


func save_player_state(player) -> void:
	if not is_instance_valid(player) or not (player is Node):
		return
	var pnode := player as Node
	var hc: Node = pnode.get_node_or_null("HealthComponent")
	if hc and hc.has_method("get_hp_percent"):
		hp_fraction_on_exit = (hc as HealthComponent).get_hp_percent()
	else:
		hp_fraction_on_exit = 1.0
	var wm := pnode.get_node_or_null("WeaponManager") as WeaponManager
	if wm:
		saved_weapon_ids.clear()
		for id: StringName in wm.get_weapon_ids():
			saved_weapon_ids.append(str(id))


func _on_scrap_gained(amount: int) -> void:
	scrap = maxi(0, scrap + amount)


func _on_ally_enemy_killed() -> void:
	ally_kills_this_run += 1


func _on_event_room_complete() -> void:
	event_rooms_this_run += 1


func _on_upgrade_collected(upgrade_data: Resource) -> void:
	if upgrade_data == null:
		return
	var uid: StringName = upgrade_data.get("upgrade_id") if upgrade_data.get("upgrade_id") else &""
	if uid != &"":
		applied_upgrade_ids.append(uid)
	if upgrade_data is UpgradeData:
		biome_drops.append(upgrade_data as UpgradeData)


func apply_debug_overrides(player: Node, upgrade_manager: UpgradeManager) -> void:
	if debug_weapon_slots.size() > 0:
		var wm := player.get_node_or_null("WeaponManager") as WeaponManager
		if wm:
			wm.clear_weapons()
			for weapon_id: String in debug_weapon_slots:
				if weapon_id.is_empty():
					continue
				var scene_path := "res://scenes/weapons/%s.tscn" % weapon_id
				var scene := load(scene_path) as PackedScene
				if not scene:
					push_warning("Debug: Weapon scene not found: " + scene_path)
					continue
				var weapon := scene.instantiate() as WeaponBase
				if weapon:
					wm.add_weapon(weapon, true)
		debug_weapon_slots.clear()
	if debug_powerups.size() > 0 and upgrade_manager:
		for entry: Dictionary in debug_powerups:
			var id := StringName(str(entry.get("id", "")))
			var count := int(entry.get("count", 1))
			var ud := upgrade_manager.find_upgrade_by_id(id)
			if not ud:
				push_warning("Debug: Upgrade ID nicht gefunden: " + str(id))
				continue
			for _i in count:
				if EventBus:
					EventBus.upgrade_collected.emit(ud)
		debug_powerups.clear()


func get_current_arena_name() -> String:
	if ARENA_NAMES.is_empty():
		return ""
	return ARENA_NAMES[clampi(arena_index, 0, ARENA_NAMES.size() - 1)]


## Zentrales Gate fuer die drei Arena-Skripte (main.gd, arena_main.gd, wave_arena_main.gd).
func should_offer_weapon(new_level: int, weapon_count: int) -> bool:
	if weapon_count >= WeaponManager.MAX_WEAPONS:
		return false
	if weapon_offer_pending or new_level - last_weapon_offer_level >= 5:
		weapon_offer_pending = false
		last_weapon_offer_level = new_level
		return true
	return false

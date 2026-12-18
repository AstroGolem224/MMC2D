## Telemetry -- Lightweight QA Gameplay-Event-Logger
## Schreibt JSON-Lines in user://telemetry/session_<timestamp>.jsonl
## Gedacht fuer interne Playtests: Jeder Run wird mit Key-Events geloggt.
## Autoload-Name: Telemetry
## Deaktivierbar: _enabled = false setzen oder Autoload entfernen.

extends Node

const MAX_FILE_SIZE_BYTES: int = 2 * 1024 * 1024  # 2 MB pro Session
const LOG_DIR: String = "user://telemetry/"

## GD-REV P4.1 / GD-005 — Telemetry-Schema v2.
const SCHEMA_VERSION: int = 2

## Pflichtfelder je Eventtyp (Domänenfelder; "event"/"ts" ergänzt _log automatisch).
## Siehe docs/telemetry_schema_v2.md.
const SCHEMA: Dictionary = {
	"session_start":      ["telemetry_schema_version", "build_date"],
	"session_end":        ["total_runs"],
	"run_start":          ["run_id", "character", "difficulty", "mode", "arena_index", "build", "meta_bonuses"],
	"run_end":            ["run_id", "is_victory", "kills", "bosses_killed", "biomes_completed", "time_seconds", "total_damage", "upgrades_collected", "character"],
	"upgrade_offered":    ["run_id", "offered"],
	"upgrade_collected":  ["run_id", "upgrade_id", "rarity"],
	"reroll":             ["run_id"],
	"map_node_selected":  ["run_id", "node_id"],
	"event_room_complete":["run_id"],
	"shop_transaction":   ["action", "item_id", "price", "balance_before", "balance_after"],
	"reward_breakdown":   ["run_id", "outcome", "final_ncpfs"],
	"player_died":        ["run_id", "death_source"],
	"boss_died":          ["run_id"],
	"weapon_acquired":    ["run_id", "weapon"],
	"room_entered":       ["run_id", "room_index", "room_type"],
	"level_up":           ["run_id", "level"],
}


## Validiert die Pflichtfelder eines Events. Leere Liste = ok.
static func validate_event(event: String, data: Dictionary) -> Array:
	if not SCHEMA.has(event):
		return ["unbekannter Eventtyp: %s" % event]
	var errors: Array = []
	for field in SCHEMA[event]:
		if not data.has(field):
			errors.append("%s: Pflichtfeld fehlt: %s" % [event, field])
	return errors

var _file: FileAccess = null
var _session_id: String = ""
var _run_id: int = 0
var _run_upgrades_collected: int = 0
# R2-LOAD-03 (LOAD-409): Telemetrie ist rein lokal (user://telemetry/*.jsonl) und wird
# nur manuell in internen Playtests ausgewertet — nie hochgeladen oder an Bug-Reports
# angehängt. Daher im Release-Build aus, damit _ready() kein Boot-IO (mkdir/File-Open/Write)
# verursacht. Gleiches Gate wie EventTracer.
var _enabled: bool = OS.is_debug_build() or OS.has_feature("qa")
var _run_active: bool = false
var _run_start_ts: float = 0.0


func _ready() -> void:
	if not _enabled:
		return
	_session_id = str(Time.get_unix_time_from_system())
	DirAccess.make_dir_recursive_absolute(LOG_DIR)
	var path := LOG_DIR + "session_%s.jsonl" % _session_id
	_file = FileAccess.open(path, FileAccess.WRITE)
	if _file == null:
		push_warning("[Telemetry] Konnte Log-Datei nicht oeffnen: %s" % path)
		_enabled = false
		return
	_log("session_start", {
		"telemetry_schema_version": SCHEMA_VERSION,
		"build_date": ProjectSettings.get_setting("application/config/version", "dev"),
	})
	if EventBus:
		EventBus.run_started.connect(_on_run_started)
		EventBus.run_ended.connect(_on_run_ended)
		EventBus.player_died.connect(_on_player_died)
		EventBus.boss_died.connect(_on_boss_died)
		EventBus.upgrade_collected.connect(_on_upgrade_collected)
		EventBus.weapon_acquired.connect(_on_weapon_acquired)
		EventBus.room_entered.connect(_on_room_entered)
		EventBus.event_room_complete.connect(_on_event_room_complete)
		EventBus.player_leveled_up.connect(_on_player_leveled_up)
		# GD-REV P4.1: zusätzliche Agency-/Pacing-Events.
		if EventBus.has_signal("npc_reroll_requested"):
			EventBus.npc_reroll_requested.connect(_on_reroll_requested)


func _on_run_started() -> void:
	_run_id += 1
	_run_upgrades_collected = 0
	_run_active = true
	_run_start_ts = Time.get_unix_time_from_system()
	var rm_ok := is_instance_valid(RunManager)
	_log("run_start", {
		"run_id": _run_id,
		"character": String(RunManager.selected_character_id) if rm_ok else "",
		"difficulty": _difficulty_name(),
		"mode": GameManager.game_mode if is_instance_valid(GameManager) else "",
		"arena_index": RunManager.arena_index if rm_ok else 0,
		"build": ProjectSettings.get_setting("application/config/version", "dev"),
		"meta_bonuses": _meta_bonus_snapshot(),
	})


func _difficulty_name() -> String:
	if not is_instance_valid(SettingsManager):
		return ""
	var idx: int = clampi(SettingsManager.get_difficulty(), 0, SettingsManager.DIFFICULTY_NAMES.size() - 1)
	return SettingsManager.DIFFICULTY_NAMES[idx]


## Aktive permanente Meta-Boni (Shop) als kompakter Snapshot.
func _meta_bonus_snapshot() -> Dictionary:
	if not is_instance_valid(MetaProgression):
		return {}
	return {
		"speed_pct": MetaProgression.get_bonus_speed_pct(),
		"attack_speed_pct": MetaProgression.get_bonus_attack_speed_pct(),
		"luck_pct": MetaProgression.get_bonus_luck_pct(),
		"aoe_pct": MetaProgression.get_bonus_aoe_pct(),
		"damage_pct": MetaProgression.get_bonus_damage_pct(),
		"xp_pct": MetaProgression.get_bonus_xp_pct(),
		"artefakt_notfallkoffer": MetaProgression.artefakt_notfallkoffer,
		"artefakt_sicherheitsausweis": MetaProgression.artefakt_sicherheitsausweis,
		"artefakt_ueberstunden_chip": MetaProgression.artefakt_ueberstunden_chip,
		"artefakt_magnet_implantat": MetaProgression.artefakt_magnet_implantat,
	}


static func _safe_snapped(val: float, step: float) -> float:
	if not is_finite(val):
		return 0.0
	return snappedf(maxf(0.0, val), step)


func _on_run_ended(stats: Dictionary) -> void:
	_run_active = false
	_log("run_end", {
		"run_id": _run_id,
		"is_victory": stats.get("is_victory", false),
		"kills": stats.get("kills", 0),
		"bosses_killed": stats.get("bosses_killed", 0),
		"biomes_completed": stats.get("biomes_completed", 0),
		"time_seconds": _safe_snapped(float(stats.get("time_seconds", 0.0)), 0.1),
		"total_damage": _safe_snapped(float(stats.get("total_damage", 0.0)), 1.0),
		"upgrades_collected": _run_upgrades_collected,
		"character": stats.get("character_id", ""),
	})
	if _file:
		_file.flush()


func _on_player_died() -> void:
	_log("player_died", {
		"run_id": _run_id,
		"death_source": RunManager.last_damage_source if is_instance_valid(RunManager) else "",
	})


func _on_reroll_requested() -> void:
	_log("reroll", {"run_id": _run_id})


## GD-REV P4.1: öffentliche API für System-getriebene Events (Direkt-Call statt EventBus-Churn).

## Angebotene Upgrade-Auswahl. offered: Array von {id, rarity}.
func log_upgrade_offered(offered: Array) -> void:
	_log("upgrade_offered", {"run_id": _run_id, "offered": offered})


## Shop-Kauf/Refund. action: "buy"|"refund".
func log_shop_transaction(action: String, item_id: String, price: int, balance_before: int, balance_after: int) -> void:
	_log("shop_transaction", {
		"action": action, "item_id": item_id, "price": price,
		"balance_before": balance_before, "balance_after": balance_after,
	})


## Reward-Breakdown aus RunRewardResolver (P2.2). breakdown wird flach mitgeloggt.
func log_reward_breakdown(breakdown: Dictionary, run_id: int) -> void:
	var data := breakdown.duplicate(true)
	data["run_id"] = run_id
	_log("reward_breakdown", data)


func _on_boss_died() -> void:
	_log("boss_died", {"run_id": _run_id, "bosses_this_run": RunManager.bosses_killed if is_instance_valid(RunManager) else 0})


func _on_upgrade_collected(data: Resource) -> void:
	_run_upgrades_collected += 1
	var upgrade_id: String = ""
	var rarity: int = -1
	if data is UpgradeData:
		upgrade_id = str(data.upgrade_id)
		rarity = data.rarity
	elif data != null:
		upgrade_id = data.resource_path.get_file()
	_log("upgrade_collected", {"run_id": _run_id, "upgrade_id": upgrade_id, "rarity": rarity})


func _on_weapon_acquired(weapon_data: Resource) -> void:
	if is_instance_valid(CoopManager) and CoopManager.is_coop() and is_instance_valid(EventBus) and is_instance_valid(PlayerQueryCache):
		var lp := PlayerQueryCache.get_local_player()
		if is_instance_valid(lp) and not EventBus.is_event_for_player(lp):
			return
	var name_val: String = ""
	if weapon_data is WeaponData:
		name_val = weapon_data.weapon_name
	_log("weapon_acquired", {"run_id": _run_id, "weapon": name_val})


func _on_room_entered(room_index: int, room_type: String) -> void:
	_log("room_entered", {"run_id": _run_id, "room_index": room_index, "room_type": room_type})


func _on_event_room_complete() -> void:
	_log("event_room_complete", {"run_id": _run_id})


func _on_player_leveled_up(new_level: int) -> void:
	_log("level_up", {"run_id": _run_id, "level": new_level})


func _log(event: String, data: Dictionary) -> void:
	if not _enabled or _file == null:
		return
	if _file.get_length() >= MAX_FILE_SIZE_BYTES:
		return
	# GD-REV P4.1: Schema-Verstöße in Debug-Builds sichtbar machen (Logging läuft trotzdem).
	if OS.is_debug_build():
		var schema_errors := validate_event(event, data)
		if not schema_errors.is_empty():
			push_warning("[Telemetry] Schema v2: %s" % str(schema_errors))
	data["event"] = event
	data["ts"] = Time.get_unix_time_from_system()
	_file.store_line(JSON.stringify(data))


## STAB-101: EventBus-Connections beim Teardown trennen. Telemetry ist zwar Autoload,
## aber die Autoload-Free-Reihenfolge ist nicht garantiert — nach dem Schliessen von _file
## (bzw. wenn RunManager bereits freigegeben ist) duerfen Handler nicht mehr feuern.
func _disconnect_events() -> void:
	if not is_instance_valid(EventBus):
		return
	var pairs := {
		"run_started": _on_run_started,
		"run_ended": _on_run_ended,
		"player_died": _on_player_died,
		"boss_died": _on_boss_died,
		"upgrade_collected": _on_upgrade_collected,
		"weapon_acquired": _on_weapon_acquired,
		"room_entered": _on_room_entered,
		"event_room_complete": _on_event_room_complete,
		"player_leveled_up": _on_player_leveled_up,
		"npc_reroll_requested": _on_reroll_requested,
	}
	for sig_name: String in pairs:
		if EventBus.has_signal(sig_name) and EventBus.is_connected(sig_name, pairs[sig_name]):
			EventBus.disconnect(sig_name, pairs[sig_name])


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_EXIT_TREE:
		_disconnect_events()
		if _file != null:
			if _run_active and _run_id > 0:
				var rm_valid := is_instance_valid(RunManager)
				_log("run_end", {
					"run_id": _run_id,
					"is_victory": false,
					"kills": RunManager.kills_this_run if rm_valid else 0,
					"bosses_killed": RunManager.bosses_killed if rm_valid else 0,
					"biomes_completed": RunManager.biomes_completed if rm_valid else 0,
					"time_seconds": _safe_snapped(Time.get_unix_time_from_system() - _run_start_ts, 0.1),
					"total_damage": _safe_snapped(float(RunManager.total_damage_dealt) if rm_valid else 0.0, 1.0),
					"upgrades_collected": _run_upgrades_collected,
					"character": String(RunManager.selected_character_id) if rm_valid else "",
					"quit": true,
				})
			_log("session_end", {"total_runs": _run_id})
			_file.flush()
			_file.close()
			_file = null

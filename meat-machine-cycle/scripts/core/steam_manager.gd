## SteamManager -- GodotSteam Compatibility Layer fuer MMC.
## Abstrahiert alle Steam-API-Aufrufe hinter einer sauberen Schnittstelle.
## Graceful Degradation: wenn Steam/GodotSteam nicht verfuegbar, alle Calls werden still ignoriert.
## Integration: GodotSteam Plugin installieren + Steam.steamInitEx() wird dann verfuegbar.
## Autoload-Name: SteamManager
## Autoload-Order: NACH Achievements (benoetigt kein Achievements, aber logisch spaeter)

extends Node

## True sobald GodotSteam-Singleton vorhanden und initialisiert ist.
var is_available: bool = false


func _ready() -> void:
	_try_init()


func _try_init() -> void:
	if not Engine.has_singleton("Steam"):
		print("[SteamManager] Steam-Singleton nicht gefunden -- Steam-Features deaktiviert.")
		set_process(false)
		return
	var result: Dictionary = Engine.get_singleton("Steam").call("steamInitEx")
	var status: int = int(result.get("status", -1))
	if status == 0:
		is_available = true
		print("[SteamManager] Steam initialisiert. AppID: %d" % Engine.get_singleton("Steam").call("getAppID"))
	else:
		push_warning("[SteamManager] Steam-Initialisierung fehlgeschlagen (Status %d)." % status)
		set_process(false)


func _get_steam() -> Object:
	if not is_available or not Engine.has_singleton("Steam"):
		return null
	return Engine.get_singleton("Steam")


func _process(_delta: float) -> void:
	var steam := _get_steam()
	if steam:
		steam.call("run_callbacks")


## Achievement freischalten. steam_id = Steam API Achievement Name (z.B. "ERSTER_ARBEITSTAG").
## Idempotent: doppelter Aufruf mit derselben ID hat keinen Effekt.
func unlock_achievement(steam_id: String) -> void:
	if steam_id.is_empty() or not is_available:
		return
	var steam = Engine.get_singleton("Steam")
	steam.call("setAchievement", steam_id)
	steam.call("storeStats")
	print("[SteamManager] Achievement freigeschaltet: ", steam_id)


## Gibt true zurueck wenn das Achievement Steam-seitig bereits freigeschaltet ist.
func is_achievement_unlocked(steam_id: String) -> bool:
	if steam_id.is_empty() or not is_available:
		return false
	var result: Dictionary = Engine.get_singleton("Steam").call("getAchievement", steam_id)
	return bool(result.get("achieved", false))


## Setzt alle Steam-Achievements zurueck -- NUR fuer Dev/Testing verwenden!
func dev_reset_all_achievements() -> void:
	if not is_available:
		return
	Engine.get_singleton("Steam").call("resetAllStats", true)
	print("[SteamManager] [DEV] Alle Achievements + Stats zurueckgesetzt.")


## Rich Presence setzen (Spielstatus fuer Steam-Freundesliste).
## Typische Keys: "steam_display", "status", "character", "level"
func set_rich_presence(key: String, value: String) -> void:
	if not is_available:
		return
	Engine.get_singleton("Steam").call("setRichPresence", key, value)


## Rich Presence komplett loeschen (z.B. bei Run-Ende oder Hauptmenue).
func clear_rich_presence() -> void:
	if not is_available:
		return
	Engine.get_singleton("Steam").call("clearRichPresence")


## Integer-Statistik setzen (z.B. Kills fuer globale Leaderboards).
func set_stat_int(stat_name: String, value: int) -> void:
	if not is_available:
		return
	Engine.get_singleton("Steam").call("setStatInt", stat_name, value)
	Engine.get_singleton("Steam").call("storeStats")


# ─── Steam Cloud Save ───────────────────────────────────────────────────────

## Schreibt Daten in Steam Cloud (user://FILENAME wird gespiegelt).
## data_string: Inhalt als String (z.B. ConfigFile-Dump).
## Gibt true zurueck wenn erfolgreich geschrieben.
func cloud_write_file(filename: String, data_string: String) -> bool:
	if not is_available:
		return false
	var steam = Engine.get_singleton("Steam")
	var data_bytes: PackedByteArray = data_string.to_utf8_buffer()
	var quota_raw: Variant = steam.call("getQuota")
	var available: int = -1
	if quota_raw is Dictionary:
		if (quota_raw as Dictionary).has("available"):
			available = int((quota_raw as Dictionary)["available"])
	elif quota_raw is Array and (quota_raw as Array).size() >= 2:
		available = int((quota_raw as Array)[1])
	if available >= 0 and available < data_bytes.size():
		push_warning("[SteamManager] Cloud-Quota erschöpft: %d Bytes verfügbar, %d benötigt — Schreiben abgebrochen." % [available, data_bytes.size()])
		return false
	var result: bool = steam.call("fileWrite", filename, data_bytes)
	if result:
		print("[SteamManager] Cloud: '%s' hochgeladen (%d Bytes)." % [filename, data_bytes.size()])
	else:
		push_warning("[SteamManager] Cloud: Fehler beim Schreiben von '%s'." % filename)
	return result


## Liest Datei aus Steam Cloud. Gibt leeren String zurueck wenn nicht verfuegbar.
func cloud_read_file(filename: String) -> String:
	if not is_available:
		return ""
	var steam = Engine.get_singleton("Steam")
	if not bool(steam.call("fileExists", filename)):
		return ""
	var size: int = int(steam.call("getFileSize", filename))
	if size <= 0:
		return ""
	var read_raw: Variant = steam.call("fileRead", filename, size)
	var data_bytes: PackedByteArray = PackedByteArray()
	if read_raw is PackedByteArray:
		data_bytes = read_raw as PackedByteArray
	elif read_raw is Dictionary:
		var rd := read_raw as Dictionary
		if not bool(rd.get("ret", true)):
			return ""
		var buf: Variant = rd.get("buf", PackedByteArray())
		if buf is PackedByteArray:
			data_bytes = buf as PackedByteArray
	if data_bytes.is_empty():
		return ""
	return data_bytes.get_string_from_utf8()


## Gibt den Unix-Timestamp der Cloud-Datei zurueck (0 wenn nicht vorhanden).
func cloud_get_file_timestamp(filename: String) -> int:
	if not is_available:
		return 0
	var steam = Engine.get_singleton("Steam")
	if not bool(steam.call("fileExists", filename)):
		return 0
	return int(steam.call("getFileTimestamp", filename))


## Gibt true zurueck wenn Steam Cloud fuer diesen User aktiviert ist.
func is_cloud_enabled() -> bool:
	if not is_available:
		return false
	return bool(Engine.get_singleton("Steam").call("isCloudEnabledForAccount")) \
		and bool(Engine.get_singleton("Steam").call("isCloudEnabledForApp"))


# ─── Steam Leaderboards ─────────────────────────────────────────────────────

## Leaderboard-Handles (Name -> Handle-Integer). Gefuellt via _on_leaderboard_found.
var _leaderboard_handles: Dictionary = {}

## Serialisierter Request-Queue: nur ein Steam-Request gleichzeitig aktiv.
var _queued_leaderboard_requests: Array[Dictionary] = []
var _active_leaderboard_request: Dictionary = {}
var _lb_request_epoch: int = 0

## Signal: wird emittiert wenn ein Leaderboard-Handle gefunden/erstellt wurde.
signal leaderboard_ready(name: String, handle: int)


## Sucht oder erstellt ein Leaderboard. Resultat via leaderboard_ready-Signal.
## sort_method: 0=None, 1=Ascending, 2=Descending.
## display_type: 1=Numeric, 2=TimeSeconds, 3=TimeMilliseconds.
func find_or_create_leaderboard(lb_name: String, sort_method: int = 2, display_type: int = 1) -> void:
	if not is_available:
		return
	if lb_name in _leaderboard_handles:
		leaderboard_ready.emit(lb_name, _leaderboard_handles[lb_name])
		return
	_queued_leaderboard_requests.append({
		"name": lb_name,
		"sort_method": sort_method,
		"display_type": display_type,
	})
	_dispatch_next_leaderboard_request()


func _exit_tree() -> void:
	var steam := _get_steam()
	if steam and steam.is_connected("leaderboard_find_result", _on_leaderboard_found):
		steam.disconnect("leaderboard_find_result", _on_leaderboard_found)
	_active_leaderboard_request = {}
	_queued_leaderboard_requests.clear()


func _dispatch_next_leaderboard_request() -> void:
	if not _active_leaderboard_request.is_empty() or _queued_leaderboard_requests.is_empty():
		return
	var steam := _get_steam()
	if steam == null:
		_queued_leaderboard_requests.clear()
		return
	_active_leaderboard_request = _queued_leaderboard_requests.pop_front()
	_lb_request_epoch += 1
	var req_epoch := _lb_request_epoch
	var req_name := String(_active_leaderboard_request["name"])
	if not steam.is_connected("leaderboard_find_result", _on_leaderboard_found):
		steam.connect("leaderboard_find_result", _on_leaderboard_found)
	steam.call(
		"findOrCreateLeaderboard",
		req_name,
		_active_leaderboard_request["sort_method"],
		_active_leaderboard_request["display_type"]
	)
	var tree := get_tree()
	if tree:
		tree.create_timer(12.0).timeout.connect(func() -> void:
			if not is_instance_valid(self) or not is_inside_tree() or _lb_request_epoch != req_epoch or _active_leaderboard_request.is_empty():
				return
			push_warning("[SteamManager] Leaderboard-Request '%s' Timeout — Queue wird fortgesetzt." % req_name)
			_active_leaderboard_request = {}
			_dispatch_next_leaderboard_request()
		)


func _on_leaderboard_found(lb_handle: int, found: int) -> void:
	if _active_leaderboard_request.is_empty():
		return
	var lb_name: String = _active_leaderboard_request["name"]
	_active_leaderboard_request = {}
	_lb_request_epoch += 1
	if found == 0:
		push_warning("[SteamManager] Leaderboard '%s' nicht gefunden." % lb_name)
	else:
		_leaderboard_handles[lb_name] = lb_handle
		leaderboard_ready.emit(lb_name, lb_handle)
	_dispatch_next_leaderboard_request()


## Laedt Score in ein Leaderboard hoch (nur wenn besser als vorheriger Score, je nach Methode).
## upload_method: 1=KeepBest (behaelt besten Score), 2=ForceUpdate (ueberschreibt immer).
func upload_leaderboard_score(lb_name: String, score: int, upload_method: int = 1) -> void:
	if not is_available or not (lb_name in _leaderboard_handles):
		return
	var handle: int = _leaderboard_handles[lb_name]
	Engine.get_singleton("Steam").call("uploadLeaderboardScore", score, upload_method == 1, [], handle)
	print("[SteamManager] Leaderboard '%s': Score %d hochgeladen." % [lb_name, score])


# ─── Steam Overlay ──────────────────────────────────────────────────────────

## Oeffnet das Steam Overlay (z.B. fuer Achievements-Seite, Store, usw.).
## dialog: "achievements", "friends", "community", "players", "settings", "stats", "store"
func open_overlay(dialog: String = "achievements") -> void:
	if not is_available:
		return
	Engine.get_singleton("Steam").call("activateGameOverlay", dialog)


## Gibt true zurueck wenn das Steam Overlay gerade offen ist.
func is_overlay_active() -> bool:
	if not is_available:
		return false
	return bool(Engine.get_singleton("Steam").call("isOverlayEnabled"))

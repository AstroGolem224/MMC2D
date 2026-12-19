## AchievementTracker -- Verwaltet alle Steam-Achievements fuer MMC.
## Hooks in EventBus-Signale + prueft MetaProgression-Daten.
## Bei Unlock: EventBus.achievement_unlocked.emit() -> HUD-Notification.
## Steam-Integration: steam_id-Felder sind Steam API Achievement Names.
## Wenn GodotSteam integriert ist, _steam_unlock_stub() durch echten API-Call ersetzen.
## Autoload-Name: Achievements

extends Node

## Jeder Eintrag: title, desc, steam_id (Steam API Achievement Name fuer GodotSteam).
const ACHIEVEMENTS: Dictionary = {
	# --- Kill-Achievements ---
	&"erster_kill": {"title": "Erster Arbeitstag", "desc": "Eliminiere deinen ersten Mitarbeiter.", "steam_id": "ERSTER_ARBEITSTAG"},
	&"buero_aufstand": {"title": "Buero-Aufstand", "desc": "Besiege 100 Gegner in einem Run.", "steam_id": "BUERO_AUFSTAND"},
	&"massenentlassung": {"title": "Massenentlassung", "desc": "Besiege 500 Gegner in einem Run.", "steam_id": "MASSENENTLASSUNG"},
	&"betriebsklima": {"title": "Vergiftetes Betriebsklima", "desc": "Besiege insgesamt 5000 Gegner.", "steam_id": "BETRIEBSKLIMA"},
	&"volkszorn": {"title": "Volkszorn", "desc": "Besiege insgesamt 20000 Gegner.", "steam_id": "VOLKSZORN"},
	# --- Boss-Achievements ---
	&"erster_chef": {"title": "Vorstellungsgespraeach", "desc": "Besiege deinen ersten Boss.", "steam_id": "VORSTELLUNGSGESPRAEACH"},
	&"mittleres_management": {"title": "Mittleres Management", "desc": "Besiege insgesamt 5 Bosse.", "steam_id": "MITTLERES_MANAGEMENT"},
	&"reorganisation": {"title": "Reorganisation", "desc": "Besiege insgesamt 15 Bosse.", "steam_id": "REORGANISATION"},
	# --- Run-Achievements ---
	&"erster_sieg": {"title": "Erster Ueberstunden-Tag", "desc": "Schliesse einen Run ab.", "steam_id": "ERSTER_UEBERSTUNDEN_TAG"},
	&"stammarbeiter": {"title": "Stammarbeiter", "desc": "Schliesse 5 Runs ab.", "steam_id": "STAMMARBEITER"},
	&"lebensarbeiter": {"title": "Lebensarbeiter", "desc": "Schliesse 25 Runs ab.", "steam_id": "LEBENSARBEITER"},
	&"vierzig_jahre_treu": {"title": "40 Jahre treu", "desc": "Schliesse 40 Runs ab. Die Betriebsrente wartet.", "steam_id": "VIERZIG_JAHRE_TREU"},
	# --- Charakter-Achievements ---
	&"vielseiter": {"title": "Vielseiter", "desc": "Gewinne mit 3 verschiedenen Charakteren.", "steam_id": "VIELSEITER"},
	&"hr_albtraum": {"title": "HR-Albtraum", "desc": "Gewinne mit allen Charakteren mindestens einmal.", "steam_id": "HR_ALBTRAUM"},
	&"null_erreich": {"title": "Systemfehler", "desc": "Schalte den Charakter NULL frei.", "steam_id": "SYSTEMFEHLER"},
	# --- Level-Achievements ---
	&"aufstieg": {"title": "Aufstieg", "desc": "Erreiche Level 10 in einem Run.", "steam_id": "AUFSTIEG"},
	&"befoerderung": {"title": "Befoerderung", "desc": "Erreiche Level 20 in einem Run.", "steam_id": "BEFOERDERUNG"},
	# --- Upgrade-Achievements ---
	&"upgrade_junkie": {"title": "Upgrade-Junkie", "desc": "Sammle insgesamt 20 verschiedene Upgrades.", "steam_id": "UPGRADE_JUNKIE"},
	&"upgrade_sucht": {"title": "Upgrade-Sucht", "desc": "Sammle insgesamt 40 verschiedene Upgrades.", "steam_id": "UPGRADE_SUCHT"},
	# --- Meta-Achievements ---
	&"investition": {"title": "Investition", "desc": "Kaufe 5 Upgrades im MeatCoins-Shop.", "steam_id": "INVESTITION"},
	&"komplettausstattung": {"title": "Komplettausstattung", "desc": "Schalte alle 4 Artefakte frei.", "steam_id": "KOMPLETTAUSSTATTUNG"},
	# --- Combo-Achievements ---
	&"combo_wahnsinn": {"title": "Combo-Wahnsinn", "desc": "Erreiche einen x10-Combo.", "steam_id": "COMBO_WAHNSINN"},
	&"combo_gott": {"title": "Combo-Gott", "desc": "Erreiche einen x25-Combo.", "steam_id": "COMBO_GOTT"},
	# --- Event-Achievements ---
	&"buero_diplomat": {"title": "Buero-Diplomat", "desc": "Schliesse 10 Event-Raeume ab.", "steam_id": "BUERO_DIPLOMAT"},
	&"vollzeit_rebell": {"title": "Vollzeit-Rebell", "desc": "Lehne ein MeatCorp-Angebot ab.", "steam_id": "VOLLZEIT_REBELL"},
	# --- Ally-Achievements ---
	&"delegationsmeister": {"title": "Delegationsmeister", "desc": "Deine Verbündeten erledigen 50 Gegner fuer dich (gesamt).", "steam_id": "DELEGATIONSMEISTER"},
	# --- Zeit-Achievements ---
	&"ueberstunden_koenig": {"title": "Ueberstunden-Koenig", "desc": "Spiele insgesamt 10 Stunden Meat Machine Cycle.", "steam_id": "UEBERSTUNDEN_KOENIG"},
	&"wieselflink": {"title": "Wieselflink", "desc": "Schliesse das Spiel in unter 25 Minuten ab.", "steam_id": "WIESELFLINK"},
	# --- Special ---
	&"geheimakte": {"title": "Geheimakte", "desc": "Betrete den Geheimraum.", "steam_id": "GEHEIMAKTE"},
	&"unberuehrt": {"title": "Unberuehrt", "desc": "Schliesse eine Arena ohne Schaden zu nehmen ab.", "steam_id": "UNBERUEHRT"},
}

# Laufzeit-Tracking (pro Run / pro Arena, nicht persistiert)
var _run_kills: int = 0
var _arena_took_damage: bool = false
# true sobald MetaProgression die Run-Zähler in die Lifetime-Stats gebucht hat
# (run_ended; MetaProgression-Handler läuft per Autoload-Reihenfolge VOR unserem).
# Verhindert Doppelzählung: RunManager resettet kills_this_run etc. erst beim
# nächsten start_run — Run-Anteil also nur addieren solange nicht gebucht.
var _run_booked: bool = false


func _ready() -> void:
	if not EventBus:
		return
	EventBus.run_started.connect(_on_run_started)
	EventBus.run_ended.connect(_on_run_ended)
	EventBus.arena_complete.connect(_on_arena_complete)
	EventBus.enemy_killed.connect(_on_enemy_killed)
	EventBus.boss_died.connect(_on_boss_died)
	EventBus.player_leveled_up.connect(_on_player_leveled_up)
	EventBus.player_damaged.connect(_on_player_damaged)
	EventBus.upgrade_collected.connect(_on_upgrade_collected)
	EventBus.meta_upgrade_purchased.connect(_on_meta_upgrade_purchased)
	EventBus.character_unlocked.connect(_on_character_unlocked)
	EventBus.event_room_complete.connect(_on_event_room_complete)
	EventBus.secret_room_entered.connect(_on_secret_room_entered)


func _exit_tree() -> void:
	if not EventBus:
		return
	var pairs := {
		&"run_started": _on_run_started,
		&"run_ended": _on_run_ended,
		&"arena_complete": _on_arena_complete,
		&"enemy_killed": _on_enemy_killed,
		&"boss_died": _on_boss_died,
		&"player_leveled_up": _on_player_leveled_up,
		&"player_damaged": _on_player_damaged,
		&"upgrade_collected": _on_upgrade_collected,
		&"meta_upgrade_purchased": _on_meta_upgrade_purchased,
		&"character_unlocked": _on_character_unlocked,
		&"event_room_complete": _on_event_room_complete,
		&"secret_room_entered": _on_secret_room_entered,
	}
	for sig_name: StringName in pairs:
		if EventBus.is_connected(sig_name, pairs[sig_name]):
			EventBus.disconnect(sig_name, pairs[sig_name])


## Prueft ob ein Achievement bereits freigeschaltet ist.
func is_unlocked(id: StringName) -> bool:
	if not MetaProgression:
		return false
	return id in MetaProgression.unlocked_achievements


## Schaltet ein Achievement frei (idempotent).
func unlock(id: StringName) -> void:
	if not MetaProgression or is_unlocked(id) or not (id in ACHIEVEMENTS):
		return
	MetaProgression.unlocked_achievements.append(id)
	MetaProgression.save_progression()
	if EventBus:
		var loc_key := "ACHIEVE_" + id.to_upper() + "_TITLE"
		EventBus.achievement_unlocked.emit(id, Loc.t(loc_key))
	_steam_unlock(id)
	print("[Achievement] Freigeschaltet: ", id)


## Delegiert Steam-Unlock an SteamManager (GodotSteam-Abstraktionsschicht).
## Wenn GodotSteam nicht verfuegbar ist, wird der Aufruf in SteamManager still ignoriert.
func _steam_unlock(id: StringName) -> void:
	var steam_id: String = ACHIEVEMENTS[id].get("steam_id", "")
	if steam_id.is_empty():
		return
	SteamManager.unlock_achievement(steam_id)


## Wird von HUD aufgerufen wenn Combo-Wert erreicht wird.
func notify_combo(count: int) -> void:
	if count >= 10:
		unlock(&"combo_wahnsinn")
	if count >= 25:
		unlock(&"combo_gott")


## Wird von event_room_controller aufgerufen wenn Angebot abgelehnt.
func notify_offer_declined() -> void:
	unlock(&"vollzeit_rebell")


func _on_run_started() -> void:
	_run_kills = 0
	_arena_took_damage = false
	_run_booked = false


func _on_arena_complete(_arena_index: int) -> void:
	if not _arena_took_damage:
		unlock(&"unberuehrt")
	_arena_took_damage = false


func _on_run_ended(stats: Dictionary) -> void:
	# Lifetime-Stats enthalten den Run-Anteil jetzt bereits (MetaProgression-Handler
	# lief zuerst) — VOR den Checks setzen, sonst zählen Kills/Bosse/Events doppelt.
	_run_booked = true
	var is_victory: bool = bool(stats.get("is_victory", false))
	if is_victory:
		unlock(&"erster_sieg")
		_check_character_achievements()
		var run_time: float = float(stats.get("time_seconds", 0.0))
		if run_time > 0.0 and run_time <= 1500.0:
			unlock(&"wieselflink")
	_check_lifetime_achievements()


func _on_enemy_killed(_enemy: Node, _pos: Vector2) -> void:
	unlock(&"erster_kill")
	_run_kills += 1
	if _run_kills >= 100:
		unlock(&"buero_aufstand")
	if _run_kills >= 500:
		unlock(&"massenentlassung")
	_check_total_kills()


func _on_boss_died() -> void:
	unlock(&"erster_chef")
	_check_boss_count()


func _is_remote_coop_event() -> bool:
	if CoopManager and CoopManager.is_coop() and EventBus and is_instance_valid(EventBus.active_event_player):
		var ep := EventBus.active_event_player
		if ep.has_method("_is_my_coop_player") and not ep._is_my_coop_player():
			return true
	return false


func _on_player_leveled_up(new_level: int) -> void:
	if _is_remote_coop_event():
		return
	if new_level >= 10:
		unlock(&"aufstieg")
	if new_level >= 20:
		unlock(&"befoerderung")


func _on_player_damaged(_amount: float, _source: Node) -> void:
	if _is_remote_coop_event():
		return
	_arena_took_damage = true


func _on_upgrade_collected(_data: Resource) -> void:
	if _is_remote_coop_event():
		return
	_check_unique_upgrades()


func _on_meta_upgrade_purchased(_upgrade_id: StringName) -> void:
	_check_meta_purchases()
	_check_artefakte()


func _on_character_unlocked(char_id: StringName) -> void:
	if char_id == &"null":
		unlock(&"null_erreich")


func _on_event_room_complete() -> void:
	if _current_event_rooms() >= 10:
		unlock(&"buero_diplomat")


func _on_secret_room_entered() -> void:
	unlock(&"geheimakte")


func _check_lifetime_achievements() -> void:
	_check_total_kills()
	_check_boss_count()
	_check_run_count()
	_check_ally_kills()
	_check_playtime()
	_check_meta_purchases()
	_check_artefakte()
	_check_event_rooms()
	_check_unique_upgrades()


func _current_total_kills() -> int:
	var run_part: int = RunManager.kills_this_run if (RunManager and not _run_booked) else 0
	return MetaProgression.total_kills_all_time + run_part


func _current_total_bosses() -> int:
	var run_part: int = RunManager.bosses_killed if (RunManager and not _run_booked) else 0
	return MetaProgression.total_bosses_killed + run_part


func _current_event_rooms() -> int:
	var run_part: int = RunManager.event_rooms_this_run if (RunManager and not _run_booked) else 0
	return MetaProgression.event_rooms_completed + run_part


func _current_unique_upgrade_count() -> int:
	var seen: Array[StringName] = MetaProgression.total_unique_upgrade_ids.duplicate()
	if RunManager:
		for uid: StringName in RunManager.applied_upgrade_ids:
			if not seen.has(uid):
				seen.append(uid)
	return seen.size()


func _check_total_kills() -> void:
	var kills := _current_total_kills()
	if kills >= 5000:
		unlock(&"betriebsklima")
	if kills >= 20000:
		unlock(&"volkszorn")


func _check_boss_count() -> void:
	var bosses := _current_total_bosses()
	if bosses >= 5:
		unlock(&"mittleres_management")
	if bosses >= 15:
		unlock(&"reorganisation")


func _check_run_count() -> void:
	var runs := MetaProgression.runs_completed
	if runs >= 5:
		unlock(&"stammarbeiter")
	if runs >= 25:
		unlock(&"lebensarbeiter")
	if runs >= 40:
		unlock(&"vierzig_jahre_treu")


func _check_character_achievements() -> void:
	var won_with := MetaProgression.characters_won_with
	if won_with.size() >= 3:
		unlock(&"vielseiter")
	const ALL_CHARS: Array[StringName] = [
		&"klaus", &"roxy", &"unit_404", &"dr_fleisch",
		&"ingrid", &"kosta", &"sabine", &"carmen", &"jurgen", &"null",
		&"maxim", &"robert", &"albune",
	]
	var all_won := true
	for cid in ALL_CHARS:
		if not (cid in won_with):
			all_won = false
			break
	if all_won:
		unlock(&"hr_albtraum")


func _check_unique_upgrades() -> void:
	var count := _current_unique_upgrade_count()
	if count >= 20:
		unlock(&"upgrade_junkie")
	if count >= 40:
		unlock(&"upgrade_sucht")


func _check_artefakte() -> void:
	if MetaProgression.artefakt_notfallkoffer and MetaProgression.artefakt_sicherheitsausweis \
			and MetaProgression.artefakt_ueberstunden_chip and MetaProgression.artefakt_magnet_implantat:
		unlock(&"komplettausstattung")


func _check_ally_kills() -> void:
	if MetaProgression.ally_kills_lifetime >= 50:
		unlock(&"delegationsmeister")


func _check_playtime() -> void:
	# 10 Stunden = 36000 Sekunden
	if MetaProgression.total_playtime_seconds >= 36000.0:
		unlock(&"ueberstunden_koenig")


func _check_meta_purchases() -> void:
	var total: int = MetaProgression.hp_upgrades_bought \
		+ MetaProgression.speed_upgrades_bought \
		+ MetaProgression.attack_speed_upgrades \
		+ MetaProgression.luck_upgrades_bought \
		+ MetaProgression.aoe_upgrades_bought \
		+ MetaProgression.damage_upgrades_bought \
		+ MetaProgression.xp_upgrades_bought \
		+ (1 if MetaProgression.start_upgrade_unlocked else 0) \
		+ (1 if MetaProgression.reroll_unlocked else 0)
	if total >= 5:
		unlock(&"investition")


func _check_event_rooms() -> void:
	if _current_event_rooms() >= 10:
		unlock(&"buero_diplomat")

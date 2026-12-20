## MetaProgression — MeatCoins™, permanente Upgrades, Unlocks
## Zweck: Persistente Währung und Upgrades über Runs hinweg (Roguelike-Meta-Loop).
## Abhängigkeiten: EventBus (Autoload).
## Persistenz: ConfigFile in user://meta_progression.save.
## Autoload: Als Singleton empfohlen.
## Edge Case: Bei fehlendem Save-File bleibt load_progression still; Defaults bleiben aktiv.
## Save Hardening: Schema-Version + Backup (.save.bak) vor jedem Ueberschreiben.

extends Node

const SAVE_PATH: String = "user://meta_progression.save"
const BACKUP_PATH: String = "user://meta_progression.save.bak"
const CLOUD_FILENAME: String = "meta_progression.save"
const CURRENT_SAVE_VERSION: int = 8
## Reine, autoload-freie Save-Transfer-/Integritäts-Logik (SAVE 2026-06-04).
const SaveTransfer := preload("res://scripts/core/save_transfer.gd")
const KEY_COINS: StringName = "meat_coins"
const KEY_HP_UPGRADES: StringName = "hp_upgrades"
const KEY_REROLL_UNLOCK: StringName = "reroll_unlock"
const KEY_START_WEAPON_LEVEL: StringName = "start_weapon_level"
const KEY_BOSS_KILL_STREAK: StringName = "boss_kill_streak"

var meat_coins: int = 0
const COIN_GAIN_MULTIPLIER: float = 1.5
var hp_upgrades_bought: int = 0
var reroll_unlocked: bool = false
var start_weapon_level: int = 0
var boss_kill_streak: int = 0
var runs_completed: int = 0
var unlocked_characters: Array[StringName] = [&"klaus"]
var unlocked_weapon_ids: Array[StringName] = []

var speed_upgrades_bought: int = 0
var attack_speed_upgrades: int = 0
var luck_upgrades_bought: int = 0
var aoe_upgrades_bought: int = 0
var damage_upgrades_bought: int = 0
var xp_upgrades_bought: int = 0
var start_upgrade_unlocked: bool = false

# Highscores (persistiert)
var best_kills: int = 0
var best_damage: float = 0.0
var best_level: int = 1
var best_run_time: float = 0.0  # Nur bei Final-Victory gesetzt; 0.0 = noch kein Full-Clear
var best_endless_waves: int = 0

# Lifetime Stats (akkumuliert ueber alle Runs)
var total_kills_all_time: int = 0
var total_playtime_seconds: float = 0.0
var total_bosses_killed: int = 0

# Unlock-Tracking (Lifetime)
var ally_kills_lifetime: int = 0
var event_rooms_completed: int = 0
var secret_room_visited: bool = false
var ceo_floor_completed: bool = false
var characters_won_with: Array[StringName] = []
var total_unique_upgrade_ids: Array[StringName] = []
var map_quest_elites_killed: int = 0
var map_quest_zones_completed: int = 0
var map_quest_chests_opened: int = 0

# Achievements (freigeschaltete Achievement-IDs)
var unlocked_achievements: Array[StringName] = []

# NCPF (Non-Compliance-Penalty-Fees) — UI-Name fuer MeatCoins
# ncpf_earned_total: kumulierte verdiente NCPFs ueber alle Runs (nur Run-End-Ertraege)
var ncpf_earned_total: int = 0

# Golden Parachute Unique: bei Tod Scrap 1:1 konvertieren statt Formel
# Reset in RunManager.start_run(), nicht in run_ended (Screen laedt nach run_ended)
var golden_parachute_active: bool = false

# Unique Upgrades: im Shop freigeschaltete Upgrade-IDs (Shop-Gate)
var unlocked_uniques: Array[StringName] = []

# Biome-Unlock-Fortschritt: 0 = nur Buerohoelle, 3 = alle 4 Biome (inkl. Kantine)
var max_unlocked_biome: int = 0

# Artefakte (permanente Sonder-Boni, einmalig freischaltbar)
var artefakt_notfallkoffer: bool = false    # +25 Max HP beim Run-Start
var artefakt_sicherheitsausweis: bool = false  # +7 Armor beim Run-Start
var artefakt_ueberstunden_chip: bool = false   # +7% Attack Speed + Move Speed
var artefakt_magnet_implantat: bool = false    # +50% Pickup-Magnetbereich

# R2-STAB-05: Save-IO laeuft ueber WorkerThreadPool statt eines pro-Save frisch
# allokierten Thread. _save_task_id haelt den laufenden Task; -1 = kein Task aktiv.
# Serialisierung: vor jedem neuen Task wird ein evtl. laufender vorheriger Task
# abgewartet (wait_for_task_completion ist idempotent/safe auf bereits fertige Tasks),
# sodass nie zwei Tasks gleichzeitig dieselbe Datei schreiben.
var _save_task_id: int = -1
## ELEG-06: deferred-save flag — coalesces rapid successive save calls into one disk write.
var _save_queued: bool = false


func _exit_tree() -> void:
	if EventBus:
		if EventBus.run_ended.is_connected(_on_run_ended):
			EventBus.run_ended.disconnect(_on_run_ended)
		if EventBus.secret_room_entered.is_connected(_on_secret_room_entered):
			EventBus.secret_room_entered.disconnect(_on_secret_room_entered)
		if EventBus.arena_complete.is_connected(_on_arena_complete):
			EventBus.arena_complete.disconnect(_on_arena_complete)
		if EventBus.run_started.is_connected(_on_run_started_clear_bookings):
			EventBus.run_started.disconnect(_on_run_started_clear_bookings)
		if EventBus.map_quest_progressed.is_connected(_on_map_quest_progressed):
			EventBus.map_quest_progressed.disconnect(_on_map_quest_progressed)
	# Flush any pending deferred save before the node leaves the tree.
	# Wenn noch ein deferred Save aussteht, diesen jetzt synchron schreiben (kein
	# verlorener Write) — und zwar OHNE neuen Pool-Task, da die SceneTree evtl. schon
	# abgebaut wird. Vorher den ggf. laufenden Task joinen, damit keine zwei Writer
	# kollidieren.
	_join_save_task()
	if _save_queued:
		_save_queued = false
		var cfg := _build_save_config()
		_save_progression_threaded(cfg)


## Wartet einen evtl. laufenden Save-Pool-Task ab und gibt das Feld frei.
## wait_for_task_completion ist auf bereits abgeschlossene Tasks idempotent (gibt OK).
func _join_save_task() -> void:
	if _save_task_id != -1:
		WorkerThreadPool.wait_for_task_completion(_save_task_id)
		_save_task_id = -1


func _ready() -> void:
	load_progression()
	if EventBus:
		if not EventBus.run_ended.is_connected(_on_run_ended):
			EventBus.run_ended.connect(_on_run_ended)
		if not EventBus.secret_room_entered.is_connected(_on_secret_room_entered):
			EventBus.secret_room_entered.connect(_on_secret_room_entered)
		if not EventBus.arena_complete.is_connected(_on_arena_complete):
			EventBus.arena_complete.connect(_on_arena_complete)
		# R3-STAB-03: Session-Guard-Dict beim Run-Start leeren (verhindert unbegrenztes Wachstum).
		if not EventBus.run_started.is_connected(_on_run_started_clear_bookings):
			EventBus.run_started.connect(_on_run_started_clear_bookings)
		if not EventBus.map_quest_progressed.is_connected(_on_map_quest_progressed):
			EventBus.map_quest_progressed.connect(_on_map_quest_progressed)


func _sync_steam_stats() -> void:
	if not SteamManager or not SteamManager.is_available:
		return
	SteamManager.set_stat_int("KILLS_TOTAL", total_kills_all_time)
	SteamManager.set_stat_int("RUNS_TOTAL", runs_completed)
	SteamManager.set_stat_int("BOSSES_TOTAL", total_bosses_killed)
	SteamManager.set_stat_int("EVENT_ROOMS_TOTAL", event_rooms_completed)


func _on_run_ended(stats: Dictionary) -> void:
	# Coins werden im Death/Victory Screen berechnet und direkt addiert (GDD-Formel).
	# Hier NICHT nochmal addieren — war Ursache für Doppel-Coins.
	# SWARM-BUG-65: Quit-Spam aus Raum 0 zählt nicht als Run (Kosta-Unlock
	# 'runs_completed >= 5' war sonst per Sofort-Quit farmbar). Wave-Arenas
	# emittieren kein room_cleared, daher zählen auch biomes_completed > 0 oder kills > 0.
	if bool(stats.get("is_victory", false)) or int(stats.get("rooms_cleared", 0)) > 0 \
			or int(stats.get("biomes_completed", 0)) > 0 or int(stats.get("kills", 0)) > 0:
		runs_completed += 1
	total_kills_all_time += maxi(0, int(stats.get("kills", 0)))
	total_playtime_seconds += _sanitize_non_negative_float(stats.get("time_seconds", 0.0))
	total_bosses_killed += maxi(0, int(stats.get("bosses_killed", 0)))
	ally_kills_lifetime += maxi(0, int(stats.get("ally_kills", 0)))
	event_rooms_completed += maxi(0, int(stats.get("event_rooms", 0)))

	# Unique Upgrades: neue IDs mergen
	var run_upgrades = stats.get("applied_upgrade_ids", [])
	if run_upgrades is Array:
		for uid in run_upgrades:
			var sn := StringName(uid)
			if not (sn in total_unique_upgrade_ids):
				total_unique_upgrade_ids.append(sn)

	# Gewonnene Characters tracken
	var is_victory: bool = bool(stats.get("is_victory", false))
	if is_victory:
		var char_id := StringName(stats.get("character_id", ""))
		if char_id != &"" and not (char_id in characters_won_with):
			characters_won_with.append(char_id)

	save_progression()
	_sync_steam_stats()
	var newly_unlocked := check_unlocks()
	for char_id in newly_unlocked:
		if EventBus:
			EventBus.character_unlocked.emit(char_id)


func _on_secret_room_entered() -> void:
	if secret_room_visited:
		return
	secret_room_visited = true
	save_progression()
	var newly_unlocked := check_unlocks()
	for char_id in newly_unlocked:
		if EventBus:
			EventBus.character_unlocked.emit(char_id)


func _on_arena_complete(arena_index: int) -> void:
	const CEO_ARENA_INDEX: int = 2
	if arena_index != CEO_ARENA_INDEX or ceo_floor_completed:
		return
	ceo_floor_completed = true
	save_progression()
	var newly_unlocked := check_unlocks()
	for char_id in newly_unlocked:
		if EventBus:
			EventBus.character_unlocked.emit(char_id)


## Lifetime progress is saved on the event, including runs ended without victory.
func _on_map_quest_progressed(kind: StringName) -> void:
	if RunManager and "cheat_run" in RunManager and RunManager.cheat_run:
		return
	match kind:
		&"elite_killed":
			map_quest_elites_killed += 1
		&"zone_completed":
			map_quest_zones_completed += 1
		&"chest_opened":
			map_quest_chests_opened += 1
		_:
			return
	for char_id in check_unlocks():
		if EventBus:
			EventBus.character_unlocked.emit(char_id)
	save_progression()


## Prueft alle Unlock-Bedingungen und schaltet Charaktere frei wenn erfuellt.
## Gibt Array der neu freigeschalteten Charakter-IDs zurueck.
func check_unlocks() -> Array[StringName]:
	var newly_unlocked: Array[StringName] = []
	var conditions: Dictionary = {
		&"unit_404":   total_bosses_killed >= 3,
		&"dr_fleisch": map_quest_elites_killed >= 50,
		&"robert":     map_quest_zones_completed >= 50,
		&"albune":     map_quest_chests_opened >= 100,
		&"ingrid":     ally_kills_lifetime >= 50,
		&"kosta":      runs_completed >= 5,
		&"sabine":     total_bosses_killed >= 5,
		&"carmen":     ceo_floor_completed,
		&"jurgen":     event_rooms_completed >= 15,
		&"null":       _has_won_with_all_others(),
	}
	for char_id: StringName in conditions:
		if conditions[char_id] and not has_character_unlocked(char_id):
			unlocked_characters.append(char_id)
			newly_unlocked.append(char_id)
	if newly_unlocked.size() > 0:
		save_progression()
	return newly_unlocked


const NULL_REQUIRED_CHARS: Array[StringName] = [
	&"klaus", &"roxy", &"unit_404", &"dr_fleisch",
	&"ingrid", &"kosta", &"sabine", &"carmen", &"jurgen",
]


func count_null_unlock_wins() -> int:
	var count := 0
	for char_id in NULL_REQUIRED_CHARS:
		if char_id in characters_won_with:
			count += 1
	return count


func _has_won_with_all_others() -> bool:
	return count_null_unlock_wins() >= NULL_REQUIRED_CHARS.size()


func get_character_unlock_progress(char_id: StringName) -> String:
	match char_id:
		&"unit_404":   return "[%d/3]" % mini(total_bosses_killed, 3)
		&"dr_fleisch": return "[%d/50]" % mini(map_quest_elites_killed, 50)
		&"robert":     return "[%d/50]" % mini(map_quest_zones_completed, 50)
		&"albune":     return "[%d/100]" % mini(map_quest_chests_opened, 100)
		&"ingrid":     return "[%d/50]" % mini(ally_kills_lifetime, 50)
		&"kosta":      return "[%d/5]" % mini(runs_completed, 5)
		&"sabine":     return "[%d/5]" % mini(total_bosses_killed, 5)
		&"jurgen":     return "[%d/15]" % mini(event_rooms_completed, 15)
		&"null":       return "[%d/%d]" % [mini(count_null_unlock_wins(), NULL_REQUIRED_CHARS.size()), NULL_REQUIRED_CHARS.size()]
	return ""

## Zentrale Methode für alle Coin-Zugänge (Run-End, Pickups, Events).
## Positive Coin-Gains erhalten global den COIN_GAIN_MULTIPLIER.
func add_coins(amount: int) -> void:
	if amount <= 0:
		return
	var granted := get_coin_gain_amount(amount)
	meat_coins += granted
	save_progression()
	if EventBus:
		EventBus.meat_coins_earned.emit(granted)


## Gedroppte Coin-Pickups (Elite/Boss-Piñata) — FACE VALUE, KEIN Multiplikator.
## Sofort gutgeschrieben; Persistenz debounced über save_progression().
func add_dropped_meat_coins(n: int) -> void:
	if n <= 0:
		return
	meat_coins += n
	if EventBus:
		EventBus.meat_coins_earned.emit(n)
	save_progression()


func get_coin_gain_amount(amount: int) -> int:
	if amount <= 0:
		return amount
	return int(amount * COIN_GAIN_MULTIPLIER)

func can_afford(cost: int) -> bool:
	return cost >= 0 and meat_coins >= cost

func spend_coins(amount: int, persist: bool = true) -> bool:
	if amount <= 0 or not can_afford(amount):
		return false
	meat_coins -= amount
	if persist:
		save_progression()
	return true

## Generic helpers — reduce 7×buy + 7×refund boilerplate (ELEG-01)
func _buy_stat(var_name: StringName, cost: int, max_count: int) -> bool:
	var current: int = get(var_name)
	if current >= max_count or not spend_coins(cost, false):
		return false
	set(var_name, current + 1)
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(var_name)
	save_progression()
	return true

func _refund_stat(var_name: StringName, cost: int) -> bool:
	var current: int = get(var_name)
	if current <= 0:
		return false
	set(var_name, current - 1)
	meat_coins += cost
	save_progression()
	return true


## SWARM-ARCH-01: Stat-Preise kommen aus MetaShopCatalog (einzige Preisquelle),
## keine doppelt hartkodierten Magic Numbers mehr (UI las dieselben Werte separat).
func buy_hp_upgrade() -> bool:          return _buy_stat(&"hp_upgrades_bought",    MetaShopCatalog.price_of(&"hp"), 5)

func unlock_reroll() -> bool:
	const COST: int = 1500
	if reroll_unlocked or not spend_coins(COST, false):
		return false
	reroll_unlocked = true
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(&"reroll")
	save_progression()
	return true


func buy_speed_upgrade() -> bool:        return _buy_stat(&"speed_upgrades_bought",   MetaShopCatalog.price_of(&"speed"), 3)
func buy_attack_speed_upgrade() -> bool: return _buy_stat(&"attack_speed_upgrades",   MetaShopCatalog.price_of(&"atk_spd"), 3)
func buy_luck_upgrade() -> bool:         return _buy_stat(&"luck_upgrades_bought",     MetaShopCatalog.price_of(&"luck"), 3)
func buy_aoe_upgrade() -> bool:          return _buy_stat(&"aoe_upgrades_bought",      MetaShopCatalog.price_of(&"aoe"), 3)
func buy_damage_upgrade() -> bool:       return _buy_stat(&"damage_upgrades_bought",   MetaShopCatalog.price_of(&"damage"), 3)
func buy_xp_upgrade() -> bool:           return _buy_stat(&"xp_upgrades_bought",       MetaShopCatalog.price_of(&"xp"), 3)


func unlock_start_upgrade() -> bool:
	var cost := MetaShopCatalog.price_of(&"start_upgrade")  # SWARM-ARCH-01
	if start_upgrade_unlocked or not spend_coins(cost, false):
		return false
	start_upgrade_unlocked = true
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(&"start_upgrade")
	save_progression()
	return true


## SWARM-ARCH-01: Preis kommt aus MetaShopCatalog — die UI kann keinen eigenen
## (divergierenden) Preis mehr durchreichen.
func unlock_weapon(weapon_id: StringName) -> bool:
	var cost := MetaShopCatalog.price_of(weapon_id)
	if cost <= 0 or weapon_id in unlocked_weapon_ids or not spend_coins(cost, false):
		return false
	unlocked_weapon_ids.append(weapon_id)
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(weapon_id)
	save_progression()
	return true


func unlock_character(char_id: StringName) -> bool:
	var cost := MetaShopCatalog.price_of(char_id)
	if cost <= 0 or char_id in unlocked_characters or not spend_coins(cost, false):
		return false
	unlocked_characters.append(char_id)
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(char_id)
	save_progression()
	return true


func get_bonus_speed_pct() -> float:
	return speed_upgrades_bought * 0.05

func get_bonus_attack_speed_pct() -> float:
	return attack_speed_upgrades * 0.05

func get_bonus_luck_pct() -> float:
	return luck_upgrades_bought * 0.10

func get_bonus_aoe_pct() -> float:
	return aoe_upgrades_bought * 0.10

func get_bonus_damage_pct() -> float:
	return damage_upgrades_bought * 0.05

func get_bonus_xp_pct() -> float:
	return xp_upgrades_bought * 0.10

func has_start_upgrade() -> bool:
	return start_upgrade_unlocked

const _STARTER_WEAPONS: Dictionary = {
	&"klaus": &"toaster_arm", &"roxy": &"staubsauger", &"unit_404": &"mikrowelle",
	&"dr_fleisch": &"biohazard_spitter", &"ingrid": &"meeting_protokoll",
	&"kosta": &"spreadsheet", &"sabine": &"der_locher", &"carmen": &"redacted_file",
	&"jurgen": &"der_wischmopp", &"null": &"ping",
	&"maxim": &"fallakte", &"robert": &"grease_gun", &"albune": &"mainframe_stab",
}

func has_weapon_unlocked(id: StringName) -> bool:
	if id in unlocked_weapon_ids:
		return true
	for char_id: StringName in unlocked_characters:
		if _STARTER_WEAPONS.get(char_id) == id:
			return true
	return false

func has_character_unlocked(id: StringName) -> bool:
	return id in unlocked_characters

func get_start_extra_hp() -> int:
	return hp_upgrades_bought  # +1 Max HP pro Kauf (max 5)

func has_reroll() -> bool:
	return reroll_unlocked

## M5 Koop: Snapshot der Meta-Boni-Werte für die per-Peer-Übertragung an den Host.
## Jeder Client sendet seinen Snapshot; der Host wendet ihn auf den Spieler dieses Peers an.
func get_meta_bonus_snapshot() -> Dictionary:
	return {
		"start_extra_hp": get_start_extra_hp(),
		"bonus_speed_pct": get_bonus_speed_pct(),
		"bonus_attack_speed_pct": get_bonus_attack_speed_pct(),
		"bonus_luck_pct": get_bonus_luck_pct(),
		"bonus_aoe_pct": get_bonus_aoe_pct(),
		"bonus_damage_pct": get_bonus_damage_pct(),
		"bonus_xp_pct": get_bonus_xp_pct(),
		"artefakt_notfallkoffer": artefakt_notfallkoffer,
		"artefakt_sicherheitsausweis": artefakt_sicherheitsausweis,
		"artefakt_ueberstunden_chip": artefakt_ueberstunden_chip,
		"artefakt_magnet_implantat": artefakt_magnet_implantat,
	}


static func _clamp_meta_float(val: Variant, max_val: float) -> float:
	var f: float = float(val) if (val is int or val is float) else 0.0
	return clampf(f, 0.0, max_val) if is_finite(f) else 0.0


## snap leer (Default) → aus self bauen (SP + host-eigener Spieler, Verhalten unverändert).
## Im Koop übergibt der Host den Snapshot des jeweiligen Peers → per-Client-Meta-Boni.
func apply_meta_bonuses(ctrl: CharacterController, snap: Dictionary = {}) -> void:
	if not is_instance_valid(ctrl) or not ctrl.stats:
		return
	if snap.is_empty():
		snap = get_meta_bonus_snapshot()
	var s := ctrl.stats

	var hp_bonus: float = _clamp_meta_float(snap.get("start_extra_hp", 0.0), 100.0) * 10.0
	if hp_bonus > 0.0:
		s.max_hp += hp_bonus
		s.current_hp = s.max_hp
		if is_instance_valid(ctrl.health_component):
			ctrl.health_component.set_max_hp(s.max_hp, true)

	var speed_b: float = _clamp_meta_float(snap.get("bonus_speed_pct", 0.0), 5.0)
	if speed_b > 0.0:
		s.move_speed *= (1.0 + speed_b)

	var as_b: float = _clamp_meta_float(snap.get("bonus_attack_speed_pct", 0.0), 5.0)
	if as_b > 0.0:
		s.attack_speed_multiplier *= (1.0 + as_b)

	s.luck += _clamp_meta_float(snap.get("bonus_luck_pct", 0.0), 5.0)

	var aoe_b: float = _clamp_meta_float(snap.get("bonus_aoe_pct", 0.0), 5.0)
	if aoe_b > 0.0:
		s.aoe_size_scale *= (1.0 + aoe_b)

	var dmg_b: float = _clamp_meta_float(snap.get("bonus_damage_pct", 0.0), 5.0)
	if dmg_b > 0.0:
		s.damage_multiplier *= (1.0 + dmg_b)

	var xp_b: float = _clamp_meta_float(snap.get("bonus_xp_pct", 0.0), 5.0)
	if xp_b > 0.0:
		s.xp_multiplier *= (1.0 + xp_b)

	if snap.get("artefakt_notfallkoffer", false):
		s.max_hp += 25.0
		s.current_hp = s.max_hp
		if is_instance_valid(ctrl.health_component):
			ctrl.health_component.set_max_hp(s.max_hp, true)

	if snap.get("artefakt_sicherheitsausweis", false):
		s.armor += 7.0

	if snap.get("artefakt_ueberstunden_chip", false):
		s.attack_speed_multiplier *= 1.07
		s.move_speed *= 1.07

	if snap.get("artefakt_magnet_implantat", false):
		s.magnet_multiplier *= 1.5
		if EventBus:
			var prev_ep: Node = EventBus.active_event_player
			EventBus.active_event_player = ctrl
			EventBus.magnet_radius_changed.emit(s.magnet_multiplier)
			EventBus.active_event_player = prev_ep

# --- Artefakte ---
# GD-REV P2.1 / GD-001: Generischer Kauf/Refund über MetaShopCatalog (einzige Preisquelle).
# Ersetzt die 8 früheren unlock_artefakt_*/refund_artefakt_*-Sondermethoden. Besitz bleibt
# in den artefakt_<id>: bool-Properties (Save-Kompat). persist=false → kein Save (Tests).

## Kauft ein Katalog-Item: bucht exakt den Katalogpreis ab und setzt das Besitz-Property.
## Liefert false bei unbekanntem Item, bereits besessenem Item oder zu wenig Guthaben.
func buy_catalog_item(id: StringName, persist: bool = true) -> bool:
	var entry := MetaShopCatalog.get_entry(id)
	# SWARM-ARCH-01: reine Preis-Einträge (boni/waffen/charaktere/uniques) haben
	# kein tier_prop — die laufen über ihre eigenen buy_*/unlock_*-Pfade.
	if entry.is_empty() or not entry.has("tier_prop"):
		return false
	var prop: StringName = entry["tier_prop"]
	if bool(get(prop)):
		return false
	var balance_before: int = meat_coins
	if not spend_coins(int(entry["price"]), false):
		return false
	set(prop, true)
	if persist and EventBus:
		EventBus.meta_upgrade_purchased.emit(id)
	if persist and Telemetry:  # GD-REV P4.1
		Telemetry.log_shop_transaction("buy", String(id), int(entry["price"]), balance_before, meat_coins)
	if persist:
		save_progression()
	return true


## Erstattet ein Katalog-Item: gibt exakt den Katalogpreis zurück und entzieht den Besitz.
## Liefert false bei unbekanntem oder nicht besessenem Item.
func refund_catalog_item(id: StringName, persist: bool = true) -> bool:
	var entry := MetaShopCatalog.get_entry(id)
	# SWARM-ARCH-01: reine Preis-Einträge ohne tier_prop laufen über eigene Pfade.
	if entry.is_empty() or not entry.has("tier_prop"):
		return false
	var prop: StringName = entry["tier_prop"]
	if not bool(get(prop)):
		return false
	var balance_before: int = meat_coins
	set(prop, false)
	meat_coins += int(entry["price"])
	if persist and Telemetry:  # GD-REV P4.1
		Telemetry.log_shop_transaction("refund", String(id), int(entry["price"]), balance_before, meat_coins)
	if persist:
		save_progression()
	return true


# GD-REV P2.2 / GD-003 (Delta-Modell 2026-06-10): Run-Reward-Verbuchung.
# Session-State pro run_id: wie viel der KUMULATIVEN Formel bereits ausgezahlt
# wurde + ob der Streak schon erhöht wurde. Jeder Result-Screen zahlt nur den
# Zuwachs gegenüber dem bereits Gezahlten — Biom 2+ zahlt damit wieder aus,
# Screen-Reopen bleibt automatisch ein 0-Delta (alter run_id-Guard entfällt).
# Breakdown kommt aus RunRewardResolver.resolve() (reine Daten, kumulativ).
var _run_payouts: Dictionary = {}  # run_id -> {"paid": int, "streak_advanced": bool}


## R3-STAB-03: Bei Run-Start leeren. Ein neuer Run-Start macht alte Stände obsolet.
func _on_run_started_clear_bookings() -> void:
	_run_payouts.clear()


## Zahlt das Delta zwischen breakdown.final_ncpfs (kumulativ) und dem in diesem
## Run bereits Gezahlten aus. Liefert den tatsächlich gebuchten Betrag (0, wenn
## der Stand nicht gewachsen ist — z.B. Screen-Reopen oder Death-Formel unter
## bereits gezahltem Victory-Stand). Streak-Advance (Final-Victory) genau einmal
## pro Run. Screens zeigen den Rückgabewert an, nicht final_ncpfs.
func book_run_reward(breakdown: Dictionary, run_id: int, persist: bool = true) -> int:
	var entry: Dictionary = _run_payouts.get(run_id, {"paid": 0, "streak_advanced": false})
	var final_ncpfs: int = int(breakdown.get("final_ncpfs", 0))
	var delta: int = maxi(0, final_ncpfs - int(entry["paid"]))
	var advance: bool = bool(breakdown.get("advance_streak", false)) and not bool(entry["streak_advanced"])
	if delta == 0 and not advance:
		return 0
	if delta > 0:
		meat_coins += delta
		ncpf_earned_total += delta
		entry["paid"] = int(entry["paid"]) + delta
		if EventBus:
			EventBus.meat_coins_earned.emit(delta)
	if advance:
		boss_kill_streak += 1
		entry["streak_advanced"] = true
	_run_payouts[run_id] = entry
	if persist and Telemetry:  # GD-REV P4.1: Breakdown + tatsächlich gebuchtes Delta als Payload
		var payload: Dictionary = breakdown.duplicate()
		payload["booked_delta"] = delta
		if not payload.has("final_ncpfs"):
			payload["final_ncpfs"] = final_ncpfs
		if not payload.has("outcome"):
			payload["outcome"] = "victory" if bool(breakdown.get("advance_streak", false)) else "run_end"
		Telemetry.log_reward_breakdown(payload, run_id)
	if persist:
		save_progression()
	return delta

## Vergleicht Kills, Level und (bei Final Victory) Zeit mit den gespeicherten Bestleistungen.
## Gibt zurück welche Werte neue Rekorde sind. Speichert automatisch wenn mindestens ein Rekord.
func check_and_update_highscores(kills: int, level: int, time_s: float, is_final_victory: bool, damage: float = 0.0, endless_waves: int = 0) -> Dictionary:
	var result := {"kills": false, "level": false, "time": false, "damage": false, "endless": false}
	if kills >= best_kills and kills > 0:
		best_kills = kills
		result["kills"] = true
	if level >= best_level and level > 1:
		best_level = level
		result["level"] = true
	if is_final_victory and is_finite(time_s) and time_s > 0.0 and (best_run_time == 0.0 or time_s <= best_run_time):
		best_run_time = time_s
		result["time"] = true
	if is_finite(damage) and damage >= best_damage and damage > 0.0:
		best_damage = damage
		result["damage"] = true
	if endless_waves >= best_endless_waves and endless_waves > 0:
		best_endless_waves = endless_waves
		result["endless"] = true
	if result["kills"] or result["level"] or result["time"] or result["damage"] or result["endless"]:
		save_progression()
	return result


## SWARM-ARCH-01: Refund-Beträge ebenfalls aus MetaShopCatalog (symmetrisch zu buy_*).
func refund_hp_upgrade() -> bool:           return _refund_stat(&"hp_upgrades_bought",    MetaShopCatalog.price_of(&"hp"))
func refund_speed_upgrade() -> bool:        return _refund_stat(&"speed_upgrades_bought",  MetaShopCatalog.price_of(&"speed"))
func refund_attack_speed_upgrade() -> bool: return _refund_stat(&"attack_speed_upgrades",  MetaShopCatalog.price_of(&"atk_spd"))
func refund_luck_upgrade() -> bool:         return _refund_stat(&"luck_upgrades_bought",    MetaShopCatalog.price_of(&"luck"))
func refund_aoe_upgrade() -> bool:          return _refund_stat(&"aoe_upgrades_bought",     MetaShopCatalog.price_of(&"aoe"))
func refund_damage_upgrade() -> bool:       return _refund_stat(&"damage_upgrades_bought",  MetaShopCatalog.price_of(&"damage"))
func refund_xp_upgrade() -> bool:           return _refund_stat(&"xp_upgrades_bought",      MetaShopCatalog.price_of(&"xp"))


func refund_start_upgrade() -> bool:
	if not start_upgrade_unlocked:
		return false
	start_upgrade_unlocked = false
	meat_coins += MetaShopCatalog.price_of(&"start_upgrade")  # SWARM-ARCH-01
	save_progression()
	return true


func refund_weapon(weapon_id: StringName) -> bool:
	if weapon_id not in unlocked_weapon_ids:
		return false
	unlocked_weapon_ids.erase(weapon_id)
	meat_coins += MetaShopCatalog.price_of(weapon_id)  # SWARM-ARCH-01
	save_progression()
	return true


func refund_character(char_id: StringName) -> bool:
	if char_id not in unlocked_characters:
		return false
	unlocked_characters.erase(char_id)
	meat_coins += MetaShopCatalog.price_of(char_id)  # SWARM-ARCH-01
	save_progression()
	return true


## ─── Unique Upgrades (Shop-Gate) ───

func is_unique_unlocked(upgrade_id: StringName) -> bool:
	return upgrade_id in unlocked_uniques


## SWARM-ARCH-01: Preis aus MetaShopCatalog statt UI-Parameter.
func unlock_unique(upgrade_id: StringName) -> bool:
	var cost := MetaShopCatalog.price_of(upgrade_id)
	if cost <= 0 or upgrade_id in unlocked_uniques or not spend_coins(cost, false):
		return false
	unlocked_uniques.append(upgrade_id)
	if EventBus:
		EventBus.meta_upgrade_purchased.emit(upgrade_id)
	save_progression()
	return true


func refund_unique(upgrade_id: StringName) -> bool:
	if upgrade_id not in unlocked_uniques:
		return false
	unlocked_uniques.erase(upgrade_id)
	meat_coins += MetaShopCatalog.price_of(upgrade_id)  # SWARM-ARCH-01
	save_progression()
	return true


func _archive_corrupt_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var corrupt_path := SAVE_PATH + ".corrupt.%d" % int(Time.get_unix_time_from_system())
	var dir := DirAccess.open("user://")
	if dir:
		dir.rename(SAVE_PATH.get_file(), corrupt_path.get_file())
		push_warning("[MetaProgression] Korrupter Save archiviert: %s" % corrupt_path)


## STAB-102: Laedt IMMER zuerst aus dem lokalen Save (Source-of-Truth beim Boot).
## Der Cloud-Download wird NICHT mehr synchron auf dem Boot-Pfad ausgefuehrt —
## ohne Netz/Steam wuerde das blockieren bzw. (durch die Autoload-Reihenfolge,
## MetaProgression laedt vor SteamManager) ohnehin still no-oppen. Cloud-Sync laeuft
## deferred nach (siehe _deferred_cloud_sync), sobald SteamManager initialisiert ist.
func load_progression() -> void:
	_load_local_save()
	# Cloud-Sync vom synchronen Boot-Pfad entkoppeln: erst nachdem alle Autoloads
	# (insb. SteamManager) bereit sind, auf einer naechsten Idle-Frame.
	call_deferred(&"_deferred_cloud_sync")


static func _sanitize_non_negative_float(val: Variant) -> float:
	var f: float = float(val)
	return f if (is_finite(f) and f > 0.0) else 0.0


## Liest ausschliesslich den lokalen Save in die Member-Variablen. Kein Netz-IO.
func _load_local_save() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) != OK:
		_archive_corrupt_save()
		if not FileAccess.file_exists(BACKUP_PATH) or cfg.load(BACKUP_PATH) != OK:
			return
		push_warning("[MetaProgression] Haupt-Save korrupt — Backup geladen.")
	if not verify_save_integrity(cfg):
		# Haupt-Save manipuliert/defekt: archivieren und Backup probieren statt
		# kompletten Progressionsverlust (Defaults), obwohl ein valides Backup liegt.
		_archive_corrupt_save()
		var bak_cfg := ConfigFile.new()
		if not FileAccess.file_exists(BACKUP_PATH) or bak_cfg.load(BACKUP_PATH) != OK \
				or not verify_save_integrity(bak_cfg):
			return
		push_warning("[MetaProgression] Haupt-Save manipuliert/defekt — Backup geladen.")
		cfg = bak_cfg
	# Schema version — v1 saves haben keinen version-Key (Wert 1 als Default).
	# Alle fehlenden Keys nutzen get_value-Defaults → kein Crash bei alten Saves.
	var _version: int = int(cfg.get_value("save", "version", 1))
	if _version > CURRENT_SAVE_VERSION:
		push_warning("[MetaProgression] Save-Version %d ist neuer als unterstützt (%d) — lade bekannte Felder." % [_version, CURRENT_SAVE_VERSION])
	meat_coins = maxi(0, int(cfg.get_value("meta", KEY_COINS, 0)))
	hp_upgrades_bought = maxi(0, int(cfg.get_value("meta", KEY_HP_UPGRADES, 0)))
	reroll_unlocked = bool(cfg.get_value("meta", KEY_REROLL_UNLOCK, false))
	start_weapon_level = maxi(0, int(cfg.get_value("meta", KEY_START_WEAPON_LEVEL, 0)))
	boss_kill_streak = maxi(0, int(cfg.get_value("meta", KEY_BOSS_KILL_STREAK, 0)))
	speed_upgrades_bought = maxi(0, int(cfg.get_value("meta", "speed_upgrades", 0)))
	attack_speed_upgrades = maxi(0, int(cfg.get_value("meta", "attack_speed_upgrades", 0)))
	luck_upgrades_bought = maxi(0, int(cfg.get_value("meta", "luck_upgrades", 0)))
	aoe_upgrades_bought = maxi(0, int(cfg.get_value("meta", "aoe_upgrades", 0)))
	damage_upgrades_bought = maxi(0, int(cfg.get_value("meta", "damage_upgrades", 0)))
	xp_upgrades_bought = maxi(0, int(cfg.get_value("meta", "xp_upgrades", 0)))
	start_upgrade_unlocked = bool(cfg.get_value("meta", "start_upgrade_unlocked", false))
	# Ersetzen statt mergen — bei Mid-Session-Reload (Import/Restore/Cloud-Sync)
	# dürfen keine Waffen aus dem alten Stand in den geladenen Save kontaminieren.
	# Immer zuerst leeren, damit auch korrupte Nicht-Array-Werte keinen alten Stand stehen lassen.
	unlocked_weapon_ids.clear()
	var saved_weapons = cfg.get_value("meta", "unlocked_weapons", [])
	if saved_weapons is Array:
		for id in saved_weapons:
			unlocked_weapon_ids.append(StringName(id))
	unlocked_characters.clear()
	var saved_chars = cfg.get_value("meta", "unlocked_characters", ["klaus"])
	if saved_chars is Array:
		for id in saved_chars:
			unlocked_characters.append(StringName(id))
	# Basis-Charaktere muessen auch bei korrupter/leer editierter Save-Liste erhalten bleiben.
	if not (&"klaus" in unlocked_characters):
		unlocked_characters.append(&"klaus")
	# V8: Roxy-Persistenz-Bug-Fix — Roxy war durch fehlenden save_progression()-Aufruf
	# nach unlock_character() verloren gegangen. Einmalige Wiederherstellung fuer betroffene Saves.
	if _version < 8 and not (&"roxy" in unlocked_characters):
		unlocked_characters.append(&"roxy")
	best_kills = maxi(0, int(cfg.get_value("highscores", "best_kills", 0)))
	best_level = maxi(1, int(cfg.get_value("highscores", "best_level", 1)))
	# V8: best_level war durch fehlenden xp_level-Save immer 1 — bei alten Saves zurücksetzen.
	if _version < 8 and best_level <= 1:
		best_level = 1  # bleibt 1; nächster Run schreibt echten Wert
	best_run_time = _sanitize_non_negative_float(cfg.get_value("highscores", "best_run_time", 0.0))
	best_damage = _sanitize_non_negative_float(cfg.get_value("highscores", "best_damage", 0.0))
	best_endless_waves = maxi(0, int(cfg.get_value("highscores", "best_endless_waves", 0)))
	runs_completed = maxi(0, int(cfg.get_value("meta", "runs_completed", 0)))
	total_kills_all_time = maxi(0, int(cfg.get_value("lifetime", "total_kills", 0)))
	total_playtime_seconds = _sanitize_non_negative_float(cfg.get_value("lifetime", "total_playtime_seconds", 0.0))
	total_bosses_killed = maxi(0, int(cfg.get_value("lifetime", "total_bosses_killed", 0)))
	ally_kills_lifetime = maxi(0, int(cfg.get_value("lifetime", "ally_kills", 0)))
	event_rooms_completed = maxi(0, int(cfg.get_value("lifetime", "event_rooms_completed", 0)))
	secret_room_visited = bool(cfg.get_value("lifetime", "secret_room_visited", false))
	ceo_floor_completed = bool(cfg.get_value("lifetime", "ceo_floor_completed", false))
	map_quest_elites_killed = maxi(0, int(cfg.get_value("lifetime", "map_quest_elites_killed", 0)))
	map_quest_zones_completed = maxi(0, int(cfg.get_value("lifetime", "map_quest_zones_completed", 0)))
	map_quest_chests_opened = maxi(0, int(cfg.get_value("lifetime", "map_quest_chests_opened", 0)))
	characters_won_with.clear()
	var saved_won_with = cfg.get_value("lifetime", "characters_won_with", [])
	if saved_won_with is Array:
		for id in saved_won_with:
			characters_won_with.append(StringName(id))
	total_unique_upgrade_ids.clear()
	var saved_unique_upgrades = cfg.get_value("lifetime", "unique_upgrade_ids", [])
	if saved_unique_upgrades is Array:
		for uid in saved_unique_upgrades:
			total_unique_upgrade_ids.append(StringName(uid))
	max_unlocked_biome = maxi(0, int(cfg.get_value("meta", "max_unlocked_biome", 0)))
	# V8: Biome-Locking ist neu — alte Saves hatten freie Auswahl, daher alle Biome freischalten.
	if _version < 8 and runs_completed > 0:
		max_unlocked_biome = maxi(max_unlocked_biome, 3)
	artefakt_notfallkoffer = bool(cfg.get_value("artefakte", "notfallkoffer", false))
	artefakt_sicherheitsausweis = bool(cfg.get_value("artefakte", "sicherheitsausweis", false))
	artefakt_ueberstunden_chip = bool(cfg.get_value("artefakte", "ueberstunden_chip", false))
	artefakt_magnet_implantat = bool(cfg.get_value("artefakte", "magnet_implantat", false))
	unlocked_achievements.clear()
	var saved_achievements = cfg.get_value("achievements", "unlocked", [])
	if saved_achievements is Array:
		for id in saved_achievements:
			unlocked_achievements.append(StringName(id))
	# V6: NCPF lifetime total (default 0 fuer alte Saves — rueckwaertskompatibel)
	ncpf_earned_total = maxi(0, int(cfg.get_value("lifetime", "ncpf_earned_total", 0)))
	# V7: freigeschaltete Unique Upgrades (Shop-Gate)
	unlocked_uniques.clear()
	var saved_uniques = cfg.get_value("uniques", "unlocked", [])
	if saved_uniques is Array:
		for uid in saved_uniques:
			unlocked_uniques.append(StringName(uid))


## STAB-102: Deferred Cloud-Sync — laeuft NICHT auf dem Boot-Pfad, sondern nach
## dem Autoload-_ready-Cascade (SteamManager existiert dann). Ohne Netz/Steam ist
## das ein billiger No-Op (Guard in _download_from_cloud). Wenn der Download den
## lokalen Save ueberschreibt (Cloud war neuer UND hatte mehr Progress), wird der
## frische Stand erneut in die Member-Variablen geladen. Der lokale Save bleibt
## bis dahin der autoritative Spielstand — keine Boot-Blockade, kein Datenverlust.
func _deferred_cloud_sync() -> void:
	if not SteamManager or not SteamManager.is_available or not SteamManager.is_cloud_enabled():
		return
	var stamp_before: int = _local_save_mtime()
	_download_from_cloud()
	# Nur neu laden, wenn der Download den lokalen Save tatsaechlich veraendert hat.
	if _local_save_mtime() != stamp_before:
		_load_local_save()
		print("[MetaProgression] Cloud-Sync: lokaler Save aktualisiert, Member neu geladen.")


## Modification-Time des lokalen Saves (0 wenn nicht vorhanden). Nur fuer Change-Detection.
func _local_save_mtime() -> int:
	if not FileAccess.file_exists(SAVE_PATH):
		return 0
	return int(FileAccess.get_modified_time(SAVE_PATH))


## ELEG-06: Dirty-flag deferred write — multiple mutations in one frame → one disk write.
## force=true bypasses the queue (reset, dev-unlock-all) for immediate persistence.
func save_progression(force: bool = false) -> void:
	if force:
		_save_queued = false
		_do_save_immediate()
		return
	if not _save_queued:
		_save_queued = true
		call_deferred(&"_do_save_deferred")


func _do_save_deferred() -> void:
	if not _save_queued:
		return  # Already flushed by a force-save or _exit_tree
	_save_queued = false
	_do_save_immediate()


## Snapshots current data on the main thread, then writes to disk off the main thread.
## call_deferred("_upload_to_cloud") brings cloud sync back to the main thread afterwards.
func _do_save_immediate() -> void:
	var cfg := _build_save_config()
	# Serialisierung: laufenden vorherigen Save-Task abwarten, bevor der neue startet —
	# garantiert, dass nie zwei Tasks gleichzeitig dieselbe Datei schreiben.
	_join_save_task()
	_save_task_id = WorkerThreadPool.add_task(_save_progression_threaded.bind(cfg), false, "MetaProgression save")


func _save_progression_threaded(cfg: ConfigFile) -> void:
	# Backup: bestehenden Save vor dem Ueberschreiben sichern.
	if FileAccess.file_exists(SAVE_PATH):
		var src := FileAccess.open(SAVE_PATH, FileAccess.READ)
		if src:
			var content := src.get_as_text()
			src.close()
			var bak := FileAccess.open(BACKUP_PATH, FileAccess.WRITE)
			if bak:
				bak.store_string(content)
				bak.close()
	var tmp_path := SAVE_PATH + ".tmp"
	var save_err := cfg.save(tmp_path)
	var persisted := false
	if save_err == OK and FileAccess.file_exists(tmp_path):
		persisted = _replace_save_with_tmp(tmp_path, SAVE_PATH, BACKUP_PATH)
	else:
		push_error("[MetaProgression] Tmp-Save fehlgeschlagen: %s" % save_err)
	if not persisted:
		push_error("[MetaProgression] Save wurde nicht ersetzt; vorheriger Save bleibt erhalten.")
		return
	# Lifetime check: Autoload könnte entfernt worden sein bevor der Thread fertig war
	if is_instance_valid(self) and is_inside_tree():
		call_deferred("_upload_to_cloud")


func _build_save_config() -> ConfigFile:
	var cfg := ConfigFile.new()
	cfg.set_value("save", "version", CURRENT_SAVE_VERSION)
	cfg.set_value("meta", KEY_COINS, meat_coins)
	cfg.set_value("meta", KEY_HP_UPGRADES, hp_upgrades_bought)
	cfg.set_value("meta", KEY_REROLL_UNLOCK, reroll_unlocked)
	cfg.set_value("meta", KEY_START_WEAPON_LEVEL, start_weapon_level)
	cfg.set_value("meta", KEY_BOSS_KILL_STREAK, boss_kill_streak)
	cfg.set_value("meta", "speed_upgrades", speed_upgrades_bought)
	cfg.set_value("meta", "attack_speed_upgrades", attack_speed_upgrades)
	cfg.set_value("meta", "luck_upgrades", luck_upgrades_bought)
	cfg.set_value("meta", "aoe_upgrades", aoe_upgrades_bought)
	cfg.set_value("meta", "damage_upgrades", damage_upgrades_bought)
	cfg.set_value("meta", "xp_upgrades", xp_upgrades_bought)
	cfg.set_value("meta", "start_upgrade_unlocked", start_upgrade_unlocked)
	cfg.set_value("meta", "unlocked_weapons", unlocked_weapon_ids.duplicate())
	cfg.set_value("meta", "unlocked_characters", unlocked_characters.duplicate())
	cfg.set_value("highscores", "best_kills", best_kills)
	cfg.set_value("highscores", "best_level", best_level)
	cfg.set_value("highscores", "best_run_time", best_run_time)
	cfg.set_value("highscores", "best_damage", best_damage)
	cfg.set_value("highscores", "best_endless_waves", best_endless_waves)
	cfg.set_value("meta", "runs_completed", runs_completed)
	cfg.set_value("meta", "max_unlocked_biome", max_unlocked_biome)
	cfg.set_value("lifetime", "total_kills", total_kills_all_time)
	cfg.set_value("lifetime", "total_playtime_seconds", total_playtime_seconds)
	cfg.set_value("lifetime", "total_bosses_killed", total_bosses_killed)
	cfg.set_value("lifetime", "ally_kills", ally_kills_lifetime)
	cfg.set_value("lifetime", "event_rooms_completed", event_rooms_completed)
	cfg.set_value("lifetime", "secret_room_visited", secret_room_visited)
	cfg.set_value("lifetime", "ceo_floor_completed", ceo_floor_completed)
	cfg.set_value("lifetime", "map_quest_elites_killed", map_quest_elites_killed)
	cfg.set_value("lifetime", "map_quest_zones_completed", map_quest_zones_completed)
	cfg.set_value("lifetime", "map_quest_chests_opened", map_quest_chests_opened)
	cfg.set_value("lifetime", "characters_won_with", characters_won_with.duplicate())
	cfg.set_value("lifetime", "unique_upgrade_ids", total_unique_upgrade_ids.duplicate())
	cfg.set_value("artefakte", "notfallkoffer", artefakt_notfallkoffer)
	cfg.set_value("artefakte", "sicherheitsausweis", artefakt_sicherheitsausweis)
	cfg.set_value("artefakte", "ueberstunden_chip", artefakt_ueberstunden_chip)
	cfg.set_value("artefakte", "magnet_implantat", artefakt_magnet_implantat)
	cfg.set_value("achievements", "unlocked", unlocked_achievements.duplicate())
	cfg.set_value("lifetime", "ncpf_earned_total", ncpf_earned_total)
	cfg.set_value("uniques", "unlocked", unlocked_uniques.duplicate())
	cfg.set_value("integrity", "checksum", _compute_integrity_checksum())
	return cfg


## Compute checksum from live member variables — called at SAVE time.
## Delegiert an SaveTransfer (Single Source of Truth für Salt & Algorithmus).
func _compute_integrity_checksum() -> String:
	return SaveTransfer.compute_integrity_checksum(
		best_kills, best_level, int(best_damage),
		runs_completed, total_kills_all_time, ncpf_earned_total,
		meat_coins, unlocked_characters.size(), unlocked_weapon_ids.size(),
		(1 if artefakt_notfallkoffer    else 0) |
		(2 if artefakt_sicherheitsausweis else 0) |
		(4 if artefakt_ueberstunden_chip  else 0) |
		(8 if artefakt_magnet_implantat   else 0)
	)


## Verify save integrity by reading values directly from the ConfigFile.
## MUST NOT use member variables — they are still at defaults when this is called.
func verify_save_integrity(cfg: ConfigFile) -> bool:
	var ok := SaveTransfer.verify_integrity(cfg)
	if not ok:
		push_warning("[MetaProgression] Save-Integritätsprüfung fehlgeschlagen — mögliche Manipulation.")
	return ok


func _replace_save_with_tmp(tmp_path: String, final_path: String, backup_path: String) -> bool:
	var dir := DirAccess.open("user://")
	if not dir:
		push_error("[MetaProgression] Konnte user:// fuer atomic save nicht oeffnen.")
		return false

	var tmp_file := tmp_path.get_file()
	var final_file := final_path.get_file()
	var backup_file := backup_path.get_file()
	var had_previous := FileAccess.file_exists(final_path)

	if FileAccess.file_exists(backup_path):
		var remove_backup_err := dir.remove(backup_file)
		if remove_backup_err != OK:
			push_error("[MetaProgression] Altes Save-Backup konnte nicht ersetzt werden: %s" % remove_backup_err)
			return false

	if had_previous:
		var backup_err := dir.rename(final_file, backup_file)
		if backup_err != OK:
			push_error("[MetaProgression] Bestehender Save konnte nicht gesichert werden: %s" % backup_err)
			return false

	var rename_err := dir.rename(tmp_file, final_file)
	if rename_err == OK:
		return true

	push_error("[MetaProgression] Save-Rename fehlgeschlagen: %s" % rename_err)
	if had_previous and FileAccess.file_exists(backup_path):
		var restore_err := dir.rename(backup_file, final_file)
		if restore_err != OK:
			push_error("[MetaProgression] Save-Wiederherstellung fehlgeschlagen: %s" % restore_err)
	return false


## ─── Steam Cloud Save Helpers ───────────────────────────────────────────────

## Laedt den lokalen Save in Steam Cloud hoch (nach jedem lokalen Save).
## No-Op wenn SteamManager nicht verfuegbar oder Cloud deaktiviert.
func _upload_to_cloud() -> void:
	if not SteamManager or not SteamManager.is_available or not SteamManager.is_cloud_enabled():
		return
	_join_save_task()
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if not file:
		return
	var content := file.get_as_text()
	file.close()
	if not SteamManager.cloud_write_file(CLOUD_FILENAME, content):
		push_warning("[MetaProgression] Cloud-Upload fehlgeschlagen — Steam-Cloud-Quota möglicherweise überschritten.")


## Laedt Cloud-Save herunter und ueberschreibt lokalen Save nur wenn Cloud neuer ist.
## Vergleich via Steam Cloud Timestamp vs. lokale Datei-Modification-Time.
## No-Op wenn SteamManager nicht verfuegbar oder Cloud keinen Save hat.
func _download_from_cloud() -> void:
	if not SteamManager or not SteamManager.is_available or not SteamManager.is_cloud_enabled():
		return
	# Writer-Kollision verhindern (analog import_save): laufenden Pool-Save joinen
	# und ausstehenden deferred Save verwerfen, bevor SAVE_PATH manipuliert wird.
	_join_save_task()
	_save_queued = false
	var cloud_timestamp := SteamManager.cloud_get_file_timestamp(CLOUD_FILENAME)
	if cloud_timestamp <= 0:
		return
	# Lokale Datei pruefen: wenn juenger als Cloud → Cloud gewinnt nicht
	if FileAccess.file_exists(SAVE_PATH):
		var local_timestamp := int(FileAccess.get_modified_time(SAVE_PATH))
		if local_timestamp >= cloud_timestamp:
			print("[MetaProgression] Lokaler Save aktueller (local=%d, cloud=%d) — kein Download." % [local_timestamp, cloud_timestamp])
			return
	var cloud_data := SteamManager.cloud_read_file(CLOUD_FILENAME)
	if cloud_data.is_empty():
		return
	# Integritaets- & Konflikt-Pruefung vor dem Ueberschreiben: korrupte/manipulierte
	# Cloud-Daten werden abgelehnt, bevor SAVE_PATH angefasst wird.
	var cloud_cfg := ConfigFile.new()
	if cloud_cfg.parse(cloud_data) != OK or not verify_save_integrity(cloud_cfg):
		push_warning("[MetaProgression] Cloud-Save korrupt oder Integritaet ungültig — Download verworfen.")
		return
	# Wenn Cloud neuer ist aber weniger Fortschritt hat, ist der lokale Save vorzuziehen.
	if FileAccess.file_exists(SAVE_PATH):
		var cloud_coins: int = int(cloud_cfg.get_value("meta", KEY_COINS, 0))
		var cloud_runs: int = int(cloud_cfg.get_value("meta", "runs_completed", 0))
		var cloud_kills: int = int(cloud_cfg.get_value("lifetime", "total_kills", 0))
		var local_cfg := ConfigFile.new()
		if local_cfg.load(SAVE_PATH) == OK:
			var local_coins: int = int(local_cfg.get_value("meta", KEY_COINS, 0))
			var local_runs: int = int(local_cfg.get_value("meta", "runs_completed", 0))
			var local_kills: int = int(local_cfg.get_value("lifetime", "total_kills", 0))
			var cloud_score: int = cloud_coins + cloud_runs * 1000 + cloud_kills
			var local_score: int = local_coins + local_runs * 1000 + local_kills
			if local_score > cloud_score:
				push_warning("[MetaProgression] Cloud-Save neuer aber weniger Progress (cloud=%d, local=%d) — lokaler Save behalten." % [cloud_score, local_score])
				return
	# Atomar schreiben (sichert vorherigen lokalen Save automatisch als BACKUP_PATH).
	if not _write_payload_atomic(cloud_cfg):
		push_warning("[MetaProgression] Cloud-Download: Konnte '%s' nicht atomar schreiben." % SAVE_PATH)
		return
	print("[MetaProgression] Cloud-Save heruntergeladen (%d Bytes, cloud=%d > local)." % [cloud_data.length(), cloud_timestamp])


## ─── Steam Leaderboards ─────────────────────────────────────────────────────

## Laedt Highscores in Steam Leaderboards hoch.
## Wird nach check_and_update_highscores() aufgerufen wenn neue Rekorde gesetzt wurden.
func submit_highscores_to_steam(records: Dictionary) -> void:
	if not SteamManager or not SteamManager.is_available:
		return
	if records.get("kills", false):
		_queue_leaderboard_upload("MMC_BEST_KILLS", 2, 1, best_kills)
	if records.get("damage", false):
		_queue_leaderboard_upload("MMC_BEST_DAMAGE", 2, 1, int(best_damage))
	if records.get("time", false) and best_run_time > 0.0:
		_queue_leaderboard_upload("MMC_BEST_TIME", 1, 2, int(best_run_time))


const _LB_TIMEOUT_SEC: float = 10.0

func _queue_leaderboard_upload(board_name: String, sort: int, display: int, score: int, _retry: bool = false) -> void:
	var tree := get_tree()
	if tree == null or not SteamManager:
		return
	# Callable must be declared before the lambda so the body can disconnect(self).
	var lb_ready_cb: Callable
	var timeout_timer := tree.create_timer(_LB_TIMEOUT_SEC)
	lb_ready_cb = func(lbname: String, _h: int) -> void:
		if not SteamManager:
			return
		if lbname != board_name:
			return
		if SteamManager.leaderboard_ready.is_connected(lb_ready_cb):
			SteamManager.leaderboard_ready.disconnect(lb_ready_cb)
		SteamManager.upload_leaderboard_score(board_name, score)
	timeout_timer.timeout.connect(func() -> void:
		if not SteamManager or not SteamManager.leaderboard_ready.is_connected(lb_ready_cb):
			return
		SteamManager.leaderboard_ready.disconnect(lb_ready_cb)
		if not is_instance_valid(self) or not is_inside_tree():
			return
		if not _retry:
			push_warning("[MetaProgression] Leaderboard '%s' Timeout — 1 Retry." % board_name)
			_queue_leaderboard_upload(board_name, sort, display, score, true)
		else:
			push_warning("[MetaProgression] Leaderboard '%s' endgültig fehlgeschlagen." % board_name)
	)
	SteamManager.leaderboard_ready.connect(lb_ready_cb)
	SteamManager.find_or_create_leaderboard(board_name, sort, display)


## Nicht-Starter-Waffen für unlock_all() — IDs MÜSSEN den Shop-IDs
## (UnlockShopController.WAFFEN_ITEMS) bzw. den Scene-Dateinamen in
## scenes/weapons/<id>.tscn entsprechen, sonst greift has_weapon_unlocked() nicht.
## Statischer Drift-Test: tests/meta_unlocks/run_tests.gd.
const _UNLOCK_ALL_EXTRA_WEAPONS: Array[StringName] = [
	&"buro_tacker", &"staplerpistole", &"locher_shotgun",
	&"kabel_peitsche", &"usb_granate", &"co2_feuerloescher", &"powerpoint",
	&"kaffeekanne_flammenwerfer", &"compliance_megaphon", &"dauer_praesentation",
	&"papier_shuriken", &"improvisiertes_taschenmesser", &"kettensaegen_regenschirm",
	&"schluesselband_des_ruins", &"pager_bombe", &"aktenkoffer", &"gas9",
	&"fallakte", &"grease_gun", &"mainframe_stab", &"ausbildungsleiter",
	&"automatische_heftmaschine",
]


## Schaltet ALLES frei: alle Charaktere, Waffen, Biome, Artefakte, Uniques. +9999 MeatCoins.
func unlock_all() -> void:
	unlocked_characters = [&"klaus", &"roxy", &"unit_404", &"dr_fleisch",
		&"ingrid", &"kosta", &"sabine", &"carmen", &"jurgen", &"null",
		&"maxim", &"robert", &"albune"]
	unlocked_weapon_ids = []
	for char_id: StringName in _STARTER_WEAPONS.values():
		if char_id not in unlocked_weapon_ids:
			unlocked_weapon_ids.append(char_id)
	for extra: StringName in _UNLOCK_ALL_EXTRA_WEAPONS:
		if extra not in unlocked_weapon_ids:
			unlocked_weapon_ids.append(extra)
	max_unlocked_biome = 9
	meat_coins = maxi(meat_coins, 9999)
	artefakt_notfallkoffer = true
	artefakt_sicherheitsausweis = true
	artefakt_ueberstunden_chip = true
	artefakt_magnet_implantat = true
	unlocked_uniques = [&"random_access_memory", &"golden_parachute", &"rootkit",
		&"kaffeefass_exzess", &"schwarzmarkt_garantie", &"akte_x7",
		&"unpaid_overtime", &"cyber_organik", &"neural_interface",
		&"viral_code", &"precision_engineering", &"system_malfunction",
		&"hostile_takeover"]
	save_progression(true)  # force: dev op must persist immediately
	print("[MetaProgression] UNLOCK ALL — alles freigeschaltet")


## Setzt alle Meta-Daten auf Defaults zurueck und loescht den Save-File.
## Kein Backup wird erstellt (expliziter Reset durch den User).
func reset_progression() -> void:
	_run_payouts.clear()
	meat_coins = 0
	hp_upgrades_bought = 0
	reroll_unlocked = false
	start_weapon_level = 0
	boss_kill_streak = 0
	unlocked_characters = [&"klaus"]
	unlocked_weapon_ids = []
	speed_upgrades_bought = 0
	attack_speed_upgrades = 0
	luck_upgrades_bought = 0
	aoe_upgrades_bought = 0
	damage_upgrades_bought = 0
	xp_upgrades_bought = 0
	start_upgrade_unlocked = false
	best_kills = 0
	best_level = 1
	best_run_time = 0.0
	best_damage = 0.0
	best_endless_waves = 0
	runs_completed = 0
	total_kills_all_time = 0
	total_playtime_seconds = 0.0
	total_bosses_killed = 0
	ally_kills_lifetime = 0
	event_rooms_completed = 0
	secret_room_visited = false
	ceo_floor_completed = false
	map_quest_elites_killed = 0
	map_quest_zones_completed = 0
	map_quest_chests_opened = 0
	characters_won_with = []
	total_unique_upgrade_ids = []
	artefakt_notfallkoffer = false
	artefakt_sicherheitsausweis = false
	artefakt_ueberstunden_chip = false
	artefakt_magnet_implantat = false
	unlocked_achievements = []
	ncpf_earned_total = 0
	golden_parachute_active = false
	unlocked_uniques = []
	max_unlocked_biome = 0
	save_progression(true)  # force: destructive reset must persist immediately

## Stellt den Backup-Save wieder her (falls vorhanden).
## Gibt true zurueck wenn erfolgreich.
func restore_from_backup() -> bool:
	if not FileAccess.file_exists(BACKUP_PATH):
		return false
	_join_save_task()
	_save_queued = false
	var bak_cfg := ConfigFile.new()
	if bak_cfg.load(BACKUP_PATH) != OK or not verify_save_integrity(bak_cfg):
		push_warning("[MetaProgression] Backup korrupt oder Integrität ungültig — Wiederherstellung abgebrochen.")
		return false
	var tmp_path := SAVE_PATH + ".restoretmp"
	if bak_cfg.save(tmp_path) != OK or not FileAccess.file_exists(tmp_path):
		return false
	var dir := DirAccess.open("user://")
	if not dir:
		return false
	var old_tmp := SAVE_PATH + ".prerestore"
	var had_prev := FileAccess.file_exists(SAVE_PATH)
	if had_prev:
		if FileAccess.file_exists(old_tmp):
			dir.remove(old_tmp.get_file())
		if dir.rename(SAVE_PATH.get_file(), old_tmp.get_file()) != OK:
			dir.remove(tmp_path.get_file())
			return false
	if dir.rename(tmp_path.get_file(), SAVE_PATH.get_file()) != OK:
		if had_prev and FileAccess.file_exists(old_tmp):
			dir.rename(old_tmp.get_file(), SAVE_PATH.get_file())
		dir.remove(tmp_path.get_file())
		return false
	if had_prev and FileAccess.file_exists(old_tmp):
		dir.remove(old_tmp.get_file())
	_load_local_save()
	call_deferred(&"_upload_to_cloud")
	return true


## ─── Save-Management: Export / Import / Reset (Feature SAVE 2026-06-04) ───────
## Dünne Disk-/Tree-Schicht; die reine Format-, Checksum- & Integritäts-Logik
## lebt in SaveTransfer (autoload-frei, headless testbar). Result-Codes:
## SaveTransfer.ExportResult / SaveTransfer.ImportResult.

const PREIMPORT_BACKUP_PATH: String = "user://meta_progression.save.preimport.bak"
const PRERESET_BACKUP_PATH: String  = "user://meta_progression.save.prereset.bak"

signal save_exported(path: String)
signal save_export_failed(code: int)
signal save_imported(path: String)
signal save_import_failed(code: int)
signal save_was_reset()


## Schreibt den aktuellen Spielstand als .mmcsave nach target_path.
func export_save(target_path: String) -> int:
	save_progression(true)  # aktuellen Stand sicher auf Disk
	_join_save_task()  # R2-STAB-05: ehem. _flush_save_thread() — auf WorkerThreadPool-Save warten
	var app_version := str(ProjectSettings.get_setting("application/config/version", "dev"))
	var text := SaveTransfer.build_export_text(_build_save_config(), CURRENT_SAVE_VERSION, app_version)
	var f := FileAccess.open(target_path, FileAccess.WRITE)
	if not f:
		save_export_failed.emit(SaveTransfer.ExportResult.WRITE_FAILED)
		return SaveTransfer.ExportResult.WRITE_FAILED
	f.store_string(text)
	f.close()
	save_exported.emit(target_path)
	return SaveTransfer.ExportResult.OK


## Liest, validiert und übernimmt eine .mmcsave als aktiven Spielstand.
## Auto-Backup des bestehenden Saves vor dem Überschreiben; Rollback bei Schreibfehler.
func import_save(source_path: String) -> int:
	if not FileAccess.file_exists(source_path):
		save_import_failed.emit(SaveTransfer.ImportResult.FILE_NOT_FOUND)
		return SaveTransfer.ImportResult.FILE_NOT_FOUND
	# Writer-Kollision verhindern: laufenden Pool-Save joinen UND einen evtl. noch
	# ausstehenden deferred Save verwerfen — der würde den Import sonst mit den
	# ALTEN Member-Werten überschreiben.
	_join_save_task()
	_save_queued = false
	var f := FileAccess.open(source_path, FileAccess.READ)
	if not f:
		save_import_failed.emit(SaveTransfer.ImportResult.READ_FAILED)
		return SaveTransfer.ImportResult.READ_FAILED
	var text := f.get_as_text()
	f.close()
	var result := SaveTransfer.parse_import(text, CURRENT_SAVE_VERSION)
	var code: int = result["code"]
	if code != SaveTransfer.ImportResult.OK:
		save_import_failed.emit(code)
		return code
	# Auto-Backup vor dem Überschreiben.
	if FileAccess.file_exists(SAVE_PATH):
		_copy_file(SAVE_PATH, PREIMPORT_BACKUP_PATH)
	var payload: ConfigFile = result["payload_cfg"]
	if not _write_payload_atomic(payload):
		# Rollback aus Pre-Import-Backup.
		if FileAccess.file_exists(PREIMPORT_BACKUP_PATH):
			_copy_file(PREIMPORT_BACKUP_PATH, SAVE_PATH)
		save_import_failed.emit(SaveTransfer.ImportResult.WRITE_FAILED)
		return SaveTransfer.ImportResult.WRITE_FAILED
	_load_local_save()
	call_deferred(&"_upload_to_cloud")
	save_imported.emit(source_path)
	return SaveTransfer.ImportResult.OK


## Setzt den Spielstand zurück — mit Auto-Backup. Wrappt reset_progression().
func reset_save() -> void:
	_join_save_task()
	_save_queued = false
	if FileAccess.file_exists(SAVE_PATH):
		_copy_file(SAVE_PATH, PRERESET_BACKUP_PATH)
	reset_progression()
	save_was_reset.emit()


## Schreibt eine Payload-ConfigFile atomar nach SAVE_PATH (tmp + replace).
func _write_payload_atomic(payload_cfg: ConfigFile) -> bool:
	var tmp_path := SAVE_PATH + ".importtmp"
	if payload_cfg.save(tmp_path) != OK or not FileAccess.file_exists(tmp_path):
		return false
	return _replace_save_with_tmp(tmp_path, SAVE_PATH, BACKUP_PATH)


## Einfache Datei-Kopie (Text). Gibt true bei Erfolg.
func _copy_file(src: String, dst: String) -> bool:
	if not FileAccess.file_exists(src):
		return false
	var s := FileAccess.open(src, FileAccess.READ)
	if not s:
		return false
	var content := s.get_as_text()
	s.close()
	var d := FileAccess.open(dst, FileAccess.WRITE)
	if not d:
		return false
	d.store_string(content)
	d.close()
	return true

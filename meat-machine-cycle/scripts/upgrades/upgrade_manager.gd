## Verwaltet gesammelte Upgrades, Stacks und Synergie-Boni (GDD Sektion 7).
## Erstellt von main.gd, erhaelt CharacterStats des Spielers. Reagiert auf EventBus.upgrade_collected.
## Pool ist aktuell hardcoded; effect_script/effect_flags fuer spezielle Effekte vorbereitet.
class_name UpgradeManager
extends Node

var _collected: Array[UpgradeData] = []
var _stack_counts: Dictionary = {}
var _tag_counts: Dictionary = {}
var _owner_stats: CharacterStats

## Bug #11 (2026-05-28): Zusätzlicher Universal-Cap für Common/Rare/Epic/Legendary.
## Nicht-UNIQUE Powerups erscheinen nach 3 Stacks nicht mehr in der Auswahl,
## unabhängig vom upgrade-eigenen max_stacks. UNIQUEs nutzen ihren eigenen
## max_stacks (=1) und sind hiervon nicht betroffen.
const MAX_NON_UNIQUE_STACKS_PER_RUN: int = 3


## Liefert den effektiven Stack-Cap für ein Upgrade unter Berücksichtigung
## des Universal-Caps für Nicht-Unique. UNIQUEs bleiben unverändert.
func _effective_max_stacks(ud: UpgradeData) -> int:
	if ud.rarity == UpgradeData.Rarity.UNIQUE:
		return ud.max_stacks
	return mini(ud.max_stacks, MAX_NON_UNIQUE_STACKS_PER_RUN)

var _upgrade_pool: Array[UpgradeData] = []

## Unique Upgrades
var _unique_pool: Array[UpgradeData] = []         # alle Unique-Definitionen
var _unique_queue: Array[UpgradeData] = []         # zur naechsten Auswahl bereit
var _unique_offered: Dictionary = {}               # upgrade_id → true, bereits angeboten
var legendary_inject_pending: bool = false        # Hostile Takeover: naechste Auswahl hat garantiert EPIC+
var _preferred_tags: Array[int] = []               # UpgradeData.Tag-Werte des Charakters
var _preferred_upgrade_count: int = 0              # gesammelte bevorzugte Tags
var _total_upgrade_count: int = 0                  # gesammelte Upgrades gesamt
var _character_id: StringName = &""               # fuer Rootkit (Null-only)

## Effect-Script Pipeline System
var _active_effects: Array[UpgradeEffectBase] = []
var _effect_instances: Dictionary = {}  # upgrade_id → UpgradeEffectBase
var _player_node: Node2D
var _applied_synergies: Dictionary = {}

## Pity-System: verhindert zu viele COMMON-Drops hintereinander.
## Erhoeht RARE+-Gewicht nach 3+ konsekutiven COMMON-Drops.
var _common_streak: int = 0

## PT-04: Biom-Tiefe (0 = Startbiom) fuer den Rarity-Shift in _get_rarity_weight().
## Wird von aussen gesetzt (set_biome_depth), damit dieser Manager frei von
## Autoload-Kopplung bleibt — er liest bewusst weder RunManager noch CoopManager.
var _biome_depth: int = 0

## Pro Biom sinkt das COMMON-Gewicht um diesen Anteil (Boden bei 40% des Basiswerts).
const DEPTH_COMMON_FALLOFF: float = 0.06
## Pro Biom steigt das RARE/EPIC/LEGENDARY-Gewicht um diesen Anteil.
const DEPTH_RARE_GAIN: float = 0.15


## Biom-Tiefe setzen (RunManager.arena_index bzw. der host-gebroadcastete Wert im Koop).
func set_biome_depth(depth: int) -> void:
	_biome_depth = maxi(0, depth)

## M4-C: Per-Spieler-Modus. true = haengt NICHT an globalen EventBus-Signalen.
var _attributed: bool = false
## Unterdrueckt Synergie-Toasts beim stillen Wiederherstellen nach Arena-Uebergang.
var _suppress_synergy_toasts: bool = false


## M4-C: per-Spieler-Modus. VOR setup() aufrufen. Dann haengt der UM NICHT an den globalen
## EventBus-Signalen (sonst bekaeame jeder Spieler jedes Upgrade/Event), sondern wird per
## apply_chosen() direkt gefuettert (host-autoritativ pro Spieler).
func setup_attributed() -> void:
	_attributed = true


func setup(owner_stats: CharacterStats, player_node: Node2D = null, char_data: CharacterData = null) -> void:
	_owner_stats = owner_stats
	_player_node = player_node
	if not _attributed:
		add_to_group(&"upgrade_manager")
	if char_data:
		_preferred_tags = char_data.preferred_tags.duplicate()
		_character_id = StringName(char_data.character_id)
	_load_upgrade_pool()
	_load_unique_pool()
	if EventBus:
		if not _attributed and not EventBus.upgrade_collected.is_connected(_on_upgrade_collected):
			EventBus.upgrade_collected.connect(_on_upgrade_collected)
		if not EventBus.enemy_killed.is_connected(_forward_enemy_killed_event):
			EventBus.enemy_killed.connect(_forward_enemy_killed_event)
		if not EventBus.player_damaged.is_connected(_forward_player_damaged_event):
			EventBus.player_damaged.connect(_forward_player_damaged_event)
		if not EventBus.room_cleared.is_connected(_forward_room_cleared_event):
			EventBus.room_cleared.connect(_forward_room_cleared_event)
		if not EventBus.room_entered.is_connected(_forward_room_entered_event):
			EventBus.room_entered.connect(_forward_room_entered_event)
		if not EventBus.damage_dealt.is_connected(_forward_player_hit_event):
			EventBus.damage_dealt.connect(_forward_player_hit_event)
		if not EventBus.player_enemy_damage_context.is_connected(_forward_enemy_damage_context):
			EventBus.player_enemy_damage_context.connect(_forward_enemy_damage_context)
		if not EventBus.run_ended.is_connected(_on_run_ended):
			EventBus.run_ended.connect(_on_run_ended)


## M4-C: wendet ein gewaehltes Upgrade direkt an (host-autoritativ, ohne globalen EventBus).
## Nutzt denselben Pfad wie der EventBus-Handler.
func apply_chosen(ud: UpgradeData) -> void:
	_on_upgrade_collected(ud)


func _load_upgrade_pool() -> void:
	# GD-REV P3.1: Pool kommt aus UpgradeRegistry (einzige Datenquelle).
	_upgrade_pool = UpgradeRegistry.build_standard_pool()


func _load_unique_pool() -> void:
	# GD-REV P3.1: Unique-Pool kommt aus UpgradeRegistry.
	_unique_pool = UpgradeRegistry.build_unique_pool()


## Tag-basierte Unique-Unlock-Chance pruefen.
## Allrounder (Klaus, preferred_tags leer): fixe Chance basierend auf Upgrade-Gesamtzahl.
## Spezialisiert: Chance steigt mit Anteil bevorzugter Tags, sinkt bei Abweichung.
func _check_unique_unlock() -> void:
	if _unique_queue.size() > 0:
		return  # bereits ein Unique in der Queue
	if _total_upgrade_count == 0:
		return

	var chance: float
	if _preferred_tags.is_empty():
		# Allrounder: linear steigende Chance, ~10% nach 8 Upgrades, max 20%
		chance = minf(float(_total_upgrade_count) * 0.014, 0.20)
	else:
		var pref_ratio: float = float(_preferred_upgrade_count) / float(_total_upgrade_count)
		# Hohe Tag-Treue → bis zu 30% Chance, niedrige → bis zu 5%
		chance = lerpf(0.05, 0.30, pref_ratio)

	if randf() < chance:
		_queue_eligible_unique()


func _queue_eligible_unique() -> void:
	var eligible: Array[UpgradeData] = []
	for ud in _unique_pool:
		if _unique_offered.has(ud.upgrade_id):
			continue
		# Shop-Gate: Unique muss im Corporate Benefits Shop freigeschaltet sein
		if MetaProgression and not MetaProgression.is_unique_unlocked(ud.upgrade_id):
			continue
		# Rootkit ist Null-exklusiv
		if ud.upgrade_id == &"rootkit" and _character_id != &"null":
			continue
		# Charakter-spezifische Uniques
		if ud.upgrade_id in [&"kaffeefass_exzess"] and _character_id != &"klaus":
			continue
		if ud.upgrade_id in [&"schwarzmarkt_garantie"] and _character_id != &"roxy":
			continue
		if ud.upgrade_id in [&"akte_x7"] and _character_id != &"carmen":
			continue
		if ud.upgrade_id in [&"unpaid_overtime"] and _character_id != &"kosta":
			continue
		eligible.append(ud)

	if eligible.is_empty():
		return

	var chosen: UpgradeData = eligible.pick_random()
	_unique_queue.append(chosen)
	_unique_offered[chosen.upgrade_id] = true
	if EventBus:
		EventBus.condition_met_for_unique.emit(chosen.upgrade_id)


## Fuegt ein Unique direkt zur Queue hinzu (z.B. aus Cross-Tag-Synergy-Check).
## Wird NICHT von _check_unique_unlock aufgerufen — direkter Override.
func _queue_unique_by_id(upgrade_id: StringName) -> void:
	if _unique_offered.has(upgrade_id):
		return
	for ud in _unique_pool:
		if ud.upgrade_id == upgrade_id:
			if MetaProgression and not MetaProgression.is_unique_unlocked(upgrade_id):
				return
			_unique_queue.append(ud)
			_unique_offered[upgrade_id] = true
			if EventBus:
				EventBus.condition_met_for_unique.emit(upgrade_id)
			return


func _get_rarity_weight(rarity: UpgradeData.Rarity) -> float:
	var raw_luck: float = _owner_stats.luck if _owner_stats else 0.0
	var luck: float = raw_luck if is_finite(raw_luck) else 0.0
	# Pity-Multiplikatoren: nach 3+ COMMON-Drops in Folge sinkt COMMON-Gewicht,
	# RARE+-Gewicht steigt. Macht lästige Common-Strähnen seltener.
	var pity_common_mult: float = 1.0
	var pity_rare_mult: float = 1.0
	if _common_streak >= 5:
		pity_common_mult = 0.25
		pity_rare_mult   = 3.0
	elif _common_streak >= 4:
		pity_common_mult = 0.50
		pity_rare_mult   = 2.0
	elif _common_streak >= 3:
		pity_common_mult = 0.75
		pity_rare_mult   = 1.5
	# Basisgewichte bei luck=0: COMMON 8.4 (75%), UNCOMMON 1.4 (12.5%), RARE 0.7 (6.25%),
	# EPIC 0.35 (3.1%), LEGENDARY 0.175 (1.6%), CURSED 0.175 (1.6%). Total=11.2.
	# GD-REV P3.1: Basisgewichte aus UpgradeRegistry; Luck/Pity-Formel bleibt hier.
	var base_w: float = UpgradeRegistry.base_rarity_weight(rarity)
	# PT-04: Tiefen-Shift. Die Rarity hing vorher NUR an Luck und Pity — bei realistischem
	# luck ≈ 0.3 (Meta-Maximum ohne Glücks-Chips) war die Verteilung in Biom 9 identisch zu
	# Biom 1. Der Playtester beschrieb das als "Goodies als würde man von lvl1 anfangen".
	# COMMON sinkt mit der Biom-Tiefe, RARE/EPIC/LEGENDARY steigen.
	# Bei _biome_depth = 8 (Biom 9): COMMON 75% → ~51%, RARE 6.3% → ~18%, EPIC 3.1% → ~9%.
	var depth: float = float(_biome_depth)
	var depth_common: float = maxf(0.4, 1.0 - depth * DEPTH_COMMON_FALLOFF)
	var depth_rare: float = 1.0 + depth * DEPTH_RARE_GAIN
	match rarity:
		UpgradeData.Rarity.COMMON:    return maxf(0.1, (base_w - luck * 0.05) * pity_common_mult * depth_common)
		UpgradeData.Rarity.UNCOMMON:  return maxf(0.05, base_w + luck * 0.007)
		UpgradeData.Rarity.RARE:      return maxf(0.05, (base_w + luck * 0.021) * pity_rare_mult * depth_rare)
		UpgradeData.Rarity.EPIC:      return maxf(base_w, base_w + luck * 0.021) * depth_rare
		UpgradeData.Rarity.LEGENDARY: return maxf(base_w, base_w + luck * 0.028) * depth_rare
		UpgradeData.Rarity.CURSED:    return base_w
		UpgradeData.Rarity.UNIQUE:    return 0.0   # nie im normalen Pool
		_: return 1.0


## Weighted random selection by rarity. Phase 1: ohne Wiederholung auf einem Screen.
## Phase 2: gleiche Gewichte MIT Zuruecklegen, wenn sonst zu wenige Karten (Sparse Pool / Unique).
## Kann immer noch < count liefern, wenn wirklich alle Upgrades max-stack sind.
func generate_choices(count: int = 3) -> Array[UpgradeData]:
	## Extra-Slot kommt ausschließlich vom UNIQUE "Random Access Memory".
	count += _stack_counts.get(&"random_access_memory", 0)

	var result: Array[UpgradeData] = []

	# Unique Slot 0: erscheint als Extra-Slot — zaehlt nicht gegen count.
	# Defense-in-depth: nur im Unlock-Shop freigeschaltete Uniques duerfen ausgespielt werden.
	while _unique_queue.size() > 0:
		var cand: UpgradeData = _unique_queue.pop_front()
		if cand == null:
			continue
		if MetaProgression and not MetaProgression.is_unique_unlocked(cand.upgrade_id):
			continue
		result.append(cand)
		break

	# Armor-Cap: discount_panzerung + subdermal_patch zusammen max 3 Stacks.
	# Danach tauchen beide nicht mehr in der Auswahl auf.
	var armor_ids: Array[StringName] = [&"discount_panzerung", &"subdermal_patch"]
	var total_armor_stacks: int = 0
	for aid in armor_ids:
		total_armor_stacks += _stack_counts.get(aid, 0)

	# Once-Offer: diese Upgrades erscheinen pro Run maximal einmal in der Auswahl
	# (egal ob genommen oder nicht). Werden nach Erscheinen in _unique_offered markiert.
	var once_offer_ids: Array[StringName] = [&"bio_extraktor", &"biohazard_spitter"]

	var available: Array[UpgradeData] = []
	for ud in _upgrade_pool:
		var stacks: int = _stack_counts.get(ud.upgrade_id, 0)
		if stacks < _effective_max_stacks(ud):
			if ud.upgrade_id in armor_ids and total_armor_stacks >= 3:
				continue
			if ud.upgrade_id in once_offer_ids and _unique_offered.has(ud.upgrade_id):
				continue
			available.append(ud)

	while result.size() < count and available.size() > 0:
		var total_weight: float = 0.0
		for ud in available:
			total_weight += maxf(0.0, _get_rarity_weight(ud.rarity))
		var picked := false
		if total_weight > 0.0:
			var roll := randf() * total_weight
			var cumulative: float = 0.0
			for ud in available:
				cumulative += maxf(0.0, _get_rarity_weight(ud.rarity))
				if roll < cumulative:
					result.append(ud)
					available.erase(ud)
					picked = true
					break
		if not picked:
			result.append(available.pop_back())

	# Phase 2: Pool war zu klein fuer "3 verschiedene" (Unique + Spaetspiel / viele max. Stacks).
	# Gewichtete Ziehung MIT Zuruecklegen solange noch irgendein Upgrade stackbar ist.
	while result.size() < count:
		var filler: Array[UpgradeData] = []
		for ud in _upgrade_pool:
			if _stack_counts.get(ud.upgrade_id, 0) < _effective_max_stacks(ud):
				if ud.upgrade_id in armor_ids and total_armor_stacks >= 3:
					continue
				if ud.upgrade_id in once_offer_ids and _unique_offered.has(ud.upgrade_id):
					continue
				filler.append(ud)
		if filler.is_empty():
			break
		result.append(_pick_weighted_upgrade_from(filler))

	# Hostile Takeover: garantiert eine EPIC+ Karte in der naechsten Auswahl
	if legendary_inject_pending:
		legendary_inject_pending = false
		var already_has_epic := false
		for ud in result:
			if ud.rarity == UpgradeData.Rarity.LEGENDARY or ud.rarity == UpgradeData.Rarity.EPIC:
				already_has_epic = true
				break
		if not already_has_epic:
			var epics: Array[UpgradeData] = []
			for ud in _upgrade_pool:
				if ud.rarity == UpgradeData.Rarity.LEGENDARY or ud.rarity == UpgradeData.Rarity.EPIC:
					if _stack_counts.get(ud.upgrade_id, 0) < _effective_max_stacks(ud):
						if ud.upgrade_id in once_offer_ids and _unique_offered.has(ud.upgrade_id):
							continue
						if ud in result:
							continue
						epics.append(ud)
			if not epics.is_empty():
				var inject: UpgradeData = epics.pick_random()
				# Ersetze den letzten normalen Slot, sofern kein Unique dort sitzt
				var replace_idx: int = -1
				for i in range(result.size() - 1, -1, -1):
					if result[i].rarity != UpgradeData.Rarity.UNIQUE:
						replace_idx = i
						break
				if replace_idx >= 0:
					result[replace_idx] = inject
				else:
					result.append(inject)

	# Once-offer-Upgrades markieren sobald sie in einer Auswahl erscheinen
	for ud in result:
		if ud.upgrade_id in [&"bio_extraktor", &"biohazard_spitter"]:
			_unique_offered[ud.upgrade_id] = true

	# GD-REV P4.1: angebotene Auswahl für Telemetrie (Agency-Analyse).
	if Telemetry:
		var offered: Array = []
		for ud in result:
			offered.append({"id": String(ud.upgrade_id), "rarity": ud.rarity})
		Telemetry.log_upgrade_offered(offered)

	return result


func _pick_weighted_upgrade_from(from: Array[UpgradeData]) -> UpgradeData:
	var total_weight: float = 0.0
	for ud in from:
		total_weight += _get_rarity_weight(ud.rarity)
	var roll := randf() * total_weight
	var cumulative: float = 0.0
	for ud in from:
		cumulative += _get_rarity_weight(ud.rarity)
		if roll < cumulative:
			return ud
	return from[from.size() - 1]


func _on_upgrade_collected(upgrade_data: Resource) -> void:
	if not upgrade_data is UpgradeData:
		return
	var ud := upgrade_data as UpgradeData
	_collected.append(ud)

	var current_stacks: int = _stack_counts.get(ud.upgrade_id, 0)
	_stack_counts[ud.upgrade_id] = current_stacks + 1

	var tag_key := ud.primary_tag
	var current_tag_count: int = _tag_counts.get(tag_key, 0)
	_tag_counts[tag_key] = current_tag_count + 1

	# Unique-Unlock-Tracking: bevorzugte Tags zaehlen
	_total_upgrade_count += 1
	if int(ud.primary_tag) in _preferred_tags:
		_preferred_upgrade_count += 1

	# Pity-Streak tracken: COMMON setzt Streak hoch, RARE+ setzt ihn zurueck
	if ud.rarity == UpgradeData.Rarity.COMMON:
		_common_streak += 1
	else:
		_common_streak = 0

	_apply_upgrade(ud)
	# Synergien nach jedem Sammeln pruefen — Boni koennen akkumulieren (z.B. CHROME +10)
	_check_synergies()
	# Cross-Tag Capstone Uniques pruefen (z.B. FLESH+CHROME >= 3+3)
	_check_dual_tag_synergies()
	# Unique-Unlock-Chance pruefen (nur wenn Unique-Upgrades nicht bereits gesammelt)
	_check_unique_unlock()
	# Bug #19: ALLE Stats-Modifikationen abgeschlossen → controller darf jetzt
	# health_component syncen und player_stats_changed mit korrekten Werten emit.
	if EventBus:
		var prev_ep: Node = EventBus.active_event_player
		if _attributed and is_instance_valid(_player_node):
			EventBus.active_event_player = _player_node
		EventBus.stats_recalculated.emit()
		EventBus.active_event_player = prev_ep


func _apply_upgrade(ud: UpgradeData) -> void:
	if not _owner_stats:
		return
	
	# Apply stat bonuses (existing system)
	if ud.bonus_max_hp != 0:
		_owner_stats.max_hp = maxf(1.0, _owner_stats.max_hp + float(ud.bonus_max_hp))
		_owner_stats.current_hp = clampf(_owner_stats.current_hp + float(ud.bonus_max_hp), 1.0, _owner_stats.max_hp)
	if ud.bonus_speed_percent != 0.0:
		_owner_stats.move_speed *= 1.0 + ud.bonus_speed_percent * 0.01
	# 50% Konversion Armor% → flat Armor (GDD-Balance)
	if ud.bonus_armor_percent != 0.0:
		_owner_stats.armor += ud.bonus_armor_percent * 0.5
	if ud.bonus_damage_percent != 0.0:
		_owner_stats.damage_multiplier *= 1.0 + ud.bonus_damage_percent * 0.01
	if ud.bonus_crit_chance != 0.0:
		_owner_stats.crit_chance += ud.bonus_crit_chance
	if ud.bonus_crit_damage_percent != 0.0:
		_owner_stats.crit_multiplier *= 1.0 + ud.bonus_crit_damage_percent * 0.01
	if ud.bonus_attack_speed_percent != 0.0:
		_owner_stats.attack_speed_multiplier *= 1.0 + ud.bonus_attack_speed_percent * 0.01
	if ud.bonus_luck != 0.0:
		_owner_stats.luck += ud.bonus_luck
	if ud.bonus_xp_percent != 0.0:
		_owner_stats.xp_multiplier *= 1.0 + ud.bonus_xp_percent * 0.01
		## Fix 3 — Per-Spieler-Isolation: Im attributed-Modus KEIN globaler Emit.
		## xp_multiplier wird im Koop per gain_xp() gespiegelt (Fix 2) — kein Signal nötig.
		if not _attributed and EventBus:
			EventBus.xp_multiplier_changed.emit(_owner_stats.xp_multiplier)
	if ud.bonus_magnet_percent != 0.0:
		_owner_stats.magnet_multiplier += ud.bonus_magnet_percent * 0.01
		## Fix 3 — Per-Spieler-Isolation: Im attributed-Modus Magnet NUR am eigenen Spieler
		## setzen statt global zu emittiern (sonst wachsen alle MagnetAreas aller Spieler).
		if _attributed:
			_apply_magnet_to_own_player()
		elif EventBus:
			EventBus.magnet_radius_changed.emit(_owner_stats.magnet_multiplier)
	if ud.bonus_aoe_size_percent != 0.0:
		_owner_stats.aoe_size_scale *= 1.0 + ud.bonus_aoe_size_percent * 0.01

	# Apply special effects via effect_script
	_apply_special_effects(ud)


## Fix 3 — M4: Im Koop den Magnet-Radius NUR am eigenen Spieler setzen (kein globaler Leak).
## Repliziert exakt was MagnetArea._on_magnet_radius_changed tut:
##   magnet_radius = _base_radius * multiplier; _shape.radius = magnet_radius
func _apply_magnet_to_own_player() -> void:
	if not is_instance_valid(_player_node):
		return
	for child in _player_node.get_children():
		if child is MagnetArea:
			child._on_magnet_radius_changed(_owner_stats.magnet_multiplier)
			return


func _check_synergies() -> void:
	for tag: int in _tag_counts:
		var count: int = _tag_counts[tag]
		var tier: int = floori(float(count) / 3.0)
		# Alle Tiers bis zum aktuellen abarbeiten — wichtig fuer restore_upgrades(),
		# das _check_synergies() nur einmal am Ende aufruft (sonst gehen bei z.B.
		# 6 gleichgetaggten Upgrades die Boni der uebersprungenen Tiers verloren).
		for t in range(1, tier + 1):
			var key := "%d_%d" % [tag, t]
			if not _applied_synergies.has(key):
				_applied_synergies[key] = true
				_apply_synergy_bonus(tag as UpgradeData.Tag, count)


## Cross-Tag Capstone Uniques: wenn zwei Tags je >= 3 Upgrades erreichen.
## Fuegt das passende Unique direkt zur Queue hinzu.
func _check_dual_tag_synergies() -> void:
	var flesh: int = _tag_counts.get(UpgradeData.Tag.FLESH, 0)
	var chrome: int = _tag_counts.get(UpgradeData.Tag.CHROME, 0)
	var nerve: int = _tag_counts.get(UpgradeData.Tag.NERVE, 0)
	var volt: int = _tag_counts.get(UpgradeData.Tag.VOLT, 0)
	var glitch: int = _tag_counts.get(UpgradeData.Tag.GLITCH, 0)

	if flesh >= 3 and chrome >= 3:
		_queue_unique_by_id(&"cyber_organik")
	if nerve >= 3 and volt >= 3:
		_queue_unique_by_id(&"neural_interface")
	if glitch >= 3 and flesh >= 3:
		_queue_unique_by_id(&"viral_code")
	if chrome >= 3 and nerve >= 3:
		_queue_unique_by_id(&"precision_engineering")
	if volt >= 3 and glitch >= 3:
		_queue_unique_by_id(&"system_malfunction")


## Pro Tag unterschiedliche Boni (3er-Synergie pro Tier).
func _apply_synergy_bonus(tag: UpgradeData.Tag, count: int) -> void:
	var toast_key := ""
	match tag:
		UpgradeData.Tag.FLESH:
			if _owner_stats:
				_owner_stats.flesh_synergy_heal_per_kill += 2.0
			toast_key = "SYNERGY_TOAST_FLESH"
		UpgradeData.Tag.CHROME:
			if _owner_stats:
				_owner_stats.armor += 10.0
			toast_key = "SYNERGY_TOAST_CHROME"
		UpgradeData.Tag.NERVE:
			if _owner_stats:
				_owner_stats.move_speed *= 1.15
			toast_key = "SYNERGY_TOAST_NERVE"
		UpgradeData.Tag.VOLT:
			if _owner_stats:
				_owner_stats.status_duration_multiplier += 0.5  # Status-Effekte dauern +50% laenger
			toast_key = "SYNERGY_TOAST_VOLT"
		UpgradeData.Tag.GLITCH:
			## Ehemals: +1 Upgrade-Auswahl automatisch bei 3+ GLITCH-Upgrades.
			## Entfernt — der 4. Slot ist jetzt exklusiv an den UNIQUE "Random Access Memory"
			## gebunden, damit Spieler ihn gezielt wählen müssen.
			pass
	if toast_key != "" and not _suppress_synergy_toasts and not _attributed:
		var msg: String = (Loc.t(toast_key) % count) if Loc else ("%s (%d)" % [toast_key, count])
		var col: Color = CardColors.tag_color(int(tag))
		if EventBus and EventBus.has_signal(&"hud_toast_requested"):
			EventBus.hud_toast_requested.emit(msg, col, 3.2)
		var sfx := get_node_or_null("/root/SFX") if is_inside_tree() else null
		if sfx and sfx.has_method("play"):
			sfx.play("levelup", -2.0, 1.15)


func get_tag_count(tag: UpgradeData.Tag) -> int:
	return _tag_counts.get(tag, 0)


func get_total_upgrades() -> int:
	return _collected.size()


func has_upgrade(upgrade_id: StringName) -> bool:
	for u in _collected:
		if u.upgrade_id == upgrade_id:
			return true
	return false


## NEW: Effect-Script Pipeline Implementation
func _apply_special_effects(ud: UpgradeData) -> void:
	if not ud.effect_script:
		return  # No special effect for this upgrade
	
	# Check if we already have an instance of this effect (for stacking)
	var effect_key := ud.upgrade_id
	if effect_key in _effect_instances and is_instance_valid(_effect_instances[effect_key]):
		# Stack existing effect
		var existing_effect: UpgradeEffectBase = _effect_instances[effect_key]
		existing_effect.add_stack()
		if OS.is_debug_build():
			print("[UpgradeManager] Effect stacked: %s (stacks: %d)" % [ud.upgrade_name, existing_effect.stack_count])
	else:
		# Create new effect instance
		var effect_instance: UpgradeEffectBase = ud.effect_script.new()
		if effect_instance:
			effect_instance.setup(ud, _owner_stats, self, _player_node)
			_active_effects.append(effect_instance)
			_effect_instances[effect_key] = effect_instance
			if OS.is_debug_build():
				print("[UpgradeManager] Effect activated: %s" % ud.upgrade_name)
		else:
			push_warning("Failed to create effect instance for: %s" % ud.upgrade_name)


## Event Forwarding to Active Effects
func _forward_enemy_killed_event(enemy: Node, enemy_position: Vector2) -> void:
	if _attributed:
		if not is_instance_valid(_player_node):
			return
		if EventBus and not EventBus.is_event_for_player(_player_node):
			return
	if _owner_stats and _owner_stats.flesh_synergy_heal_per_kill > 0.0 \
			and _player_node and is_instance_valid(_player_node) and _player_node.has_method("heal"):
		_player_node.heal(_owner_stats.flesh_synergy_heal_per_kill)
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.on_enemy_killed(enemy, enemy_position)


func _forward_player_damaged_event(damage: float, source: Node) -> void:
	if _attributed:
		if not is_instance_valid(_player_node):
			return
		if EventBus and not EventBus.is_event_for_player(_player_node):
			return
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.on_player_damaged(damage, source)


func _forward_room_cleared_event() -> void:
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.on_room_cleared()


func _forward_player_hit_event(damage: float, position: Vector2, _is_crit: bool) -> void:
	if _attributed:
		if not is_instance_valid(_player_node):
			return
		if EventBus and not EventBus.is_event_for_player(_player_node):
			return
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.on_player_hit(damage, position)


func _forward_enemy_damage_context(_enemy: Node, context: Dictionary) -> void:
	if _attributed:
		if not is_instance_valid(_player_node):
			return
		var raw_src: Variant = context.get("source")
		var src_node: Node = raw_src as Node if is_instance_valid(raw_src) and raw_src is Node else null
		var src_player := EventBus.resolve_player_from_source(src_node) if EventBus else null
		if src_player == null and EventBus and is_instance_valid(EventBus.active_event_player):
			src_player = EventBus.active_event_player
		var in_coop := CoopManager != null and CoopManager.is_coop()
		if in_coop:
			if src_player != _player_node:
				return
		elif src_player != null and src_player != _player_node:
			return
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.modify_enemy_damage(context)


func _forward_room_entered_event(_room_index: int, _room_type: String) -> void:
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.on_room_entered()


func _exit_tree() -> void:
	if EventBus:
		if EventBus.upgrade_collected.is_connected(_on_upgrade_collected):
			EventBus.upgrade_collected.disconnect(_on_upgrade_collected)
		if EventBus.enemy_killed.is_connected(_forward_enemy_killed_event):
			EventBus.enemy_killed.disconnect(_forward_enemy_killed_event)
		if EventBus.player_damaged.is_connected(_forward_player_damaged_event):
			EventBus.player_damaged.disconnect(_forward_player_damaged_event)
		if EventBus.room_cleared.is_connected(_forward_room_cleared_event):
			EventBus.room_cleared.disconnect(_forward_room_cleared_event)
		if EventBus.room_entered.is_connected(_forward_room_entered_event):
			EventBus.room_entered.disconnect(_forward_room_entered_event)
		if EventBus.damage_dealt.is_connected(_forward_player_hit_event):
			EventBus.damage_dealt.disconnect(_forward_player_hit_event)
		if EventBus.player_enemy_damage_context.is_connected(_forward_enemy_damage_context):
			EventBus.player_enemy_damage_context.disconnect(_forward_enemy_damage_context)
		if EventBus.run_ended.is_connected(_on_run_ended):
			EventBus.run_ended.disconnect(_on_run_ended)
	cleanup_effects()


## Cleanup when run ends
func cleanup_effects() -> void:
	for effect in _active_effects:
		if effect and is_instance_valid(effect):
			effect.cleanup()
	_active_effects.clear()
	_effect_instances.clear()


func _on_run_ended(_stats: Dictionary) -> void:
	cleanup_effects()


## Debug: List active effects
func get_active_effects() -> Array[UpgradeEffectBase]:
	return _active_effects.duplicate()


## Phase 3.1 Multi-Arena: Applied-Upgrade-IDs (in Sammelreihenfolge) für den Koop-Carry-Over-
## Snapshot. Gegenstück zu restore_upgrades().
func get_applied_upgrade_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for ud: UpgradeData in _collected:
		if ud:
			ids.append(ud.upgrade_id)
	return ids


## Arena-Übergang: Upgrades aus gespeicherten IDs re-applyen (ohne EventBus-Signal).
## Durchsucht auch _unique_pool fuer wiederhergestellte Unique-Upgrades.
func restore_upgrades(upgrade_ids: Array[StringName]) -> void:
	_common_streak = 0
	for raw_uid in upgrade_ids:
		var uid := UpgradeRegistry.normalize_id(raw_uid)
		var restored_ud: UpgradeData = null
		var found := false
		for ud: UpgradeData in _upgrade_pool:
			if ud.upgrade_id == uid:
				_collected.append(ud)
				_stack_counts[uid] = _stack_counts.get(uid, 0) + 1
				_tag_counts[ud.primary_tag] = _tag_counts.get(ud.primary_tag, 0) + 1
				_total_upgrade_count += 1
				if int(ud.primary_tag) in _preferred_tags:
					_preferred_upgrade_count += 1
				_apply_upgrade(ud)
				restored_ud = ud
				found = true
				break
		if not found:
			for ud: UpgradeData in _unique_pool:
				if ud.upgrade_id == uid:
					_collected.append(ud)
					_stack_counts[uid] = _stack_counts.get(uid, 0) + 1
					# Must track tag count for uniques too — otherwise dual-tag synergy
					# thresholds are miscounted after arena transitions (LOG-09)
					_tag_counts[ud.primary_tag] = _tag_counts.get(ud.primary_tag, 0) + 1
					_unique_offered[uid] = true
					_total_upgrade_count += 1
					if int(ud.primary_tag) in _preferred_tags:
						_preferred_upgrade_count += 1
					_apply_upgrade(ud)
					restored_ud = ud
					break
		if restored_ud and restored_ud.rarity == UpgradeData.Rarity.COMMON:
			_common_streak += 1
		elif restored_ud:
			_common_streak = 0
	_suppress_synergy_toasts = true
	_check_synergies()
	_suppress_synergy_toasts = false
	_check_dual_tag_synergies()


## Debug: Findet ein Upgrade anhand der ID in beiden Pools.
func find_upgrade_by_id(id: StringName) -> UpgradeData:
	var norm := UpgradeRegistry.normalize_id(id)
	for ud: UpgradeData in _upgrade_pool:
		if ud.upgrade_id == norm:
			return ud
	for ud: UpgradeData in _unique_pool:
		if ud.upgrade_id == norm:
			return ud
	return null


## M4-C.2: UpgradeData per id finden (fuer RPC-uebertragene Auswahl). Sucht in beiden Pools.
## Akzeptiert String oder StringName (RPC uebertraegt String).
func get_upgrade_by_id(id) -> UpgradeData:
	var sn := UpgradeRegistry.normalize_id(StringName(id))
	for ud: UpgradeData in _upgrade_pool:
		if ud.upgrade_id == sn:
			return ud
	for ud: UpgradeData in _unique_pool:
		if ud.upgrade_id == sn:
			return ud
	return null


## M4-C.2: Anzahl bisher gesammelter Upgrades (fuer Isolations-Check im Smoke).
func get_collected_count() -> int:
	return _collected.size()


## Debug: Gibt alle Upgrade-IDs + Anzeigenamen zurueck (Editor-only).
static func get_all_upgrade_ids() -> Array:
	return [
		{"id": "koffein_basis",           "name": "Koffein-Basis"},
		{"id": "discount_panzerung",      "name": "Discount-Panzerung"},
		{"id": "rage_compiler",           "name": "Rage-Compiler"},
		{"id": "spam_filter",             "name": "Spam-Filter"},
		{"id": "subdermal_patch",         "name": "Subdermal-Patch"},
		{"id": "bio_expansion_s",         "name": "Bio-Expansion S"},
		{"id": "koffein_implantat",       "name": "Koffein-Implantat"},
		{"id": "praezisions_chip",        "name": "Praezisions-Chip"},
		{"id": "bio_expansion_m",         "name": "Bio-Expansion M"},
		{"id": "xp_booster",              "name": "XP-Booster"},
		{"id": "magnet_spule_s",          "name": "Magnet-Spule S"},
		{"id": "magnet_spule_m",          "name": "Magnet-Spule M"},
		{"id": "magnet_spule_l",          "name": "Magnet-Spule L"},
		{"id": "glueck_chip_s",           "name": "Gluecks-Chip S"},
		{"id": "glueck_chip_m",           "name": "Gluecks-Chip M"},
		{"id": "glueck_chip_l",           "name": "Gluecks-Chip L"},
		{"id": "bio_expansion_l",         "name": "Bio-Expansion L"},
		{"id": "bio_extraktor",           "name": "Bio-Extraktor"},
		{"id": "todesstoss_modul",        "name": "Todesstoss-Modul"},
		{"id": "multishot",               "name": "Multishot-Implantat"},
		{"id": "pierce",                  "name": "Panzerbrechend"},
		{"id": "split",                   "name": "Splittergeschoss"},
		{"id": "projektil_groesse",       "name": "Ueberdruck-Kaliber"},
		{"id": "biohazard_spitter",       "name": "Biohazard Sucker"},
		{"id": "random_access_memory",    "name": "[U] Random Access Memory"},
		{"id": "stack_overflow",          "name": "Stack Overflow"},
		{"id": "attackspeed_s",           "name": "Stimulans S"},
		{"id": "attackspeed_m",           "name": "Stimulans M"},
		{"id": "attackspeed_l",           "name": "Stimulans L"},
		{"id": "404_not_found",           "name": "404 Not Found"},
		{"id": "glass_cannon_chip",       "name": "Glass Cannon Chip"},
		{"id": "yolo_protocol",           "name": "YOLO Protocol"},
		{"id": "golden_parachute",        "name": "[U] Golden Parachute"},
		{"id": "rootkit",                 "name": "[U] Rootkit"},
		{"id": "kaffeefass_exzess",       "name": "[U] Kaffeefass-Exzess"},
		{"id": "schwarzmarkt_garantie",   "name": "[U] Schwarzmarkt-Garantie"},
		{"id": "akte_x7",                 "name": "[U] Akte X-7"},
		{"id": "unpaid_overtime",         "name": "[U] Unpaid Overtime"},
		{"id": "cyber_organik",           "name": "[U] Cyber-Organik"},
		{"id": "neural_interface",        "name": "[U] Neural-Interface"},
		{"id": "viral_code",              "name": "[U] Viral-Code"},
		{"id": "precision_engineering",   "name": "[U] Precision-Engineering"},
		{"id": "system_malfunction",      "name": "[U] System-Malfunction"},
		{"id": "hostile_takeover",        "name": "[U] Hostile Takeover"},
	]

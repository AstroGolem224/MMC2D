## Event Bus — Zentraler Signal-Hub für entkoppelte Kommunikation
## Zweck: Ermöglicht lose Kopplung zwischen Spielsystemen ohne direkte Referenzen.
## Abhängigkeiten: Keine (reines Signal-Definition).
## Autoload: Als "EventBus" in Projekt-Einstellungen registrieren.
## Hinweis: @warning_ignore("unused_signal") unterdrückt Godot-Warnungen — Signale werden
## von anderen Nodes emittiert; der Bus definiert sie nur.

extends Node

# ---- Run & Room ----
@warning_ignore("unused_signal")
signal run_started()
@warning_ignore("unused_signal")
signal run_ended(stats: Dictionary)
@warning_ignore("unused_signal")
signal room_entered(room_index: int, room_type: String)
@warning_ignore("unused_signal")
signal room_cleared()
@warning_ignore("unused_signal")
signal upgrade_choice_offered(choices: Array[Resource])

# ---- Player ----
@warning_ignore("unused_signal")
signal player_damaged(amount: float, source: Node)
@warning_ignore("unused_signal")
signal player_healed(amount: float)
@warning_ignore("unused_signal")
signal player_died()
## Companion zu player_died mit Verursacher ("killed by"). Bestehendes player_died
## bleibt unverändert (Godot-Signale sind arity-strikt). killer kann null sein.
@warning_ignore("unused_signal")
signal player_killed_by(killer: Node)
@warning_ignore("unused_signal")
signal player_stats_changed(stats: Dictionary)
@warning_ignore("unused_signal")
signal player_dashed()
## Bug #19 (2026-05-28): UpgradeManager emittiert dieses Signal NACH dem
## kompletten Apply (inkl. effect_script-Modifikationen). CharacterController
## hört darauf und syncht health_component + emit player_stats_changed. Verhindert
## Listener-Race wo controller vor upgrade_manager auf upgrade_collected reagiert.
@warning_ignore("unused_signal")
signal stats_recalculated()

# ---- Combat & Loot ----
@warning_ignore("unused_signal")
signal enemy_killed(enemy: Node, position: Vector2)
@warning_ignore("unused_signal")
signal enemy_spawned(enemy: Node)
@warning_ignore("unused_signal")
signal damage_dealt(amount: float, position: Vector2, is_crit: bool)
@warning_ignore("unused_signal")
signal player_enemy_damage_context(enemy: Node, context: Dictionary)
@warning_ignore("unused_signal")
signal upgrade_collected(upgrade_data: Resource)
@warning_ignore("unused_signal")
signal weapon_fired(weapon: Node, direction: Vector2)

# ---- Economy ----
@warning_ignore("unused_signal")
signal scrap_gained(amount: int)

# ---- XP / Level ----
@warning_ignore("unused_signal")
signal xp_gem_collected(value: int)
@warning_ignore("unused_signal")
signal xp_changed(current_xp: int, xp_to_next: int, level: int)
@warning_ignore("unused_signal")
signal player_leveled_up(new_level: int)
@warning_ignore("unused_signal")
signal xp_multiplier_changed(multiplier: float)
@warning_ignore("unused_signal")
signal magnet_radius_changed(multiplier: float)

# ---- Meta ----
@warning_ignore("unused_signal")
signal meat_coins_earned(amount: int)
@warning_ignore("unused_signal")
signal meta_upgrade_purchased(upgrade_id: StringName)

# ---- Game Flow ----
@warning_ignore("unused_signal")
signal pause_toggled(is_paused: bool)
@warning_ignore("unused_signal")
signal advance_room_requested()

# ---- Level Flow (Arena-Sequenz) ----
@warning_ignore("unused_signal")
signal arena_complete(arena_index: int)
@warning_ignore("unused_signal")
signal event_room_complete()

# ---- Enemy Combat ----
@warning_ignore("unused_signal")
signal enemy_damaged(enemy: Node, damage: float)

# ---- Boss ----
@warning_ignore("unused_signal")
signal boss_spawned(boss: Node, max_hp: float, boss_name: String)
@warning_ignore("unused_signal")
signal boss_hp_changed(current: float, max_hp: float)
@warning_ignore("unused_signal")
signal boss_died()

# ---- Weapon Choice ----
@warning_ignore("unused_signal")
signal weapon_choice_offered(weapons: Array[Resource])
@warning_ignore("unused_signal")
signal weapon_chosen(weapon_data: Resource)
@warning_ignore("unused_signal")
signal weapon_choice_recycled()
@warning_ignore("unused_signal")
signal weapon_acquired(weapon_data: WeaponData)

# ---- NPC ----
@warning_ignore("unused_signal")
signal npc_reroll_requested()

# ---- Unique Upgrades ----
@warning_ignore("unused_signal")
signal condition_met_for_unique(upgrade_id: StringName)

# ---- Unlock ----
@warning_ignore("unused_signal")
signal character_unlocked(char_id: StringName)
@warning_ignore("unused_signal")
signal ally_enemy_killed()
@warning_ignore("unused_signal")
## Emittiert von allen Minion-Typen (akten_daemon, tacker_turret, ally_drone, intern_minion)
## beim Tod / Lifetime-Ende. Albunes Passive triggert darauf.
signal minion_died(position: Vector2, minion_id: StringName)
@warning_ignore("unused_signal")
signal secret_room_entered()
@warning_ignore("unused_signal")
signal achievement_unlocked(achievement_id: StringName, achievement_title: String)
@warning_ignore("unused_signal")
signal passive_bonus_gained(bonus_text: String)
@warning_ignore("unused_signal")
signal passive_bonus_lost(bonus_text: String)

# ---- Map Quests & Weapon Swap ----
@warning_ignore("unused_signal")
signal quest_poi_spawned(poi: Node, type: int)
@warning_ignore("unused_signal")
signal quest_poi_progress(poi: Node, fraction: float)
@warning_ignore("unused_signal")
signal quest_poi_completed(poi: Node, type: int)
@warning_ignore("unused_signal")
signal map_quest_progressed(kind: StringName)
@warning_ignore("unused_signal")
signal weapon_swap_offered(weapon: WeaponData)
@warning_ignore("unused_signal")
signal hud_toast_requested(text: String, color: Color, duration: float)
@warning_ignore("unused_signal")
signal overclock_updated(remaining_s: float)

## Per-player event attribution context for Co-op (host simulates all players on one EventBus).
## Single-player and unit tests that emit signals without setting this see active_event_player == null,
## so is_event_for_player() returns true and preserves 100% backwards compatibility.
var active_event_player: Node = null


func is_event_for_player(player: Node) -> bool:
	if player == null or not is_instance_valid(player):
		return false
	if active_event_player == null or not is_instance_valid(active_event_player):
		return true
	return active_event_player == player


static func resolve_player_from_source(source: Node) -> Node:
	if not is_instance_valid(source):
		return null
	if source.is_in_group("player"):
		return source
	for prop: StringName in [&"_owner_body", &"_owner_player", &"owner_player", &"shooter", &"source_player"]:
		var candidate = source.get(prop)
		if is_instance_valid(candidate) and candidate is Node:
			if (candidate as Node).is_in_group("player"):
				return candidate as Node
	var p := source.get_parent()
	while is_instance_valid(p):
		if p.is_in_group("player"):
			return p
		p = p.get_parent()
	return null

@warning_ignore("unused_signal")
signal weapon_swap_chosen(index: int)


class_name PassiveBlutrotesBuerokratie
extends PassiveEffectBase
## ALBUNE — Blutrote Bürokratie
## Erhöht Minion-Kapazität um 1 (gilt für alle Minion-Waffen über stats.projectile_count).
## Stirbt ein Minion (Akten-Dämon, Tacker-Turret, Ally-Drone, Intern):
##   50 AoE-Schaden + CORRUPTED (4s) auf alle Gegner im Radius 200.

const AOE_RADIUS: float = 200.0
const AOE_DAMAGE: float = 50.0

const _CORRUPTED_DATA := preload("res://resources/status_effects/corrupted_data.tres")

var _applied: bool = false


func _on_passive_setup() -> void:
	if stats and not _applied:
		stats.projectile_count += 1
		_applied = true
	if EventBus:
		EventBus.minion_died.connect(_on_minion_died)


func _on_minion_died(position: Vector2, _minion_id: StringName) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	_trigger_death_aoe(position)


func _trigger_death_aoe(origin: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	var corrupted := _CORRUPTED_DATA.duplicate() as StatusEffectData
	for enemy_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d().duplicate():
		if not is_instance_valid(enemy_raw) or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		if origin.distance_to(enemy.global_position) > AOE_RADIUS:
			continue
		var src: Node = controller if controller and is_instance_valid(controller) else null
		var hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hurtbox:
			hurtbox.receive_hit(AOE_DAMAGE, 0.0, Vector2.ZERO, src)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			enemy.apply_status(corrupted, src)

	if controller and is_instance_valid(controller):
		# Host/SP zeigt lokal an, Koop repliziert an Clients (rein visuell).
		FloatingCombatText.spawn(controller, origin, "AKTE GESCHLOSSEN", Color(0.9, 0.1, 0.1), 20)


func cleanup() -> void:
	if stats and _applied:
		stats.projectile_count = maxi(1, stats.projectile_count - 1)
	_applied = false
	if EventBus and EventBus.minion_died.is_connected(_on_minion_died):
		EventBus.minion_died.disconnect(_on_minion_died)

class_name PassiveNotfallBremse
extends PassiveEffectBase
## Robert — Notfall-Bremse
## Faellt HP unter 25%: Aufzug-Gegengewichte crashen aus der Decke.
## 50 AoE-Schaden + SLOWED (4s) auf alle Gegner im Radius. Einmal pro Raum.

const HP_THRESHOLD: float = 0.25
const AOE_RADIUS: float = 250.0
const AOE_DAMAGE: float = 50.0
const SLOW_DURATION: float = 4.0

const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")

var _triggered: bool = false


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.player_damaged.connect(_on_player_damaged)
		EventBus.room_entered.connect(_on_room_entered)


func _on_room_entered(_room_index: int, _room_type: String) -> void:
	_triggered = false


func _on_player_damaged(_amount: float, _source: Node) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	if _triggered:
		return
	if not stats or stats.get_hp_percent() >= HP_THRESHOLD:
		return
	_triggered = true
	_trigger_aoe()


func _trigger_aoe() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not controller or not is_instance_valid(controller):
		return
	var origin := controller.global_position
	var slowed := _SLOWED_DATA.duplicate() as StatusEffectData
	slowed.duration = SLOW_DURATION

	for enemy_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d().duplicate():
		if not is_instance_valid(enemy_raw) or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		if origin.distance_to(enemy.global_position) > AOE_RADIUS:
			continue
		var hurtbox: Hurtbox = enemy.get_node_or_null("Hurtbox") as Hurtbox
		if hurtbox:
			hurtbox.receive_hit(AOE_DAMAGE, 0.0, Vector2.ZERO, controller)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			enemy.apply_status(slowed, controller)

	# Host/SP zeigt lokal an, Koop repliziert an Clients (rein visuell).
	FloatingCombatText.spawn(controller, origin, "NOTFALL-BREMSE!", Color(1.0, 0.6, 0.1), 22)


func cleanup() -> void:
	if EventBus:
		if EventBus.player_damaged.is_connected(_on_player_damaged):
			EventBus.player_damaged.disconnect(_on_player_damaged)
		if EventBus.room_entered.is_connected(_on_room_entered):
			EventBus.room_entered.disconnect(_on_room_entered)

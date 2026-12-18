class_name UniqueRootkit
extends UpgradeEffectBase
## Rootkit (UNIQUE, Null-exklusiv): Durch Ping markierte Gegner geben 50% des erhaltenen
## Schadens als AoE-Schaden an alle Gegner in SPLASH_RADIUS weiter.
##
## Implementierung: Lauscht auf EventBus.enemy_damaged. Hurtbox bleibt unveraendert.
## MARKED-Status wird als Group-Mitgliedschaft "enemy_marked" geprueft.

const SPLASH_RADIUS: float = 120.0
const SPLASH_FACTOR: float = 0.5

var _connected: bool = false
var _splashing: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.enemy_damaged.connect(_on_enemy_damaged)
		_connected = true


func _on_stack_added() -> void:
	pass  # max_stacks=1


func _on_enemy_damaged(enemy: Node, damage: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _splashing or not is_instance_valid(enemy):
		return
	if not is_finite(damage) or damage <= 0.0:
		return
	if not is_instance_valid(player_node):
		return
	if EventBus and not EventBus.is_event_for_player(player_node):
		return
	# Nur fuer MARKED-Gegner
	if not (enemy is Node2D) or not enemy.is_in_group("enemy_marked"):
		return

	var source_pos: Vector2 = (enemy as Node2D).global_position
	var splash: float = damage * SPLASH_FACTOR
	var src: Node = player_node if is_instance_valid(player_node) else null

	_splashing = true
	for other in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(other) or other == enemy:
			continue
		if not other is Node2D:
			continue
		var hc: Variant = other.get("health_component")
		if not is_instance_valid(hc):
			hc = other.get_node_or_null("HealthComponent")
		if is_instance_valid(hc) and bool(hc.get("is_dead")):
			continue
		if (other as Node2D).global_position.distance_to(source_pos) > SPLASH_RADIUS:
			continue
		# Schaden ueber gecachte Hurtbox-Referenz senden (kein Child-Scan noetig)
		if other is EnemyBase:
			var other_hurtbox: Hurtbox = (other as EnemyBase).hurtbox
			if is_instance_valid(other_hurtbox) and not other_hurtbox.is_player:
				var dir: Vector2 = ((other as Node2D).global_position - source_pos).normalized()
				other_hurtbox.receive_hit(splash, 0.0, dir, src)
	_splashing = false


func cleanup() -> void:
	if EventBus and _connected and EventBus.enemy_damaged.is_connected(_on_enemy_damaged):
		EventBus.enemy_damaged.disconnect(_on_enemy_damaged)
	_connected = false

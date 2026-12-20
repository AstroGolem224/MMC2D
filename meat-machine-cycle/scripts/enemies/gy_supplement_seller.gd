## gy_supplement_seller.gd
class_name GySupplementSeller
extends EnemyBase

const HEAL_RADIUS: float = 200.0
const HEAL_AMOUNT: float = 20.0
const HEAL_INTERVAL: float = 3.0
const MOVE_SPEED: float = 61.6
var _heal_timer: float = 0.0

func _ready() -> void:
	super._ready()
	if sprite:
		sprite.modulate = Color(0.5, 1.0, 0.45, 1.0)

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_heal_timer += delta
	if _heal_timer >= (enemy_data.heal_cooldown if enemy_data and enemy_data.heal_cooldown > 0.0 else HEAL_INTERVAL):
		_heal_timer = 0.0
		for enemy in EnemyQueryCache.get_enemies():
			if not is_instance_valid(enemy) or enemy == self:
				continue
			if global_position.distance_to(enemy.global_position) <= (enemy_data.heal_radius if enemy_data and enemy_data.heal_radius > 0.0 else HEAL_RADIUS):
				var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
				if hc and not hc.is_dead:
					hc.heal(enemy_data.heal_amount if enemy_data and enemy_data.heal_amount > 0.0 else HEAL_AMOUNT)
	var player := _get_target()
	if not player:
		return
	if global_position.distance_to(player.global_position) > 160.0:
		move_with_fast_path(get_navigation_direction_to_player() * (enemy_data.move_speed if enemy_data else MOVE_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)
	elif knockback_velocity != Vector2.ZERO:
		move_with_fast_path(knockback_velocity, delta, false)
	else:
		velocity = Vector2.ZERO

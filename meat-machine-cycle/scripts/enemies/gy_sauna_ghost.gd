## gy_sauna_ghost.gd
class_name GySaunaGhost
extends EnemyBase

const GHOST_SPEED: float = 91.0
## Hitze-Aura: 6 DPS im 60px-Radius (6 DMG pro 1s-Tick)
const HEAT_DAMAGE: float = 6.0
const HEAT_INTERVAL: float = 1.0
const HEAT_RADIUS: float = 60.0
var _heat_timer: float = 0.0

func _ready() -> void:
	super._ready()
	if sprite:
		sprite.modulate.a = 0.65

func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_heat_timer += delta
	var player := _get_target()
	if not player:
		return
	move_with_fast_path(get_navigation_direction_to_player() * (enemy_data.move_speed if enemy_data else GHOST_SPEED) * move_speed_multiplier + knockback_velocity, delta, false)
	if _heat_timer >= HEAT_INTERVAL:
		var hit_any := false
		for pl in PlayerQueryCache.get_players():
			if is_instance_valid(pl) and global_position.distance_to(pl.global_position) <= HEAT_RADIUS and pl.has_method("take_damage"):
				pl.take_damage(HEAT_DAMAGE * outgoing_damage_multiplier, self)
				hit_any = true
		if hit_any:
			_heat_timer = 0.0

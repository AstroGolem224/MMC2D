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
	_heat_timer += delta
	var player := _get_target()
	if not player:
		return
	velocity = (player.global_position - global_position).normalized() * (enemy_data.move_speed if enemy_data else GHOST_SPEED) * move_speed_multiplier
	move_and_slide()
	if _heat_timer >= HEAT_INTERVAL and global_position.distance_to(player.global_position) <= HEAT_RADIUS:
		_heat_timer = 0.0
		## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
		if player.has_method("take_damage"):
			player.take_damage(HEAT_DAMAGE * outgoing_damage_multiplier, self)

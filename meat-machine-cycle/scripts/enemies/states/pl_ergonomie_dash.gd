## pl_ergonomie_dash.gd
## Telegraph → Dash mit Wall-Bounce → Chase.
## Phasen:
##   "telegraph" (0.5s): velocity=0, sprite modulate gelb, Hitbox aus.
##   "dash" (max 1.2s): velocity=dash_dir*DASH_SPEED, Hitbox an, Wall-Bounce (max 3).

extends State

const TELEGRAPH_TIME: float = 0.5
const DASH_MAX_TIME: float = 1.2
const DASH_SPEED: float = 280.0
const MAX_BOUNCES: int = 3

var _enemy: EnemyBase
var _phase: String = "telegraph"
var _phase_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _bounces: int = 0
var _hitbox: Hitbox = null


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if not is_instance_valid(_enemy):
		_hitbox = null
		return
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	if _enemy.enemy_data and is_instance_valid(_hitbox):
		_hitbox.damage = _enemy.enemy_data.damage_on_contact * _enemy.outgoing_damage_multiplier
	_phase = "telegraph"
	_phase_timer = 0.0
	_bounces = 0
	_dash_dir = _enemy.get_direction_to_player()
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.RIGHT
	if is_instance_valid(_enemy.sprite):
		_enemy.sprite.modulate = Color(1.4, 1.4, 0.4, 1.0)
	if is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func exit() -> void:
	if is_instance_valid(_enemy) and is_instance_valid(_enemy.sprite):
		_enemy.sprite.modulate = Color.WHITE
	if is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not is_instance_valid(_enemy):
		return
	_phase_timer += delta
	match _phase:
		"telegraph":
			_enemy.velocity = _enemy.knockback_velocity
			_enemy.move_and_slide()
			if _phase_timer >= TELEGRAPH_TIME:
				_phase = "dash"
				_phase_timer = 0.0
				if is_instance_valid(_enemy.sprite):
					_enemy.sprite.modulate = Color.WHITE
				if is_instance_valid(_hitbox):
					_hitbox.set_active(true)
		"dash":
			_enemy.velocity = _dash_dir * DASH_SPEED + _enemy.knockback_velocity
			_enemy.move_and_slide()
			var collided := false
			for i in _enemy.get_slide_collision_count():
				var col := _enemy.get_slide_collision(i)
				if col:
					var n := col.get_normal()
					if n.length_squared() > 0.0001:
						var bounced := _dash_dir.bounce(n.normalized())
						_dash_dir = bounced.normalized() if bounced.length_squared() > 0.0001 else -_dash_dir
					else:
						_dash_dir = -_dash_dir
					collided = true
					break
			if collided:
				_bounces += 1
				if _bounces >= MAX_BOUNCES:
					finished.emit("Chase", {})
					return
			if _phase_timer >= DASH_MAX_TIME:
				finished.emit("Chase", {})

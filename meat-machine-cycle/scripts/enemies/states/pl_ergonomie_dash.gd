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
	if not _enemy:
		return
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	_phase = "telegraph"
	_phase_timer = 0.0
	_bounces = 0
	_dash_dir = _enemy.get_direction_to_player()
	if _dash_dir == Vector2.ZERO:
		_dash_dir = Vector2.RIGHT
	if _enemy.sprite:
		_enemy.sprite.modulate = Color(1.4, 1.4, 0.4, 1.0)
	if _hitbox:
		_hitbox.set_active(false)


func exit() -> void:
	if _enemy and _enemy.sprite:
		_enemy.sprite.modulate = Color.WHITE
	if _hitbox:
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	_phase_timer += delta
	match _phase:
		"telegraph":
			_enemy.velocity = _enemy.knockback_velocity
			_enemy.move_and_slide()
			if _phase_timer >= TELEGRAPH_TIME:
				_phase = "dash"
				_phase_timer = 0.0
				if _enemy.sprite:
					_enemy.sprite.modulate = Color.WHITE
				if _hitbox:
					_hitbox.set_active(true)
		"dash":
			_enemy.velocity = _dash_dir * DASH_SPEED + _enemy.knockback_velocity
			_enemy.move_and_slide()
			var collided := false
			for i in _enemy.get_slide_collision_count():
				var col := _enemy.get_slide_collision(i)
				if col:
					_dash_dir = _dash_dir.bounce(col.get_normal()).normalized()
					collided = true
					break
			if collided:
				_bounces += 1
				if _bounces >= MAX_BOUNCES:
					finished.emit("Chase", {})
					return
			if _phase_timer >= DASH_MAX_TIME:
				finished.emit("Chase", {})

extends State
## Abteilungsleiter: Telegraph (0.8s) + Charge-Dash auf Spieler.
## Hitbox aktiv nur waehrend Charge. Kehrt nach Charge zu Chase zurueck.

var _enemy: EnemyBase
var _hitbox: Hitbox
var _phase: String = "telegraph"
var _phase_timer: float = 0.0
var _charge_dir: Vector2 = Vector2.ZERO

const TELEGRAPH_TIME: float = 0.8
const CHARGE_TIME: float = 0.55
const CHARGE_SPEED: float = 520.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if not is_instance_valid(_enemy):
		_hitbox = null
		return
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	if _enemy.enemy_data and _hitbox:
		_hitbox.damage = _enemy.enemy_data.damage_on_contact * _enemy.outgoing_damage_multiplier
	_phase = "telegraph"
	_phase_timer = TELEGRAPH_TIME
	if is_instance_valid(_enemy.sprite) and _enemy.sprite is CanvasItem:
		(_enemy.sprite as CanvasItem).modulate = Color(1.6, 1.0, 0.0, 1.0)


func exit() -> void:
	if is_instance_valid(_enemy) and is_instance_valid(_enemy.sprite) and _enemy.sprite is CanvasItem:
		(_enemy.sprite as CanvasItem).modulate = Color.WHITE
	if is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not is_instance_valid(_enemy):
		return
	_phase_timer -= delta

	if _phase == "telegraph":
		_enemy.velocity = _enemy.knockback_velocity
		_enemy.move_and_slide()
		if _phase_timer <= 0.0:
			_charge_dir = _enemy.get_direction_to_player()
			_phase = "charge"
			_phase_timer = CHARGE_TIME
			if is_instance_valid(_enemy.sprite) and _enemy.sprite is CanvasItem:
				(_enemy.sprite as CanvasItem).modulate = Color.WHITE
			if is_instance_valid(_hitbox):
				_hitbox.set_active(true)

	elif _phase == "charge":
		_enemy.velocity = _charge_dir * CHARGE_SPEED + _enemy.knockback_velocity
		_enemy.move_and_slide()
		if _phase_timer <= 0.0:
			finished.emit("Chase", {})

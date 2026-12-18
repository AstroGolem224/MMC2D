extends State
## HR-Symbiont: Leap & Pin. Telegraph (Ducken) -> weiter Sprung auf die
## Spieler-Position -> Landung, zurueck zu Chase mit Cooldown.
## Hitbox nur waehrend des Flugs aktiv. Ghost-Trail via FtEliteHrSymbiont.spawn_ghost().

const TELEGRAPH_TIME: float = 0.35
const LEAP_SPEED: float = 760.0
const LEAP_MIN_DIST: float = 160.0
const LEAP_MAX_DIST: float = 540.0
const LEAP_COOLDOWN: float = 2.4
const GHOST_INTERVAL: float = 0.045
const TELEGRAPH_TINT := Color(1.4, 0.7, 0.7, 1.0)

var _enemy: FtEliteHrSymbiont
var _hitbox: Hitbox
var _phase: String = "telegraph"
var _phase_timer: float = 0.0
var _leap_dir: Vector2 = Vector2.ZERO
var _ghost_timer: float = 0.0

## Cooldown ueberlebt State-Wechsel (static waere global fuer alle Symbionten,
## deshalb pro Instanz am Enemy via Meta).
const _META_COOLDOWN := &"leap_ready_at"


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as FtEliteHrSymbiont
	if not is_instance_valid(_enemy):
		_hitbox = null
		_phase = "wait"
		return
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	if _enemy.enemy_data and _hitbox:
		_hitbox.damage = _enemy.enemy_data.damage_on_contact * _enemy.outgoing_damage_multiplier
	var now := _now()
	if now < float(_enemy.get_meta(_META_COOLDOWN, 0.0)):
		# Leap noch im Cooldown -> direkt weiter jagen
		_phase = "wait"
		finished.emit.call_deferred("Chase", {})
		return
	_phase = "telegraph"
	_phase_timer = TELEGRAPH_TIME
	if is_instance_valid(_enemy.sprite) and _enemy.sprite is CanvasItem:
		(_enemy.sprite as CanvasItem).modulate = TELEGRAPH_TINT


func exit() -> void:
	if is_instance_valid(_enemy):
		_enemy.is_leaping = false
		if is_instance_valid(_enemy.sprite) and _enemy.sprite is CanvasItem:
			(_enemy.sprite as CanvasItem).modulate = Color.WHITE
	if is_instance_valid(_hitbox):
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not is_instance_valid(_enemy) or _phase == "wait":
		return
	_phase_timer -= delta

	if _phase == "telegraph":
		_enemy.velocity = _enemy.knockback_velocity
		_enemy.move_and_slide()
		if _phase_timer <= 0.0:
			_start_leap()

	elif _phase == "leap":
		_enemy.velocity = _leap_dir * LEAP_SPEED
		_enemy.move_and_slide()
		_ghost_timer -= delta
		if _ghost_timer <= 0.0:
			_ghost_timer = GHOST_INTERVAL
			_enemy.spawn_ghost()
		if _phase_timer <= 0.0:
			_enemy.set_meta(_META_COOLDOWN, _now() + LEAP_COOLDOWN)
			finished.emit("Chase", {})


func _start_leap() -> void:
	_phase = "leap"
	var to_player: Vector2 = _enemy.target.global_position - _enemy.global_position if is_instance_valid(_enemy.target) else Vector2.RIGHT
	var raw_len := to_player.length()
	var dist := clampf(raw_len, LEAP_MIN_DIST, LEAP_MAX_DIST)
	_leap_dir = to_player / raw_len if raw_len > 0.001 else Vector2.RIGHT
	_phase_timer = dist / LEAP_SPEED
	_ghost_timer = 0.0
	_enemy.is_leaping = true
	if _enemy.sprite:
		_enemy.sprite.modulate = Color.WHITE
	if _hitbox:
		_hitbox.set_active(true)


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0

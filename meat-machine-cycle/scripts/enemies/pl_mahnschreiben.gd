## pl_mahnschreiben.gd
## Homing-Flieger. Slerpt Richtung Player, eigenes _physics_process.
## StateMachine ist deaktiviert (Idle würde sonst die Bewegung überschreiben).
## Death läuft direkt über EnemyBase.health_component.died → _on_died(),
## kein StateMachine-Transition nötig.

class_name PlMahnschreiben
extends EnemyBase

const KNOCKBACK_DECAY: float = 10.0
const KNOCKBACK_STOP_THRESHOLD: float = 5.0

var _vel_dir: Vector2 = Vector2.ZERO
## Pro Instanz gewürfelt: Fledermaus-Flattern (seitliche Sinus-Ablenkung) + leicht
## unterschiedliche Wendigkeit/Tempo — sonst konvergieren alle Homing-Bahnen auf
## einen Fleck und der Schwarm fliegt als ein einziger Klumpen.
var _wobble_phase: float = randf() * TAU
var _wobble_freq: float = randf_range(3.5, 6.0)
var _wobble_strength: float = randf_range(0.45, 0.85)
var _turn_rate: float = randf_range(4.5, 9.0)
var _speed_jitter: float = randf_range(0.85, 1.15)
var _flight_t: float = 0.0


func _ready() -> void:
	super._ready()
	## StateMachine ausschalten — wir managen Bewegung komplett selbst.
	var sm := get_node_or_null("StateMachine")
	if sm:
		sm.set_physics_process(false)
		sm.set_process(false)
	_vel_dir = get_direction_to_player()
	if _vel_dir == Vector2.ZERO:
		_vel_dir = Vector2.RIGHT


## Eigene _physics_process — KEIN super-Call, um flip_h-Konflikt mit der
## Sprite-Rotation zu vermeiden. Knockback-Decay manuell repliziert.
func _physics_process(delta: float) -> void:
	if _hit_flash_end_ms > 0:
		_tick_hit_flash()
	if CoopManager._active and not is_multiplayer_authority():
		return
	if knockback_velocity.length_squared() > KNOCKBACK_STOP_THRESHOLD * KNOCKBACK_STOP_THRESHOLD:
		knockback_velocity = knockback_velocity.lerp(Vector2.ZERO, minf(1.0, KNOCKBACK_DECAY * delta))
	else:
		knockback_velocity = Vector2.ZERO
	if not is_instance_valid(target):
		_find_player()
		return
	_flight_t += delta
	var to_player := get_navigation_direction_to_player()
	if to_player != Vector2.ZERO:
		var wobble := to_player.orthogonal() * (sin(_wobble_phase + _flight_t * _wobble_freq) * _wobble_strength)
		var desired := (to_player + wobble).normalized()
		if desired != Vector2.ZERO:
			if _vel_dir.dot(desired) < -0.999:
				_vel_dir = _vel_dir.rotated(0.05)
			var w := clampf(_turn_rate * delta, 0.0, 1.0)
			var next_dir := _vel_dir.slerp(desired, w)
			if next_dir.length_squared() > 0.0001:
				_vel_dir = next_dir.normalized()
	var speed: float = (enemy_data.move_speed if enemy_data else 140.0) * move_speed_multiplier * _speed_jitter
	velocity = _vel_dir * speed + knockback_velocity
	move_with_fast_path(velocity, delta, false)
	if sprite and sprite is Node2D:
		(sprite as Node2D).rotation = _vel_dir.angle()

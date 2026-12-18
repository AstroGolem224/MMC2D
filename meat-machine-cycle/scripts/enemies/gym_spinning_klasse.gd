## gym_spinning_klasse.gd
## 5-bike orbital formation. Extends EnemyBase (single HP pool = 400).
## Formation rotates at 2.5 rad/s, center moves at 120px/s toward player.
## Contact: 45 dmg + 300px knockback, 1.0s cooldown per player.
## Each 80 HP lost = one less active bike, center speed +20px/s.
## FROZEN: stops rotation and movement.
class_name GymSpinningKlasse
extends EnemyBase

const ORBIT_RADIUS: float = 85.0
const ORBIT_SPEED: float = 2.5  ## rad/s
const CENTER_SPEED_BASE: float = 63.0
const CENTER_SPEED_PER_LOSS: float = 10.5
const CONTACT_RADIUS: float = 32.0
const CONTACT_DAMAGE: float = 45.0
const CONTACT_KNOCKBACK: float = 300.0
const CONTACT_COOLDOWN: float = 1.0
const HP_PER_BIKE: float = 80.0
const BIKE_COUNT: int = 5

var _orbit_angle: float = 0.0
var _contact_timer: float = 0.0
var _active_bikes: int = BIKE_COUNT
var _center_speed: float = CENTER_SPEED_BASE
var _is_frozen: bool = false

## Cached child sprite nodes positioned as bikes (set up in scene)
var _bike_markers: Array[Node2D] = []


func _ready() -> void:
	super._ready()
	## Collect any Node2D children named BikeN as visual markers
	for child in get_children():
		if child is Node2D and child.name.begins_with("Bike"):
			_bike_markers.append(child as Node2D)
	health_component.health_changed.connect(_on_health_changed_formation)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		_orbit_angle += ORBIT_SPEED * delta
		_update_bike_positions()
		return
	_contact_timer += delta

	## FROZEN check
	_is_frozen = _status_component != null and _status_component._active.get(StatusEffectData.StatusType.FROZEN, false)
	if _is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	## Move center toward player
	var player := _get_target()
	if player:
		var dir := get_navigation_direction_to_player()
		velocity = dir * _center_speed * move_speed_multiplier + knockback_velocity
	else:
		velocity = knockback_velocity
	move_and_slide()

	## Rotate orbit
	_orbit_angle += ORBIT_SPEED * delta

	## Update bike marker positions
	_update_bike_positions()

	## Contact damage check
	if player and _contact_timer >= CONTACT_COOLDOWN:
		_check_contact(player)


func _update_bike_positions() -> void:
	var active_idx: int = 0
	for i in range(BIKE_COUNT):
		var angle := _orbit_angle + (float(i) / float(BIKE_COUNT)) * TAU
		var local_pos := Vector2(cos(angle), sin(angle)) * ORBIT_RADIUS
		if i < _bike_markers.size():
			var marker := _bike_markers[i]
			marker.position = local_pos
			marker.visible = active_idx < _active_bikes
		active_idx += 1


func _check_contact(player: Node2D) -> void:
	for i in range(_active_bikes):
		var angle := _orbit_angle + (float(i) / float(BIKE_COUNT)) * TAU
		var bike_pos := global_position + Vector2(cos(angle), sin(angle)) * ORBIT_RADIUS
		if bike_pos.distance_to(player.global_position) <= CONTACT_RADIUS:
			_contact_timer = 0.0
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			if player.has_method("take_damage"):
				player.take_damage((enemy_data.damage_on_contact if enemy_data else CONTACT_DAMAGE) * outgoing_damage_multiplier, self)
			## Knockback
			var kb_dir := (player.global_position - global_position).normalized()
			if player.get("velocity") != null:
				player.velocity += kb_dir * CONTACT_KNOCKBACK
			return


func _on_health_changed_formation(_old: float, current: float, max_hp: float) -> void:
	var hp_per_bike := maxf(1.0, max_hp / float(BIKE_COUNT)) if max_hp > 0.0 else HP_PER_BIKE
	var bikes_alive := int(ceil(current / hp_per_bike))
	bikes_alive = clampi(bikes_alive, 0, BIKE_COUNT)
	if bikes_alive < _active_bikes:
		var lost := _active_bikes - bikes_alive
		_active_bikes = bikes_alive
		_center_speed += CENTER_SPEED_PER_LOSS * float(lost)

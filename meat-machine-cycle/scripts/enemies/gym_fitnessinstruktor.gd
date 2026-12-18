## gym_fitnessinstruktor.gd
## Phase-shifting boss body. CARDIO / MORPH / STRENGTH phases.
## Controlled by DerFitnessinstruktorBoss coordinator.
## Emits signals for phase events; coordinator manages timers.
class_name GymFitnessinstruktor
extends EnemyBase

signal fitnessinstruktor_died
signal kettlebell_fired(target_pos: Vector2)
signal groundwave_triggered

const CARDIO_SPEED: float = 147.0
const STRENGTH_SPEED: float = 38.5
const MORPH_DAMAGE_MULT: float = 1.4
const KETTLEBELL_COUNT: int = 3
const KETTLEBELL_COOLDOWN: float = 2.5
const GROUNDWAVE_COOLDOWN: float = 4.0
const MAXIMALPULS_HP_THRESHOLD: float = 0.30
const MAXIMALPULS_SPEED: float = 101.5
const MAXIMALPULS_DMG_MULT: float = 1.4

enum Phase { CARDIO, MORPH, STRENGTH, MAXIMALPULS }

var _phase: Phase = Phase.CARDIO
var _attack_timer: float = 0.0
var _maximalpuls_active: bool = false
## Ziel-Phase nach MORPH. MUSS deklariert sein, damit der Boss-Wrapper
## (der_fitnessinstruktor_boss.gd) sie per set()/get("_morph_target") setzen/lesen
## kann — eine nicht-deklarierte Property schlägt bei set() still fehl, get() liefert
## dann null → set_phase(null) crasht ("Cannot convert Nil to int").
var _morph_target: Phase = Phase.STRENGTH


func _ready() -> void:
	super._ready()
	health_component.died.connect(_emit_died)
	health_component.health_changed.connect(_check_maximalpuls)
	add_to_group("boss")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_attack_timer += delta
	var player := _get_target()
	if not player:
		return

	match _phase:
		Phase.CARDIO:
			_update_cardio(player, delta)
		Phase.STRENGTH:
			_update_strength(player, delta)
		Phase.MAXIMALPULS:
			_update_maximalpuls(player, delta)
		Phase.MORPH:
			velocity = Vector2.ZERO
			move_and_slide()


func _update_cardio(player: Node2D, _delta: float) -> void:
	var dir := get_navigation_direction_to_player()
	velocity = dir * (enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else CARDIO_SPEED) * move_speed_multiplier
	move_and_slide()
	if _attack_timer >= KETTLEBELL_COOLDOWN:
		_attack_timer = 0.0
		kettlebell_fired.emit(player.global_position)


func _update_strength(_player: Node2D, _delta: float) -> void:
	var dir := get_navigation_direction_to_player()
	velocity = dir * ((enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else CARDIO_SPEED) * STRENGTH_SPEED / CARDIO_SPEED) * move_speed_multiplier
	move_and_slide()
	if _attack_timer >= GROUNDWAVE_COOLDOWN:
		_attack_timer = 0.0
		groundwave_triggered.emit()


func _update_maximalpuls(player: Node2D, _delta: float) -> void:
	var dir := get_navigation_direction_to_player()
	velocity = dir * ((enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else CARDIO_SPEED) * MAXIMALPULS_SPEED / CARDIO_SPEED) * move_speed_multiplier
	move_and_slide()
	## Fires both attack types alternating
	if _phase == Phase.MAXIMALPULS:
		if _attack_timer >= KETTLEBELL_COOLDOWN * 0.6:
			_attack_timer = 0.0
			kettlebell_fired.emit(player.global_position)
			groundwave_triggered.emit()


func set_phase(new_phase: Phase) -> void:
	if _maximalpuls_active:
		return  ## Maximalpuls locks phase
	_phase = new_phase
	_attack_timer = 0.0
	match new_phase:
		Phase.MORPH:
			## SWARM-BUG-05: Phasen-DR auf dem Special-Slot — kollidiert nicht
			## mehr mit dem Status-System (WEAKENED & Co.).
			special_damage_multiplier = MORPH_DAMAGE_MULT
		Phase.CARDIO, Phase.STRENGTH:
			special_damage_multiplier = 1.0


func _check_maximalpuls(_old: float, current: float, max_hp: float) -> void:
	if max_hp <= 0.0:
		return
	if not _maximalpuls_active and current / max_hp <= MAXIMALPULS_HP_THRESHOLD:
		_maximalpuls_active = true
		_phase = Phase.MAXIMALPULS
		special_damage_multiplier = 1.0
		outgoing_damage_multiplier = MAXIMALPULS_DMG_MULT


func _emit_died() -> void:
	fitnessinstruktor_died.emit()

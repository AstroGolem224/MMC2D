## kantine_chefkoch.gd
## Boss-Koerper. Verfolgt Spieler, verwaltet Tagesmenü-Timer.
## Rage wenn Kessel zerstoert: +60% Speed, Tagesmenü-Cooldown halbiert.
## Stirbt normal, meldet Tod an Koordinator (der_chefkoch_boss.gd).

class_name KantineChefkoch
extends EnemyBase

signal tagesmenü_ready
signal chefkoch_died

const CHASE_SPEED: float = 80.0
const TAGESMENÜ_COOLDOWN_BASE: float = 45.0
const TAGESMENÜ_COOLDOWN_RAGE: float = 22.0

var boss_ref: Node = null
var _in_rage: bool = false
var _tagesmenü_timer: float = 30.0
var _casting: bool = false


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("chefkoch")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var player := _get_target()
	if _casting or not is_instance_valid(player):
		return
	var dir := get_navigation_direction_to_player()
	var spd := (enemy_data.move_speed if enemy_data else CHASE_SPEED) * move_speed_multiplier
	velocity = dir * spd
	move_and_slide()

	_tagesmenü_timer -= delta
	if _tagesmenü_timer <= 0.0:
		_tagesmenü_timer = TAGESMENÜ_COOLDOWN_RAGE if _in_rage else TAGESMENÜ_COOLDOWN_BASE
		tagesmenü_ready.emit()


func enter_rage() -> void:
	if _in_rage:
		return
	_in_rage = true
	move_speed_multiplier += 0.6


func set_casting(value: bool) -> void:
	_casting = value
	if _casting:
		velocity = Vector2.ZERO


func _on_died() -> void:
	chefkoch_died.emit()
	super._on_died()

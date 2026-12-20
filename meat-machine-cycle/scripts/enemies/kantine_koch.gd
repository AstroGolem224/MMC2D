## kantine_koch.gd
## Ranged-Artillery. Haelt 300px Distanz, wirft alle 3.5s Suppenterrinen.
## Rage unter 30% HP: Cooldown 1.75s, erhoehtes Pfuetzen-DoT.

class_name KantineKoch
extends EnemyBase

const SUPPENTERRINE_SCRIPT := preload("res://scripts/enemies/kantine_suppenterrine.gd")
const PREFERRED_RANGE: float = 300.0
const THROW_RANGE: float = 650.0
const THROW_COOLDOWN_BASE: float = 3.5
const THROW_COOLDOWN_RAGE: float = 1.75
const RAGE_HP_THRESHOLD: float = 0.30

var _throw_timer: float = 0.0
var _in_rage: bool = false


func _ready() -> void:
	super._ready()
	_throw_timer = randf_range(1.5, THROW_COOLDOWN_BASE)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not is_instance_valid(target):
		return
	_update_position(delta)
	_throw_timer -= delta
	if _throw_timer <= 0.0:
		_throw_timer = THROW_COOLDOWN_RAGE if _in_rage else THROW_COOLDOWN_BASE
		if get_distance_to_player() <= THROW_RANGE:
			_throw_soup()


func _update_position(delta: float) -> void:
	var dist := get_distance_to_player()
	var dir := get_direction_to_player()
	var spd := (enemy_data.move_speed if enemy_data else 70.0) * move_speed_multiplier
	if dist < PREFERRED_RANGE - 50.0:
		move_with_fast_path(-dir * spd, delta, false)
	elif dist > PREFERRED_RANGE + 50.0:
		move_with_fast_path(get_navigation_direction_to_player() * spd * 0.6, delta, false)
	else:
		velocity = Vector2.ZERO


func _throw_soup() -> void:
	var parent := get_parent()
	if not is_instance_valid(target) or not is_instance_valid(parent):
		return
	var proj := Node2D.new()
	proj.set_script(SUPPENTERRINE_SCRIPT)
	proj.global_position = global_position
	proj.set("target_position", target.global_position)
	proj.set("is_rage", _in_rage)
	SceneHelper.add_child_deferred_safe(parent, proj)


func _on_health_changed(old_val: float, new_val: float, max_val: float) -> void:
	super(old_val, new_val, max_val)
	if not _in_rage and max_val > 0.0 and (new_val / max_val) <= RAGE_HP_THRESHOLD:
		_in_rage = true

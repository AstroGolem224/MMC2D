## ft_elite_quarantaene.gd
## Elite "Der Quarantaene-Beauftragte" (Biom 07, Tank/Hazard).
## Walking Biohazard: hinterlaesst beim Laufen kontinuierlich eine Saeurespur
## (AcidPuddle). Tod: toxische Nova (visueller Burst) + grosse Saeure-Pfuetze;
## in der Mitte droppt garantiert ein HUGE-XP-Gem als Belohnung.

class_name FtEliteQuarantaene
extends EnemyBase

## Saeurespur beim Laufen
const TRAIL_STEP_DIST: float = 52.0
const TRAIL_DPS: float = 9.0
const TRAIL_RADIUS: float = 26.0
const TRAIL_LIFETIME: float = 3.0

## Tod-Nova + grosse Pfuetze
const NOVA_PUDDLE_DPS: float = 18.0
const NOVA_PUDDLE_RADIUS: float = 120.0
const NOVA_PUDDLE_LIFETIME: float = 7.0

var _trail_accum: float = 0.0
var _last_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	add_to_group(&"wrap_shift_listener")
	_last_pos = global_position


func on_wrap_world_shift(shift: Vector2) -> void:
	_last_pos += shift


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_update_trail()


func _update_trail() -> void:
	var moved := global_position.distance_to(_last_pos)
	_last_pos = global_position
	if moved <= 0.01:
		return
	_trail_accum += moved
	if _trail_accum < TRAIL_STEP_DIST:
		return
	_trail_accum = 0.0
	AcidPuddle.spawn(get_tree(), global_position, TRAIL_DPS, TRAIL_RADIUS, TRAIL_LIFETIME)


func _on_died() -> void:
	_burst_toxic_nova()
	super._on_died()


func _burst_toxic_nova() -> void:
	var tree := get_tree()
	if tree == null:
		return
	var pos := global_position
	if CoopManager.should_simulate():
		# Grosse Saeure-Pfuetze als bleibende Gefahrenzone
		AcidPuddle.spawn(tree, pos, NOVA_PUDDLE_DPS, NOVA_PUDDLE_RADIUS, NOVA_PUDDLE_LIFETIME)
		# Garantierter wertvoller Drop in der Pfuetzen-Mitte
		_drop_nova_reward(pos)
	# Nova: kurz aufpulsierender Ring (rein visuell, expandiert ueber die Pfuetze)
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var ring := _NovaRing.new(NOVA_PUDDLE_RADIUS)
	if EnemyBase.spawn_into_scene(tree, ring):
		ring.global_position = pos


func _drop_nova_reward(pos: Vector2) -> void:
	var gem_scene: PackedScene = preload("res://scenes/pickups/xp_gem.tscn")
	var parent := get_parent()
	if not gem_scene or not parent:
		return
	var gem: XPGem = XPGem.acquire(XPGem.GemSize.HUGE, gem_scene)
	if is_instance_valid(gem):
		SceneHelper.add_child_deferred_safe(parent, gem, pos)


## Expandierender Nova-Ring, freed sich nach der Expansion selbst.
class _NovaRing:
	extends Node2D

	const DURATION: float = 0.45

	var _max_r: float = 120.0
	var _t: float = 0.0

	func _init(max_radius: float) -> void:
		_max_r = max_radius * 1.4
		# Boden-Effekt: unter den Gegnern abspielen, nicht verdecken.
		z_as_relative = false
		z_index = -4093

	func _process(delta: float) -> void:
		_t += delta / DURATION
		if _t >= 1.0:
			queue_free()
			return
		queue_redraw()

	func _draw() -> void:
		var r := _max_r * ease(_t, 0.4)
		var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
		var alpha := (1.0 - _t) * vfx_a
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(0.5, 1.0, 0.3, alpha * 0.9), 6.0)
		draw_arc(Vector2.ZERO, r * 0.8, 0.0, TAU, 48, Color(0.3, 0.9, 0.2, alpha * 0.5), 3.0)

class_name Gas9Cloud
extends Area2D
## Lila Gaswolke — lingers nach Gas9-Einschlag, Damage-Tick + WEAKENED auf Gegner im Radius.

const LIFETIME : float = 2.2
const TICK_CD  : float = 0.45
const WEAKEN   := preload("res://resources/status_effects/weakened_status.tres")

var is_player_projectile: bool = true
var _owner_player: Node = null
var _dmg      : float = 6.0
var _elapsed  : float = 0.0
var _tick     : float = 0.0
var _spr1     : Sprite2D = null
var _spr2     : Sprite2D = null


func setup(damage: float) -> void:
	_dmg = damage


func _ready() -> void:
	z_as_relative = false
	z_index = -4095
	collision_layer = 1 << 5
	collision_mask  = 1 << 4
	monitoring = true
	_spr1 = get_node_or_null("Spr1") as Sprite2D
	_spr2 = get_node_or_null("Spr2") as Sprite2D


func _process(delta: float) -> void:
	_elapsed += delta
	_tick    += delta
	var t := _elapsed / LIFETIME
	var frame := mini(int(t * 9.0), 8)
	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if is_instance_valid(_spr1):
		_spr1.visible = vfx_scale > 0.001
		if _spr1.visible:
			_spr1.modulate.a = 0.72 * (1.0 - t) * vfx_scale
			if not reduced:
				_spr1.rotation += delta * 0.35
			_spr1.frame = frame
	if is_instance_valid(_spr2):
		_spr2.visible = vfx_scale > 0.001
		if _spr2.visible:
			_spr2.modulate.a = 0.50 * (1.0 - t) * vfx_scale
			if not reduced:
				_spr2.rotation -= delta * 0.55
			_spr2.frame = frame
	if _tick >= TICK_CD:
		_tick = 0.0
		_damage_tick()
	if _elapsed >= LIFETIME:
		queue_free()


func _damage_tick() -> void:
	if not CoopManager.should_simulate():
		return
	for area_raw: Variant in get_overlapping_areas().duplicate():
		if not is_instance_valid(area_raw) or not (area_raw is Hurtbox):
			continue
		var hurtbox := area_raw as Hurtbox
		if hurtbox.is_player:
			continue
		var dir := (hurtbox.global_position - global_position).normalized()
		var enemy := hurtbox.get_parent()
		hurtbox.receive_hit(_dmg, 0.0, dir, self)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			if randf() < 0.55:
				enemy.apply_status(WEAKEN, self)

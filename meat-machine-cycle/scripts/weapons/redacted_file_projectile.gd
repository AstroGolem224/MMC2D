class_name RedactedFileProjectile
extends Projectile
## Carmens Projektil: halbtransparent, glitchend. Spawnt Hit-Overlay auf getroffenen Gegner.

const _DENIED_TEX   := preload("res://assets/weapons/sliced_projectiles/vfx_denied_stempel.png")
const _HIT_VFX      := preload("res://scripts/vfx/sprite_hit_vfx.gd")

var _glitch_timer: float = 0.0
var _overlaid_targets: Array = []


func _ready() -> void:
	super._ready()
	_sprite = get_node_or_null("Sprite") as Sprite2D
	if _sprite:
		_sprite.flip_h = true
		_sprite.flip_v = true
		_sprite.rotation_degrees = -200.0
		_sprite.self_modulate = Color(0.7, 0.9, 1.0, 1.0)


## PERF-204: eigener Flugzustand zurücksetzen (Pool-Reuse). _overlaid_targets würde sonst
## "Overlay schon gespawnt" für alte Ziele tragen, _glitch_timer akkumuliert.
func _reset_flight_state() -> void:
	_glitch_timer = 0.0
	_overlaid_targets.clear()
	if _sprite and is_instance_valid(_sprite):
		_sprite.offset = Vector2.ZERO


func _process(delta: float) -> void:
	_glitch_timer += delta
	if _sprite and is_instance_valid(_sprite):
		# Sprite immer in World-Space fixiert — verhindert Kopf-über bei Flug nach links
		_sprite.global_rotation = deg_to_rad(-200.0)
		if SettingsManager and SettingsManager.get_reduced_motion():
			_sprite.offset = Vector2.ZERO
		elif randf() < 0.15:
			_sprite.offset = Vector2(randf_range(-3.0, 3.0), randf_range(-2.0, 2.0))
		else:
			_sprite.offset = Vector2.ZERO


func _on_area_entered(area: Area2D) -> void:
	if not _hit and area is Hurtbox and not (area as Hurtbox).is_player and area not in _overlaid_targets:
		var enemy := (area as Hurtbox).get_parent()
		if is_instance_valid(enemy) and enemy is Node2D:
			_overlaid_targets.append(area)
			_spawn_hit_overlay(enemy as Node2D)
	super._on_area_entered(area)


func _spawn_hit_overlay(enemy: Node2D) -> void:
	if not is_inside_tree() or (SettingsManager and SettingsManager.vfx_disabled()):
		return
	var vfx := _HIT_VFX.new()
	vfx.setup(_DENIED_TEX, 50.0)
	vfx.global_position = enemy.global_position
	if not SceneHelper.spawn_into_scene(get_tree(), vfx):
		return  # R3-STAB-02: Szenenwechsel-sicher

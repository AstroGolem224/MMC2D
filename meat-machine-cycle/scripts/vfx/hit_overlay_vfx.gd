extends Node2D
## Hit-Overlay VFX: Hit.png auf Gegner, skaliert auf dessen Sprite-Groesse, fade-out.

const DEFAULT_ENEMY_SIZE := 48.0
const HIT_Z_INDEX := 15
const OVERLAY_SCALE_FACTOR := 0.4
const HIT_HOLD_TIME := 0.06
const HIT_FADE_TIME := 0.28

@onready var sprite := $Sprite as Sprite2D

var _elapsed: float = 0.0
var _active: bool = false
var _base_alpha: float = 1.0


func _ready() -> void:
	set_process(false)


func play(enemy: Node2D) -> void:
	if (SettingsManager and SettingsManager.vfx_disabled()) or not is_instance_valid(enemy) or not is_instance_valid(sprite) or sprite.texture == null:
		queue_free()
		return
	global_position = enemy.global_position
	z_index = HIT_Z_INDEX

	var size := _get_enemy_visual_size(enemy)
	var hit_tex_size := sprite.texture.get_size()
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2.ONE * (size / maxf(1.0, maxf(hit_tex_size.x, hit_tex_size.y))) * OVERLAY_SCALE_FACTOR
	_base_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	sprite.modulate.a = _base_alpha
	_elapsed = 0.0
	_active = true
	set_process(true)


func _process(delta: float) -> void:
	if not _active:
		set_process(false)
		return
	if not is_instance_valid(sprite):
		queue_free()
		return
	_elapsed += delta
	if _elapsed <= HIT_HOLD_TIME:
		return
	var fade_t := (_elapsed - HIT_HOLD_TIME) / HIT_FADE_TIME
	if fade_t >= 1.0:
		queue_free()
		return
	sprite.modulate.a = cos(fade_t * PI * 0.5) * _base_alpha


func _get_enemy_visual_size(enemy: Node2D) -> float:
	for child in enemy.get_children():
		if child is Sprite2D:
			var sp := child as Sprite2D
			if sp.texture:
				var tex := sp.texture.get_size()
				var fw := tex.x / maxf(float(sp.hframes), 1.0)
				var fh := tex.y / maxf(float(sp.vframes), 1.0)
				return maxf(fw * absf(sp.scale.x), fh * absf(sp.scale.y))
	return DEFAULT_ENEMY_SIZE

extends Node2D
## Einheitliches Death-Splatter-Script. Spritesheet per @export — 3 Szenen (Meat/Machine/Mix).
## 6x6=36 Frames @ 24fps. Nach letztem Frame: Blutpool-Fade ueber 3s.
## Zufaellige Rotation (+-15deg) und Scale-Variation (+-15%) fuer natuerlicheres Aussehen.

@export var spritesheet: Texture2D

const TOTAL_FRAMES := 36
const FPS          := 36.0
const FADE_DUR     := 3.0

@onready var _sprite: Sprite2D = get_node_or_null("Sprite") as Sprite2D

var _frame            := 0
var _timer            := 0.0
var _dt               := 1.0 / FPS
var _playing          := true
var _fade_elapsed     := 0.0
var _boss_scale_factor: float = 1.0
var _base_alpha: float = 1.0


func _ready() -> void:
	if (SettingsManager and SettingsManager.vfx_disabled()) or not is_instance_valid(_sprite):
		queue_free()
		return
	z_as_relative = false
	z_index = -4092
	_base_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	if spritesheet:
		_sprite.texture = spritesheet
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.modulate.a = _base_alpha
	# Zufaellige Rotation und Scale-Variation
	rotation = randf_range(-PI / 12.0, PI / 12.0)
	_sprite.scale *= randf_range(0.8, 1.25)
	if _boss_scale_factor != 1.0:
		_sprite.scale *= _boss_scale_factor


## Wird VOR add_child() gesetzt — faktor wird in _ready() angewendet.
func set_boss_scale(factor: float) -> void:
	_boss_scale_factor = factor


func _process(delta: float) -> void:
	if not is_instance_valid(_sprite):
		queue_free()
		return
	if not _playing:
		_fade_elapsed += delta
		if _fade_elapsed >= FADE_DUR:
			queue_free()
			return
		_sprite.modulate.a = (1.0 - (_fade_elapsed / FADE_DUR)) * _base_alpha
		return
	_timer += delta
	if _timer < _dt:
		return
	_timer -= _dt
	_frame += 1
	if _frame >= TOTAL_FRAMES:
		_playing = false
		_fade_elapsed = 0.0
		return
	_sprite.frame = _frame

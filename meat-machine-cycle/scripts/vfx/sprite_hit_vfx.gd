extends Node2D
## Einmaliger Sprite-Hit-Effekt: Textur kurz anzeigen, dann wegblenden.

const DURATION: float = 0.35
const _FADE_IN: float = 0.04
const _FADE_OUT: float = 0.06
const _MAX_ACTIVE: int = 24

static var _active_count: int = 0

var _tex: Texture2D = null
var _scale: float = 0.12
var _spr: Sprite2D = null
var _elapsed: float = 0.0
var _vfx_alpha: float = 1.0
var _counted_active: bool = false


func setup(tex: Texture2D, world_size_px: float = 38.0) -> void:
	_tex = tex
	if tex:
		_scale = world_size_px / float(maxi(tex.get_width(), tex.get_height()))


func _ready() -> void:
	z_as_relative = false
	z_index = 4096
	if not _tex or (SettingsManager and SettingsManager.vfx_disabled()) or _active_count >= _MAX_ACTIVE:
		set_process(false)
		queue_free()
		return
	_counted_active = true
	_active_count += 1
	_vfx_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	_spr = Sprite2D.new()
	_spr.texture = _tex
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2.ONE * _scale
	_spr.modulate.a = 0.0
	add_child(_spr)


func _exit_tree() -> void:
	if _counted_active:
		_counted_active = false
		_active_count = maxi(0, _active_count - 1)


func _process(delta: float) -> void:
	if not is_instance_valid(_spr):
		set_process(false)
		return
	_elapsed += delta
	if _elapsed >= DURATION:
		set_process(false)
		queue_free()
		return
	var peak := 0.85 * _vfx_alpha
	if _elapsed < _FADE_IN:
		_spr.modulate.a = peak * (_elapsed / _FADE_IN)
	elif _elapsed > DURATION - _FADE_OUT:
		_spr.modulate.a = peak * clampf((DURATION - _elapsed) / _FADE_OUT, 0.0, 1.0)
	else:
		_spr.modulate.a = peak

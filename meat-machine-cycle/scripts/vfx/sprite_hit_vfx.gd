extends Node2D
## Einmaliger Sprite-Hit-Effekt: Textur kurz anzeigen, dann wegblenden.

const DURATION: float = 0.35
const _FADE_IN: float = 0.04
const _FADE_OUT: float = 0.06

var _tex: Texture2D = null
var _scale: float = 0.12
var _spr: Sprite2D = null
var _elapsed: float = 0.0


func setup(tex: Texture2D, world_size_px: float = 38.0) -> void:
	_tex = tex
	if tex:
		_scale = world_size_px / float(maxi(tex.get_width(), tex.get_height()))


func _ready() -> void:
	z_as_relative = false
	z_index = 4096
	if not _tex:
		queue_free()
		return
	_spr = Sprite2D.new()
	_spr.texture = _tex
	_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_spr.scale = Vector2.ONE * _scale
	_spr.modulate.a = 0.0
	add_child(_spr)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	if _elapsed < _FADE_IN:
		_spr.modulate.a = 0.85 * (_elapsed / _FADE_IN)
	elif _elapsed > DURATION - _FADE_OUT:
		_spr.modulate.a = 0.85 * clampf((DURATION - _elapsed) / _FADE_OUT, 0.0, 1.0)
	else:
		_spr.modulate.a = 0.85

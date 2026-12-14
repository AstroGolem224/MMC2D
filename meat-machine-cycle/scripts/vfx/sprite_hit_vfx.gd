extends Node2D
## Einmaliger Sprite-Hit-Effekt: Textur kurz anzeigen, dann wegblenden.

const DURATION: float = 0.35

var _tex: Texture2D = null
var _scale: float = 0.12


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
	var spr := Sprite2D.new()
	spr.texture = _tex
	spr.scale = Vector2.ONE * _scale
	spr.modulate.a = 0.0
	add_child(spr)
	var tw := create_tween()
	tw.tween_property(spr, "modulate:a", 0.85, 0.04)
	tw.tween_property(spr, "modulate:a", 0.85, DURATION - 0.1)
	tw.tween_property(spr, "modulate:a", 0.0, 0.06)
	tw.tween_callback(queue_free)

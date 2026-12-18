extends Node2D
## Heilungs-VFX: vfx_hit_heal.png als halbtransparentes Overlay über dem Spieler.

const _TEX := preload("res://assets/sfx/vfx_hit_heal.png")
const DURATION: float = 0.55


func _ready() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		queue_free()
		return
	var vfx_alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var peak_alpha: float = 0.5 * vfx_alpha
	z_as_relative = false
	z_index = 4096
	var spr := Sprite2D.new()
	spr.texture = _TEX
	spr.scale = Vector2.ONE * (50.0 / maxf(1.0, float(_TEX.get_width())))
	spr.modulate.a = 0.0
	add_child(spr)
	var tw := create_tween()
	tw.tween_property(spr, "modulate:a", peak_alpha, 0.06)
	tw.tween_property(spr, "modulate:a", peak_alpha, DURATION - 0.16)
	tw.tween_property(spr, "modulate:a", 0.0, 0.10)
	tw.tween_callback(queue_free)

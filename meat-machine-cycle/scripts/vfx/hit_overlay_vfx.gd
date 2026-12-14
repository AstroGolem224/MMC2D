extends Node2D
## Hit-Overlay VFX: Hit.png auf Gegner, skaliert auf dessen Sprite-Groesse, fade-out.

const DEFAULT_ENEMY_SIZE := 48.0
const HIT_Z_INDEX := 15
const OVERLAY_SCALE_FACTOR := 0.4
const HIT_HOLD_TIME := 0.06
const HIT_FADE_TIME := 0.28

@onready var sprite := $Sprite as Sprite2D

func play(enemy: Node2D) -> void:
	global_position = enemy.global_position
	z_index = HIT_Z_INDEX

	var size := _get_enemy_visual_size(enemy)
	var hit_tex_size := sprite.texture.get_size()
	sprite.scale = Vector2.ONE * (size / maxf(hit_tex_size.x, hit_tex_size.y)) * OVERLAY_SCALE_FACTOR

	var tween := create_tween()
	tween.tween_interval(HIT_HOLD_TIME)
	tween.tween_property(sprite, "modulate:a", 0.0, HIT_FADE_TIME).set_trans(Tween.TRANS_SINE)
	tween.tween_callback(queue_free)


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

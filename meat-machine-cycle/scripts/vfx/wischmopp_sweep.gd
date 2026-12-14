class_name WischmoppSweep
extends Node2D
## Sweep-VFX fuer Der Wischmopp. Besen-Bogen: -60deg bis +60deg in Angriffsrichtung.

const DURATION: float = 0.18
const ARC_RAD: float = PI * 2.0 / 3.0  # 120 Grad


func play(origin: Vector2, direction: Vector2) -> void:
	global_position = origin
	rotation = direction.angle() - ARC_RAD * 0.5
	var tween := create_tween()
	tween.tween_property(self, "rotation", direction.angle() + ARC_RAD * 0.5, DURATION)		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)
	var fade := create_tween()
	fade.tween_interval(DURATION * 0.6)
	fade.tween_property($Sprite, "modulate:a", 0.0, DURATION * 0.4)

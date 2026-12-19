class_name WischmoppSweep
extends Node2D
## Sweep-VFX fuer Der Wischmopp. Besen-Bogen: -60deg bis +60deg in Angriffsrichtung.

const DURATION: float = 0.18
const ARC_RAD: float = PI * 2.0 / 3.0  # 120 Grad


func play(origin: Vector2, direction: Vector2) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		queue_free()
		return
	global_position = origin
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var vfx_alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr := get_node_or_null("Sprite") as CanvasItem
	if spr:
		spr.modulate.a *= vfx_alpha
	if reduced_motion:
		rotation = direction.angle()
		var tw_rm := create_tween().bind_node(self)
		if spr:
			tw_rm.tween_property(spr, "modulate:a", 0.0, DURATION)
		else:
			tw_rm.tween_interval(DURATION)
		tw_rm.tween_callback(queue_free)
		return
	rotation = direction.angle() - ARC_RAD * 0.5
	var tween := create_tween().bind_node(self)
	tween.tween_property(self, "rotation", direction.angle() + ARC_RAD * 0.5, DURATION) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_callback(queue_free)
	if spr:
		var fade := create_tween().bind_node(self)
		fade.tween_interval(DURATION * 0.6)
		fade.tween_property(spr, "modulate:a", 0.0, DURATION * 0.4)

extends Node2D

## Stack Overflow trigger visual: void-cube fällt auf den Gegner,
## rotiert beim Fall und fadet danach aus.

const _DROP_HEIGHT: float = 60.0
const _DROP_TIME: float = 0.22
const _HOLD_TIME: float = 0.12
const _FADE_TIME: float = 0.30
const _BASE_SCALE: float = 0.20


func _ready() -> void:
	# LOWEND-05: Rein kosmetischer Void-Cube — bei vfx_alpha~0 gar nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		queue_free()
		return
	var sprite := get_node_or_null("Sprite") as Sprite2D
	if not sprite:
		queue_free()
		return

	sprite.scale = Vector2.ONE * _BASE_SCALE * 0.6
	sprite.position = Vector2(0.0, -_DROP_HEIGHT)
	sprite.rotation = randf_range(-PI, PI)
	var alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	sprite.modulate = Color(1.0, 1.0, 1.0, alpha)

	var spin: float = randf_range(PI, TAU)
	var tween := create_tween().set_parallel(true)
	tween.tween_property(sprite, "position:y", 0.0, _DROP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(sprite, "rotation", sprite.rotation + spin, _DROP_TIME)
	tween.tween_property(sprite, "scale", Vector2.ONE * _BASE_SCALE, _DROP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

	await tween.finished
	if not is_instance_valid(self) or not is_inside_tree():
		return
	var tree := get_tree()
	if not tree:
		return
	await tree.create_timer(_HOLD_TIME).timeout
	# Freed-Guard nach await (Pattern wie impact_vfx.gd): Szenenwechsel waehrend des
	# Hold-Fensters freed den Node, der SceneTreeTimer resumed die Coroutine trotzdem.
	if not is_instance_valid(self):
		return
	if not is_inside_tree() or not is_instance_valid(sprite):
		queue_free()
		return

	var fade := create_tween().set_parallel(true)
	fade.tween_property(sprite, "modulate:a", 0.0, _FADE_TIME)
	fade.tween_property(sprite, "scale", Vector2.ONE * _BASE_SCALE * 1.4, _FADE_TIME)
	await fade.finished
	if is_instance_valid(self):
		queue_free()

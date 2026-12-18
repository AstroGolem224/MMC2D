## enemy_idle_anim.gd
## Statischer Helper. Erzeugt einen looping Y-Bob-Tween für Single-Frame-Sprites.
## Re-entrant: zweiter Aufruf killt den vorherigen Tween und stellt die ursprüngliche
## Resting-Y wieder her, bevor neu gestartet wird.

class_name EnemyIdleAnim
extends RefCounted

const _META_TWEEN: StringName = &"_idle_bob_tween"
const _META_BASE_Y: StringName = &"_idle_bob_base_y"


static func start_bob(sprite: Node2D, amplitude: float = 1.5, period: float = 1.0) -> Tween:
	if not is_instance_valid(sprite):
		push_warning("EnemyIdleAnim.start_bob: sprite is null")
		return null
	if not sprite.is_inside_tree():
		push_warning("EnemyIdleAnim.start_bob: sprite '%s' not inside tree, skipping" % sprite.name)
		return null
	if sprite.has_meta(_META_TWEEN):
		var prior_raw: Variant = sprite.get_meta(_META_TWEEN)
		if is_instance_valid(prior_raw) and prior_raw is Tween:
			(prior_raw as Tween).kill()
		sprite.remove_meta(_META_TWEEN)
	var base_y: float
	if sprite.has_meta(_META_BASE_Y):
		base_y = float(sprite.get_meta(_META_BASE_Y))
		sprite.position.y = base_y
	else:
		base_y = sprite.position.y
		sprite.set_meta(_META_BASE_Y, base_y)
	if SettingsManager and SettingsManager.get_reduced_motion():
		return null
	var tween := sprite.create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "position:y", base_y - amplitude, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position:y", base_y, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	sprite.set_meta(_META_TWEEN, tween)
	return tween

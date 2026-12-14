class_name CorpoAgent
extends EnemyBase

const AFTERIMAGE_INTERVAL: float = 0.07
const AFTERIMAGE_ALPHA_START: float = 0.35
const AFTERIMAGE_FADE_DURATION: float = 0.22
const SPEED_THRESHOLD: float = 90.0

var _afterimage_timer: float = 0.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if velocity.length() < SPEED_THRESHOLD:
		return
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = AFTERIMAGE_INTERVAL
	_spawn_afterimage()


func _spawn_afterimage() -> void:
	if not sprite or not sprite is Sprite2D:
		return
	var spr := sprite as Sprite2D
	var ghost := Sprite2D.new()
	ghost.texture = spr.texture
	ghost.hframes = spr.hframes
	ghost.vframes = spr.vframes
	ghost.frame = spr.frame
	ghost.flip_h = spr.flip_h
	ghost.scale = spr.scale
	ghost.global_position = global_position
	ghost.modulate = Color(1.0, 1.0, 1.0, AFTERIMAGE_ALPHA_START)
	ghost.z_index = z_index - 1
	get_parent().add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, AFTERIMAGE_FADE_DURATION)
	tw.tween_callback(ghost.queue_free)

class_name CorpoAgent
extends EnemyBase

const AFTERIMAGE_INTERVAL: float = 0.07
const AFTERIMAGE_ALPHA_START: float = 0.35
const AFTERIMAGE_FADE_DURATION: float = 0.22
const SPEED_THRESHOLD: float = 90.0
const _SPEED_THRESHOLD_SQ: float = SPEED_THRESHOLD * SPEED_THRESHOLD
const _AFTERIMAGE_GROUP := &"corpo_afterimage"
const _MAX_AFTERIMAGES: int = 24
static var _active_afterimages: int = 0

var _afterimage_timer: float = 0.0


func _ready() -> void:
	super._ready()
	set_process(false)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_on_screen_cached() or velocity.length_squared() < _SPEED_THRESHOLD_SQ:
		return
	_afterimage_timer -= delta
	if _afterimage_timer > 0.0:
		return
	_afterimage_timer = AFTERIMAGE_INTERVAL
	_spawn_afterimage()


static func _on_afterimage_exiting() -> void:
	_active_afterimages = maxi(0, _active_afterimages - 1)


func _spawn_afterimage() -> void:
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	if _active_afterimages >= _MAX_AFTERIMAGES:
		return
	if not is_instance_valid(sprite) or not (sprite is Sprite2D):
		return
	var parent := get_parent()
	if not parent:
		return
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr := sprite as Sprite2D
	var ghost := Sprite2D.new()
	ghost.texture = spr.texture
	ghost.hframes = spr.hframes
	ghost.vframes = spr.vframes
	ghost.frame = spr.frame
	ghost.flip_h = spr.flip_h
	ghost.scale = spr.scale
	ghost.global_position = global_position
	ghost.modulate = Color(1.0, 1.0, 1.0, AFTERIMAGE_ALPHA_START * vfx_a)
	ghost.z_index = z_index - 1
	_active_afterimages += 1
	ghost.tree_exiting.connect(_on_afterimage_exiting, CONNECT_ONE_SHOT)
	parent.add_child(ghost)
	var tw := ghost.create_tween()
	tw.tween_property(ghost, "modulate:a", 0.0, AFTERIMAGE_FADE_DURATION)
	tw.tween_callback(ghost.queue_free)

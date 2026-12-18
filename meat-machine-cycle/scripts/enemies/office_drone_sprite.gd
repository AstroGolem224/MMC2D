extends Sprite2D
## Office Drone: 4x4 Walk-Cycle. Cycelt durch alle 16 Frames als ein Loop,
## flip_h via Parent-Velocity, Walk pausiert wenn Parent steht.

const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16
const MOVE_THRESHOLD: float = 10.0
const _MOVE_THRESHOLD_SQ: float = MOVE_THRESHOLD * MOVE_THRESHOLD

@export var default_flip_h: bool = false
## Abspielgeschwindigkeit des Walk-Cycles in Frames pro Sekunde.
@export var walk_fps: float = 10.0

var _frame_timer: float = 0.0
var _frame_dur: float = 0.1
var _parent_body: CharacterBody2D = null
var _enemy_parent: EnemyBase = null
var _shadow: PixelShadow = null
var _shadow_checked: bool = false


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	_frame_dur = 1.0 / maxf(0.1, walk_fps)
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D
	else:
		set_physics_process(false)
	if p is EnemyBase:
		_enemy_parent = p as EnemyBase


func _physics_process(delta: float) -> void:
	var step_dt := delta
	if _enemy_parent != null:
		if (int(Engine.get_physics_frames()) & 1) != (_enemy_parent._sep_phase & 1):
			return
		if not _enemy_parent.is_on_screen_cached():
			return
		step_dt = delta * 2.0
	step_anim(step_dt)


func step_anim(step_dt: float) -> void:
	if _parent_body == null:
		return
	var vel := _parent_body.velocity
	if vel.length_squared() > _MOVE_THRESHOLD_SQ:
		var next_flip := default_flip_h != (vel.x < -MOVE_THRESHOLD)
		if next_flip != flip_h:
			flip_h = next_flip
			if not _shadow_checked:
				_shadow = _parent_body.get_node_or_null("PixelShadow") as PixelShadow
				_shadow_checked = true
			if _shadow != null:
				_shadow.sync_flip(next_flip)
		_frame_timer += step_dt
		if _frame_timer >= _frame_dur:
			_frame_timer -= _frame_dur
			frame = (frame + 1) % TOTAL_FRAMES
	else:
		_frame_timer = 0.0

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


func _physics_process(delta: float) -> void:
	var vel := _parent_body.velocity
	if vel.length_squared() > _MOVE_THRESHOLD_SQ:
		flip_h = default_flip_h != (vel.x < -MOVE_THRESHOLD)
		_frame_timer += delta
		if _frame_timer >= _frame_dur:
			_frame_timer -= _frame_dur
			frame = (frame + 1) % TOTAL_FRAMES
	else:
		_frame_timer = 0.0

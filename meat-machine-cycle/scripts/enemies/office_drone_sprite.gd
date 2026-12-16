extends Sprite2D
## Office Drone: 4x4 Walk-Cycle. Cycelt durch alle 16 Frames als ein Loop,
## flip_h via Parent-Velocity, Walk pausiert wenn Parent steht.

const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16
const MOVE_THRESHOLD: float = 10.0

@export var default_flip_h: bool = false
## Abspielgeschwindigkeit des Walk-Cycles in Frames pro Sekunde.
@export var walk_fps: float = 10.0

var _frame_timer: float = 0.0


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0


func _physics_process(delta: float) -> void:
	var parent := get_parent()
	if not parent is CharacterBody2D:
		return
	var vel := (parent as CharacterBody2D).velocity

	if vel.length() > MOVE_THRESHOLD:
		flip_h = default_flip_h != (vel.x < -MOVE_THRESHOLD)
		_frame_timer += delta
		var frame_dur := 1.0 / walk_fps
		if _frame_timer >= frame_dur:
			_frame_timer -= frame_dur
			frame = (frame + 1) % TOTAL_FRAMES
	else:
		_frame_timer = 0.0

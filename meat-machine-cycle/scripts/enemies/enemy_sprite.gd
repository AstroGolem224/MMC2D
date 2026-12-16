extends Sprite2D
## Enemy Spritesheet Animation -- 6x7 Grid, 42 Frames

const FPS: float = 8.0
const COLS: int = 6
const ROWS: int = 7
const TOTAL_FRAMES: int = 42

@export var default_flip_h: bool = false

var _frame_timer: float = 0.0
var _current_row: int = 0
var _animating: bool = false
var _has_walk_grid: bool = false


func _ready() -> void:
	_has_walk_grid = hframes == COLS and vframes == ROWS


func _physics_process(delta: float) -> void:
	if not _has_walk_grid:
		return
	var parent := get_parent()
	if not parent or not parent is CharacterBody2D:
		return
	var body := parent as CharacterBody2D
	var vel := body.velocity

	if vel.length() > 10.0:
		_animating = true
		var angle := vel.angle()
		if angle > -PI/4 and angle <= PI/4:
			_current_row = 2
		elif angle > PI/4 and angle <= 3*PI/4:
			_current_row = 0
		elif angle > -3*PI/4 and angle <= -PI/4:
			_current_row = 4
		else:
			_current_row = 2
		flip_h = default_flip_h != (vel.x < -10.0)
	else:
		_animating = false

	if _animating:
		_frame_timer += delta
		if _frame_timer >= 1.0 / FPS:
			_frame_timer -= 1.0 / FPS
			var col := (frame % COLS) + 1
			if col >= COLS:
				col = 0
			frame = _current_row * COLS + col
	else:
		frame = _current_row * COLS
		_frame_timer = 0.0

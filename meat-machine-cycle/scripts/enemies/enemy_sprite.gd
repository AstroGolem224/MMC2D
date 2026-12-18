extends Sprite2D
## Enemy Spritesheet Animation -- 6x7 Grid, 42 Frames

const FPS: float = 8.0
const _FRAME_DUR: float = 1.0 / FPS
const COLS: int = 6
const ROWS: int = 7
const TOTAL_FRAMES: int = 42

@export var default_flip_h: bool = false

var _frame_timer: float = 0.0
var _current_row: int = 0
var _animating: bool = false
var _has_walk_grid: bool = false
var _parent_body: CharacterBody2D = null
var _enemy_parent: EnemyBase = null


func _ready() -> void:
	_has_walk_grid = hframes == COLS and vframes == ROWS
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D
	if p is EnemyBase:
		_enemy_parent = p as EnemyBase
	if not _has_walk_grid or _parent_body == null:
		set_physics_process(false)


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
	if not _has_walk_grid or _parent_body == null:
		return
	var vel := _parent_body.velocity

	if vel.length_squared() > 100.0:
		_animating = true
		var angle := vel.angle()
		if angle > -PI * 0.25 and angle <= PI * 0.25:
			_current_row = 2
		elif angle > PI * 0.25 and angle <= 3.0 * PI * 0.25:
			_current_row = 0
		elif angle > -3.0 * PI * 0.25 and angle <= -PI * 0.25:
			_current_row = 4
		else:
			_current_row = 2
		flip_h = default_flip_h != (vel.x < -10.0)
	else:
		_animating = false

	if _animating:
		_frame_timer += step_dt
		if _frame_timer >= _FRAME_DUR:
			_frame_timer -= _FRAME_DUR
			var col := (frame % COLS) + 1
			if col >= COLS:
				col = 0
			frame = _current_row * COLS + col
	else:
		frame = _current_row * COLS
		_frame_timer = 0.0

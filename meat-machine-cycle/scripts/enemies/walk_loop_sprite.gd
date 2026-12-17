extends Sprite2D
## Generischer 4x4 Walk-Loop-Sprite-Controller (16 Frames, 12 FPS).
##
## Für Gegner mit einem einzelnen Walk-Loop-Spritesheet (keine Richtungs-Rows,
## keine Tod-Animation). default_flip_h = true wenn das Quell-Spritesheet bereits
## nach links zeigt — überschreibt das pauschale flip_h aus enemy_base.gd.
##
## Bodenschatten wird zentral ueber PixelShadow am EnemyBase-Root erzeugt.

const WALK_FPS: float = 12.0
const _FRAME_DUR: float = 1.0 / WALK_FPS
const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16
const _FLIP_THRESHOLD: float = 10.0

@export var default_flip_h: bool = false

var _frame_timer: float = 0.0
var _parent_body: CharacterBody2D = null


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	flip_h = default_flip_h
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D


func _physics_process(delta: float) -> void:
	if _parent_body != null:
		var vx: float = _parent_body.velocity.x
		if absf(vx) > _FLIP_THRESHOLD:
			flip_h = default_flip_h != (vx < 0.0)
	_frame_timer += delta
	if _frame_timer < _FRAME_DUR:
		return
	_frame_timer -= _FRAME_DUR
	frame = (frame + 1) % TOTAL_FRAMES

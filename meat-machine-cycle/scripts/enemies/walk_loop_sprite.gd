extends Sprite2D
## Generischer 4x4 Walk-Loop-Sprite-Controller (16 Frames, 12 FPS).
##
## Für Gegner mit einem einzelnen Walk-Loop-Spritesheet (keine Richtungs-Rows,
## keine Tod-Animation). default_flip_h = true wenn das Quell-Spritesheet bereits
## nach links zeigt — überschreibt das pauschale flip_h aus enemy_base.gd.
##
## Bodenschatten wird zentral ueber PixelShadow am EnemyBase-Root erzeugt.

const WALK_FPS: float = 12.0
const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16
const _FLIP_THRESHOLD: float = 10.0

@export var default_flip_h: bool = false

var _frame_timer: float = 0.0


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	flip_h = default_flip_h


func _physics_process(delta: float) -> void:
	var parent := get_parent()
	if parent is CharacterBody2D:
		var vel: Vector2 = (parent as CharacterBody2D).velocity
		if absf(vel.x) > _FLIP_THRESHOLD:
			flip_h = default_flip_h != (vel.x < 0.0)
	_frame_timer += delta
	var frame_dur: float = 1.0 / WALK_FPS
	if _frame_timer < frame_dur:
		return
	_frame_timer -= frame_dur
	frame = (frame + 1) % TOTAL_FRAMES

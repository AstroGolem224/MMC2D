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
var _enemy_parent: EnemyBase = null
var _shadow: PixelShadow = null
var _shadow_checked: bool = false


func _ready() -> void:
	hframes = COLS
	vframes = ROWS
	frame = 0
	flip_h = default_flip_h
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D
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
	if _parent_body != null:
		var vx: float = _parent_body.velocity.x
		if absf(vx) > _FLIP_THRESHOLD:
			var next_flip := default_flip_h != (vx < 0.0)
			if next_flip != flip_h:
				flip_h = next_flip
				if not _shadow_checked:
					_shadow = _parent_body.get_node_or_null("PixelShadow") as PixelShadow
					_shadow_checked = true
				if _shadow != null:
					_shadow.sync_flip(next_flip)
	_frame_timer += step_dt
	if _frame_timer < _FRAME_DUR:
		return
	_frame_timer -= _FRAME_DUR
	frame = (frame + 1) % TOTAL_FRAMES

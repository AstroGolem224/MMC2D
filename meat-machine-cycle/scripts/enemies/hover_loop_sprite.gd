extends Sprite2D
## Generischer Hover-Loop-Sprite fuer schwebende Gegner mit NxM-Spritesheet.
##
## Cycelt IMMER durch alle Frames (auch im Idle) — passend fuer hovering/pumpende
## Gegner wie den Bit-Siphon, die nie wirklich stillstehen. Im Gegensatz zu
## walk_loop_sprite.gd/office_drone_sprite.gd sind hframes/vframes NICHT hartcodiert,
## sondern werden aus der Szene uebernommen; die Frame-Anzahl ergibt sich aus
## hframes*vframes (oder total_frames, falls das Sheet leere Endzellen hat).
##
## default_flip_h = true wenn das Quell-Sheet bereits nach links zeigt — ueberschreibt
## das pauschale flip_h aus enemy_base.gd. Bodenschatten zentral via PixelShadow.

const _FLIP_THRESHOLD: float = 10.0
const _FLIP_THRESHOLD_SQ: float = _FLIP_THRESHOLD * _FLIP_THRESHOLD

@export var default_flip_h: bool = false
## Abspielgeschwindigkeit des Loops in Frames pro Sekunde.
@export var loop_fps: float = 8.0
## 0 = alle hframes*vframes nutzen; >0 = nur die ersten N Frames (leere Endzellen ueberspringen).
@export var total_frames: int = 0
## true = Animation pausiert bei Stillstand (Walk-Cycle). false = laeuft immer (Hover).
@export var pause_when_idle: bool = false

var _frames: int = 1
var _frame_timer: float = 0.0
var _frame_dur: float = 0.125
var _parent_body: CharacterBody2D = null
var _enemy_parent: EnemyBase = null
var _shadow: PixelShadow = null
var _shadow_checked: bool = false


func _ready() -> void:
	_frames = maxi(total_frames if total_frames > 0 else hframes * vframes, 1)
	_frame_dur = 1.0 / maxf(0.1, loop_fps)
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D
	if p is EnemyBase:
		_enemy_parent = p as EnemyBase
	frame = 0
	flip_h = default_flip_h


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
		var vel: Vector2 = _parent_body.velocity
		if absf(vel.x) > _FLIP_THRESHOLD:
			var next_flip := default_flip_h != (vel.x < 0.0)
			if next_flip != flip_h:
				flip_h = next_flip
				if not _shadow_checked:
					_shadow = _parent_body.get_node_or_null("PixelShadow") as PixelShadow
					_shadow_checked = true
				if _shadow != null:
					_shadow.sync_flip(next_flip)
		if pause_when_idle and vel.length_squared() <= _FLIP_THRESHOLD_SQ:
			_frame_timer = 0.0
			return
	_frame_timer += step_dt
	if _frame_timer < _frame_dur:
		return
	_frame_timer -= _frame_dur
	frame = (frame + 1) % _frames

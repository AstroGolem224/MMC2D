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

@export var default_flip_h: bool = false
## Abspielgeschwindigkeit des Loops in Frames pro Sekunde.
@export var loop_fps: float = 8.0
## 0 = alle hframes*vframes nutzen; >0 = nur die ersten N Frames (leere Endzellen ueberspringen).
@export var total_frames: int = 0
## true = Animation pausiert bei Stillstand (Walk-Cycle). false = laeuft immer (Hover).
@export var pause_when_idle: bool = false

var _frames: int = 1
var _frame_timer: float = 0.0


func _ready() -> void:
	_frames = maxi(total_frames if total_frames > 0 else hframes * vframes, 1)
	frame = 0
	flip_h = default_flip_h


func _physics_process(delta: float) -> void:
	var parent := get_parent()
	if parent is CharacterBody2D:
		var vel: Vector2 = (parent as CharacterBody2D).velocity
		if absf(vel.x) > _FLIP_THRESHOLD:
			flip_h = default_flip_h != (vel.x < 0.0)
		if pause_when_idle and vel.length() <= _FLIP_THRESHOLD:
			_frame_timer = 0.0
			return
	_frame_timer += delta
	var frame_dur: float = 1.0 / loop_fps
	if _frame_timer < frame_dur:
		return
	_frame_timer -= frame_dur
	frame = (frame + 1) % _frames

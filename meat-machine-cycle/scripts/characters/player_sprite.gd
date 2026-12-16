extends Sprite2D
## Charakter Spritesheet Animation — hframes/vframes aus Sprite2D (variabel pro Charakter).
## Row-Mapping per @export konfigurierbar. Klaus 5x4: south=0, east=1, north=2.
## KI-generierte Sheets 5x5 (Ingrid, Dr.Fleisch): south=0, east=3, north=3.

@export var fps: float = 8.0

@export var default_flip_h: bool = false
@export var row_south: int = 0
@export var row_east: int = 3
@export var row_north: int = 5
@export var total_frames: int = 0  ## >0: cycle all frames (non-directional sheet)
## Bug #18 (2026-05-28): manche AI-generierten Sheets haben den Walk-Cycle in
## umgekehrter Frame-Reihenfolge — vorwärts gespielt sieht es aus als läuft
## der Charakter rückwärts. Pro Charakter konfigurierbar.
@export var reverse_walk: bool = false

var _frame_timer: float = 0.0
var _current_row: int = 0
var _current_frame: int = 0
var _animating: bool = false


func _ready() -> void:
	# Bodenschatten wird zentral ueber PixelShadow am CharacterController-Root erzeugt.
	pass


func _process(delta: float) -> void:
	var parent := get_parent()
	if not parent or not parent is CharacterBody2D:
		return
	var body := parent as CharacterBody2D
	var vel := body.velocity

	if vel.length() > 10.0:
		_animating = true
		flip_h = default_flip_h != (vel.x > 10.0)
		if total_frames <= 0:
			var angle := vel.angle()
			if angle > -PI/4 and angle <= PI/4:
				_current_row = row_east
			elif angle > PI/4 and angle <= 3*PI/4:
				_current_row = row_south
			elif angle > -3*PI/4 and angle <= -PI/4:
				_current_row = row_north
			else:
				_current_row = row_east
	else:
		_animating = false

	if total_frames > 0:
		# Non-directional sheet: nur beim Bewegen zyklen, sonst auf Frame 0 stehen
		if _animating:
			_frame_timer += delta
			if _frame_timer >= 1.0 / fps:
				_frame_timer -= 1.0 / fps
				var step: int = -1 if reverse_walk else 1
				_current_frame = (_current_frame + step + total_frames) % total_frames
				frame = _current_frame
		else:
			_current_frame = 0
			frame = 0
			_frame_timer = 0.0
	elif _animating:
		_frame_timer += delta
		if _frame_timer >= 1.0 / fps:
			_frame_timer -= 1.0 / fps
			var col := (frame % hframes) + 1
			if col >= hframes:
				col = 0
			frame = _current_row * hframes + col
	else:
		frame = _current_row * hframes
		_frame_timer = 0.0

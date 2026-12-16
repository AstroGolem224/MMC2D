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
## Wenn true (und total_frames == 0): Spalte 0 = Idle-Pose, Spalten 1..(hframes-1) = Walk-Loop.
@export var has_idle_column: bool = false
## Wenn true (und total_frames == 0): East-Reihe schaut nach RECHTS; flip_h nur bei West-Lauf.
@export var faces_right: bool = false
## Bug #18 (2026-05-28): manche AI-generierten Sheets haben den Walk-Cycle in
## umgekehrter Frame-Reihenfolge — vorwärts gespielt sieht es aus als läuft
## der Charakter rückwärts. Pro Charakter konfigurierbar.
@export var reverse_walk: bool = false

var _frame_timer: float = 0.0
var _current_row: int = 0
var _current_frame: int = 0
var _animating: bool = false
var _walk_col: int = 0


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
		var was_animating := _animating
		_animating = true
		if total_frames <= 0:
			var angle := vel.angle()
			if angle > -PI / 4.0 and angle <= PI / 4.0:
				_current_row = row_east
				flip_h = false if faces_right else (default_flip_h != true)
			elif angle > PI / 4.0 and angle <= 3.0 * PI / 4.0:
				_current_row = row_south
				flip_h = false if faces_right else (default_flip_h != (vel.x > 10.0))
			elif angle > -3.0 * PI / 4.0 and angle <= -PI / 4.0:
				_current_row = row_north
				flip_h = false if faces_right else (default_flip_h != (vel.x > 10.0))
			else:
				_current_row = row_east
				flip_h = true if faces_right else (default_flip_h != false)
			if not was_animating:
				_walk_col = 1 if (has_idle_column and hframes > 1) else 0
				_frame_timer = 0.0
				frame = _current_row * hframes + _walk_col
		else:
			flip_h = default_flip_h != (vel.x > 10.0)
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
		var first_col := 1 if (has_idle_column and hframes > 1) else 0
		var walk_count := maxi(1, hframes - first_col)
		if _walk_col < first_col or _walk_col >= hframes:
			_walk_col = first_col
		_frame_timer += delta
		if _frame_timer >= 1.0 / fps:
			_frame_timer -= 1.0 / fps
			var step_dir: int = -1 if reverse_walk else 1
			var rel := posmod((_walk_col - first_col) + step_dir, walk_count)
			_walk_col = first_col + rel
		frame = _current_row * hframes + _walk_col
	else:
		_walk_col = 0
		frame = _current_row * hframes
		_frame_timer = 0.0

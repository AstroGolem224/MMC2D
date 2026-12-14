extends Sprite2D
## Charakter Spritesheet Animation — hframes/vframes aus Sprite2D (variabel pro Charakter).
## Row-Mapping per @export konfigurierbar. Klaus 5x4: south=0, east=1, north=2.
## KI-generierte Sheets 5x5 (Ingrid, Dr.Fleisch): south=0, east=3, north=3.

@export var fps: float = 8.0
const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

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
var _shadow: Sprite2D = null
## Pro Frame eine standalone ImageTexture — vermeidet Atlas-Bleeding im
## Blur-Shader (Nachbar-Frames leaken bei sampled UV > 1) und erlaubt
## trotzdem animationssynchron zu swappen.
var _shadow_frames: Array[ImageTexture] = []


func _ready() -> void:
	@warning_ignore("integer_division")
	var fw := int(texture.get_width() / hframes)
	@warning_ignore("integer_division")
	var fh := int(texture.get_height() / vframes)
	## Alle Frames als standalone Textures extrahieren — der Shadow kann danach
	## via Array-Index gewechselt werden, ohne dass der Blur-Shader in Nachbar-
	## Atlas-Zellen reinleakt (Root-Cause warum Klaus' Shadow unsichtbar war).
	var total := hframes * vframes
	_shadow_frames.resize(total)
	for i in range(total):
		_shadow_frames[i] = _extract_frame_texture(i, fw, fh)

	var s := Sprite2D.new()
	s.texture = _shadow_frames[frame]
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	## Y-Scale 1.1 → 1.03 ≈ 5px weniger Shadow-Höhe. X-Scale 1.35 → 1.28 (−5% Breite).
	s.scale = Vector2(1.28, 1.03)
	s.position = Vector2(0.0, -fh * 0.05)
	var mat := ShaderMaterial.new()
	mat.shader = _SHADOW_SHADER
	s.material = mat
	s.show_behind_parent = true
	add_child(s)
	_shadow = s


## Extrahiert Frame-Nummer `idx` aus dem hframes/vframes-Spritesheet als
## eigenständige ImageTexture. Saubere UV 0-1 über genau diesen Frame,
## kein Atlas-Bleeding beim Shader-Sampling.
func _extract_frame_texture(idx: int, fw: int, fh: int) -> ImageTexture:
	var atlas_img := texture.get_image()
	var col := idx % hframes
	@warning_ignore("integer_division")
	var row := idx / hframes
	var frame_img := Image.create(fw, fh, false, atlas_img.get_format())
	frame_img.blit_rect(atlas_img, Rect2i(col * fw, row * fh, fw, fh), Vector2i(0, 0))
	return ImageTexture.create_from_image(frame_img)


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

	if _shadow:
		_shadow.flip_h = flip_h
		## Shadow-Textur an Parent-Frame anpassen — animiert mit, aber jede
		## Frame ist eine eigenständige Textur (kein Atlas-Bleeding → kein
		## "Flicker durch leere Samples"-Artefakt wie zuvor).
		if frame >= 0 and frame < _shadow_frames.size():
			_shadow.texture = _shadow_frames[frame]

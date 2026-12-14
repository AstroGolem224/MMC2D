extends Sprite2D
## Enemy Spritesheet Animation -- 6x7 Grid, 42 Frames

const FPS: float = 8.0
const COLS: int = 6
const ROWS: int = 7
const TOTAL_FRAMES: int = 42
const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

## GPU-03: Ein geteiltes ShaderMaterial pro (hframes, vframes)-Kombination statt
## pro Instanz — gleiche Material-RID erlaubt 2D-Batching bei dichten Wellen.
static var _shadow_materials: Dictionary = {}

@export var default_flip_h: bool = false

var _frame_timer: float = 0.0
var _current_row: int = 0
var _animating: bool = false
var _shadow: Sprite2D = null
var _has_walk_grid: bool = false


func _ready() -> void:
	_has_walk_grid = hframes == COLS and vframes == ROWS
	var frame_h := float(texture.get_height()) / float(vframes)
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.vframes = vframes
	## Initial die Parent-Frame übernehmen — garantiert nicht-leere Silhouette.
	s.frame = frame
	## Y-Scale 1.1 → 1.03 ≈ 5px weniger Shadow-Höhe. X-Scale 1.35 → 1.28 (−5% Breite).
	s.scale = Vector2(1.28, 1.03)
	s.position = Vector2(0.0, -frame_h * 0.05)
	s.material = _get_shadow_material(hframes, vframes)
	s.show_behind_parent = true
	add_child(s)
	_shadow = s


## Cache-Lookup analog _get_frosted_material() (upgrade_selection_controller.gd).
## frame_uv ist der einzige variierende Shader-Parameter und haengt nur von
## (hframes, vframes) ab — das Material ist damit pro Grid-Layout wiederverwendbar.
static func _get_shadow_material(h: int, v: int) -> ShaderMaterial:
	var key := Vector2i(h, v)
	var mat: ShaderMaterial = _shadow_materials.get(key)
	if mat == null:
		mat = ShaderMaterial.new()
		mat.shader = _SHADOW_SHADER
		mat.set_shader_parameter("frame_uv", Vector2(1.0 / float(maxi(h, 1)), 1.0 / float(maxi(v, 1))))
		_shadow_materials[key] = mat
	return mat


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

	if _shadow:
		_shadow.flip_h = flip_h
		## Shadow folgt der Richtungs-Zeile (erste Spalte), NICHT der
		## Walk-Cycle-Spalte — stabile Silhouette pro Direction, kein Flicker.
		_shadow.frame = _current_row * COLS

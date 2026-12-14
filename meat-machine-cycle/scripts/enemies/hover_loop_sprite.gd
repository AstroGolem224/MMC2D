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
## das pauschale flip_h aus enemy_base.gd. Shadow via shadow_blur.gdshader, analog
## walk_loop_sprite.gd.

const _FLIP_THRESHOLD: float = 10.0
const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

## GPU-03: Ein geteiltes ShaderMaterial pro (hframes, vframes)-Kombination statt
## pro Instanz — gleiche Material-RID erlaubt 2D-Batching bei dichten Wellen.
static var _shadow_materials: Dictionary = {}

@export var default_flip_h: bool = false
## Abspielgeschwindigkeit des Loops in Frames pro Sekunde.
@export var loop_fps: float = 8.0
## 0 = alle hframes*vframes nutzen; >0 = nur die ersten N Frames (leere Endzellen ueberspringen).
@export var total_frames: int = 0
## true = Animation pausiert bei Stillstand (Walk-Cycle). false = laeuft immer (Hover).
@export var pause_when_idle: bool = false

var _frames: int = 1
var _frame_timer: float = 0.0
var _shadow: Sprite2D = null


func _ready() -> void:
	_frames = maxi(total_frames if total_frames > 0 else hframes * vframes, 1)
	frame = 0
	flip_h = default_flip_h
	_setup_shadow()


func _setup_shadow() -> void:
	if not texture:
		return
	var frame_h := float(texture.get_height()) / float(maxi(vframes, 1))
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.vframes = vframes
	s.frame = frame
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
	if _shadow:
		_shadow.frame = frame
		_shadow.flip_h = flip_h

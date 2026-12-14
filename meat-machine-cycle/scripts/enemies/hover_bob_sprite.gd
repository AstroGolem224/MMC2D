extends Sprite2D
## Pseudo-Animation für statische, schwebende Gegner-Sprites (Single-Frame).
##
## Kein echtes Spritesheet — der Gegner bobbt vertikal per Sinus, um Schweben zu
## faken. default_flip_h = true wenn das Quell-PNG bereits nach links zeigt;
## überschreibt das pauschale flip_h aus enemy_base.gd.
##
## Der Schatten bleibt am Boden (bobbt NICHT mit), das verkauft das Schweben.
## Shadow wird über shadow_blur.gdshader gerendert — analog zu walk_loop_sprite.gd.

const _FLIP_THRESHOLD: float = 10.0
const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

## GPU-03: Ein geteiltes ShaderMaterial pro (hframes, vframes)-Kombination statt
## pro Instanz — gleiche Material-RID erlaubt 2D-Batching bei dichten Wellen.
static var _shadow_materials: Dictionary = {}

## Vertikale Bob-Amplitude in lokalen Sprite-Pixeln (vor scale).
@export var bob_amplitude: float = 14.0
## Bob-Geschwindigkeit in Radiant pro Sekunde.
@export var bob_speed: float = 3.2
@export var default_flip_h: bool = false

var _t: float = 0.0
var _base_y: float = 0.0
var _shadow: Sprite2D = null
var _shadow_base_y: float = 0.0


func _ready() -> void:
	flip_h = default_flip_h
	_base_y = position.y
	_setup_shadow()


func _setup_shadow() -> void:
	if not texture:
		return
	var s := Sprite2D.new()
	s.texture = texture
	s.hframes = hframes
	s.vframes = vframes
	s.frame = frame
	s.scale = Vector2(1.28, 1.03)
	_shadow_base_y = -float(texture.get_height()) * 0.05
	s.position = Vector2(0.0, _shadow_base_y)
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
	_t += delta
	var bob: float = sin(_t * bob_speed) * bob_amplitude
	position.y = _base_y + bob
	if _shadow:
		# Schatten gegen-versetzen, damit er am Boden bleibt während der Bot schwebt.
		_shadow.position.y = _shadow_base_y - bob
		_shadow.flip_h = flip_h

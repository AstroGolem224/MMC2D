class_name HrManager
extends TribunalMember
## HR-Tribunal: HR Manager — der Jaeger. Healt verbuendete Tribunal-Mitglieder.
## Optik (GDD): Sprite um Faktor 1.4 groesser als die anderen Mitglieder, Kanten flimmern
## permanent ueber einen unruhigen Glitch-Noise-Shader.

const _GLITCH_SHADER := preload("res://assets/shaders/enemy_glitch.gdshader")
const _SPRITE_SCALE_MULT: float = 1.4


func _ready() -> void:
	super._ready()
	var spr := get_node_or_null("Sprite")
	if spr and spr is Node2D:
		(spr as Node2D).scale *= _SPRITE_SCALE_MULT
	if spr and spr is CanvasItem:
		var mat := ShaderMaterial.new()
		mat.shader = _GLITCH_SHADER
		(spr as CanvasItem).material = mat

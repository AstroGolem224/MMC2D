class_name HrManager
extends TribunalMember
## HR-Tribunal: HR Manager — der Jaeger. Healt verbuendete Tribunal-Mitglieder.
## Optik (GDD): Sprite um Faktor 1.4 groesser als die anderen Mitglieder, Kanten flimmern
## permanent ueber einen unruhigen Glitch-Noise-Shader.

const _GLITCH_MAT := preload("res://assets/shaders/enemy_glitch_mat.tres")
const _SPRITE_SCALE_MULT: float = 1.4


func _ready() -> void:
	super._ready()
	var spr := get_node_or_null("Sprite")
	if spr and spr is Node2D:
		(spr as Node2D).scale *= _SPRITE_SCALE_MULT
	if spr and spr is CanvasItem:
		var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
		_GLITCH_MAT.set_shader_parameter("glitch_rate", 0.0 if reduced else 1.0)
		_GLITCH_MAT.set_shader_parameter("ca_base", 0.0 if reduced else 0.003)
		(spr as CanvasItem).material = _GLITCH_MAT

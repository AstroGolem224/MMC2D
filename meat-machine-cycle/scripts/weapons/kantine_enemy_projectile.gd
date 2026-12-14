extends Projectile
## Kantine-Feind-Projektil: rotiert gleichmäßig durch alle 5 Kantine-Texturen.

const _TEXTURES: Array[Texture2D] = [
	preload("res://assets/weapons/meat_projectile.png"),
	preload("res://assets/weapons/unhealthy_meat_projectile.png"),
	preload("res://assets/weapons/wpn_proj_slime_disc.png"),
	preload("res://assets/weapons/wpn_proj_virus.png"),
	preload("res://assets/weapons/wpn_proj_toast_fire.png"),
]
static var _tex_index: int = 0


func _ready() -> void:
	var spr := get_node_or_null("Sprite") as Sprite2D
	if spr:
		spr.texture = _TEXTURES[_tex_index % _TEXTURES.size()]
		_tex_index += 1
	super._ready()

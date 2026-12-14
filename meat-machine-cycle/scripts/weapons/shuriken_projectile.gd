class_name ShurikenProjectile
extends Projectile
## Papier-Shuriken — rotierendes PNG-Sprite.

const _TEX := preload("res://assets/weapons/sliced_projectiles/p1_buero/wpn_proj_shuriken.png")

func _ready() -> void:
	super._ready()
	var tex := _TEX
	if tex:
		var spr := Sprite2D.new()
		spr.texture = tex
		var target_size := 21.5
		spr.scale = Vector2.ONE * (target_size / maxf(float(tex.get_width()), float(tex.get_height())))
		add_child(spr)


func _process(delta: float) -> void:
	rotation += 8.0 * delta

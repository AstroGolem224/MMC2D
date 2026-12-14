class_name CoffeeProjectile
extends Projectile

const _BURNING_DATA := preload("res://resources/status_effects/burning_data.tres")


func _ready() -> void:
	super()
	knockback_force = 25.0
	var burning := _BURNING_DATA.duplicate() as StatusEffectData
	set_status(burning, 1.0)

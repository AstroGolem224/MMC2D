class_name CoffeeProjectile
extends Projectile

const _BURNING_DATA := preload("res://resources/status_effects/burning_data.tres")
static var _burning_template: StatusEffectData = null


func _ready() -> void:
	super()
	knockback_force = 25.0
	if _burning_template == null:
		_burning_template = _BURNING_DATA.duplicate() as StatusEffectData
	set_status(_burning_template, 1.0)

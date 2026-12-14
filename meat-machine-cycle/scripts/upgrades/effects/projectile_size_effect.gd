class_name ProjectileSizeEffect
extends UpgradeEffectBase

const SIZE_PER_STACK: float = 0.25

func _on_effect_applied() -> void:
	owner_stats.projectile_size_scale += SIZE_PER_STACK

func _on_stack_added() -> void:
	owner_stats.projectile_size_scale += SIZE_PER_STACK

class_name ProjectileSizeEffect
extends UpgradeEffectBase

const SIZE_PER_STACK: float = 0.25

var _applied_stacks: int = 0


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.projectile_size_scale += SIZE_PER_STACK
		_applied_stacks += 1


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.projectile_size_scale += SIZE_PER_STACK
		_applied_stacks += 1


func cleanup() -> void:
	if owner_stats and _applied_stacks > 0:
		owner_stats.projectile_size_scale = maxf(0.1, owner_stats.projectile_size_scale - SIZE_PER_STACK * float(_applied_stacks))
	_applied_stacks = 0

class_name MultishotEffect
extends UpgradeEffectBase

var _applied_stacks: int = 0


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.projectile_count += 1
		_applied_stacks += 1


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.projectile_count += 1
		_applied_stacks += 1


func cleanup() -> void:
	if owner_stats and _applied_stacks > 0:
		owner_stats.projectile_count = maxi(1, owner_stats.projectile_count - _applied_stacks)
	_applied_stacks = 0

class_name SplitEffect
extends UpgradeEffectBase

var _applied_stacks: int = 0


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.projectile_split += 1
		_applied_stacks += 1


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.projectile_split += 1
		_applied_stacks += 1


func cleanup() -> void:
	if owner_stats and _applied_stacks > 0:
		owner_stats.projectile_split = maxi(0, owner_stats.projectile_split - _applied_stacks)
	_applied_stacks = 0

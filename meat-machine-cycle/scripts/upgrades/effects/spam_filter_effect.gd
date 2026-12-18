class_name SpamFilterEffect
extends UpgradeEffectBase


const DODGE_PER_STACK: float = 0.20

var _applied_stacks: int = 0


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.dodge_chance += DODGE_PER_STACK
		_applied_stacks += 1


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.dodge_chance += DODGE_PER_STACK
		_applied_stacks += 1


func cleanup() -> void:
	if owner_stats and _applied_stacks > 0:
		owner_stats.dodge_chance = maxf(0.0, owner_stats.dodge_chance - DODGE_PER_STACK * float(_applied_stacks))
	_applied_stacks = 0

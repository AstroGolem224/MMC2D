class_name PierceEffect
extends UpgradeEffectBase

func _on_effect_applied() -> void:
	owner_stats.projectile_pierce += 1

func _on_stack_added() -> void:
	owner_stats.projectile_pierce += 1

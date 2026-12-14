class_name MultishotEffect
extends UpgradeEffectBase

func _on_effect_applied() -> void:
	owner_stats.projectile_count += 1

func _on_stack_added() -> void:
	owner_stats.projectile_count += 1

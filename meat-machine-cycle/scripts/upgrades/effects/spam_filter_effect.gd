class_name SpamFilterEffect
extends UpgradeEffectBase


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.dodge_chance += 0.20


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.dodge_chance += 0.20

class_name KoffeinImplantatEffect
extends UpgradeEffectBase
## Koffein-Implantat: +10% Move Speed, aber -10 Grad Accuracy-Malus (zitternde Hand).


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.accuracy_malus_deg += 10.0


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.accuracy_malus_deg += 10.0

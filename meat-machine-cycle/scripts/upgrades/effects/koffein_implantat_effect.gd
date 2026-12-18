class_name KoffeinImplantatEffect
extends UpgradeEffectBase
## Koffein-Implantat: +10% Move Speed, aber -10 Grad Accuracy-Malus (zitternde Hand).


const ACCURACY_MALUS_PER_STACK: float = 10.0

var _applied_stacks: int = 0


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.accuracy_malus_deg += ACCURACY_MALUS_PER_STACK
		_applied_stacks += 1


func _on_stack_added() -> void:
	if owner_stats:
		owner_stats.accuracy_malus_deg += ACCURACY_MALUS_PER_STACK
		_applied_stacks += 1


func cleanup() -> void:
	if owner_stats and _applied_stacks > 0:
		owner_stats.accuracy_malus_deg = maxf(0.0, owner_stats.accuracy_malus_deg - ACCURACY_MALUS_PER_STACK * float(_applied_stacks))
	_applied_stacks = 0

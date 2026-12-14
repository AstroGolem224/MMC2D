class_name GlassCannonChipEffect
extends UpgradeEffectBase

## Glass Cannon Chip (CURSED/GLITCH)
## +100% Schaden — Max HP halbiert.
## HP-Halbierung wird beim Cleanup wiederhergestellt.

var _hp_removed: float = 0.0


func _on_effect_applied() -> void:
	if not owner_stats:
		return
	var cut := owner_stats.max_hp * 0.5
	_hp_removed += cut
	owner_stats.max_hp -= cut
	owner_stats.current_hp = minf(owner_stats.current_hp, owner_stats.max_hp)


func cleanup() -> void:
	if owner_stats and _hp_removed > 0.0:
		owner_stats.max_hp += _hp_removed
	_hp_removed = 0.0

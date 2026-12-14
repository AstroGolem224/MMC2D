class_name DiscountPanzerungEffect
extends UpgradeEffectBase

## Discount-Panzerung: 5% Chance dass der Armor-Bonus bei einem Treffer fuer 3s "abfaellt".
## Passend zur Beschreibung: "+10% Armor, aber 5% Chance dass sie abfaellt."
## Armor-Bonus wird temporaer entfernt und nach RESTORE_DELAY wiederhergestellt.

const FALL_CHANCE: float = 0.05
const RESTORE_DELAY: float = 3.0
## 10.0 * 0.5 = 5.0 — entspricht der Formel in upgrade_manager._apply_upgrade()
const ARMOR_PER_STACK: float = 5.0

var _fallen_off: bool = false
var _armor_removed: float = 0.0


func on_player_damaged(_damage: float, _source: Node) -> void:
	if _fallen_off or not owner_stats or not player_node:
		return
	if randf() >= FALL_CHANCE:
		return
	_trigger_fall_off()


func _trigger_fall_off() -> void:
	_fallen_off = true
	_armor_removed = ARMOR_PER_STACK * float(stack_count)
	owner_stats.armor -= _armor_removed
	player_node.get_tree().create_timer(RESTORE_DELAY).timeout.connect(_restore_armor)


func _restore_armor() -> void:
	if not is_instance_valid(self):
		return
	if owner_stats:
		owner_stats.armor += _armor_removed
	_fallen_off = false
	_armor_removed = 0.0


func cleanup() -> void:
	if _fallen_off and owner_stats:
		owner_stats.armor += _armor_removed
	_fallen_off = false
	_armor_removed = 0.0

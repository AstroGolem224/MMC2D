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
var _restore_timer: Timer = null


func on_player_damaged(_damage: float, _source: Node) -> void:
	if _fallen_off or not owner_stats or not is_instance_valid(player_node) or not player_node.is_inside_tree():
		return
	if randf() >= FALL_CHANCE:
		return
	_trigger_fall_off()


func _trigger_fall_off() -> void:
	if not is_instance_valid(player_node) or not player_node.is_inside_tree():
		return
	_fallen_off = true
	_armor_removed = ARMOR_PER_STACK * float(stack_count)
	owner_stats.armor -= _armor_removed
	if not is_instance_valid(_restore_timer):
		_restore_timer = Timer.new()
		_restore_timer.name = "DiscountPanzerungTimer"
		_restore_timer.one_shot = true
		_restore_timer.timeout.connect(_restore_armor)
		player_node.add_child(_restore_timer)
	_restore_timer.start(RESTORE_DELAY)


func _restore_armor() -> void:
	if not _fallen_off:
		return
	if owner_stats:
		owner_stats.armor += _armor_removed
	_fallen_off = false
	_armor_removed = 0.0


func cleanup() -> void:
	if is_instance_valid(_restore_timer):
		_restore_timer.stop()
		if _restore_timer.timeout.is_connected(_restore_armor):
			_restore_timer.timeout.disconnect(_restore_armor)
		_restore_timer.queue_free()
	_restore_timer = null
	if _fallen_off and owner_stats:
		owner_stats.armor += _armor_removed
	_fallen_off = false
	_armor_removed = 0.0

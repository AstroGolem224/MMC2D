class_name UniqueUnpaidOvertime
extends UpgradeEffectBase
## Unpaid Overtime (UNIQUE, Kosta-exklusiv): +10% Speed alle 10s im Kampfraum (max +100%).
## Reset bei Raumwechsel (room_cleared-Event).
##
## Implementierung: SceneTree-Timer via player_node.get_tree().create_timer().
## Stacks werden als _speed_stacks int gezaehlt. Max 10 Stacks (= +100%).

const INTERVAL: float = 10.0
const SPEED_BONUS_PER_STACK: float = 0.10
const MAX_STACKS: int = 10

var _speed_stacks: int = 0
var _overtime_timer: Timer = null
var _connected: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.room_cleared.connect(_on_room_cleared)
		_connected = true
	_start_timer()


func _on_stack_added() -> void:
	pass


func _start_timer() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _speed_stacks >= MAX_STACKS:
		return
	if not is_instance_valid(player_node) or not player_node.is_inside_tree():
		return
	if not is_instance_valid(_overtime_timer):
		_overtime_timer = Timer.new()
		_overtime_timer.name = "UnpaidOvertimeTimer"
		_overtime_timer.wait_time = INTERVAL
		_overtime_timer.one_shot = false
		_overtime_timer.timeout.connect(_on_overtime_tick)
		player_node.add_child(_overtime_timer)
	_overtime_timer.start(INTERVAL)


func _on_overtime_tick() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player_node) or not owner_stats:
		cleanup()
		return
	_add_speed_stack()


func _add_speed_stack() -> void:
	if _speed_stacks >= MAX_STACKS:
		if is_instance_valid(_overtime_timer):
			_overtime_timer.stop()
		return
	if not owner_stats:
		return
	_speed_stacks += 1
	owner_stats.move_speed *= (1.0 + SPEED_BONUS_PER_STACK)
	if _speed_stacks >= MAX_STACKS and is_instance_valid(_overtime_timer):
		_overtime_timer.stop()


func _on_room_cleared() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not owner_stats:
		return
	if _speed_stacks > 0:
		var total_factor: float = pow(1.0 + SPEED_BONUS_PER_STACK, _speed_stacks)
		owner_stats.move_speed /= total_factor
		_speed_stacks = 0
	_start_timer()


func cleanup() -> void:
	if is_instance_valid(_overtime_timer):
		_overtime_timer.stop()
		if _overtime_timer.timeout.is_connected(_on_overtime_tick):
			_overtime_timer.timeout.disconnect(_on_overtime_tick)
		_overtime_timer.queue_free()
	_overtime_timer = null
	if owner_stats and _speed_stacks > 0:
		var total_factor: float = pow(1.0 + SPEED_BONUS_PER_STACK, _speed_stacks)
		owner_stats.move_speed /= total_factor
	_speed_stacks = 0
	if EventBus and _connected and EventBus.room_cleared.is_connected(_on_room_cleared):
		EventBus.room_cleared.disconnect(_on_room_cleared)
	_connected = false

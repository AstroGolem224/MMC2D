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
## Epoch-Token: invalidiert pendende await-Timer beim Reset (room_cleared/cleanup),
## sonst ketten sich pro Raum-Clear zusaetzliche parallele Timer-Schleifen fort.
var _timer_epoch: int = 0
var _timer_active: bool = false
var _connected: bool = false


func _on_effect_applied() -> void:
	if EventBus and not _connected:
		EventBus.room_cleared.connect(_on_room_cleared)
		_connected = true
	_start_timer()


func _on_stack_added() -> void:
	pass


func _start_timer() -> void:
	if _timer_active or _speed_stacks >= MAX_STACKS:
		return
	if not player_node or not is_instance_valid(player_node):
		return
	_timer_active = true
	var epoch := _timer_epoch
	await player_node.get_tree().create_timer(INTERVAL).timeout
	if epoch != _timer_epoch:
		return  # Reset waehrend des await — diese Timer-Kette ist veraltet
	_timer_active = false
	if not is_instance_valid(player_node):
		return
	_add_speed_stack()


func _add_speed_stack() -> void:
	if _speed_stacks >= MAX_STACKS:
		return
	if not owner_stats:
		return
	_speed_stacks += 1
	owner_stats.move_speed *= (1.0 + SPEED_BONUS_PER_STACK)
	if _speed_stacks < MAX_STACKS:
		_start_timer()


func _on_room_cleared() -> void:
	if not owner_stats or _speed_stacks == 0:
		return
	# Remove accumulated stacks
	var total_factor: float = pow(1.0 + SPEED_BONUS_PER_STACK, _speed_stacks)
	owner_stats.move_speed /= total_factor
	_speed_stacks = 0
	# Pendende Timer-Kette invalidieren, dann genau EINE neue starten
	_timer_epoch += 1
	_timer_active = false
	_start_timer()


func cleanup() -> void:
	if owner_stats and _speed_stacks > 0:
		var total_factor: float = pow(1.0 + SPEED_BONUS_PER_STACK, _speed_stacks)
		owner_stats.move_speed /= total_factor
	_speed_stacks = 0
	_timer_epoch += 1
	_timer_active = false
	if EventBus and _connected and EventBus.room_cleared.is_connected(_on_room_cleared):
		EventBus.room_cleared.disconnect(_on_room_cleared)
	_connected = false

## Base class für alle Upgrade Special Effects
## Jeder Effect erbt von dieser Klasse und implementiert spezielle Callbacks
## Usage: effect_script in UpgradeData zeigt auf konkreten Effect (z.B. BiohazardSpitterEffect)
class_name UpgradeEffectBase
extends RefCounted

## Reference zu dem Upgrade das diesen Effect erzeugt hat
var upgrade_data: UpgradeData
## Reference zu den Player Stats für Modifikationen
var owner_stats: CharacterStats
## Reference zum UpgradeManager für komplexere Operations
var upgrade_manager: UpgradeManager
## Reference zum Player Node für position, signals, etc.
var player_node: Node2D

## Anzahl der aktiven Stacks dieses Effects
var stack_count: int = 1

## Called einmalig wenn Effect aktiviert wird (upgrade collected)
func setup(upgrade: UpgradeData, stats: CharacterStats, manager: UpgradeManager, player: Node2D) -> void:
	upgrade_data = upgrade
	owner_stats = stats
	upgrade_manager = manager
	player_node = player
	_on_effect_applied()

## Called when effect stacks (same upgrade collected multiple times)
func add_stack() -> void:
	stack_count += 1
	_on_stack_added()

## Override in derived classes for custom behavior
func _on_effect_applied() -> void:
	pass

func _on_stack_added() -> void:
	pass

## Event Callbacks - Override in derived classes wenn needed
func on_player_hit(_damage: float, _position: Vector2) -> void:
	pass

func on_enemy_killed(_enemy: Node, _enemy_position: Vector2) -> void:
	pass

func on_player_damaged(_damage: float, _source: Node) -> void:
	pass

func on_projectile_fired(_projectile: Node) -> void:
	pass

func modify_enemy_damage(_context: Dictionary) -> void:
	pass

func on_room_cleared() -> void:
	pass

func on_room_entered() -> void:
	pass

## Helper für häufige Operations
func heal_player(amount: float) -> float:
	if not is_finite(amount) or amount <= 0.0:
		return 0.0
	if is_instance_valid(player_node):
		if player_node.has_method("heal"):
			player_node.heal(amount)
			return amount
		var hc := player_node.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			var healed := hc.heal(amount)
			if owner_stats:
				owner_stats.current_hp = int(hc.current_hp)
			return healed
		return 0.0
	elif typeof(player_node) == TYPE_NIL and owner_stats:
		return owner_stats.heal(amount)
	return 0.0

func get_player_position() -> Vector2:
	if is_instance_valid(player_node):
		return player_node.global_position
	return Vector2.ZERO

## Called wenn Effect entfernt werden soll (z.B. bei room reset für per-room effects)
func cleanup() -> void:
	pass
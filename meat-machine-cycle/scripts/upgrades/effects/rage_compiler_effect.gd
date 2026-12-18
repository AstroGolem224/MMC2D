class_name RageCompilerEffect
extends UpgradeEffectBase

const PER_KILL_BONUS: float = 0.03
const MAX_KILL_STACKS: int = 10

var _accumulated_bonus: float = 0.0
var _kills: int = 0


func on_enemy_killed(_enemy: Node, _enemy_position: Vector2) -> void:
	if _kills >= MAX_KILL_STACKS:
		return
	_kills += 1
	var bonus: float = PER_KILL_BONUS * stack_count
	_accumulated_bonus += bonus
	if owner_stats:
		owner_stats.damage_multiplier += bonus


func _on_stack_added() -> void:
	if _kills > 0 and owner_stats:
		var extra: float = float(_kills) * PER_KILL_BONUS
		_accumulated_bonus += extra
		owner_stats.damage_multiplier += extra


func on_room_entered() -> void:
	if owner_stats and _accumulated_bonus > 0.0:
		owner_stats.damage_multiplier -= _accumulated_bonus
	_accumulated_bonus = 0.0
	_kills = 0


func cleanup() -> void:
	on_room_entered()

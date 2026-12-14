class_name YoloProtocolEffect
extends UpgradeEffectBase

## YOLO Protocol (CURSED/GLITCH)
## 3× Schaden auf den ersten Treffer pro Gegner (via Bonus-Schaden nach dem ersten Hit).
## Drittelt die empfangene Heilung aus ALLEN Quellen — setzt CharacterStats.healing_multiplier = 1/3.
## First-Hit-Set wird bei Raumwechsel geleert.

const BONUS_MULTIPLIER: float = 2.0  # Aufschlag: +200% = insgesamt 3×
const DETECT_RADIUS: float = 72.0    # px, zum Zuordnen welcher Gegner getroffen wurde
const HEAL_FACTOR: float = 1.0 / 3.0 # Heilung wird gedrittelt

var _first_hit_done: Dictionary = {}  # instance_id -> true


func _on_effect_applied() -> void:
	if owner_stats:
		owner_stats.healing_multiplier = HEAL_FACTOR


func on_player_hit(damage: float, hit_position: Vector2) -> void:
	var enemy := _find_nearest_unhit_enemy(hit_position)
	if not enemy:
		return
	var eid := enemy.get_instance_id()
	if _first_hit_done.has(eid):
		return
	_first_hit_done[eid] = true
	if enemy.has_method("take_damage"):
		enemy.take_damage(damage * BONUS_MULTIPLIER * stack_count, player_node)


func on_room_entered() -> void:
	_first_hit_done.clear()


func cleanup() -> void:
	if owner_stats:
		owner_stats.healing_multiplier = 1.0
	_first_hit_done.clear()


func _find_nearest_unhit_enemy(pos: Vector2) -> Node:
	var best: Node = null
	var best_dist := DETECT_RADIUS
	for enemy in EnemyQueryCache.get_enemies():
		if not is_instance_valid(enemy):
			continue
		if _first_hit_done.has(enemy.get_instance_id()):
			continue
		var d: float = (enemy as Node2D).global_position.distance_to(pos)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best

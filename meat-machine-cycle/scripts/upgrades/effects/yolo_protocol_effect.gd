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
var _applying_bonus: bool = false
var _applied: bool = false


func _on_effect_applied() -> void:
	if owner_stats and not _applied:
		owner_stats.healing_multiplier *= HEAL_FACTOR
		_applied = true


func on_player_hit(damage: float, hit_position: Vector2) -> void:
	if _applying_bonus or not is_finite(damage) or damage <= 0.0:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	var enemy := _find_nearest_unhit_enemy(hit_position)
	if not enemy:
		return
	var eid := enemy.get_instance_id()
	if _first_hit_done.has(eid):
		return
	if _first_hit_done.size() >= 128:
		_prune_freed_ids()
	_first_hit_done[eid] = true
	var bonus_dmg := damage * BONUS_MULTIPLIER * float(maxi(1, stack_count))
	var src: Node = player_node if is_instance_valid(player_node) else null
	_applying_bonus = true
	if enemy.has_method("take_damage"):
		enemy.take_damage(bonus_dmg, src)
	else:
		var hb = enemy.get("hurtbox")
		if not is_instance_valid(hb):
			hb = enemy.get_node_or_null("Hurtbox")
		if is_instance_valid(hb) and hb.has_method("receive_hit"):
			var hit_dir := Vector2.RIGHT
			if src is Node2D and enemy is Node2D:
				hit_dir = (src as Node2D).global_position.direction_to((enemy as Node2D).global_position)
			hb.receive_hit(bonus_dmg, 0.0, hit_dir, src, false)
		else:
			var hc = enemy.get("health_component")
			if not is_instance_valid(hc):
				hc = enemy.get_node_or_null("HealthComponent")
			if is_instance_valid(hc) and hc.has_method("take_damage"):
				hc.take_damage(bonus_dmg, src)
	_applying_bonus = false


func on_room_entered() -> void:
	_first_hit_done.clear()


func cleanup() -> void:
	if owner_stats and _applied:
		owner_stats.healing_multiplier /= HEAL_FACTOR
	_applied = false
	_first_hit_done.clear()
	_applying_bonus = false


func _find_nearest_unhit_enemy(pos: Vector2) -> Node:
	var best: Node = null
	var best_dist := DETECT_RADIUS
	for enemy in EnemyQueryCache.get_enemies():
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var hc = enemy.get("health_component")
		if not is_instance_valid(hc):
			hc = enemy.get_node_or_null("HealthComponent")
		if is_instance_valid(hc) and bool(hc.get("is_dead")):
			continue
		if _first_hit_done.has(enemy.get_instance_id()):
			continue
		var d: float = (enemy as Node2D).global_position.distance_to(pos)
		if d < best_dist:
			best_dist = d
			best = enemy
	return best


func _prune_freed_ids() -> void:
	var stale: Array = []
	for eid in _first_hit_done.keys():
		if not is_instance_valid(instance_from_id(int(eid))):
			stale.append(eid)
	for eid in stale:
		_first_hit_done.erase(eid)

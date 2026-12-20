class_name Glitch404Effect
extends UpgradeEffectBase

## 404 Not Found — Jeder 4. Treffer: 50% MISS, 50% Jackpot mit 4x Schaden.

const TRIGGER_EVERY: int = 4
const MISS_DAMAGE: float = 0.0
const JACKPOT_DAMAGE_MULTIPLIER: float = 4.0
const ROLL_THRESHOLD: float = 0.5
const IMPACT_MICRO_STUN_MS: int = 45
const IMPACT_KNOCKBACK_FORCE: float = 140.0
const JACKPOT_TEXT_SCALE: float = 2.0
const MISS_TEXT: String = "MISS"
const JACKPOT_COLOR: Color = Color(1.0, 0.78, 0.16, 1.0)
const MISS_COLOR: Color = Color(0.55, 0.58, 0.62, 0.92)

var _hit_counter: int = 0


func modify_enemy_damage(context: Dictionary) -> void:
	var raw_enemy: Variant = context.get("enemy")
	if not is_instance_valid(raw_enemy) or not (raw_enemy is Node2D):
		return
	var enemy := raw_enemy as Node2D
	var raw_dmg: float = float(context.get("damage", 0.0))
	if not is_finite(raw_dmg):
		return
	var original_damage := maxf(0.0, raw_dmg)
	if original_damage <= 0.0:
		return
	_hit_counter += 1
	if _hit_counter < TRIGGER_EVERY:
		return
	_hit_counter = 0
	context["suppress_default_damage_number"] = true
	var hit_position: Vector2 = context.get("position", enemy.global_position)
	if randf() < ROLL_THRESHOLD:
		context["damage"] = MISS_DAMAGE
		_play_miss_feedback(hit_position)
	else:
		context["damage"] = original_damage * JACKPOT_DAMAGE_MULTIPLIER
		if stack_count > 1:
			context["damage"] = float(context["damage"]) * (1.0 + 0.25 * float(stack_count - 1))
		_play_jackpot_feedback(enemy, hit_position, float(context["damage"]), context.get("source"))


func _play_jackpot_feedback(enemy: Node2D, hit_position: Vector2, damage: float, source: Variant = null) -> void:
	_play_impact_punch(enemy, hit_position, source)
	_spawn_feedback_text(str(roundi(damage)), hit_position, JACKPOT_COLOR, JACKPOT_TEXT_SCALE, false)


func _play_miss_feedback(hit_position: Vector2) -> void:
	_spawn_feedback_text(MISS_TEXT, hit_position, MISS_COLOR, 1.0, true)


func _spawn_feedback_text(text: String, hit_position: Vector2, color: Color,
		target_scale: float, glitch_jitter: bool) -> void:
	var tree := player_node.get_tree() if is_instance_valid(player_node) and player_node.is_inside_tree() else null
	if not tree or not is_instance_valid(tree.current_scene):
		return
	DamageNumber.spawn_custom(
		tree.current_scene,
		hit_position,
		text,
		color,
		target_scale,
		glitch_jitter
	)


func _play_impact_punch(enemy: Node2D, hit_position: Vector2, source: Variant = null) -> void:
	var kb_dir := Vector2.ZERO
	if is_instance_valid(source) and source is Node2D:
		kb_dir = (source as Node2D).global_position.direction_to(hit_position)
	elif is_instance_valid(player_node) and player_node is Node2D:
		kb_dir = (player_node as Node2D).global_position.direction_to(hit_position)
	if is_instance_valid(enemy) and enemy.has_method("apply_impact_punch"):
		enemy.call("apply_impact_punch", IMPACT_MICRO_STUN_MS, kb_dir, IMPACT_KNOCKBACK_FORCE, true)
	if CoopManager and CoopManager.is_coop():
		if not is_instance_valid(player_node):
			return
		if player_node.has_method("_is_my_coop_player"):
			if not bool(player_node.call("_is_my_coop_player")):
				return
		elif PlayerQueryCache:
			var lp := PlayerQueryCache.get_local_player()
			if is_instance_valid(lp) and player_node != lp:
				return
	if ScreenShakeSystem:
		ScreenShakeSystem.shake(0.14)
		ScreenShakeSystem.zoom_kick(0.018, 85)

class_name StackOverflowEffect
extends UpgradeEffectBase

const TRIGGER_COUNT: int = 10
## Balance 2026-05-28: 50 → 10 — AoE war zu stark, einzelner Trigger hat ganze
## Common-Wellen ausradiert (siehe Bug-Report #6).
const AOE_DAMAGE: float = 10.0
const AOE_RADIUS: float = 400.0
## Balance 2026-05-28 (Bug-Report #12): 5s Cooldown zwischen Triggern.
## Während der Cooldown läuft zählen Kills nicht — der Effekt ist effektiv
## "schlafend" und das Powerup wartet auf den nächsten ehrlichen Anlauf.
const COOLDOWN: float = 5.0
const _CUBE_VFX := preload("res://scenes/vfx/stack_overflow_cube_vfx.tscn")

var _kills: int = 0
var _last_trigger_time: float = -1.0
var _cleaned_up: bool = false


func on_enemy_killed(_enemy: Node, _enemy_position: Vector2) -> void:
	if _cleaned_up:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	var now := Time.get_ticks_msec() / 1000.0
	if _last_trigger_time >= 0.0 and (now - _last_trigger_time) < COOLDOWN:
		return  # Cooldown aktiv → Kill ignorieren, Counter pausiert
	_kills += 1
	if _kills >= TRIGGER_COUNT:
		_kills = 0
		_last_trigger_time = now
		# Deferred: die laufende enemy_killed-Kette (inkl. _drop_xp_gems des Originalkills)
		# muss komplett durchlaufen, bevor wir per AoE neue Tode triggern. Sonst freed _on_died
		# Nodes, die andere Listener im selben Signal-Frame noch antasten.
		_trigger_overflow.call_deferred()


func _trigger_overflow() -> void:
	if _cleaned_up:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(player_node) or not player_node.is_inside_tree():
		return
	# Snapshot: AoE-Tode entfernen Eintraege live aus dem Cache — Iteration auf Kopie.
	var enemies := EnemyQueryCache.get_enemies().duplicate()
	var player_pos := player_node.global_position
	var aoe_radius_sq := AOE_RADIUS * AOE_RADIUS
	var scene_root: Node = null
	var tree := player_node.get_tree()
	if tree and is_instance_valid(tree.current_scene):
		scene_root = tree.current_scene
	var damage: float = AOE_DAMAGE * stack_count
	for enemy in enemies:
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		# Opt: Use squared distance to avoid expensive square root calculation in hot loop
		if (enemy as Node2D).global_position.distance_squared_to(player_pos) > aoe_radius_sq:
			continue
		# VFX zuerst spawnen — wenn das take_damage den Gegner killt und queue_free'd,
		# wuerde ein nachgelagertes add_child auf den Hurtbox-Parent fehlschlagen.
		_spawn_cube_vfx(enemy, scene_root)
		_apply_damage(enemy, damage)


func _apply_damage(enemy: Node, damage: float) -> void:
	var hb := enemy.get_node_or_null("Hurtbox") as Hurtbox
	if not hb or hb.is_player:
		return
	var src: Node = player_node if is_instance_valid(player_node) else null
	var dir: Vector2 = Vector2.ZERO
	if src is Node2D and enemy is Node2D:
		dir = ((enemy as Node2D).global_position - (src as Node2D).global_position).normalized()
	hb.receive_hit(damage, 0.0, dir, src)


func _spawn_cube_vfx(enemy: Node, scene_root: Node) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if not is_instance_valid(scene_root) or not scene_root.is_inside_tree() or not (enemy is Node2D):
		return
	var vfx := _CUBE_VFX.instantiate() as Node2D
	if not vfx:
		return
	# Snapshot-Position: AoE killt die meisten Common-Gegner sofort. Als Child anzuhaengen
	# wuerde den Cube mit queue_free entfernen — also auf den Scene-Root und Position fixieren.
	vfx.global_position = (enemy as Node2D).global_position
	scene_root.add_child(vfx)


func on_room_entered() -> void:
	_kills = 0


func cleanup() -> void:
	_cleaned_up = true
	_kills = 0

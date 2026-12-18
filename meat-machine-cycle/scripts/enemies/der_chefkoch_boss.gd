## der_chefkoch_boss.gd
## Koordinator fuer Biom-6-Boss "Der Chefkoch".
## Verwaltet Chefkoch (CharacterBody2D) + Kessel (Node2D mit HealthComponent+Hurtbox).
## Das Tagesmenü: schwächsten Feind im Radius kochen → alle Feinde 15s gebufft.
## Kessel zerstoert → Chefkoch Rage-Phase.

class_name DerChefkochBoss
extends Node2D

const BUFF_DURATION: float = 15.0
const BUFF_SPEED: float = 0.30
const BUFF_DAMAGE: float = 0.20
const TAGESMENÜ_RADIUS: float = 300.0
const CAST_TIME: float = 2.0

@onready var _chefkoch: KantineChefkoch = $Chefkoch
@onready var _kessel_hc: HealthComponent = $Kessel/HealthComponent
@onready var _kessel_hurtbox: Node = $Kessel/Hurtbox

var _kessel_destroyed: bool = false
var _buff_active_targets: Array[EnemyBase] = []
var _buff_timer: float = 0.0


func _ready() -> void:
	if _chefkoch:
		_chefkoch.tagesmenü_ready.connect(_start_tagesmenü)
		_chefkoch.chefkoch_died.connect(_on_chefkoch_died)
	if _kessel_hc:
		_kessel_hc.died.connect(_on_kessel_died)
	if _kessel_hurtbox and _kessel_hurtbox.has_signal("hit_received"):
		_kessel_hurtbox.hit_received.connect(_on_kessel_hit)
	var kessel := get_node_or_null("Kessel") as Node2D
	if kessel:
		PixelShadow.attach_to_actor(kessel)


func _process(delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	if _buff_timer > 0.0:
		_buff_timer -= delta
		if _buff_timer <= 0.0:
			_remove_cooking_buff()


func _start_tagesmenü() -> void:
	if not is_instance_valid(_chefkoch) or _chefkoch.get("_casting"):
		return
	var candidates: Array[EnemyBase] = []
	for node_raw: Variant in EnemyQueryCache.get_enemies():
		if not is_instance_valid(node_raw) or not (node_raw is EnemyBase):
			continue
		var e := node_raw as EnemyBase
		if e == _chefkoch or e.is_queued_for_deletion():
			continue
		if e.health_component and e.health_component.is_dead:
			continue
		if _chefkoch.global_position.distance_to(e.global_position) <= TAGESMENÜ_RADIUS:
			candidates.append(e)
	if candidates.is_empty():
		return
	_cook_victim(candidates[randi() % candidates.size()])


func _cook_victim(victim: EnemyBase) -> void:
	_chefkoch.set_casting(true)
	var tree := get_tree()
	if tree == null:
		return
	await tree.create_timer(CAST_TIME).timeout
	if not is_instance_valid(self) or not is_inside_tree() or not is_instance_valid(_chefkoch):
		return
	_chefkoch.set_casting(false)
	if not is_instance_valid(victim) or victim.is_queued_for_deletion():
		return
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host() and victim.has_method("_rpc_die"):
		victim.rpc("_rpc_die")
	victim.queue_free()
	_apply_cooking_buff()


func _apply_cooking_buff() -> void:
	_remove_cooking_buff()
	for node_raw: Variant in EnemyQueryCache.get_enemies():
		if not is_instance_valid(node_raw) or not (node_raw is EnemyBase):
			continue
		var e := node_raw as EnemyBase
		if e == _chefkoch or e.is_queued_for_deletion():
			continue
		e.move_speed_multiplier += BUFF_SPEED
		e.outgoing_damage_multiplier += BUFF_DAMAGE
		_buff_active_targets.append(e)
	_buff_timer = BUFF_DURATION


func _remove_cooking_buff() -> void:
	for e_raw: Variant in _buff_active_targets:
		if is_instance_valid(e_raw) and e_raw is EnemyBase:
			var e := e_raw as EnemyBase
			## Symmetrisch zum Apply (+=), ohne maxf(1.0, ...) — sonst werden aktive
			## SLOWED/WEAKENED-Debuffs (< 1.0) beim Buff-Ablauf geloescht.
			e.move_speed_multiplier = maxf(0.1, e.move_speed_multiplier - BUFF_SPEED)
			e.outgoing_damage_multiplier = maxf(0.1, e.outgoing_damage_multiplier - BUFF_DAMAGE)
	_buff_active_targets.clear()


func _on_kessel_hit(damage: float, _knockback: float, _dir: Vector2, _source: Node) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _kessel_hc and is_instance_valid(_kessel_hc):
		_kessel_hc.take_damage(damage)


func _on_kessel_died() -> void:
	_kessel_destroyed = true
	if is_instance_valid(_chefkoch):
		_chefkoch.enter_rage()


func _on_chefkoch_died() -> void:
	_remove_cooking_buff()
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	queue_free()


func _exit_tree() -> void:
	_remove_cooking_buff()

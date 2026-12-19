## der_fitnessinstruktor_boss.gd
## Boss coordinator for Der Fitnessinstruktor.
## Manages CARDIO / MORPH / STRENGTH phase cycle.
## Spawns kettlebells, triggers groundwaves. Handles EventBus.boss_died on death.
class_name DerFitnessinstruktorBoss
extends Node2D

@onready var _instruktor: GymFitnessinstruktor = $Fitnessinstruktor
@onready var _boss_sprite: Sprite2D = $Fitnessinstruktor/Sprite

const FRAME_INTERVAL: float = 0.125
var _anim_timer: float = 0.0

const CARDIO_DURATION: float = 12.0
const MORPH_DURATION: float = 1.5
const STRENGTH_DURATION: float = 8.0

const CARDIO_DURATION_FAST: float = 9.0
const MORPH_DURATION_FAST: float = 1.2
const STRENGTH_DURATION_FAST: float = 6.0

const KETTLEBELL_SPEED: float = 220.0
const KETTLEBELL_DAMAGE: float = 22.0
const KETTLEBELL_COUNT: int = 3
const GROUNDWAVE_RADIUS: float = 200.0
const GROUNDWAVE_DAMAGE: float = 60.0
const GROUNDWAVE_KNOCKBACK: float = 400.0

var _phase_timer: float = 0.0
var _fast_mode: bool = false  ## Activated at 50% HP
var _active_kettlebells: Array[Node] = []


func _ready() -> void:
	_instruktor.fitnessinstruktor_died.connect(_on_instruktor_died)
	_instruktor.kettlebell_fired.connect(_on_kettlebell_fired)
	_instruktor.groundwave_triggered.connect(_on_groundwave_triggered)
	_instruktor.health_component.health_changed.connect(_on_health_changed)
	if EventBus and _instruktor.health_component:
		EventBus.boss_spawned.emit(_instruktor, _instruktor.health_component.max_hp, "DER FITNESSINSTRUKTOR")
	_begin_cardio()


func _exit_tree() -> void:
	_cleanup_kettlebells()


func _cleanup_kettlebells() -> void:
	for kb in _active_kettlebells:
		if is_instance_valid(kb):
			kb.queue_free()
	_active_kettlebells.clear()


func _process(delta: float) -> void:
	if not is_instance_valid(_instruktor):
		set_process(false)
		return
	_tick_sprite_anim(delta)
	if CoopManager._active and not CoopManager.is_host():
		return
	if _instruktor.get("_maximalpuls_active"):
		return  ## Maximalpuls handles itself

	_phase_timer += delta
	var cardio_t := CARDIO_DURATION_FAST if _fast_mode else CARDIO_DURATION
	var morph_t := MORPH_DURATION_FAST if _fast_mode else MORPH_DURATION
	var strength_t := STRENGTH_DURATION_FAST if _fast_mode else STRENGTH_DURATION

	match _instruktor._phase:
		GymFitnessinstruktor.Phase.CARDIO:
			if _phase_timer >= cardio_t:
				_phase_timer = 0.0
				_begin_morph(GymFitnessinstruktor.Phase.STRENGTH)
		GymFitnessinstruktor.Phase.MORPH:
			if _phase_timer >= morph_t:
				_phase_timer = 0.0
				_instruktor.set_phase(_instruktor.get("_morph_target"))
		GymFitnessinstruktor.Phase.STRENGTH:
			if _phase_timer >= strength_t:
				_phase_timer = 0.0
				_begin_morph(GymFitnessinstruktor.Phase.CARDIO)


func _begin_cardio() -> void:
	_instruktor.set_phase(GymFitnessinstruktor.Phase.CARDIO)


func _begin_morph(next_phase: GymFitnessinstruktor.Phase) -> void:
	_instruktor.set("_morph_target", next_phase)
	_instruktor.set_phase(GymFitnessinstruktor.Phase.MORPH)


func _on_kettlebell_fired(target_pos: Vector2) -> void:
	if not is_instance_valid(_instruktor):
		return
	for i in range(KETTLEBELL_COUNT):
		var spread := (float(i) - 1.0) * 0.35
		var base_dir := (_instruktor.global_position.direction_to(target_pos)).rotated(spread)
		_spawn_kettlebell(base_dir)


func _spawn_kettlebell(dir: Vector2) -> void:
	var kb := Area2D.new()
	kb.name = "Kettlebell"
	var shape := CircleShape2D.new()
	shape.radius = 14.0
	var col := CollisionShape2D.new()
	col.shape = shape
	kb.add_child(col)
	# Visible spinning neon-orange kettlebell visual so players can telegraph & dodge it
	var vis := Node2D.new()
	var body_poly := Polygon2D.new()
	body_poly.polygon = PackedVector2Array([
		Vector2(-10, -4), Vector2(-7, -11), Vector2(7, -11), Vector2(10, -4),
		Vector2(11, 5), Vector2(6, 12), Vector2(-6, 12), Vector2(-11, 5),
	])
	body_poly.color = Color(0.18, 0.20, 0.26, 0.98)
	var glow_ring := Polygon2D.new()
	glow_ring.polygon = PackedVector2Array([
		Vector2(-7, -2), Vector2(0, -8), Vector2(7, -2), Vector2(0, 8),
	])
	glow_ring.color = Color(1.0, 0.42, 0.12, 0.95)
	vis.add_child(body_poly)
	vis.add_child(glow_ring)
	kb.add_child(vis)
	kb.collision_layer = 0
	kb.collision_mask = 3  # Layer 1 (World/map_wall) + Layer 2 (PlayerBody)
	kb.monitoring = true
	# Godot 4.8: monitorable=true belassen (bei collision_layer=0), damit body_entered gegen StaticBody2D (map_wall) feuert.
	var vel := dir * KETTLEBELL_SPEED
	kb.set_meta("velocity", vel)
	kb.set_meta("damage", KETTLEBELL_DAMAGE * _instruktor.outgoing_damage_multiplier)
	if not EnemyBase.spawn_into_scene(get_tree(), kb):
		return
	kb.global_position = _instruktor.global_position
	var live_kbs: Array[Node] = []
	for existing_raw: Variant in _active_kettlebells:
		if is_instance_valid(existing_raw) and existing_raw is Node:
			live_kbs.append(existing_raw as Node)
	_active_kettlebells = live_kbs
	_active_kettlebells.append(kb)
	var hit_used := [false]
	kb.body_entered.connect(func(body: Node) -> void:
		if hit_used[0] or not is_instance_valid(kb):
			return
		if body.is_in_group("player"):
			if not EnemyBase.is_live_player(body):
				return
			hit_used[0] = true
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			if (not CoopManager or CoopManager.should_simulate()) and body.has_method("take_damage"):
				body.take_damage(kb.get_meta("damage"), kb)
			kb.queue_free()
		elif body.is_in_group("map_wall"):
			hit_used[0] = true
			kb.queue_free()
	)
	## Move kettlebell via relative tween so Wrap-Map shifts don't snap it across the seam
	var travel_time := 800.0 / KETTLEBELL_SPEED
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var tween := kb.create_tween().bind_node(kb)
	tween.set_parallel(true)
	tween.tween_property(kb, "global_position", dir * 800.0, travel_time).as_relative()
	if not reduced_motion:
		tween.tween_property(vis, "rotation", TAU * 3.0, travel_time)
	tween.chain().tween_callback(kb.queue_free)


func _on_groundwave_triggered() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(_instruktor):
		return
	for p2d in EnemyBase.get_live_players():
		var dist: float = _instruktor.global_position.distance_to(p2d.global_position)
		if dist <= GROUNDWAVE_RADIUS:
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			if p2d.has_method("take_damage"):
				p2d.take_damage(GROUNDWAVE_DAMAGE * _instruktor.outgoing_damage_multiplier, _instruktor)
			var dir: Vector2 = (p2d.global_position - _instruktor.global_position).normalized()
			if p2d.has_method("apply_knockback"):
				p2d.apply_knockback(GROUNDWAVE_KNOCKBACK, dir)
			elif p2d.get("velocity") != null:
				p2d.velocity += dir * GROUNDWAVE_KNOCKBACK


func _on_health_changed(_old: float, current: float, max_hp: float) -> void:
	if EventBus:
		EventBus.boss_hp_changed.emit(current, max_hp)
	if max_hp <= 0.0:
		return
	if not _fast_mode and current / max_hp <= 0.5:
		_fast_mode = true


func _on_instruktor_died() -> void:
	_cleanup_kettlebells()
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	queue_free()


func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= FRAME_INTERVAL:
		_anim_timer -= FRAME_INTERVAL
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)

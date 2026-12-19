## pl_aktenvernichter_boss.gd
## Recycling Hauptboss — Der Aktenvernichter.
## Ein fleischgewordener Papier-Schredder aus dem Keller.
##
## Phase 1 (>50% HP): Chase + Schredder-Burst every 2.5s.
##                    Sog-Cone: continuous directional pull toward boss in a 90-deg arc.
## Phase 2 (50-25% HP): Faster chase, flickmacher reinforcements every 20s.
##                    Confetti-Storm: fires dense slow-spread projectiles every 3s
##                    (obscures the play field with many low-damage hits).
## Phase 3 (<25% HP): Overheating — charge attack every 5s.
##                    After charge, boss "overheats": emits radial shockwave burst,
##                    then is briefly slowed (1.5s recovery window for player).
class_name PlAktenvernichter
extends EnemyBase

const PHASE2_THRESHOLD: float = 0.50
const PHASE3_THRESHOLD: float = 0.25

## Movement
const SPEED_P1: float = 85.0
const SPEED_P2: float = 140.0
const SPEED_P3: float = 160.0
const CHARGE_SPEED_P3: float = 340.0
const CHARGE_DURATION: float = 0.5
const CHARGE_COOLDOWN: float = 5.0
const OVERHEAT_RECOVERY: float = 1.5

## Normal attack
const SHRED_INTERVAL_P1: float = 2.5
const SHRED_INTERVAL_P2: float = 1.5
const SHRED_COUNT: int = 5
const SHRED_SPEED: float = 200.0
const SHRED_DAMAGE: float = 15.0

## Sog pull (P1+)
const PULL_FORCE: float = 70.0
const PULL_CONE_HALF_ANGLE: float = PI / 4.0  ## 90-deg cone in front of boss
const PULL_RANGE: float = 480.0

## Confetti storm (P2+)
const CONFETTI_INTERVAL: float = 3.0
const CONFETTI_COUNT: int = 18
const CONFETTI_SPEED: float = 90.0
const CONFETTI_DAMAGE: float = 6.0

## Reinforcements
const REINFORCEMENT_INTERVAL: float = 20.0
const REINFORCEMENT_COUNT: int = 2

## Overheat burst (P3)
const OVERHEAT_BURST_COUNT: int = 8
const OVERHEAT_BURST_DAMAGE: float = 18.0
const OVERHEAT_BURST_SPEED: float = 220.0

const _PROJECTILE_SCENE := preload("res://scenes/weapons/boss_projectile.tscn")
const _FLICKMACHER_SCENE := preload("res://scenes/enemies/06_recycling/pl_flickmacher.tscn")

const _FRAME_FPS: float = 7.0
var _anim_timer: float = 0.0

var _phase: int = 1
var _current_speed: float = SPEED_P1
var _shred_timer: float = 0.0
var _shred_interval: float = SHRED_INTERVAL_P1
var _reinforcement_timer: float = 0.0
var _confetti_timer: float = 1.5
var _charge_timer: float = 3.0
var _charging: bool = false
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_elapsed: float = 0.0
var _overheating: bool = false
var _overheat_elapsed: float = 0.0
var _facing_dir: Vector2 = Vector2.RIGHT


func _ready() -> void:
	super._ready()
	add_to_group("enemy")
	add_to_group("boss")
	if health_component:
		if not health_component.died.is_connected(_on_died):
			health_component.died.connect(_on_died)
		if not health_component.health_changed.is_connected(_on_health_changed):
			health_component.health_changed.connect(_on_health_changed)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "AKTENVERNICHTER")


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not _get_target():
		return

	## Overheat recovery — boss slows down briefly after charge burst
	if _overheating:
		_overheat_elapsed += delta
		velocity = velocity.move_toward(Vector2.ZERO, 500.0 * delta)
		move_and_slide()
		if _overheat_elapsed >= OVERHEAT_RECOVERY:
			_overheating = false
			_charge_timer = CHARGE_COOLDOWN
		return

	## Charge attack (Phase 3)
	if _charging:
		_charge_elapsed += delta
		velocity = _charge_dir * CHARGE_SPEED_P3 * move_speed_multiplier * decoration_speed_multiplier
		move_and_slide()
		if _charge_elapsed >= CHARGE_DURATION:
			_charging = false
			_trigger_overheat()
		return

	_shred_timer += delta
	if _phase >= 2:
		_reinforcement_timer += delta
		_confetti_timer -= delta
	if _phase == 3:
		_charge_timer -= delta

	## Sog-cone pull on live players
	_apply_sog_cone(delta)

	## Projectile attacks
	if _shred_timer >= _shred_interval:
		_shred_timer = 0.0
		_fire_shred_burst()

	if _phase >= 2 and _reinforcement_timer >= REINFORCEMENT_INTERVAL:
		_reinforcement_timer = 0.0
		_spawn_reinforcements()

	if _phase >= 2 and _confetti_timer <= 0.0:
		_confetti_timer = CONFETTI_INTERVAL
		_fire_confetti_storm()

	if _phase == 3 and _charge_timer <= 0.0:
		_start_charge()

	var dir := get_navigation_direction_to_player()
	if dir.length_squared() > 0.0001:
		var ang_diff := wrapf(dir.angle() - _facing_dir.angle(), -PI, PI)
		var max_step := 2.2 * delta
		_facing_dir = _facing_dir.rotated(clampf(ang_diff, -max_step, max_step)).normalized()
	velocity = dir * _current_speed * move_speed_multiplier * decoration_speed_multiplier
	move_and_slide()
	_flip_sprite(dir)


## Directional pull — affects all live players inside the forward suction cone.
func _apply_sog_cone(delta: float) -> void:
	var forward := _facing_dir if _facing_dir.length_squared() > 0.0001 else Vector2.RIGHT
	var force_scale: float = 1.0 if _phase == 1 else (1.4 if _phase == 2 else 1.8)
	for p_node in EnemyBase.get_live_players(target):
		var to_player := p_node.global_position - global_position
		var dist := to_player.length()
		if dist > PULL_RANGE or dist < 1.0:
			continue
		var to_player_norm := to_player / dist
		var angle_to_player := forward.angle_to(to_player_norm)
		if absf(angle_to_player) > PULL_CONE_HALF_ANGLE:
			continue
		var falloff := 1.0 - (dist / PULL_RANGE)
		var pull_vel := (-to_player_norm) * PULL_FORCE * force_scale * falloff
		if p_node.has_method("add_external_pull"):
			p_node.add_external_pull(pull_vel)
		elif p_node is CharacterBody2D:
			(p_node as CharacterBody2D).velocity += pull_vel * delta * 60.0


func _fire_shred_burst() -> void:
	var tgt := _get_target()
	if not tgt or not is_inside_tree():
		return
	var base_dir := global_position.direction_to(tgt.global_position)
	var spread := PI / 6.0
	for i in SHRED_COUNT:
		var angle_offset: float = (i - SHRED_COUNT / 2.0) * (spread / float(SHRED_COUNT))
		var dir := base_dir.rotated(angle_offset)
		var proj: Node2D = Projectile.acquire(_PROJECTILE_SCENE)
		if proj == null:
			proj = _PROJECTILE_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, SHRED_DAMAGE * outgoing_damage_multiplier, SHRED_SPEED)


## Dense low-damage spread — many slow projectiles obscure the field.
func _fire_confetti_storm() -> void:
	if not is_inside_tree():
		return
	for i in CONFETTI_COUNT:
		var angle := (float(i) / float(CONFETTI_COUNT)) * TAU + randf() * 0.15
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = Projectile.acquire(_PROJECTILE_SCENE)
		if proj == null:
			proj = _PROJECTILE_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, CONFETTI_DAMAGE * outgoing_damage_multiplier, CONFETTI_SPEED + randf_range(-20.0, 20.0))


func _spawn_reinforcements() -> void:
	for i in REINFORCEMENT_COUNT:
		var flick := _FLICKMACHER_SCENE.instantiate() as Node2D
		var spawn_pos := global_position + Vector2(randf_range(-100, 100), randf_range(-100, 100))
		if WrapMapData.active_map_data != null:
			spawn_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 60.0, 140.0, 32.0)
		flick.position = spawn_pos
		if not EnemyBase.spawn_into_scene(get_tree(), flick):
			return


## Phase 3 charge: dash toward player, then overheat.
func _start_charge() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	_charging = true
	_charge_elapsed = 0.0
	_charge_dir = global_position.direction_to(tgt.global_position)
	modulate = Color(1.2, 0.3, 0.1)


## Radial burst when charge ends — punishes players who stay close after charge.
func _trigger_overheat() -> void:
	_overheating = true
	_overheat_elapsed = 0.0
	modulate = Color(1.5, 0.5, 0.1)
	if sprite:
		var tw := create_tween()
		tw.tween_property(self, "modulate", Color(0.9, 0.3, 0.2), OVERHEAT_RECOVERY)
	for i in OVERHEAT_BURST_COUNT:
		var angle := (float(i) / float(OVERHEAT_BURST_COUNT)) * TAU
		var proj: Node2D = Projectile.acquire(_PROJECTILE_SCENE)
		if proj == null:
			proj = _PROJECTILE_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), OVERHEAT_BURST_DAMAGE * outgoing_damage_multiplier, OVERHEAT_BURST_SPEED)


func _on_health_changed(_old_hp: float, current_hp: float, max_hp: float) -> void:
	super._on_health_changed(_old_hp, current_hp, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(current_hp, max_hp)
	if max_hp <= 0.0 or current_hp <= 0.0:
		return
	var pct := current_hp / max_hp
	if _phase == 1 and pct <= PHASE2_THRESHOLD:
		_phase = 2
		_current_speed = SPEED_P2
		_shred_interval = SHRED_INTERVAL_P2
		modulate = Color(0.9, 0.3, 0.2)
		if sprite:
			var tw := create_tween()
			tw.tween_property(self, "modulate", Color(0.9, 0.3, 0.2), 0.5)
	if _phase == 2 and pct <= PHASE3_THRESHOLD:
		_phase = 3
		_current_speed = SPEED_P3
		_charge_timer = 2.0


func _on_died() -> void:
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()


func _tick_sprite_anim(delta: float) -> void:
	var spr := sprite as Sprite2D
	if not is_instance_valid(spr) or spr.hframes <= 0:
		return
	_anim_timer += delta
	if _anim_timer >= 1.0 / _FRAME_FPS:
		_anim_timer -= 1.0 / _FRAME_FPS
		spr.frame = (spr.frame + 1) % maxi(spr.hframes * spr.vframes, 1)


func _acquire_target() -> void:
	var player := get_nearest_live_player()
	if player:
		target = player


func _flip_sprite(dir: Vector2) -> void:
	if sprite and sprite is Sprite2D:
		(sprite as Sprite2D).flip_h = dir.x < 0.0

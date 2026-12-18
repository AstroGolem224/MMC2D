## merger_megalith_boss.gd — Merger-Megalith Boss (03 CEO Penthouse, Boss1)
## Phase 1 (>60% HP): slow charge + absorption — heals by absorbing nearby regular enemies.
## Phase 2 (60-25% HP): shockwave ring every 3s, faster move + charge.
## Phase 3 (<25% HP): continuous charging, shockwave every 1.5s, absorption on every kill.
class_name MergerMegalithBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED_P1: float = 55.0
const MOVE_SPEED_P2: float = 85.0
const MOVE_SPEED_P3: float = 130.0

const CHARGE_SPEED: float  = 320.0
const CHARGE_DURATION: float = 0.5
const CHARGE_COOLDOWN_P1: float = 4.0
const CHARGE_COOLDOWN_P2: float = 2.5
const CHARGE_COOLDOWN_P3: float = 1.4

const ABSORB_RANGE: float = 160.0
const ABSORB_HEAL_PCT: float = 0.03
const ABSORB_INTERVAL: float = 2.0
## Unter diesem HP-Anteil heilt Absorption nicht mehr — ein fast-toter Boss muss
## killbar bleiben, statt sich endlos aus dem Trash-Strom zurueckzuheilen.
const ABSORB_MIN_HP_PCT: float = 0.15

const SHOCKWAVE_RANGE: float = 200.0

const _THROW_SCENE := preload("res://scenes/enemies/03_ceo/thrown_office_object.tscn")

const THROW_COOLDOWN_P2: float = 2.0
const THROW_COOLDOWN_P3: float = 1.0
const THROW_DAMAGE: float = 56.0
const THROW_ARC: float = 220.0

var _phase: int = 1
var _charge_timer: float = 2.5
var _absorb_timer: float = 1.5
var _throw_timer: float = 3.0
var _is_charging: bool = false
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_elapsed: float = 0.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("merger_megalith_boss")
	# In die "boss"-Gruppe: Off-Screen-Pfeil-Indikator + Boss-Splatter + Boss-Sonderlogik.
	add_to_group("boss")
	_add_boss_hitbox(60.0, 180.0)
	if MetaProgression and health_component:
		var total_upgrades: int = (
			MetaProgression.hp_upgrades_bought
			+ MetaProgression.speed_upgrades_bought
			+ MetaProgression.attack_speed_upgrades
			+ MetaProgression.luck_upgrades_bought
			+ MetaProgression.aoe_upgrades_bought
			+ MetaProgression.damage_upgrades_bought
			+ MetaProgression.xp_upgrades_bought
		)
		var upgrade_mult := 1.0 + float(total_upgrades) * 0.02
		health_component.set_max_hp(health_component.max_hp * upgrade_mult, true)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "MERGER-MEGALITH")
	SFX.play("boss_ceo_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _is_charging:
		_charge_elapsed += delta
		velocity = _charge_dir * CHARGE_SPEED * move_speed_multiplier * decoration_speed_multiplier
		if _charge_elapsed >= CHARGE_DURATION:
			_is_charging = false
			velocity = Vector2.ZERO
		move_and_slide()
		return

	var current_speed := _move_speed_for_phase()
	# _get_target() reacquired den Spieler, falls das aktuelle Ziel ungueltig wurde
	# (z.B. absorbiertes/gekilltes Ziel) — sonst friert der Boss reglos ein.
	var tgt := _get_target()
	if tgt:
		var dir := get_navigation_direction_to_player()
		velocity = dir * current_speed * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_charge_timer -= delta
	if _charge_timer <= 0.0:
		_start_charge()

	_absorb_timer -= delta
	if _absorb_timer <= 0.0:
		_absorb_timer = ABSORB_INTERVAL
		_try_absorb_enemies()

	if _phase >= 2:
		_throw_timer -= delta
		if _throw_timer <= 0.0:
			_throw_timer = THROW_COOLDOWN_P2 if _phase == 2 else THROW_COOLDOWN_P3
			var count := 4 if _phase == 2 else 6
			_throw_objects(count)


func _move_speed_for_phase() -> float:
	match _phase:
		2: return MOVE_SPEED_P2
		3: return MOVE_SPEED_P3
		_: return MOVE_SPEED_P1


func _charge_cooldown_for_phase() -> float:
	match _phase:
		2: return CHARGE_COOLDOWN_P2
		3: return CHARGE_COOLDOWN_P3
		_: return CHARGE_COOLDOWN_P1


func _start_charge() -> void:
	_charge_timer = _charge_cooldown_for_phase()
	if not target or not is_instance_valid(target):
		return
	_charge_dir = global_position.direction_to(target.global_position)
	_is_charging = true
	_charge_elapsed = 0.0
	SFX.play("enemy_charge", -4.0)


func _try_absorb_enemies() -> void:
	if not health_component:
		return
	# C1: Unter dem HP-Floor keine Absorptions-Heilung mehr (Boss bleibt killbar).
	if health_component.max_hp > 0.0 and \
			health_component.current_hp / health_component.max_hp <= ABSORB_MIN_HP_PCT:
		return
	for e_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var enemy := e_raw as Node2D
		if enemy == self or enemy.is_queued_for_deletion():
			continue
		# C2: Andere Bosse NICHT absorbieren — sonst Counter-Tangle bei Wellen-Overlap
		# (CEO-Wellen sind reine Zeit-Gates, koennen sich ueberlappen).
		if enemy.is_in_group("boss"):
			continue
		if global_position.distance_to(enemy.global_position) <= ABSORB_RANGE:
			var heal_amount := health_component.max_hp * ABSORB_HEAL_PCT
			health_component.heal(heal_amount)
			var enemy_pos := enemy.global_position
			if CoopManager and CoopManager.is_coop() and CoopManager.is_host() and enemy.has_method("_rpc_die"):
				enemy.rpc("_rpc_die")
			if EventBus:
				EventBus.enemy_killed.emit(enemy, enemy_pos)
			enemy.queue_free()
			break


func _throw_objects(count: int) -> void:
	var tgt := _get_target()
	if not tgt:
		return
	var object_types := [
		ThrownOfficeObject.ObjectType.DESK,
		ThrownOfficeObject.ObjectType.CHAIR,
		ThrownOfficeObject.ObjectType.MONITOR,
	]
	for i in range(count):
		var obj: ThrownOfficeObject = _THROW_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), obj):
			return
		# Spread landing points around the target with small random offset
		var spread := Vector2(randf_range(-60.0, 60.0), randf_range(-50.0, 50.0))
		var land_pos := tgt.global_position + spread
		var otype: ThrownOfficeObject.ObjectType = object_types[i % object_types.size()]
		obj.launch(global_position, land_pos, THROW_DAMAGE * outgoing_damage_multiplier, otype, THROW_ARC)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_charge_timer = 1.2
		_throw_timer = 2.0
		SFX.play("boss_ceo_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_charge_timer = 0.8
		SFX.play("boss_ceo_phase3", -2.0)

func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)


func _on_died() -> void:
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()

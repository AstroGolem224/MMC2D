## agile_transformation_boss.gd — Agile Transformation Boss (06 FleshTek Lab, Boss3)
## Glitch-movement (random teleports), scope-creep armor (stacking damage reduction).
##
## Phase 1 (>50% HP): teleport every 3s, 4-way spread every 2.0s.
## Phase 2 (50-20% HP): teleport every 1.8s, 8-way spread every 1.2s, armor stacks to 30%.
## Phase 3 (<20% HP): teleport every 0.8s with afterimage ring, 12-way spread every 0.8s.
class_name AgileTransformationBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.50
const PHASE3_HP_PCT := 0.20

const MOVE_SPEED: float  = 90.0
const PROJ_SPEED: float  = 250.0
const PROJ_DAMAGE_P1: float = 10.0
const PROJ_DAMAGE_P2: float = 13.0

const TELEPORT_COOLDOWN_P1: float = 3.0
const TELEPORT_COOLDOWN_P2: float = 1.8
const TELEPORT_COOLDOWN_P3: float = 0.8
const TELEPORT_RANGE: float = 220.0

const SHOOT_COOLDOWN_P1: float = 2.0
const SHOOT_COOLDOWN_P2: float = 1.2
const SHOOT_COOLDOWN_P3: float = 0.8

## Each phase transition stacks 15% damage reduction
const ARMOR_STACK: float = 0.15

const _PROJ_SCENE := preload("res://scenes/weapons/lab_boss_projectile.tscn")

var _phase: int = 1
var _teleport_timer: float = 2.0
var _shoot_timer: float = 1.5
var _armor_stacks: int = 0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("agile_transformation_boss")
	_add_boss_hitbox(20.0, 120.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "AGILE TRANSFORMATION")
	SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = _status_component != null and _status_component._active.get(StatusEffectData.StatusType.FROZEN, false)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if target and is_instance_valid(target):
		velocity = get_navigation_direction_to_player() * MOVE_SPEED * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_teleport_timer -= delta
	if _teleport_timer <= 0.0:
		_teleport_timer = _teleport_cooldown_for_phase()
		_do_glitch_teleport()

	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = _shoot_cooldown_for_phase()
		_fire_spread()


func _teleport_cooldown_for_phase() -> float:
	match _phase:
		3: return TELEPORT_COOLDOWN_P3
		2: return TELEPORT_COOLDOWN_P2
		_: return TELEPORT_COOLDOWN_P1


func _shoot_cooldown_for_phase() -> float:
	match _phase:
		3: return SHOOT_COOLDOWN_P3
		2: return SHOOT_COOLDOWN_P2
		_: return SHOOT_COOLDOWN_P1


func _do_glitch_teleport() -> void:
	var new_pos: Vector2
	if WrapMapData.active_map_data != null:
		new_pos = WrapMapData.active_map_data.find_safe_near_position(global_position, 80.0, TELEPORT_RANGE, 44.0)
	else:
		var angle := randf() * TAU
		var dist := randf_range(80.0, TELEPORT_RANGE)
		new_pos = global_position + Vector2(cos(angle), sin(angle)) * dist
	if _phase == 3:
		_spawn_afterimage_ring()
	global_position = new_pos
	SFX.play("enemy_teleport", -6.0)


func _spawn_afterimage_ring() -> void:
	for i in range(6):
		var proj: Node = _PROJ_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		var a := (float(i) / 6.0) * TAU
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(a), sin(a)), PROJ_DAMAGE_P2 * outgoing_damage_multiplier, 160.0)


func _fire_spread() -> void:
	var shot_count: int
	match _phase:
		3: shot_count = 12
		2: shot_count = 8
		_: shot_count = 4

	var dmg := PROJ_DAMAGE_P2 if _phase >= 2 else PROJ_DAMAGE_P1
	for i in range(shot_count):
		var angle := (float(i) / float(shot_count)) * TAU
		var proj: Node = _PROJ_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_armor_stacks += 1
		## SWARM-BUG-05: Phasen-DR auf dem Special-Slot — kollidiert nicht mehr
		## mit dem Status-System (incoming_damage_multiplier gehört WEAKENED & Co.).
		special_damage_multiplier = 1.0 - ARMOR_STACK * float(_armor_stacks)
		_teleport_timer = 0.8
		SFX.play("boss_fleshtek_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_armor_stacks += 1
		special_damage_multiplier = 1.0 - ARMOR_STACK * float(_armor_stacks)
		_teleport_timer = 0.4
		SFX.play("boss_fleshtek_phase3", -2.0)

func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)


func _on_died() -> void:
	EventBus.boss_died.emit()
	super._on_died()

## inkubator_boss.gd — Der Inkubator Boss (07 FleshTek Outpost, Boss3)
## Stationary spawner — does not move. Spawns FleshTek enemies in waves + fires spreads.
##
## Phase 1 (>60% HP): spawn 3 blobs every 5s, 3-way spread every 3s.
## Phase 2 (60-25% HP): spawn 4 blobs + 1 arm every 3s, 6-way spread every 2s.
## Phase 3 (<25% HP): spawn 5 blobs + 2 arms every 2s, rotating 8-way burst every 1s.
class_name InkubatorBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const PROJ_SPEED: float  = 200.0
const PROJ_DAMAGE: float = 13.0

const SPAWN_COOLDOWN_P1: float = 5.0
const SPAWN_COOLDOWN_P2: float = 3.0
const SPAWN_COOLDOWN_P3: float = 2.0
const SPAWN_RADIUS: float = 200.0

const SHOOT_COOLDOWN_P1: float = 3.0
const SHOOT_COOLDOWN_P2: float = 2.0
const SHOOT_COOLDOWN_P3: float = 1.0

const _PROJ_SCENE  := preload("res://scenes/weapons/en1_proj_incubator.tscn")
const _BLOB_SCENE  := preload("res://scenes/enemies/05_fleshtek_lab/ft_biomasse_blob.tscn")
const _ARM_SCENE   := preload("res://scenes/enemies/05_fleshtek_lab/ft_autonomer_arm.tscn")

var _phase: int = 1
var _spawn_timer: float = 3.0
var _shoot_timer: float = 2.0
var _rotation_offset: float = 0.0
var _anim_timer: float = 0.0

## Leash-Failsafe (Bug #26): stationärer Boss bleibt dem Spieler in Sichtweite
const LEASH_CHECK_INTERVAL: float = 10.0
const LEASH_MAX_DISTANCE: float = 1200.0
const LEASH_TELEPORT_OFFSET: float = 320.0
var _leash_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("inkubator_boss")
	_add_boss_hitbox(24.0, 100.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "DER INKUBATOR")
	SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		return

	velocity = Vector2.ZERO
	move_and_slide()

	if _phase == 3:
		_rotation_offset += delta * 2.0

	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = _spawn_cooldown_for_phase()
		_spawn_wave()

	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		_shoot_timer = _shoot_cooldown_for_phase()
		_fire_spread()

	_leash_timer += delta
	if _leash_timer >= LEASH_CHECK_INTERVAL:
		_leash_timer = 0.0
		_check_leash_to_player()


func _check_leash_to_player() -> void:
	var p := _get_target()
	if not p or not is_instance_valid(p):
		return
	if global_position.distance_to(p.global_position) <= LEASH_MAX_DISTANCE:
		return
	if WrapMapData.active_map_data != null:
		global_position = WrapMapData.active_map_data.find_safe_near_position(p.global_position, 220.0, LEASH_TELEPORT_OFFSET + 120.0, 48.0)
	else:
		global_position = p.global_position + Vector2(randf_range(-LEASH_TELEPORT_OFFSET, LEASH_TELEPORT_OFFSET), -LEASH_TELEPORT_OFFSET)
	SFX.play_varied("boss_fleshtek_spawn", -3.0, 0.1)


func _spawn_cooldown_for_phase() -> float:
	match _phase:
		3: return SPAWN_COOLDOWN_P3
		2: return SPAWN_COOLDOWN_P2
		_: return SPAWN_COOLDOWN_P1


func _shoot_cooldown_for_phase() -> float:
	match _phase:
		3: return SHOOT_COOLDOWN_P3
		2: return SHOOT_COOLDOWN_P2
		_: return SHOOT_COOLDOWN_P1


func _spawn_wave() -> void:
	var blob_count := 3 if _phase == 1 else (4 if _phase == 2 else 5)
	var arm_count  := 0 if _phase == 1 else (1 if _phase == 2 else 2)
	for _i in range(blob_count):
		_spawn_minion(_BLOB_SCENE)
	for _i in range(arm_count):
		_spawn_minion(_ARM_SCENE)


func _spawn_minion(scene: PackedScene) -> void:
	var minion: Node = scene.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), minion):
		return
	var angle := randf() * TAU
	minion.global_position = global_position + Vector2(cos(angle), sin(angle)) * SPAWN_RADIUS


func _fire_spread() -> void:
	var shot_count: int
	match _phase:
		3: shot_count = 8
		2: shot_count = 6
		_: shot_count = 3

	for i in range(shot_count):
		var base_angle := _rotation_offset + (float(i) / float(shot_count)) * TAU
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(base_angle), sin(base_angle)), PROJ_DAMAGE * outgoing_damage_multiplier, PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_spawn_timer = 1.5
		SFX.play("boss_fleshtek_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_spawn_timer = 1.0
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

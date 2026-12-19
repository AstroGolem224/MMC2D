## chef_biologin_boss.gd — Chef-Biologin Boss (07 FleshTek Outpost, Boss2)
## Tentacle sweep attacks + biomass blob spawns.
##
## Phase 1 (>60% HP): blob spawn every 6s (1 blob), tentacle sweep (5-shot arc) every 3s.
## Phase 2 (60-25% HP): blob spawn every 4s (2 blobs), sweep every 2s, faster movement.
## Phase 3 (<25% HP): blob spawn every 2.5s (3 blobs), rapid sweep every 1.2s + tracking shots.
class_name ChefBiologinBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED_P1: float = 65.0
const MOVE_SPEED_P2: float = 95.0
const MOVE_SPEED_P3: float = 120.0

const SWEEP_COOLDOWN_P1: float = 3.0
const SWEEP_COOLDOWN_P2: float = 2.0
const SWEEP_COOLDOWN_P3: float = 1.2
const SWEEP_DAMAGE: float = 12.0
const SWEEP_SPREAD_RAD: float = 0.35

const BLOB_COOLDOWN_P1: float = 6.0
const BLOB_COOLDOWN_P2: float = 4.0
const BLOB_COOLDOWN_P3: float = 2.5
const BLOB_SPAWN_RADIUS: float = 100.0

const TRACK_DAMAGE: float = 15.0
const TRACK_PROJ_SPEED: float = 210.0

const _PROJ_SCENE := preload("res://scenes/weapons/en1_proj_flesh_blob.tscn")
const _BLOB_SCENE := preload("res://scenes/enemies/05_fleshtek_lab/ft_biomasse_blob.tscn")

var _phase: int = 1
var _sweep_timer: float = 2.0
var _blob_timer: float = 4.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("chef_biologin_boss")
	_add_boss_hitbox(20.0, 130.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "CHEF-BIOLOGIN")
	SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var spd := _move_speed_for_phase()
	var dir := get_navigation_direction_to_player()
	if dir.length_squared() > 0.001:
		velocity = dir * spd * move_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_sweep_timer -= delta
	if _sweep_timer <= 0.0:
		_sweep_timer = _sweep_cooldown_for_phase()
		_fire_tentacle_sweep()

	_blob_timer -= delta
	if _blob_timer <= 0.0:
		_blob_timer = _blob_cooldown_for_phase()
		_spawn_blobs(_blobs_for_phase())


func _move_speed_for_phase() -> float:
	match _phase:
		3: return MOVE_SPEED_P3
		2: return MOVE_SPEED_P2
		_: return MOVE_SPEED_P1


func _sweep_cooldown_for_phase() -> float:
	match _phase:
		3: return SWEEP_COOLDOWN_P3
		2: return SWEEP_COOLDOWN_P2
		_: return SWEEP_COOLDOWN_P1


func _blob_cooldown_for_phase() -> float:
	match _phase:
		3: return BLOB_COOLDOWN_P3
		2: return BLOB_COOLDOWN_P2
		_: return BLOB_COOLDOWN_P1


func _blobs_for_phase() -> int:
	match _phase:
		3: return 3
		2: return 2
		_: return 1


func _fire_tentacle_sweep() -> void:
	if not target or not is_instance_valid(target):
		return
	var base_dir := global_position.direction_to(target.global_position)
	var base_angle := base_dir.angle()
	var shot_count := 5
	for i in range(shot_count):
		var t := float(i) / float(shot_count - 1)
		var angle := base_angle - SWEEP_SPREAD_RAD + t * SWEEP_SPREAD_RAD * 2.0
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, SWEEP_DAMAGE * outgoing_damage_multiplier, 220.0)

	if _phase == 3:
		var tracking_proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if tracking_proj == null:
			tracking_proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), tracking_proj):
			return
		tracking_proj.global_position = global_position
		if tracking_proj.has_method("launch"):
			tracking_proj.launch(base_dir, TRACK_DAMAGE * outgoing_damage_multiplier, TRACK_PROJ_SPEED)


func _spawn_blobs(count: int) -> void:
	for _i in range(count):
		var blob: Node = _BLOB_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), blob):
			return
		var angle := randf() * TAU
		blob.global_position = global_position + Vector2(cos(angle), sin(angle)) * BLOB_SPAWN_RADIUS


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_sweep_timer = 1.0
		SFX.play("boss_fleshtek_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_sweep_timer = 0.6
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

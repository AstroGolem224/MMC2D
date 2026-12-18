## rnd_prototyp_boss.gd — R&D-Prototyp Boss (07 FleshTek Outpost, Boss1)
## Overclocked movement + biohazard trail mechanic.
##
## Phase 1 (>60% HP): fast chase (speed 140), trail pool every 1.2s.
## Phase 2 (60-25% HP): overclock bursts (speed 280 for 0.4s every 2.5s), trail every 0.6s,
##                       4-way spread on overclock activation.
## Phase 3 (<25% HP): continuous overclock, trail every 0.3s, 6-way spread every 1s.
class_name RndPrototypBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED_NORMAL: float = 140.0
const MOVE_SPEED_OVERCLOCK: float = 300.0
const OVERCLOCK_DURATION: float = 0.4
const OVERCLOCK_COOLDOWN_P2: float = 2.5
const OVERCLOCK_COOLDOWN_P3: float = 0.0  ## continuous in P3

const TRAIL_INTERVAL_P1: float = 1.2
const TRAIL_INTERVAL_P2: float = 0.6
const TRAIL_INTERVAL_P3: float = 0.3
const TRAIL_POOL_DAMAGE_PER_SEC: float = 10.0
const TRAIL_POOL_RADIUS: float = 35.0
const TRAIL_POOL_DURATION: float = 5.0

const PROJ_SPEED: float  = 260.0
const PROJ_DAMAGE: float = 11.0

const _PROJ_SCENE := preload("res://scenes/weapons/enemy_projectile.tscn")

var _phase: int = 1
var _trail_timer: float = 1.0
var _overclock_timer: float = 2.0
var _overclock_elapsed: float = 0.0
var _is_overclocked: bool = false
var _shoot_timer: float = 1.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("rnd_prototyp_boss")
	_add_boss_hitbox(16.0, 130.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "R&D-PROTOTYP")
	SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = _status_component != null and _status_component._active.get(StatusEffectData.StatusType.FROZEN, false)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _is_overclocked:
		_overclock_elapsed += delta
		if _overclock_elapsed >= OVERCLOCK_DURATION:
			_is_overclocked = false

	var current_speed := MOVE_SPEED_OVERCLOCK if _is_overclocked else MOVE_SPEED_NORMAL
	var dir := get_navigation_direction_to_player()
	if dir.length_squared() > 0.001:
		velocity = dir * current_speed * move_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_trail_timer -= delta
	if _trail_timer <= 0.0:
		_trail_timer = _trail_interval_for_phase()
		_spawn_trail_pool()

	if _phase >= 2:
		if not _is_overclocked:
			_overclock_timer -= delta
			if _overclock_timer <= 0.0:
				_overclock_timer = OVERCLOCK_COOLDOWN_P2 if _phase == 2 else 1.5
				_activate_overclock()

	if _phase == 3:
		_shoot_timer -= delta
		if _shoot_timer <= 0.0:
			_shoot_timer = 1.0
			_fire_spread(6)


func _trail_interval_for_phase() -> float:
	match _phase:
		3: return TRAIL_INTERVAL_P3
		2: return TRAIL_INTERVAL_P2
		_: return TRAIL_INTERVAL_P1


func _spawn_trail_pool() -> void:
	var pool := Node2D.new()
	var vfx_node := _PoolVisual.new(TRAIL_POOL_RADIUS)
	pool.add_child(vfx_node)
	if not EnemyBase.spawn_into_scene(get_tree(), pool):
		return
	pool.global_position = global_position

	var tick_timer := Timer.new()
	tick_timer.wait_time = 0.4
	tick_timer.autostart = true
	pool.add_child(tick_timer)
	tick_timer.timeout.connect(func() -> void:
		if not is_instance_valid(pool):
			return
		var players := PlayerQueryCache.get_players()
		if players.is_empty():
			var single := PlayerQueryCache.get_player()
			if single:
				players = [single]
		for p in players:
			if not is_instance_valid(p) or not (p is Node2D):
				continue
			if (p as Node2D).global_position.distance_to(pool.global_position) <= TRAIL_POOL_RADIUS:
				if p.has_method("take_damage"):
					## SWARM-BUG-04: Player-Pfad + is_dot=true (kein I-Frame/Hurt-State pro Tick).
					p.take_damage(TRAIL_POOL_DAMAGE_PER_SEC * 0.4, pool, true)
	)

	var lifetime_timer := Timer.new()
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = TRAIL_POOL_DURATION
	lifetime_timer.timeout.connect(pool.queue_free)
	pool.add_child(lifetime_timer)
	lifetime_timer.start()


func _activate_overclock() -> void:
	_is_overclocked = true
	_overclock_elapsed = 0.0
	_fire_spread(4)


func _fire_spread(count: int) -> void:
	for i in range(count):
		var angle := (float(i) / float(count)) * TAU
		var proj: Node = _PROJ_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), PROJ_DAMAGE * outgoing_damage_multiplier, PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_overclock_timer = 1.0
		SFX.play("boss_fleshtek_phase2", -2.0)
	elif _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		SFX.play("boss_fleshtek_phase3", -2.0)


class _PoolVisual extends Node2D:
	var _radius: float
	func _init(r: float) -> void:
		_radius = r
	func _draw() -> void:
		## SWARM-UX-03: hostile Zone in Telegraph-Rot statt Gruen (Gruen = Heilung).
		draw_circle(Vector2.ZERO, _radius, Color(UITheme.TELEGRAPH_HOSTILE, 0.25))
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 24, Color(UITheme.TELEGRAPH_HOSTILE_RING, 0.6), 2.0)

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

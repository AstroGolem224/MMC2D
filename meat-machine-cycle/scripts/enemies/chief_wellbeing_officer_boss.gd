## chief_wellbeing_officer_boss.gd — Chief Wellbeing Officer Boss (06 FleshTek Lab, Boss2)
## Phase 1 (>60% HP): spawns toxic pools every 4s, melee chase.
## Phase 2 (60-25% HP): toxic pool + projectile spread every 2.5s, heals 1% per active pool per tick.
## Phase 3 (<25% HP): rapid toxic spread every 1.5s, all pools pulse damage, continuous regen.
##
## Toxic pool: spawns a ToxicPool (Area2D with timer) that damages player on overlap.
class_name ChiefWellbeingOfficerBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED: float  = 75.0
const PROJ_SPEED: float  = 200.0
const PROJ_DAMAGE: float = 11.0

const POOL_COOLDOWN_P1: float = 4.0
const POOL_COOLDOWN_P2: float = 2.5
const POOL_COOLDOWN_P3: float = 1.5
const POOL_DURATION:    float = 8.0
const POOL_DAMAGE_PER_SEC: float = 8.0
const POOL_RADIUS:      float = 55.0

const HEAL_PER_POOL_PER_SEC: float = 0.005

const _PROJ_SCENE := preload("res://scenes/weapons/lab_boss_projectile.tscn")

var _phase: int = 1
var _pool_timer: float = 2.0
var _active_pools: Array[Node2D] = []


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("chief_wellbeing_officer_boss")
	_add_boss_hitbox(18.0, 110.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "CHIEF WELLBEING OFFICER")
	SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	# M5-Politur: Boss-AI (Bewegung/Pools/Heal/Spread) host-autoritativ. Client-Puppet macht nur
	# die Sprite-Animation — sonst lokale Toxic-Pools + Heal auf der Client-HP-Kopie (Host-Bruch).
	if CoopManager.is_coop() and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if target and is_instance_valid(target):
		velocity = get_navigation_direction_to_player() * MOVE_SPEED * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_pool_timer -= delta
	if _pool_timer <= 0.0:
		_pool_timer = _pool_cooldown_for_phase()
		_spawn_toxic_pool()
		if _phase >= 2:
			_fire_toxic_spread()

	if _phase >= 2 and health_component:
		var valid_pool_count := 0
		for p in _active_pools:
			if is_instance_valid(p):
				valid_pool_count += 1
		if valid_pool_count > 0:
			health_component.heal(health_component.max_hp * HEAL_PER_POOL_PER_SEC * float(valid_pool_count) * delta)

	_active_pools = _active_pools.filter(func(p): return is_instance_valid(p))


func _pool_cooldown_for_phase() -> float:
	match _phase:
		3: return POOL_COOLDOWN_P3
		2: return POOL_COOLDOWN_P2
		_: return POOL_COOLDOWN_P1


func _spawn_toxic_pool() -> void:
	var pool := Node2D.new()
	var _visual := _PoolVisual.new(POOL_RADIUS)
	pool.add_child(_visual)
	if not EnemyBase.spawn_into_scene(get_tree(), pool):
		return
	pool.global_position = global_position + Vector2(randf_range(-80.0, 80.0), randf_range(-80.0, 80.0))
	_active_pools.append(pool)
	# M5-Politur: draw-only Client-Replik (Schaden bleibt host-autoritativ über die echte Pool-Timer).
	if CoopManager.is_coop() and CoopManager.is_host():
		var arena := get_tree().get_first_node_in_group("wave_arena")
		if arena and arena.has_method("_coop_spawn_effect_class"):
			arena.call("_coop_spawn_effect_class", "res://scripts/weapons/boss_hazard_visual.gd", pool.global_position, {
				"radius": POOL_RADIUS,
				"fill_color": Color(UITheme.TELEGRAPH_HOSTILE, 0.28),
				"ring_color": Color(UITheme.TELEGRAPH_HOSTILE_RING, 0.65),
				"ring_segments": 32,
				"lifetime": POOL_DURATION,
			})

	## Periodic damage tick every 0.4s
	pool.name = "Toxische Pfütze"
	var tick_timer := Timer.new()
	tick_timer.wait_time = 0.4
	tick_timer.autostart = true
	pool.add_child(tick_timer)
	tick_timer.timeout.connect(func() -> void:
		if not is_instance_valid(pool):
			return
		if CoopManager and not CoopManager.should_simulate():
			return
		for p in EnemyBase.get_live_players():
			if p.global_position.distance_to(pool.global_position) <= POOL_RADIUS:
				if p.has_method("take_damage"):
					## SWARM-BUG-04: Player-Pfad + is_dot=true (kein I-Frame/Hurt-State pro Tick).
					p.take_damage(POOL_DAMAGE_PER_SEC * 0.4, pool, true)
	)

	var lifetime_timer := Timer.new()
	lifetime_timer.one_shot = true
	lifetime_timer.wait_time = POOL_DURATION
	lifetime_timer.timeout.connect(pool.queue_free)
	pool.add_child(lifetime_timer)
	lifetime_timer.start()


func _fire_toxic_spread() -> void:
	var count := 5 if _phase == 2 else 8
	for i in range(count):
		var angle := (float(i) / float(count)) * TAU
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), PROJ_DAMAGE * outgoing_damage_multiplier, PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_pool_timer = 1.5
		SFX.play("boss_fleshtek_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_pool_timer = 0.8
		SFX.play("boss_fleshtek_phase3", -2.0)


## Inline helper — draws a simple semi-transparent circle for the toxic pool.
class _PoolVisual extends Node2D:
	var _radius: float
	func _init(r: float) -> void:
		_radius = r
	func _draw() -> void:
		## SWARM-UX-03: hostile Zone in Telegraph-Rot statt Gruen (Gruen = Heilung).
		draw_circle(Vector2.ZERO, _radius, Color(UITheme.TELEGRAPH_HOSTILE, 0.28))
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 32, Color(UITheme.TELEGRAPH_HOSTILE_RING, 0.65), 2.0)

func _on_died() -> void:
	if EventBus:
		EventBus.boss_died.emit()
	super._on_died()


func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)

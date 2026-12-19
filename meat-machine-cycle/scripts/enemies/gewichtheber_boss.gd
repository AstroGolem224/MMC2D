## gewichtheber_boss.gd — Gewichtheber Boss (08 Gym, Boss3)
## 1800HP tank. Kettlebell slam attacks — AoE ground impact + shockwave projectiles.
##
## Phase 1 (>60% HP): slow chase (speed 55), kettlebell slam every 3.0s (2 shockwaves).
## Phase 2 (60-25% HP): faster (speed 90), double slam every 2.0s (4 shockwaves).
## Phase 3 (<25% HP): speed 130, rapid 3-slam chain every 1.5s (6 shockwaves).
class_name GewichtheberBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED_P1: float = 38.5
const MOVE_SPEED_P2: float = 63.0
const MOVE_SPEED_P3: float = 91.0

const SLAM_COOLDOWN_P1: float = 3.0
const SLAM_COOLDOWN_P2: float = 2.0
const SLAM_COOLDOWN_P3: float = 1.5

const SLAM_DAMAGE: float  = 20.0
const SLAM_PROJ_SPEED: float = 200.0
const SLAM_RADIUS: float  = 80.0   ## AoE radius at slam point
const SLAM_TELEGRAPH: float = 0.8  ## warning ring duration before impact
const CONTACT_DAMAGE: float = 28.0

const _PROJ_SCENE := preload("res://scenes/weapons/enemy_projectile.tscn")

var _phase: int = 1
var _slam_timer: float = 2.0
var _slam_chain_remaining: int = 0
var _slam_chain_timer: float = 0.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("gewichtheber_boss")
	_add_boss_hitbox(CONTACT_DAMAGE, 220.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "GEWICHTHEBER")
	SFX.play("boss_gym_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var tgt := _get_target()
	if tgt:
		velocity = get_navigation_direction_to_player() * _move_speed_for_phase() * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	if _slam_chain_remaining > 0:
		_slam_chain_timer -= delta
		if _slam_chain_timer <= 0.0:
			_do_slam()
			_slam_chain_remaining -= 1
			_slam_chain_timer = 0.25
		return

	_slam_timer -= delta
	if _slam_timer <= 0.0:
		_slam_timer = _slam_cooldown_for_phase()
		_start_slam_chain(_slams_for_phase())


func _move_speed_for_phase() -> float:
	## Basis = CSV (enemy_data.move_speed == P1); P2/P3 als Ratio darauf.
	var base: float = enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else MOVE_SPEED_P1
	match _phase:
		3: return base * (MOVE_SPEED_P3 / MOVE_SPEED_P1)
		2: return base * (MOVE_SPEED_P2 / MOVE_SPEED_P1)
		_: return base


func _slam_cooldown_for_phase() -> float:
	match _phase:
		3: return SLAM_COOLDOWN_P3
		2: return SLAM_COOLDOWN_P2
		_: return SLAM_COOLDOWN_P1


func _slams_for_phase() -> int:
	match _phase:
		3: return 3
		2: return 2
		_: return 1


func _start_slam_chain(count: int) -> void:
	_slam_chain_remaining = count
	_slam_chain_timer = 0.0


func _do_slam() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	# Position einfrieren + Telegraph: Impact erst nach SLAM_TELEGRAPH, sonst
	# spawnen die Shockwaves unvermeidbar direkt auf dem Spieler.
	var slam_pos := tgt.global_position
	_do_slam_telegraphed(slam_pos)


func _do_slam_telegraphed(slam_pos: Vector2) -> void:
	var ring := _spawn_slam_marker(slam_pos)
	await get_tree().create_timer(SLAM_TELEGRAPH).timeout
	if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
		return
	var impact_pos := ring.global_position if is_instance_valid(ring) else slam_pos
	_fire_shockwave(impact_pos)
	_aoe_damage_at(impact_pos, SLAM_RADIUS, SLAM_DAMAGE * outgoing_damage_multiplier)
	SFX.play("enemy_slam", -4.0)


## Pulsierender Warn-Ring am Slam-Punkt (Muster: ceo_mech._create_bomb_marker).
## Räumt sich über den eigenen Tween nach SLAM_TELEGRAPH selbst auf — leakt
## damit auch dann nicht, wenn der Boss während des Telegraphs stirbt.
var _active_markers: Array[Node] = []


func _spawn_slam_marker(pos: Vector2) -> Line2D:
	var root := get_tree().current_scene
	if not root:
		return null
	var ring := Line2D.new()
	ring.global_position = pos
	ring.width = 2.5
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	ring.default_color = Color(1.0, 0.25, 0.0, 0.85 * vfx_scale)
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 20:
		var a := TAU * i / 20.0
		pts.append(Vector2(cos(a), sin(a)) * SLAM_RADIUS)
	ring.points = pts
	root.add_child(ring)
	_active_markers.append(ring)
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	var tw := ring.create_tween().bind_node(ring)
	if reduced_motion:
		tw.tween_interval(SLAM_TELEGRAPH + 0.05)
	else:
		for i in 2:
			tw.tween_property(ring, "modulate:a", 0.2, SLAM_TELEGRAPH * 0.25)
			tw.tween_property(ring, "modulate:a", 1.0, SLAM_TELEGRAPH * 0.25)
		tw.tween_interval(0.05)
	tw.tween_callback(func():
		_active_markers.erase(ring)
		if is_instance_valid(ring):
			ring.queue_free()
	)
	return ring


func _cleanup_markers() -> void:
	for m in _active_markers:
		if is_instance_valid(m):
			m.queue_free()
	_active_markers.clear()


## AoE-Bodenschaden am Slam-Punkt (SLAM_RADIUS war bisher ungenutzt) —
## über target.take_damage, damit die Spieler-Schadenspipeline greift.
func _aoe_damage_at(center: Vector2, radius: float, damage: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	for p in EnemyBase.get_live_players(target):
		if p.global_position.distance_to(center) <= radius and p.has_method("take_damage"):
			p.take_damage(damage, self)


func _fire_shockwave(slam_pos: Vector2) -> void:
	var shockwave_count := 4 if _phase >= 2 else 2
	for i in range(shockwave_count):
		var angle := (float(i) / float(shockwave_count)) * TAU
		var dir := Vector2(cos(angle), sin(angle))
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = slam_pos
		if proj.has_method("launch"):
			proj.launch(dir, SLAM_DAMAGE * outgoing_damage_multiplier, SLAM_PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var simulate: bool = not CoopManager or CoopManager.should_simulate()
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		if simulate:
			_slam_timer = 1.0
		SFX.play("boss_gym_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		if simulate:
			_slam_timer = 0.8
		SFX.play("boss_gym_phase3", -2.0)

func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)


func _exit_tree() -> void:
	_cleanup_markers()
	super._exit_tree()


func _on_died() -> void:
	_cleanup_markers()
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()

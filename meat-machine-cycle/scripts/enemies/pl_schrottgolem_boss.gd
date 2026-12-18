## pl_schrottgolem_boss.gd
## Recycling Mini-Boss — Der Schrottgolem.
## Zusammengeschweisster Schrottkoloss aus Keller-Truemmern.
##
## Phase 1 (>55% HP): Ground Slam AoE every 8s, charge every 12s.
##                    At death: 3 pl_schrottsammler spawn.
## Phase 2 (55-25% HP): Scrap-Magnet — spawn 3 scrap tokens around boss every 10s.
##                    Player must collect them before timer expires; each missed token heals boss.
##                    While magnet is active: boss has 40% damage reduction.
## Phase 3 (<25% HP): Collapse — move speed doubles, drops debris shards every 2s.
##                    Debris shards slow and damage player if stepped on.
class_name PlSchrottgolem
extends EnemyBase

const PHASE2_HP_PCT := 0.55
const PHASE3_HP_PCT := 0.25

const SLAM_INTERVAL: float = 8.0
const SLAM_DAMAGE: float = 35.0
const SLAM_RADIUS: float = 120.0
const SLAM_WINDUP: float = 0.8
const CHARGE_SPEED: float = 250.0
const CHARGE_INTERVAL: float = 12.0
const CHARGE_DURATION: float = 0.6
const DEATH_SPAWN_COUNT: int = 3

const MAGNET_INTERVAL: float = 10.0
const MAGNET_TOKEN_COUNT: int = 3
const MAGNET_TOKEN_RADIUS: float = 140.0
const MAGNET_TOKEN_EXPIRE_TIME: float = 5.0
const MAGNET_HEAL_PER_MISSED: float = 0.04  ## 4% max HP per uncollected token
const MAGNET_RESISTANCE: float = 0.40       ## 40% DR while magnets active

const DEBRIS_INTERVAL_P3: float = 2.0
const DEBRIS_RADIUS: float = 36.0
const DEBRIS_DAMAGE_PER_SEC: float = 10.0
const DEBRIS_DURATION: float = 6.0

const _SCHROTTSAMMLER_SCENE := preload("res://scenes/enemies/06_recycling/pl_schrottsammler.tscn")

const _FRAME_FPS: float = 7.0
var _anim_timer: float = 0.0

var _phase: int = 1
var _slam_timer: float = 0.0
var _charge_timer: float = 0.0
var _charging: bool = false
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_elapsed: float = 0.0
var _slamming: bool = false

var _magnet_timer: float = 6.0
var _magnet_active: bool = false
var _active_tokens: Array[Node2D] = []
var _debris_timer: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("enemy")
	add_to_group("boss")
	if health_component:
		if not health_component.died.is_connected(_on_died):
			health_component.died.connect(_on_died)
		if not health_component.health_changed.is_connected(_on_health_changed_phase):
			health_component.health_changed.connect(_on_health_changed_phase)
	if EventBus and health_component:
		EventBus.boss_spawned.emit(self, health_component.max_hp, "SCHROTTGOLEM")


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not _get_target():
		return

	_slam_timer += delta
	_charge_timer += delta

	if _slamming:
		return

	if _charging:
		_charge_elapsed += delta
		velocity = _charge_dir * CHARGE_SPEED * move_speed_multiplier * decoration_speed_multiplier
		move_and_slide()
		if _charge_elapsed >= CHARGE_DURATION:
			_charging = false
		return

	## Phase 2: Scrap-Magnet
	if _phase >= 2:
		_magnet_timer -= delta
		if _magnet_timer <= 0.0 and not _magnet_active:
			_magnet_timer = MAGNET_INTERVAL
			_activate_scrap_magnet()

	## Phase 3: Collapse debris trail
	if _phase == 3:
		_debris_timer -= delta
		if _debris_timer <= 0.0:
			_debris_timer = DEBRIS_INTERVAL_P3
			_spawn_debris_shard()

	if _slam_timer >= SLAM_INTERVAL:
		_slam_timer = 0.0
		_ground_slam()
		return

	if _charge_timer >= CHARGE_INTERVAL and _get_target():
		_charge_timer = 0.0
		_start_charge()
		return

	var spd: float = enemy_data.move_speed if enemy_data else 55.0
	if _phase == 3:
		spd *= 2.0
	var dir := get_navigation_direction_to_player()
	velocity = dir * spd * move_speed_multiplier * decoration_speed_multiplier
	move_and_slide()
	_flip_sprite(dir)


func _start_charge() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	_charging = true
	_charge_elapsed = 0.0
	_charge_dir = global_position.direction_to(tgt.global_position)
	if sprite and not (SettingsManager and SettingsManager.get_reduced_motion()):
		modulate = Color(1.0, 0.6, 0.3)
		var tw := create_tween()
		tw.tween_property(self, "modulate", Color.WHITE, CHARGE_DURATION)


func _ground_slam() -> void:
	_slamming = true
	if sprite and not (SettingsManager and SettingsManager.get_reduced_motion()):
		modulate = Color(1.0, 0.3, 0.2)
	await get_tree().create_timer(SLAM_WINDUP).timeout
	if not is_instance_valid(self) or not is_inside_tree() or (health_component and health_component.is_dead):
		return
	_slamming = false
	modulate = Color.WHITE
	if not CoopManager or CoopManager.should_simulate():
		for p in EnemyBase.get_live_players():
			if global_position.distance_to(p.global_position) <= SLAM_RADIUS:
				if p.has_method("take_damage"):
					p.take_damage(SLAM_DAMAGE * outgoing_damage_multiplier, self)
	_spawn_slam_vfx()


func _exit_tree() -> void:
	for token in _active_tokens:
		if is_instance_valid(token):
			token.queue_free()
	_active_tokens.clear()
	if health_component and health_component.health_changed.is_connected(_on_health_changed_phase):
		health_component.health_changed.disconnect(_on_health_changed_phase)
	super._exit_tree()


func _spawn_slam_vfx() -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var ring := _SlamRingVFX.new(SLAM_RADIUS)
	if not EnemyBase.spawn_into_scene(get_tree(), ring):
		return
	ring.global_position = global_position
	ring.scale = Vector2(0.25, 0.25)
	ring.modulate.a = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(ring, "modulate:a", 0.0, 0.55)
	tw.chain().tween_callback(ring.queue_free)


## ─── Scrap-Magnet Mechanic ───

func _activate_scrap_magnet() -> void:
	_magnet_active = true
	## SWARM-BUG-05: Magnet-Resistenz auf dem Special-Slot — kollidiert nicht
	## mehr mit dem Status-System.
	special_damage_multiplier = 1.0 - MAGNET_RESISTANCE
	_active_tokens.clear()
	## Expire-Timer VOR der Spawn-Schleife starten: schlägt ein Token-Spawn fehl
	## (current_scene null) und wir brechen mit return ab, muss der Magnet-Zustand
	## trotzdem garantiert wieder aufgelöst werden — sonst bliebe der Boss dauerhaft
	## resistent (R2-STAB-02 Review-Fix).
	get_tree().create_timer(MAGNET_TOKEN_EXPIRE_TIME).timeout.connect(_deactivate_scrap_magnet)
	## Spawn tokens around the boss — player must step on them
	for i in MAGNET_TOKEN_COUNT:
		var angle := (float(i) / float(MAGNET_TOKEN_COUNT)) * TAU
		var tpos := global_position + Vector2(cos(angle), sin(angle)) * MAGNET_TOKEN_RADIUS
		if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(tpos, 24.0):
			tpos = WrapMapData.active_map_data.find_safe_near_position(global_position, MAGNET_TOKEN_RADIUS * 0.6, MAGNET_TOKEN_RADIUS * 1.3, 24.0)
		var token := _ScrapToken.new(self)
		if not EnemyBase.spawn_into_scene(get_tree(), token):
			return
		token.global_position = tpos
		_active_tokens.append(token)


func _deactivate_scrap_magnet() -> void:
	var missed := 0
	for token in _active_tokens:
		if is_instance_valid(token):
			token.queue_free()
			missed += 1
	_active_tokens.clear()
	if not is_inside_tree():
		return
	_magnet_active = false
	special_damage_multiplier = 1.0
	if missed > 0 and health_component:
		health_component.heal(health_component.max_hp * MAGNET_HEAL_PER_MISSED * float(missed))


## Called by token when player collects it
func _on_token_collected(token: Node2D) -> void:
	_active_tokens.erase(token)
	if _active_tokens.is_empty() and _magnet_active:
		_magnet_active = false
		special_damage_multiplier = 1.0


## ─── Collapse Debris ───

func _spawn_debris_shard() -> void:
	var pool := Node2D.new()
	pool.name = "Schrottfeld"
	var vfx_node := _DebrisVisual.new(DEBRIS_RADIUS)
	pool.add_child(vfx_node)
	if not EnemyBase.spawn_into_scene(get_tree(), pool):
		return
	pool.global_position = global_position

	var tick := Timer.new()
	tick.wait_time = 0.4
	tick.autostart = true
	pool.add_child(tick)
	tick.timeout.connect(func() -> void:
		if not is_instance_valid(pool):
			return
		if CoopManager and not CoopManager.should_simulate():
			return
		for p in EnemyBase.get_live_players():
			if p.global_position.distance_to(pool.global_position) <= DEBRIS_RADIUS:
				if p.has_method("take_damage"):
					## SWARM-BUG-04: Player-Pfad + is_dot=true (kein I-Frame/Hurt-State pro Tick).
					p.take_damage(DEBRIS_DAMAGE_PER_SEC * 0.4, pool, true)
	)
	var lifetime := Timer.new()
	lifetime.one_shot = true
	lifetime.wait_time = DEBRIS_DURATION
	lifetime.timeout.connect(pool.queue_free)
	pool.add_child(lifetime)
	lifetime.start()


## ─── Phase Transitions ───

func _on_health_changed_phase(_old_hp: float, current_hp: float, max_hp: float) -> void:
	if EventBus:
		EventBus.boss_hp_changed.emit(current_hp, max_hp)
	if max_hp <= 0.0 or current_hp <= 0.0:
		return
	var pct := current_hp / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_magnet_timer = 2.0
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_debris_timer = 1.0
		_slam_timer = SLAM_INTERVAL - 2.0  ## Faster first slam in collapse mode


func _on_died() -> void:
	## Schrottsammler vor super._on_died() spawnen — danach wird self gefreed.
	_spawn_death_schrottsammler()
	if EventBus and (not CoopManager or CoopManager.should_simulate()):
		EventBus.boss_died.emit()
	super._on_died()


func _spawn_death_schrottsammler() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	var scene := get_tree().current_scene
	if not scene:
		return
	for i in DEATH_SPAWN_COUNT:
		var schrott := _SCHROTTSAMMLER_SCENE.instantiate()
		var offset := Vector2(randf_range(-60, 60), randf_range(-60, 60))
		schrott.position = global_position + offset
		SceneHelper.add_child_deferred_safe(scene, schrott)


func _tick_sprite_anim(delta: float) -> void:
	var spr := sprite as Sprite2D
	if not is_instance_valid(spr) or spr.hframes <= 0:
		return
	_anim_timer += delta
	if _anim_timer < 1.0 / _FRAME_FPS:
		return
	_anim_timer -= 1.0 / _FRAME_FPS
	# 3x3-Walk-Loop-Sheet (2026-06-12): alle 9 Frames sind EIN Zyklus, keine
	# State-Rows mehr (alt: Row 0 walk / Row 1 slam / Row 2 Kollaps).
	spr.frame = (spr.frame + 1) % maxi(spr.hframes * spr.vframes, 1)


func _acquire_target() -> void:
	var player := get_nearest_live_player()
	if player:
		target = player


func _flip_sprite(dir: Vector2) -> void:
	if sprite and sprite is Sprite2D:
		(sprite as Sprite2D).flip_h = dir.x < 0.0


## ─── Inline Nodes ───

## Collectible scrap token — glows gold, disappears when any player steps on it.
class _ScrapToken extends Node2D:
	const COLLECT_RADIUS: float = 28.0
	const COLLECT_RADIUS_SQ: float = COLLECT_RADIUS * COLLECT_RADIUS
	var _golem: PlSchrottgolem = null
	var _pulse: float = 0.0
	var _redraw_accum: float = 0.0

	func _init(owner_golem: PlSchrottgolem = null) -> void:
		_golem = owner_golem

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		_pulse += delta * 3.0
		_redraw_accum += delta
		if _redraw_accum >= 0.05:
			_redraw_accum = 0.0
			queue_redraw()
		if CoopManager and not CoopManager.should_simulate():
			return
		for p in EnemyBase.get_live_players():
			if global_position.distance_squared_to(p.global_position) <= COLLECT_RADIUS_SQ:
				var golem := _golem
				if not is_instance_valid(golem):
					golem = get_tree().get_first_node_in_group("boss") as PlSchrottgolem
				if golem and is_instance_valid(golem):
					golem._on_token_collected(self)
				queue_free()
				return

	func _draw() -> void:
		var alpha := 0.6 + sin(_pulse) * 0.3
		draw_circle(Vector2.ZERO, COLLECT_RADIUS * 0.6, Color(1.0, 0.85, 0.1, alpha))
		draw_arc(Vector2.ZERO, COLLECT_RADIUS, 0.0, TAU, 16, Color(1.0, 0.7, 0.0, 0.9), 2.5)


## Expanding shockwave ring for PlSchrottgolem ground slam.
class _SlamRingVFX extends Node2D:
	var _radius: float
	func _init(r: float) -> void:
		_radius = r
		z_as_relative = false
		z_index = -4092
	func _draw() -> void:
		draw_circle(Vector2.ZERO, _radius, Color(1.0, 0.35, 0.12, 0.25))
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 40, Color(1.0, 0.55, 0.15, 0.92), 4.0)


## Debris shard — dark metal visual with orange glow.
class _DebrisVisual extends Node2D:
	var _radius: float
	func _init(r: float) -> void:
		_radius = r
	func _draw() -> void:
		draw_circle(Vector2.ZERO, _radius, Color(0.25, 0.15, 0.05, 0.60))
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 12, Color(0.9, 0.4, 0.1, 0.7), 2.0)

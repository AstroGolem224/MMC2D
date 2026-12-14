## mainframe_cluster_boss.gd — Mainframe-Cluster Boss (02 Server-Schlauch, sole boss)
## Simulates 3 synchronized server racks via rapid-triple-burst firing pattern.
## Phase 1 (>60% HP): triple-burst aimed cone (3x3 shots, 0.15s apart), 2.5s cooldown.
## Phase 2 (60-25% HP): triple-burst + 3-way spread + spawns ds_datenpaket every 5s.
## Phase 3 (<25% HP): 8-way rotating burst every 1.2s, continuous packet spawns.
class_name MainframeClusterBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const MOVE_SPEED: float = 70.0
const PROJ_SPEED: float = 260.0

const BURST_COOLDOWN_P1: float = 2.5
const BURST_COOLDOWN_P2: float = 2.0
const BURST_COOLDOWN_P3: float = 1.2

const BURST_DAMAGE: float = 13.75
const SPREAD_DAMAGE: float = 11.25
const BURST_SPREAD_RAD: float = 0.22  ## ~12.5 degrees per rack

const SPAWN_INTERVAL_P2: float = 5.0

const _PROJ_SCENE := preload("res://scenes/weapons/server_enemy_projectile.tscn")
const _PACKET_SCENE := preload("res://scenes/enemies/09_cloud/ds_datenpaket.tscn")

var _phase: int = 1
var _burst_timer: float = 2.0
var _spawn_timer: float = 4.0
var _sub_burst_count: int = 0
var _sub_burst_timer: float = 0.0
var _sub_burst_active: bool = false
var _rotation_offset: float = 0.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("mainframe_cluster_boss")
	_add_boss_hitbox()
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "MAINFRAME-CLUSTER")
	SFX.play("boss_server_spawn", -2.0)


func _add_boss_hitbox() -> void:
	var hb := Hitbox.new()
	hb.damage = enemy_data.damage_on_contact if enemy_data else 14.0
	hb.knockback_force = 100.0
	hb.source_is_player = false
	var shape := RectangleShape2D.new()
	shape.size = Vector2(52.0, 52.0)
	var col := CollisionShape2D.new()
	col.shape = shape
	hb.add_child(col)
	add_child(hb)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	var is_frozen: bool = _status_component != null and _status_component._active.get(StatusEffectData.StatusType.FROZEN, false)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	## Slow drift toward player
	if target and is_instance_valid(target):
		var dir := (target.global_position - global_position).normalized()
		velocity = dir * MOVE_SPEED * move_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	## Sub-burst sequencing (fires rack 1, rack 2, rack 3 in 0.15s steps)
	if _sub_burst_active:
		_sub_burst_timer -= delta
		if _sub_burst_timer <= 0.0:
			_fire_rack_shot()
			_sub_burst_count += 1
			if _sub_burst_count >= 3:
				_sub_burst_active = false
			else:
				_sub_burst_timer = 0.15
		return

	_burst_timer -= delta
	if _burst_timer <= 0.0:
		_begin_burst()

	if _phase >= 2:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_timer = SPAWN_INTERVAL_P2
			_spawn_packet()

	if _phase == 3:
		_rotation_offset += delta * 1.5


func _begin_burst() -> void:
	_burst_timer = _burst_cooldown()
	_sub_burst_count = 0
	_sub_burst_active = true
	_sub_burst_timer = 0.0
	if _phase == 3:
		_fire_rotating_ring()
	else:
		_fire_rack_shot()
		_sub_burst_count = 1
		_sub_burst_timer = 0.15


func _fire_rack_shot() -> void:
	if not target or not is_instance_valid(target):
		return
	var base_dir := global_position.direction_to(target.global_position)
	var rack_angle := (float(_sub_burst_count) - 1.0) * BURST_SPREAD_RAD
	for sign_val: int in [-1, 0, 1]:
		var angle := base_dir.angle() + rack_angle + sign_val * 0.18
		var dir := Vector2(cos(angle), sin(angle))
		_fire_projectile(dir, BURST_DAMAGE)


func _fire_rotating_ring() -> void:
	for i in range(8):
		var angle := _rotation_offset + (float(i) / 8.0) * TAU
		_fire_projectile(Vector2(cos(angle), sin(angle)), SPREAD_DAMAGE)


func _fire_projectile(dir: Vector2, dmg: float) -> void:
	var proj: Node = _PROJ_SCENE.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), proj):
		return
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _spawn_packet() -> void:
	var packet: Node = _PACKET_SCENE.instantiate()
	if not EnemyBase.spawn_into_scene(get_tree(), packet):
		return
	var angle := randf_range(0.0, TAU)
	packet.global_position = global_position + Vector2(cos(angle), sin(angle)) * 120.0


func _burst_cooldown() -> float:
	match _phase:
		2: return BURST_COOLDOWN_P2
		3: return BURST_COOLDOWN_P3
		_: return BURST_COOLDOWN_P1


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_burst_timer = 1.0
		_spawn_timer = 3.0
		SFX.play("boss_server_phase2", -2.0)
	elif _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_burst_timer = 0.8
		SFX.play("boss_server_phase3", -2.0)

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

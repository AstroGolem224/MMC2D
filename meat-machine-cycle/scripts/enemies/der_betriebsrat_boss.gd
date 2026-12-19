## der_betriebsrat_boss.gd — Der Betriebsrat Boss (05 FleshTek Lab, Boss 1)
## Bureaucratic single-sprite boss. Entered before CWO/Agile in the 3-phase sequence.
##
## Phase 1 (>50% HP): melee chase, fires "Antrag"-Projektil-Ring alle 4s (8 Richtungen).
## Phase 2 (<=50% HP): schnellere Verfolgung, Ring-Cooldown 2.5s (12 Projektile) +
##                     zusaetzlicher 3-fach Spread direkt auf den Spieler.
class_name DerBetriebsratBoss
extends EnemyBase

@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT: float = 0.5

const MOVE_SPEED_P1: float = 70.0
const MOVE_SPEED_P2: float = 95.0

const PROJ_SPEED: float   = 190.0
const PROJ_DAMAGE: float  = 10.0

const RING_COOLDOWN_P1: float = 4.0
const RING_COOLDOWN_P2: float = 2.5
const RING_COUNT_P1: int = 8
const RING_COUNT_P2: int = 12

const SPREAD_COOLDOWN_P2: float = 3.0
const SPREAD_COUNT: int = 3
const SPREAD_ANGLE: float = 0.35  ## ±0.35 rad fan

const _PROJ_SCENE := preload("res://scenes/weapons/lab_boss_projectile.tscn")

var _phase: int = 1
var _ring_timer: float = 2.0
var _spread_timer: float = 3.0
var _anim_timer: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("der_betriebsrat_boss")
	_add_boss_hitbox(16.0, 110.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "DER BETRIEBSRAT")
	if SFX and SFX.has_sound("boss_fleshtek_spawn"):
		SFX.play("boss_fleshtek_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var speed: float = MOVE_SPEED_P2 if _phase == 2 else MOVE_SPEED_P1
	if target and is_instance_valid(target):
		velocity = get_navigation_direction_to_player() * speed * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_ring_timer -= delta
	if _ring_timer <= 0.0:
		_ring_timer = RING_COOLDOWN_P2 if _phase == 2 else RING_COOLDOWN_P1
		_fire_ring()

	if _phase == 2:
		_spread_timer -= delta
		if _spread_timer <= 0.0:
			_spread_timer = SPREAD_COOLDOWN_P2
			_fire_spread_at_player()


func _fire_ring() -> void:
	var count: int = RING_COUNT_P2 if _phase == 2 else RING_COUNT_P1
	for i in range(count):
		var angle: float = (float(i) / float(count)) * TAU
		_spawn_projectile(Vector2(cos(angle), sin(angle)))


func _fire_spread_at_player() -> void:
	if not (target and is_instance_valid(target)):
		return
	var base_dir := (target.global_position - global_position).normalized()
	var base_angle := base_dir.angle()
	for i in range(SPREAD_COUNT):
		var offset: float = ((float(i) - (SPREAD_COUNT - 1) * 0.5) / float(SPREAD_COUNT - 1)) * SPREAD_ANGLE * 2.0
		var dir := Vector2(cos(base_angle + offset), sin(base_angle + offset))
		_spawn_projectile(dir)


func _spawn_projectile(dir: Vector2) -> void:
	var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
	if proj == null:
		proj = _PROJ_SCENE.instantiate() as Node2D
	if not EnemyBase.spawn_into_scene(get_tree(), proj):
		return
	proj.global_position = global_position
	if proj.has_method("launch"):
		proj.launch(dir, PROJ_DAMAGE * outgoing_damage_multiplier, PROJ_SPEED)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_ring_timer = 1.0
		_spread_timer = 1.5
		if SFX and SFX.has_sound("boss_fleshtek_phase2"):
			SFX.play("boss_fleshtek_phase2", -2.0)


func _on_died() -> void:
	if EventBus:
		EventBus.boss_died.emit()
	super._on_died()


func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite) or _boss_sprite.hframes <= 0:
		return
	_anim_timer += delta
	if _anim_timer >= 0.15:
		_anim_timer -= 0.15
		var target_row: int = _phase - 1  # row 0 = phase 1, row 1 = phase 2
		@warning_ignore("integer_division")
		var current_row: int = _boss_sprite.frame / _boss_sprite.hframes
		if current_row != target_row:
			_boss_sprite.frame = target_row * _boss_sprite.hframes
		else:
			var col: int = _boss_sprite.frame % _boss_sprite.hframes
			_boss_sprite.frame = target_row * _boss_sprite.hframes + (col + 1) % _boss_sprite.hframes

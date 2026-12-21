## abteilungsleiter_boss.gd — Der Abteilungsleiter Boss (01 Office, Boss 2)
## Melee rush boss. Charges player, summons underlings.
## Phase 1 (>60% HP): charge every 3.0s, spawn 2 cubicle_drones every 7.0s.
## Phase 2 (60-25% HP): charge every 1.8s, spawn corpo_agents every 5.0s.
## Phase 3 (<25% HP): enraged — charge every 1.0s, no summons, +40% speed.
class_name AbteilungsleiterBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.60
const PHASE3_HP_PCT := 0.25

const CHARGE_SPEED: float = 340.0
const CHARGE_SPEED_P3: float = 480.0
const CHARGE_DURATION: float = 0.45
const CHASE_SPEED: float = 110.0

const CHARGE_COOLDOWN_P1: float = 3.0
const CHARGE_COOLDOWN_P2: float = 1.8
const CHARGE_COOLDOWN_P3: float = 1.0

const SPAWN_INTERVAL_P1: float = 7.0
const SPAWN_INTERVAL_P2: float = 5.0
const SPAWN_COUNT_P1: int = 2
const SPAWN_COUNT_P2: int = 3

const _DRONE_SCENE := preload("res://scenes/enemies/01_office/cubicle_drone.tscn")
const _AGENT_SCENE := preload("res://scenes/enemies/01_office/corpo_agent.tscn")

var _phase: int = 1
var _charge_timer: float = 1.5
var _spawn_timer: float = 4.0
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_elapsed: float = 0.0
var _is_charging: bool = false

## Kinetischer Stretch-VFX ("Kopf-voraus"): Sprite wird beim Charge/Phasenwechsel
## in die Bewegungsachse gezogen und federt zurueck.
var _base_sprite_scale: Vector2 = Vector2.ONE
var _stretch_tween: Tween = null


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("boss")
	add_to_group("abteilungsleiter_boss")
	if is_instance_valid(_boss_sprite):
		_base_sprite_scale = _boss_sprite.scale
	_add_boss_hitbox(15.0, 200.0)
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
		EventBus.boss_spawned.emit(self, health_component.max_hp, "DER ABTEILUNGSLEITER")
	SFX.play("boss_ceo_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	## Decoration-Pass-through/Slow laeuft jetzt zentral aus EnemyBase._process — kein Call hier noetig.
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		return

	_charge_timer -= delta

	if _is_charging:
		_charge_elapsed += delta
		velocity = _charge_dir * (_charge_speed_for_phase()) * decoration_speed_multiplier
		move_and_slide()
		if _charge_elapsed >= CHARGE_DURATION:
			_is_charging = false
			_charge_elapsed = 0.0
		return

	## Chase player between charges
	if target and is_instance_valid(target):
		var dir := get_navigation_direction_to_player()
		velocity = dir * CHASE_SPEED * move_speed_multiplier * decoration_speed_multiplier
		move_and_slide()
	else:
		velocity = Vector2.ZERO

	## Trigger charge
	if _charge_timer <= 0.0:
		_start_charge()

	## Summon underlings (phases 1 and 2 only)
	if _phase < 3:
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_underlings()
			_spawn_timer = SPAWN_INTERVAL_P2 if _phase == 2 else SPAWN_INTERVAL_P1


func _charge_speed_for_phase() -> float:
	return CHARGE_SPEED_P3 if _phase == 3 else CHARGE_SPEED


func _start_charge() -> void:
	_charge_timer = _charge_cooldown_for_phase()
	if target and is_instance_valid(target):
		if has_line_of_sight_to_player():
			_charge_dir = (target.global_position - global_position).normalized()
		else:
			_charge_dir = get_navigation_direction_to_player()
	else:
		_charge_dir = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)).normalized()
	_is_charging = true
	_charge_elapsed = 0.0
	_play_charge_stretch()


## Kinetischer Stretch: Sprite ruckt in die Charge-Achse gestreckt und federt zurueck
## ("Kopf-voraus"-Effekt). Stretch entlang der dominanten Bewegungsachse.
func _play_charge_stretch() -> void:
	if not is_instance_valid(_boss_sprite):
		return
	if _stretch_tween and _stretch_tween.is_valid():
		_stretch_tween.kill()
	var bs := _base_sprite_scale
	if SettingsManager and SettingsManager.get_reduced_motion():
		_boss_sprite.scale = bs
		return
	var stretched: Vector2
	if absf(_charge_dir.x) >= absf(_charge_dir.y):
		stretched = Vector2(bs.x * 1.5, bs.y * 0.72)
	else:
		stretched = Vector2(bs.x * 0.72, bs.y * 1.5)
	_boss_sprite.scale = stretched
	_stretch_tween = create_tween().bind_node(self)
	_stretch_tween.tween_property(_boss_sprite, "scale", bs, CHARGE_DURATION + 0.12) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## Kurzer Scale-Pop beim Phasenwechsel (Eskalations-Juice).
func _pop_on_phase() -> void:
	if not is_instance_valid(_boss_sprite):
		return
	if _stretch_tween and _stretch_tween.is_valid():
		_stretch_tween.kill()
	var bs := _base_sprite_scale
	if SettingsManager and SettingsManager.get_reduced_motion():
		_boss_sprite.scale = bs
		return
	_boss_sprite.scale = bs * 1.25
	_stretch_tween = create_tween().bind_node(self)
	_stretch_tween.tween_property(_boss_sprite, "scale", bs, 0.35) \
		.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _charge_cooldown_for_phase() -> float:
	match _phase:
		2: return CHARGE_COOLDOWN_P2
		3: return CHARGE_COOLDOWN_P3
		_: return CHARGE_COOLDOWN_P1


func _spawn_underlings() -> void:
	var scene: PackedScene = _AGENT_SCENE if _phase == 2 else _DRONE_SCENE
	var count: int = SPAWN_COUNT_P2 if _phase == 2 else SPAWN_COUNT_P1
	# LOWEND-R4-02: Minion-Spawns respektieren das Arena-Population-Cap (LOW-Preset).
	# Boss kann ausserhalb einer WaveArenaMain existieren -> dann kein Cap.
	var arena := get_tree().get_first_node_in_group("wave_arena")
	if arena and arena.has_method("free_enemy_slots"):
		count = mini(count, arena.free_enemy_slots())
	if count <= 0:
		return
	for i in range(count):
		var enemy: Node = scene.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), enemy):
			return
		var angle := (float(i) / float(count)) * TAU
		enemy.global_position = global_position + Vector2(cos(angle), sin(angle)) * 80.0


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		_charge_timer = 0.8
		_spawn_timer = 2.0
		_pop_on_phase()
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		_charge_timer = 0.5
		_is_charging = false
		_pop_on_phase()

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

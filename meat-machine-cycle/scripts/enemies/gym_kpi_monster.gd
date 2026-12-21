## gym_kpi_monster.gd
## Scaling tank. Upgrades every 30s through Q1→Q2→Q3→Q4.
## HP pool grows each quarter; current HP preserved (no auto-heal).
## Q4: shockwave AoE (40px, 10 dmg) on every step.
## FROZEN pauses the quarter timer.
class_name GymKpiMonster
extends EnemyBase

const QUARTER_INTERVAL: float = 30.0

## Walk-cycle animation: 3x3-Loop-Sheet (gym_kpi_monster_3x3_256), alle 9 Frames aktiv.
const WALK_FRAMES: int = 9
const WALK_FRAME_INTERVAL: float = 0.11
@onready var _walk_sprite: Sprite2D = $Sprite2D
var _walk_anim_timer: float = 0.0

## HP, Speed und Schaden skalieren mit jedem Quartal (Briefing: 200→800 HP,
## DMG 20→28 eff. via Mult 1.0→1.4, Speed eskaliert bis 120).
const QUARTERS: Array = [
	{"quarter": 1, "max_hp": 150.0, "speed": 63.0,  "damage_mult": 1.0, "scale_x": 1.0},
	{"quarter": 2, "max_hp": 262.0, "speed": 70.0, "damage_mult": 1.15, "scale_x": 1.25},
	{"quarter": 3, "max_hp": 412.0, "speed": 77.0, "damage_mult": 1.25, "scale_x": 1.5},
	{"quarter": 4, "max_hp": 600.0, "speed": 84.0, "damage_mult": 1.4, "scale_x": 1.8},
]

const SHOCKWAVE_RADIUS: float = 40.0
const SHOCKWAVE_DAMAGE: float = 10.0
const SHOCKWAVE_STEP_DIST: float = 48.0

var _quarter_timer: float = 0.0
var _current_quarter: int = 0  ## 0-indexed (Q1 = index 0)
var _step_accumulator: float = 0.0
var _last_position: Vector2 = Vector2.ZERO
## Instanz-lokales Tempo — enemy_data ist eine GETEILTE .tres-Resource und darf
## nicht mutiert werden (Cross-Instance-Bleed + persistiert über Runs).
var _move_speed: float = 63.0
## Basis-Faktor aus EnemyBase._ready (RunManager-Difficulty/Biom) — Quartals-
## Schaden multipliziert darauf statt ihn zu überschreiben.
var _base_outgoing: float = 1.0


func _ready() -> void:
	super._ready()
	add_to_group(&"wrap_shift_listener")
	_base_outgoing = outgoing_damage_multiplier
	_apply_quarter(_current_quarter, true)
	_last_position = global_position


func on_wrap_world_shift(shift: Vector2) -> void:
	_last_position += shift


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	_tick_walk_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_is_frozen_check()
	if not has_status(StatusEffectData.StatusType.FROZEN):
		_quarter_timer += delta
		if _current_quarter < 3 and _quarter_timer >= QUARTER_INTERVAL:
			_quarter_timer = 0.0
			_upgrade_quarter()

	## Chase player
	var player := _get_target()
	if player:
		var dir := get_navigation_direction_to_player()
		velocity = dir * _move_speed * move_speed_multiplier + knockback_velocity
	else:
		velocity = knockback_velocity
	move_with_fast_path(velocity, delta, false)

	## Q4 step shockwave
	if _current_quarter == 3:
		_step_accumulator += global_position.distance_to(_last_position)
		if _step_accumulator >= SHOCKWAVE_STEP_DIST:
			_step_accumulator = 0.0
			_trigger_shockwave()
	_last_position = global_position


func _is_frozen_check() -> void:
	## Called for side-effect of halting quarter timer — logic already in block above
	pass


func _upgrade_quarter() -> void:
	_current_quarter += 1
	_apply_quarter(_current_quarter, false)


func _apply_quarter(index: int, init: bool) -> void:
	var q: Dictionary = QUARTERS[index]
	var prev_hp: float = 0.0
	if not init:
		prev_hp = health_component.current_hp

	## Scale up max HP without healing — RunManager-/Koop-HP-Skalierung respektieren
	## (wie EnemyBase._ready), KEIN direkter max_hp-Write.
	var hp_mult: float = RunManager.enemy_hp_multiplier if RunManager else 1.0
	if CoopManager and CoopManager.is_coop():
		hp_mult = float(CoopManager.run_state_value("enemy_hp_multiplier", hp_mult)) * CoopManager.hp_scale_factor()
	## Basis aus CSV (enemy_data); QUARTERS-Dict liefert nur noch die Eskalations-
	## RATIOS relativ zu Q1 — so ist die CSV die EINE Balancing-Stellschraube.
	var q1: Dictionary = QUARTERS[0]
	var base_hp: float = enemy_data.max_health if enemy_data and enemy_data.max_health > 0.0 else q1.max_hp
	var base_spd: float = enemy_data.move_speed if enemy_data and enemy_data.move_speed > 0.0 else q1.speed
	health_component.set_max_hp(base_hp * (q.max_hp / q1.max_hp) * hp_mult, init)
	if not init:
		health_component.current_hp = prev_hp

	## Instanz-lokaler Speed — enemy_data ist eine SHARED Resource; sie zur
	## Laufzeit zu mutieren wuerde alle KPI-Monster gleichzeitig betreffen.
	_move_speed = base_spd * (q.speed / q1.speed)
	## Quartals-Schaden als Faktor auf der in _ready gemerkten Basis — sonst
	## ueberschreibt jedes Quartal den RunManager-/Goldene-Aktie-Multiplikator.
	outgoing_damage_multiplier = _base_outgoing * q.damage_mult

	## Visual scale
	var s := q.scale_x as float
	scale = Vector2(s, s)


func _trigger_shockwave() -> void:
	var rad_sq := SHOCKWAVE_RADIUS * SHOCKWAVE_RADIUS
	var dmg := SHOCKWAVE_DAMAGE * outgoing_damage_multiplier
	var players: Array = PlayerQueryCache.get_players() if PlayerQueryCache else []
	if players.is_empty():
		var fallback := _get_target()
		if is_instance_valid(fallback):
			players = [fallback]
	for p_raw: Variant in players:
		if not is_instance_valid(p_raw) or not (p_raw is Node2D):
			continue
		var p := p_raw as Node2D
		if global_position.distance_squared_to(p.global_position) <= rad_sq and p.has_method("take_damage"):
			p.take_damage(dmg, self)


func _tick_walk_anim(delta: float) -> void:
	if not is_instance_valid(_walk_sprite):
		return
	_walk_anim_timer += delta
	if _walk_anim_timer >= WALK_FRAME_INTERVAL:
		_walk_anim_timer -= WALK_FRAME_INTERVAL
		_walk_sprite.frame = (_walk_sprite.frame + 1) % WALK_FRAMES

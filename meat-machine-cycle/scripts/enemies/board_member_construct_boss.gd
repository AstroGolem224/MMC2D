## board_member_construct_boss.gd — Board-Member Construct Boss (03 CEO Penthouse, Boss2)
## Phase 1 (>50% HP): 6-way golden bullet-hell spread, 2.0s cooldown.
## Phase 2 (<50% HP): DIVIDE — spawns a clone at half HP, both fire 4-way spreads every 1.2s.
## Clone cannot divide again (is_clone flag prevents re-split).
class_name BoardMemberConstructBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

const PHASE2_HP_PCT := 0.50

const MOVE_SPEED: float  = 80.0
const PROJ_SPEED: float  = 240.0
const PROJ_DAMAGE_P1: float = 12.0
const PROJ_DAMAGE_P2: float = 9.0

const SHOOT_COOLDOWN_P1: float = 2.0
const SHOOT_COOLDOWN_P2: float = 1.2

const _PROJ_SCENE := preload("res://scenes/weapons/enemy_projectile.tscn")
# IMP-060: Kein zyklisches compile-time preload() auf die eigene .tscn (Godot 4.8
# meldet Parse Error, falls das Script vor der .tscn geladen wird). Stattdessen
# ResourceLoader.load(_CLONE_SCENE_PATH) im Divide-Pfad (analog reorg_committee_boss;
# durch ceo_arena_main bereits warm im ResourceCache).

var _phase: int = 1
var _shoot_timer: float = 1.5
var _has_divided: bool = false
var is_clone: bool = false
# Phase 3.4 Koop: Klon-HP, VOR add_child via init_props gesetzt → _ready liest sie (analog
# reorg_committee_boss._clone_max_hp). Im SP setzt _deferred_spawn_clone die HP nach dem Spawn;
# im Koop-Pfad läuft der Klon über die generische Arena-Replikation, die nur Properties vor
# _ready setzen kann — daher dieser Init-Slot. -1.0 = nicht gesetzt (SP-Pfad).
var _clone_half_hp: float = -1.0

const _CLONE_SCENE_PATH: String = "res://scenes/enemies/03_ceo/board_member_construct_boss.tscn"


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("board_member_construct_boss")
	# Original UND Teilungs-Klon in die "boss"-Gruppe, damit der Boss-Pfeil-Indikator
	# (boss_indicator.gd) beide trackt — der Klon emittiert kein boss_spawned.
	add_to_group("boss")
	_add_boss_hitbox(28.0, 140.0)
	if not is_clone:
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
			EventBus.boss_spawned.emit(self, health_component.max_hp, "BOARD-MEMBER CONSTRUCT")
	else:
		# Phase 3.4 Koop: Koop-Klon übernimmt seine halbe HP aus init_props (vor _ready gesetzt).
		# Im SP bleibt _clone_half_hp = -1.0 (HP wird dort von _deferred_spawn_clone nachgezogen).
		if health_component and _clone_half_hp > 0.0:
			health_component.set_max_hp(_clone_half_hp, true)
			health_component.current_hp = _clone_half_hp
	SFX.play("boss_ceo_spawn", -2.0)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	if _get_target():
		var dir := get_navigation_direction_to_player()
		velocity = dir * MOVE_SPEED * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_shoot_timer -= delta
	if _shoot_timer <= 0.0:
		var cooldown := SHOOT_COOLDOWN_P2 if _phase == 2 else SHOOT_COOLDOWN_P1
		_shoot_timer = cooldown
		_fire_spread()


func _fire_spread() -> void:
	if not _get_target():
		return
	var shot_count := 4 if _phase == 2 else 6
	for i in range(shot_count):
		var angle := (float(i) / float(shot_count)) * TAU
		var dir := Vector2(cos(angle), sin(angle))
		var dmg := PROJ_DAMAGE_P2 if _phase == 2 else PROJ_DAMAGE_P1
		var proj: Node = _PROJ_SCENE.instantiate()
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, dmg * outgoing_damage_multiplier, PROJ_SPEED)


func _divide() -> void:
	# Phase 3.4 Koop: Divide ist host-autoritativ. Clients überspringen ihn komplett — der Klon
	# kommt via _rpc_spawn_split_boss, der Original-HP-Schrumpf via M3-HP-Sync.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_has_divided = true
	_phase = 2
	SFX.play("boss_ceo_phase2", -2.0)
	# Self (überlebende Hälfte): current_hp im SKALIERTEN Frame halbieren. self.max_hp
	# bleibt skaliert, _applied_time_scale unverändert → current_hp MUSS ebenfalls skaliert
	# sein, sonst falsches HP-Verhältnis (z.B. 33% statt 50% bei Faktor 1.5).
	var self_half_hp: float = (health_component.max_hp / 2.0) if health_component else 0.0
	# Klon: NATUR-Wert (un-skaliert, ÷ _applied_time_scale) übergeben — der Klon stempelt sich
	# selbst via _apply_spawn_time_scale. Den bereits skalierten max_hp zu halbieren würde
	# den Klon doppelt skalieren.
	var half_max_hp: float = (health_component.max_hp / maxf(_applied_time_scale, 0.0001) / 2.0) if health_component else 0.0
	if health_component:
		health_component.current_hp = self_half_hp
	# Phase 3.4 Koop: Klon host-autoritativ replizieren (Clients sehen den Teilungs-Klon dann auch).
	# Position host-berechnet → auf allen Peers identisch (kein erneutes Würfeln im RPC).
	if CoopManager.is_coop():
		var arena_c := get_tree().get_first_node_in_group("wave_arena")
		if arena_c and arena_c.has_method("_coop_spawn_split_boss"):
			var clone_pos := _compute_clone_pos(global_position)
			arena_c.call("_coop_spawn_split_boss", _CLONE_SCENE_PATH, clone_pos, {
				"is_clone": true,
				"_phase": 2,
				"_has_divided": true,
				"_clone_half_hp": half_max_hp,
			})
		return
	if health_component:
		call_deferred("_deferred_spawn_clone", global_position, half_max_hp)
	else:
		call_deferred("_deferred_spawn_clone", global_position, 0.0)


## Berechnet die Klon-Spawn-Position mit demselben Offset+NaN-Guard wie _deferred_spawn_clone.
## Host-seitig aufgerufen, damit die Position via _coop_spawn_split_boss auf allen Peers gleich ist.
func _compute_clone_pos(spawn_pos: Vector2) -> Vector2:
	var offset := Vector2(randf_range(-120.0, 120.0), randf_range(-120.0, 120.0))
	if offset.length() < 60.0:
		if offset.length_squared() < 0.0001:
			offset = Vector2.RIGHT * 60.0
		else:
			offset = offset.normalized() * 60.0
	return spawn_pos + offset


func _deferred_spawn_clone(spawn_pos: Vector2, half_hp: float) -> void:
	if not is_instance_valid(self) or not is_inside_tree() or is_queued_for_deletion():
		return
	if health_component and health_component.is_dead:
		return
	var clone_scene := ResourceLoader.load(_CLONE_SCENE_PATH) as PackedScene
	if not clone_scene:
		return
	var clone := clone_scene.instantiate() as BoardMemberConstructBoss
	if not clone:
		return
	clone.is_clone = true
	clone._phase = 2
	clone._has_divided = true
	if not EnemyBase.spawn_into_scene(get_tree(), clone):
		return
	var offset := Vector2(randf_range(-120.0, 120.0), randf_range(-120.0, 120.0))
	# Bug #22: Wenn randf_range exakt 0/0 trifft, würde `offset.normalized()` NaN
	# liefern → clone.global_position wird NaN → potentielle Engine-Folge­fehler.
	if offset.length() < 60.0:
		if offset.length_squared() < 0.0001:
			offset = Vector2.RIGHT * 60.0
		else:
			offset = offset.normalized() * 60.0
	clone.global_position = spawn_pos + offset
	if clone.health_component and half_hp > 0.0:
		clone.health_component.set_max_hp(half_hp, true)
		clone.health_component.current_hp = half_hp
	# Klon beim Arena-Boss-Counter anmelden — sonst ist er zaehler-blind: die Welle
	# schaltet weiter, obwohl der Klon noch lebt (analog Reorg-Mitose, ceo_arena_main).
	var arena := get_tree().get_first_node_in_group("wave_arena")
	if arena and arena.has_method("register_extra_boss"):
		arena.register_extra_boss(clone)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if not is_clone and EventBus:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0:
		return
	var pct := new_val / max_hp
	# new_val > 0.0: health_changed feuert vor dem Death-Check — ohne Guard würde ein
	# Overkill-Treffer den toten Boss per _divide() mit 50% HP wiederbeleben.
	if _phase == 1 and not _has_divided and not is_clone and new_val > 0.0 and pct <= PHASE2_HP_PCT:
		_divide()

func _tick_sprite_anim(delta: float) -> void:
	if not is_instance_valid(_boss_sprite):
		return
	_anim_timer += delta
	if _anim_timer >= 0.125:
		_anim_timer -= 0.125
		_boss_sprite.frame = (_boss_sprite.frame + 1) % (_boss_sprite.hframes * _boss_sprite.vframes)


func _has_live_sibling() -> bool:
	var tree := get_tree()
	if tree == null:
		return false
	for raw: Variant in tree.get_nodes_in_group("board_member_construct_boss"):
		if not is_instance_valid(raw) or raw == self or not (raw is Node):
			continue
		var other := raw as Node
		if other.is_queued_for_deletion():
			continue
		var other_hc: Variant = other.get("health_component")
		if is_instance_valid(other_hc) and bool(other_hc.get("is_dead")):
			continue
		return true
	return false


func _on_died() -> void:
	if EventBus and (not CoopManager or CoopManager.should_simulate()) and not _has_live_sibling():
		EventBus.boss_died.emit()
	super._on_died()

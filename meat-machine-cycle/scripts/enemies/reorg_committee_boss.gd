## reorg_committee_boss.gd — Reorg-Committee Boss (03 CEO Penthouse, Boss3)
## Single-entity boss cycling through 3 committee roles every 8s.
##
## TANK role:   incoming_damage_multiplier 0.4, slow charge toward player every 2s.
## HEALER role: stops moving, heals 2% max_hp per second for 8s, 6-way slow spread on entry.
## DPS role:    rapid 3-shot aimed burst every 0.8s.
##
## Phase 2 (<50% HP): role cycle accelerated (6s per role), all abilities enhanced.
## Phase 3 (<20% HP): DPS role fires 360 rotating ring instead of burst.
class_name ReorgCommitteeBoss
extends EnemyBase
@onready var _boss_sprite: Sprite2D = $Sprite

enum Role { TANK, HEALER, DPS }

const PHASE2_HP_PCT := 0.50
const PHASE3_HP_PCT := 0.20

const ROLE_DURATION_P1: float = 8.0
const ROLE_DURATION_P2: float = 5.0

const TANK_MOVE_SPEED: float  = 55.0
const TANK_CHARGE_SPEED: float = 260.0
const TANK_CHARGE_DURATION: float = 0.55
const TANK_CHARGE_COOLDOWN_P1: float = 2.5
const TANK_CHARGE_COOLDOWN_P2: float = 1.5
const TANK_DMG_REDUCTION: float = 0.4

const HEALER_HEAL_PCT_PER_SEC: float = 0.02
const HEALER_MOVE_SPEED: float = 0.0

const DPS_MOVE_SPEED: float   = 100.0
const DPS_PROJ_SPEED: float   = 270.0
const DPS_DAMAGE_P1: float    = 10.0
const DPS_DAMAGE_P2: float    = 14.0
const DPS_COOLDOWN_P1: float  = 0.8
const DPS_COOLDOWN_P2: float  = 0.5

const _PROJ_SCENE := preload("res://scenes/weapons/enemy_projectile.tscn")

var _phase: int = 1
var _current_role: Role = Role.TANK
var _role_timer: float = 0.0
var _shoot_timer: float = 0.6
var _charge_timer: float = 1.5
var _is_charging: bool = false
var _charge_dir: Vector2 = Vector2.ZERO
var _charge_elapsed: float = 0.0
var _rotation_offset: float = 0.0

## Mitose (Aufteilung): gen0 -> 2x gen1 (75% HP/Groesse) -> je 2x gen2 (50% HP, terminal)
const _SPLIT_THRESHOLD: float = 0.25
const _SELF_SCENE_PATH: String = "res://scenes/enemies/03_ceo/reorg_committee_boss.tscn"
var _gen: int = 0
var _is_splitting: bool = false
var _origin_max_hp: float = 0.0        # max_hp des Originals (gen0)
var _origin_base_scale: float = 1.0    # Node-Scale des Originals
var _clone_max_hp: float = -1.0        # Klon-Init, VOR add_child gesetzt
var _clone_scale: float = -1.0


var _anim_timer: float = 0.0

func _ready() -> void:
	super._ready()
	add_to_group("reorg_committee_boss")
	# Auch Mitose-Fragmente (gen>0) in die "boss"-Gruppe — sonst trackt der
	# Boss-Pfeil-Indikator (boss_indicator.gd) nur gen0 (via boss_spawned) und der
	# Spieler findet das letzte Fragment in der wandlosen Arena nicht -> Stall.
	add_to_group("boss")
	_add_boss_hitbox(22.0, 120.0)
	if _gen == 0:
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
		_origin_max_hp = health_component.max_hp if health_component else 0.0
		_origin_base_scale = scale.x
		if EventBus and health_component:
			EventBus.boss_spawned.emit(self, health_component.max_hp, "REORG-COMMITTEE")
		SFX.play("boss_ceo_spawn", -2.0)
	else:
		# Klon: vorgegebene HP/Scale uebernehmen, keine erneute Upgrade-Skalierung, kein neues HUD.
		if health_component and _clone_max_hp > 0.0:
			health_component.set_max_hp(_clone_max_hp, true)
		if _clone_scale > 0.0:
			scale = Vector2(_clone_scale, _clone_scale)
	_enter_role(Role.TANK)


func _physics_process(delta: float) -> void:
	_tick_sprite_anim(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	var is_frozen: bool = has_status(StatusEffectData.StatusType.FROZEN)
	if is_frozen:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	_role_timer -= delta
	if _role_timer <= 0.0:
		_advance_role()

	match _current_role:
		Role.TANK:
			_process_tank(delta)
		Role.HEALER:
			_process_healer(delta)
		Role.DPS:
			_process_dps(delta)

	if _current_role == Role.DPS and _phase == 3:
		_rotation_offset += delta * 2.0


func _process_tank(delta: float) -> void:
	if _is_charging:
		_charge_elapsed += delta
		velocity = _charge_dir * TANK_CHARGE_SPEED * move_speed_multiplier * decoration_speed_multiplier
		if _charge_elapsed >= TANK_CHARGE_DURATION:
			_is_charging = false
			velocity = Vector2.ZERO
		move_and_slide()
		return

	var tgt := _get_target()
	if tgt:
		velocity = get_navigation_direction_to_player() * TANK_MOVE_SPEED * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_charge_timer -= delta
	if _charge_timer <= 0.0:
		var cooldown := TANK_CHARGE_COOLDOWN_P2 if _phase >= 2 else TANK_CHARGE_COOLDOWN_P1
		_charge_timer = cooldown
		tgt = _get_target()
		if tgt:
			_charge_dir = global_position.direction_to(tgt.global_position)
			_is_charging = true
			_charge_elapsed = 0.0


func _process_healer(delta: float) -> void:
	velocity = Vector2.ZERO
	move_and_slide()
	# Nur das Original (gen0) heilt sich. Fragmente (gen>0) duerfen sich NICHT
	# unsterblich heilen — sonst stallt ein verstecktes kleines Fragment, das
	# schwache DPS nicht schneller runterprügeln als es regeneriert, die Arena.
	if _gen == 0 and health_component:
		health_component.heal(health_component.max_hp * HEALER_HEAL_PCT_PER_SEC * delta)


func _process_dps(_delta: float) -> void:
	if _get_target():
		velocity = get_navigation_direction_to_player() * DPS_MOVE_SPEED * move_speed_multiplier * decoration_speed_multiplier
	else:
		velocity = Vector2.ZERO
	move_and_slide()

	_shoot_timer -= _delta
	if _shoot_timer <= 0.0:
		var cooldown := DPS_COOLDOWN_P2 if _phase >= 2 else DPS_COOLDOWN_P1
		_shoot_timer = cooldown
		if _phase == 3:
			_fire_rotating_ring()
		else:
			_fire_dps_burst()


func _fire_dps_burst() -> void:
	var tgt := _get_target()
	if not tgt:
		return
	var base_dir := global_position.direction_to(tgt.global_position)
	var dmg := DPS_DAMAGE_P2 if _phase >= 2 else DPS_DAMAGE_P1
	for spread: float in [-0.2, 0.0, 0.2]:
		var angle: float = base_dir.angle() + spread
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), dmg * outgoing_damage_multiplier, DPS_PROJ_SPEED)


func _fire_rotating_ring() -> void:
	for i in range(12):
		var angle := _rotation_offset + (float(i) / 12.0) * TAU
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), DPS_DAMAGE_P2 * outgoing_damage_multiplier, DPS_PROJ_SPEED)


func _enter_role(role: Role) -> void:
	_current_role = role
	var duration := ROLE_DURATION_P2 if _phase >= 2 else ROLE_DURATION_P1
	_role_timer = duration
	_is_charging = false
	## SWARM-BUG-05: Rollen-DR auf dem Special-Slot — kollidiert nicht mehr
	## mit dem Status-System (incoming_damage_multiplier gehört WEAKENED & Co.).
	special_damage_multiplier = 1.0

	match role:
		Role.TANK:
			special_damage_multiplier = TANK_DMG_REDUCTION
			_charge_timer = 1.0
		Role.HEALER:
			_fire_healer_entry_spread()
		Role.DPS:
			_shoot_timer = 0.3


func _advance_role() -> void:
	var next := (int(_current_role) + 1) % 3
	_enter_role(next as Role)


func _fire_healer_entry_spread() -> void:
	for i in range(6):
		var angle := (float(i) / 6.0) * TAU
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		if proj == null:
			proj = _PROJ_SCENE.instantiate() as Node2D
		if not EnemyBase.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(Vector2(cos(angle), sin(angle)), 8.0 * outgoing_damage_multiplier, 140.0)


func _on_health_changed(old_val: float, new_val: float, max_hp: float) -> void:
	super._on_health_changed(old_val, new_val, max_hp)
	if EventBus and _gen == 0:
		EventBus.boss_hp_changed.emit(new_val, max_hp)
	if max_hp <= 0.0 or new_val <= 0.0:
		return
	var pct := new_val / max_hp
	if _phase == 1 and pct <= PHASE2_HP_PCT:
		_phase = 2
		SFX.play("boss_ceo_phase2", -2.0)
	if _phase == 2 and pct <= PHASE3_HP_PCT:
		_phase = 3
		SFX.play("boss_ceo_phase3", -2.0)
	# Mitose: bei <=25% HP in zwei Haelften teilen (gen0->gen1->gen2; gen2 ist terminal)
	if _gen < 2 and not _is_splitting and new_val > 0.0 and max_hp > 0.0 and pct <= _SPLIT_THRESHOLD:
		_split()


## Verwandelt sich selbst in eine kleinere Haelfte und spawnt eine zweite (Mitose).
func _split() -> void:
	# Phase 3.4 Koop: Split ist host-autoritativ. Clients überspringen ihn komplett — der Klon
	# kommt via _rpc_spawn_split_boss, der Original-HP-Schrumpf via M3-Sync, der Original-Scale-
	# Schrumpf via _rpc_set_scale (M5-Politur).
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	_is_splitting = true
	var next_gen: int = _gen + 1
	var frac: float = 0.75 if next_gen == 1 else 0.5
	var new_max: float = _origin_max_hp * frac
	var new_scale: float = _origin_base_scale * frac
	# Selbst zur ersten Haelfte machen (heilt auf volles neues Maximum)
	if health_component:
		health_component.set_max_hp(new_max, true)
		# new_max ist ein NATUR-Wert (_origin_max_hp * frac, vor Deferred-Stamp erfasst).
		# _applied_time_scale ist aber noch der alte skalierte Wert → resync damit der
		# nächste apply_time_scale-Aufruf nicht einen falschen Delta anwendet.
		resync_time_scale_from_natural()
	scale = Vector2(new_scale, new_scale)
	_gen = next_gen
	# Phase 3.4 Koop: Klon host-autoritativ replizieren (Clients sehen den Mitose-Klon dann auch).
	# Position host-berechnet → auf allen Peers identisch.
	if CoopManager.is_coop():
		# M5-Politur: Original-Scale-Schrumpf an Clients replizieren (geroutet über den eigenen
		# Enemy_<seq>-NodePath, wie _rpc_sync_hp). Host hat seine Scale oben schon lokal gesetzt.
		rpc("_rpc_set_scale", new_scale)
		var arena_c := get_tree().get_first_node_in_group("wave_arena")
		if arena_c and arena_c.has_method("_coop_spawn_split_boss"):
			var clone_pos := global_position + Vector2(randf_range(-48.0, 48.0), randf_range(-48.0, 48.0))
			arena_c.call("_coop_spawn_split_boss", _SELF_SCENE_PATH, clone_pos, {
				"_gen": next_gen,
				"_clone_max_hp": new_max,
				"_clone_scale": new_scale,
				"_origin_max_hp": _origin_max_hp,
				"_origin_base_scale": _origin_base_scale,
			})
		SFX.play("boss_ceo_phase2", -4.0)
		_is_splitting = false
		return
	# Zweite Haelfte spawnen + beim Arena-Counter registrieren (SP)
	var scene: PackedScene = load(_SELF_SCENE_PATH)
	if scene:
		var sib := scene.instantiate() as ReorgCommitteeBoss
		if sib:
			sib._gen = next_gen
			sib._clone_max_hp = new_max
			sib._clone_scale = new_scale
			sib._origin_max_hp = _origin_max_hp
			sib._origin_base_scale = _origin_base_scale
			if EnemyBase.spawn_into_scene(get_tree(), sib):
				sib.global_position = global_position + Vector2(randf_range(-48.0, 48.0), randf_range(-48.0, 48.0))
				var arena := get_tree().get_first_node_in_group("wave_arena")
				if arena and arena.has_method("register_extra_boss"):
					arena.register_extra_boss(sib)
	SFX.play("boss_ceo_phase2", -4.0)
	_is_splitting = false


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
	for raw: Variant in tree.get_nodes_in_group("reorg_committee_boss"):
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

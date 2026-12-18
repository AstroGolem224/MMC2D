class_name KabelPeitscheWeapon
extends WeaponBase
## Kabel-Peitsche — 140px Nahkampf-Pierce-Linie. Jeder 3. Hit: 3-Faecher mit +50% DMG
## und Kettenblitz — springt auf 3+ Gegner (3 + (projectile_count-1)).

const OVERCLOCK_EVERY  := 3
const OVERCLOCK_SPREAD := 25.0
const OVERCLOCK_BONUS  := 1.5

## Chain-Lightning Tuning (siehe DD kabelpeitsche_chain_lightning_2026-05-14.md)
const CHAIN_BASE_JUMPS := 3
const CHAIN_DMG_FRACTION := 0.6
## Suchradius um Hit-Pos zum Auflösen des Start-Gegners aus hit_enemy(pos).
const CHAIN_START_DETECT_RADIUS := 72.0
const CHAIN_START_DETECT_RADIUS_SQ := CHAIN_START_DETECT_RADIUS * CHAIN_START_DETECT_RADIUS

## SHOCK-Status (1-DPS-DOT) bei jedem Treffer + 5%-Chance pro Treffer auf einen kleinen
## Kettenblitz (additiv zur Overclock-Kette).
const SHOCK_DATA := preload("res://resources/status_effects/shock_data.tres")
const CHAIN_PROC_CHANCE := 0.05
const CHAIN_PROC_JUMPS := 2

const _PROJ := preload("res://scenes/weapons/kabel_peitsche_projectile.tscn")
const _CHAIN_RUNNER := preload("res://scenes/vfx/chain_lightning_runner.tscn")

var _hit_count: int = 0

# Volley-State: genau 1 Kette pro Overclock-Volley. Wird vor dem Feuern gesetzt,
# beim ersten Hit eines Volley-Projektils konsumiert.
var _chain_volley_pending: bool = false
var _chain_jumps: int = 0
var _chain_dmg_per_jump: float = 0.0
var _chain_is_crit: bool = false


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var size_scale := 1.0
	var split := 0
	var is_crit := false
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = r["is_crit"]
		size_scale = st.projectile_size_scale
		split = st.projectile_split
	_hit_count += 1
	var is_overclock := (_hit_count % OVERCLOCK_EVERY == 0)
	var dirs: Array[Vector2] = [direction]
	if is_overclock:
		dmg *= OVERCLOCK_BONUS
		dirs = [
			direction.rotated(deg_to_rad(-OVERCLOCK_SPREAD)),
			direction,
			direction.rotated(deg_to_rad(OVERCLOCK_SPREAD)),
		]
	var pc: int = (st.projectile_count if st else 1)
	var extra := maxi(0, pc - 1)
	for i in range(extra):
		var side := 1 if i % 2 == 0 else -1
		@warning_ignore("integer_division")
		var pair_offset := i / 2 + 1
		dirs.append(direction.rotated(side * float(pair_offset) * deg_to_rad(12.0)))

	# Chain-Volley vorbereiten — nur bei Overclock.
	if is_overclock:
		_chain_volley_pending = true
		_chain_jumps = CHAIN_BASE_JUMPS + maxi(0, pc - 1)
		_chain_dmg_per_jump = dmg * CHAIN_DMG_FRACTION
		_chain_is_crit = is_crit

	for dir: Vector2 in dirs:
		## R5-PROJ-01: Pool-Pfad (acquire) statt instantiate() — wie weapon_base._fire_impl.
		## Per-Schuss hit_enemy-Connections werden in Projectile._reset_for_reuse() getrennt.
		var proj: Node2D = Projectile.acquire(_PROJ)
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			return  # R3-STAB-02: Szenenwechsel-sicher
		proj.global_position = global_position
		if proj.get("max_distance") != null:
			proj.max_distance = weapon_data.range_distance
		if proj.has_method("launch"):
			proj.launch(dir, dmg, weapon_data.projectile_speed, 10, split, _PROJ, is_crit)
		if proj is Projectile:
			var p := proj as Projectile
			p._owner_player = _owner_body
			p.armor_pierce = weapon_data.armor_pierce
			# SHOCK + 1-DPS-DOT bei jedem direkten Treffer (Chance 1.0).
			p.set_status(SHOCK_DATA, 1.0)
			# 5%-Proc-Chain pro Einzeltreffer — dmg/crit dieses Schusses gebunden.
			p.hit_enemy.connect(_on_proc_chain_hit.bind(dmg, is_crit))
			if is_overclock:
				p.hit_enemy.connect(_on_overclock_projectile_hit)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)


## Wird vom ersten getroffenen Overclock-Projektil aufgerufen. Konsumiert den Pending-State
## und spawnt den ChainLightningRunner.
func _on_overclock_projectile_hit(pos: Vector2) -> void:
	if not _chain_volley_pending:
		return
	_chain_volley_pending = false

	var start_enemy := _find_enemy_near(pos)
	if start_enemy == null:
		return

	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if not scene:
		return

	var runner := _CHAIN_RUNNER.instantiate() as Node2D
	if runner is ChainLightningRunner:
		(runner as ChainLightningRunner)._owner_player = _owner_body if is_instance_valid(_owner_body) else null
	scene.add_child(runner)
	runner.global_position = pos
	if runner.has_method("start"):
		runner.start(start_enemy, _chain_jumps, _chain_dmg_per_jump, _chain_is_crit, SHOCK_DATA)


## 5%-Chance pro Einzeltreffer: kleiner Kettenblitz vom getroffenen Gegner, additiv zur
## Overclock-Kette. Gesprungene Ziele werden ebenfalls geschockt.
func _on_proc_chain_hit(pos: Vector2, hit_dmg: float, is_crit: bool) -> void:
	if randf() >= CHAIN_PROC_CHANCE:
		return
	var start_enemy := _find_enemy_near(pos)
	if start_enemy == null:
		return
	if not is_inside_tree():
		return
	var scene := get_tree().current_scene
	if not scene:
		return
	var runner := _CHAIN_RUNNER.instantiate() as Node2D
	if runner is ChainLightningRunner:
		(runner as ChainLightningRunner)._owner_player = _owner_body if is_instance_valid(_owner_body) else null
	scene.add_child(runner)
	runner.global_position = pos
	if runner.has_method("start"):
		runner.start(start_enemy, CHAIN_PROC_JUMPS, hit_dmg * CHAIN_DMG_FRACTION, is_crit, SHOCK_DATA)


func _find_enemy_near(pos: Vector2) -> Node2D:
	var best: Node2D = null
	var best_d := CHAIN_START_DETECT_RADIUS_SQ + 1.0
	for e_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var d := e.global_position.distance_squared_to(pos)
		if d < best_d:
			best_d = d
			best = e
	return best

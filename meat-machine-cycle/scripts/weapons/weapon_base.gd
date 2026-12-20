class_name WeaponBase
extends Node2D
## Basis für alle Waffen. Nutzt WeaponData und feuert in aim_direction.
## Unterstützt Auto-Fire (VS-Style) und Auto-Aim (nächster Gegner).

## Winkel in Grad zwischen Multi-Shot-Projektilen (VS-style fan spread)
const SPREAD_ANGLE_DEG: float = 12.0
## Auto-Aim Reichweiten-Multiplikator (1.5 = 50% über weapon range hinaus)
const AUTO_AIM_RANGE_MULT: float = 1.5
## R5-PROJ-03: gemeinsame Drossel-Rate für Orbiter-Kontakt-Checks (fallakte/
## schluesselband/spreadsheet). 15Hz reicht bei 0.5s-Kontakt-Cooldown völlig,
## statt get_overlapping_areas()+Deko-Loop jeden Frame (analog AOEZoneBase.TICK_RATE).
const ORBIT_CONTACT_TICK_INTERVAL: float = 1.0 / 15.0

const _MELEE_IMPACT_VFX := preload("res://scenes/vfx/impact_vfx.tscn")
const _MELEE_IMPACT_COLORS := {
	0: Color(0.9, 0.1, 0.1),   # HUMAN — rot/Blut
	1: Color(1.0, 0.55, 0.1),  # ROBOT — orange/Funken
	2: Color(0.3, 0.9, 0.35),  # MIX   — gruen/Biohazard
}

@export var weapon_data: WeaponData
@export var auto_fire: bool = true   ## VS-Style: automatisch feuern auf Cooldown
@export var auto_aim: bool = true    ## Automatisch auf nächsten Gegner zielen

var _cooldown_left: float = 0.0
var _owner_body: Node2D
var _owner_aim_fn: Callable


## SWARM-BUG-55: Soft Caps (GDD §7) gelten auch im Kampfpfad, nicht nur in der
## Pause-Menü-UI. Crit nutzt CharacterStats.get_effective_crit_chance(); für den
## Damage-Multiplier fehlt dort ein Getter (Waffen rechnen mit weapon_data.damage
## als Basis statt base_damage), daher hier zentral mit Diminishing Returns ab
## 1 + DAMAGE_PERCENT_SOFT_CAP.
static func get_effective_damage_multiplier(st: CharacterStats) -> float:
	if st == null:
		return 1.0
	return DamageCalculator.apply_soft_cap(
			st.damage_multiplier, 1.0 + CharacterStats.DAMAGE_PERCENT_SOFT_CAP, 0.5)


## SWARM-UX-12: Sekundärfähigkeiten (Aktenkoffer/Kettensäge/Schlüsselband) sollen
## auch per Gamepad und umgebundener secondary_fire-Taste auslösbar sein.
static func is_weapon_special_pressed(event: InputEvent) -> bool:
	var has_special := InputMap.has_action(&"weapon_special")
	var has_secondary := InputMap.has_action(&"secondary_fire")
	if has_special and event.is_action_pressed(&"weapon_special"):
		return true
	if has_secondary and event.is_action_pressed(&"secondary_fire"):
		return true
	if not has_special and not has_secondary:
		return event is InputEventMouseButton \
				and (event as InputEventMouseButton).pressed \
				and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT
	return false


func _is_owner_downed_or_dead() -> bool:
	if not is_instance_valid(_owner_body):
		return true
	if _owner_body.has_method("is_downed") and bool(_owner_body.call("is_downed")):
		return true
	var hc: Variant = _owner_body.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return true
	return false


func _can_handle_local_special_input() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return false
	if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
		return false
	if _is_owner_downed_or_dead():
		return false
	return true


## Re-entrancy-Tiefe aktiver _fire_impl()-Aufrufe (fuer synchrone Melee-Passives wie 404 Error).
static var _firing_depth: int = 0


static func is_currently_firing() -> bool:
	return _firing_depth > 0


func _process(delta: float) -> void:
	# Koop: nur der Host feuert (er simuliert alle Player-Bodies inkl. ihrer Waffen).
	# Clients feuern NICHT lokal — sonst doppelte Projektile/Schaden. Im SP unberührt.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return
	if _cooldown_left > 0.0:
		_cooldown_left -= delta
	if _cooldown_left > 0.0:
		return
	if auto_fire:
		_try_auto_fire()


func _get_mouse_direction() -> Vector2:
	if not _owner_body:
		return Vector2.RIGHT
	return _owner_body.global_position.direction_to(get_global_mouse_position())


func setup(owner_body: Node2D, get_aim_direction: Callable) -> void:
	_owner_body = owner_body
	_owner_aim_fn = get_aim_direction


## Manuelles Feuern (für Attack-State, Abwärtskompatibel)
func _get_attack_speed() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st and st.has_method("get_effective_attack_speed"):
		return st.get_effective_attack_speed()
	return 1.0


func try_fire() -> void:
	if not weapon_data or not _owner_body:
		return
	if _cooldown_left > 0.0:
		return
	var aim := _get_aim_direction()
	_firing_depth += 1
	_fire_impl(aim)
	_firing_depth -= 1
	var effective_fire_rate = weapon_data.fire_rate * _get_attack_speed()
	_cooldown_left = 1.0 / maxf(0.01, effective_fire_rate)
	if EventBus:
		EventBus.weapon_fired.emit(self, aim)


## Auto-Fire: feuert immer auf Cooldown. Bei Autotarget nur wenn Gegner oder Deko in Reichweite.
func _try_auto_fire() -> void:
	if not weapon_data or not _owner_body:
		return
	var is_manual := SettingsManager != null and SettingsManager.get_manual_fire()
	var aim := Vector2.RIGHT
	if not is_manual and auto_aim:
		var nearest := _find_auto_aim_target()
		if not nearest:
			return  # Weder Gegner noch Deko → nicht feuern
		var dist_sq := _owner_body.global_position.distance_squared_to(nearest.global_position)
		var max_dist := weapon_data.range_distance * AUTO_AIM_RANGE_MULT
		if dist_sq > max_dist * max_dist:
			return  # Zu weit weg
		aim = _owner_body.global_position.direction_to(nearest.global_position)
	else:
		aim = _get_aim_direction()
	_firing_depth += 1
	_fire_impl(aim)
	_firing_depth -= 1
	var effective_fire_rate = weapon_data.fire_rate * _get_attack_speed()
	_cooldown_left = 1.0 / maxf(0.01, effective_fire_rate)
	if EventBus:
		EventBus.weapon_fired.emit(self, aim)


## Richtung bestimmen: Maus (manuell) oder Auto-Aim auf nächsten Gegner/Deko
func _get_aim_direction() -> Vector2:
	var is_manual := SettingsManager != null and SettingsManager.get_manual_fire()
	if is_manual:
		return _get_mouse_direction()
	if auto_aim and _owner_body:
		var nearest := _find_auto_aim_target()
		if nearest and is_instance_valid(nearest):
			return _owner_body.global_position.direction_to(nearest.global_position)
	if _owner_aim_fn.is_valid():
		return _owner_aim_fn.call()
	return Vector2.RIGHT


func _find_auto_aim_target() -> Node2D:
	var nearest := _find_nearest_enemy()
	if not nearest:
		nearest = _find_nearest_decoration()
	return nearest


## Nächste zerstörbare Dekoration finden (Fallback wenn keine Gegner)
func _find_nearest_decoration() -> Node2D:
	if not _owner_body or not is_instance_valid(_owner_body):
		return null
	var origin := _owner_body.global_position
	var closest: Node2D = null
	var closest_dist_sq: float = INF
	for d: Node2D in DecorationQueryCache.get_decorations():
		if not is_instance_valid(d):
			continue
		if not (d is DestructibleDecoration):
			continue  # nur tatsächlich zerstörbare Nodes targeten
		var dist_sq := origin.distance_squared_to(d.global_position)
		if dist_sq < closest_dist_sq:
			closest_dist_sq = dist_sq
			closest = d
	return closest


## Nächsten Gegner finden (optional: Reichweite in Pixel, default = unbegrenzt)
func _find_nearest_enemy(max_range_px: float = INF) -> Node2D:
	if not _owner_body or not is_instance_valid(_owner_body):
		return null
	var origin := _owner_body.global_position
	var ox := origin.x
	var oy := origin.y
	var enemies := _snapshot_enemies()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	var closest: Node2D = null
	var closest_dist_sq: float = max_range_px * max_range_px
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		var dy := ep.y - oy
		var dist_sq := dx * dx + dy * dy
		if dist_sq < closest_dist_sq:
			var enemy := enemies[i]
			if is_instance_valid(enemy):
				closest_dist_sq = dist_sq
				closest = enemy
	return closest


const _SPREAD_ANGLE_RAD: float = deg_to_rad(SPREAD_ANGLE_DEG)


func _fire_impl(direction: Vector2) -> void:
	var p_scene := weapon_data.projectile_scene
	if not p_scene:
		return
	var count: int = 1
	var pierce_count: int = 0
	var split_c: int = 0
	var st = _owner_body.get("stats") if _owner_body else null
	if st:
		count = st.projectile_count
		pierce_count = st.projectile_pierce
		split_c = st.projectile_split

	# Schaden + Crit über DamageCalculator berechnen (player stats anwenden)
	var effective_dmg := weapon_data.damage
	var _is_crit := false
	if st:
		var result := DamageCalculator.calculate(
			weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
			0.0, st.get_effective_crit_chance(), st.crit_multiplier
		)
		effective_dmg = result["damage"]
		_is_crit = result["is_crit"]
	var tree := get_tree()
	var scene_root := tree.current_scene if tree else null
	if not scene_root:
		return
	var accuracy_malus: float = deg_to_rad(st.accuracy_malus_deg) if st else 0.0
	var spawn_pos := global_position
	var proj_speed := weapon_data.projectile_speed
	var status_eff := weapon_data.status_effect
	var status_ch := weapon_data.status_chance
	var armor_p := weapon_data.armor_pierce
	var size_sc: float = st.projectile_size_scale if st else 1.0
	var aoe_sc: float = st.aoe_size_scale if st else 1.0
	for i in range(count):
		var spread_angle: float = 0.0
		if i > 0:
			var side := 1 if (i % 2 == 1) else -1
			var tier := (i + 1) >> 1
			spread_angle = side * tier * _SPREAD_ANGLE_RAD
		if accuracy_malus > 0.0:
			spread_angle += randf_range(-accuracy_malus, accuracy_malus)
		if not is_instance_valid(scene_root) or not scene_root.is_inside_tree():
			break
		var dir := direction if spread_angle == 0.0 else direction.rotated(spread_angle)
		## PERF-204: Projektil aus dem Pool holen (acquire) statt instantiate() — Pool-Pfad
		## hinter Projectile.USE_PROJECTILE_POOL. acquire ruft _reset_for_reuse(), danach
		## setzt launch() den restlichen Flugzustand.
		var proj: Node2D = Projectile.acquire(p_scene)
		scene_root.add_child(proj)
		proj.global_position = spawn_pos
		var p := proj as Projectile
		if p != null:
			p._owner_player = _owner_body
			p.launch(dir, effective_dmg, proj_speed, pierce_count, split_c, p_scene, _is_crit)
			if st:
				p.apply_size_scale(size_sc)
				p.set_aoe_scale(aoe_sc)
			if status_eff:
				p.set_status(status_eff, status_ch)
			if armor_p > 0.0:
				p.armor_pierce = armor_p
		else:
			if "_owner_player" in proj:
				proj.set("_owner_player", _owner_body)
			if proj.has_method("launch"):
				proj.launch(dir, effective_dmg, proj_speed, pierce_count, split_c, p_scene, _is_crit)
			if st and proj.has_method("apply_size_scale"):
				proj.apply_size_scale(size_sc)
			if st and proj.has_method("set_aoe_scale"):
				proj.set_aoe_scale(aoe_sc)
			if status_eff and proj.has_method("set_status"):
				proj.set_status(status_eff, status_ch)
			if armor_p > 0.0 and "armor_pierce" in proj:
				proj.set("armor_pierce", armor_p)

## Spawnt Impact-VFX an der Gegnerposition mit der passenden Kategorie-Farbe.
func _spawn_melee_impact(pos: Vector2, enemy: Node2D) -> void:
	if not ImpactVFX.can_spawn():
		return
	var tree := get_tree()
	var scene_root := tree.current_scene if tree else null
	if not scene_root:
		return
	## PERF-205: Impact-VFX aus dem Pool holen (acquire) statt instantiate(). configure()
	## setzt die treffer-spezifischen Felder VOR add_child, da _enter_tree den Burst zündet.
	var cat_v: Variant = enemy.get("enemy_category")
	var cat: int = int(cat_v) if cat_v != null else 1
	var vfx := ImpactVFX.acquire(_MELEE_IMPACT_VFX)
	vfx.global_position = pos
	vfx.configure(
		_MELEE_IMPACT_COLORS.get(cat, _MELEE_IMPACT_COLORS[1]),
		SettingsManager.get_vfx_alpha() if SettingsManager else 1.0,
		cat
	)
	ImpactVFX.get_layer(scene_root, cat).add_child(vfx)


## Gibt den shared Gegner-Snapshot zurueck — einmal pro Physics-Frame gebaut (EnemyQueryCache).
## Kein neues Array pro Aufruf; bei sort_custom eine lokale Kopie erstellen.
func _snapshot_enemies() -> Array[Node2D]:
	return EnemyQueryCache.get_enemy_nodes_2d()


## Gibt alle Gegner zurueck, die sich innerhalb von radius Pixeln befinden.
## from_pos: Ursprungspunkt (Standard: _owner_body.global_position).
func _get_enemies_in_radius(radius: float, from_pos: Vector2 = Vector2.INF) -> Array[Node2D]:
	var result: Array[Node2D] = []
	var origin := _owner_body.global_position if from_pos == Vector2.INF else from_pos
	var ox := origin.x
	var oy := origin.y
	var radius_sq := radius * radius
	var enemies := _snapshot_enemies()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > radius or dx < -radius:
			continue
		var dy := ep.y - oy
		if dy > radius or dy < -radius:
			continue
		if dx * dx + dy * dy <= radius_sq:
			var enemy := enemies[i]
			if is_instance_valid(enemy):
				result.append(enemy)
	return result


## Gibt alle Gegner zurueck, die sich im Kegel befinden.
## direction: Normalisierter Richtungsvektor. half_angle_rad: Halber Oeffnungswinkel in Rad.
## range_px: Maximale Reichweite in Pixeln.
func _get_enemies_in_cone(direction: Vector2, half_angle_rad: float, range_px: float) -> Array[Node2D]:
	var result: Array[Node2D] = []
	if not _owner_body or not is_instance_valid(_owner_body):
		return result
	var origin := _owner_body.global_position
	var ox := origin.x
	var oy := origin.y
	var dir_norm := direction.normalized()
	var dnx := dir_norm.x
	var dny := dir_norm.y
	var range_sq := range_px * range_px
	var cos_half := cos(half_angle_rad)
	var cos_half_sq := cos_half * cos_half
	var enemies := _snapshot_enemies()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > range_px or dx < -range_px:
			continue
		var dy := ep.y - oy
		if dy > range_px or dy < -range_px:
			continue
		var dist_sq := dx * dx + dy * dy
		if dist_sq > range_sq:
			continue
		if dist_sq < 0.0001:
			var enemy0 := enemies[i]
			if is_instance_valid(enemy0):
				result.append(enemy0)
			continue
		var dot := dnx * dx + dny * dy
		if cos_half >= 0.0:
			if dot >= 0.0 and dot * dot >= cos_half_sq * dist_sq:
				var enemy1 := enemies[i]
				if is_instance_valid(enemy1):
					result.append(enemy1)
		else:
			if dot >= 0.0 or dot * dot <= cos_half_sq * dist_sq:
				var enemy2 := enemies[i]
				if is_instance_valid(enemy2):
					result.append(enemy2)
	return result

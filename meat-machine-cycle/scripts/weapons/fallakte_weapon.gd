class_name FallakteWeapon
extends WeaponBase
## Maxim — Die Fallakte (Orbiting Spiral)
## Leitz-Ordner kreisen um den Spieler und spiralen zwischen BASE und MAX Radius.
## Multishot → mehr Ordner (Helix). AoE → groesserer Max-Radius. Proj-Size → groessere Hitbox.

const BASE_ORBIT_RADIUS := 20.0
const MAX_ORBIT_RADIUS := 110.0
const EXPANSION_SPEED := 80.0
const BASE_ORBIT_SPEED_DEG := 120.0
const CONTACT_COOLDOWN := 0.5

const _SPRITE_SCALE := 0.14
const _COLLISION_RADIUS := 18.0
const _COLLISION_MASK_ENEMIES := 16

const _SPRITE_TEX := preload("res://assets/weapons/fallakte.png")

var _angle: float = 0.0
var _current_radius: float = BASE_ORBIT_RADIUS
var _expanding: bool = true
var _contact_timers: Dictionary = {}
var _extra_folders: Array = []
var _last_proj_size: float = -1.0
# R5-PROJ-03: Kontakt-Check gedrosselt (ORBIT_CONTACT_TICK_INTERVAL) + wiederverwendete
# Container statt Alloc/Frame (Pattern aus spreadsheet_weapon R3-PERF-02).
var _contact_tick_accum: float = 0.0
var _expired_cache: Array = []
var _hitboxes_cache: Array[Area2D] = []
var _snap := {"atk_speed": 1.0, "aoe_scale": 1.0, "proj_count": 1, "proj_size": 1.0, "has_stats": false}

var _sprite: Sprite2D
var _hitbox: Area2D
var _col_shape: CircleShape2D


func _ready() -> void:
	auto_fire = false
	_build_visuals()


func _build_visuals() -> void:
	if _sprite:
		return
	_sprite = Sprite2D.new()
	_sprite.texture = _SPRITE_TEX
	_sprite.scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE)
	add_child(_sprite)

	_hitbox = Area2D.new()
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = _COLLISION_MASK_ENEMIES
	_hitbox.monitoring = true
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _COLLISION_RADIUS
	_col_shape = circle
	col.shape = circle
	_hitbox.add_child(col)
	add_child(_hitbox)


func _process(delta: float) -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	var snap := _read_stats_snapshot()
	_sync_from_stats(snap)
	_update_spiral(delta, snap["atk_speed"], snap["aoe_scale"])
	# R5-PROJ-03: Kontakt-Check gedrosselt statt jeden Frame; akkumuliertes delta
	# haelt die Cooldown-Timer korrekt.
	if CoopManager._active and not CoopManager.is_host():
		return
	_contact_tick_accum += delta
	if _contact_tick_accum >= ORBIT_CONTACT_TICK_INTERVAL:
		_tick_contact(_contact_tick_accum)
		_contact_tick_accum = 0.0


func _read_stats_snapshot() -> Dictionary:
	# R5-PROJ-03: mutiert das Member-Dict statt pro Frame ein neues zu allozieren.
	_snap["has_stats"] = false
	_snap["atk_speed"] = 1.0
	_snap["aoe_scale"] = 1.0
	_snap["proj_count"] = 1
	_snap["proj_size"] = 1.0
	var st = _owner_body.get("stats")
	if st is CharacterStats:
		_snap["has_stats"] = true
		_snap["atk_speed"] = st.get_effective_attack_speed()
		_snap["aoe_scale"] = st.aoe_size_scale
		_snap["proj_count"] = maxi(1, st.projectile_count)
		_snap["proj_size"] = st.projectile_size_scale
	return _snap


func _sync_from_stats(snap: Dictionary) -> void:
	if not snap["has_stats"]:
		return
	_sync_folders(int(snap["proj_count"]) - 1)
	var proj_size: float = snap["proj_size"]
	if not is_equal_approx(proj_size, _last_proj_size):
		_apply_proj_size(proj_size)
		_last_proj_size = proj_size


func _update_spiral(delta: float, atk_speed: float, aoe_scale: float) -> void:
	var max_radius := MAX_ORBIT_RADIUS * aoe_scale

	if _expanding:
		_current_radius += EXPANSION_SPEED * delta
		if _current_radius >= max_radius:
			_expanding = false
	else:
		_current_radius -= EXPANSION_SPEED * delta
		if _current_radius <= BASE_ORBIT_RADIUS:
			_expanding = true
	_current_radius = clampf(_current_radius, BASE_ORBIT_RADIUS, max_radius)

	_angle += deg_to_rad(BASE_ORBIT_SPEED_DEG * atk_speed * delta)

	var total := 1 + _extra_folders.size()
	for i in total:
		var a := _angle + TAU / total * i
		var world_pos := _owner_body.global_position + Vector2(cos(a), sin(a)) * _current_radius
		if i == 0:
			global_position = world_pos
			if _sprite and is_instance_valid(_sprite):
				_sprite.rotation = a + PI * 0.5
		else:
			var fld: Dictionary = _extra_folders[i - 1]
			if is_instance_valid(fld["node"]):
				(fld["node"] as Node2D).global_position = world_pos
			if is_instance_valid(fld["sprite"]):
				(fld["sprite"] as Sprite2D).rotation = a + PI * 0.5


func _sync_folders(wanted: int) -> void:
	while _extra_folders.size() > wanted:
		var fld: Dictionary = _extra_folders.pop_back()
		if is_instance_valid(fld["node"]):
			(fld["node"] as Node).queue_free()
	while _extra_folders.size() < wanted:
		var folder := _make_folder()
		if folder.is_empty():
			break  # R3-STAB-02: keine Szene aktiv (Szenenwechsel) → naechsten Frame nachziehen
		_extra_folders.append(folder)


func _make_folder() -> Dictionary:
	var node := Node2D.new()
	var spr := Sprite2D.new()
	spr.texture = _SPRITE_TEX
	var s := maxf(_last_proj_size, 1.0)
	spr.scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * s
	node.add_child(spr)
	var hb := Area2D.new()
	hb.collision_layer = 0
	hb.collision_mask = _COLLISION_MASK_ENEMIES
	hb.monitoring = true
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _COLLISION_RADIUS * s
	col.shape = circle
	hb.add_child(col)
	node.add_child(hb)
	# R3-STAB-02: Szenenwechsel-sicher; ohne aktive Szene keinen Folder erzeugen.
	if not SceneHelper.spawn_into_scene(get_tree(), node):
		return {}
	return {"node": node, "sprite": spr, "hitbox": hb}


func _apply_proj_size(sc: float) -> void:
	var s := maxf(sc, 0.1)
	if _col_shape:
		_col_shape.radius = _COLLISION_RADIUS * s
	if _sprite and is_instance_valid(_sprite):
		_sprite.scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * s
	for fld in _extra_folders:
		if is_instance_valid(fld["sprite"]):
			(fld["sprite"] as Sprite2D).scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * s
		if not is_instance_valid(fld["hitbox"]):
			continue
		for child in (fld["hitbox"] as Area2D).get_children():
			if child is CollisionShape2D:
				var cs := (child as CollisionShape2D).shape
				if cs is CircleShape2D:
					(cs as CircleShape2D).radius = _COLLISION_RADIUS * s


func _tick_contact(delta: float) -> void:
	# R5-PROJ-03: wiederverwendete Member-Container statt Alloc pro Aufruf.
	_expired_cache.clear()
	for k in _contact_timers:
		_contact_timers[k] -= delta
		if _contact_timers[k] <= 0.0:
			_expired_cache.append(k)
	for k in _expired_cache:
		_contact_timers.erase(k)

	var st = _owner_body.get("stats") if _owner_body else null
	_hitboxes_cache.clear()
	if _hitbox and is_instance_valid(_hitbox):
		_hitboxes_cache.append(_hitbox)
	for fld in _extra_folders:
		if is_instance_valid(fld["hitbox"]):
			_hitboxes_cache.append(fld["hitbox"] as Area2D)
	for hb: Area2D in _hitboxes_cache:
		if not is_instance_valid(hb) or not hb.monitoring:
			continue
		for area_raw: Variant in hb.get_overlapping_areas().duplicate():
			if not is_instance_valid(area_raw) or not (area_raw is Hurtbox):
				continue
			var area := area_raw as Hurtbox
			var enemy := area.get_parent()
			if not is_instance_valid(enemy) or not (enemy is Node2D):
				continue
			var enemy_id := enemy.get_instance_id()
			if enemy_id in _contact_timers:
				continue
			var dmg := weapon_data.damage if weapon_data else 10.0
			var is_crit := false
			if st is CharacterStats:
				var result := DamageCalculator.calculate(
					dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st),
					0.0, st.get_effective_crit_chance(), st.crit_multiplier)
				dmg = result["damage"]
				is_crit = bool(result["is_crit"])
			area.receive_hit(dmg, 10.0,
				((enemy as Node2D).global_position - global_position).normalized(), self, is_crit)
			_contact_timers[enemy_id] = CONTACT_COOLDOWN

	var radius_sq := _COLLISION_RADIUS * _COLLISION_RADIUS
	for deco_raw: Variant in DecorationQueryCache.get_decorations().duplicate():
		if not is_instance_valid(deco_raw) or not (deco_raw is Node2D):
			continue
		var deco := deco_raw as Node2D
		var deco_id := deco.get_instance_id()
		if deco_id in _contact_timers:
			continue
		var hit_hb: Area2D = null
		for hb: Area2D in _hitboxes_cache:
			if is_instance_valid(hb) and hb.monitoring and \
					(deco.global_position - hb.global_position).length_squared() <= radius_sq:
				hit_hb = hb
				break
		if hit_hb == null:
			continue
		var hurtbox := deco.get_node_or_null("Hurtbox")
		if not (hurtbox and hurtbox.has_method("receive_hit")):
			continue
		var dmg := weapon_data.damage if weapon_data else 10.0
		var is_crit := false
		if st is CharacterStats:
			var result := DamageCalculator.calculate(
				dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
			dmg = result["damage"]
			is_crit = bool(result["is_crit"])
		hurtbox.receive_hit(dmg, 10.0, (deco.global_position - hit_hb.global_position).normalized(), self, is_crit)
		_contact_timers[deco_id] = CONTACT_COOLDOWN


func _exit_tree() -> void:
	for fld in _extra_folders:
		if is_instance_valid(fld["node"]):
			(fld["node"] as Node).queue_free()
	_extra_folders.clear()

class_name SpreadsheetWeapon
extends WeaponBase

const BASE_ORBIT_RADIUS  := 53.3
const BASE_ORBIT_SPEED   := 234.0   ## deg/s — eine Rotation alle ~1.54s (+30%)
const FORMULA_INTERVAL   := 5.0
const CONTACT_COOLDOWN   := 0.5

# ---- Visuals ----
const _SPRITE_SCALE      := 0.2    # 4x4-Loop-Sheet @256px/Frame -> ~47px on-screen (wie altes Chart-Asset)
const _SHEET_HFRAMES     := 4
const _SHEET_VFRAMES     := 4
const _SHEET_FRAMES      := 16
const _ANIM_FPS          := 8.0    ## 16 Frames über die 2s-Loop-Periode des Quell-Videos
const _COLLISION_RADIUS  := 20.0
const _COLLISION_MASK_ENEMIES := 16

# ---- Combat ----
const _DEFAULT_DAMAGE    := 12.0
const _CONTACT_KNOCKBACK := 20.0

# ---- Formula: =SUM() ----
const _SUM_RADIUS        := 100.0
const _SUM_RADIUS_SQ     := _SUM_RADIUS * _SUM_RADIUS
const _SUM_DAMAGE        := 20.0
const _SUM_RING_COLOR    := Color(0.3, 1.0, 0.3, 0.8)

# ---- Formula: =IF() ----
const _IF_HP_THRESHOLD   := 0.5
const _IF_BOOST_LOW      := 2.0    # HP < threshold → stronger boost
const _IF_DURATION_LOW   := 3.0
const _IF_BOOST_HIGH     := 1.5
const _IF_DURATION_HIGH  := 2.0

# ---- Formula: =RAND() ----
const _RAND_RADIUS_SQ    := 22500.0   # 150² — status-effect reach

# ---- Formula: =DELETE ROW ----
const _DELETE_ROW_DAMAGE := 300.0

# ---- Formula: =CIRCULAR REF ----
const _CIRC_REF_COUNT       := 12
const _CIRC_REF_ANGLE_STEP  := 30.0   # 360/12
const _CIRC_REF_SPEED       := 280.0
const _CIRC_REF_KNOCKBACK   := 15.0

# ---- Formula: #REF! ----
const _REF_HIDE_DURATION := 1.2

# ---- Ring VFX ----
const _RING_SEGMENTS     := 32

# ---- ROI-Hit-Partikel ("Viszeraler Profit": grüne Pixel-Pfeile statt Blut) ----
const _ROI_AMOUNT        := 6
const _ROI_LIFETIME      := 0.5
const _ROI_COLOR         := Color(0.35, 1.0, 0.3)
const _ROI_MAX_ACTIVE    := 12   # globaler Cap, analog Projektil-VFX

const _SPRITE_TEX  := preload("res://assets/weapons/wpn_schwebende_tabellenkalkulation_loop_4x4.png")
const _PROJ_SCENE  := preload("res://scenes/weapons/spreadsheet_circular_projectile.tscn")
const _TOXIC       := preload("res://resources/status_effects/toxic_data.tres")
const _BURN        := preload("res://resources/status_effects/burning_data.tres")
const _FREEZE      := preload("res://resources/status_effects/frozen_data.tres")

static var _roi_arrow_tex: ImageTexture
static var _roi_proc_mat: ParticleProcessMaterial
static var _active_roi_bursts: int = 0

var _angle: float = 0.0
var _anim_timer: float = 0.0
var _formula_timer: float = 0.0
var _speed_mult: float = 1.0
var _speed_boost_timer: float = 0.0
var _delete_row_used := false
var _hidden_timer: float = 0.0
var _contact_timers: Dictionary = {}
var _extra_orbiters: Array = []

var _sprite: Sprite2D
var _hitbox: Area2D
var _col_shape: CircleShape2D
var _hologram_mat: CanvasItemMaterial = null
var _last_proj_size: float = -1.0
# R3-PERF-02: wiederverwendete Container statt Alloc/Frame.
var _snap := {"atk_speed": 1.0, "aoe_scale": 1.0, "proj_count": 1, "proj_size": 1.0, "has_stats": false}
var _hitboxes_cache: Array[Area2D] = []
var _expired_cache: Array = []
# R5-PROJ-03: Kontakt-Check gedrosselt (ORBIT_CONTACT_TICK_INTERVAL) statt jeden Frame.
var _contact_tick_accum: float = 0.0


func _ready() -> void:
	auto_fire = false
	_build_visuals()


func _build_visuals() -> void:
	if _sprite:
		return  # idempotent — auch bei direktem Test-Aufruf sicher
	_sprite = Sprite2D.new()
	_setup_sheet_sprite(_sprite)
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
	_rebuild_hitbox_cache()



## Gemeinsames Sheet-Setup für Haupt- und Extra-Orbiter.
func _setup_sheet_sprite(spr: Sprite2D) -> void:
	if _hologram_mat == null:
		_hologram_mat = CanvasItemMaterial.new()
		_hologram_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	spr.texture = _SPRITE_TEX
	spr.hframes = _SHEET_HFRAMES
	spr.vframes = _SHEET_VFRAMES
	spr.frame = _sprite.frame if (_sprite and spr != _sprite) else 0
	spr.material = _hologram_mat


func _process(delta: float) -> void:
	if not _owner_body or not is_instance_valid(_owner_body):
		return

	_handle_timers(delta)
	_advance_sheet_anim(delta)
	var stats_snapshot := _read_stats_snapshot()
	_sync_from_stats(stats_snapshot)
	_update_orbiters(delta, stats_snapshot["atk_speed"], stats_snapshot["aoe_scale"])
	# R5-PROJ-03: Kontakt-Check gedrosselt statt jeden Frame; akkumuliertes delta
	# haelt die Cooldown-Timer korrekt.
	if CoopManager._active and not CoopManager.is_host():
		return
	_contact_tick_accum += delta
	if _contact_tick_accum >= ORBIT_CONTACT_TICK_INTERVAL:
		_tick_contact(_contact_tick_accum)
		_contact_tick_accum = 0.0
	_advance_formula_timer(delta)


## Taktet den 16-Frame-Hologramm-Loop; Extra-Orbiter laufen frame-synchron.
func _advance_sheet_anim(delta: float) -> void:
	if not _sprite:
		return
	_anim_timer = fmod(_anim_timer + delta, _SHEET_FRAMES / _ANIM_FPS)
	var f := int(_anim_timer * _ANIM_FPS) % _SHEET_FRAMES
	if f == _sprite.frame:
		return
	_sprite.frame = f
	for orb in _extra_orbiters:
		(orb["sprite"] as Sprite2D).frame = f


## Liest Owner-Stats in ein Snapshot-Dict (neutrale Defaults, falls Stats fehlen).
func _read_stats_snapshot() -> Dictionary:
	# R3-PERF-02: mutiert das Member-Dict statt pro Frame ein neues zu allozieren.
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


## Passt Orbiter-Count + Größe an aktuelle Stats an (nur wenn Stats existieren).
func _sync_from_stats(snap: Dictionary) -> void:
	if not snap["has_stats"]:
		return
	_sync_orbiters(int(snap["proj_count"]) - 1)
	var proj_size: float = snap["proj_size"]
	if not is_equal_approx(proj_size, _last_proj_size):
		_apply_proj_size(proj_size)
		_last_proj_size = proj_size


## Taktet den Formel-Zyklus; triggert alle FORMULA_INTERVAL Sekunden eine Formel.
func _advance_formula_timer(delta: float) -> void:
	_formula_timer += delta
	if _formula_timer >= FORMULA_INTERVAL:
		_formula_timer = 0.0
		_proc_formula()


func _handle_timers(delta: float) -> void:
	if _speed_boost_timer > 0.0:
		_speed_boost_timer -= delta
		if _speed_boost_timer <= 0.0:
			_speed_mult = 1.0

	if _hidden_timer > 0.0:
		_hidden_timer -= delta
		if _hidden_timer <= 0.0:
			if _sprite and is_instance_valid(_sprite):
				_sprite.visible = true
			if _hitbox and is_instance_valid(_hitbox):
				_hitbox.monitoring = true


func _update_orbiters(delta: float, atk_speed: float, aoe_scale: float) -> void:
	var orbit_radius := BASE_ORBIT_RADIUS * aoe_scale
	_angle += deg_to_rad(BASE_ORBIT_SPEED * atk_speed * _speed_mult * delta)

	# Sprites rotieren bewusst NICHT mit dem Orbitwinkel — die Drohnen-Basis
	# bleibt immer unten (Hologramm projiziert nach oben).
	var total := 1 + _extra_orbiters.size()
	for i in total:
		var a := _angle + TAU / total * i
		var world_pos := _owner_body.global_position + Vector2(cos(a), sin(a)) * orbit_radius
		if i == 0:
			global_position = world_pos
		else:
			var orb: Dictionary = _extra_orbiters[i - 1]
			if is_instance_valid(orb["node"]):
				(orb["node"] as Node2D).global_position = world_pos


func _sync_orbiters(wanted: int) -> void:
	var changed := false
	while _extra_orbiters.size() > wanted:
		var orb: Dictionary = _extra_orbiters.pop_back()
		if is_instance_valid(orb["node"]):
			(orb["node"] as Node).queue_free()
		changed = true
	while _extra_orbiters.size() < wanted:
		var orb := _make_orbiter()
		if orb.is_empty():
			break  # R3-STAB-02: keine Szene aktiv (Szenenwechsel) → naechsten Frame nachziehen
		_extra_orbiters.append(orb)
		changed = true
	if changed:
		_rebuild_hitbox_cache()


## R3-PERF-02: Hitbox-Liste nur bei Orbiter-Aenderung neu bauen statt pro Frame in _tick_contact.
func _rebuild_hitbox_cache() -> void:
	_hitboxes_cache.clear()
	if _hitbox and is_instance_valid(_hitbox):
		_hitboxes_cache.append(_hitbox)
	for orb in _extra_orbiters:
		if is_instance_valid(orb["hitbox"]):
			_hitboxes_cache.append(orb["hitbox"] as Area2D)


func _make_orbiter() -> Dictionary:
	var node := Node2D.new()
	var spr := Sprite2D.new()
	_setup_sheet_sprite(spr)
	var _s := maxf(_last_proj_size, 1.0)
	spr.scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * _s
	node.add_child(spr)
	var hb := Area2D.new()
	hb.collision_layer = 0
	hb.collision_mask = _COLLISION_MASK_ENEMIES
	hb.monitoring = true
	var col := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = _COLLISION_RADIUS * _s
	col.shape = circle
	hb.add_child(col)
	node.add_child(hb)
	# R3-STAB-02: Szenenwechsel-sicher; ohne aktive Szene keinen Orbiter erzeugen.
	if not SceneHelper.spawn_into_scene(get_tree(), node):
		return {}
	return {"node": node, "sprite": spr, "hitbox": hb}


func _apply_proj_size(sc: float) -> void:
	var s := maxf(sc, 0.1)
	if _col_shape:
		_col_shape.radius = _COLLISION_RADIUS * s
	if _sprite and is_instance_valid(_sprite):
		_sprite.scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * s
	for orb in _extra_orbiters:
		if is_instance_valid(orb["sprite"]):
			(orb["sprite"] as Sprite2D).scale = Vector2(_SPRITE_SCALE, _SPRITE_SCALE) * s
		if not is_instance_valid(orb["hitbox"]):
			continue
		for child in (orb["hitbox"] as Area2D).get_children():
			if child is CollisionShape2D:
				var cs := (child as CollisionShape2D).shape
				if cs is CircleShape2D:
					(cs as CircleShape2D).radius = _COLLISION_RADIUS * s


func _exit_tree() -> void:
	for orb in _extra_orbiters:
		if is_instance_valid(orb["node"]):
			(orb["node"] as Node).queue_free()
	_extra_orbiters.clear()


func _tick_contact(delta: float) -> void:
	# R3-PERF-02: wiederverwendete Member-Container statt Alloc/Frame.
	_expired_cache.clear()
	for k in _contact_timers:
		_contact_timers[k] -= delta
		if _contact_timers[k] <= 0.0:
			_expired_cache.append(k)
	for k in _expired_cache:
		_contact_timers.erase(k)

	var st = _owner_body.get("stats") if _owner_body else null
	for hb: Area2D in _hitboxes_cache:
		if not is_instance_valid(hb) or not hb.monitoring:
			continue
		for area_raw: Variant in hb.get_overlapping_areas():
			if not is_instance_valid(area_raw) or not (area_raw is Hurtbox):
				continue
			var area := area_raw as Hurtbox
			var enemy := area.get_parent()
			if not is_instance_valid(enemy) or not (enemy is Node2D):
				continue
			var enemy_id := enemy.get_instance_id()
			if enemy_id in _contact_timers:
				continue
			var dmg := weapon_data.damage if weapon_data else _DEFAULT_DAMAGE
			var is_crit := false
			if st is CharacterStats:
				var result := DamageCalculator.calculate(
					dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st),
					0.0, st.get_effective_crit_chance(), st.crit_multiplier)
				dmg = result["damage"]
				is_crit = bool(result["is_crit"])
			var enemy_pos := (enemy as Node2D).global_position
			area.receive_hit(dmg, _CONTACT_KNOCKBACK, (enemy_pos - global_position).normalized(), self, is_crit)
			_contact_timers[enemy_id] = CONTACT_COOLDOWN
			_spawn_roi_burst(enemy_pos)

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
		var dmg := weapon_data.damage if weapon_data else _DEFAULT_DAMAGE
		var is_crit := false
		if st is CharacterStats:
			var result := DamageCalculator.calculate(
				dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
			dmg = result["damage"]
			is_crit = bool(result["is_crit"])
		var deco_pos := deco.global_position
		hurtbox.receive_hit(dmg, _CONTACT_KNOCKBACK, (deco_pos - hit_hb.global_position).normalized(), self, is_crit)
		_contact_timers[deco_id] = CONTACT_COOLDOWN
		_spawn_roi_burst(deco_pos)


func _proc_formula() -> void:
	var pool := ["=SUM()", "=IF(hp<50%)", "=RAND()", "=CIRCULAR REF", "#REF!"]
	if not _delete_row_used:
		pool.append("=DELETE ROW")
	var formula: String = pool[randi() % pool.size()]
	_flash_sprite()
	match formula:
		"=SUM()":         _f_sum()
		"=IF(hp<50%)":    _f_if()
		"=RAND()":        _f_rand()
		"=DELETE ROW":    _f_delete_row()
		"=CIRCULAR REF":  _f_circular_ref()
		"#REF!":          _f_ref()


func _f_sum() -> void:
	for e_raw: Variant in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		if global_position.distance_squared_to(e.global_position) > _SUM_RADIUS_SQ:
			continue
		var hb = e.get_node_or_null("Hurtbox")
		if hb is Hurtbox:
			(hb as Hurtbox).receive_hit(_SUM_DAMAGE, 0.0, Vector2.ZERO, self)
	_spawn_ring(_SUM_RADIUS, _SUM_RING_COLOR)


func _f_if() -> void:
	var hp_pct := _get_player_hp_pct()
	if hp_pct < _IF_HP_THRESHOLD:
		_speed_mult = _IF_BOOST_LOW
		_speed_boost_timer = _IF_DURATION_LOW
	else:
		_speed_mult = _IF_BOOST_HIGH
		_speed_boost_timer = _IF_DURATION_HIGH


func _f_rand() -> void:
	var effects := [_TOXIC, _BURN, _FREEZE]
	for e_raw: Variant in EnemyQueryCache.get_enemies().duplicate():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		if global_position.distance_squared_to(e.global_position) > _RAND_RADIUS_SQ:
			continue
		if e.has_method("apply_status"):
			e.apply_status(effects[randi() % effects.size()], self)


func _f_delete_row() -> void:
	# SWARM-BUG-71: Once-per-Run-Flag erst bei tatsächlichem Treffer setzen —
	# ohne Ziel bleibt die Formel im Pool statt wirkungslos verbraucht zu werden.
	var nearest := _find_nearest_enemy()
	if not nearest or not is_instance_valid(nearest):
		return
	var hb = nearest.get_node_or_null("Hurtbox")
	if hb is Hurtbox:
		_delete_row_used = true
		_flash_screen()
		var dmg := _DELETE_ROW_DAMAGE
		var is_crit := false
		var st = _owner_body.get("stats") if _owner_body else null
		if st is CharacterStats:
			var result := DamageCalculator.calculate(
				dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
			dmg = result["damage"]
			is_crit = bool(result["is_crit"])
		(hb as Hurtbox).receive_hit(dmg, 0.0, Vector2.ZERO, self, is_crit)


func _f_circular_ref() -> void:
	var dmg := _DEFAULT_DAMAGE
	var is_crit := false
	var st = _owner_body.get("stats") if _owner_body else null
	if st is CharacterStats:
		var result := DamageCalculator.calculate(dmg, 1.0, WeaponBase.get_effective_damage_multiplier(st), 0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = result["damage"]
		is_crit = bool(result["is_crit"])
	for i in _CIRC_REF_COUNT:
		var dir := Vector2.from_angle(deg_to_rad(i * _CIRC_REF_ANGLE_STEP))
		var proj: Node2D = Projectile.acquire(_PROJ_SCENE)
		# R3-STAB-02: Szenenwechsel-sicher (Loop → continue).
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			continue
		proj.global_position = global_position
		if proj is Projectile:
			(proj as Projectile)._owner_player = _owner_body
		if proj.has_method("launch"):
			proj.launch(dir, dmg, _CIRC_REF_SPEED, 0, 0, _PROJ_SCENE, is_crit)


func _f_ref() -> void:
	if _sprite and is_instance_valid(_sprite):
		_sprite.visible = false
	if _hitbox and is_instance_valid(_hitbox):
		_hitbox.monitoring = false
	_hidden_timer = _REF_HIDE_DURATION
	_angle = randf() * TAU


func _spawn_ring(radius: float, color: Color) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var ring := Line2D.new()
	var vfx_alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	ring.default_color = Color(color.r, color.g, color.b, color.a * vfx_alpha)
	ring.width = 3.0
	ring.closed = true
	var pts := PackedVector2Array()
	for i in _RING_SEGMENTS:
		var a := (float(i) / float(_RING_SEGMENTS)) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	ring.points = pts
	ring.scale = Vector2(0.01, 0.01)
	ring.global_position = global_position
	# R3-STAB-02: Szenenwechsel-sicher.
	if not SceneHelper.spawn_into_scene(get_tree(), ring):
		return
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE, 0.25).set_ease(Tween.EASE_OUT)
	tw.tween_interval(0.1)
	tw.tween_property(ring, "modulate:a", 0.0, 0.3)
	tw.tween_callback(ring.queue_free)


func _get_player_hp_pct() -> float:
	if not _owner_body:
		return 1.0
	var hc := _owner_body.get_node_or_null("HealthComponent")
	if hc and hc.get("max_hp") and (hc.max_hp as float) > 0.0:
		return (hc.current_hp as float) / (hc.max_hp as float)
	return 1.0


func _flash_sprite() -> void:
	if not (_sprite and is_instance_valid(_sprite)):
		return
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	var orig := _sprite.scale
	var tw := create_tween()
	tw.tween_property(_sprite, "scale", orig * 1.6, 0.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(_sprite, "scale", orig, 0.15).set_ease(Tween.EASE_IN)


## "Viszeraler Profit": grüne Pixel-Pfeile explodieren aus dem getroffenen Gegner
## (statt Blut — Gegner-Schmerz = finanzieller Aufstieg). Liefert den Particles-Node
## oder null (Cap erreicht / keine Szene aktiv).
func _spawn_roi_burst(pos: Vector2) -> GPUParticles2D:
	if SettingsManager and SettingsManager.vfx_disabled():
		return null
	if _active_roi_bursts >= _ROI_MAX_ACTIVE:
		return null
	var p := _build_roi_burst()
	if not SceneHelper.spawn_into_scene(get_tree(), p):
		return null
	_active_roi_bursts += 1
	p.tree_exiting.connect(_on_roi_burst_exiting, CONNECT_ONE_SHOT)
	p.global_position = pos
	p.emitting = true
	var tw := p.create_tween()
	tw.tween_interval(_ROI_LIFETIME + 0.2)
	tw.tween_callback(p.queue_free)
	return p


static func _on_roi_burst_exiting() -> void:
	_active_roi_bursts = maxi(_active_roi_bursts - 1, 0)


func _build_roi_burst() -> GPUParticles2D:
	var p := GPUParticles2D.new()
	p.one_shot = true
	p.amount = _ROI_AMOUNT
	p.lifetime = _ROI_LIFETIME
	p.explosiveness = 1.0
	p.emitting = false
	p.texture = _get_roi_arrow_tex()
	p.process_material = _get_roi_proc_mat()
	const _ADD_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")
	p.material = _ADD_MAT
	return p


static func _get_roi_proc_mat() -> ParticleProcessMaterial:
	if _roi_proc_mat:
		return _roi_proc_mat
	var mat := ParticleProcessMaterial.new()
	mat.direction = Vector3(0.0, -1.0, 0.0)
	mat.spread = 35.0
	mat.initial_velocity_min = 40.0
	mat.initial_velocity_max = 90.0
	mat.gravity = Vector3(0.0, -60.0, 0.0)   # Pfeile driften nach oben — Profit steigt
	mat.scale_min = 1.5
	mat.scale_max = 2.5
	_roi_proc_mat = mat
	return _roi_proc_mat


## 7x9-Pixel-Pfeil nach oben in Neon-Grün, einmalig erzeugt und geteilt.
static func _get_roi_arrow_tex() -> ImageTexture:
	if _roi_arrow_tex:
		return _roi_arrow_tex
	var img := Image.create(7, 9, false, Image.FORMAT_RGBA8)
	for y in 9:
		img.set_pixel(3, y, _ROI_COLOR)
	img.set_pixel(2, 1, _ROI_COLOR)
	img.set_pixel(4, 1, _ROI_COLOR)
	img.set_pixel(1, 2, _ROI_COLOR)
	img.set_pixel(5, 2, _ROI_COLOR)
	_roi_arrow_tex = ImageTexture.create_from_image(img)
	return _roi_arrow_tex


func _flash_screen() -> void:
	# ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion auf 0.20, CanvasLayer + leak-safe Tween).
	ScreenFX.flash(self, Color(1.0, 1.0, 1.0, 0.7), 0.35)

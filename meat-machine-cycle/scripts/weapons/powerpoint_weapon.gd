class_name PowerpointWeapon
extends WeaponBase
## PowerPoint-Fernbedienung — 5-Slide-Crescendo-Zyklus (Tags: NERVE, GLITCH).
## Slide 1: Klick-Schuss | 2: 3er-Burst | 3: Piercing-Beam | 4: Slow-Glitch | 5: Punchline-Explosion

const SLIDE_COUNT  := 5
const BURST_SPREAD := 12.0
const AOE_RADIUS   := 60.0
const BEAM_LENGTH  := 650.0

const _PROJ   := preload("res://scenes/weapons/powerpoint_projectile.tscn")
const _SLOWED := preload("res://resources/status_effects/slowed_status.tres")

const _PIE_COLORS: Array[Color] = [
	Color(0.9, 0.18, 0.18), Color(0.2, 0.82, 0.35),
	Color(0.25, 0.52, 1.0), Color(1.0, 0.82, 0.12), Color(0.9, 0.42, 0.1),
]

var _current_slide: int = 0


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var size := 1.0
	if st:
		size = (st as CharacterStats).projectile_size_scale
	match _current_slide:
		0: _slide_einleitung(direction, st, size)
		1: _slide_ueberblick(direction, st, size)
		2: _slide_details(direction, st, size)
		3: _slide_probleme(st)
		4: _slide_fazit(st)
	_current_slide = (_current_slide + 1) % SLIDE_COUNT


func _calc_hit(base: float, st) -> Dictionary:
	if not st:
		return {"damage": base, "is_crit": false}
	return DamageCalculator.calculate(base, 1.0, WeaponBase.get_effective_damage_multiplier(st), 0.0, st.get_effective_crit_chance(), st.crit_multiplier)


func _calc_dmg(base: float, st) -> float:
	return float(_calc_hit(base, st)["damage"])


func _spawn_proj(dir: Vector2, dmg: float, pierce: int, size: float, split: int = 0, is_crit: bool = false, kb_force: float = 80.0) -> Projectile:
	## R5-PROJ-01: Pool-Pfad (acquire) statt instantiate() — wie weapon_base._fire_impl.
	## Per-Schuss hit_enemy-Lambdas werden in Projectile._reset_for_reuse() getrennt.
	var proj: Node2D = Projectile.acquire(_PROJ)
	# R3-STAB-02: Szenenwechsel-sicher; Caller pruefen den Rueckgabewert (if proj).
	if not SceneHelper.spawn_into_scene(get_tree(), proj):
		return null
	proj.global_position = global_position
	if proj is Projectile:
		var p := proj as Projectile
		p._owner_player = _owner_body
		p.knockback_force = kb_force
	if proj.has_method("launch"):
		proj.launch(dir, dmg, weapon_data.projectile_speed, pierce, split, _PROJ, is_crit)
	if proj.has_method("apply_size_scale"):
		proj.apply_size_scale(size)
	return proj as Projectile


# ── Slide 1: Einleitung ─────────────────────────────────────────────────────

func _slide_einleitung(dir: Vector2, st, size: float) -> void:
	SFX.play("shoot_pp_click", -2.0)
	var hit := _calc_hit(8.0, st)
	var pierce: int = st.projectile_pierce if st else 0
	var split: int = st.projectile_split if st else 0
	_spawn_proj(dir, float(hit["damage"]), pierce, size, split, bool(hit["is_crit"]))
	_spawn_flash_vfx(global_position, Color(1.2, 1.2, 1.2, 0.8), 5.0, 0.12)
	ScreenShakeSystem.shake(0.06)


# ── Slide 2: Überblick ──────────────────────────────────────────────────────

func _slide_ueberblick(dir: Vector2, st, size: float) -> void:
	_burst_async(dir, st, size)


func _burst_async(dir: Vector2, st, size: float) -> void:
	var hit := _calc_hit(6.0, st)
	var dmg := float(hit["damage"])
	var is_crit := bool(hit["is_crit"])
	var pierce: int = st.projectile_pierce if st else 0
	var split: int = st.projectile_split if st else 0
	for i in 3:
		if not is_instance_valid(self) or not is_inside_tree():
			return
		SFX.play_varied("shoot_pp_burst", -3.0, 0.1)
		var t := float(i) / 2.0 - 0.5
		var proj := _spawn_proj(dir.rotated(deg_to_rad(BURST_SPREAD * t)), dmg, pierce, size, split, is_crit)
		if proj:
			proj.hit_enemy.connect(func(pos: Vector2) -> void:
					if not is_instance_valid(self):
						return
					_spawn_bullet_points(pos))
		_spawn_flash_vfx(global_position, Color.WHITE, 3.5, 0.08)
		ScreenShakeSystem.shake(0.1)
		if not is_inside_tree():
			return
		await get_tree().create_timer(0.07).timeout
		if not is_instance_valid(self) or not is_inside_tree():
			return


# ── Slide 3: Details ────────────────────────────────────────────────────────

func _slide_details(dir: Vector2, st, size: float) -> void:
	SFX.play("shoot_pp_pierce", -1.0)
	var hit := _calc_hit(15.0, st)
	var pierce: int = 20 + (st.projectile_pierce if st else 0)
	var split: int = st.projectile_split if st else 0
	_spawn_proj(dir, float(hit["damage"]), pierce, size, split, bool(hit["is_crit"]), 135.0)
	_spawn_beam_vfx(global_position, dir, BEAM_LENGTH)
	ScreenShakeSystem.shake(0.18)
	ScreenShakeSystem.zoom_kick(0.016, 75)


# ── Slide 4: Probleme ───────────────────────────────────────────────────────

func _slide_probleme(st) -> void:
	SFX.play("shoot_pp_glitch", -1.0)
	ScreenShakeSystem.shake(0.22)
	ScreenShakeSystem.zoom_kick(0.024, 100)
	_spawn_screen_flash(Color(0.15, 0.35, 1.0, 0.5), 0.15)
	var aoe_r := AOE_RADIUS * ((st as CharacterStats).aoe_size_scale if st else 1.0)
	if EnemyQueryCache:
		var r_sq := aoe_r * aoe_r
		var ox := global_position.x
		var oy := global_position.y
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n := mini(enemies.size(), positions.size())
		for i in n:
			var ep := positions[i]
			var dx := ep.x - ox
			if dx > aoe_r or dx < -aoe_r: continue
			var dy := ep.y - oy
			if dy > aoe_r or dy < -aoe_r: continue
			var d_sq := dx * dx + dy * dy
			if d_sq > r_sq: continue
			var e := enemies[i]
			if not is_instance_valid(e) or e.is_queued_for_deletion(): continue
			if e.has_method("apply_status"):
				e.apply_status(_SLOWED)
			if e.has_method("apply_impact_punch"):
				var push_dir := Vector2(dx, dy) if d_sq > 0.0001 else Vector2.RIGHT
				e.call("apply_impact_punch", 50, push_dir, 155.0, false)
			_flash_enemy_blue(e)
	_spawn_ring_vfx(aoe_r, Color(0.3, 0.5, 1.0, 0.9), global_position)


# ── Slide 5: Fazit ──────────────────────────────────────────────────────────

func _slide_fazit(st) -> void:
	SFX.play("shoot_pp_wumm", 0.0)
	var nearest := _find_nearest_enemy()
	var blast_pos := nearest.global_position if nearest and is_instance_valid(nearest) else global_position
	var hit := _calc_hit(25.0, st)
	var dmg := float(hit["damage"])
	var is_crit := bool(hit["is_crit"])
	var radius := AOE_RADIUS * ((st as CharacterStats).aoe_size_scale if st else 1.0)
	if EnemyQueryCache:
		var r_sq := radius * radius
		var ox := blast_pos.x
		var oy := blast_pos.y
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n := mini(enemies.size(), positions.size())
		var hits: Array[Node2D] = []
		for i in n:
			var ep := positions[i]
			var dx := ep.x - ox
			if dx > radius or dx < -radius: continue
			var dy := ep.y - oy
			if dy > radius or dy < -radius: continue
			if dx * dx + dy * dy > r_sq: continue
			var e := enemies[i]
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				hits.append(e)
		for e: Node2D in hits:
			if not is_instance_valid(e): continue
			var hb: Hurtbox = (e as EnemyBase).hurtbox if e is EnemyBase else (e.get_node_or_null("Hurtbox") as Hurtbox)
			if hb != null:
				hb.receive_hit(dmg, 80.0, (e.global_position - blast_pos).normalized(), self, is_crit)
	# VFX
	ScreenShakeSystem.shake(0.25)
	_spawn_screen_flash(Color(1.0, 0.9, 0.3, 0.55), 0.2)
	_spawn_ring_vfx(radius,        Color(1.0, 0.82, 0.2, 0.95), blast_pos)
	_spawn_ring_vfx(radius * 1.5,  Color(1.0, 0.5,  0.1, 0.6),  blast_pos)
	_spawn_ring_vfx(radius * 2.0,  Color(1.0, 1.0,  1.0, 0.3),  blast_pos)
	_spawn_flash_vfx(blast_pos, Color(1.5, 1.3, 0.5, 0.9), radius * 0.45, 0.3)
	_spawn_pie_debris(blast_pos, radius)


# ── VFX Helpers ──────────────────────────────────────────────────────────────

func _spawn_ring_vfx(radius: float, color: Color, world_pos: Vector2) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var ring := Line2D.new()
	ring.default_color = color
	ring.width = 3.0
	ring.closed = true
	var pts := PackedVector2Array()
	for i in 40:
		var a := (i / 40.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	ring.points = pts
	ring.global_position = world_pos
	ring.scale = Vector2(0.05, 0.05)
	if not SceneHelper.spawn_into_scene(get_tree(), ring):
		return  # R3-STAB-02: Szenenwechsel-sicher
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2.ONE, 0.18).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_interval(0.05)
	tw.tween_property(ring, "modulate:a", 0.0, 0.28)
	tw.tween_callback(ring.queue_free)


func _spawn_flash_vfx(world_pos: Vector2, color: Color, radius: float, duration: float) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var circ := Polygon2D.new()
	var pts := PackedVector2Array()
	for i in 20:
		var a := (i / 20.0) * TAU
		pts.append(Vector2(cos(a), sin(a)) * radius)
	circ.polygon = pts
	circ.color = color
	circ.global_position = world_pos
	const _ADD_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")
	circ.material = _ADD_MAT
	if not SceneHelper.spawn_into_scene(get_tree(), circ):
		return  # R3-STAB-02: Szenenwechsel-sicher
	var tw := circ.create_tween()
	tw.tween_property(circ, "modulate:a", 0.0, duration)
	tw.tween_callback(circ.queue_free)


func _spawn_beam_vfx(from: Vector2, dir: Vector2, length: float) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	const _ADD_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")
	var beam := Line2D.new()
	beam.material = _ADD_MAT
	beam.width = 8.0
	beam.default_color = Color(1.0, 1.0, 1.0, 0.95)
	beam.points = PackedVector2Array([from, from + dir * length])
	# Glow halo (wider, dimmer)
	var halo := Line2D.new()
	halo.material = _ADD_MAT
	halo.width = 22.0
	halo.default_color = Color(0.7, 0.85, 1.0, 0.35)
	halo.points = beam.points
	if not SceneHelper.spawn_into_scene(get_tree(), halo):
		beam.queue_free()
		return  # R3-STAB-02: Szenenwechsel-sicher
	if not SceneHelper.spawn_into_scene(get_tree(), beam):
		halo.queue_free()
		return  # R3-STAB-02: Szenenwechsel-sicher
	var tw := beam.create_tween()
	tw.tween_property(beam, "modulate:a", 0.0, 0.22)
	tw.parallel().tween_property(halo, "modulate:a", 0.0, 0.22)
	tw.tween_callback(func() -> void:
		if is_instance_valid(beam): beam.queue_free()
		if is_instance_valid(halo): halo.queue_free())


func _spawn_screen_flash(color: Color, duration: float) -> void:
	# GD-REV P1.3 / ADR-3: zentral über ScreenFX (deckelt Alpha unter Reduced Motion).
	ScreenFX.flash(self, color, duration)


func _flash_enemy_blue(enemy: Node2D) -> void:
	if not is_instance_valid(enemy):
		return
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	var tw := enemy.create_tween()
	tw.tween_property(enemy, "modulate", Color(0.35, 0.55, 2.2, 1.0), 0.07)
	tw.tween_property(enemy, "modulate", Color(0.6, 0.75, 1.8, 1.0), 0.12)
	tw.tween_property(enemy, "modulate", Color.WHITE, 0.5)


const _MAX_BULLET_PTS: int = 18
static var _active_bullet_pts: int = 0


static func _on_bullet_pt_exiting() -> void:
	_active_bullet_pts = maxi(0, _active_bullet_pts - 1)


func _spawn_bullet_points(impact_pos: Vector2) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	for i in 6:
		if _active_bullet_pts >= _MAX_BULLET_PTS:
			return
		var sq := Polygon2D.new()
		sq.polygon = PackedVector2Array([Vector2(-2,-2), Vector2(2,-2), Vector2(2,2), Vector2(-2,2)])
		sq.color = Color(0.9, 0.95, 1.0)
		sq.global_position = impact_pos + Vector2(randf_range(-6, 6), randf_range(-6, 6))
		if not SceneHelper.spawn_into_scene(get_tree(), sq):
			return  # R3-STAB-02: Szenenwechsel-sicher
		_active_bullet_pts += 1
		sq.tree_exiting.connect(_on_bullet_pt_exiting, CONNECT_ONE_SHOT)
		var target := impact_pos + Vector2.from_angle(randf() * TAU) * randf_range(40, 110)
		var tw := sq.create_tween()
		tw.tween_property(sq, "global_position", target, 0.28).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(sq, "modulate:a", 0.0, 0.28)
		tw.tween_callback(sq.queue_free)


func _spawn_pie_debris(blast_pos: Vector2, radius: float) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	for i in 9:
		var wedge := Polygon2D.new()
		var pts := PackedVector2Array([Vector2.ZERO])
		var sweep := randf_range(0.45, 1.1)
		var start_a := randf() * TAU
		for j in 7:
			var a := start_a + sweep * float(j) / 6.0
			pts.append(Vector2(cos(a), sin(a)) * randf_range(7, 20))
		wedge.polygon = pts
		wedge.color = _PIE_COLORS[i % _PIE_COLORS.size()]
		wedge.global_position = blast_pos
		if not SceneHelper.spawn_into_scene(get_tree(), wedge):
			return  # R3-STAB-02: Szenenwechsel-sicher
		var vel := Vector2.from_angle(randf() * TAU) * randf_range(60, radius * 0.75)
		var tw := wedge.create_tween()
		tw.tween_property(wedge, "global_position", blast_pos + vel, 0.65).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.parallel().tween_property(wedge, "rotation", wedge.rotation + randf_range(-TAU * 1.5, TAU * 1.5), 0.65)
		tw.parallel().tween_property(wedge, "modulate:a", 0.0, 0.65)
		tw.tween_callback(wedge.queue_free)

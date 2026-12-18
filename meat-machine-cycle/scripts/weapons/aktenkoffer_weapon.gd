class_name AktenkofferWeapon
extends WeaponBase
## Aktenkoffer des Schmerzes — Hybrid Melee/Ranged.
## Melee:  Arc-Sweep 120°, 50px, 15 DMG, 120 Knockback, 2 Swings/s.
## Ranged: 5 Papier-Shuriken (45° Fächer), 8 DMG, 3s Cooldown.
## Rechtsklick: Modus-Wechsel. Schnell-Wechsel (<1s) = +30% DMG für 2s.

enum Mode { MELEE, RANGED }

const MELEE_DMG       := 15.0
const MELEE_RANGE     := 60.0   ## +20% (war 50)
const MELEE_KNOCKBACK := 120.0
const MELEE_ARC_HALF  := PI / 3.0  ## ±60° = 120° Gesamtbogen
const ARC_FLASH_DUR   := 0.15

const RANGED_DMG      := 8.0
const RANGED_COUNT    := 5
const RANGED_SPREAD   := 45.0  ## Gesamtwinkel Fächer
const RANGED_SPEED    := 350.0
const RANGED_RANGE    := 294.0  ## +5% (war 280)
const RANGED_COOLDOWN := 3.0

const QUICK_SWITCH_WINDOW := 1.0
const BONUS_DMG_MULT      := 1.3
const BONUS_DMG_DURATION  := 2.0

const _SHURIKEN      := preload("res://scenes/weapons/shuriken_projectile.tscn")
const _SPRITE_SHEET  := preload("res://assets/weapons/aktenkofferdesschmerzes_spritesheet2x2.png")

var _mode: Mode = Mode.MELEE
var _ranged_cd: float = 0.0
var _bonus_dmg_timer: float = 0.0
var _last_switch_time: float = -INF
var _last_aim_dir: Vector2 = Vector2.RIGHT
var _current_melee_range: float = MELEE_RANGE


func _ready() -> void:
	auto_fire = true



func _unhandled_input(event: InputEvent) -> void:
	if CoopManager.is_coop() and _owner_body and _owner_body.has_method("_is_my_coop_player") and not _owner_body._is_my_coop_player():
		return
	if not _can_handle_local_special_input():
		return
	# SWARM-UX-12: Action-basiert (gamepad-fähig) statt hartem Rechtsklick.
	if WeaponBase.is_weapon_special_pressed(event):
		_toggle_mode()
		if CoopManager.is_coop() and not CoopManager.is_host() and is_inside_tree():
			rpc_id(1, "_rpc_toggle_mode")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_toggle_mode() -> void:
	if not CoopManager.is_host() or _is_owner_downed_or_dead():
		return
	var sender := multiplayer.get_remote_sender_id()
	if is_instance_valid(_owner_body):
		var owner_pid: Variant = _owner_body.get("_coop_peer_id")
		if owner_pid is int and int(owner_pid) != sender:
			return
	_toggle_mode()


func _toggle_mode() -> void:
	var now := Time.get_ticks_msec() * 0.001
	var dt := now - _last_switch_time
	_last_switch_time = now
	if dt < QUICK_SWITCH_WINDOW:
		_bonus_dmg_timer = BONUS_DMG_DURATION
	_mode = Mode.RANGED if _mode == Mode.MELEE else Mode.MELEE
	auto_fire = (_mode == Mode.MELEE)
	if _mode == Mode.RANGED:
		# SWARM-BUG-50: Cooldown nicht nullen — Quick-Switch-Spam darf den
		# 3s-RANGED_COOLDOWN nicht aushebeln; Mindest-Delay beim Moduswechsel.
		_ranged_cd = maxf(_ranged_cd, 0.4)


func _process(delta: float) -> void:
	if CoopManager._active and not CoopManager.is_host():
		return
	if not _owner_body or not is_instance_valid(_owner_body):
		return
	if _bonus_dmg_timer > 0.0:
		_bonus_dmg_timer = maxf(0.0, _bonus_dmg_timer - delta)
	if _mode == Mode.MELEE:
		super._process(delta)
	else:
		_ranged_cd = maxf(0.0, _ranged_cd - delta)
		if _ranged_cd <= 0.0:
			var nearest := _find_nearest_enemy()
			if nearest and is_instance_valid(nearest):
				if _owner_body.global_position.distance_squared_to(nearest.global_position) <= RANGED_RANGE * RANGED_RANGE:
					_fire_ranged()
					_ranged_cd = RANGED_COOLDOWN / maxf(0.1, _get_attack_speed())


func _fire_impl(direction: Vector2) -> void:
	_last_aim_dir = direction
	_do_melee_swing(direction)


func _do_melee_swing(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	_current_melee_range = MELEE_RANGE * ((st as CharacterStats).aoe_size_scale if st else 1.0)
	var bonus := BONUS_DMG_MULT if _bonus_dmg_timer > 0.0 else 1.0
	var base_dmg := MELEE_DMG * bonus
	var dmg := base_dmg
	var is_crit := false
	if st:
		var r := DamageCalculator.calculate(base_dmg, 1.0,
				WeaponBase.get_effective_damage_multiplier(st), 0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
	var origin := _owner_body.global_position
	var range_sq := _current_melee_range * _current_melee_range
	const COS_ARC_HALF := 0.5  # cos(PI / 3.0) == 0.5 (exact)
	var dir_n := direction.normalized()
	for e_raw: Variant in EnemyQueryCache.get_enemy_nodes_2d().duplicate():
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var diff := e.global_position - origin
		var dsq := diff.length_squared()
		if dsq > range_sq:
			continue
		var to_enemy := Vector2.RIGHT
		if dsq > 0.0001:
			var inv_d := 1.0 / sqrt(dsq)
			to_enemy = diff * inv_d
			if dir_n.dot(to_enemy) < COS_ARC_HALF:
				continue
		var hb: Hurtbox = (e as EnemyBase).hurtbox if e is EnemyBase else e.get_node_or_null("Hurtbox") as Hurtbox
		if is_instance_valid(hb):
			var hit_pos := e.global_position
			hb.receive_hit(dmg, MELEE_KNOCKBACK, to_enemy, self, is_crit)
			if is_instance_valid(e):
				_spawn_melee_impact(hit_pos, e)
	_play_swing_anim(direction, _current_melee_range)


func _draw_melee_vfx(direction: Vector2, eff_range: float) -> void:
	if not _owner_body:
		return
	# LOWEND-05: Rein kosmetischer Swing-Bogen — bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx_alpha := SettingsManager.get_vfx_alpha()
	var vfx := Node2D.new()
	_owner_body.add_child(vfx)
	vfx.z_index = 6
	vfx.set_meta("dir", direction)
	vfx.set_meta("r", eff_range)
	vfx.set_meta("t", 0.0)
	# Swing-Bogen VFX: goldenes Polygon + heller Arc-Rand
	var _draw_fn := func() -> void:
		var d: Vector2 = vfx.get_meta("dir", Vector2.RIGHT)
		var r: float   = vfx.get_meta("r", MELEE_RANGE)
		var t: float   = vfx.get_meta("t", 0.0)
		var alpha := (1.0 - t) * vfx_alpha
		var pts := PackedVector2Array([Vector2.ZERO])
		for i in 24:
			var angle := -MELEE_ARC_HALF + (i / 23.0) * (2.0 * MELEE_ARC_HALF)
			pts.append(d.rotated(angle) * r)
		pts.append(Vector2.ZERO)
		vfx.draw_colored_polygon(pts, Color(1.0, 0.75, 0.1, alpha * 0.65))
		vfx.draw_arc(Vector2.ZERO, r, d.angle() - MELEE_ARC_HALF, d.angle() + MELEE_ARC_HALF,
				20, Color(1.0, 0.95, 0.4, alpha * 0.95), 2.5)
		# Impact-Linien
		for i in 5:
			var angle := -MELEE_ARC_HALF * 0.8 + (i / 4.0) * MELEE_ARC_HALF * 1.6
			var start := d.rotated(angle) * r * 0.7
			var end_v := d.rotated(angle) * r * lerpf(1.2, 1.5, float(i % 2))
			vfx.draw_line(start, end_v, Color(1.0, 1.0, 0.6, alpha * 0.7), 1.5)
	vfx.draw.connect(_draw_fn)
	var tw := vfx.create_tween()
	tw.tween_method(func(t: float) -> void:
		if is_instance_valid(vfx):
			vfx.set_meta("t", t)
			vfx.queue_redraw()
	, 0.0, 1.0, 0.28).set_ease(Tween.EASE_IN)
	tw.tween_callback(vfx.queue_free)


func _play_swing_anim(direction: Vector2, eff_range: float) -> void:
	if not _owner_body or not get_tree():
		return
	# LOWEND-05: Rein kosmetischer Swing-Sprite — Treffer sind bereits appliziert; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var spr := Sprite2D.new()
	spr.texture = _SPRITE_SHEET
	spr.hframes = 2
	spr.vframes = 2
	spr.frame = 0
	var frame_w := float(_SPRITE_SHEET.get_width()) / 2.0
	spr.scale = Vector2.ONE * (eff_range / frame_w)
	spr.rotation = direction.angle() - PI * 0.5
	spr.z_index = 5

	var anchor := Node2D.new()
	anchor.global_position = _owner_body.global_position + direction * eff_range * 0.55
	anchor.add_child(spr)
	if not SceneHelper.spawn_into_scene(get_tree(), anchor):
		return  # R3-STAB-02: Szenenwechsel-sicher

	const FRAMES := 4
	const DURATION := 0.35
	var tw := anchor.create_tween()
	tw.tween_method(func(idx: int) -> void:
		if is_instance_valid(spr):
			spr.frame = clampi(idx, 0, FRAMES - 1)
	, 0, FRAMES - 1, DURATION)
	tw.tween_callback(anchor.queue_free)


func _fire_ranged() -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var aim := _get_aim_direction()
	var bonus := BONUS_DMG_MULT if _bonus_dmg_timer > 0.0 else 1.0
	var base_dmg := RANGED_DMG * bonus
	var dmg := base_dmg
	var is_crit := false
	var pierce := 0
	var split := 0
	var size_scale := 1.0
	var eff_count := RANGED_COUNT
	if st:
		var r := DamageCalculator.calculate(base_dmg, 1.0,
				WeaponBase.get_effective_damage_multiplier(st), 0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
		pierce = st.projectile_pierce
		split = st.projectile_split
		size_scale = st.projectile_size_scale
		eff_count = RANGED_COUNT + (maxi(1, st.projectile_count) - 1)
	for i in eff_count:
		var t := 0.0 if eff_count == 1 else float(i) / float(eff_count - 1) - 0.5
		var angle := deg_to_rad(RANGED_SPREAD * t)
		var dir := aim.rotated(angle)
		var proj: Node2D = Projectile.acquire(_SHURIKEN)
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			return  # R3-STAB-02: Szenenwechsel-sicher
		proj.global_position = global_position
		if proj is Projectile:
			(proj as Projectile)._owner_player = _owner_body
		if proj.has_method("launch"):
			proj.launch(dir, dmg, RANGED_SPEED, pierce, split, _SHURIKEN, is_crit)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)
	if EventBus:
		EventBus.weapon_fired.emit(self, aim)
	_draw_ranged_vfx(aim)


func _draw_ranged_vfx(aim: Vector2) -> void:
	if not _owner_body:
		return
	# LOWEND-05: Rein kosmetisches Muzzle-/Spread-Overlay — Projektile fliegen separat; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var vfx_alpha := SettingsManager.get_vfx_alpha()
	var vfx := Node2D.new()
	_owner_body.add_child(vfx)
	vfx.z_index = 6
	vfx.set_meta("aim", aim)
	var _draw_fn := func() -> void:
		var d: Vector2 = vfx.get_meta("aim", Vector2.RIGHT)
		var spread := deg_to_rad(RANGED_SPREAD)
		for i in RANGED_COUNT:
			var t := float(i) / float(RANGED_COUNT - 1) - 0.5
			var dir := d.rotated(spread * t)
			vfx.draw_line(Vector2.ZERO, dir * 28.0,
				Color(0.9, 0.85, 0.3, vfx_alpha * 0.85), 1.5)
		vfx.draw_circle(Vector2.ZERO, 5.0, Color(1.0, 0.95, 0.5, vfx_alpha * 0.7))
	vfx.draw.connect(_draw_fn, CONNECT_ONE_SHOT)
	vfx.queue_redraw()
	var tw := vfx.create_tween()
	tw.tween_property(vfx, "modulate:a", 0.0, 0.12).set_ease(Tween.EASE_IN)
	tw.tween_callback(vfx.queue_free)

class_name KaffekanneWeapon
extends WeaponBase
## Kaffeekanne-Flammenwerfer -- Kurz-Flammenstrahl 60deg, 138px. Stack-BURNING.
## Rapid-Fire (1.5 Hz) hält Brennen dauerhaft aufgefrischt.

const ARC_HALF     := PI / 6.0   # +-30 deg = 60 deg total
const CONE_RANGE   := 138.0
const KNOCKBACK    := 15.0
const VFX_DURATION := 0.28
const BURN_LAYERS  := 2          # apply_status zweimal → Burn wird refreshed

const _BURNING_DATA := preload("res://resources/status_effects/burning_data.tres")
const _CONE_TEX     := preload("res://assets/weapons/wpn_flammenstrahl.png")
const _MAX_ACTIVE_CONES := 12

static var _active_cones: int = 0


static func _on_cone_exiting() -> void:
	_active_cones = maxi(0, _active_cones - 1)


func _get_aoe_scale() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st and "aoe_size_scale" in st:
		return st.aoe_size_scale
	return 1.0


func _fire_impl(direction: Vector2) -> void:
	if not _owner_body or not weapon_data:
		return
	var eff_range := CONE_RANGE * _get_aoe_scale()
	var enemies := _get_enemies_in_cone(direction, ARC_HALF, eff_range)
	var st = _owner_body.get("stats")
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if hurtbox and hurtbox.has_method("receive_hit"):
			var effective_dmg := weapon_data.damage
			var is_crit := false
			if st:
				var result := DamageCalculator.calculate(
					weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
					0.0, st.get_effective_crit_chance(), st.crit_multiplier
				)
				effective_dmg = result["damage"]
				is_crit = bool(result["is_crit"])
			var dir := _owner_body.global_position.direction_to(e.global_position)
			hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir, self, is_crit)
		if is_instance_valid(e) and e.has_method("apply_status"):
			for _i in BURN_LAYERS:
				e.apply_status(_BURNING_DATA, self)
	var dir_norm := direction.normalized()
	var range_sq := eff_range * eff_range
	for deco_raw: Variant in DecorationQueryCache.get_decorations():
		if not is_instance_valid(deco_raw) or not (deco_raw is Node2D):
			continue
		var deco := deco_raw as Node2D
		var to_deco := deco.global_position - _owner_body.global_position
		if to_deco.length_squared() > range_sq:
			continue
		if to_deco.length_squared() > 0.0001 and absf(dir_norm.angle_to(to_deco.normalized())) > ARC_HALF:
			continue
		var hurtbox: Node = deco.get_node_or_null("Hurtbox")
		if hurtbox and hurtbox.has_method("receive_hit"):
			var effective_dmg := weapon_data.damage
			var is_crit := false
			if st:
				var result := DamageCalculator.calculate(
					weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
					0.0, st.get_effective_crit_chance(), st.crit_multiplier
				)
				effective_dmg = result["damage"]
				is_crit = bool(result["is_crit"])
			hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir_norm, self, is_crit)
	_draw_flame_vfx(direction, eff_range)


func _draw_flame_vfx(direction: Vector2, eff_range: float) -> void:
	# LOWEND-05: Rein kosmetischer Flammen-Kegel; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if _active_cones >= _MAX_ACTIVE_CONES:
		return
	var alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr_root := Node2D.new()
	spr_root.z_as_relative = false
	spr_root.z_index = 4092
	_owner_body.add_child(spr_root)
	_active_cones += 1
	spr_root.tree_exiting.connect(_on_cone_exiting, CONNECT_ONE_SHOT)
	var spr := Sprite2D.new()
	spr.texture = _CONE_TEX
	spr.hframes = 3
	spr.vframes = 3
	spr.modulate.a = 0.0
	spr.rotation = direction.angle()
	spr.position = direction.normalized() * (eff_range * 0.45)
	spr.scale = Vector2(eff_range * 0.9 / 256.0, (2.0 * eff_range * tan(ARC_HALF)) * 0.9 / 144.0)
	spr_root.add_child(spr)
	var tw := spr.create_tween()
	tw.set_parallel(true)
	tw.tween_property(spr, "frame", 8, VFX_DURATION).from(0)
	tw.tween_property(spr, "modulate:a", alpha * 0.9, 0.09).set_ease(Tween.EASE_OUT)
	var fade := spr.create_tween()
	fade.tween_interval(VFX_DURATION - 0.11)
	fade.tween_property(spr, "modulate:a", 0.0, 0.11).set_ease(Tween.EASE_IN)
	fade.tween_callback(spr_root.queue_free)

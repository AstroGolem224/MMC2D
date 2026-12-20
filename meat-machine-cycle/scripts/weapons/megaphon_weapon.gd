class_name MegaphonWeapon
extends WeaponBase
## Compliance-Megaphon — Kegel-AOE 60deg, 180px. SLOWED + WEAKENED Debuff.
## auto_aim=true (geerbt): zielt automatisch wie CO2-Feuerlöscher/Kaffeekanne;
## bei aktivierter Option "Manuelles Feuern" zielt weiterhin die Maus.

const ARC_HALF    := PI / 6.0  # +-30deg = 60deg total (wie CO2-Feuerlöscher)
const CONE_RANGE  := 180.0
const KNOCKBACK   := 250.0
const VFX_DURATION := 0.2

const _SLOWED_DATA   := preload("res://resources/status_effects/slowed_status.tres")
const _WEAKENED_DATA := preload("res://resources/status_effects/weakened_status.tres")
const _CONE_TEX      := preload("res://assets/weapons/wpn_soundwave.png")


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
			e.apply_status(_SLOWED_DATA, self)
			e.apply_status(_WEAKENED_DATA, self)
	var dir_norm := direction.normalized()
	var range_sq := eff_range * eff_range
	for deco_raw: Variant in DecorationQueryCache.get_decorations().duplicate():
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
	_draw_cone_vfx(direction, eff_range)


const _MAX_CONES: int = 12
static var _active_cones: int = 0


static func _on_cone_exiting() -> void:
	_active_cones = maxi(0, _active_cones - 1)


func _draw_cone_vfx(direction: Vector2, eff_range: float) -> void:
	# LOWEND-05: Rein kosmetischer Schallwellen-Kegel; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if _active_cones >= _MAX_CONES:
		return
	var alpha := SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr_root := Node2D.new()
	spr_root.z_as_relative = false
	spr_root.z_index = 4088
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
	spr.scale = Vector2(eff_range * 0.9 / 256.0, (2.0 * eff_range * tan(ARC_HALF)) * 0.9 / 256.0)
	spr_root.add_child(spr)
	var ftw := spr.create_tween()
	ftw.tween_property(spr, "frame", 8, VFX_DURATION).from(0)
	var tw := spr.create_tween()
	tw.tween_property(spr, "modulate:a", alpha * 0.9, 0.03).set_ease(Tween.EASE_OUT)
	tw.tween_interval(VFX_DURATION - 0.10)
	tw.tween_property(spr, "modulate:a", 0.0, 0.07).set_ease(Tween.EASE_IN)
	tw.tween_callback(spr_root.queue_free)


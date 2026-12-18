class_name LocherWeapon
extends WeaponBase
## Der Locher — Nah-Waffe mit Armor-Pierce.
## 22 DMG, 1.3/s, 100px Reichweite, +-55deg Bogen (110deg gesamt), ignoriert 5 Armor.
## Cone skaliert mit aoe_size_scale.

const MELEE_RANGE := 100.0
const ARC_HALF    := deg_to_rad(55.0)  # +-55 Grad = 110 Grad gesamt
const KNOCKBACK   := 90.0
const _SWING_TEX    := preload("res://assets/weapons/sliced_projectiles/vfx_schwarze_explosion.png")
const _KONFETTI_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_locher-konfetti_salve.png")
const _HIT_VFX      := preload("res://scripts/vfx/sprite_hit_vfx.gd")


func _get_aoe_scale() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st and "aoe_size_scale" in st:
		return st.aoe_size_scale
	return 1.0


func _fire_impl(direction: Vector2) -> void:
	if not _owner_body or not weapon_data:
		return
	var aoe := _get_aoe_scale()
	var eff_range := MELEE_RANGE * aoe
	var eff_arc   := ARC_HALF   * aoe
	var enemies := _get_enemies_in_cone(direction, eff_arc, eff_range)
	var st = _owner_body.get("stats")
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if not hurtbox or not hurtbox.has_method("receive_hit"):
			continue
		var effective_dmg := weapon_data.damage
		var is_crit := false
		if st:
			var result := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier
			)
			effective_dmg = result["damage"]
			is_crit = bool(result["is_crit"])
		var hit_pos := e.global_position
		var dir := (_owner_body.global_position.direction_to(hit_pos))
		hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir, self, is_crit)
		_spawn_melee_impact(hit_pos, e if is_instance_valid(e) else null)
		if not (SettingsManager and SettingsManager.vfx_disabled()):
			var kvfx := _HIT_VFX.new()
			kvfx.setup(_KONFETTI_TEX, 44.0)
			kvfx.global_position = hit_pos
			SceneHelper.spawn_into_scene(get_tree(), kvfx)
	_draw_swing_vfx(direction, eff_range, eff_arc)


func _draw_swing_vfx(direction: Vector2, eff_range: float, _eff_arc: float) -> void:
	# LOWEND-05: Rein kosmetischer Swing-Sprite — Treffer sind bereits appliziert; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	# Locher-Sprite im Kegelmittelpunkt (kein Polygon-Overlay)
	var tex := _SWING_TEX
	if not tex:
		return
	var bh_root := Node2D.new()
	_owner_body.add_child(bh_root)
	var bh := Sprite2D.new()
	bh.texture = tex
	bh.position = direction.normalized() * (eff_range * 0.55)
	bh.scale = Vector2.ZERO
	bh.modulate.a = SettingsManager.get_vfx_alpha()
	bh_root.add_child(bh)

	var target_sc := Vector2.ONE * (eff_range / 100.0) * 0.28
	var bh_tw := bh.create_tween()
	bh_tw.tween_property(bh, "scale", target_sc, 0.09) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	bh_tw.tween_property(bh, "rotation", deg_to_rad(20.0), 0.14)
	bh_tw.parallel().tween_property(bh, "modulate:a", 0.0, 0.14)
	bh_tw.tween_callback(bh_root.queue_free)


## armor_pierce-Property damit weapon_base + projectile.gd sie lesen koennen
var armor_pierce: float = 5.0

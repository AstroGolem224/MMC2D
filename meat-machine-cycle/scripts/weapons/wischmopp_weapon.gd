class_name WischmoppWeapon
extends WeaponBase
## Der Wischmopp — Kegel-Melee 120deg, 80px. Entfernt OVERCLOCKED buff.

const MELEE_RANGE := 90.0
const ARC_HALF    := PI / 3.0  # +-60deg = 120deg total
const KNOCKBACK   := 80.0

const _SWEEP_VFX := preload("res://scenes/vfx/wischmopp_sweep.tscn")


func _fire_impl(direction: Vector2) -> void:
	if not _owner_body or not weapon_data:
		return
	var sweep := _SWEEP_VFX.instantiate() as WischmoppSweep
	sweep.z_index = 5
	if not SceneHelper.spawn_into_scene(get_tree(), sweep):
		return  # R3-STAB-02: Szenenwechsel-sicher
	sweep.play(_owner_body.global_position, direction)
	var enemies := _get_enemies_in_cone(direction, ARC_HALF, MELEE_RANGE)
	var st = _owner_body.get("stats")
	var effective_dmg := weapon_data.damage
	var is_crit := false
	if st:
		var result := DamageCalculator.calculate(
			weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
			0.0, st.get_effective_crit_chance(), st.crit_multiplier
		)
		effective_dmg = result["damage"]
		is_crit = bool(result["is_crit"])
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if not is_instance_valid(hurtbox) or not hurtbox.has_method("receive_hit"):
			continue
		var dir := _owner_body.global_position.direction_to(e.global_position)
		hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir, self, is_crit)
		if not is_instance_valid(e):
			continue
		_spawn_melee_impact(e.global_position, e)
		# Buff-Strip: OVERCLOCKED entfernen (consume_overclocked setzt den Bonus zurueck)
		var sc: Variant = e.get("_status_component")
		if is_instance_valid(sc) and sc.has_method("consume_overclocked"):
			sc.consume_overclocked()
	# Destructibles im Kegelbereich treffen
	var dir_norm := direction.normalized()
	var range_sq := MELEE_RANGE * MELEE_RANGE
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
		if is_instance_valid(hurtbox) and hurtbox.has_method("receive_hit"):
			var hit_dir := _owner_body.global_position.direction_to(deco.global_position)
			hurtbox.receive_hit(effective_dmg, KNOCKBACK, hit_dir, self, is_crit)
			if is_instance_valid(deco):
				_spawn_melee_impact(deco.global_position, deco)

class_name BuroTackerWeapon
extends WeaponBase
## Buro-Tacker — 3er-Burst, 5 DMG/Klammer, enger Faecher.

const BURST_COUNT      := 3
const BURST_SPREAD_DEG := 5.0
const _PROJ := preload("res://scenes/weapons/buro_tacker_projectile.tscn")


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var is_crit := false
	var size_scale := 1.0
	var pierce := 0
	var split := 0
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
		size_scale = st.projectile_size_scale
		pierce = st.projectile_pierce
		split = st.projectile_split
	var eff_count := BURST_COUNT + (maxi(1, st.projectile_count if st else 1) - 1)
	for i in eff_count:
		var t := 0.0 if eff_count == 1 else float(i) / float(eff_count - 1) - 0.5
		var dir := direction.rotated(deg_to_rad(BURST_SPREAD_DEG * t))
		## R5-PROJ-01: Pool-Pfad (acquire) statt instantiate() — wie weapon_base._fire_impl.
		var proj: Node2D = Projectile.acquire(_PROJ)
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			return  # R3-STAB-02: Szenenwechsel-sicher
		proj.global_position = global_position
		if proj.has_method("launch"):
			proj.launch(dir, dmg, weapon_data.projectile_speed, pierce, split, _PROJ, is_crit)
		if proj is Projectile:
			var p := proj as Projectile
			p._owner_player = _owner_body
			if weapon_data.armor_pierce > 0.0:
				p.armor_pierce = weapon_data.armor_pierce
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)

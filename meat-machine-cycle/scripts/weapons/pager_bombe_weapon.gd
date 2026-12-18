class_name PagerBombeWeapon
extends WeaponBase
## Pager-Bombe — wirft einen Retro-Pager der landet, 2s beept und dann explodiert.
## Erzeugt ein Slow-Field das Gegner um 50% verlangsamt.

const _PROJ := preload("res://scenes/weapons/pager_bombe_projectile.tscn")


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var is_crit := false
	var size_scale := 1.0
	var aoe_scale := 1.0
	var count := 1
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
		size_scale = st.projectile_size_scale
		aoe_scale = st.aoe_size_scale
		count = st.projectile_count
	var scene_root := get_tree().current_scene
	if not scene_root:
		return
	for i in range(count):
		var spread := 0.0
		if i > 0:
			var side := 1 if (i % 2 == 1) else -1
			var tier := (i + 1) >> 1
			spread = side * tier * deg_to_rad(15.0)
		var dir := direction.rotated(spread)
		var proj: Node2D = _PROJ.instantiate()
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			return
		proj.global_position = global_position
		if proj is PagerBombeProjectile:
			(proj as PagerBombeProjectile)._owner_player = _owner_body
		if proj.has_method("launch_pager"):
			proj.launch_pager(dir, dmg, weapon_data.projectile_speed, weapon_data.range_distance)
		elif proj.has_method("launch"):
			proj.launch(dir, dmg, weapon_data.projectile_speed)
		if proj.has_method("set_crit"):
			proj.set_crit(is_crit)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)
		if proj.has_method("set_aoe_scale"):
			proj.set_aoe_scale(aoe_scale)

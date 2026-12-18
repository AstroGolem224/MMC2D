class_name UsbGranateWeapon
extends WeaponBase
## USB-Stick Granate — wirft Virus-Granate die AoE-Schaden macht + alle getroffenen Gegner
## fuer 3s verwirrt (CONFUSED: greifen andere Gegner an statt den Spieler).

const _PROJ := preload("res://scenes/weapons/usb_granate_projectile.tscn")


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var size_scale := 1.0
	var aoe_scale := 1.0
	var is_crit := false
	var count := 1
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		size_scale = st.projectile_size_scale
		aoe_scale = st.aoe_size_scale
		is_crit = r.get("is_crit", false)
		count = st.projectile_count
	var split: int = st.projectile_split if st else 0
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
		if proj is UsbGranateProjectile:
			(proj as UsbGranateProjectile)._owner_player = _owner_body
		if proj.has_method("launch"):
			proj.launch(dir, dmg, weapon_data.projectile_speed, 0, split, _PROJ)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)
		if proj.has_method("set_aoe_scale"):
			proj.set_aoe_scale(aoe_scale)
		if proj.has_method("set_crit"):
			proj.set_crit(is_crit)

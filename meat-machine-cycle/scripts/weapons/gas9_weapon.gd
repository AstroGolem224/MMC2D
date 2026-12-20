class_name Gas9Weapon
extends WeaponBase
## Gehaltsabrechnungs-Schrotflinte GAS-9 — feuert Lohnabzugszettel (skaliert mit Multishot).
## 18 DMG/Projektil, 1.0/s, 180px Reichweite, +-45deg Faecher (bei Multishot).
## WEAKENED 35% Chance pro Pellet.

const PELLET_COUNT := 1
const SPREAD_DEG   := 45.0
const _PROJ        := preload("res://scenes/weapons/gas9_projectile.tscn")


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var is_crit := false
	var pierce := 0
	var size_scale := 1.0
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
		pierce = st.projectile_pierce
		size_scale = st.projectile_size_scale
	var eff_pellets := PELLET_COUNT + (maxi(1, st.projectile_count if st else 1) - 1)
	for i in eff_pellets:
		var t := 0.0 if eff_pellets == 1 else float(i) / float(eff_pellets - 1) - 0.5
		var dir := direction.rotated(deg_to_rad(SPREAD_DEG * t))
		var proj: Node2D = _PROJ.instantiate()
		# R3-STAB-02: Szenenwechsel-sicher (Loop → continue statt return).
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			continue
		proj.global_position = global_position
		if proj is Gas9Projectile:
			(proj as Gas9Projectile)._owner_player = _owner_body
		if proj.has_method("launch"):
			proj.launch(dir, dmg, weapon_data.projectile_speed, pierce, st.projectile_split if st else 0, _PROJ, is_crit)
			if proj is Projectile:
				(proj as Projectile).armor_pierce = weapon_data.armor_pierce
		if weapon_data.status_effect and proj.has_method("set_status"):
			proj.set_status(weapon_data.status_effect, weapon_data.status_chance)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)

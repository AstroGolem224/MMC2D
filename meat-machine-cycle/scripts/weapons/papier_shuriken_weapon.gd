class_name PapierShurikenWeapon
extends WeaponBase
## Papier-Shuriken Set — feuert rotierende Sterne (skaliert mit Multishot).
## 18 DMG/Stern, 1.1/s, 250px Reichweite, +-30deg Spread.
## Durchdringt 1 Gegner (pierce=1). SLOWED 30% Chance.

const PELLET_COUNT := 1
const SPREAD_DEG   := 30.0
const PIERCE_COUNT := 1
const _PROJ        := preload("res://scenes/weapons/shuriken_projectile.tscn")


func _fire_impl(direction: Vector2) -> void:
	var st = _owner_body.get("stats") if _owner_body else null
	var dmg := weapon_data.damage
	var is_crit := false
	var size_scale := 1.0
	var pierce := PIERCE_COUNT
	var split := 0
	var eff_pellets := PELLET_COUNT
	if st:
		var r := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, st.get_effective_crit_chance(), st.crit_multiplier)
		dmg = r["damage"]
		is_crit = bool(r["is_crit"])
		size_scale = st.projectile_size_scale
		pierce = PIERCE_COUNT + st.projectile_pierce
		split = st.projectile_split
		eff_pellets = PELLET_COUNT + (maxi(1, st.projectile_count) - 1)
	for i in eff_pellets:
		var t: float
		if eff_pellets == 1 or i == 0:
			t = 0.0  ## i=0 immer mittig — garantiert Treffer bei Auto-Aim
		else:
			## Restliche Projektile abwechselnd rechts/links um den Mittelpunkt verteilen.
			## Ungerade Gesamtzahl → symmetrischer Fächer (wie gehabt).
			## Gerade Gesamtzahl → ein Arm fehlt, aber Mittelschuss trifft immer.
			var half_steps := ceili(float(eff_pellets - 1) / 2.0)
			var step := 0.5 / float(half_steps)
			t = (1 if i % 2 == 1 else -1) * ceili(float(i) / 2.0) * step
		var dir := direction.rotated(deg_to_rad(SPREAD_DEG * t))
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
			p.armor_pierce = weapon_data.armor_pierce
		if weapon_data.status_effect and proj.has_method("set_status"):
			proj.set_status(weapon_data.status_effect, weapon_data.status_chance)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)

class_name PingWeapon
extends WeaponBase
## Ping — Ranged + MARKED Status. Null-Synergie: +20% DMG auf markierte Ziele.

const _MARKED_DATA := preload("res://resources/status_effects/marked_status.tres")
const MARK_BONUS   := 1.20
const BEAM_MAX_DIST := 700.0
const _MAX_ACTIVE_BEAMS := 8

static var _active_beams: int = 0


static func _on_beam_exiting() -> void:
	_active_beams = maxi(0, _active_beams - 1)


func _find_beam_end_distance(direction: Vector2) -> float:
	var beam_end := BEAM_MAX_DIST
	var half_angle := deg_to_rad(15.0)
	for enemy_raw: Variant in EnemyQueryCache.get_enemies():
		if not is_instance_valid(enemy_raw) or not (enemy_raw is Node2D):
			continue
		var enemy := enemy_raw as Node2D
		var to_e := _owner_body.global_position.direction_to(enemy.global_position)
		var dist := _owner_body.global_position.distance_to(enemy.global_position)
		# SWARM-BUG-70: absf — angle_to ist signiert, sonst matcht die gesamte negative Halbebene.
		if dist < beam_end and absf(direction.angle_to(to_e)) < half_angle:
			beam_end = dist
	return beam_end

func _draw_beam_vfx(direction: Vector2) -> void:
	if not _owner_body or (SettingsManager and SettingsManager.vfx_disabled()) or _active_beams >= _MAX_ACTIVE_BEAMS:
		return
	var beam_end := _find_beam_end_distance(direction)
	var line := Line2D.new()
	if not SceneHelper.spawn_into_scene(get_tree(), line):
		return  # R3-STAB-02: Szenenwechsel-sicher
	_active_beams += 1
	line.tree_exiting.connect(_on_beam_exiting, CONNECT_ONE_SHOT)
	line.global_position = _owner_body.global_position
	line.z_as_relative = false
	line.z_index = 4092
	line.width = 3.0
	line.default_color = Color(0.5, 0.95, 1.0, 0.65 * (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0))
	line.add_point(Vector2.ZERO)
	line.add_point(direction.normalized() * beam_end)
	var tw := line.create_tween()
	tw.tween_property(line, "modulate:a", 0.0, 0.10)
	tw.tween_callback(line.queue_free)


func _fire_impl(direction: Vector2) -> void:
	if not weapon_data or not _owner_body:
		return
	var st = _owner_body.get("stats")
	var effective_dmg := weapon_data.damage
	var is_crit := false
	var size_scale := 1.0
	if st:
		var result := DamageCalculator.calculate(
			weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
			0.0, st.get_effective_crit_chance(), st.crit_multiplier
		)
		effective_dmg = result["damage"]
		is_crit = bool(result["is_crit"])
		size_scale = st.projectile_size_scale
	var count: int = 1
	var pierce: int = 0
	var split: int = 0
	if st:
		count  = st.projectile_count
		pierce = st.projectile_pierce
		split  = st.projectile_split
	_draw_beam_vfx(direction)
	for i in range(count):
		var spread_angle: float = 0.0
		if i > 0:
			var side := 1 if (i % 2 == 1) else -1
			spread_angle = side * ((i + 1) >> 1) * deg_to_rad(12.0)
		var dir := direction.rotated(spread_angle)
		var proj: Node2D = Projectile.acquire(weapon_data.projectile_scene)
		if not SceneHelper.spawn_into_scene(get_tree(), proj):
			return  # R3-STAB-02: Szenenwechsel-sicher
		proj.global_position = global_position
		if proj is Projectile:
			(proj as Projectile)._owner_player = _owner_body
		# Null-Synergie: pruefen ob Ziel bereits MARKED ist
		if st and st.passive_ability_id == "datenexfiltration":
			# Schaden-Bonus wird in _on_hit injiziert ueber is_null_player-Flag
			if "is_null_player" in proj:
				proj.set("is_null_player", true)
		if proj.has_method("launch"):
			proj.launch(dir, effective_dmg, weapon_data.projectile_speed, pierce, split, weapon_data.projectile_scene, is_crit)
		if proj.has_method("apply_size_scale"):
			proj.apply_size_scale(size_scale)
		# Status MARKED automatisch setzen (status_effect in weapon_data)
		if proj.has_method("set_status"):
			proj.set_status(_MARKED_DATA, 1.0)

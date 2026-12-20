class_name TaschenmesserWeapon
extends WeaponBase
## Improvisiertes Taschenmesser — Melee mit Backstab-Crit.
## 16 DMG, 2.0/s, 50px, +-45deg. Backstab: +50% Crit-Chance wenn von hinten.

const MELEE_RANGE  := 50.0
const ARC_HALF     := PI / 4.0
const KNOCKBACK    := 70.0
const BACKSTAB_DOT := 0.5  # cos(60deg) — Spieler muss hinter Gegner sein
const _SWING_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_sichel_hieb.png")


func _get_aoe_scale() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st and "aoe_size_scale" in st:
		return st.aoe_size_scale
	return 1.0


## Bug #21 (2026-05-28): Polygon-Cone war ein hellgrau-bläulicher "Shader-Look"
## über dem Slash-Bereich (`Color(0.8, 0.85, 0.95, 0.18)`) — User wollte nur das
## reine Sichel-Projektil-Sprite sehen, ohne dahinterliegende AOE-Indication.
## Polygon raus, Sichel-Sprite wird größer skaliert (auf vollen AOE-Durchmesser
## statt nur 1.2x Reichweite) damit die Hieb-VFX die tatsächliche AOE abdeckt.
func _draw_slash_vfx(direction: Vector2, eff_range: float, _eff_arc: float) -> void:
	# LOWEND-05: Rein kosmetischer Slash-Sprite — Treffer sind bereits appliziert; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tex := _SWING_TEX
	if not tex:
		return
	var spr_root := Node2D.new()
	_owner_body.add_child(spr_root)
	spr_root.z_index = 5
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.rotation = direction.angle()
	spr.position = direction.normalized() * (eff_range * 0.55)
	# Bug #21: Faktor 2.0 statt 1.2 → Sichel-Sprite deckt den vollen AOE-Diameter ab.
	spr.scale = Vector2.ONE * ((eff_range * 2.0) / float(tex.get_width()))
	spr.modulate.a = 0.0
	spr_root.add_child(spr)
	var tw := spr.create_tween()
	tw.tween_property(spr, "modulate:a", SettingsManager.get_vfx_alpha(), 0.03)
	tw.tween_interval(0.10)
	tw.tween_property(spr, "modulate:a", 0.0, 0.06)
	tw.tween_callback(spr_root.queue_free)


func _fire_impl(direction: Vector2) -> void:
	if not _owner_body or not weapon_data:
		return
	var aoe       := _get_aoe_scale()
	var eff_range := MELEE_RANGE * aoe
	var eff_arc   := ARC_HALF   * aoe
	_draw_slash_vfx(direction, eff_range, eff_arc)
	var enemies := _get_enemies_in_cone(direction, eff_arc, eff_range)
	var st = _owner_body.get("stats")
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if not hurtbox or not hurtbox.has_method("receive_hit"):
			continue
		var base_crit: float = st.get_effective_crit_chance() if st else 0.0
		# Backstab: Spieler ist hinter Gegner wenn enemy.velocity zeigt weg vom Spieler
		var enemy_vel: Vector2 = Vector2.ZERO
		if e is CharacterBody2D:
			enemy_vel = (e as CharacterBody2D).velocity
		# SWARM-BUG-54: Vorzeichen war invertiert — Backstab nur, wenn der Gegner
		# sich VOM Spieler WEG bewegt (velocity · (player→enemy) > BACKSTAB_DOT).
		var hit_pos := e.global_position
		var away_from_player := _owner_body.global_position.direction_to(hit_pos)
		var backstab := enemy_vel.length() > 5.0 and enemy_vel.normalized().dot(away_from_player) > BACKSTAB_DOT
		if backstab:
			base_crit = minf(1.0, base_crit + 0.50)
		var effective_dmg := weapon_data.damage
		var is_crit := false
		if st:
			var result := DamageCalculator.calculate(
				weapon_data.damage, 1.0, WeaponBase.get_effective_damage_multiplier(st),
				0.0, base_crit, st.crit_multiplier
			)
			effective_dmg = result["damage"]
			is_crit = bool(result["is_crit"])
		var dir := _owner_body.global_position.direction_to(hit_pos)
		hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir, self, is_crit)
		_spawn_melee_impact(hit_pos, e if is_instance_valid(e) else null)

class_name KettensaegeWeapon
extends WeaponBase
## Kettensaegen-Regenschirm — Melee 120deg, 65px. Rechts-Klick: 0.4s I-Frame Block.

const MELEE_RANGE   := 65.0
const ARC_HALF      := PI / 3.0
const KNOCKBACK     := 100.0
const BLOCK_DURATION := 0.4
const BLOCK_COOLDOWN := 2.0
const _SWING_TEX := preload("res://assets/weapons/kettensaege.png")
const _SCHROTT_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_metall_schrott.png")
const _HIT_VFX := preload("res://scripts/vfx/sprite_hit_vfx.gd")

var _block_cooldown_left: float = 0.0


func _process(delta: float) -> void:
	if _block_cooldown_left > 0.0:
		_block_cooldown_left -= delta
	super._process(delta)


func _unhandled_input(event: InputEvent) -> void:
	if CoopManager.is_coop() and _owner_body and _owner_body.has_method("_is_my_coop_player") and not _owner_body._is_my_coop_player():
		return
	if not _can_handle_local_special_input():
		return
	# SWARM-UX-12: Action-basiert (gamepad-fähig) statt hartem Rechtsklick.
	if WeaponBase.is_weapon_special_pressed(event):
		_try_block()
		if CoopManager.is_coop() and not CoopManager.is_host() and is_inside_tree():
			rpc_id(1, "_rpc_try_block")


@rpc("any_peer", "call_remote", "reliable")
func _rpc_try_block() -> void:
	if not CoopManager.is_host() or _is_owner_downed_or_dead():
		return
	var sender := multiplayer.get_remote_sender_id()
	if is_instance_valid(_owner_body):
		var owner_pid: Variant = _owner_body.get("_coop_peer_id")
		if owner_pid is int and int(owner_pid) != sender:
			return
	_try_block()


func _try_block() -> void:
	if _block_cooldown_left > 0.0 or _is_owner_downed_or_dead():
		return
	_block_cooldown_left = BLOCK_COOLDOWN
	if _owner_body.has_method("start_invincibility"):
		_owner_body.start_invincibility(BLOCK_DURATION)


func _get_aoe_scale() -> float:
	var st = _owner_body.get("stats") if _owner_body else null
	if st and "aoe_size_scale" in st:
		return st.aoe_size_scale
	return 1.0


func _draw_swing_vfx(direction: Vector2, eff_range: float, eff_arc: float) -> void:
	# LOWEND-05: Rein kosmetischer Swing-Sprite — Treffer sind bereits appliziert; bei vfx_alpha~0 nicht spawnen.
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	var tex := _SWING_TEX
	if tex:
		var spr_root := Node2D.new()
		_owner_body.add_child(spr_root)
		spr_root.z_index = 5
		var spr := Sprite2D.new()
		spr.texture = tex
		spr.rotation = direction.angle() + PI * 0.5
		spr.position = direction * eff_range * 0.65
		spr.scale = Vector2.ONE * ((eff_range * 1.6) / float(tex.get_width()))
		spr.modulate.a = 0.0
		spr_root.add_child(spr)
		var tw := spr.create_tween()
		tw.tween_property(spr, "modulate:a", SettingsManager.get_vfx_alpha(), 0.04)
		tw.tween_interval(0.14)
		tw.tween_property(spr, "modulate:a", 0.0, 0.07)
		tw.tween_callback(spr_root.queue_free)


func _fire_impl(direction: Vector2) -> void:
	if not _owner_body or not weapon_data:
		return
	var aoe       := _get_aoe_scale()
	var eff_range := MELEE_RANGE * aoe
	var eff_arc   := ARC_HALF   * aoe
	_draw_swing_vfx(direction, eff_range, eff_arc)
	var enemies := _get_enemies_in_cone(direction, eff_arc, eff_range)
	var st = _owner_body.get("stats")
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if not is_instance_valid(hurtbox) or not hurtbox.has_method("receive_hit"):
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
		var dir := _owner_body.global_position.direction_to(e.global_position)
		var hit_pos := e.global_position
		hurtbox.receive_hit(effective_dmg, KNOCKBACK, dir, self, is_crit)
		if is_instance_valid(e):
			_spawn_melee_impact(e.global_position, e)
		if SettingsManager and SettingsManager.vfx_disabled():
			continue
		var svfx := _HIT_VFX.new()
		svfx.setup(_SCHROTT_TEX, 42.0)
		svfx.global_position = hit_pos
		if not SceneHelper.spawn_into_scene(get_tree(), svfx):
			return  # R3-STAB-02: Szenenwechsel-sicher

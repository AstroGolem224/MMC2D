class_name SchluesselBandWeapon
extends WeaponBase
## Schluesselband des Ruins — Orbit-Kontakt (10 DMG) + Rechts-Klick Sky-Drop (35 DMG + Knockback).
## Orbit wie Tabellenkalkulation (spreadsheet_weapon.gd). Sky-Drop: Schluesselbund fällt auf Mauspos.

const _SKY_DROP_TEX := preload("res://assets/weapons/schluesselbund_neu.png")

const ORBIT_RADIUS    := 55.0
const ORBIT_SPEED     := 3.0    # rad/s
const CONTACT_DMG     := 12.0
const CONTACT_CD      := 0.5
const SLAM_COOLDOWN   := 2.5
const SKY_DROP_HEIGHT := 500.0  # px oberhalb Ziel, Startposition
const SKY_DROP_RANGE  := 80.0   # Trefferradius beim Aufprall
const SKY_DROP_DMG    := 42.0
const SKY_DROP_KNOCKBACK := 280.0
const SKY_DROP_SCALE  := Vector2(0.55, 0.55)
# R5-Review: eigener, schnellerer Kontakt-Tick als ORBIT_CONTACT_TICK_INTERVAL (15Hz),
# siehe Kommentar am Verwendungsort (Tunneling-Risiko kleiner Orbit-Hitbox).
const _CONTACT_TICK_INTERVAL_FAST := 1.0 / 30.0

var _orbit_angle: float = 0.0
var _contact_cooldowns: Dictionary = {}  # enemy instance_id → time_left
var _slam_cooldown: float = 0.0
var _sprite: Sprite2D = null
# R5-PROJ-03: Kontakt-Check gedrosselt (ORBIT_CONTACT_TICK_INTERVAL) + wiederverwendeter
# Container statt Alloc/Frame.
var _contact_tick_accum: float = 0.0
var _expired_cache: Array = []

@onready var _orbit_area: Area2D = get_node_or_null("OrbitArea")


func _ready() -> void:
	auto_fire = false
	_sprite = get_node_or_null("OrbitSprite") as Sprite2D
	call_deferred("_show_orbit_sprite")


func _show_orbit_sprite() -> void:
	if _sprite:
		_sprite.visible = true


func _process(delta: float) -> void:
	if _slam_cooldown > 0.0:
		_slam_cooldown -= delta
	super._process(delta)


func _physics_process(delta: float) -> void:
	_orbit_angle += ORBIT_SPEED * delta
	if _owner_body and is_instance_valid(_owner_body):
		var pos := Vector2(cos(_orbit_angle), sin(_orbit_angle)) * ORBIT_RADIUS
		global_position = _owner_body.global_position + pos
		if _sprite:
			_sprite.rotation = _orbit_angle - PI * 0.5
	# R5-PROJ-03: Kontakt-Check gedrosselt statt jeden Physics-Frame; akkumuliertes
	# delta haelt die Cooldown-Timer korrekt. 30Hz statt der geteilten 15Hz:
	# die Orbit-Hitbox ist klein und spieler-gebunden — bei 66ms Fenster koennte
	# ein Dash-Gegner komplett durchtunneln, 33ms halbiert das Risiko.
	if CoopManager._active and not CoopManager.is_host():
		return
	_contact_tick_accum += delta
	if _contact_tick_accum >= _CONTACT_TICK_INTERVAL_FAST:
		_tick_contact_cooldowns(_contact_tick_accum)
		_contact_tick_accum = 0.0
		if _orbit_area:
			_check_contact()


func _tick_contact_cooldowns(delta: float) -> void:
	# R5-PROJ-03: wiederverwendeter Member-Container statt Alloc pro Aufruf.
	_expired_cache.clear()
	for key in _contact_cooldowns:
		if not is_instance_valid(instance_from_id(key)):
			_expired_cache.append(key)
			continue
		_contact_cooldowns[key] -= delta
		if _contact_cooldowns[key] <= 0.0:
			_expired_cache.append(key)
	for k in _expired_cache:
		_contact_cooldowns.erase(k)


func _check_contact() -> void:
	for area_raw: Variant in _orbit_area.get_overlapping_areas().duplicate():
		if not is_instance_valid(area_raw) or not (area_raw is Hurtbox) or (area_raw as Hurtbox).is_player:
			continue
		var area := area_raw as Hurtbox
		var enemy := area.get_parent()
		if not is_instance_valid(enemy) or not (enemy is Node2D):
			continue
		var enemy2d := enemy as Node2D
		var iid := enemy2d.get_instance_id()
		if iid in _contact_cooldowns:
			continue
		_contact_cooldowns[iid] = CONTACT_CD
		var hit_pos := enemy2d.global_position
		var dir := global_position.direction_to(hit_pos)
		area.receive_hit(CONTACT_DMG, 30.0, dir, self)
		if is_instance_valid(enemy2d):
			_spawn_melee_impact(hit_pos, enemy2d)


func _unhandled_input(event: InputEvent) -> void:
	if CoopManager.is_coop() and is_instance_valid(_owner_body) and _owner_body.has_method("_is_my_coop_player") and not bool(_owner_body.call("_is_my_coop_player")):
		return
	if not _can_handle_local_special_input():
		return
	# SWARM-UX-12: Action-basiert (gamepad-fähig) statt hartem Rechtsklick.
	if WeaponBase.is_weapon_special_pressed(event):
		_try_slam()


@rpc("any_peer", "call_remote", "reliable")
func _rpc_try_slam(target: Vector2) -> void:
	if not CoopManager.is_host() or _slam_cooldown > 0.0 or _is_owner_downed_or_dead():
		return
	if not is_finite(target.x) or not is_finite(target.y):
		return
	var sender := multiplayer.get_remote_sender_id()
	var owner_pid: Variant = _owner_body.get("_coop_peer_id")
	if owner_pid is int and int(owner_pid) != sender:
		return
	# Plausibilitaets-Clamp (maximal 800px um Owner) gegen manipulierte Ziel-Koordinaten
	var offset := target - _owner_body.global_position
	if offset.length() > 800.0:
		target = _owner_body.global_position + offset.normalized() * 800.0
	_slam_cooldown = SLAM_COOLDOWN
	_launch_sky_drop(target)


func _try_slam() -> void:
	if _slam_cooldown > 0.0 or _is_owner_downed_or_dead():
		return
	_slam_cooldown = SLAM_COOLDOWN
	# SWARM-UX-12: Gamepad zielt mit Aim-Stick (Richtung * Distanz) statt Mausposition.
	var target := _owner_body.get_global_mouse_position()
	if GamepadManager and GamepadManager.using_gamepad():
		var aim: Vector2 = GamepadManager.get_aim_vector()
		if aim == Vector2.ZERO:
			aim = _get_aim_direction()
		target = _owner_body.global_position + aim.normalized() * 200.0
	if CoopManager.is_coop() and not CoopManager.is_host() and is_inside_tree():
		rpc_id(1, "_rpc_try_slam", target)
	_launch_sky_drop(target)


func _launch_sky_drop(target: Vector2) -> void:
	var world := _owner_body.get_parent() if is_instance_valid(_owner_body) else null
	if not world:
		return
	var tex := _SKY_DROP_TEX as Texture2D
	if not tex:
		return
	var vfx_off: bool = SettingsManager != null and SettingsManager.vfx_disabled()
	var vfx_a: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = SKY_DROP_SCALE
	spr.z_index = 10
	spr.global_position = target + Vector2(0.0, -SKY_DROP_HEIGHT)
	world.add_child(spr)
	# Gold-Glow: leicht grössere Kopie dahinter (nur wenn VFX aktiv)
	var glow: Sprite2D = null
	if not vfx_off:
		glow = Sprite2D.new()
		glow.texture = tex
		glow.scale = SKY_DROP_SCALE * 1.18
		glow.z_index = 9
		glow.modulate = Color(1.0, 0.82, 0.1, 0.55 * vfx_a)
		glow.global_position = spr.global_position
		world.add_child(glow)
	var tw := spr.create_tween()
	tw.tween_property(spr, "global_position", Vector2(0.0, SKY_DROP_HEIGHT), 0.32).as_relative() \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	if is_instance_valid(glow):
		tw.parallel().tween_property(glow, "global_position", Vector2(0.0, SKY_DROP_HEIGHT), 0.32).as_relative() \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		var impact_pos := spr.global_position if is_instance_valid(spr) else target
		if is_instance_valid(self) and is_inside_tree():
			_deal_sky_drop_damage(impact_pos)
		if is_instance_valid(spr):
			var tw2 := spr.create_tween()
			tw2.tween_property(spr, "modulate:a", 0.0, 0.12)
			if is_instance_valid(glow):
				tw2.parallel().tween_property(glow, "modulate:a", 0.0, 0.12)
			tw2.tween_callback(func() -> void:
				if is_instance_valid(spr): spr.queue_free()
				if is_instance_valid(glow): glow.queue_free())
		else:
			if is_instance_valid(glow): glow.queue_free()
	)


func _deal_sky_drop_damage(target: Vector2) -> void:
	if not CoopManager.should_simulate():
		return
	var enemies := EnemyQueryCache.get_enemies().duplicate()
	for e_raw: Variant in enemies:
		if not is_instance_valid(e_raw) or not (e_raw is Node2D):
			continue
		var e := e_raw as Node2D
		if target.distance_to(e.global_position) > SKY_DROP_RANGE:
			continue
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if is_instance_valid(hurtbox) and hurtbox.has_method("receive_hit"):
			var hit_pos := e.global_position
			var dir := target.direction_to(hit_pos)
			hurtbox.receive_hit(SKY_DROP_DMG, SKY_DROP_KNOCKBACK, dir, self)
			if is_instance_valid(e):
				_spawn_melee_impact(hit_pos, e)


func _fire_impl(_direction: Vector2) -> void:
	pass

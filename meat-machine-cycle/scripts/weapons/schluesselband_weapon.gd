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
	for area: Area2D in _orbit_area.get_overlapping_areas():
		if not (area is Hurtbox) or (area as Hurtbox).is_player:
			continue
		var enemy := area.get_parent()
		if not is_instance_valid(enemy):
			continue
		var iid := enemy.get_instance_id()
		if iid in _contact_cooldowns:
			continue
		_contact_cooldowns[iid] = CONTACT_CD
		var dir := global_position.direction_to(enemy.global_position)
		(area as Hurtbox).receive_hit(CONTACT_DMG, 30.0, dir, self)
		_spawn_melee_impact(enemy.global_position, enemy)


func _unhandled_input(event: InputEvent) -> void:
	# SWARM-UX-12: Action-basiert (gamepad-fähig) statt hartem Rechtsklick.
	if WeaponBase.is_weapon_special_pressed(event):
		_try_slam()


func _try_slam() -> void:
	if _slam_cooldown > 0.0 or not _owner_body:
		return
	_slam_cooldown = SLAM_COOLDOWN
	# SWARM-UX-12: Gamepad zielt mit Aim-Stick (Richtung * Distanz) statt Mausposition.
	var target := _owner_body.get_global_mouse_position()
	if GamepadManager and GamepadManager.using_gamepad():
		var aim: Vector2 = GamepadManager.get_aim_vector()
		if aim == Vector2.ZERO:
			aim = _get_aim_direction()
		target = _owner_body.global_position + aim.normalized() * 200.0
	_launch_sky_drop(target)


func _launch_sky_drop(target: Vector2) -> void:
	var world := _owner_body.get_parent()
	if not world:
		return
	var tex := _SKY_DROP_TEX as Texture2D
	if not tex:
		return
	var spr := Sprite2D.new()
	spr.texture = tex
	spr.scale = SKY_DROP_SCALE
	spr.z_index = 10
	spr.global_position = target + Vector2(0.0, -SKY_DROP_HEIGHT)
	world.add_child(spr)
	# Gold-Glow: leicht grössere Kopie dahinter
	var glow := Sprite2D.new()
	glow.texture = tex
	glow.scale = SKY_DROP_SCALE * 1.18
	glow.z_index = 9
	glow.modulate = Color(1.0, 0.82, 0.1, 0.55)
	glow.global_position = spr.global_position
	world.add_child(glow)
	var tw := spr.create_tween()
	tw.tween_property(spr, "global_position", Vector2(0.0, SKY_DROP_HEIGHT), 0.32).as_relative() \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.parallel().tween_property(glow, "global_position", Vector2(0.0, SKY_DROP_HEIGHT), 0.32).as_relative() \
		.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.tween_callback(func() -> void:
		var impact_pos := spr.global_position if is_instance_valid(spr) else target
		if is_instance_valid(self) and is_inside_tree():
			_deal_sky_drop_damage(impact_pos)
		if is_instance_valid(spr) and is_instance_valid(glow):
			var tw2 := spr.create_tween()
			tw2.tween_property(spr, "modulate:a", 0.0, 0.12)
			tw2.parallel().tween_property(glow, "modulate:a", 0.0, 0.12)
			tw2.tween_callback(func() -> void:
				if is_instance_valid(spr): spr.queue_free()
				if is_instance_valid(glow): glow.queue_free())
		else:
			if is_instance_valid(spr): spr.queue_free()
			if is_instance_valid(glow): glow.queue_free()
	)


func _deal_sky_drop_damage(target: Vector2) -> void:
	var enemies := EnemyQueryCache.get_enemies()
	for e: Node in enemies:
		if not is_instance_valid(e) or not e is Node2D:
			continue
		if target.distance_to((e as Node2D).global_position) > SKY_DROP_RANGE:
			continue
		var hurtbox: Node = e.get_node_or_null("Hurtbox")
		if hurtbox and hurtbox.has_method("receive_hit"):
			var dir := target.direction_to((e as Node2D).global_position)
			hurtbox.receive_hit(SKY_DROP_DMG, SKY_DROP_KNOCKBACK, dir, self)
			_spawn_melee_impact((e as Node2D).global_position, e as Node2D)



func _fire_impl(_direction: Vector2) -> void:
	pass

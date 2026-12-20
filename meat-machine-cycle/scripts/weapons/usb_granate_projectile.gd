class_name UsbGranateProjectile
extends Area2D
## USB-Stick Granate: fliegt, landet, explodiert sofort mit Virus-AoE.
## Alle Gegner im Radius werden CONFUSED (greifen 3s andere Gegner an).

const EXPLOSION_RADIUS: float = 90.0
const _CONFUSED := preload("res://resources/status_effects/confused_data.tres")
const _USB_TEX := preload("res://assets/weapons/sliced_projectiles/p1_buero/wpn_proj_usb.png")
const _VFX_SHEET := preload("res://assets/sfx/vfx_USB_and_pager.png")
const _PIXEL_EXPLODE_TEX := preload("res://assets/weapons/sliced_projectiles/vfx_pixel_explosion.png")
const _HIT_VFX := preload("res://scripts/vfx/sprite_hit_vfx.gd")
const _ADDITIVE_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")

@export var is_player_projectile: bool = true

var _exploded: bool = false
var _direction: Vector2 = Vector2.RIGHT
var _speed: float = 220.0
var _damage: float = 18.0
var _range: float = 260.0
var _traveled: float = 0.0
var _landed: bool = false
var _size_scale: float = 1.0
var _aoe_scale: float = 1.0
var _is_crit: bool = false
var _proj_sprite: Sprite2D
var _owner_player: Node = null


func _ready() -> void:
	collision_layer = 1 << 5
	collision_mask = (1 << 4) | 1
	## Projektile rendern immer ueber allen anderen Objekten
	z_as_relative = false
	z_index = 4094
	monitoring = true
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_proj_sprite = Sprite2D.new()
	_proj_sprite.texture = _USB_TEX
	_proj_sprite.scale = Vector2.ONE * (27.5 / float(_USB_TEX.get_width()))
	_proj_sprite.z_index = 2
	add_child(_proj_sprite)
	modulate.a = clampf(SettingsManager.get_vfx_alpha(), 0.05, 1.0) if SettingsManager else 1.0
	if SettingsManager:
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)


func _on_body_entered(body: Node2D) -> void:
	if not _landed and not _exploded and body.is_in_group("map_wall"):
		_explode()


func _on_vfx_alpha_changed(a: float) -> void:
	modulate.a = clampf(a, 0.05, 1.0)


## STAB-101: SettingsManager (Autoload) ueberlebt dieses Projektil — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func set_crit(c: bool) -> void:
	_is_crit = c


func set_aoe_scale(sc: float) -> void:
	_aoe_scale = sc


func launch(direction: Vector2, dmg: float, spd: float = -1.0,
		_pierce: int = 0, _split: int = 0, _proj_scene: PackedScene = null, is_crit: bool = false) -> void:
	_direction = direction.normalized()
	_damage = dmg
	_is_crit = is_crit
	if spd > 0.0:
		_speed = spd
	rotation = _direction.angle()


func apply_size_scale(sc: float) -> void:
	_size_scale = sc
	for child in get_children():
		if child is CollisionShape2D:
			var col := child as CollisionShape2D
			if col.shape is CircleShape2D:
				col.shape = col.shape.duplicate()
				(col.shape as CircleShape2D).radius *= sc


func _process(delta: float) -> void:
	if _landed:
		return
	var move := _direction * _speed * delta
	global_position += move
	_traveled += move.length()
	if _traveled >= _range:
		_explode()


func _explode() -> void:
	if _exploded: return
	_exploded = true
	if _landed or not is_inside_tree():
		return
	_landed = true
	if _proj_sprite:
		_proj_sprite.visible = false
	if not (SettingsManager and SettingsManager.vfx_disabled()):
		# Explosions-VFX: Additive Blend, Scale-Pop 0.05→1 in 0.1s, dann Alpha-Fade
		var exp_spr := Sprite2D.new()
		exp_spr.texture = _VFX_SHEET
		exp_spr.hframes = 2
		exp_spr.vframes = 2
		exp_spr.frame = 0
		exp_spr.material = _ADDITIVE_MAT
		var radius_vis := EXPLOSION_RADIUS * _size_scale * _aoe_scale
		exp_spr.scale = Vector2.ONE * ((radius_vis * 2.0) / (float(_VFX_SHEET.get_width()) / 2.0))
		exp_spr.z_index = 4
		var exp_node := Node2D.new()
		exp_node.scale = Vector2.ONE * 0.05
		exp_node.global_position = global_position
		exp_node.add_child(exp_spr)
		# R3-STAB-01: Szenenwechsel-sicher (current_scene kann 1 Frame null sein).
		if SceneHelper.spawn_into_scene(get_tree(), exp_node):
			var exp_tw := exp_node.create_tween()
			exp_tw.tween_property(exp_node, "scale", Vector2.ONE, 0.1) \
				.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			exp_tw.parallel().tween_callback(func() -> void:
				if is_instance_valid(exp_spr): exp_spr.frame = 1).set_delay(0.15)
			exp_tw.tween_property(exp_spr, "modulate:a", 0.0, 0.3)
			exp_tw.tween_callback(exp_node.queue_free)
		var px_vfx := _HIT_VFX.new()
		px_vfx.setup(_PIXEL_EXPLODE_TEX, 58.0)
		px_vfx.global_position = global_position
		SceneHelper.spawn_into_scene(get_tree(), px_vfx)
	# AoE: Schaden + CONFUSED auf alle Gegner im Radius (host-autoritativ, flat cache scan)
	if CoopManager.should_simulate() and EnemyQueryCache:
		var radius := EXPLOSION_RADIUS * _size_scale * _aoe_scale
		var r_sq := radius * radius
		var ox := global_position.x
		var oy := global_position.y
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n := mini(enemies.size(), positions.size())
		var hits: Array[Node2D] = []
		for i in n:
			var ep := positions[i]
			var dx := ep.x - ox
			if dx > radius or dx < -radius: continue
			var dy := ep.y - oy
			if dy > radius or dy < -radius: continue
			if dx * dx + dy * dy > r_sq: continue
			var e := enemies[i]
			if is_instance_valid(e) and not e.is_queued_for_deletion():
				hits.append(e)
		for enemy: Node2D in hits:
			if not is_instance_valid(enemy):
				continue
			var hurtbox := enemy.get_node_or_null("Hurtbox") as Hurtbox
			if hurtbox:
				var dir := (enemy.global_position - global_position).normalized()
				hurtbox.receive_hit(_damage, 40.0, dir, self, _is_crit)
			if is_instance_valid(enemy) and enemy.has_method("apply_status"):
				enemy.apply_status(_CONFUSED, self)
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _landed:
		return
	# Fruehzeitig detonieren bei Gegner-Hurtbox
	if area is Hurtbox and not (area as Hurtbox).is_player:
		_explode()



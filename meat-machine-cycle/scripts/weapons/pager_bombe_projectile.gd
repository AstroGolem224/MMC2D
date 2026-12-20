class_name PagerBombeProjectile
extends Area2D
## Pager-Bombe Projektil: fliegt, landet, beept 2s, explodiert dann als Slow-Field.

const BEEP_DURATION: float = 2.0
const SLOW_ZONE_RADIUS: float = 95.0
const _MAX_EXP_VFX: int = 12
const _SLOW_ZONE := preload("res://scenes/weapons/pager_slow_zone.tscn")
const _BOMB_TEX := preload("res://assets/weapons/sliced_projectiles/p2_matrix_a/wpn_proj_pager.png")
const _VFX_SHEET := preload("res://assets/sfx/vfx_USB_and_pager.png")
const _ADDITIVE_MAT := preload("res://assets/shaders/additive_canvas_mat.tres")

static var _active_exp_vfx: int = 0


static func _on_exp_vfx_exiting() -> void:
	_active_exp_vfx = maxi(0, _active_exp_vfx - 1)

@export var is_player_projectile: bool = true

var _bomb_sprite: Sprite2D = null
var _direction: Vector2 = Vector2.RIGHT
var _speed: float = 180.0
var _damage: float = 22.0
var _range: float = 240.0
var _traveled: float = 0.0
var _landed: bool = false
var _beep_timer: float = 0.0
var _size_scale: float = 1.0
var _aoe_scale: float = 1.0
var _is_crit: bool = false
var _owner_player: Node = null


func _ready() -> void:
	collision_layer = 0  # Nothing scans Layer 6; keep monitorable=true for Godot 4.8 map_wall detection
	collision_mask = (1 << 4) | 1
	## Projektile rendern immer ueber allen anderen Objekten
	z_as_relative = false
	z_index = 4094
	monitoring = true
	area_entered.connect(_on_area_entered)
	body_entered.connect(_on_body_entered)
	_bomb_sprite = Sprite2D.new()
	_bomb_sprite.texture = _BOMB_TEX
	_bomb_sprite.scale = Vector2.ONE * (14.3 / float(_BOMB_TEX.get_width()))
	add_child(_bomb_sprite)
	modulate.a = clampf(SettingsManager.get_vfx_alpha(), 0.05, 1.0) if SettingsManager else 1.0
	if SettingsManager:
		SettingsManager.vfx_alpha_changed.connect(_on_vfx_alpha_changed)


func _on_body_entered(body: Node2D) -> void:
	if not _landed and body.is_in_group("map_wall"):
		_land()


func _on_vfx_alpha_changed(a: float) -> void:
	modulate.a = clampf(a, 0.05, 1.0)


## STAB-101: SettingsManager (Autoload) ueberlebt dieses Projektil — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if SettingsManager and SettingsManager.vfx_alpha_changed.is_connected(_on_vfx_alpha_changed):
		SettingsManager.vfx_alpha_changed.disconnect(_on_vfx_alpha_changed)


func launch_pager(direction: Vector2, dmg: float, spd: float, range_px: float) -> void:
	_direction = direction.normalized()
	_damage = dmg
	_speed = spd
	_range = range_px
	rotation = _direction.angle()


func launch(direction: Vector2, dmg: float, spd: float = -1.0,
		_pierce: int = 0, _split: int = 0, _proj_scene: PackedScene = null, is_crit: bool = false) -> void:
	_direction = direction.normalized()
	_damage = dmg
	_is_crit = is_crit
	if spd > 0.0:
		_speed = spd
	rotation = _direction.angle()


func set_crit(c: bool) -> void:
	_is_crit = c


func set_aoe_scale(sc: float) -> void:
	_aoe_scale = sc


func apply_size_scale(sc: float) -> void:
	_size_scale = sc
	for child in get_children():
		if child is Sprite2D:
			(child as Sprite2D).scale *= sc
		elif child is CollisionShape2D:
			var col := child as CollisionShape2D
			if col.shape is CircleShape2D:
				col.shape = col.shape.duplicate()
				(col.shape as CircleShape2D).radius *= sc


var _redraw_acc: float = 0.0


func _process(delta: float) -> void:
	if _landed:
		_beep_timer += delta
		_redraw_acc += delta
		if _redraw_acc >= 0.05:
			_redraw_acc = 0.0
			queue_redraw()
		if _beep_timer >= BEEP_DURATION:
			_explode()
		return
	var move := _direction * _speed * delta
	global_position += move
	_traveled += move.length()
	if _traveled >= _range:
		_land()


func _land() -> void:
	if _landed:
		return
	_landed = true
	_direction = Vector2.ZERO
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)
	for ch in get_children():
		if ch is CollisionShape2D:
			(ch as CollisionShape2D).set_deferred("disabled", true)
	if _bomb_sprite:
		_bomb_sprite.visible = false
	queue_redraw()


func _explode() -> void:
	if not is_inside_tree():
		return
	if not (SettingsManager and SettingsManager.vfx_disabled()) and _active_exp_vfx < _MAX_EXP_VFX:
		# Explosions-VFX: Additive Blend, Scale-Pop 0.05→1 in 0.1s, dann Alpha-Fade
		var exp_spr := Sprite2D.new()
		exp_spr.texture = _VFX_SHEET
		exp_spr.hframes = 2
		exp_spr.vframes = 2
		exp_spr.frame = 2
		exp_spr.material = _ADDITIVE_MAT
		var radius_vis := SLOW_ZONE_RADIUS * _size_scale * _aoe_scale
		exp_spr.scale = Vector2.ONE * ((radius_vis * 2.0) / (float(_VFX_SHEET.get_width()) / 2.0))
		var exp_node := Node2D.new()
		exp_node.z_as_relative = false
		exp_node.z_index = 4092
		exp_node.scale = Vector2.ONE * 0.05
		exp_node.global_position = global_position
		exp_node.add_child(exp_spr)
		# R3-STAB-01: Szenenwechsel-sicher (current_scene kann 1 Frame null sein).
		if SceneHelper.spawn_into_scene(get_tree(), exp_node):
			_active_exp_vfx += 1
			exp_node.tree_exiting.connect(_on_exp_vfx_exiting, CONNECT_ONE_SHOT)
			var exp_tw := exp_node.create_tween()
			exp_tw.tween_property(exp_node, "scale", Vector2.ONE, 0.1) \
				.set_trans(Tween.TRANS_EXPO).set_ease(Tween.EASE_OUT)
			exp_tw.parallel().tween_property(exp_spr, "frame", 3, 0.0).set_delay(0.15)
			exp_tw.tween_property(exp_spr, "modulate:a", 0.0, 0.35)
			exp_tw.tween_callback(exp_node.queue_free)
	# Burst damage to all enemies in explosion radius (host-authoritative, flat cache scan)
	if CoopManager.should_simulate() and EnemyQueryCache:
		var explosion_radius := SLOW_ZONE_RADIUS * _size_scale * _aoe_scale
		var r_sq := explosion_radius * explosion_radius
		var ox := global_position.x
		var oy := global_position.y
		var enemies := EnemyQueryCache.get_enemy_nodes_2d()
		var positions := EnemyQueryCache.get_enemy_positions()
		var n := mini(enemies.size(), positions.size())
		var hits: Array[Node2D] = []
		for i in n:
			var ep := positions[i]
			var dx := ep.x - ox
			if dx > explosion_radius or dx < -explosion_radius: continue
			var dy := ep.y - oy
			if dy > explosion_radius or dy < -explosion_radius: continue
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
				hurtbox.receive_hit(_damage, 60.0, dir, self, _is_crit)
	# Spawn or coalesce slow zone
	PagerSlowZone.spawn_or_merge(get_tree(), global_position, _SLOW_ZONE, 8.0, SLOW_ZONE_RADIUS, _size_scale * _aoe_scale, _owner_player)
	queue_free()


func _on_area_entered(area: Area2D) -> void:
	if _landed:
		return
	# Stop early if projectile hits an enemy hurtbox while flying
	if area is Hurtbox and not (area as Hurtbox).is_player:
		_land()


func _draw() -> void:
	if not _landed:
		return
	# Landed: ambient blue glow — pager body stays, soft ring pulses slowly
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	var pulse := 0.75 if reduced else (absf(sin(_beep_timer * TAU * 0.9)) * 0.5 + 0.5)  # slow 0.9 Hz, range [0,1]
	# Pager body
	draw_rect(Rect2(-7.0, -4.0, 14.0, 8.0), Color(0.25, 0.28, 0.32, 0.85))
	draw_rect(Rect2(-4.0, -2.0, 5.0, 4.0), Color(0.3, 0.75, 1.0, 0.4 + 0.3 * pulse))
	# Outer soft glow rings
	draw_arc(Vector2.ZERO, 16.0, 0.0, TAU, 16, Color(0.2, 0.7, 1.0, 0.12 + 0.10 * pulse), 6.0)
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 16, Color(0.2, 0.7, 1.0, 0.06 + 0.06 * pulse), 3.0)
	# Tiny LED blink: on during first half of pulse cycle (or static under Reduced Motion)
	if reduced or pulse > 0.5:
		draw_circle(Vector2(5.0, -2.5), 1.5, Color(0.4, 0.9, 1.0, pulse))

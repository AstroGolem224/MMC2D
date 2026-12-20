class_name BiohazardZone
extends Area2D
## Giftfeld bei Projektil-Aufprall. Verursacht Status-Schaden an Gegnern fuer LIFETIME Sekunden.
## Optimized: zero Physics2D monitoring pairs (EnemyQueryCache flat scan), batched ring overlay
## (BiohazardRingOverlay), spatial coalescing, hard active cap with oldest-recycling, static pool.

const _GROUND_SMOKE := preload("res://scenes/vfx/ground_smoke.tscn")
const LIFETIME: float = 2.0
const TICK_INTERVAL: float = 0.5
const ZONE_DAMAGE: float = 2.0
const BASE_RADIUS: float = 45.0

const _POOL_MAX_SIZE: int = 48
const _MAX_ACTIVE: int = 32
const _MERGE_DIST_SQ: float = 48.0 * 48.0
const _VISUAL_INTERVAL: float = 0.05

static var _pool: Array[BiohazardZone] = []
static var _active: Array[BiohazardZone] = []

var is_player_projectile: bool = true
var _owner_player: Node = null
var _elapsed: float = 0.0
var _tick_timer: float = 0.0
var _vis_acc: float = 0.0
var _status_effect: StatusEffectData = null
var _glow: Sprite2D = null
var _visual_radius: float = BASE_RADIUS
var _base_glow_scale: Vector2 = Vector2(0.37, 0.37)
var _baseline_captured: bool = false
var _pooled: bool = false
var _last_vfx_scale: float = -1.0
var _last_reduced: bool = false
var _zone_damage: float = ZONE_DAMAGE
var _stacks: int = 1
var _pending_pos: Vector2 = Vector2.ZERO
var _queued_attach: bool = false


static func _get_layer(parent: Node) -> Node2D:
	var existing := parent.get_node_or_null("BiohazardZoneLayer") as Node2D
	if is_instance_valid(existing):
		return existing
	var layer := Node2D.new()
	layer.name = "BiohazardZoneLayer"
	layer.z_as_relative = false
	layer.z_index = -4095
	parent.add_child(layer)
	return layer


static func spawn_or_merge(parent: Node, spawn_pos: Vector2, status: StatusEffectData,
		aoe_scale: float, owner_player: Node, scene: PackedScene) -> BiohazardZone:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():
		return null
	var merge_d2 := _MERGE_DIST_SQ * maxf(1.0, aoe_scale * aoe_scale)
	var i := _active.size() - 1
	while i >= 0:
		var z: BiohazardZone = _active[i]
		if not is_instance_valid(z) or z.is_queued_for_deletion() or (not z._queued_attach and not z.is_inside_tree()):
			_active.remove_at(i)
			i -= 1
			continue
		var same_owner: bool = (z._owner_player == null and owner_player == null) \
			or (is_instance_valid(z._owner_player) and z._owner_player == owner_player)
		var zpos := z._pending_pos if z._queued_attach else z.global_position
		if same_owner and zpos.distance_squared_to(spawn_pos) <= merge_d2:
			z._elapsed = 0.0
			if status != null:
				z._status_effect = status
			if z._stacks < 4:
				z._stacks += 1
			z._zone_damage = ZONE_DAMAGE * (1.0 + 0.18 * float(z._stacks - 1))
			if BASE_RADIUS * aoe_scale > z._visual_radius + 0.5:
				z.apply_size_scale(aoe_scale)
			return z
		i -= 1
	if _active.size() >= _MAX_ACTIVE:
		var oldest: BiohazardZone = _active.pop_front()
		if is_instance_valid(oldest) and oldest.is_inside_tree() and not oldest.is_queued_for_deletion():
			oldest._owner_player = owner_player
			oldest.global_position = spawn_pos
			oldest._reset_state()
			if status != null:
				oldest.setup(status)
			oldest.apply_size_scale(aoe_scale)
			_active.append(oldest)
			return oldest
	var zone := acquire(scene)
	if zone == null:
		return null
	zone._owner_player = owner_player
	if status != null:
		zone.setup(status)
	zone.apply_size_scale(aoe_scale)
	zone._pending_pos = spawn_pos
	zone._queued_attach = true
	_active.append(zone)
	SceneHelper.add_child_deferred_safe(_get_layer(parent), zone, spawn_pos)
	return zone


static func acquire(scene: PackedScene) -> BiohazardZone:
	var zone: BiohazardZone = null
	while zone == null and not _pool.is_empty():
		var cand: Variant = _pool.pop_back()
		if is_instance_valid(cand) and cand is BiohazardZone and not (cand as BiohazardZone).is_queued_for_deletion():
			zone = cand as BiohazardZone
	if zone == null:
		zone = scene.instantiate() as BiohazardZone
	if zone != null:
		zone._pooled = false
		zone._reset_state()
		zone.visible = true
		zone.set_process(true)
	return zone


func release_to_pool() -> void:
	if _pooled:
		return
	_active.erase(self)
	BiohazardRingOverlay.unregister_zone(self)
	_owner_player = null
	visible = false
	set_process(false)
	if get_parent():
		get_parent().remove_child(self)
	if _pool.size() < _POOL_MAX_SIZE:
		_pool.append(self)
		_pooled = true
	else:
		queue_free()


static func clear_pool() -> void:
	_active.clear()
	var snap: Array[BiohazardZone] = _pool.duplicate()
	_pool.clear()
	for z: Variant in snap:
		if is_instance_valid(z) and z is Node:
			(z as Node).free()


func _capture_baseline() -> void:
	if _baseline_captured:
		return
	_baseline_captured = true
	var g := get_node_or_null("Glow") as Sprite2D
	if g:
		_glow = g
		_base_glow_scale = g.scale


func _reset_state() -> void:
	_capture_baseline()
	_elapsed = 0.0
	_tick_timer = 0.0
	_vis_acc = _VISUAL_INTERVAL
	_zone_damage = ZONE_DAMAGE
	_stacks = 1
	_visual_radius = BASE_RADIUS
	_last_vfx_scale = -1.0
	_status_effect = null
	if is_instance_valid(_glow):
		_glow.scale = _base_glow_scale


func _ready() -> void:
	_queued_attach = false
	z_as_relative = false
	z_index = -4095
	collision_layer = 0
	collision_mask = 0
	monitoring = false
	monitorable = false
	var init_col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if init_col:
		init_col.disabled = true
	_capture_baseline()
	if _glow:
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		_glow.visible = vfx_scale > 0.001
		_glow.modulate.a = 0.82 * vfx_scale
		_last_vfx_scale = vfx_scale
		_last_reduced = SettingsManager != null and SettingsManager.get_reduced_motion()
	if _visual_radius <= 0.0:
		var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
		if col and col.shape is CircleShape2D:
			_visual_radius = (col.shape as CircleShape2D).radius
	if not _active.has(self):
		_active.append(self)
	BiohazardRingOverlay.register_zone(self)
	_spawn_ground_smoke()


func _enter_tree() -> void:
	_queued_attach = false
	if _baseline_captured:
		if not _active.has(self):
			_active.append(self)
		BiohazardRingOverlay.register_zone(self)
		_spawn_ground_smoke()
		_vis_acc = _VISUAL_INTERVAL


func _exit_tree() -> void:
	_active.erase(self)
	BiohazardRingOverlay.unregister_zone(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_active.erase(self)
		BiohazardRingOverlay.unregister_zone(self)
		while _pool.has(self):
			_pool.erase(self)


func _spawn_ground_smoke() -> void:
	if not GroundSmoke.can_spawn():
		return
	var smoke: GroundSmoke = _GROUND_SMOKE.instantiate()
	if not SceneHelper.spawn_into_scene(get_tree(), smoke):
		return
	smoke.global_position = global_position
	smoke.setup(_visual_radius, LIFETIME)


func setup(status: StatusEffectData) -> void:
	_status_effect = status


func _process(delta: float) -> void:
	_elapsed += delta
	_tick_timer += delta
	_vis_acc += delta
	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var settings_changed := not is_equal_approx(vfx_scale, _last_vfx_scale) or reduced != _last_reduced
	if settings_changed or _vis_acc >= _VISUAL_INTERVAL:
		_vis_acc = 0.0
		_last_vfx_scale = vfx_scale
		_last_reduced = reduced
		var t := clampf(_elapsed / LIFETIME, 0.0, 1.0)
		var fade := 1.0 if t < 0.65 else clampf((1.0 - t) / 0.35, 0.0, 1.0)
		if is_instance_valid(_glow):
			_glow.visible = vfx_scale > 0.001
			if _glow.visible:
				var pulse := 0.95 if reduced else (0.92 + 0.08 * sin(_elapsed * 7.5))
				_glow.modulate.a = 0.82 * fade * pulse * vfx_scale
	if _tick_timer >= TICK_INTERVAL:
		_tick_timer = 0.0
		_apply_tick()
	if _elapsed >= LIFETIME:
		if not scene_file_path.is_empty():
			release_to_pool()
		else:
			queue_free()


func _apply_tick() -> void:
	if not CoopManager.should_simulate() or not EnemyQueryCache:
		return
	var enemies := EnemyQueryCache.get_enemy_nodes_2d()
	var positions := EnemyQueryCache.get_enemy_positions()
	var n := mini(enemies.size(), positions.size())
	if n == 0:
		return
	var gp := global_position
	var ox := gp.x
	var oy := gp.y
	var r := _visual_radius + 18.0
	var r_sq := r * r
	for i in n:
		var ep := positions[i]
		var dx := ep.x - ox
		if dx > r or dx < -r:
			continue
		var dy := ep.y - oy
		if dy > r or dy < -r:
			continue
		if dx * dx + dy * dy > r_sq:
			continue
		var enemy: Node2D = enemies[i]
		if not is_instance_valid(enemy) or enemy.is_queued_for_deletion():
			continue
		var hb: Hurtbox = (enemy as EnemyBase).hurtbox if enemy is EnemyBase else (enemy.get_node_or_null("Hurtbox") as Hurtbox)
		if not is_instance_valid(hb) or hb.is_player:
			continue
		hb.receive_hit(_zone_damage, 0.0, Vector2.ZERO, self)
		if _status_effect and is_instance_valid(enemy) and enemy.has_method("apply_status"):
			enemy.apply_status(_status_effect, self)


func apply_size_scale(sc: float) -> void:
	_capture_baseline()
	var safe_sc := maxf(0.1, sc)
	_visual_radius = BASE_RADIUS * safe_sc
	if is_instance_valid(_glow):
		_glow.scale = _base_glow_scale * safe_sc
	if is_instance_valid(BiohazardRingOverlay.active):
		BiohazardRingOverlay.active.queue_redraw()

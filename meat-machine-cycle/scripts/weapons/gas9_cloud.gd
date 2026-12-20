class_name Gas9Cloud
extends Area2D
## Lila Gaswolke — lingers nach Gas9-Einschlag, Damage-Tick + WEAKENED auf Gegner im Radius.
## Optimized: zero Physics2D monitoring pairs (EnemyQueryCache flat scan), spatial coalescing,
## hard active cap with oldest-recycling, static pool, batched sprite layer (z=-4094), 20 Hz visuals.

const LIFETIME : float = 2.2
const TICK_CD  : float = 0.45
const BASE_RADIUS : float = 48.0
const WEAKEN   := preload("res://resources/status_effects/weakened_status.tres")

const _POOL_MAX_SIZE : int = 48
const _MAX_ACTIVE    : int = 32
const _MERGE_DIST_SQ : float = 52.0 * 52.0
const _VISUAL_INTERVAL : float = 0.05
const _MAX_STACKS    : int = 4

static var _pool: Array[Gas9Cloud] = []
static var _active: Array[Gas9Cloud] = []

var is_player_projectile: bool = true
var _owner_player: Node = null
var _base_dmg : float = 6.0
var _dmg      : float = 6.0
var _stacks   : int = 1
var _elapsed  : float = 0.0
var _tick     : float = 0.0
var _vis_acc  : float = 0.0
var _radius   : float = BASE_RADIUS
var _spr1     : Sprite2D = null
var _spr2     : Sprite2D = null
var _spr1_base_rot: float = 0.0
var _spr2_base_rot: float = 1.1
var _pooled   : bool = false
var _last_vfx_scale: float = -1.0
var _last_reduced: bool = false
var _last_frame: int = -1
var _pending_pos: Vector2 = Vector2.ZERO
var _queued_attach: bool = false


static func spawn_or_merge(parent: Node, spawn_pos: Vector2, damage: float,
		owner_player: Node, scene: PackedScene) -> Gas9Cloud:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():
		return null
	# 1. Coalesce nearby cloud of same owner (preserves multishot DPS via modest stack boost).
	var i := _active.size() - 1
	while i >= 0:
		var c: Gas9Cloud = _active[i]
		if not is_instance_valid(c) or c.is_queued_for_deletion() or (not c._queued_attach and not c.is_inside_tree()):
			_active.remove_at(i)
			i -= 1
			continue
		var same_owner: bool = (c._owner_player == null and owner_player == null) \
			or (is_instance_valid(c._owner_player) and c._owner_player == owner_player)
		var cpos := c._pending_pos if c._queued_attach else c.global_position
		if same_owner and cpos.distance_squared_to(spawn_pos) <= _MERGE_DIST_SQ:
			c._elapsed = 0.0
			c._base_dmg = maxf(c._base_dmg, damage)
			if c._stacks < _MAX_STACKS:
				c._stacks += 1
			c._dmg = c._base_dmg * (1.0 + 0.18 * float(c._stacks - 1))
			c._last_frame = -1
			return c
		i -= 1
	# 2. Recycle oldest active cloud when at cap.
	if _active.size() >= _MAX_ACTIVE:
		var oldest: Gas9Cloud = _active.pop_front()
		if is_instance_valid(oldest) and oldest.is_inside_tree() and not oldest.is_queued_for_deletion():
			oldest._owner_player = owner_player
			oldest.global_position = spawn_pos
			oldest._reset_state(damage)
			_active.append(oldest)
			return oldest
	# 3. Acquire from static pool or instantiate fresh; attach deferred-safe.
	var cloud := acquire(scene)
	if cloud == null:
		return null
	cloud._owner_player = owner_player
	cloud.setup(damage)
	cloud.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cloud._pending_pos = spawn_pos
	cloud._queued_attach = true
	_active.append(cloud)
	SceneHelper.add_child_deferred_safe(parent, cloud, spawn_pos)
	return cloud


static func acquire(scene: PackedScene) -> Gas9Cloud:
	var cloud: Gas9Cloud = null
	while cloud == null and not _pool.is_empty():
		var cand: Variant = _pool.pop_back()
		if is_instance_valid(cand) and cand is Gas9Cloud and not (cand as Gas9Cloud).is_queued_for_deletion():
			cloud = cand as Gas9Cloud
	if cloud == null:
		cloud = scene.instantiate() as Gas9Cloud
	if cloud != null:
		cloud._pooled = false
		cloud._reset_state(cloud._dmg)
		cloud.visible = true
		cloud.set_process(true)
	return cloud


func release_to_pool() -> void:
	if _pooled:
		return
	_active.erase(self)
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
	var snap: Array[Gas9Cloud] = _pool.duplicate()
	_pool.clear()
	for c: Variant in snap:
		if is_instance_valid(c) and c is Node:
			(c as Node).free()


func _reset_state(dmg: float) -> void:
	_base_dmg = dmg
	_dmg = dmg
	_stacks = 1
	_elapsed = 0.0
	_tick = 0.0
	_vis_acc = _VISUAL_INTERVAL
	_last_vfx_scale = -1.0
	_last_frame = -1
	if is_instance_valid(_spr1):
		_spr1.rotation = _spr1_base_rot
	if is_instance_valid(_spr2):
		_spr2.rotation = _spr2_base_rot


func setup(damage: float) -> void:
	_base_dmg = damage
	_dmg = damage
	_stacks = 1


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
	_spr1 = get_node_or_null("Spr1") as Sprite2D
	_spr2 = get_node_or_null("Spr2") as Sprite2D
	if _spr1:
		_spr1.z_as_relative = false
		_spr1.z_index = -4094
		_spr1_base_rot = _spr1.rotation
	if _spr2:
		_spr2.z_as_relative = false
		_spr2.z_index = -4094
		_spr2_base_rot = _spr2.rotation
	if not _active.has(self):
		_active.append(self)
	_vis_acc = _VISUAL_INTERVAL


func _enter_tree() -> void:
	_queued_attach = false
	if _spr1 != null or _spr2 != null:
		if not _active.has(self):
			_active.append(self)
	_vis_acc = _VISUAL_INTERVAL


func _exit_tree() -> void:
	_active.erase(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_active.erase(self)
		while _pool.has(self):
			_pool.erase(self)


func _process(delta: float) -> void:
	_elapsed += delta
	_tick    += delta
	_vis_acc += delta

	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	var settings_changed := not is_equal_approx(vfx_scale, _last_vfx_scale) or reduced != _last_reduced

	if settings_changed or _vis_acc >= _VISUAL_INTERVAL:
		var dt_vis := _vis_acc
		_vis_acc = 0.0
		_last_vfx_scale = vfx_scale
		_last_reduced = reduced
		var show_spr := vfx_scale > 0.001
		if show_spr:
			var t := clampf(_elapsed / LIFETIME, 0.0, 1.0)
			var frame := mini(int(t * 9.0), 8)
			var inv_fade := 1.0 - t
			if is_instance_valid(_spr1):
				_spr1.visible = true
				_spr1.modulate.a = 0.72 * inv_fade * vfx_scale
				if not reduced and not settings_changed:
					_spr1.rotation += dt_vis * 0.35
				if frame != _last_frame:
					_spr1.frame = frame
			if is_instance_valid(_spr2):
				var show_spr2 := (SettingsManager == null or SettingsManager.get_quality_preset() != SettingsManager.Quality.LOW)
				_spr2.visible = show_spr2
				if show_spr2:
					_spr2.modulate.a = 0.50 * inv_fade * vfx_scale
					if not reduced and not settings_changed:
						_spr2.rotation -= dt_vis * 0.55
					if frame != _last_frame:
						_spr2.frame = frame
			_last_frame = frame
		else:
			if is_instance_valid(_spr1):
				_spr1.visible = false
			if is_instance_valid(_spr2):
				_spr2.visible = false

	if _tick >= TICK_CD:
		_tick = 0.0
		_damage_tick()
	if _elapsed >= LIFETIME:
		if not scene_file_path.is_empty():
			release_to_pool()
		else:
			queue_free()


func _damage_tick() -> void:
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
	var r := _radius + 20.0  # include typical enemy hurtbox radius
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
		var dir := (ep - gp).normalized()
		hb.receive_hit(_dmg, 0.0, dir, self)
		if is_instance_valid(enemy) and enemy.has_method("apply_status"):
			if randf() < 0.55:
				enemy.apply_status(WEAKEN, self)

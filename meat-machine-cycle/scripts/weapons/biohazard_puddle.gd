class_name BiohazardPuddle
extends Area2D
## Spawned on enemy kill by Biohazard Spitter upgrade.
## Player walks through it to heal +HEAL_AMOUNT HP.
## Optimized: zero Physics2D monitoring pairs (live-player proximity scan), spatial coalescing,
## active cap with oldest-recycling, static pool, zero per-consume Tween allocations.

const HEAL_AMOUNT: float = 1.0
const LIFETIME: float = 1.5
const CONSUME_FADE_DUR: float = 0.15

const _POOL_MAX_SIZE: int = 32
const _MAX_ACTIVE: int = 24
const _MERGE_DIST_SQ: float = 28.0 * 28.0
const _VISUAL_INTERVAL: float = 0.05

static var _pool: Array[BiohazardPuddle] = []
static var _active: Array[BiohazardPuddle] = []

var _consumed: bool = false
var _consume_t: float = 0.0
var _consume_start_a: float = 0.455
var _elapsed: float = 0.0
var _vis_acc: float = 0.0
var _radius: float = 30.0
var _glow: Sprite2D = null
var _pooled: bool = false
var _last_vfx_scale: float = -1.0
var _pending_pos: Vector2 = Vector2.ZERO
var _queued_attach: bool = false


static func _get_layer(parent: Node) -> Node2D:
	var existing := parent.get_node_or_null("BiohazardPuddleLayer") as Node2D
	if is_instance_valid(existing):
		return existing
	var layer := Node2D.new()
	layer.name = "BiohazardPuddleLayer"
	layer.z_as_relative = false
	layer.z_index = -4095
	parent.add_child(layer)
	return layer


static func spawn_or_merge(parent: Node, spawn_pos: Vector2, radius: float, scene: PackedScene) -> BiohazardPuddle:
	if not is_instance_valid(parent) or not parent.is_inside_tree() or parent.is_queued_for_deletion():
		return null
	var i := _active.size() - 1
	while i >= 0:
		var p: BiohazardPuddle = _active[i]
		if not is_instance_valid(p) or p.is_queued_for_deletion() or (not p._queued_attach and not p.is_inside_tree()):
			_active.remove_at(i)
			i -= 1
			continue
		var ppos := p._pending_pos if p._queued_attach else p.global_position
		if not p._consumed and ppos.distance_squared_to(spawn_pos) <= _MERGE_DIST_SQ:
			p._elapsed = 0.0
			return p
		i -= 1
	if _active.size() >= _MAX_ACTIVE:
		var oldest: BiohazardPuddle = _active.pop_front()
		if is_instance_valid(oldest) and oldest.is_inside_tree() and not oldest.is_queued_for_deletion():
			oldest.global_position = spawn_pos
			oldest._reset_state()
			oldest.setup(radius)
			_active.append(oldest)
			return oldest
	var puddle := acquire(scene)
	if puddle == null:
		return null
	puddle.setup(radius)
	puddle._pending_pos = spawn_pos
	puddle._queued_attach = true
	_active.append(puddle)
	SceneHelper.add_child_deferred_safe(_get_layer(parent), puddle, spawn_pos)
	return puddle


static func acquire(scene: PackedScene) -> BiohazardPuddle:
	var puddle: BiohazardPuddle = null
	while puddle == null and not _pool.is_empty():
		var cand: Variant = _pool.pop_back()
		if is_instance_valid(cand) and cand is BiohazardPuddle and not (cand as BiohazardPuddle).is_queued_for_deletion():
			puddle = cand as BiohazardPuddle
	if puddle == null:
		puddle = scene.instantiate() as BiohazardPuddle
	if puddle != null:
		puddle._pooled = false
		puddle._reset_state()
		puddle.visible = true
		puddle.set_process(true)
	return puddle


func release_to_pool() -> void:
	if _pooled:
		return
	_queued_attach = false
	_active.erase(self)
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
	var snap: Array[BiohazardPuddle] = _pool.duplicate()
	_pool.clear()
	for p: Variant in snap:
		if is_instance_valid(p) and p is Node:
			(p as Node).free()


func _reset_state() -> void:
	_consumed = false
	_consume_t = 0.0
	_elapsed = 0.0
	_vis_acc = _VISUAL_INTERVAL
	_last_vfx_scale = -1.0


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
	_glow = get_node_or_null("Glow") as Sprite2D
	if _glow:
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if not _active.has(self):
		_active.append(self)


func _enter_tree() -> void:
	_queued_attach = false
	if _glow != null and not _active.has(self):
		_active.append(self)
	_vis_acc = _VISUAL_INTERVAL


func _exit_tree() -> void:
	_active.erase(self)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_active.erase(self)
		while _pool.has(self):
			_pool.erase(self)


func _despawn() -> void:
	if not scene_file_path.is_empty():
		release_to_pool()
	else:
		queue_free()


func _process(delta: float) -> void:
	if _consumed:
		_consume_t += delta
		if _consume_t >= CONSUME_FADE_DUR or not is_instance_valid(_glow):
			_despawn()
			return
		_glow.modulate.a = _consume_start_a * (1.0 - _consume_t / CONSUME_FADE_DUR)
		return

	_elapsed += delta
	_vis_acc += delta
	var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
	if not is_equal_approx(vfx_scale, _last_vfx_scale) or _vis_acc >= _VISUAL_INTERVAL:
		var dt_vis := _vis_acc
		_vis_acc = 0.0
		_last_vfx_scale = vfx_scale
		if is_instance_valid(_glow):
			_glow.visible = vfx_scale > 0.001
			if _glow.visible:
				var t: float = clampf(_elapsed / LIFETIME, 0.0, 1.0)
				_glow.modulate.a = 0.455 * (1.0 - t) * vfx_scale
				if not (SettingsManager and SettingsManager.get_reduced_motion()):
					_glow.rotation += dt_vis * 1.2

	if (CoopManager == null or CoopManager.should_simulate()) and PlayerQueryCache:
		var gp := global_position
		var hit_r := _radius + 14.0
		var hit_r_sq := hit_r * hit_r
		for pl_raw: Variant in PlayerQueryCache.get_players():
			if not EnemyBase.is_live_player(pl_raw):
				continue
			var pl := pl_raw as Node2D
			if gp.distance_squared_to(pl.global_position) <= hit_r_sq:
				_on_body_entered(pl)
				if _consumed:
					return

	if _elapsed >= LIFETIME:
		_despawn()


func setup(radius: float) -> void:
	_radius = maxf(4.0, radius)
	_glow = get_node_or_null("Glow") as Sprite2D
	if _glow:
		_glow.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var vfx_scale: float = 0.0 if (SettingsManager and SettingsManager.vfx_disabled()) else (SettingsManager.get_vfx_alpha() if SettingsManager else 1.0)
		_glow.visible = vfx_scale > 0.001
		_glow.modulate.a = 0.455 * vfx_scale
		_last_vfx_scale = vfx_scale


func _on_body_entered(body: Node2D) -> void:
	if _consumed:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body):
		return
	_consumed = true
	_consume_t = 0.0
	if body.has_method("heal"):
		body.heal(HEAL_AMOUNT)
	if is_instance_valid(_glow) and _glow.visible:
		_consume_start_a = _glow.modulate.a
	else:
		_despawn()

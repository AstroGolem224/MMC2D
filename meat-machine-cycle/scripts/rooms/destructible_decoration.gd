## DestructibleDecoration — zerstörbare Deko (Wasserspender / Snackautomat).
## Nimmt Schaden von Spieler-Hitboxes über Hurtbox auf Enemy-Layer.
## Droppt Pickup bei Tod. Wird vom Decorator als Kind-Node verwaltet.
class_name DestructibleDecoration
extends StaticBody2D

const _SHADOW_SHADER := preload("res://assets/shaders/shadow_blur.gdshader")

## R5-VFX-03: poolweit geteiltes ShaderMaterial statt Neu-Instanziierung pro Decoration
## (analog arena_room_decorator._create_sprite_pool()-Cache-Pattern). Parameter sind
## fuer alle Instanzen identisch (peak_alpha/radial_inner/radial_outer).
static var _shared_shadow_mat: ShaderMaterial = null

enum DropType { HEALTH, XP_GEM }

var _hp: float = 20.0
var _dead: bool = false
var _drop_type: DropType = DropType.HEALTH
var _on_destroyed: Callable
## True wenn Host & Clients denselben deterministischen NodePath teilen (z.B. WrapWorldController),
## sodass Host-Zerstoerung per _rpc_destroy() auf Clients repliziert wird.
var network_synced: bool = false


static var _active: Array[DestructibleDecoration] = []
static var _pos_cache: PackedVector2Array = PackedVector2Array()
static var _pos_cache_frame: int = -1
static var _pos_cache_dirty: bool = true


static func _rebuild_pos_cache() -> void:
	_pos_cache.clear()
	var i := _active.size() - 1
	while i >= 0:
		var d: DestructibleDecoration = _active[i]
		if not is_instance_valid(d) or d._dead or d.is_queued_for_deletion():
			_active.remove_at(i)
		else:
			_pos_cache.append(d.global_position)
		i -= 1
	_pos_cache_dirty = false


static func is_near_any(pos: Vector2, pad: float = 56.0) -> bool:
	if _active.is_empty():
		return false
	var cur_frame := int(Engine.get_physics_frames())
	if _pos_cache_dirty or cur_frame != _pos_cache_frame:
		_pos_cache_frame = cur_frame
		_rebuild_pos_cache()
	var n := _pos_cache.size()
	if n == 0:
		return false
	var pad_sq := pad * pad
	var px := pos.x
	var py := pos.y
	for i in n:
		var dp := _pos_cache[i]
		var dx := dp.x - px
		if dx <= pad and dx >= -pad:
			var dy := dp.y - py
			if dy <= pad and dy >= -pad and (dx * dx + dy * dy <= pad_sq):
				return true
	return false


func _exit_tree() -> void:
	_active.erase(self)
	_pos_cache_dirty = true


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_active.erase(self)
		_pos_cache_dirty = true


func setup(texture: Texture2D, norm_scale: float, drop_type: DropType, on_destroyed: Callable) -> void:
	_drop_type = drop_type
	_on_destroyed = on_destroyed
	collision_layer = 1
	collision_mask = 0
	add_to_group("decoration")
	if not _active.has(self):
		_active.append(self)
		_pos_cache_dirty = true

	var sprite := Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(norm_scale, norm_scale)
	add_child(sprite)

	var tex_size := texture.get_size() * norm_scale

	var shadow_sprite := Sprite2D.new()
	shadow_sprite.texture = texture
	## Decorations: +5% breiter & höher. X: 1.28 × 1.05 = 1.344, Y: 1.03 × 1.05 = 1.0815.
	shadow_sprite.scale = Vector2(norm_scale * 1.344, norm_scale * 1.0815)
	shadow_sprite.position = Vector2(0.0, -tex_size.y * 0.05)
	shadow_sprite.material = _get_shadow_material()
	shadow_sprite.z_index = -1
	add_child(shadow_sprite)

	var col_shape := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = tex_size
	col_shape.shape = rect
	add_child(col_shape)

	## Hurtbox auf Enemy-Layer (1<<4) — Spieler-Hitbox hat mask auf diesen Layer
	var hurtbox := Hurtbox.new()
	hurtbox.name = "Hurtbox"  # .new() erbt Area2D-Basisname — explizit setzen für get_node_or_null("Hurtbox")
	hurtbox.is_player = false
	var hb_col := CollisionShape2D.new()
	var hb_rect := RectangleShape2D.new()
	hb_rect.size = tex_size * 1.1
	hb_col.shape = hb_rect
	hurtbox.add_child(hb_col)
	add_child(hurtbox)
	hurtbox.hit_received.connect(_on_hit)


static func _get_shadow_material() -> ShaderMaterial:
	if _shared_shadow_mat == null:
		_shared_shadow_mat = ShaderMaterial.new()
		_shared_shadow_mat.shader = _SHADOW_SHADER
		## Leicht verstärkt gegenüber Default, aber nicht voll schwarz.
		_shared_shadow_mat.set_shader_parameter("peak_alpha", 0.85)
		_shared_shadow_mat.set_shader_parameter("radial_inner", 0.32)
		_shared_shadow_mat.set_shader_parameter("radial_outer", 0.56)
	return _shared_shadow_mat


func _on_hit(damage: float, _kf: float, _dir: Vector2, _src: Node) -> void:
	if _dead:
		return
	if not is_finite(damage) or damage <= 0.0:
		return
	if CoopManager._active and not CoopManager.is_host():
		return
	_hp -= damage
	if _hp > 0.0:
		return
	_dead = true
	_pos_cache_dirty = true
	_drop_pickup()
	if network_synced and CoopManager and CoopManager.is_coop() and CoopManager.is_host() \
			and is_inside_tree() and multiplayer.has_multiplayer_peer() and not multiplayer.get_peers().is_empty():
		rpc("_rpc_destroy")
	if _on_destroyed.is_valid():
		_on_destroyed.call()
	queue_free()


@rpc("authority", "call_remote", "reliable")
func _rpc_destroy() -> void:
	if _dead:
		return
	_dead = true
	_pos_cache_dirty = true
	if _on_destroyed.is_valid():
		_on_destroyed.call()
	queue_free()


func _drop_pickup() -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null:
		return
	var scene_root := tree.current_scene
	if not is_instance_valid(scene_root) or not scene_root.is_inside_tree():
		return
	var drop_pos := global_position
	match _drop_type:
		DropType.HEALTH:
			var pickup := HealthPickup.new()
			SceneHelper.add_child_deferred_safe(scene_root, pickup, drop_pos)
		DropType.XP_GEM:
			var gem_scene := preload("res://scenes/pickups/xp_gem.tscn") as PackedScene
			var gem := XPGem.acquire(XPGem.GemSize.MEDIUM, gem_scene)
			if not is_instance_valid(gem):
				return
			SceneHelper.add_child_deferred_safe(scene_root, gem, drop_pos)

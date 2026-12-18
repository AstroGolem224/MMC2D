## WrapMapRenderer — Renders a seamless 3x3 (Torus) or 3x1 (Tube) tiled wrap-around map
## with pixel-exact StaticBody2D colliders (map_wall vs low_prop) and synchronized
## baked-in animations (WrapMapAnimator).
class_name WrapMapRenderer
extends Node2D

const _VIEW_CULL_PADDING: float = 220.0
const _PLANT_CULL_PAD: float = 28.0
const _DOOR_ENEMY_INTERVAL: float = 1.0 / 15.0

var map_data: WrapMapData = null
var _base_tex: Texture2D = null
var _animators: Array[WrapMapAnimator] = []
var _tile_sprites: Array[Sprite2D] = []
var _tile_origins: Array[Vector2] = []
var _tile_plants: Array[Array] = []
var _tile_plant_bounds: Array[Array] = []
var _tile_visible: PackedByteArray = PackedByteArray()
var _tile_wall_bodies: Array[StaticBody2D] = []
var _tile_prop_bodies: Array[StaticBody2D] = []
var _tile_void_bodies: Array[StaticBody2D] = []
var _tile_collider_active: PackedByteArray = PackedByteArray()
var _corruption_level: float = 0.0
var _linear_filter: bool = false

## Shared collision shapes across all 3x3 / 3x1 wrap tiles (avoids 9x duplicate RectangleShape2D).
var _wall_shapes: Array[RectangleShape2D] = []
var _low_prop_shapes: Array[RectangleShape2D] = []

## Synchronized proximity sliding doors (0.0 closed -> 1.0 open) across all wrap copies.
var _door_centers: Array[Vector2] = []
var _door_radii: PackedFloat32Array = PackedFloat32Array()
var _door_open: PackedFloat32Array = PackedFloat32Array()
var _door_moving: PackedByteArray = PackedByteArray()
var _door_enemy_near: PackedByteArray = PackedByteArray()
var _door_enemy_accum: float = _DOOR_ENEMY_INTERVAL
var _prev_any_door_moving: bool = true

## Synchronized swaying plant foliage: ONE shared ShaderMaterial + per-instance shader parameters.
var _plant_shader: Shader = null
var _plant_shared_mat: ShaderMaterial = null
var _plant_tex_cache: Dictionary = {}
var _plant_sway_params: Array[Vector4] = []
var _plant_sprites_by_idx: Array[Array] = []
var _plant_centers: Array[Vector2] = []
var _plant_rustle: PackedFloat32Array = PackedFloat32Array()
var _plant_rustle_dir: PackedFloat32Array = PackedFloat32Array()

## Used by Kantine slippery-floor checks + door/plant proximity checks.
var _player: Node2D = null
var _slippery_blend: float = 0.0
var _slippery_blends: Dictionary = {} # int(instance_id) -> float
var _player_wrapped_pos_scratch: PackedVector2Array = PackedVector2Array()


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)


func _on_reduced_motion_changed(enabled: bool) -> void:
	if _plant_shared_mat:
		_plant_shared_mat.set_shader_parameter(&"motion_scale", 0.0 if enabled else 1.0)
	if enabled:
		for i in _plant_rustle.size():
			if _plant_rustle[i] > 0.0:
				_plant_rustle[i] = 0.0
				if i < _plant_sprites_by_idx.size():
					for ps in _plant_sprites_by_idx[i]:
						if is_instance_valid(ps):
							(ps as Sprite2D).set_instance_shader_parameter(&"rustle_params", Vector2.ZERO)


func setup_from_data(data: WrapMapData) -> void:
	map_data = data
	if not map_data:
		set_physics_process(false)
		return
	add_to_group("arena_floor")
	add_to_group("wrap_map_renderer")
	z_as_relative = false
	z_index = -4096
	_linear_filter = (map_data.texture_filter_mode == "linear")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _linear_filter else CanvasItem.TEXTURE_FILTER_NEAREST
	set_physics_process(not map_data.slippery_rects.is_empty())

	_base_tex = _load_texture(map_data.base_texture_path)
	if not _base_tex:
		push_error("[WrapMapRenderer] Failed to load base texture: %s" % map_data.base_texture_path)
		return

	_init_door_state()
	_init_plant_materials()
	_init_shared_shapes()
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)

	var y_offsets: Array[int] = []
	if map_data.wrap_y:
		y_offsets = [-1, 0, 1]
	else:
		y_offsets = [0]
	var x_offsets: Array[int] = [-1, 0, 1]

	_tile_origins.clear()
	_tile_plants.clear()
	_tile_plant_bounds.clear()
	_tile_visible.clear()
	_tile_wall_bodies.clear()
	_tile_prop_bodies.clear()
	_tile_void_bodies.clear()
	_tile_collider_active.clear()

	for oy in y_offsets:
		for ox in x_offsets:
			var tile_origin := Vector2(float(ox) * map_data.width, float(oy) * map_data.height)
			_build_tile_instance(tile_origin, ox, oy)

	# Keep DecorationQueryCache aware of newly added low_prop ("decoration") bodies
	if DecorationQueryCache:
		DecorationQueryCache.invalidate()


func _init_shared_shapes() -> void:
	_wall_shapes.clear()
	_wall_shapes.resize(map_data.wall_rects.size())
	for i in map_data.wall_rects.size():
		var shape := RectangleShape2D.new()
		shape.size = map_data.wall_rects[i].size
		_wall_shapes[i] = shape

	_low_prop_shapes.clear()
	_low_prop_shapes.resize(map_data.low_prop_rects.size())
	for i in map_data.low_prop_rects.size():
		var shape := RectangleShape2D.new()
		shape.size = map_data.low_prop_rects[i].size
		_low_prop_shapes[i] = shape


func _init_door_state() -> void:
	_door_centers.clear()
	var n := map_data.sliding_doors.size()
	_door_radii.resize(n)
	_door_open.resize(n)
	_door_moving.resize(n)
	_door_enemy_near.resize(n)
	for i in n:
		var d: Dictionary = map_data.sliding_doors[i]
		var cx := float(d.get("x", 0.0)) + float(d.get("w", 272.0)) * 0.5
		var cy := float(d.get("y", 0.0)) + float(d.get("h", 48.0)) * 0.5
		_door_centers.append(Vector2(cx, cy))
		_door_radii[i] = float(d.get("trigger_radius", 235.0))
		_door_open[i] = 0.0
		_door_moving[i] = 0
		_door_enemy_near[i] = 0
	_door_enemy_accum = _DOOR_ENEMY_INTERVAL
	_prev_any_door_moving = true


func _init_plant_materials() -> void:
	_plant_shared_mat = null
	_plant_sway_params.clear()
	_plant_sprites_by_idx.clear()
	_plant_centers.clear()
	var n := map_data.swaying_plants.size()
	_plant_rustle.resize(n)
	_plant_rustle_dir.resize(n)
	if n == 0:
		return
	if ResourceLoader.exists("res://shaders/plant_sway.gdshader"):
		_plant_shader = ResourceLoader.load("res://shaders/plant_sway.gdshader") as Shader
	if _plant_shader:
		_plant_shared_mat = ShaderMaterial.new()
		_plant_shared_mat.shader = _plant_shader
		var rm: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
		_plant_shared_mat.set_shader_parameter(&"motion_scale", 0.0 if rm else 1.0)
	for i in n:
		var p: Dictionary = map_data.swaying_plants[i]
		_plant_sway_params.append(Vector4(
			float(p.get("anchor_y", 0.64)),
			float(p.get("phase", float(i) * 1.37)),
			float(p.get("speed", 1.45)),
			float(p.get("amp", 4.2))
		))
		_plant_sprites_by_idx.append([])
		_plant_centers.append(Vector2(
			float(p.get("x", 0.0)) + float(p.get("w", 64.0)) * 0.5,
			float(p.get("y", 0.0)) + float(p.get("h", 64.0)) * 0.5
		))
		_plant_rustle[i] = 0.0
		_plant_rustle_dir[i] = 0.0


func _load_texture(res_path: String) -> Texture2D:
	if res_path.is_empty():
		return null
	if ResourceLoader.exists(res_path):
		var loaded := ResourceLoader.load(res_path)
		if loaded is Texture2D:
			return loaded as Texture2D
	# Fallback direct Image load in case .godot/imported has not been rebuilt yet
	var abs_path := ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


func _get_cached_plant_tex(res_path: String) -> Texture2D:
	if _plant_tex_cache.has(res_path):
		return _plant_tex_cache[res_path] as Texture2D
	var tex := _load_texture(res_path)
	_plant_tex_cache[res_path] = tex
	return tex


func _build_tile_instance(origin: Vector2, ox: int, oy: int) -> void:
	var filt := CanvasItem.TEXTURE_FILTER_LINEAR if _linear_filter else CanvasItem.TEXTURE_FILTER_NEAREST
	_tile_origins.append(origin)
	_tile_visible.append(1)

	# 1) Base baked floor + walls + props sprite
	var spr := Sprite2D.new()
	spr.name = "Tile_%d_%d" % [ox, oy]
	spr.texture = _base_tex
	spr.centered = false
	spr.position = origin
	spr.texture_filter = filt
	spr.z_index = 0
	add_child(spr)
	_tile_sprites.append(spr)

	# 2) Baked-in live animations + proximity sliding doors overlay (synchronized across all wrap copies)
	#    Stays at z_index = 0 (world -4096) after base tiles so ground AoE zones (-4095) render cleanly above it.
	if not map_data.animated_props.is_empty() or not map_data.sliding_doors.is_empty():
		var anim := WrapMapAnimator.new()
		anim.name = "Anim_%d_%d" % [ox, oy]
		anim.position = origin
		anim.z_index = 0
		anim.setup(map_data.animated_props, map_data.sliding_doors, _linear_filter)
		add_child(anim)
		_animators.append(anim)

	# 2b) Swaying plant foliage sprites (ONE shared ShaderMaterial + instance uniforms for GPU batching)
	var plants_in_tile: Array = []
	var bounds_in_tile: Array = []
	if not map_data.swaying_plants.is_empty():
		for i in map_data.swaying_plants.size():
			var p: Dictionary = map_data.swaying_plants[i]
			var tex := _get_cached_plant_tex(str(p.get("tex", "")))
			if not tex:
				continue
			var ps := Sprite2D.new()
			ps.name = "Plant_%d_%d_%d" % [ox, oy, i]
			ps.texture = tex
			ps.centered = false
			var px := origin.x + float(p.get("x", 0.0))
			var py := origin.y + float(p.get("y", 0.0))
			var tw := maxf(1.0, tex.get_size().x)
			var th := maxf(1.0, tex.get_size().y)
			var pw := float(p.get("w", tw))
			var ph := float(p.get("h", th))
			ps.position = Vector2(px, py)
			ps.scale = Vector2(pw / tw, ph / th)
			ps.texture_filter = filt
			ps.z_index = 0
			if _plant_shared_mat:
				ps.material = _plant_shared_mat
				ps.set_instance_shader_parameter(&"sway_params", _plant_sway_params[i])
				ps.set_instance_shader_parameter(&"rustle_params", Vector2.ZERO)
			add_child(ps)
			plants_in_tile.append(ps)
			bounds_in_tile.append(Rect2(px, py, pw, ph).grow(_PLANT_CULL_PAD))
			_plant_sprites_by_idx[i].append(ps)
	_tile_plants.append(plants_in_tile)
	_tile_plant_bounds.append(bounds_in_tile)

	# 3) Solid architectural walls -> Layer 1, group "map_wall" (blocks player, enemies, bosses, AND ALL projectiles!)
	#    Direct shape_owners avoid creating 9x ~75 CollisionShape2D child nodes with 100% identical Physics2D shapes.
	var wall_body: StaticBody2D = null
	if not map_data.wall_rects.is_empty():
		wall_body = StaticBody2D.new()
		wall_body.name = "Walls_%d_%d" % [ox, oy]
		wall_body.position = origin
		wall_body.collision_layer = 1
		wall_body.collision_mask = 0
		wall_body.add_to_group("map_wall")
		for i in map_data.wall_rects.size():
			var r: Rect2 = map_data.wall_rects[i]
			var oid := wall_body.create_shape_owner(wall_body)
			wall_body.shape_owner_set_transform(oid, Transform2D(0.0, r.position + r.size * 0.5))
			wall_body.shape_owner_add_shape(oid, _wall_shapes[i])
		add_child(wall_body)
	_tile_wall_bodies.append(wall_body)

	# 4) Low baked-in props -> Layer 1, groups "low_prop" + "decoration"
	#    Blocks player & enemy movement; bosses pass at 50% speed; ALL projectiles fly cleanly OVER them!
	#    Cloud "void_chasm" pits are placed on a separate VoidChasms_<ox>_<oy> body (NOT "low_prop"/"decoration")
	#    so bosses remain blocked by void chasms while passing cleanly over regular low props.
	var prop_body: StaticBody2D = null
	var void_body: StaticBody2D = null
	if not map_data.low_prop_rects.is_empty():
		var kinds := map_data.low_prop_kinds
		for i in map_data.low_prop_rects.size():
			var r: Rect2 = map_data.low_prop_rects[i]
			var is_void := i < kinds.size() and kinds[i] == "void_chasm"
			if is_void:
				if void_body == null:
					void_body = StaticBody2D.new()
					void_body.name = "VoidChasms_%d_%d" % [ox, oy]
					void_body.position = origin
					void_body.collision_layer = 1
					void_body.collision_mask = 0
					void_body.add_to_group("void_chasm")
				var vid := void_body.create_shape_owner(void_body)
				void_body.shape_owner_set_transform(vid, Transform2D(0.0, r.position + r.size * 0.5))
				void_body.shape_owner_add_shape(vid, _low_prop_shapes[i])
			else:
				if prop_body == null:
					prop_body = StaticBody2D.new()
					prop_body.name = "LowProps_%d_%d" % [ox, oy]
					prop_body.position = origin
					prop_body.collision_layer = 1
					prop_body.collision_mask = 0
					prop_body.add_to_group("low_prop")
					prop_body.add_to_group("decoration")
				var oid := prop_body.create_shape_owner(prop_body)
				prop_body.shape_owner_set_transform(oid, Transform2D(0.0, r.position + r.size * 0.5))
				prop_body.shape_owner_add_shape(oid, _low_prop_shapes[i])
		if prop_body != null:
			add_child(prop_body)
		if void_body != null:
			add_child(void_body)
	_tile_prop_bodies.append(prop_body)
	_tile_void_bodies.append(void_body)
	_tile_collider_active.append(1)


## Removes mathematically unreachable outer wrap tiles (5-8 of 9 on Torus, 1-2 of 3 on Tube)
## from the Physics2D broadphase BVH via body_set_space + collision_layer, with 7px hysteresis.
func update_active_colliders(player_pos: Vector2) -> void:
	if map_data == null or _tile_origins.is_empty() or not is_inside_tree():
		return
	if not is_finite(player_pos.x) or not is_finite(player_pos.y):
		return
	var w2d := get_world_2d()
	if w2d == null:
		return
	var space := w2d.space
	var w := map_data.width
	var h := map_data.height
	var wrap_y := map_data.wrap_y
	var on_x := w * 0.5 - 8.0
	var off_x := w * 0.5 - 1.0
	var on_y := h * 0.5 - 8.0
	var off_y := h * 0.5 - 1.0

	# Collect extra peer positions in Co-op so separated remote peers never lose colliders on Host.
	var extra_positions: Array[Vector2] = []
	var players: Array = _get_active_players()
	if players.size() > 1:
		for p in players:
			if is_instance_valid(p) and p is Node2D:
				var gp := (p as Node2D).global_position
				if is_finite(gp.x) and is_finite(gp.y) and gp.distance_squared_to(player_pos) > 16.0:
					extra_positions.append(gp)

	var count := mini(_tile_origins.size(), _tile_collider_active.size())
	var px := player_pos.x
	var py := player_pos.y
	for i in count:
		var orig := _tile_origins[i]
		var was_active := _tile_collider_active[i] != 0
		var lim_x := off_x if was_active else on_x
		var lim_y := off_y if was_active else on_y
		var dx := maxf(0.0, maxf(orig.x - px, px - (orig.x + w)))
		var dy := maxf(0.0, maxf(orig.y - py, py - (orig.y + h))) if wrap_y else 0.0
		var want_active: bool = (dx < lim_x) and (not wrap_y or dy < lim_y)
		if not want_active and not extra_positions.is_empty():
			for ep in extra_positions:
				var edx := maxf(0.0, maxf(orig.x - ep.x, ep.x - (orig.x + w)))
				var edy := maxf(0.0, maxf(orig.y - ep.y, ep.y - (orig.y + h))) if wrap_y else 0.0
				if (edx < lim_x) and (not wrap_y or edy < lim_y):
					want_active = true
					break
		if want_active == was_active:
			continue
		_tile_collider_active[i] = 1 if want_active else 0
		var layer := 1 if want_active else 0
		var target_space := space if want_active else RID()
		var wb := _tile_wall_bodies[i] if i < _tile_wall_bodies.size() else null
		if is_instance_valid(wb):
			wb.collision_layer = layer
			PhysicsServer2D.body_set_space(wb.get_rid(), target_space)
		var pb := _tile_prop_bodies[i] if i < _tile_prop_bodies.size() else null
		if is_instance_valid(pb):
			pb.collision_layer = layer
			PhysicsServer2D.body_set_space(pb.get_rid(), target_space)
		var vb := _tile_void_bodies[i] if i < _tile_void_bodies.size() else null
		if is_instance_valid(vb):
			vb.collision_layer = layer
			PhysicsServer2D.body_set_space(vb.get_rid(), target_space)


func get_door_open_amount(index: int) -> float:
	if index >= 0 and index < _door_open.size():
		return _door_open[index]
	return 0.0


## Biom 6 (FleshTek Labor) dynamic corruption tint progression compatibility hook.
func set_corruption(level: float) -> void:
	_corruption_level = clampf(level, 0.0, 1.0)
	var tint := Color(1.0, 1.0 - _corruption_level * 0.14, 1.0 - _corruption_level * 0.16, 1.0)
	for spr in _tile_sprites:
		if is_instance_valid(spr):
			spr.modulate = tint
	for anim in _animators:
		if is_instance_valid(anim):
			anim.set_corruption(_corruption_level)


## Biom 4 (Kantine) slippery puddle compatibility hook.
func is_slippery_world_pos(world_pos: Vector2) -> bool:
	return map_data != null and map_data.is_slippery(world_pos)


func _ensure_player() -> bool:
	if is_instance_valid(_player):
		return true
	if PlayerQueryCache:
		var cached := PlayerQueryCache.get_player()
		if is_instance_valid(cached):
			_player = cached
			return true
	var tree := get_tree()
	if tree == null:
		return false
	var players := tree.get_nodes_in_group("player")
	if players.size() > 0 and is_instance_valid(players[0]) and players[0] is Node2D:
		_player = players[0] as Node2D
		return true
	return false


func _get_active_players() -> Array:
	if PlayerQueryCache:
		var cached: Array = PlayerQueryCache.get_players()
		if not cached.is_empty():
			return cached
	var tree := get_tree()
	if tree != null:
		var grp := tree.get_nodes_in_group("player")
		if not grp.is_empty():
			return grp
	if is_instance_valid(_player):
		return [_player]
	return []


var _cull_cache_valid: bool = false
var _last_cull_center: Vector2 = Vector2.ZERO
var _last_cull_vp_size: Vector2 = Vector2.ZERO
var _last_cull_zoom: Vector2 = Vector2.ZERO
var _anim_time: float = 0.0


func _update_frustum_culling() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	var tile_size := Vector2(map_data.width, map_data.height)
	if cam == null:
		_cull_cache_valid = false
		for i in _tile_sprites.size():
			if _tile_visible[i] == 0:
				_tile_visible[i] = 1
				if is_instance_valid(_tile_sprites[i]):
					_tile_sprites[i].visible = true
			if i < _tile_plants.size():
				for ps in _tile_plants[i]:
					if is_instance_valid(ps) and not (ps as Sprite2D).visible:
						(ps as Sprite2D).visible = true
		for anim in _animators:
			if is_instance_valid(anim):
				anim.clear_view_cull(_anim_time)
		return

	var vp_size := vp.get_visible_rect().size
	var cam_zoom := cam.zoom
	var cam_center := cam.get_screen_center_position()
	if _cull_cache_valid and cam_center.distance_squared_to(_last_cull_center) < 144.0 and vp_size == _last_cull_vp_size and cam_zoom == _last_cull_zoom:
		return
	_cull_cache_valid = true
	_last_cull_center = cam_center
	_last_cull_vp_size = vp_size
	_last_cull_zoom = cam_zoom

	var zx := maxf(0.1, cam_zoom.x)
	var zy := maxf(0.1, cam_zoom.y)
	var half_w := (vp_size.x * 0.5) / zx + _VIEW_CULL_PADDING
	var half_h := (vp_size.y * 0.5) / zy + _VIEW_CULL_PADDING
	var view_rect := Rect2(cam_center.x - half_w, cam_center.y - half_h, half_w * 2.0, half_h * 2.0)

	for i in _tile_origins.size():
		var tile_rect := Rect2(_tile_origins[i], tile_size)
		var vis: int = 1 if view_rect.intersects(tile_rect) else 0
		if vis != _tile_visible[i]:
			_tile_visible[i] = vis
			var show := (vis != 0)
			if i < _tile_sprites.size() and is_instance_valid(_tile_sprites[i]):
				_tile_sprites[i].visible = show
			if not show and i < _tile_plants.size():
				for ps in _tile_plants[i]:
					if is_instance_valid(ps) and (ps as Sprite2D).visible:
						(ps as Sprite2D).visible = false
		if vis != 0 and i < _tile_plants.size():
			var plants: Array = _tile_plants[i]
			var bounds: Array = _tile_plant_bounds[i]
			for j in plants.size():
				var ps := plants[j] as Sprite2D
				if is_instance_valid(ps):
					var p_vis: bool = view_rect.intersects(bounds[j] as Rect2)
					if ps.visible != p_vis:
						ps.visible = p_vis

	for anim in _animators:
		if is_instance_valid(anim):
			anim.set_view_cull_rect(view_rect, tile_size, _anim_time)


const _INTERACT_INTERVAL: float = 1.0 / 60.0
var _interact_accum: float = _INTERACT_INTERVAL


func _refresh_door_enemy_proximity() -> void:
	var n_doors := _door_centers.size()
	for i in n_doors:
		_door_enemy_near[i] = 0
	var positions: PackedVector2Array
	if EnemyQueryCache:
		positions = EnemyQueryCache.get_enemy_positions()
	else:
		var tree := get_tree()
		var enemies: Array = tree.get_nodes_in_group("enemy") if tree != null else []
		positions = PackedVector2Array()
		for e in enemies:
			if is_instance_valid(e) and e is Node2D:
				positions.append((e as Node2D).global_position)
	if positions.is_empty():
		return

	var w := map_data.width
	var h := map_data.height
	var hw := w * 0.5
	var hh := h * 0.5
	var wrap_y := map_data.wrap_y
	var open_count := 0

	# Wrap enemy positions into canonical [0, W) x [0, H) once, then test against doors with fast axis reject.
	for ep in positions:
		if not is_finite(ep.x) or not is_finite(ep.y):
			continue
		if ep.x > 1e8:
			continue
		var ex := ep.x
		if ex < 0.0 or ex >= w:
			ex = fposmod(ex, w)
		var ey := ep.y
		if wrap_y and (ey < 0.0 or ey >= h):
			ey = fposmod(ey, h)

		for i in n_doors:
			if _door_enemy_near[i] != 0:
				continue
			var c: Vector2 = _door_centers[i]
			var r := _door_radii[i] * 0.78
			var dx := c.x - ex
			if dx > hw:
				dx -= w
			elif dx < -hw:
				dx += w
			if absf(dx) > r:
				continue
			var dy := c.y - ey
			if wrap_y:
				if dy > hh:
					dy -= h
				elif dy < -hh:
					dy += h
			if absf(dy) > r:
				continue
			if dx * dx + dy * dy <= r * r:
				_door_enemy_near[i] = 1
				open_count += 1
				if open_count >= n_doors:
					return


func _process(delta: float) -> void:
	if map_data == null:
		return
	var reduced_motion: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if not reduced_motion:
		_anim_time += delta

	# Always cull offscreen 3x3 / 3x1 wrap tiles, animators, and swaying plants first.
	_update_frustum_culling()

	var has_doors := not _door_centers.is_empty()
	var has_plants := not _plant_centers.is_empty()
	if not has_doors and not has_plants:
		return

	# Cap proximity door/plant scans to 60 Hz so unlocked 145+ FPS render loops don't rescan redundantly.
	_interact_accum += delta
	if _interact_accum < _INTERACT_INTERVAL:
		return
	var step_dt := _interact_accum
	_interact_accum = 0.0

	var w := map_data.width
	var h := map_data.height
	var hw := w * 0.5
	var hh := h * 0.5
	var wrap_y := map_data.wrap_y

	# Collect wrapped canonical positions of all active players (supports Co-op peers opening doors & rustling plants).
	_player_wrapped_pos_scratch.clear()
	var players: Array = _get_active_players()
	for p in players:
		if not is_instance_valid(p) or not (p is Node2D):
			continue
		var ppos := (p as Node2D).global_position
		if not is_finite(ppos.x) or not is_finite(ppos.y):
			continue
		var wx := fposmod(ppos.x, w) if (ppos.x < 0.0 or ppos.x >= w) else ppos.x
		var wy := (fposmod(ppos.y, h) if (ppos.y < 0.0 or ppos.y >= h) else ppos.y) if wrap_y else ppos.y
		_player_wrapped_pos_scratch.append(Vector2(wx, wy))
	var n_players := _player_wrapped_pos_scratch.size()

	# 1) Update automatic proximity sliding doors (all players checked at <=60 Hz; enemies throttled to 15 Hz)
	if has_doors:
		_door_enemy_accum += step_dt
		if _door_enemy_accum >= _DOOR_ENEMY_INTERVAL:
			_door_enemy_accum = 0.0
			_refresh_door_enemy_proximity()

		var any_moving := false
		for i in _door_centers.size():
			var c: Vector2 = _door_centers[i]
			var trig_r: float = _door_radii[i]
			var cur: float = _door_open[i]
			var eff_r: float = trig_r + (28.0 if cur > 0.25 else 0.0)
			var eff_r_sq := eff_r * eff_r
			var want_open := (_door_enemy_near[i] != 0)
			if not want_open and n_players > 0:
				for pi in n_players:
					var pp: Vector2 = _player_wrapped_pos_scratch[pi]
					var dx := c.x - pp.x
					if dx > hw:
						dx -= w
					elif dx < -hw:
						dx += w
					if absf(dx) <= eff_r:
						var dy := c.y - pp.y
						if wrap_y:
							if dy > hh:
								dy -= h
							elif dy < -hh:
								dy += h
						if absf(dy) <= eff_r and (dx * dx + dy * dy <= eff_r_sq):
							want_open = true
							break

			var target := 1.0 if want_open else 0.0
			var spd := 6.8 if want_open else 3.4
			var nxt := move_toward(cur, target, step_dt * spd)
			var moved := absf(nxt - cur) > 0.0005
			_door_moving[i] = 1 if moved else 0
			if moved:
				any_moving = true
			_door_open[i] = nxt

		if any_moving or _prev_any_door_moving:
			_prev_any_door_moving = any_moving
			for anim in _animators:
				if is_instance_valid(anim):
					anim.update_door_states(_door_open, any_moving, _door_moving)

	# 2) Subtle interactive plant rustle when any player brushes past a planter (skipped under Reduced Motion)
	if has_plants and n_players > 0 and not reduced_motion:
		const RUSTLE_RADIUS := 92.0
		const RUSTLE_RADIUS_SQ := RUSTLE_RADIUS * RUSTLE_RADIUS
		for i in _plant_centers.size():
			var c: Vector2 = _plant_centers[i]
			var r_prev := _plant_rustle[i]
			var r_cur := r_prev
			var near := false
			for pi in n_players:
				var pp: Vector2 = _player_wrapped_pos_scratch[pi]
				var dx := c.x - pp.x
				if dx > hw:
					dx -= w
				elif dx < -hw:
					dx += w
				if absf(dx) <= RUSTLE_RADIUS:
					var dy := c.y - pp.y
					if wrap_y:
						if dy > hh:
							dy -= h
						elif dy < -hh:
							dy += h
					if absf(dy) <= RUSTLE_RADIUS:
						var d_sq := dx * dx + dy * dy
						if d_sq <= RUSTLE_RADIUS_SQ:
							near = true
							var strength := clampf(1.0 - sqrt(d_sq) / RUSTLE_RADIUS, 0.2, 1.0)
							if strength >= r_cur:
								r_cur = strength
								_plant_rustle_dir[i] = 1.0 if dx >= 0.0 else -1.0
			if not near:
				if r_cur <= 0.0:
					continue
				r_cur = maxf(0.0, r_cur - step_dt * 2.4)
			if absf(r_cur - r_prev) > 0.002 or (r_cur == 0.0 and r_prev > 0.0):
				_plant_rustle[i] = r_cur
				if i < _plant_sprites_by_idx.size():
					var rp := Vector2(r_cur, _plant_rustle_dir[i])
					for ps in _plant_sprites_by_idx[i]:
						if is_instance_valid(ps):
							(ps as Sprite2D).set_instance_shader_parameter(&"rustle_params", rp)


func _physics_process(delta: float) -> void:
	if map_data == null or map_data.slippery_rects.is_empty():
		return
	var players: Array = _get_active_players()
	if players.is_empty():
		return
	var step := minf(1.0, delta * 8.0)
	var seen_ids: Dictionary = {}
	for p in players:
		if not is_instance_valid(p) or not (p is Node2D):
			continue
		var p2 := p as Node2D
		var pid := p2.get_instance_id()
		seen_ids[pid] = true
		var prev_blend: float = float(_slippery_blends.get(pid, 0.0))
		var slip_target := 1.0 if is_slippery_world_pos(p2.global_position) else 0.0
		var next_blend := lerpf(prev_blend, slip_target, step)
		_slippery_blends[pid] = next_blend
		if "slip_factor" in p2:
			p2.set("slip_factor", next_blend)
		if p2 == _player or players.size() == 1:
			_slippery_blend = next_blend
	if _slippery_blends.size() > seen_ids.size():
		for k in _slippery_blends.keys():
			if not seen_ids.has(k):
				_slippery_blends.erase(k)

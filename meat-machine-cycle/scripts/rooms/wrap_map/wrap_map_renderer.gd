## WrapMapRenderer — Renders a seamless 3x3 (Torus) or 3x1 (Tube) tiled wrap-around map
## with pixel-exact StaticBody2D colliders (map_wall vs low_prop) and synchronized
## baked-in animations (WrapMapAnimator).
class_name WrapMapRenderer
extends Node2D

const _VIEW_CULL_PADDING: float = 220.0
const _DOOR_ENEMY_INTERVAL: float = 1.0 / 15.0

var map_data: WrapMapData = null
var _base_tex: Texture2D = null
var _animators: Array[WrapMapAnimator] = []
var _tile_sprites: Array[Sprite2D] = []
var _tile_origins: Array[Vector2] = []
var _tile_plants: Array[Array] = []
var _tile_visible: PackedByteArray = PackedByteArray()
var _corruption_level: float = 0.0
var _linear_filter: bool = false

## Synchronized proximity sliding doors (0.0 closed -> 1.0 open) across all wrap copies.
var _door_centers: Array[Vector2] = []
var _door_radii: PackedFloat32Array = PackedFloat32Array()
var _door_open: PackedFloat32Array = PackedFloat32Array()
var _door_moving: PackedByteArray = PackedByteArray()
var _door_enemy_near: PackedByteArray = PackedByteArray()
var _door_enemy_accum: float = _DOOR_ENEMY_INTERVAL

## Synchronized swaying plant foliage materials (shared across all 9 wrap tiles per plant).
var _plant_shader: Shader = null
var _plant_tex_cache: Dictionary = {}
var _plant_materials: Array[ShaderMaterial] = []
var _plant_centers: Array[Vector2] = []
var _plant_rustle: PackedFloat32Array = PackedFloat32Array()
var _plant_rustle_dir: PackedFloat32Array = PackedFloat32Array()

## Used by Kantine slippery-floor checks + door/plant proximity checks.
var _player: Node2D = null
var _slippery_blend: float = 0.0


func setup_from_data(data: WrapMapData) -> void:
	map_data = data
	if not map_data:
		return
	add_to_group("arena_floor")
	add_to_group("wrap_map_renderer")
	z_as_relative = false
	z_index = -4096
	_linear_filter = (map_data.texture_filter_mode == "linear")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if _linear_filter else CanvasItem.TEXTURE_FILTER_NEAREST

	_base_tex = _load_texture(map_data.base_texture_path)
	if not _base_tex:
		push_error("[WrapMapRenderer] Failed to load base texture: %s" % map_data.base_texture_path)
		return

	_init_door_state()
	_init_plant_materials()

	var y_offsets: Array[int] = []
	if map_data.wrap_y:
		y_offsets = [-1, 0, 1]
	else:
		y_offsets = [0]
	var x_offsets: Array[int] = [-1, 0, 1]

	_tile_origins.clear()
	_tile_plants.clear()
	_tile_visible.clear()

	for oy in y_offsets:
		for ox in x_offsets:
			var tile_origin := Vector2(float(ox) * map_data.width, float(oy) * map_data.height)
			_build_tile_instance(tile_origin, ox, oy)

	# Keep DecorationQueryCache aware of newly added low_prop ("decoration") bodies
	if DecorationQueryCache:
		DecorationQueryCache.invalidate()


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


func _init_plant_materials() -> void:
	_plant_materials.clear()
	_plant_centers.clear()
	_plant_rustle.resize(map_data.swaying_plants.size())
	_plant_rustle_dir.resize(map_data.swaying_plants.size())
	if map_data.swaying_plants.is_empty():
		return
	if ResourceLoader.exists("res://shaders/plant_sway.gdshader"):
		_plant_shader = ResourceLoader.load("res://shaders/plant_sway.gdshader") as Shader
	for i in map_data.swaying_plants.size():
		var p: Dictionary = map_data.swaying_plants[i]
		var mat := ShaderMaterial.new()
		if _plant_shader:
			mat.shader = _plant_shader
			mat.set_shader_parameter("anchor_y", float(p.get("anchor_y", 0.64)))
			mat.set_shader_parameter("phase_offset", float(p.get("phase", float(i) * 1.37)))
			mat.set_shader_parameter("sway_speed", float(p.get("speed", 1.45)))
			mat.set_shader_parameter("sway_amp", float(p.get("amp", 4.2)))
			mat.set_shader_parameter("rustle_strength", 0.0)
			mat.set_shader_parameter("rustle_dir", 0.0)
		_plant_materials.append(mat)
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

	# 2b) Swaying plant foliage sprites (sharing per-plant ShaderMaterial across all 9 wrap copies)
	var plants_in_tile: Array = []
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
			ps.position = origin + Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0)))
			var tw := maxf(1.0, tex.get_size().x)
			var th := maxf(1.0, tex.get_size().y)
			ps.scale = Vector2(float(p.get("w", tw)) / tw, float(p.get("h", th)) / th)
			ps.texture_filter = filt
			ps.z_index = 0
			if i < _plant_materials.size():
				ps.material = _plant_materials[i]
			add_child(ps)
			plants_in_tile.append(ps)
	_tile_plants.append(plants_in_tile)

	# 3) Solid architectural walls -> Layer 1, group "map_wall" (blocks player, enemies, bosses, AND ALL projectiles!)
	if not map_data.wall_rects.is_empty():
		var wall_body := StaticBody2D.new()
		wall_body.name = "Walls_%d_%d" % [ox, oy]
		wall_body.position = origin
		wall_body.collision_layer = 1
		wall_body.collision_mask = 0
		wall_body.add_to_group("map_wall")
		for r in map_data.wall_rects:
			var col := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = r.size
			col.shape = shape
			col.position = r.position + r.size * 0.5
			wall_body.add_child(col)
		add_child(wall_body)

	# 4) Low baked-in props -> Layer 1, groups "low_prop" + "decoration"
	#    Blocks player & enemy movement; bosses pass at 50% speed; ALL projectiles fly cleanly OVER them!
	if not map_data.low_prop_rects.is_empty():
		var prop_body := StaticBody2D.new()
		prop_body.name = "LowProps_%d_%d" % [ox, oy]
		prop_body.position = origin
		prop_body.collision_layer = 1
		prop_body.collision_mask = 0
		prop_body.add_to_group("low_prop")
		prop_body.add_to_group("decoration")
		for r in map_data.low_prop_rects:
			var col := CollisionShape2D.new()
			var shape := RectangleShape2D.new()
			shape.size = r.size
			col.shape = shape
			col.position = r.position + r.size * 0.5
			prop_body.add_child(col)
		add_child(prop_body)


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
	var players := get_tree().get_nodes_in_group("player")
	if players.size() > 0 and players[0] is Node2D:
		_player = players[0] as Node2D
		return true
	return false


func _update_frustum_culling() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var cam := vp.get_camera_2d()
	var tile_size := Vector2(map_data.width, map_data.height)
	if cam == null:
		for i in _tile_sprites.size():
			if _tile_visible[i] == 0:
				_tile_visible[i] = 1
				if is_instance_valid(_tile_sprites[i]):
					_tile_sprites[i].visible = true
				for ps in _tile_plants[i]:
					if is_instance_valid(ps):
						(ps as Sprite2D).visible = true
		for anim in _animators:
			if is_instance_valid(anim):
				anim.clear_view_cull()
		return

	var vp_size := vp.get_visible_rect().size
	var zx := maxf(0.1, cam.zoom.x)
	var zy := maxf(0.1, cam.zoom.y)
	var half_w := (vp_size.x * 0.5) / zx + _VIEW_CULL_PADDING
	var half_h := (vp_size.y * 0.5) / zy + _VIEW_CULL_PADDING
	var cam_center := cam.get_screen_center_position()
	var view_rect := Rect2(cam_center.x - half_w, cam_center.y - half_h, half_w * 2.0, half_h * 2.0)

	for i in _tile_origins.size():
		var tile_rect := Rect2(_tile_origins[i], tile_size)
		var vis: int = 1 if view_rect.intersects(tile_rect) else 0
		if vis != _tile_visible[i]:
			_tile_visible[i] = vis
			var show := (vis != 0)
			if i < _tile_sprites.size() and is_instance_valid(_tile_sprites[i]):
				_tile_sprites[i].visible = show
			if i < _tile_plants.size():
				for ps in _tile_plants[i]:
					if is_instance_valid(ps):
						(ps as Sprite2D).visible = show

	for anim in _animators:
		if is_instance_valid(anim):
			anim.set_view_cull_rect(view_rect, tile_size)


func _refresh_door_enemy_proximity() -> void:
	var n_doors := _door_centers.size()
	for i in n_doors:
		_door_enemy_near[i] = 0
	var enemies: Array = EnemyQueryCache.get_enemy_nodes_2d() if EnemyQueryCache else get_tree().get_nodes_in_group("enemy")
	if enemies.is_empty():
		return

	var w := map_data.width
	var h := map_data.height
	var hw := w * 0.5
	var hh := h * 0.5
	var wrap_y := map_data.wrap_y

	# Wrap enemy positions into canonical [0, W) x [0, H) once, then test against doors with fast axis reject.
	for e in enemies:
		if not is_instance_valid(e) or not (e is Node2D):
			continue
		var ep := (e as Node2D).global_position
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


func _process(delta: float) -> void:
	if map_data == null:
		return

	# Always cull offscreen 3x3 / 3x1 wrap tiles, animators, and swaying plants first.
	_update_frustum_culling()

	var has_doors := not _door_centers.is_empty()
	var has_plants := not _plant_centers.is_empty()
	if not has_doors and not has_plants:
		return

	var has_player := _ensure_player()
	var w := map_data.width
	var h := map_data.height
	var hw := w * 0.5
	var hh := h * 0.5
	var wrap_y := map_data.wrap_y

	var px := -99999.0
	var py := -99999.0
	if has_player:
		var ppos := _player.global_position
		px = fposmod(ppos.x, w) if (ppos.x < 0.0 or ppos.x >= w) else ppos.x
		py = (fposmod(ppos.y, h) if (ppos.y < 0.0 or ppos.y >= h) else ppos.y) if wrap_y else ppos.y

	# 1) Update automatic proximity sliding doors (player checked every frame; enemies throttled to 15 Hz)
	if has_doors:
		_door_enemy_accum += delta
		if _door_enemy_accum >= _DOOR_ENEMY_INTERVAL:
			_door_enemy_accum = 0.0
			_refresh_door_enemy_proximity()

		var any_moving := false
		for i in _door_centers.size():
			var c: Vector2 = _door_centers[i]
			var trig_r: float = _door_radii[i]
			var cur: float = _door_open[i]
			var eff_r: float = trig_r + (28.0 if cur > 0.25 else 0.0)
			var want_open := (_door_enemy_near[i] != 0)
			if not want_open and has_player:
				var dx := c.x - px
				if dx > hw:
					dx -= w
				elif dx < -hw:
					dx += w
				if absf(dx) <= eff_r:
					var dy := c.y - py
					if wrap_y:
						if dy > hh:
							dy -= h
						elif dy < -hh:
							dy += h
					if absf(dy) <= eff_r and (dx * dx + dy * dy <= eff_r * eff_r):
						want_open = true

			var target := 1.0 if want_open else 0.0
			var spd := 6.8 if want_open else 3.4
			var nxt := move_toward(cur, target, delta * spd)
			var moved := absf(nxt - cur) > 0.0005
			_door_moving[i] = 1 if moved else 0
			if moved:
				any_moving = true
			_door_open[i] = nxt

		for anim in _animators:
			if is_instance_valid(anim):
				anim.update_door_states(_door_open, any_moving, _door_moving)

	# 2) Subtle interactive plant rustle when player brushes past a planter
	if has_plants and has_player:
		const RUSTLE_RADIUS := 92.0
		const RUSTLE_RADIUS_SQ := RUSTLE_RADIUS * RUSTLE_RADIUS
		for i in _plant_centers.size():
			var c: Vector2 = _plant_centers[i]
			var dx := c.x - px
			if dx > hw:
				dx -= w
			elif dx < -hw:
				dx += w
			var r_prev := _plant_rustle[i]
			var r_cur := r_prev
			var near := false
			if absf(dx) <= RUSTLE_RADIUS:
				var dy := c.y - py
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
						r_cur = maxf(r_cur, strength)
						_plant_rustle_dir[i] = 1.0 if dx >= 0.0 else -1.0
			if not near:
				if r_cur <= 0.0:
					continue
				r_cur = maxf(0.0, r_cur - delta * 2.4)
			if absf(r_cur - r_prev) > 0.002 or (r_cur == 0.0 and r_prev > 0.0):
				_plant_rustle[i] = r_cur
				if i < _plant_materials.size():
					_plant_materials[i].set_shader_parameter("rustle_strength", r_cur)
					_plant_materials[i].set_shader_parameter("rustle_dir", _plant_rustle_dir[i])


func _physics_process(delta: float) -> void:
	if map_data == null or map_data.slippery_rects.is_empty():
		return
	if not _ensure_player():
		return
	var slip_target := 1.0 if is_slippery_world_pos(_player.global_position) else 0.0
	_slippery_blend = lerpf(_slippery_blend, slip_target, minf(1.0, delta * 8.0))
	if "slippery_factor" in _player:
		_player.set("slippery_factor", _slippery_blend)

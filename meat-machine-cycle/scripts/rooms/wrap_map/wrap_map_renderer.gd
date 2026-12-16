## WrapMapRenderer — Renders a seamless 3x3 (Torus) or 3x1 (Tube) tiled wrap-around map
## with pixel-exact StaticBody2D colliders (map_wall vs low_prop) and synchronized
## baked-in animations (WrapMapAnimator).
class_name WrapMapRenderer
extends Node2D

var map_data: WrapMapData = null
var _base_tex: Texture2D = null
var _animators: Array[WrapMapAnimator] = []
var _tile_sprites: Array[Sprite2D] = []
var _corruption_level: float = 0.0

## Used by Kantine slippery-floor checks (mirrors KantineFloor API).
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
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	_base_tex = _load_texture(map_data.base_texture_path)
	if not _base_tex:
		push_error("[WrapMapRenderer] Failed to load base texture: %s" % map_data.base_texture_path)
		return

	var y_offsets: Array[int] = []
	if map_data.wrap_y:
		y_offsets = [-1, 0, 1]
	else:
		y_offsets = [0]
	var x_offsets: Array[int] = [-1, 0, 1]

	for oy in y_offsets:
		for ox in x_offsets:
			var tile_origin := Vector2(float(ox) * map_data.width, float(oy) * map_data.height)
			_build_tile_instance(tile_origin, ox, oy)

	# Keep DecorationQueryCache aware of newly added low_prop ("decoration") bodies
	if DecorationQueryCache:
		DecorationQueryCache.invalidate()


func _load_texture(res_path: String) -> Texture2D:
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


func _build_tile_instance(origin: Vector2, ox: int, oy: int) -> void:
	# 1) Base baked floor + walls + props sprite
	var spr := Sprite2D.new()
	spr.name = "Tile_%d_%d" % [ox, oy]
	spr.texture = _base_tex
	spr.centered = false
	spr.position = origin
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.z_index = 0
	add_child(spr)
	_tile_sprites.append(spr)

	# 2) Baked-in live animations overlay (synchronized across all wrap copies)
	#    Stays at z_index = 0 (world -4096) after base tiles so ground AoE zones (-4095) render cleanly above it.
	if not map_data.animated_props.is_empty():
		var anim := WrapMapAnimator.new()
		anim.name = "Anim_%d_%d" % [ox, oy]
		anim.position = origin
		anim.z_index = 0
		anim.setup(map_data.animated_props)
		add_child(anim)
		_animators.append(anim)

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


func _physics_process(delta: float) -> void:
	if map_data == null or map_data.slippery_rects.is_empty():
		return
	if not is_instance_valid(_player):
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0 and players[0] is Node2D:
			_player = players[0] as Node2D
	if not is_instance_valid(_player):
		return
	var slip_target := 1.0 if is_slippery_world_pos(_player.global_position) else 0.0
	_slippery_blend = lerpf(_slippery_blend, slip_target, minf(1.0, delta * 8.0))
	if "slippery_factor" in _player:
		_player.set("slippery_factor", _slippery_blend)

## Enhanced Infinite Floor — Isometric perspective + tile variety for cyberpunk immersion
## Ersetzt room_floor.gd für den Arena-Modus.
## NEW: 3D-like depth perception via transform + pattern variety via multi-texture system
extends Node2D
class_name InfiniteFloor

@export var floor_texture: Texture2D
@export var floor_color: Color = Color(0.18, 0.18, 0.22, 1.0)
@export var tile_scale: float = 0.25  ## Textur-Skalierung (0.25 = 25%)

@export_group("Isometric Enhancement")
@export var enable_isometric: bool = false
@export var y_compression: float = 0.5      ## Y-axis compression for 3D effect
@export var skew_angle: float = -0.3        ## Skew angle in radians for perspective
@export var perspective_strength: float = 1.0  ## Overall effect intensity

@export_group("Tile Variety")  
@export var enable_tile_variety: bool = true
@export var primary_texture_frequency: float = 0.6  ## Primary texture usage (0-1)
@export var enable_random_rotation: bool = false    ## Random 90° rotations

@export_group("Parallax")
@export var parallax_factor: float = 0.85  ## 1.0 = kein Parallax, <1.0 = Hintergrund bewegt sich langsamer

@export_group("Performance")
@export var max_cache_size: int = 1000              ## Tile variant cache limit
@export var enable_performance_debug: bool = false   ## Show debug info

## NEW: Multiple floor textures for variety
var floor_variants: Array[Texture2D] = []
var _variant_cache: Dictionary = {}  ## Position → texture cache
var _isometric_transform: Transform2D
var _debug_tiles_drawn: int = 0

var _player: Node2D
var _last_draw_pos: Vector2 = Vector2(INF, INF)
var _tile_draw_size: float = 256.0  # Wird in _ready berechnet
const REDRAW_THRESHOLD: float = 128.0  # Erhöht für weniger Redraws


func _ready() -> void:
	z_index = -4096
	_tile_draw_size = maxf(1.0, 256.0 * tile_scale)
	
	# NEW: Load floor texture variants
	_load_floor_variants()
	
	# NEW: Calculate isometric transform
	_calculate_isometric_transform()
	
	if enable_performance_debug:
		print("🔮 InfiniteFloor initialized - Isometric: %s, Variety: %s" % [enable_isometric, enable_tile_variety])


func _load_floor_variants() -> void:
	floor_variants.clear()

	# Carpet-Tiles: 1 + 2 häufig, 4 selten (~10%)
	var ground_files := [
		"res://assets/biomes/01_office/tiles/carpet_floor2.jpg",
		"res://assets/biomes/01_office/tiles/carpet_floor1.jpg",
		"res://assets/biomes/01_office/tiles/carpet_floor4.jpg",
	]

	for path in ground_files:
		var tex: Texture2D = load(path)
		if tex:
			floor_variants.append(tex)

	if floor_variants.is_empty():
		if floor_texture:
			floor_variants.append(floor_texture)
		print("⚠️ No Ground tiles found, falling back to main texture")

	print("✅ Loaded %d floor texture variants" % floor_variants.size())


func _calculate_isometric_transform() -> void:
	_isometric_transform = Transform2D()
	
	if enable_isometric:
		# Step 1: Y-axis compression for flattening effect
		_isometric_transform = _isometric_transform.scaled(Vector2(1.0, y_compression))
		
		# Step 2: Skew for pseudo-3D perspective  
		_isometric_transform.x.y = skew_angle * perspective_strength
		
		if enable_performance_debug:
			print("🎨 Isometric transform: Y-compression=%.2f, Skew=%.3f" % [y_compression, skew_angle])
	else:
		_isometric_transform = Transform2D.IDENTITY


func _process(_delta: float) -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var focus_pos: Vector2
	if is_instance_valid(cam):
		focus_pos = cam.global_position
	else:
		if not is_instance_valid(_player):
			_player = PlayerQueryCache.get_player()
			return
		focus_pos = _player.global_position
	
	# Nur neuzeichnen wenn Kamera/Spieler sich merklich bewegt hat
	if focus_pos.distance_to(_last_draw_pos) > REDRAW_THRESHOLD:
		_last_draw_pos = focus_pos
		queue_redraw()
		
		# Periodic cache cleanup (every redraw when moving)
		_cleanup_variant_cache()


func _draw() -> void:
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	
	_debug_tiles_drawn = 0
	
	if enable_isometric or enable_tile_variety:
		_draw_enhanced_tiles(cam)
	else:
		_draw_standard_tiles(cam)
	
	if enable_performance_debug:
		_draw_debug_info()


func _draw_standard_tiles(cam: Camera2D) -> void:
	## Original tile drawing logic (fallback)
	var vp_size := get_viewport_rect().size
	var cam_pos := cam.global_position
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half := vp_size / (2.0 * zoom)
	var eff_pos := cam_pos * parallax_factor
	var extra := (cam_pos - eff_pos).abs() + Vector2(_tile_draw_size, _tile_draw_size)
	var view_start := eff_pos - view_half - extra
	var view_end := eff_pos + view_half + extra
	var start_x := floorf(view_start.x / _tile_draw_size) * _tile_draw_size
	var start_y := floorf(view_start.y / _tile_draw_size) * _tile_draw_size

	if floor_texture:
		var draw_size := Vector2(_tile_draw_size, _tile_draw_size)
		var x := start_x
		while x < view_end.x:
			var y := start_y
			while y < view_end.y:
				draw_texture_rect(floor_texture, Rect2(Vector2(x, y), draw_size), false)
				y += _tile_draw_size
				_debug_tiles_drawn += 1
			x += _tile_draw_size
	else:
		draw_rect(Rect2(view_start, view_end - view_start), floor_color)


func _draw_enhanced_tiles(cam: Camera2D) -> void:
	## NEW: Enhanced tile drawing with isometric transform + variety
	var vp_size := get_viewport_rect().size
	var cam_pos := cam.global_position
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var view_half := vp_size / (2.0 * zoom)

	# Expand Y bounds: y_compression<1 means the screen spans more world-Y tiles.
	# e.g. y_compression=0.6 → need 1/0.6≈1.67× more Y tiles to fill the screen.
	# Also add skew margin: tile at world_x=X shifts screen_y by x*skew_angle.
	var y_factor := (1.0 / y_compression) if (enable_isometric and y_compression > 0.01) else 1.0
	var skew_margin: float = view_half.x * absf(skew_angle * perspective_strength)
	var x_skew_comp: float = view_half.y * absf(skew_angle * perspective_strength) / maxf(y_compression, 0.01)
	var expanded_half := Vector2(view_half.x + x_skew_comp, view_half.y * y_factor + skew_margin)
	var margin := _tile_draw_size * 3.0
	var eff_pos := cam_pos * parallax_factor
	var parallax_extra := (cam_pos - eff_pos).abs()
	var view_start := eff_pos - expanded_half - Vector2(margin, margin) - parallax_extra
	var view_end := eff_pos + expanded_half + Vector2(margin, margin) + parallax_extra
	
	# Calculate tile grid bounds
	var tile_start_x := int(floorf(view_start.x / _tile_draw_size))
	var tile_end_x := int(ceilf(view_end.x / _tile_draw_size))
	var tile_start_y := int(floorf(view_start.y / _tile_draw_size))
	var tile_end_y := int(ceilf(view_end.y / _tile_draw_size))
	
	# Draw tiles with enhancements
	for tile_x in range(tile_start_x, tile_end_x):
		for tile_y in range(tile_start_y, tile_end_y):
			_draw_single_enhanced_tile(tile_x, tile_y)
			_debug_tiles_drawn += 1


func _draw_single_enhanced_tile(tile_x: int, tile_y: int) -> void:
	## Draw one tile with isometric transform + variety.
	var texture := _get_tile_texture_variant(tile_x, tile_y)
	if not texture:
		return

	var s := _tile_draw_size
	var wx := tile_x * s
	var wy := tile_y * s

	if enable_isometric:
		# PERF-03: pre-compute the four parallelogram corners in local space and
		# use draw_polygon instead of draw_set_transform_matrix / reset.
		# This avoids the per-tile renderer state flush caused by the matrix push/pop.
		var iso_tl := _isometric_transform * Vector2(wx,     wy    )
		var iso_tr := _isometric_transform * Vector2(wx + s, wy    )
		var iso_br := _isometric_transform * Vector2(wx + s, wy + s)
		var iso_bl := _isometric_transform * Vector2(wx,     wy + s)
		draw_polygon(
			PackedVector2Array([iso_tl, iso_tr, iso_br, iso_bl]),
			PackedColorArray([Color.WHITE, Color.WHITE, Color.WHITE, Color.WHITE]),
			PackedVector2Array([Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(1.0, 1.0), Vector2(0.0, 1.0)]),
			texture
		)
	else:
		draw_texture_rect(texture, Rect2(Vector2(wx, wy), Vector2(s, s)), false)


func _get_tile_texture_variant(tile_x: int, tile_y: int) -> Texture2D:
	## Get texture variant for tile position (with caching)
	if not enable_tile_variety or floor_variants.is_empty():
		return floor_texture
	
	# Check cache first
	var cache_key := Vector2i(tile_x, tile_y)
	if cache_key in _variant_cache:
		return _variant_cache[cache_key]
	
	# Calculate variant using hash
	var variant_texture := _calculate_tile_variant(tile_x, tile_y)
	
	# Cache result (with size limiting)
	if _variant_cache.size() < max_cache_size:
		_variant_cache[cache_key] = variant_texture
	
	return variant_texture


func _tile_bucket(tile_x: int, tile_y: int) -> int:
	var h: int = tile_x ^ (tile_y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return abs(h) % 10


func _no_neighbor_in_range(tile_x: int, tile_y: int, b_min: int, b_max: int) -> bool:
	## Gibt true zurück wenn kein 8-Nachbar bucket in [b_min, b_max] hat
	for dx in [-1, 0, 1]:
		for dy in [-1, 0, 1]:
			if dx == 0 and dy == 0:
				continue
			var b := _tile_bucket(tile_x + dx, tile_y + dy)
			if b >= b_min and b <= b_max:
				return false
	return true


func _calculate_tile_variant(tile_x: int, tile_y: int) -> Texture2D:
	## floor2 70% (frei nebeneinander), floor1 20% (kein Nachbar), floor4 10% (kein Nachbar)
	var bucket: int = _tile_bucket(tile_x, tile_y)
	if bucket == 9:
		# floor4 — kein Nachbar mit bucket 9
		return floor_variants[2] if _no_neighbor_in_range(tile_x, tile_y, 9, 9) else floor_variants[1]
	elif bucket <= 1:
		# floor1 — kein Nachbar mit bucket 0-1
		return floor_variants[0] if _no_neighbor_in_range(tile_x, tile_y, 0, 1) else floor_variants[1]
	else:
		return floor_variants[1]  # carpet_floor2 — 70%


func _draw_debug_info() -> void:
	## Draw performance debug information
	if not enable_performance_debug:
		return
	
	var debug_text := "Tiles: %d | Cache: %d/%d | Transform: %s" % [
		_debug_tiles_drawn, 
		_variant_cache.size(), 
		max_cache_size,
		"ISO" if enable_isometric else "STD"
	]
	
	draw_string(ThemeDB.fallback_font, Vector2(10, 30), debug_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color.CYAN)


## NEW: Utility Functions

func set_isometric_enabled(enabled: bool) -> void:
	## Runtime toggle for isometric mode
	if enable_isometric != enabled:
		enable_isometric = enabled
		_calculate_isometric_transform()
		queue_redraw()
		print("🔮 Isometric mode: %s" % ("ON" if enabled else "OFF"))


func set_tile_variety_enabled(enabled: bool) -> void:
	## Runtime toggle for tile variety
	if enable_tile_variety != enabled:
		enable_tile_variety = enabled
		clear_variant_cache()
		queue_redraw()
		print("🎨 Tile variety: %s" % ("ON" if enabled else "OFF"))


func clear_variant_cache() -> void:
	## Clear tile variant cache (useful for testing)
	var old_size := _variant_cache.size()
	_variant_cache.clear()
	if enable_performance_debug and old_size > 0:
		print("🧹 Cleared variant cache (%d entries)" % old_size)


func get_performance_stats() -> Dictionary:
	## Get current performance statistics
	return {
		"tiles_drawn_last_frame": _debug_tiles_drawn,
		"variant_cache_size": _variant_cache.size(),
		"variant_cache_max": max_cache_size,
		"isometric_enabled": enable_isometric,
		"tile_variety_enabled": enable_tile_variety
	}


func _cleanup_variant_cache() -> void:
	## Cleanup cache if it gets too large
	if _variant_cache.size() <= max_cache_size:
		return
	# Remove oldest 25 % — iterate directly instead of allocating a full keys() array (PERF-14)
	@warning_ignore("integer_division")
	var target: int = max_cache_size / 4
	var removed: int = 0
	for key in _variant_cache:
		if removed >= target:
			break
		_variant_cache.erase(key)
		removed += 1
	if enable_performance_debug:
		print("🧹 Cache cleanup: removed %d entries" % removed)

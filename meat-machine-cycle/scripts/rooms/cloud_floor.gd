class_name CloudFloor
extends InfiniteArenaFloor
## Boden fuer Biom 09 — Die Cloud. Endless, 103.5px Tiles (25% kleiner als 138).
##
## Tile-Verteilung (rein visuell, Blob-Cluster wie RecyclingFloor): Basis = Slot 5
## (teal-grid), die 8 anderen selten (~10%) in kohaerenten Clustern. Alles begehbar.
##
## FX-Pipeline (perf-schonend, ohne extra Texturen) — der Immediate-Mode-Boden ist in
## drei Material-Layer gesplittet (CloudFloorFxLayer), je Slot-Gruppe ein Shader:
##   Glass {1,5,7} → cloud_glass_parallax  (Tiefe/Glasdicke + Kamera-Parallax)
##   Bevel {2,3,9} → cloud_bevel_specular  (Kanten-Aufblitzen aus Spieler-Velocity)
##   Plain {4,6,8} → kein Shader
## Slot 6 (Cooling-Trench): lokale GPUParticles2D-Dampfwolken an sichtbaren Tiles.

## LOAD-403: Tile-Texturen preloaden (feste Literale) — kein Disk-load() zur Setup-Zeit.
const _TEX_1: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_1.png")
const _TEX_2: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_2.png")
const _TEX_3: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_3.png")
const _TEX_4: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_4.png")
const _TEX_5: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_5.png")
const _TEX_6: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_6.png")
const _TEX_7: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_7.png")
const _TEX_8: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_8.png")
const _TEX_9: Texture2D = preload("res://assets/biomes/09_cloud/tiles/slices9/cloud_tile_9.png")

const _GLASS_SHADER: Shader = preload("res://assets/shaders/cloud_glass_parallax.gdshader")
const _BEVEL_SHADER: Shader = preload("res://assets/shaders/cloud_bevel_specular.gdshader")

## Slot-Nummer (1..9) je Blob-Index. Index -1 (Basis) → Slot 5.
const _RARE_SLOTS: Array[int] = [1, 2, 3, 4, 6, 7, 8, 9]
const _BASE_SLOT: int = 5

const _GLASS_GROUP: Array[int] = [1, 5, 7]
const _BEVEL_GROUP: Array[int] = [2, 3, 9]
const _PLAIN_GROUP: Array[int] = [4, 6, 8]

## Blob-Cluster-Parameter (offline getunt, ~10% non-base).
const _CELL: int = 7
const _CHANCE: int = 26
const _RFAC: float = 0.46

## FX-Tunables.
const _PARALLAX_K: float = 0.012      # Amplitude des Kamera-Parallax (UV)
const _FLASH_SPEED: float = 260.0     # px/s, ab der das Edge-Flash voll ist
const _FLASH_MAX: float = 1.6
const _STEAM_POOL: int = 14
const _STEAM_REDRAW: float = 90.0     # px Spielerbewegung bis Re-Scan Steam/Tiles

var _tex_by_slot: Array[Texture2D] = []
var _slot_cache: Dictionary = {}

var _glass_layer: CloudFloorFxLayer
var _bevel_layer: CloudFloorFxLayer
var _plain_layer: CloudFloorFxLayer
var _glass_mat: ShaderMaterial
var _bevel_mat: ShaderMaterial

var _steam: Array[GPUParticles2D] = []
var _last_light_dir: Vector2 = Vector2(0.0, -1.0)
var _last_scan_pos: Vector2 = Vector2(INF, INF)

static var _steam_tex: Texture2D = null
static var _steam_ramp: GradientTexture1D = null


## ─── Setup ───

func _get_tile_config() -> Dictionary:
	return {"edge": [], "main": [], "rare": []}


func _load_textures() -> void:
	_tex_by_slot.resize(10)
	_tex_by_slot[1] = _TEX_1; _tex_by_slot[2] = _TEX_2; _tex_by_slot[3] = _TEX_3
	_tex_by_slot[4] = _TEX_4; _tex_by_slot[5] = _TEX_5; _tex_by_slot[6] = _TEX_6
	_tex_by_slot[7] = _TEX_7; _tex_by_slot[8] = _TEX_8; _tex_by_slot[9] = _TEX_9


var _rm_uniforms_applied: bool = false


func setup(floor_top_y: float, floor_bottom_y: float) -> void:
	super.setup(floor_top_y, floor_bottom_y)
	_tile_size = 103.5   # 138 * 0.75 — auf Wunsch um 25% verkleinert
	_endless = true      # Cloud hat keine Waende → immer endless
	_rm_uniforms_applied = false
	_build_fx_layers()
	_build_steam_pool()


func _build_fx_layers() -> void:
	for old_layer in [_glass_layer, _bevel_layer, _plain_layer]:
		if is_instance_valid(old_layer):
			old_layer.queue_free()
	_glass_mat = ShaderMaterial.new()
	_glass_mat.shader = _GLASS_SHADER
	_bevel_mat = ShaderMaterial.new()
	_bevel_mat.shader = _BEVEL_SHADER
	_glass_layer = _make_layer(_GLASS_GROUP, _glass_mat)
	_bevel_layer = _make_layer(_BEVEL_GROUP, _bevel_mat)
	_plain_layer = _make_layer(_PLAIN_GROUP, null)


func _make_layer(group: Array[int], mat: ShaderMaterial) -> CloudFloorFxLayer:
	var layer := CloudFloorFxLayer.new()
	layer.floor_ref = self
	layer.slots = group
	if mat:
		layer.material = mat
	add_child(layer)
	return layer


## ─── Tile-Klassifikation (von Layern + Steam genutzt) ───

func tile_size_px() -> float:
	return _tile_size


func texture_for_slot(slot: int) -> Texture2D:
	if slot >= 1 and slot < _tex_by_slot.size():
		return _tex_by_slot[slot]
	return null


## Slot-Nummer (1..9) eines Tiles, gecacht (gemeinsam für alle 3 Layer → 1x Hash).
func slot_at(col: int, row: int) -> int:
	var key := Vector2i(col, row)
	if _slot_cache.has(key):
		return _slot_cache[key]
	var ri: int = _blob_tile(col, row)
	var slot: int = _BASE_SLOT if ri < 0 else _RARE_SLOTS[ri]
	if _slot_cache.size() < MAX_CACHE_SIZE:
		_slot_cache[key] = slot
	return slot


## -1 = Basis, sonst Index in _RARE_SLOTS. Organische Ellipsen-Blobs (aus
## RecyclingFloor) + pro-Blob fixer Tile-Typ → kohaerente Cluster.
func _blob_tile(col: int, row: int) -> int:
	var bc0: int = _floor_div(col, _CELL)
	var br0: int = _floor_div(row, _CELL)
	for dc: int in range(-1, 2):
		for dr: int in range(-1, 2):
			var bc: int = bc0 + dc
			var br: int = br0 + dr
			if _hash2(bc * 557 + 431, br * 643 + 619) % 100 >= _CHANCE:
				continue
			var ch: int = _hash2(bc * 719 + 293, br * 881 + 347)
			var cx: float = float(bc * _CELL) + float(ch % _CELL) + 0.5
			var cy: float = float(br * _CELL) + float((ch >> 4) % _CELL) + 0.5
			var rh: int = _hash2(bc + 137, br + 251)
			var eff_r: float = float(_CELL) * _RFAC * (0.40 + float(rh % 13) * 0.046)
			var theta: float = float(_hash2(bc + 503, br + 607) % 8) * PI / 8.0
			var dx: float = float(col) + 0.5 - cx
			var dy: float = float(row) + 0.5 - cy
			var cos_t: float = cos(theta)
			var sin_t: float = sin(theta)
			var rx: float = dx * cos_t + dy * sin_t
			var ry: float = -dx * sin_t + dy * cos_t
			var stretch: float = 1.0 + float(_hash2(bc * 3 + 73, br * 7 + 89) % 9) * 0.1
			if sqrt(rx * rx + ry * ry / (stretch * stretch)) <= eff_r:
				return _hash2(bc * 101 + 13, br * 131 + 17) % _RARE_SLOTS.size()
	return -1


func _floor_div(a: int, b: int) -> int:
	if a >= 0:
		@warning_ignore("integer_division")
		return a / b
	@warning_ignore("integer_division")
	return -((-a + b - 1) / b)


func _hash2(x: int, y: int) -> int:
	var h: int = x ^ (y << 16)
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = ((h >> 16) ^ h) * 0x45d9f3b
	h = (h >> 16) ^ h
	return absi(h)


## ─── Draw (Layer übernehmen) + FX-Update ───

func _draw() -> void:
	pass  # gezeichnet wird in den CloudFloorFxLayer-Kindern


func _process(_delta: float) -> void:
	if not is_instance_valid(_player):
		_player = PlayerQueryCache.get_player()
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	var focus_pos: Vector2
	if is_instance_valid(cam):
		focus_pos = cam.global_position
	elif is_instance_valid(_player):
		focus_pos = _player.global_position
	else:
		return
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if reduced:
		if not _rm_uniforms_applied:
			_rm_uniforms_applied = true
			if _glass_mat:
				_glass_mat.set_shader_parameter("cam_parallax", Vector2.ZERO)
				_glass_mat.set_shader_parameter("glow_pulse", 0.0)
			if _bevel_mat:
				_bevel_mat.set_shader_parameter("flash", 0.0)
			for s in _steam:
				if is_instance_valid(s):
					s.emitting = false
	else:
		if _rm_uniforms_applied:
			_rm_uniforms_applied = false
			_scan_steam()
		_update_glass_uniforms()
		_update_bevel_uniforms()
	if focus_pos.distance_to(_last_scan_pos) > _STEAM_REDRAW:
		_last_scan_pos = focus_pos
		_redraw_layers()
		_scan_steam()
		if _slot_cache.size() > MAX_CACHE_SIZE:
			_slot_cache.clear()


func _redraw_layers() -> void:
	if is_instance_valid(_glass_layer): _glass_layer.queue_redraw()
	if is_instance_valid(_bevel_layer): _bevel_layer.queue_redraw()
	if is_instance_valid(_plain_layer): _plain_layer.queue_redraw()


func _update_glass_uniforms() -> void:
	if not _glass_mat:
		return
	var reduced: bool = SettingsManager != null and SettingsManager.get_reduced_motion()
	if reduced:
		_glass_mat.set_shader_parameter("cam_parallax", Vector2.ZERO)
		_glass_mat.set_shader_parameter("glow_pulse", 0.0)
		return
	_glass_mat.set_shader_parameter("glow_pulse", 0.14)
	var vp := get_viewport()
	var cam := vp.get_camera_2d() if vp else null
	if not cam:
		return
	var p := cam.global_position
	# bounded, leicht kamera-getrieben → subtiles "Leben" der Tiefe
	var off := Vector2(sin(p.x * 0.01), sin(p.y * 0.01)) * _PARALLAX_K
	_glass_mat.set_shader_parameter("cam_parallax", off)


func _update_bevel_uniforms() -> void:
	if not _bevel_mat:
		return
	if SettingsManager != null and SettingsManager.get_reduced_motion():
		_bevel_mat.set_shader_parameter("flash", 0.0)
		return
	var speed: float = 0.0
	if is_instance_valid(_player) and _player is CharacterBody2D:
		var v: Vector2 = (_player as CharacterBody2D).velocity
		speed = v.length()
		if speed > 8.0:
			_last_light_dir = v / speed
	var flash: float = clampf(speed / _FLASH_SPEED, 0.0, 1.0) * _FLASH_MAX
	_bevel_mat.set_shader_parameter("light_dir", _last_light_dir)
	_bevel_mat.set_shader_parameter("flash", flash)


## ─── Steam (Slot 6, Cooling-Trench) ───

func _build_steam_pool() -> void:
	for old_p in _steam:
		if is_instance_valid(old_p):
			old_p.queue_free()
	_steam.clear()
	for i in range(_STEAM_POOL):
		var p := _make_steam_emitter()
		add_child(p)
		_steam.append(p)


func _make_steam_emitter() -> GPUParticles2D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(_tile_size * 0.42, _tile_size * 0.42, 0.0)
	pm.direction = Vector3(0.0, -1.0, 0.0)
	pm.spread = 18.0
	pm.gravity = Vector3(0.0, -10.0, 0.0)
	pm.initial_velocity_min = 6.0
	pm.initial_velocity_max = 20.0
	pm.angular_velocity_min = -90.0
	pm.angular_velocity_max = 90.0
	pm.scale_min = 1.0
	pm.scale_max = 2.6
	pm.color_ramp = _get_steam_ramp()

	var pp := GPUParticles2D.new()
	pp.process_material = pm
	pp.texture = _get_steam_tex()
	pp.amount = 10
	pp.lifetime = 1.5
	pp.local_coords = false
	pp.emitting = false
	pp.z_index = 2  # leicht ueber den Boden-Tiles, unter dem Spieler
	return pp


## Sichtbare Slot-6-Tiles finden, Emitter dorthin setzen, Rest aus.
func _scan_steam() -> void:
	if _steam.is_empty():
		return
	if SettingsManager and (SettingsManager.get_reduced_motion() or SettingsManager.vfx_disabled()):
		for e in _steam:
			if is_instance_valid(e):
				e.emitting = false
		return
	var vp := get_viewport()
	if not vp:
		return
	var cam := vp.get_camera_2d()
	if not cam:
		return
	var vp_size := get_viewport_rect().size
	var zoom := cam.zoom if (cam.zoom.x > 0.0 and cam.zoom.y > 0.0) else Vector2.ONE
	var hw: float = (vp_size.x / zoom.x) * 0.5 + _tile_size
	var hh: float = (vp_size.y / zoom.y) * 0.5 + _tile_size
	var cx: float = cam.global_position.x
	var cy: float = cam.global_position.y
	var c0 := int(floorf((cx - hw) / _tile_size))
	var c1 := int(ceilf((cx + hw) / _tile_size))
	var r0 := int(floorf((cy - hh) / _tile_size))
	var r1 := int(ceilf((cy + hh) / _tile_size))

	var idx: int = 0
	for col in range(c0, c1 + 1):
		for row in range(r0, r1 + 1):
			if idx >= _steam.size():
				break
			if slot_at(col, row) == 6:
				var e := _steam[idx]
				if is_instance_valid(e):
					e.global_position = Vector2((col + 0.5) * _tile_size, (row + 0.5) * _tile_size)
					e.emitting = true
				idx += 1
		if idx >= _steam.size():
			break
	for j in range(idx, _steam.size()):
		if is_instance_valid(_steam[j]):
			_steam[j].emitting = false


static func _get_steam_tex() -> Texture2D:
	if _steam_tex == null:
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(1, 1, 1, 1))
		_steam_tex = ImageTexture.create_from_image(img)
	return _steam_tex


static func _get_steam_ramp() -> GradientTexture1D:
	if _steam_ramp == null:
		var g := Gradient.new()
		g.set_offset(0, 0.0); g.set_color(0, Color(1, 1, 1, 0.0))
		g.add_point(0.30, Color(1, 1, 1, 0.55))
		g.set_offset(g.get_point_count() - 1, 1.0)
		g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var gt := GradientTexture1D.new()
		gt.gradient = g
		_steam_ramp = gt
	return _steam_ramp

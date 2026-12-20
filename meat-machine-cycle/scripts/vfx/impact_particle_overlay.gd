class_name ImpactParticleOverlay
extends Node2D
## Batched single-draw-call renderer for all ImpactVFX pixel-burst particles (z=4092).
## Replaces up to 18 individual CPUParticles2D nodes/draw calls with one flat triangle mesh.
## NOT in "wrap_map_container": WrapWorldController shifts this node seamlessly in O(1),
## and bursts are stored in local coordinates relative to global_position.

const _MAX_PARTICLES: int = 240  # ~24 simultaneous 10-particle bursts
const _BURST_COUNT: int = 10
const _LIFETIME: float = 0.35
const _GRAVITY: float = 350.0
const _REDRAW_INTERVAL: float = 1.0 / 60.0

static var active: ImpactParticleOverlay = null

var _count: int = 0
var _px := PackedFloat32Array()
var _py := PackedFloat32Array()
var _vx := PackedFloat32Array()
var _vy := PackedFloat32Array()
var _age := PackedFloat32Array()
var _half := PackedFloat32Array()
var _base_alpha := PackedFloat32Array()
var _col := PackedColorArray()

var _pts := PackedVector2Array()
var _cols := PackedColorArray()
var _idx := PackedInt32Array()
var _accum: float = 0.0


func _ready() -> void:
	name = "ImpactParticleOverlay"
	z_as_relative = false
	z_index = 4088
	active = self
	_px.resize(_MAX_PARTICLES)
	_py.resize(_MAX_PARTICLES)
	_vx.resize(_MAX_PARTICLES)
	_vy.resize(_MAX_PARTICLES)
	_age.resize(_MAX_PARTICLES)
	_half.resize(_MAX_PARTICLES)
	_base_alpha.resize(_MAX_PARTICLES)
	_col.resize(_MAX_PARTICLES)
	_pts.resize(_MAX_PARTICLES * 4)
	_cols.resize(_MAX_PARTICLES * 4)
	_idx.resize(_MAX_PARTICLES * 6)
	for i in _MAX_PARTICLES:
		var vb := i * 4
		var ib := i * 6
		_idx[ib] = vb
		_idx[ib + 1] = vb + 1
		_idx[ib + 2] = vb + 2
		_idx[ib + 3] = vb
		_idx[ib + 4] = vb + 2
		_idx[ib + 5] = vb + 3
	set_process(false)


func _exit_tree() -> void:
	_count = 0
	if active == self:
		active = null


static func clear_all() -> void:
	if is_instance_valid(active):
		active._count = 0
		active.set_process(false)
		active.queue_redraw()


static func ensure_for(host: Node) -> ImpactParticleOverlay:
	if is_instance_valid(active) and active.is_inside_tree():
		return active
	if not is_instance_valid(host) or not host.is_inside_tree():
		return null
	var tree := host.get_tree()
	if tree == null:
		return null
	var root: Node = tree.current_scene
	if not is_instance_valid(root):
		root = host
	var existing := root.get_node_or_null("ImpactParticleOverlay") as ImpactParticleOverlay
	if is_instance_valid(existing):
		active = existing
		return existing
	var ov := ImpactParticleOverlay.new()
	root.add_child(ov)
	return ov


static func spawn_burst(host: Node, world_pos: Vector2, color: Color, alpha: float) -> void:
	if alpha <= 0.001 or (SettingsManager and SettingsManager.vfx_disabled()):
		return
	var ov := ensure_for(host)
	if ov == null:
		return
	var avail := _MAX_PARTICLES - ov._count
	if avail < 4:
		return
	var to_add := mini(_BURST_COUNT, avail)
	var lx := world_pos.x - ov.global_position.x
	var ly := world_pos.y - ov.global_position.y
	var base_col := Color(color.r, color.g, color.b, alpha)
	var c := ov._count
	for i in to_add:
		var ang := randf() * TAU
		var spd := randf_range(50.0, 160.0)
		ov._px[c] = lx
		ov._py[c] = ly
		ov._vx[c] = cos(ang) * spd
		ov._vy[c] = sin(ang) * spd
		ov._age[c] = 0.0
		ov._half[c] = randf_range(1.25, 2.75)
		ov._base_alpha[c] = alpha
		ov._col[c] = base_col
		c += 1
	ov._count = c
	if not ov.is_processing():
		ov.set_process(true)
	ov.queue_redraw()


func _process(delta: float) -> void:
	if _count <= 0:
		queue_redraw()
		set_process(false)
		return
	var i := _count - 1
	while i >= 0:
		var a := _age[i] + delta
		if a >= _LIFETIME:
			var last := _count - 1
			if i != last:
				_px[i] = _px[last]
				_py[i] = _py[last]
				_vx[i] = _vx[last]
				_vy[i] = _vy[last]
				_age[i] = _age[last]
				_half[i] = _half[last]
				_base_alpha[i] = _base_alpha[last]
				_col[i] = _col[last]
			_count = last
		else:
			_age[i] = a
			var vy := _vy[i] + _GRAVITY * delta
			_vy[i] = vy
			_px[i] += _vx[i] * delta
			_py[i] += vy * delta
		i -= 1
	_accum += delta
	if _accum >= _REDRAW_INTERVAL or _count == 0:
		_accum = 0.0
		queue_redraw()
		if _count == 0:
			set_process(false)


func _draw() -> void:
	var n := _count
	if n <= 0:
		return
	var vcount := n * 4
	var icount := n * 6
	var inv_life := 1.0 / _LIFETIME
	for i in n:
		var x := _px[i]
		var y := _py[i]
		var h := _half[i]
		var u := _age[i] * inv_life
		var c := _col[i]
		if u > 0.45:
			c.a = _base_alpha[i] * clampf((1.0 - u) / 0.55, 0.0, 1.0)
		var vb := i * 4
		_pts[vb] = Vector2(x - h, y - h)
		_pts[vb + 1] = Vector2(x + h, y - h)
		_pts[vb + 2] = Vector2(x + h, y + h)
		_pts[vb + 3] = Vector2(x - h, y + h)
		_cols[vb] = c
		_cols[vb + 1] = c
		_cols[vb + 2] = c
		_cols[vb + 3] = c
	RenderingServer.canvas_item_add_triangle_array(
		get_canvas_item(),
		_idx.slice(0, icount),
		_pts.slice(0, vcount),
		_cols.slice(0, vcount),
	)

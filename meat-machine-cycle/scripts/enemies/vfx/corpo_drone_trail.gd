extends Node2D

const MAX_POINTS: int = 12
const TRAIL_COLOR: Color = Color(0.6, 0.8, 1.0, 0.35)
const SAMPLE_DIST_SQ: float = 16.0
const WRAP_JUMP_DIST_SQ: float = 256.0 * 256.0

static var _shared_gradient: Gradient = null

var _line: Line2D
var _last_pos: Vector2 = Vector2.INF
var _trail_gradient: Gradient
var _parent_node: Node2D = null
var _parent_enemy: EnemyBase = null
var _phase: int = 0


func _ready() -> void:
	add_to_group(&"wrap_shift_listener")
	var p := get_parent()
	if p is Node2D:
		_parent_node = p as Node2D
	if p is EnemyBase:
		_parent_enemy = p as EnemyBase
	_phase = get_instance_id() & 1
	_line = Line2D.new()
	_line.top_level = true
	_line.width = 3.0
	_line.default_color = TRAIL_COLOR
	_line.z_index = -1
	add_child(_line)
	if _shared_gradient == null:
		var grad := Gradient.new()
		grad.colors = [Color(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b, 0.0), TRAIL_COLOR]
		grad.offsets = [0.0, 1.0]
		_shared_gradient = grad
	_trail_gradient = _shared_gradient
	_line.gradient = _trail_gradient


func on_wrap_world_shift(offset: Vector2) -> void:
	if _last_pos != Vector2.INF:
		_last_pos += offset
	if is_instance_valid(_line) and _line.get_point_count() > 0:
		var pts := _line.points
		for i in pts.size():
			pts[i] += offset
		_line.points = pts


func on_world_shifted(offset: Vector2) -> void:
	on_wrap_world_shift(offset)


func _physics_process(_delta: float) -> void:
	if _parent_node == null or not is_instance_valid(_parent_node):
		set_physics_process(false)
		return
	if _last_pos != Vector2.INF and (int(Engine.get_physics_frames()) & 1) != _phase:
		return
	if SettingsManager and SettingsManager.vfx_disabled():
		if _line.visible:
			_line.clear_points()
			_line.visible = false
		_last_pos = Vector2.INF
		return
	if _parent_enemy != null and not _parent_enemy.is_on_screen_cached():
		if _line.visible:
			_line.clear_points()
			_line.visible = false
		_last_pos = Vector2.INF
		return
	if not _line.visible:
		_line.visible = true
	_line.modulate.a = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var pos: Vector2 = _parent_node.global_position
	var dsq := pos.distance_squared_to(_last_pos)
	if dsq < SAMPLE_DIST_SQ:
		return
	if _last_pos != Vector2.INF and dsq > WRAP_JUMP_DIST_SQ:
		_line.clear_points()
	_last_pos = pos
	_line.add_point(pos)
	if _line.get_point_count() > MAX_POINTS:
		_line.remove_point(0)

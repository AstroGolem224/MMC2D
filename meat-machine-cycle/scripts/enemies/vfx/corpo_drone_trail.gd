extends Node2D

const MAX_POINTS: int = 12
const TRAIL_COLOR: Color = Color(0.6, 0.8, 1.0, 0.35)
const SAMPLE_DIST_SQ: float = 16.0

var _line: Line2D
var _last_pos: Vector2 = Vector2.INF
var _trail_gradient: Gradient


func _ready() -> void:
	add_to_group(&"wrap_shift_listener")
	_line = Line2D.new()
	_line.top_level = true
	_line.width = 3.0
	_line.default_color = TRAIL_COLOR
	_line.z_index = -1
	add_child(_line)
	_trail_gradient = Gradient.new()
	_trail_gradient.colors = [Color(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b, 0.0), TRAIL_COLOR]
	_trail_gradient.offsets = [0.0, 1.0]
	_line.gradient = _trail_gradient


func on_world_shifted(offset: Vector2) -> void:
	if _last_pos != Vector2.INF:
		_last_pos += offset
	if is_instance_valid(_line):
		var pts := _line.points
		for i in pts.size():
			pts[i] += offset
		_line.points = pts


func _physics_process(_delta: float) -> void:
	var parent := get_parent()
	if not parent or not parent is Node2D:
		return
	var pos: Vector2 = (parent as Node2D).global_position
	if pos.distance_squared_to(_last_pos) < SAMPLE_DIST_SQ:
		return
	_last_pos = pos
	_line.add_point(pos)
	if _line.get_point_count() > MAX_POINTS:
		_line.remove_point(0)

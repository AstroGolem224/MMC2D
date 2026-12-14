extends Control

@export var main_color: Color = Color("#FF1ACB")
@export var sub_color:  Color = Color("#00EAF2")
@export var dark_color: Color = Color("#101018")

@export var line_width:      float = 2.0
@export var thin_line_width: float = 1.0

@export var title_gap:      float = 410.0
@export var ornament_width: float = 420.0
@export var base_y:         float = 44.0

@export var show_center_underline: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var cx := size.x * 0.5

	var left_inner  := cx - title_gap * 0.5
	var left_outer  := left_inner - ornament_width
	var right_inner := cx + title_gap * 0.5
	var right_outer := right_inner + ornament_width

	_draw_left_side(left_outer, left_inner, base_y)
	_draw_right_side(right_inner, right_outer, base_y)

	# Verbindungslinien zwischen linker und rechter Seite
	draw_line(
		Vector2(left_inner - 40, base_y + 18),
		Vector2(right_inner + 40, base_y + 18),
		main_color, line_width, false)
	draw_line(
		Vector2(left_inner - 55, base_y + 24),
		Vector2(right_inner + 55, base_y + 24),
		sub_color, thin_line_width, false)

	if show_center_underline:
		_draw_center_underlines(cx, base_y)


func _draw_left_side(outer_x: float, inner_x: float, y: float) -> void:
	var points := PackedVector2Array([
		Vector2(outer_x,         y - 6),
		Vector2(outer_x + 42,    y - 6),
		Vector2(outer_x + 56,    y + 6),
		Vector2(outer_x + 280,   y + 6),
		Vector2(outer_x + 294,   y + 18),
		Vector2(inner_x - 40,    y + 18),
	])
	draw_polyline(points, main_color, line_width, false)

	draw_line(
		Vector2(outer_x + 290, y + 24),
		Vector2(inner_x - 55,  y + 24),
		sub_color, thin_line_width, false)

	_draw_pixel_dots(Vector2(outer_x + 75,  y - 12), 8, main_color)
	_draw_pixel_dots(Vector2(outer_x + 120, y + 14), 6, sub_color)

	draw_rect(Rect2(Vector2(outer_x + 25,  y - 1),  Vector2(18, 2)), sub_color)


func _draw_right_side(inner_x: float, outer_x: float, y: float) -> void:
	var points := PackedVector2Array([
		Vector2(inner_x + 40,  y + 18),
		Vector2(outer_x - 294, y + 18),
		Vector2(outer_x - 280, y + 6),
		Vector2(outer_x - 56,  y + 6),
		Vector2(outer_x - 42,  y - 6),
		Vector2(outer_x,       y - 6),
	])
	draw_polyline(points, main_color, line_width, false)

	draw_line(
		Vector2(inner_x + 55,  y + 24),
		Vector2(outer_x - 290, y + 24),
		sub_color, thin_line_width, false)

	_draw_pixel_dots(Vector2(outer_x - 145, y - 12), 8, main_color)
	_draw_pixel_dots(Vector2(outer_x - 165, y + 14), 6, sub_color)

	draw_rect(Rect2(Vector2(outer_x - 43, y - 1),  Vector2(18, 2)), sub_color)


func _draw_center_underlines(cx: float, y: float) -> void:
	var underline_y   := y + 30.0
	var left_start    := cx - title_gap * 0.45
	var left_end      := cx - title_gap * 0.22
	var right_start   := cx + title_gap * 0.22
	var right_end     := cx + title_gap * 0.45

	draw_line(Vector2(left_start,  underline_y), Vector2(left_end,   underline_y), sub_color, thin_line_width, false)
	draw_line(Vector2(right_start, underline_y), Vector2(right_end,  underline_y), sub_color, thin_line_width, false)

	draw_rect(Rect2(Vector2(left_end + 8,       underline_y - 1), Vector2(12, 2)), main_color)
	draw_rect(Rect2(Vector2(right_start - 20,   underline_y - 1), Vector2(12, 2)), main_color)


func _draw_pixel_dots(start: Vector2, count: int, color: Color) -> void:
	for i in range(count):
		draw_rect(Rect2(Vector2(start.x + float(i * 7), start.y), Vector2(3, 2)), color)

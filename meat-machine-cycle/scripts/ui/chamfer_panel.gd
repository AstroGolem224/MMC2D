## Container mit abgeschrägten Ecken (Cyberpunk-Stil).
## Zeichnet Hintergrund + Rahmen als 8-Punkt-Polygon per _draw().
## Genau ein Kind wird mit content_margin* befüllt (wie PanelContainer).
class_name ChamferPanel
extends Container

var bg_color:     Color = Color(0.01, 0.02, 0.04, 0.95)
var border_color: Color = Color(0.0, 0.9, 0.9, 1.0)
var border_width: float = 2.0
var chamfer:      float = 10.0

var content_margin_left:   float = 16.0
var content_margin_right:  float = 16.0
var content_margin_top:    float = 14.0
var content_margin_bottom: float = 14.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_SORT_CHILDREN:
		var inner := Rect2(
			Vector2(content_margin_left, content_margin_top),
			size - Vector2(content_margin_left + content_margin_right,
						   content_margin_top  + content_margin_bottom)
		)
		for child: Node in get_children():
			if child is Control:
				fit_child_in_rect(child as Control, inner)
	elif what == NOTIFICATION_RESIZED:
		queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var c := chamfer
	var pts := PackedVector2Array([
		Vector2(c,     0    ), Vector2(w - c, 0    ),
		Vector2(w,     c    ), Vector2(w,     h - c),
		Vector2(w - c, h    ), Vector2(c,     h    ),
		Vector2(0,     h - c), Vector2(0,     c    ),
	])
	draw_colored_polygon(pts, bg_color)
	for i: int in pts.size():
		draw_line(pts[i], pts[(i + 1) % pts.size()], border_color, border_width, true)


func _get_minimum_size() -> Vector2:
	var child_min := Vector2.ZERO
	for child: Node in get_children():
		if child is Control and (child as Control).visible:
			child_min = child_min.max((child as Control).get_combined_minimum_size())
	return child_min + Vector2(
		content_margin_left + content_margin_right,
		content_margin_top  + content_margin_bottom
	)

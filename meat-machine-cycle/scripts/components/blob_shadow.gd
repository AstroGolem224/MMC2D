class_name BlobShadow
extends Node2D

var radius_x: float = 14.0
var radius_y: float = 5.6
var shadow_color: Color = Color(0.0, 0.0, 0.0, 0.45)

var _cached_pts: PackedVector2Array
var _cached_rx: float = -1.0
var _cached_ry: float = -1.0

func _draw() -> void:
	if _cached_rx != radius_x or _cached_ry != radius_y:
		_cached_rx = radius_x
		_cached_ry = radius_y
		_cached_pts = PackedVector2Array()
		const STEPS := 20
		for i in range(STEPS):
			var a := float(i) / float(STEPS) * TAU
			_cached_pts.append(Vector2(cos(a) * radius_x, sin(a) * radius_y))
	draw_colored_polygon(_cached_pts, shadow_color)

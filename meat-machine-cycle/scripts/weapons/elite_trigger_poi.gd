class_name EliteTriggerPoi
extends "res://scripts/weapons/quest_poi.gd"
## Only signals completion. The arena spawner owns enemy creation and rewards.

const ORANGE := Color("f2a544")


func _init() -> void:
	quest_type = Type.ELITE_TRIGGER
	radius = 32.0


func _ready() -> void:
	z_as_relative = false
	z_index = 1
	super._ready()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_anim_t * 3.5)
	draw_circle(Vector2.ZERO, 33.0 + pulse * 5.0, Color(ORANGE, 0.12 + pulse * 0.09))
	draw_arc(Vector2.ZERO, 29.0 + pulse * 3.0, 0.0, TAU, 48, Color(ORANGE, 0.65 + pulse * 0.35), 2.2, true)
	draw_rect(Rect2(-19, 9, 38, 12), Color("1c232a"))
	draw_rect(Rect2(-14, 5, 28, 10), Color("566067"))
	draw_rect(Rect2(-6, -16, 12, 26), Color("323d42"))
	var triangle := PackedVector2Array([Vector2(0, -30), Vector2(-19, 3), Vector2(19, 3)])
	draw_colored_polygon(triangle, Color("171e25"))
	var alert_col := ORANGE.lerp(Color.WHITE, pulse * 0.25)
	draw_polyline(PackedVector2Array([triangle[0], triangle[1], triangle[2], triangle[0]]), alert_col, 3.0, true)
	draw_line(Vector2(0, -19), Vector2(0, -8), alert_col, 4.0)
	draw_circle(Vector2(0, -3), 2.2, alert_col)

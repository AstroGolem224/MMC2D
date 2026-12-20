class_name ChestPoi
extends "res://scripts/weapons/quest_poi.gd"

const GREEN := Color("77df82")


func _init() -> void:
	quest_type = Type.CHEST
	radius = 30.0


func _ready() -> void:
	z_as_relative = false
	z_index = 1
	super._ready()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_anim_t * 2.5)
	draw_circle(Vector2(0, 12), 31.0, Color(0, 0, 0, 0.3))
	draw_arc(Vector2.ZERO, 32.0 + pulse * 5.0, 0.0, TAU, 36, Color(GREEN, 0.30 + pulse * 0.35), 2.0, true)
	draw_rect(Rect2(-27, -20, 54, 43), Color("111c21"))
	draw_rect(Rect2(-24, -17, 48, 36), Color("43555a"))
	draw_rect(Rect2(-24, -17, 48, 36), GREEN.lerp(Color.WHITE, pulse * 0.25), false, 2.0)
	draw_rect(Rect2(-21, -14, 42, 12), Color("607477"))
	draw_line(Vector2(-23, 1), Vector2(23, 1), Color("1c282c"), 4.0)
	draw_rect(Rect2(-8, -3, 16, 9), Color("182b21"))
	draw_rect(Rect2(-5, -1, 10, 4), GREEN.lerp(Color.WHITE, pulse * 0.5))
	for x in [-18, 18]:
		draw_line(Vector2(x, -17), Vector2(x, 19), Color("253538"), 3.0)

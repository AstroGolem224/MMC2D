class_name OverclockShrinePoi
extends "res://scripts/weapons/quest_poi.gd"
## Optional MapQuest terminal: touch to trigger a 12s Overclock buff (+30% atk speed,
## +25% move speed, +25% XP) plus a bonus coin/XP drip.

const ACCENT := Color("e058ff")
const CYAN := Color("58dfeb")
const INK := Color("140f20")
const BODY := Color("2d2240")


func _init() -> void:
	quest_type = Type.OVERCLOCK_SHRINE
	radius = 32.0


func _ready() -> void:
	z_as_relative = false
	z_index = 1
	super._ready()


func _draw() -> void:
	var pulse := 0.5 + 0.5 * sin(_anim_t * 3.0)
	var halo_r := 34.0 + pulse * 6.0
	draw_circle(Vector2(0, 10), 28.0, Color(0, 0, 0, 0.30))
	draw_circle(Vector2.ZERO, halo_r, Color(ACCENT, 0.12 + pulse * 0.08))
	draw_arc(Vector2.ZERO, 31.0 + pulse * 3.0, 0.0, TAU, 40, Color(CYAN, 0.45 + pulse * 0.35), 2.2, true)
	draw_arc(Vector2.ZERO, 24.0, _anim_t, _anim_t + PI * 1.35, 24, Color(ACCENT, 0.85), 2.5, true)
	# Terminal plinth
	draw_rect(Rect2(-18, 8, 36, 12), INK)
	draw_rect(Rect2(-14, 4, 28, 10), BODY)
	draw_rect(Rect2(-14, 4, 28, 10), ACCENT, false, 1.5)
	# Glowing diamond core
	var lift := pulse * 3.0
	var core := PackedVector2Array([
		Vector2(0, -24 - lift),
		Vector2(14, -10 - lift),
		Vector2(0, 4 - lift),
		Vector2(-14, -10 - lift),
	])
	draw_colored_polygon(core, INK)
	var inner := PackedVector2Array([
		Vector2(0, -20 - lift),
		Vector2(10, -10 - lift),
		Vector2(0, 0 - lift),
		Vector2(-10, -10 - lift),
	])
	draw_colored_polygon(inner, ACCENT.lerp(CYAN, pulse * 0.6))
	draw_circle(Vector2(0, -10 - lift), 3.5, Color(1.0, 1.0, 1.0, 0.9))

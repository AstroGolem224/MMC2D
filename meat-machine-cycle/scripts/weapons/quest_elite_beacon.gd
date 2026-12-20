class_name QuestEliteBeacon
extends Node2D
## Lightweight procedural visual marker for Map-Quest Bounty Elites.
## Draws a pulsing amber ground ring + overhead chevron with zero textures,
## zero shaders, and a 15 Hz redraw cap (respects reduced_motion).

const COLOR_AMBER := Color("f2a544")
const COLOR_GOLD := Color("ffe066")
const COLOR_INK := Color(0.03, 0.05, 0.08)
const RING_RADIUS: float = 20.0
const CHEVRON_Y: float = -34.0
const REDRAW_INTERVAL: float = 1.0 / 15.0

var _anim_t: float = 0.0
var _redraw_acc: float = 0.0
var _chev_tri: PackedVector2Array = PackedVector2Array()


func _init() -> void:
	name = "QuestEliteBeacon"
	_chev_tri.resize(3)


func _ready() -> void:
	z_index = -1
	show_behind_parent = true
	queue_redraw()


func _process(delta: float) -> void:
	if SettingsManager != null and SettingsManager.get_reduced_motion():
		return
	_anim_t = fmod(_anim_t + delta * 3.5, TAU)
	_redraw_acc += delta
	if _redraw_acc >= REDRAW_INTERVAL:
		_redraw_acc = 0.0
		queue_redraw()


func _draw() -> void:
	var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
	var pulse := 0.5 if reduced else (0.5 + 0.5 * sin(_anim_t))
	var r := RING_RADIUS + (0.0 if reduced else pulse * 3.0)
	draw_circle(Vector2(0.0, 6.0), r, Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, 0.14 + pulse * 0.08))
	draw_arc(Vector2(0.0, 6.0), r, 0.0, TAU, 24, Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, 0.85), 4.5, true)
	draw_arc(Vector2(0.0, 6.0), r, 0.0, TAU, 24, Color(COLOR_AMBER.r, COLOR_AMBER.g, COLOR_AMBER.b, 0.72 + pulse * 0.28), 2.0, true)

	var bob := 0.0 if reduced else sin(_anim_t) * 2.5
	var cy := CHEVRON_Y + bob
	_chev_tri[0] = Vector2(0.0, cy + 7.0)
	_chev_tri[1] = Vector2(-6.0, cy - 3.0)
	_chev_tri[2] = Vector2(6.0, cy - 3.0)
	draw_colored_polygon(_chev_tri, Color(COLOR_INK.r, COLOR_INK.g, COLOR_INK.b, 0.90))
	_chev_tri[0] = Vector2(0.0, cy + 5.0)
	_chev_tri[1] = Vector2(-4.2, cy - 1.8)
	_chev_tri[2] = Vector2(4.2, cy - 1.8)
	draw_colored_polygon(_chev_tri, COLOR_GOLD.lerp(COLOR_AMBER, 1.0 - pulse))

class_name LevelUpRing
extends Node2D
## Procedural expanding double shockwave ring + "LVL X" burst spawned at player position on level-up.
## Zero textures, zero shaders, reduced_motion-safe, auto-frees after DURATION seconds.

const DURATION: float = 0.58
const START_RADIUS: float = 18.0
const END_RADIUS: float = 118.0
const OUTER_COLOR := Color("27e5ff")
const INNER_COLOR := Color("ffe066")
const _FONT := preload("res://assets/fonts/orbitron_bold.woff2")

var _level_text: String = ""
var _elapsed: float = 0.0
var _reduced: bool = false
var _outer_color: Color = OUTER_COLOR
var _inner_color: Color = INNER_COLOR
var _end_radius: float = END_RADIUS


static func spawn_on(target: Node2D, level: int) -> LevelUpRing:
	return spawn_burst(target, "LVL %d" % level, OUTER_COLOR, INNER_COLOR, END_RADIUS)


static func spawn_burst(target: Node2D, label_text: String, outer_col: Color, inner_col: Color, end_radius: float = END_RADIUS) -> LevelUpRing:
	if not is_instance_valid(target) or not target.is_inside_tree():
		return null
	var ring := LevelUpRing.new()
	ring.name = "LevelUpRing"
	ring.process_mode = Node.PROCESS_MODE_ALWAYS
	ring.z_index = 40
	ring.global_position = target.global_position
	ring._level_text = label_text
	ring._outer_color = outer_col
	ring._inner_color = inner_col
	ring._end_radius = end_radius
	ring._reduced = SettingsManager != null and SettingsManager.get_reduced_motion()
	target.add_child(ring)
	ring.position = Vector2.ZERO
	return ring


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= DURATION:
		queue_free()
		return
	queue_redraw()


func _draw() -> void:
	var t := clampf(_elapsed / DURATION, 0.0, 1.0)
	var ease_out := 1.0 - pow(1.0 - t, 3.0)
	var alpha := 1.0 - t
	if _reduced:
		draw_arc(Vector2.ZERO, minf(48.0, _end_radius * 0.4), 0.0, TAU, 36, Color(_inner_color.r, _inner_color.g, _inner_color.b, alpha * 0.65), 3.0, true)
	else:
		var r_out := lerpf(START_RADIUS, _end_radius, ease_out)
		var r_in := lerpf(START_RADIUS * 0.6, _end_radius * 0.72, ease_out)
		draw_arc(Vector2.ZERO, r_out, 0.0, TAU, 48, Color(_outer_color.r, _outer_color.g, _outer_color.b, alpha * 0.90), maxf(1.5, 5.0 * (1.0 - t)), true)
		draw_arc(Vector2.ZERO, r_in, 0.0, TAU, 40, Color(_inner_color.r, _inner_color.g, _inner_color.b, alpha * 0.75), maxf(1.0, 3.0 * (1.0 - t)), true)
	if not _level_text.is_empty():
		var rise := -28.0 if _reduced else lerpf(-24.0, -72.0, ease_out)
		var font_sz := 18
		var tw := _FONT.get_string_size(_level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz).x
		var pos := Vector2(-tw * 0.5, rise)
		draw_string_outline(_FONT, pos, _level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, 4, Color(0.02, 0.03, 0.06, alpha * 0.95))
		draw_string(_FONT, pos, _level_text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_sz, Color(_inner_color.r, _inner_color.g, _inner_color.b, alpha))

## ThrownOfficeObject — Arc-flying throwable (desk/chair/monitor) for Merger Megalith boss.
## Follows a ballistic arc, tumbles in flight, creates an AoE Hitbox impact on landing.
class_name ThrownOfficeObject
extends Node2D

enum ObjectType { DESK, CHAIR, MONITOR }

const SHADOW_COLOR := Color(0.0, 0.0, 0.0, 0.3)
const IMPACT_RADIUS: float = 64.0
const IMPACT_DURATION: float = 0.25

var _object_type: ObjectType = ObjectType.DESK
var _damage: float = 30.0
var _start_pos: Vector2 = Vector2.ZERO
var _target_pos: Vector2 = Vector2.ZERO
var _arc_height: float = 200.0
var _travel_time: float = 1.2
var _elapsed: float = 0.0
var _rotation_speed: float = 3.0
var _done: bool = false

## Shadow node drawn on floor
var _shadow: Node2D = null


func launch(from: Vector2, to: Vector2, damage: float,
		object_type: ObjectType = ObjectType.DESK, arc_height: float = 200.0) -> void:
	_start_pos = from
	_target_pos = to
	_damage = damage
	_object_type = object_type
	_arc_height = arc_height
	global_position = from
	_rotation_speed = randf_range(2.5, 5.0) * (1.0 if randf() > 0.5 else -1.0)
	add_to_group(&"wrap_shift_listener")

	# Spawn a shadow that tracks the landing position
	_shadow = _ShadowNode.new(_target_pos)
	if not EnemyBase.spawn_into_scene(get_tree(), _shadow):
		_shadow = null


func on_wrap_world_shift(shift: Vector2) -> void:
	_start_pos += shift
	_target_pos += shift


func _process(delta: float) -> void:
	if _done:
		return
	_elapsed += delta
	var t := clampf(_elapsed / _travel_time, 0.0, 1.0)

	# Lerp horizontal position
	var flat_pos := _start_pos.lerp(_target_pos, t)
	# Parabolic arc: y offset = arc_height * 4 * t * (1 - t)
	var arc_y := -_arc_height * 4.0 * t * (1.0 - t)
	global_position = flat_pos + Vector2(0.0, arc_y)

	# Scale by distance-to-ground approximation (grows as it descends)
	var scale_factor := lerpf(0.5, 1.0, t)
	scale = Vector2.ONE * scale_factor

	rotation += _rotation_speed * delta
	# SWARM-PERF-03: kein queue_redraw pro Frame — _draw ist statisch
	# (nur _object_type), Rotation/Scale laufen über das Node-Transform.

	if t >= 1.0:
		_on_impact()


func _on_impact() -> void:
	_done = true
	if is_instance_valid(_shadow):
		_shadow.queue_free()

	# Spawn impact AoE hitbox
	_spawn_impact_hitbox()

	# Quick flash then free
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.2)
	tw.tween_callback(queue_free)


func _spawn_impact_hitbox() -> void:
	var hb := Hitbox.new()
	hb.damage = _damage
	hb.knockback_force = 250.0
	hb.source_is_player = false
	var shape := CircleShape2D.new()
	shape.radius = IMPACT_RADIUS
	var col := CollisionShape2D.new()
	col.shape = shape
	hb.add_child(col)
	if not EnemyBase.spawn_into_scene(get_tree(), hb):
		return
	hb.global_position = global_position
	SFX.play("enemy_slam", -3.0)

	# Kurzlebige AoE-Hitbox: monitoring MUSS an bleiben, sonst feuert area_entered NIE
	# (Hitbox ist signal-basiert). area_entered triggert genau einmal pro Overlap → kein
	# Mehrfachschaden. Nach kurzem Fenster freigeben (deckt auch bereits ueberlappenden Spieler).
	var cleanup := get_tree().create_timer(0.15)
	cleanup.timeout.connect(hb.queue_free)

	# Draw impact shockwave ring VFX then clean up
	var vfx := _ImpactVFX.new(global_position, IMPACT_RADIUS)
	EnemyBase.spawn_into_scene(get_tree(), vfx)


func _draw() -> void:
	match _object_type:
		ObjectType.DESK:
			_draw_desk()
		ObjectType.CHAIR:
			_draw_chair()
		ObjectType.MONITOR:
			_draw_monitor()


func _draw_desk() -> void:
	# Tabletop
	draw_rect(Rect2(-22, -8, 44, 14), Color(0.55, 0.38, 0.22))
	draw_rect(Rect2(-22, -8, 44, 14), Color(0.3, 0.18, 0.08), false, 1.5)
	# Legs
	draw_rect(Rect2(-20, 6, 5, 10), Color(0.4, 0.28, 0.16))
	draw_rect(Rect2(15, 6, 5, 10), Color(0.4, 0.28, 0.16))
	# Papers
	draw_rect(Rect2(-10, -12, 8, 6), Color(0.95, 0.92, 0.88))
	draw_rect(Rect2(3, -11, 6, 5), Color(0.9, 0.88, 0.82))


func _draw_chair() -> void:
	# Seat
	draw_rect(Rect2(-12, -4, 24, 10), Color(0.2, 0.22, 0.28))
	# Back
	draw_rect(Rect2(-10, -18, 20, 15), Color(0.22, 0.24, 0.32))
	draw_rect(Rect2(-10, -18, 20, 15), Color(0.1, 0.12, 0.18), false, 1.5)
	# Wheels (stubby lines)
	draw_line(Vector2(-8, 6), Vector2(-10, 12), Color(0.15, 0.15, 0.15), 3.0)
	draw_line(Vector2(0, 6), Vector2(0, 13), Color(0.15, 0.15, 0.15), 3.0)
	draw_line(Vector2(8, 6), Vector2(10, 12), Color(0.15, 0.15, 0.15), 3.0)


func _draw_monitor() -> void:
	# Screen bezel
	draw_rect(Rect2(-16, -14, 32, 22), Color(0.15, 0.15, 0.18))
	draw_rect(Rect2(-16, -14, 32, 22), Color(0.05, 0.05, 0.08), false, 1.5)
	# Screen (broken — red tint)
	draw_rect(Rect2(-13, -11, 26, 16), Color(0.6, 0.1, 0.05))
	# Crack lines
	draw_line(Vector2(-13, -11), Vector2(5, 5), Color(1.0, 0.6, 0.0, 0.8), 1.0)
	draw_line(Vector2(5, 5), Vector2(-2, 11), Color(1.0, 0.6, 0.0, 0.8), 1.0)
	# Stand
	draw_rect(Rect2(-4, 8, 8, 5), Color(0.15, 0.15, 0.18))
	draw_rect(Rect2(-10, 13, 20, 3), Color(0.12, 0.12, 0.15))


# --- Inner helper classes ---

class _ShadowNode extends Node2D:
	var _pos: Vector2

	func _init(pos: Vector2) -> void:
		_pos = pos
		z_index = -2

	func _ready() -> void:
		global_position = _pos

	func _draw() -> void:
		# Lokal bei Vector2.ZERO zeichnen → bleibt bei Wrap-Map-Shift exakt unter dem Landepunkt.
		draw_ellipse_arc_poly(Vector2.ZERO, Vector2(28, 10), Color(0.0, 0.0, 0.0, 0.25))

	func draw_ellipse_arc_poly(center: Vector2, radii: Vector2, color: Color) -> void:
		var pts: PackedVector2Array = PackedVector2Array()
		var steps := 24
		for i in range(steps + 1):
			var a := TAU * float(i) / float(steps)
			pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
		draw_colored_polygon(pts, color)


class _ImpactVFX extends Node2D:
	var _radius: float
	var _elapsed: float = 0.0
	var _duration: float = 0.3

	func _init(pos: Vector2, radius: float) -> void:
		global_position = pos
		_radius = radius
		z_index = 1

	func _process(delta: float) -> void:
		_elapsed += delta
		queue_redraw()
		if _elapsed >= _duration:
			queue_free()

	func _draw() -> void:
		var t := _elapsed / _duration
		var r := _radius * lerpf(0.3, 1.4, t)
		var a := lerpf(0.7, 0.0, t)
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(1.0, 0.55, 0.1, a), 2.5)
		draw_arc(Vector2.ZERO, r * 0.6, 0.0, TAU, 32, Color(1.0, 0.8, 0.3, a * 0.6), 1.5)

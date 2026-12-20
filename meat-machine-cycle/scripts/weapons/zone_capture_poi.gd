class_name ZoneCapturePoi
extends "res://scripts/weapons/quest_poi.gd"

const CaptureMath = preload("res://scripts/core/zone_capture_math.gd")
const RADIUS: float = 192.0
const CYAN := Color("58dfeb")
const GOLD := Color("ffb84f")

var is_golden: bool = false
var _progress: float = 0.0
var _occupants: Array[Node] = []
var _cached_fill_poly: PackedVector2Array = PackedVector2Array()
var _cached_fill_progress: float = -1.0


func _init() -> void:
	quest_type = Type.ZONE_CAPTURE
	radius = RADIUS


func _ready() -> void:
	# Sit above WrapMapRenderer (-4096), ground AoEs (-4095) & GroundSmoke (-4093), always below characters/props.
	z_as_relative = false
	z_index = -4092
	super._ready()


func _process(delta: float) -> void:
	if not _triggered:
		_tick_beacon(delta)
	if not _can_simulate():
		return
	# Authoritative radius check keeps occupancy exact even across WrapWorldController window shifts.
	_occupants.clear()
	for live in _live_players_in_radius(0.0):
		_occupants.append(live)
	var next := CaptureMath.advance(_progress, delta, not _occupants.is_empty())
	# Exact float comparison (NOT is_equal_approx): CMP_EPSILON (1e-5) previously trapped
	# _progress in (0.99999, 1.0) at high FPS / freeze_frame so _complete() never fired.
	if next != _progress:
		set_visual_progress(next)
		if EventBus:
			EventBus.quest_poi_progress.emit(self, _progress)
	if _progress >= 1.0:
		_complete()


func _on_body_entered(body: Node) -> void:
	if not _can_simulate():
		return
	var player := _live_player(body)
	if player != null and not _occupants.has(player):
		_occupants.append(player)


func _on_body_exited(body: Node) -> void:
	if not is_instance_valid(body):
		return
	_occupants.erase(body)


func set_visual_progress(value: float) -> void:
	_progress = clampf(value, 0.0, 1.0)
	queue_redraw()


func _fill_polygon() -> PackedVector2Array:
	if _progress == _cached_fill_progress:
		return _cached_fill_poly
	_cached_fill_progress = _progress
	_cached_fill_poly.clear()
	if _progress <= 0.0:
		return _cached_fill_poly
	if _progress >= 1.0:
		for index in 96:
			_cached_fill_poly.append(Vector2.from_angle(-PI / 2.0 + TAU * index / 96.0) * RADIUS)
	else:
		_cached_fill_poly.append(Vector2.ZERO)
		var steps := maxi(2, ceili(96 * _progress))
		for index in range(steps + 1):
			_cached_fill_poly.append(Vector2.from_angle(-PI / 2.0 + TAU * _progress * index / steps) * RADIUS)
	return _cached_fill_poly


func _draw() -> void:
	var tone := GOLD if is_golden else CYAN
	var pulse := 0.5 + 0.5 * sin(_anim_t * 2.0)
	draw_circle(Vector2.ZERO, RADIUS, Color(tone, 0.11 + pulse * 0.04))
	var fill := _fill_polygon()
	if not fill.is_empty():
		draw_colored_polygon(fill, Color(tone, 0.48))
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 96, Color(0.01, 0.05, 0.07, 0.95), 8.0, true)
	draw_arc(Vector2.ZERO, RADIUS, 0.0, TAU, 96, Color(tone, 0.68 + pulse * 0.28), 2.5, true)
	if _progress > 0.01 and _progress < 1.0:
		draw_arc(Vector2.ZERO, RADIUS - 6.0, -PI / 2.0, -PI / 2.0 + TAU * _progress, maxi(8, ceili(64 * _progress)), Color.WHITE, 3.0, true)
	for index in 4:
		var direction := Vector2.from_angle(index * PI / 2.0)
		draw_line(direction * (RADIUS - 11.0), direction * (RADIUS + 5.0), tone, 3.0, true)

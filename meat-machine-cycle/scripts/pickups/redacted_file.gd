## Redacted File Pickup — Carmen's Akte X-7 Crit-Kill-Drop.
## Gewährt Scrap beim Einsammeln. Unterstützt Magnet-System.
## Visual: Dunkles Dokument mit geschwärzten Zeilen (corporate espionage thema).

class_name RedactedFile
extends Area2D

const SCRAP_VALUE: int = 5
const VISUAL_SIZE: float = 8.0
const MAGNET_SPEED: float = 400.0
const COLLECT_DISTANCE: float = 20.0

var _being_magnetized: bool = false
var _being_collected: bool = false
var _target: Node2D = null
var _spawn_tween: Tween = null


func _ready() -> void:
	collision_layer = 1 << 7  # Layer 8: Pickup layer (shared with all pickups for magnet detection)
	collision_mask = 2
	add_to_group("pickup")
	add_to_group("redacted_file")

	_create_visual()
	_create_collision()
	body_entered.connect(_on_body_entered)

	position += Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))
	set_physics_process(false)
	_spawn_tween = create_tween()
	_spawn_tween.tween_property(self, "scale", Vector2.ONE, 0.2).from(Vector2(0.3, 0.3)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


func _is_live_player(node: Node) -> bool:
	if not is_instance_valid(node) or not node.is_in_group("player"):
		return false
	var hc: Variant = node.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return false
	return true


func _physics_process(delta: float) -> void:
	if _being_collected or not _being_magnetized:
		set_physics_process(false)
		return
	if not _is_live_player(_target):
		_target = null
		_being_magnetized = false
		set_physics_process(false)
		return
	var diff := _target.global_position - global_position
	if not is_finite(diff.x) or not is_finite(diff.y):
		return
	var dist_sq := diff.length_squared()
	if dist_sq <= COLLECT_DISTANCE * COLLECT_DISTANCE:
		_collect()
		return
	var dist := sqrt(dist_sq)
	var speed := MAGNET_SPEED * (1.0 + 100.0 / maxf(dist, 10.0))
	var step := minf(dist, maxf(0.0, speed * delta))
	global_position += (diff / dist) * step
	if dist - step <= COLLECT_DISTANCE:
		_collect()


func start_magnetize(player: Node2D) -> void:
	if _being_collected or not _is_live_player(player):
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	if _being_magnetized and _is_live_player(_target):
		return
	_being_magnetized = true
	_target = player
	set_physics_process(true)


func _create_visual() -> void:
	queue_redraw()


func _draw() -> void:
	var s := VISUAL_SIZE
	# Dokument-Koerper (dunkelrot)
	draw_rect(Rect2(-s, -s * 1.3, s * 2.0, s * 2.6), Color(0.65, 0.05, 0.05))
	# Umgeknickte Ecke oben-rechts
	draw_colored_polygon(PackedVector2Array([
		Vector2(s * 0.5, -s * 1.3),
		Vector2(s, -s * 0.75),
		Vector2(s, -s * 1.3),
	]), Color(0.42, 0.03, 0.03))
	# Geschwärzte Zeilen
	draw_rect(Rect2(-s * 0.75, -s * 0.65, s * 1.5, s * 0.22), Color(0.0, 0.0, 0.0, 0.88))
	draw_rect(Rect2(-s * 0.75, -s * 0.25, s * 1.5, s * 0.22), Color(0.0, 0.0, 0.0, 0.88))
	draw_rect(Rect2(-s * 0.75, s * 0.15, s * 1.1, s * 0.22), Color(0.0, 0.0, 0.0, 0.88))
	# Roter STAMP-Schimmer
	draw_rect(Rect2(-s * 0.6, s * 0.5, s * 1.2, s * 0.5), Color(0.95, 0.1, 0.1, 0.28))


func _create_collision() -> void:
	var shape := CircleShape2D.new()
	shape.radius = VISUAL_SIZE + 6.0
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)


func _on_body_entered(body: Node2D) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if _is_live_player(body):
		_target = body
		_collect()


func _collect() -> void:
	if _being_collected:
		return
	if CoopManager and not CoopManager.should_simulate():
		return
	_being_collected = true
	set_physics_process(false)
	if _spawn_tween and _spawn_tween.is_valid():
		_spawn_tween.kill()
	if EventBus:
		var prev_ep := EventBus.active_event_player
		EventBus.active_event_player = _target if _is_live_player(_target) else null
		EventBus.scrap_gained.emit(SCRAP_VALUE)
		EventBus.active_event_player = prev_ep
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.12)
	tween.tween_callback(queue_free)
	set_deferred("monitoring", false)

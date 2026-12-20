class_name QuestPoi
extends Area2D
## Shared authority, wrap-around contact checks and single-completion lifecycle for MMC2D MapQuests.

enum Type { ZONE_CAPTURE, CHEST, ELITE_TRIGGER, OVERCLOCK_SHRINE }

var visual_only: bool = false
var quest_type: int = Type.ZONE_CAPTURE
var radius: float = 28.0
var _triggered: bool = false
var _anim_t: float = 0.0
var _redraw_acc: float = 0.0
const _REDRAW_INTERVAL: float = 0.05


func _ready() -> void:
	add_to_group("quest_poi")
	collision_layer = 0
	collision_mask = 2 if _can_simulate() else 0
	monitoring = _can_simulate()
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = radius
	var collision := CollisionShape2D.new()
	collision.name = "CollisionShape2D"
	collision.shape = shape
	add_child(collision)
	body_entered.connect(_on_native_body_entered)
	body_exited.connect(_on_native_body_exited)
	queue_redraw()


func _can_simulate() -> bool:
	return not visual_only and not _triggered and (CoopManager == null or CoopManager.should_simulate())


func _live_player(body: Variant) -> Node2D:
	if not is_instance_valid(body) or not (body is Node2D):
		return null
	var b := body as Node2D
	if not b.is_inside_tree() or b.is_queued_for_deletion() or not b.is_in_group("player"):
		return null
	var health: Variant = b.get("health_component")
	if not is_instance_valid(health):
		health = b.get_node_or_null("HealthComponent")
	if is_instance_valid(health) and bool(health.get("is_dead")):
		return null
	return b


func _dist_sq_to(origin: Vector2, target_pos: Vector2) -> float:
	if WrapMapData.active_map_data != null:
		return WrapMapData.active_map_data.shortest_delta(origin, target_pos).length_squared()
	return target_pos.distance_squared_to(origin)


func _live_players_in_radius(extra_margin: float = 12.0) -> Array[Node2D]:
	var found: Array[Node2D] = []
	var max_dist_sq := (radius + extra_margin) * (radius + extra_margin)
	var origin := global_position
	var players: Array = PlayerQueryCache.get_players() if PlayerQueryCache else (get_tree().get_nodes_in_group("player") if get_tree() else [])
	for p: Variant in players:
		var live := _live_player(p)
		if live and _dist_sq_to(origin, live.global_position) <= max_dist_sq:
			found.append(live)
	return found


func _tick_beacon(delta: float) -> void:
	if SettingsManager and SettingsManager.get_reduced_motion():
		return
	_anim_t = fmod(_anim_t + delta, TAU)
	_redraw_acc += delta
	if _redraw_acc >= _REDRAW_INTERVAL:
		_redraw_acc = 0.0
		queue_redraw()


func _process(delta: float) -> void:
	if not _triggered:
		_tick_beacon(delta)
	if not _can_simulate():
		return
	# Direct distance safety check handles wrap-window teleports, Co-op tiled wrap copies, and spawns right beside the player.
	var max_dist_sq := (radius + 10.0) * (radius + 10.0)
	var origin := global_position
	var players: Array = PlayerQueryCache.get_players() if PlayerQueryCache else (get_tree().get_nodes_in_group("player") if get_tree() else [])
	for p: Variant in players:
		var live := _live_player(p)
		if live and _dist_sq_to(origin, live.global_position) <= max_dist_sq:
			_on_body_entered(live)
			if _triggered:
				break


func _on_body_entered(body: Node) -> void:
	if _can_simulate() and _live_player(body) != null:
		_complete()


func _on_body_exited(_body: Node) -> void:
	pass


func _on_native_body_entered(body: Node) -> void:
	_dispatch_native_contact.call_deferred(body.get_instance_id(), true)


func _on_native_body_exited(body: Node) -> void:
	_dispatch_native_contact.call_deferred(body.get_instance_id(), false)


func _dispatch_native_contact(instance_id: int, entered: bool) -> void:
	# Replacement POIs and rewards may create physics objects. Deliver contact
	# outside query flushing, preserving enter/exit order and skipping freed bodies.
	var body := instance_from_id(instance_id) as Node
	if not is_instance_valid(body):
		return
	if entered:
		_on_body_entered(body)
	else:
		_on_body_exited(body)


func _burst_color() -> Color:
	match quest_type:
		Type.CHEST:
			return Color("77df82")
		Type.ELITE_TRIGGER:
			return Color("f2a544")
		Type.OVERCLOCK_SHRINE:
			return Color("e058ff")
		_:
			return Color("ffb84f") if get("is_golden") == true else Color("58dfeb")


func _spawn_completion_burst(color: Color, max_radius: float = 96.0) -> void:
	if not is_inside_tree():
		return
	if SettingsManager and (SettingsManager.vfx_disabled() or SettingsManager.get_reduced_motion()):
		return
	var ring := Line2D.new()
	ring.closed = true
	ring.width = 4.0
	ring.default_color = color
	ring.z_as_relative = false
	ring.z_index = 4088
	var pts := PackedVector2Array()
	for i in 28:
		pts.append(Vector2.from_angle(TAU * float(i) / 28.0) * max_radius)
	ring.points = pts
	ring.global_position = global_position
	ring.scale = Vector2(0.18, 0.18)
	if not SceneHelper.spawn_into_scene(get_tree(), ring):
		return
	var tw := ring.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector2.ONE, 0.34).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_EXPO)
	tw.tween_property(ring, "modulate:a", 0.0, 0.38)
	tw.chain().tween_callback(ring.queue_free)


func _complete() -> void:
	if not _can_simulate():
		return
	_triggered = true
	_spawn_completion_burst(_burst_color(), maxf(96.0, radius * 1.15))
	hide()
	# Contact signals run while the physics server is flushing queries.
	set_deferred("monitoring", false)
	if EventBus:
		EventBus.quest_poi_completed.emit(self, quest_type)
	queue_free()

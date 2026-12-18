class_name QuestPoi
extends Area2D
## Shared authority, wrap-around contact checks and single-completion lifecycle for MMC2D MapQuests.

enum Type { ZONE_CAPTURE, CHEST, ELITE_TRIGGER }

var visual_only: bool = false
var quest_type: int = Type.ZONE_CAPTURE
var radius: float = 28.0
var _triggered: bool = false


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


func _process(_delta: float) -> void:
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


func _complete() -> void:
	if not _can_simulate():
		return
	_triggered = true
	hide()
	# Contact signals run while the physics server is flushing queries.
	set_deferred("monitoring", false)
	if EventBus:
		EventBus.quest_poi_completed.emit(self, quest_type)
	queue_free()

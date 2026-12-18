## Magnet Pickup — portiert aus 3D MMC (Playtest 2026-09-09), seltener Drop von Gegnern (1%, halbiert von 2%).
## Beim Aufsammeln werden ALLE aktuell in der Arena liegenden Pickups (XP-Kristalle,
## Meatcoins, HP-Flaschen, Redacted Files, weitere Magnete) zum einsammelnden Spieler gezogen —
## nutzt dafuer exakt denselben start_magnetize(player)-Weg wie MagnetArea.
## Auf Wrap-Maps liegen alle Pickups durch WrapWorldController bereits im kuerzesten Fenster
## um den Spieler und fliegen direkt auf kuerzestem Weg heran.
## Koop: Pickups sind host-autoritativ — Pull-Effekt laeuft nur auf dem Host/SP.

class_name MagnetPickup
extends Area2D

const _TEX := preload("res://assets/pickups/magnet_pickup.png")

const DROP_CHANCE: float = 0.01
const TARGET_SIZE: float = 28.0
const COLLISION_RADIUS: float = 16.0
const MAGNET_SPEED: float = 400.0
const COLLECT_DISTANCE: float = 20.0

var _being_magnetized: bool = false
var _being_collected: bool = false
var _target: Node2D = null
var _sprite: Sprite2D = null
var _glow_tween: Tween = null
var _spawn_tween: Tween = null


func get_display_name() -> String:
	return "Magnet"


func _ready() -> void:
	collision_layer = 1 << 7  # Layer 8: Pickup layer (geteilt mit allen Pickups)
	collision_mask = 2        # Player layer
	add_to_group("pickup")
	add_to_group("magnet_pickup")
	z_as_relative = false
	set_notify_transform(true)

	_create_visual()
	_create_collision()
	body_entered.connect(_on_body_entered)

	position += Vector2(randf_range(-20.0, 20.0), randf_range(-20.0, 20.0))

	_spawn_tween = create_tween()
	_spawn_tween.tween_property(self, "scale", Vector2.ONE, 0.25).from(Vector2(0.2, 0.2)).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if not SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.connect(_on_reduced_motion_changed)
	_start_glow_loop()
	set_physics_process(false)


func _exit_tree() -> void:
	if SettingsManager and SettingsManager.has_signal("reduced_motion_changed"):
		if SettingsManager.reduced_motion_changed.is_connected(_on_reduced_motion_changed):
			SettingsManager.reduced_motion_changed.disconnect(_on_reduced_motion_changed)


func _on_reduced_motion_changed(_enabled: bool) -> void:
	if not _being_collected:
		_start_glow_loop()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSFORM_CHANGED:
		if is_finite(global_position.y):
			var new_z := clampi(int(global_position.y * 0.25), -4095, 4096)
			if new_z != z_index:
				z_index = new_z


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
	var dist := diff.length()
	if dist <= COLLECT_DISTANCE:
		_collect()
		return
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
	_sprite = Sprite2D.new()
	_sprite.texture = _TEX
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tex_size := _TEX.get_size()
	var sc := TARGET_SIZE / maxf(1.0, maxf(tex_size.x, tex_size.y))
	_sprite.scale = Vector2(sc, sc)
	add_child(_sprite)


func _start_glow_loop() -> void:
	if not is_instance_valid(_sprite):
		return
	if _glow_tween and _glow_tween.is_valid():
		_glow_tween.kill()
	_glow_tween = null
	if SettingsManager and SettingsManager.get_reduced_motion():
		_sprite.modulate = Color.WHITE
		return
	_glow_tween = create_tween().set_loops()
	_glow_tween.tween_property(_sprite, "modulate", Color(1.15, 1.45, 1.55, 1.0), 0.45)
	_glow_tween.tween_property(_sprite, "modulate", Color.WHITE, 0.45)


func _create_collision() -> void:
	var shape := CircleShape2D.new()
	shape.radius = COLLISION_RADIUS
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
	if _glow_tween and _glow_tween.is_valid():
		_glow_tween.kill()
	var collector: Node2D = _target
	if not _is_live_player(collector) and PlayerQueryCache:
		collector = PlayerQueryCache.get_player()
	# Pull-Effekt: alle Pickups in der gesamten Arena zum einsammelnden Spieler ziehen (Host/SP).
	if _is_live_player(collector) and (not CoopManager or not CoopManager.is_coop() or CoopManager.is_host()):
		var tree := get_tree()
		if tree:
			for p_raw: Variant in tree.get_nodes_in_group("pickup").duplicate():
				if not is_instance_valid(p_raw) or not (p_raw is Node):
					continue
				var p := p_raw as Node
				if p == self or p.is_queued_for_deletion():
					continue
				if p.has_method("start_magnetize"):
					p.start_magnetize(collector)
		_spawn_vacuum_pulse(collector.global_position)
	if SFX:
		SFX.play("crystal_not_so_subtle", -6.0)
	var tween := create_tween()
	tween.tween_property(self, "scale", Vector2(0.1, 0.1), 0.1)
	tween.tween_callback(queue_free)
	set_deferred("monitoring", false)
	set_deferred("monitorable", false)


func _spawn_vacuum_pulse(origin: Vector2) -> void:
	if SettingsManager and SettingsManager.vfx_disabled():
		return
	if not is_finite(origin.x) or not is_finite(origin.y):
		return
	var parent_node := get_parent()
	if not is_instance_valid(parent_node):
		return
	var pulse := _VacuumPulse.new()
	pulse.vfx_alpha = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	pulse.reduced_motion = SettingsManager != null and SettingsManager.get_reduced_motion()
	pulse.z_as_relative = false
	pulse.z_index = clampi(int(origin.y * 0.25) + 5, -4095, 4096)
	parent_node.add_child(pulse)
	pulse.global_position = origin


class _VacuumPulse extends Node2D:
	var vfx_alpha: float = 1.0
	var reduced_motion: bool = false
	var _radius: float = 18.0
	var _alpha: float = 0.92

	func _ready() -> void:
		if reduced_motion:
			_radius = 64.0
			_alpha = 0.65 * vfx_alpha
			queue_redraw()
			var tw_rm := create_tween()
			tw_rm.tween_method(_set_rm_progress, 0.0, 1.0, 0.25)
			tw_rm.tween_callback(queue_free)
			return
		var tw := create_tween()
		tw.tween_method(_set_progress, 0.0, 1.0, 0.36).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		tw.tween_callback(queue_free)

	func _set_rm_progress(t: float) -> void:
		_alpha = (1.0 - t) * 0.65 * vfx_alpha
		queue_redraw()

	func _set_progress(t: float) -> void:
		_radius = lerpf(18.0, 260.0, t)
		_alpha = (1.0 - t) * 0.92 * vfx_alpha
		queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, _radius, 0.0, TAU, 48, Color(0.25, 0.95, 1.0, _alpha), 3.0, true)
		draw_arc(Vector2.ZERO, maxf(4.0, _radius - 7.0), 0.0, TAU, 48, Color(0.55, 1.0, 1.0, _alpha * 0.35), 1.5, true)


## Statische Methode: Würfelt ob ein Magnet-Pickup droppen soll.
## Flat 1% pro Gegner-Tod (halbiert von 2%, kein Luck-Scaling, anders als HealthPickup).
static func try_drop(parent: Node, pos: Vector2) -> void:
	if not is_instance_valid(parent) or not parent.is_inside_tree():
		return
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	if randf() >= DROP_CHANCE:
		return
	var pickup := MagnetPickup.new()
	(func() -> void:
		if is_instance_valid(parent) and parent.is_inside_tree():
			parent.add_child(pickup)
			pickup.global_position = pos
		elif is_instance_valid(pickup):
			pickup.queue_free()
	).call_deferred()

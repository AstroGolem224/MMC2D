## kantine_tablett_traeger.gd
## Harmloser NPC. Wandert zufaellig. Kollision mit Spieler -> 8 Tabletts streuen aus.
## Jedes Tablett: 10 Schaden, 200px Reichweite, 0.55s Flugzeit.
## Kein eigener Angriff — reine Umgebungs-Gefahr.

class_name KantineTabletTraeger
extends EnemyBase

const WANDER_SPEED: float = 110.0
const WANDER_INTERVAL: float = 2.5
const TRAY_DAMAGE: float = 10.0
const TRAY_RANGE: float = 200.0
const TRAY_TRAVEL_TIME: float = 0.55
const TRAY_RADIUS: float = 16.0
const SCATTER_COOLDOWN: float = 3.0

var _wander_dir: Vector2 = Vector2.RIGHT
var _wander_timer: float = 0.0
var _scatter_cooldown: float = 0.0
var _contact_radius_sq: float = 1600.0

@onready var _contact_area: Area2D = $ContactArea


func _ready() -> void:
	super._ready()
	_wander_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	_wander_timer = randf_range(0.5, WANDER_INTERVAL)
	if _contact_area:
		_contact_area.collision_mask = 2
		_contact_area.monitoring = false
		_contact_area.monitorable = false
		for ch in _contact_area.get_children():
			if ch is CollisionShape2D:
				var cshape := ch as CollisionShape2D
				if cshape.shape is CircleShape2D:
					var r := (cshape.shape as CircleShape2D).radius + 14.0
					_contact_radius_sq = r * r
				cshape.disabled = true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _scatter_cooldown > 0.0:
		_scatter_cooldown -= delta
	elif CoopManager.should_simulate():
		var my_pos := global_position
		for p: Node2D in EnemyBase.get_live_players():
			if my_pos.distance_squared_to(p.global_position) <= _contact_radius_sq:
				_scatter_cooldown = SCATTER_COOLDOWN
				call_deferred("_scatter_trays")
				break
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = randf_range(1.5, WANDER_INTERVAL)
		_wander_dir = Vector2(randf_range(-1, 1), randf_range(-1, 1)).normalized()
	move_with_fast_path(_wander_dir * WANDER_SPEED * move_speed_multiplier, delta, false)


func _on_contact_body(body: Node) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if is_instance_valid(body) and body.is_in_group("player") and EnemyBase.is_live_player(body) and _scatter_cooldown <= 0.0:
		_scatter_cooldown = SCATTER_COOLDOWN
		call_deferred("_scatter_trays")


func _scatter_trays() -> void:
	if not is_inside_tree() or not is_instance_valid(self):
		return
	if health_component and health_component.is_dead:
		return
	var tray_dmg := TRAY_DAMAGE * outgoing_damage_multiplier
	var reduced_motion := SettingsManager != null and SettingsManager.get_reduced_motion()
	for i in 8:
		var angle := i * TAU / 8.0 + randf_range(-0.25, 0.25)
		var dir := Vector2(cos(angle), sin(angle))
		var tray := Area2D.new()
		tray.name = "Tablett-Splitter"
		var col := CollisionShape2D.new()
		var shape := CircleShape2D.new()
		shape.radius = TRAY_RADIUS
		col.shape = shape
		tray.add_child(col)
		var vis := Polygon2D.new()
		vis.polygon = PackedVector2Array([Vector2(-12, -7), Vector2(12, -7), Vector2(12, 7), Vector2(-12, 7)])
		vis.color = Color(0.86, 0.90, 0.96, 0.95)
		var rim := Polygon2D.new()
		rim.polygon = PackedVector2Array([Vector2(-9, -4), Vector2(9, -4), Vector2(9, 4), Vector2(-9, 4)])
		rim.color = Color(1.0, 0.35, 0.20, 0.85)
		vis.add_child(rim)
		vis.rotation = angle
		tray.add_child(vis)
		tray.collision_layer = 0
		tray.collision_mask = 3  # Layer 1 (World/map_wall) + Layer 2 (PlayerBody)
		tray.monitoring = true
		# Godot 4.8: monitorable=true belassen (bei collision_layer=0), damit body_entered gegen StaticBody2D (map_wall) feuert.
		tray.global_position = global_position
		var _hit_used := [false]
		tray.body_entered.connect(func(body: Node) -> void:
			if _hit_used[0] or not is_instance_valid(tray):
				return
			if body.is_in_group("map_wall"):
				_hit_used[0] = true
				tray.queue_free()
				return
			if CoopManager and not CoopManager.should_simulate():
				return
			if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body):
				return
			_hit_used[0] = true
			## SWARM-BUG-11: Player-Pfad statt direkter HealthComponent-Zugriff.
			if body.has_method("take_damage"):
				body.take_damage(tray_dmg, tray)
			tray.queue_free()
		)
		if not EnemyBase.spawn_into_scene(get_tree(), tray):
			break
		var tween := tray.create_tween().bind_node(tray)
		tween.set_parallel(true)
		tween.tween_property(tray, "global_position", dir * TRAY_RANGE, TRAY_TRAVEL_TIME).as_relative()
		if not reduced_motion:
			tween.tween_property(vis, "rotation", angle + TAU * 1.5, TRAY_TRAVEL_TIME)
		tween.chain().tween_callback(tray.queue_free)

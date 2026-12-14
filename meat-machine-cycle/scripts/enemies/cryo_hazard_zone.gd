## cryo_hazard_zone.gd — Eisiger Bodenschaden für das Kühlaggregat.
## Spawnt als Area2D auf dem Boden. Schadet dem Spieler per DPS, verlangsamt ihn leicht.
## Verlässt sich auf body_shape_entered des Player CharacterBody2D (layer 2).
class_name CryoHazardZone
extends Area2D

const SLOW_MULTIPLIER: float = 0.65
## SWARM-UX-08: Schaden im 0.5s-Tick statt pro Frame — Per-Frame-take_damage würde
## sonst Dauer-Shake/Hitstop triggern (analog pl_toner_puddle.TICK_INTERVAL).
const TICK_INTERVAL: float = 0.5
const _ZONE_TEX := preload("res://assets/sfx/hz_cryo.png")

var _dps: float = 0.0
var _radius: float = 60.0
var _lifetime: float = 3.5
var _elapsed: float = 0.0
var _tick: float = 0.0
var _player_inside: Node = null
var _zone_sprite: Sprite2D = null
var _orig_speed: float = 0.0


func setup(p_dps: float, p_radius: float, p_lifetime: float) -> void:
	_dps = p_dps
	_radius = p_radius
	_lifetime = p_lifetime
	collision_layer = 0
	collision_mask = 2  # Player CharacterBody2D
	monitoring = true
	monitorable = false
	# Boden-Zone: absolut unter allen y-sortierten Entities, ueber Floor-Tiles.
	# Vorher relativ z=-1 -> verdeckte Gegner mit negativem Welt-y.
	z_as_relative = false
	z_index = -4093
	var shape := CircleShape2D.new()
	shape.radius = _radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)
	_zone_sprite = Sprite2D.new()
	_zone_sprite.texture = _ZONE_TEX
	_zone_sprite.z_index = -1
	_zone_sprite.scale = Vector2.ONE * (_radius * 2.0 / 251.0)
	add_child(_zone_sprite)


func _process(delta: float) -> void:
	_elapsed += delta
	queue_redraw()
	if _zone_sprite and is_instance_valid(_zone_sprite):
		_zone_sprite.modulate.a = lerpf(0.8, 0.0, _elapsed / _lifetime)
		_zone_sprite.rotation += delta * 0.4
	if _player_inside != null and is_instance_valid(_player_inside):
		_tick += delta
		if _tick >= TICK_INTERVAL:
			_tick = 0.0
			if _player_inside.has_method("take_damage"):
				## SWARM-BUG-04: is_dot=true — Tick erzeugt keine I-Frames/Hurt-State.
				_player_inside.take_damage(_dps * TICK_INTERVAL, self, true)
	if _elapsed >= _lifetime:
		_restore_player()
		queue_free()


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return
	_player_inside = body
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		_orig_speed = st.move_speed
		st.move_speed = _orig_speed * SLOW_MULTIPLIER


func _on_body_exited(body: Node2D) -> void:
	if body != _player_inside:
		return
	_restore_player()
	_player_inside = null


func _restore_player() -> void:
	if _player_inside != null and is_instance_valid(_player_inside):
		var st: CharacterStats = _player_inside.get("stats") as CharacterStats
		if st:
			st.move_speed = _orig_speed


func _draw() -> void:
	var t := _elapsed / _lifetime
	var alpha := lerpf(0.7, 0.1, t)
	var pulse := absf(sin(_elapsed * 3.5))
	draw_circle(Vector2.ZERO, _radius, Color(0.25, 0.55, 1.0, alpha * 0.22))
	draw_circle(Vector2.ZERO, _radius * 0.55, Color(0.4, 0.75, 1.0, alpha * lerpf(0.10, 0.22, pulse)))
	for i in 4:
		var offs := lerpf(-3.0, 3.0, float(i) / 3.0)
		var ring_a := alpha * (0.6 - absf(offs) * 0.08) * lerpf(0.5, 1.0, pulse)
		draw_arc(Vector2.ZERO, _radius + offs, 0.0, TAU, 48, Color(0.5, 0.85, 1.0, maxf(0.0, ring_a)), 2.0)

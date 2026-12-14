## acid_puddle.gd
## Saeure-Pfuetze (Spieler-Schaden). Tick-DMG solange der Spieler im Radius steht.
## Konfigurierbar via setup() — genutzt vom Quarantaene-Beauftragten fuer die
## Lauf-Spur (klein) und die Tod-Nova-Pfuetze (gross).
## Visual: prozedural gezeichneter Acid-Kreis mit Puls, fadet im letzten Viertel aus.
## Hinweis: heisst NICHT BiohazardPuddle — der Name ist von der Heil-Pfuetze des
## Biohazard-Spitters (scripts/weapons/biohazard_puddle.gd) belegt.

class_name AcidPuddle
extends Area2D

const TICK_INTERVAL: float = 0.4
const COLOR_FILL := Color(0.25, 0.85, 0.2, 0.4)
const COLOR_RIM := Color(0.45, 1.0, 0.3, 0.7)

var _dps: float = 8.0
var _radius: float = 30.0
var _lifetime: float = 3.0
var _elapsed: float = 0.0
var _tick: float = 0.0
var _player_inside: Node = null
var _visual: Node2D = null


static func spawn(tree: SceneTree, pos: Vector2, dps: float, radius: float, lifetime: float) -> AcidPuddle:
	var puddle := AcidPuddle.new()
	puddle.setup(dps, radius, lifetime)
	if not EnemyBase.spawn_into_scene(tree, puddle):
		return null
	puddle.global_position = pos
	return puddle


func setup(p_dps: float, p_radius: float, p_lifetime: float) -> void:
	_dps = p_dps
	_radius = p_radius
	_lifetime = p_lifetime


func _ready() -> void:
	# Direkt ueber den Floor-Tiles (z=-4096), unter allen Gegnern/Effekten.
	z_as_relative = false
	z_index = -4095
	_visual = _PuddleVisual.new(_radius)
	add_child(_visual)
	# Spawn passiert aus _physics_process des Gegners -> Physik-State-Aenderungen
	# (Shapes, monitoring) sind waehrend des Query-Flush verboten, daher deferred.
	_setup_collision.call_deferred()


func _setup_collision() -> void:
	collision_layer = 0
	collision_mask = 1 << 1  # Layer 2: Player Body
	var shape := CircleShape2D.new()
	shape.radius = _radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= _lifetime:
		queue_free()
		return
	var t := _elapsed / _lifetime
	if _visual:
		_visual.modulate.a = clampf((1.0 - t) / 0.25, 0.0, 1.0) if t > 0.75 else 1.0
		_visual.queue_redraw()
	if not _player_inside or not is_instance_valid(_player_inside):
		return
	_tick += delta
	if _tick >= TICK_INTERVAL:
		_tick = 0.0
		var hc := _player_inside.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.take_damage(_dps * TICK_INTERVAL)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = body


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		_player_inside = null


class _PuddleVisual:
	extends Node2D

	var _r: float = 30.0
	var _phase: float = 0.0

	func _init(radius: float) -> void:
		_r = radius

	func _process(delta: float) -> void:
		_phase = fmod(_phase + delta * 2.4, TAU)

	func _draw() -> void:
		var pulse := 1.0 + sin(_phase) * 0.05
		draw_circle(Vector2.ZERO, _r * pulse, AcidPuddle.COLOR_FILL)
		draw_arc(Vector2.ZERO, _r * pulse, 0.0, TAU, 40, AcidPuddle.COLOR_RIM, 2.5)
		# Innere Blasen-Andeutung
		draw_circle(Vector2(_r * 0.3, -_r * 0.2), _r * 0.12, AcidPuddle.COLOR_RIM * Color(1, 1, 1, 0.5))
		draw_circle(Vector2(-_r * 0.35, _r * 0.25), _r * 0.08, AcidPuddle.COLOR_RIM * Color(1, 1, 1, 0.4))

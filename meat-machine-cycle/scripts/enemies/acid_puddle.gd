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
var _redraw_accum: float = 0.0
var _players_inside: Array[Node] = []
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
	name = "Saeure-Pfuetze"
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
	monitoring = true
	monitorable = false
	var shape := CircleShape2D.new()
	shape.radius = _radius
	var col := CollisionShape2D.new()
	col.shape = shape
	add_child(col)
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_elapsed += delta
	var safe_life := maxf(0.05, _lifetime)
	if _elapsed >= safe_life:
		queue_free()
		return
	var t := _elapsed / safe_life
	if _visual:
		var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
		var fade := clampf((1.0 - t) / 0.25, 0.0, 1.0) if t > 0.75 else 1.0
		_visual.modulate.a = fade * vfx_scale
		_redraw_accum += delta
		if _redraw_accum >= 0.05:
			_redraw_accum = 0.0
			_visual.queue_redraw()
	if not CoopManager.should_simulate() or _players_inside.is_empty():
		return
	_tick += delta
	if _tick >= TICK_INTERVAL:
		_tick = 0.0
		var dmg := _dps * TICK_INTERVAL
		var idx := _players_inside.size() - 1
		while idx >= 0:
			var p := _players_inside[idx]
			if not is_instance_valid(p):
				_players_inside.remove_at(idx)
			elif EnemyBase.is_live_player(p) and p.has_method("take_damage"):
				p.take_damage(dmg, self, true)
			idx -= 1


func _on_body_entered(body: Node) -> void:
	if is_instance_valid(body) and body.is_in_group("player") and EnemyBase.is_live_player(body) and body not in _players_inside:
		_players_inside.append(body)


func _on_body_exited(body: Node) -> void:
	_players_inside.erase(body)


class _PuddleVisual:
	extends Node2D

	var _r: float = 30.0
	var _phase: float = 0.0

	func _init(radius: float) -> void:
		_r = radius

	func _process(delta: float) -> void:
		if SettingsManager and SettingsManager.get_reduced_motion():
			return
		_phase = fmod(_phase + delta * 2.4, TAU)

	func _draw() -> void:
		var reduced := SettingsManager != null and SettingsManager.get_reduced_motion()
		var pulse := 1.0 if reduced else (1.0 + sin(_phase) * 0.05)
		draw_circle(Vector2.ZERO, _r * pulse, AcidPuddle.COLOR_FILL)
		draw_arc(Vector2.ZERO, _r * pulse, 0.0, TAU, 40, AcidPuddle.COLOR_RIM, 2.5)
		# Innere Blasen-Andeutung
		draw_circle(Vector2(_r * 0.3, -_r * 0.2), _r * 0.12, AcidPuddle.COLOR_RIM * Color(1, 1, 1, 0.5))
		draw_circle(Vector2(-_r * 0.35, _r * 0.25), _r * 0.08, AcidPuddle.COLOR_RIM * Color(1, 1, 1, 0.4))

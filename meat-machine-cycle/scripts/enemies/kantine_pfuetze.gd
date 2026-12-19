## kantine_pfuetze.gd
## Toxische Pfuetze / Wischzone. DoT + Speed-Slow fuer Spieler.
## Wird von KantineKoch (Suppenwurf) und KantineReinigungskraft (Wischzone) gespawnt.

class_name KantinePfuetze
extends Area2D

@export var duration: float = 6.0
@export var slow_fraction: float = 0.40
@export var dot_per_second: float = 5.0
@export var pfuetze_radius: float = 80.0
## SWARM-UX-03: Default-Tint = UITheme.TELEGRAPH_HOSTILE (gespiegelt — @export
## braucht eine Konstante). Gruen ist Heal-exklusiv, Schadenszonen sind rot.
@export var tint: Color = Color(1.0, 0.3, 0.15, 0.38)

var _lifetime: float = 0.0
var _dot_timer: float = 0.0
var _redraw_accum: float = 0.0
const DOT_TICK: float = 0.5
var _slowed_bodies: Array[Node] = []


func _ready() -> void:
	## Lesbarer Name fuer die Death-Screen-Attribution (RunManager.last_damage_source
	## nutzt source.name, wenn keine enemy_data vorhanden ist).
	name = "Kantinen-Pfuetze"
	z_as_relative = false
	z_index = -4095
	tint.a = maxf(tint.a - 0.20, 0.05)
	var col := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col:
		var shape := CircleShape2D.new()
		shape.radius = pfuetze_radius
		col.shape = shape
	collision_layer = 0
	## Player-Body-Layer: Player-CharacterBody2D ist auf collision_layer=2. mask=1 trifft
	## ihn NIE (1 & 2 == 0) → body_entered feuerte nie, Slow+DoT griffen nicht. Wie alle
	## echten Hazard-Zonen (cooling_fluid/cryo/biohazard/pl_toner/corruption).
	collision_mask = 2
	monitoring = true
	monitorable = false
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _exit_tree() -> void:
	_clear_slows()


func _process(delta: float) -> void:
	_lifetime += delta
	if _lifetime >= maxf(0.05, duration):
		_expire()
		return
	if CoopManager.should_simulate():
		_dot_timer += delta
		if _dot_timer >= DOT_TICK and not _slowed_bodies.is_empty():
			_dot_timer = 0.0
			_apply_dot()
	## SWARM-PERF-03: Redraw auf 20Hz gedrosselt statt pro Frame (Vorbild: aoe_zone_base).
	_redraw_accum += delta
	if _redraw_accum >= 0.05:
		_redraw_accum = 0.0
		queue_redraw()


func _draw() -> void:
	var vfx_scale := maxf(0.25, SettingsManager.get_vfx_alpha()) if SettingsManager else 1.0
	var a := tint.a * clampf(1.0 - (_lifetime / maxf(0.05, duration)) * 0.55, 0.08, 1.0) * vfx_scale
	draw_circle(Vector2.ZERO, pfuetze_radius, Color(tint.r, tint.g, tint.b, a))


func _apply_dot() -> void:
	var dmg := dot_per_second * DOT_TICK
	for body_raw: Variant in _slowed_bodies.duplicate():
		if is_instance_valid(body_raw) and body_raw is Node and EnemyBase.is_live_player(body_raw):
			var body := body_raw as Node
			## Ueber den Player-Pfad (emittiert player_damaged → SFX/HUD/Shake) und
			## mit source fuer die Death-Screen-Attribution — analog pl_toner_puddle.
			if body.has_method("take_damage"):
				## SWARM-BUG-04: is_dot=true — Tick erzeugt keine I-Frames/Hurt-State.
				body.take_damage(dmg, self, true)


func _on_body_entered(body: Node) -> void:
	if not CoopManager.should_simulate():
		return
	if not is_instance_valid(body) or not body.is_in_group("player") or not EnemyBase.is_live_player(body) or _slowed_bodies.has(body):
		return
	var factor := maxf(0.05, 1.0 - slow_fraction)
	_slowed_bodies.append(body)
	_modify_speed(body, factor)


func _on_body_exited(body: Node) -> void:
	if not _slowed_bodies.has(body):
		return
	var factor := maxf(0.05, 1.0 - slow_fraction)
	_slowed_bodies.erase(body)
	_modify_speed(body, 1.0 / factor)


## Multiplikativ auf stats.move_speed (stacking-sicher: Eintritt *factor, Verlassen /factor).
func _modify_speed(body: Node, factor: float) -> void:
	var st: CharacterStats = body.get("stats") as CharacterStats
	if st:
		st.move_speed *= factor


func _clear_slows() -> void:
	var factor := maxf(0.05, 1.0 - slow_fraction)
	for body in _slowed_bodies:
		if is_instance_valid(body):
			_modify_speed(body, 1.0 / factor)
	_slowed_bodies.clear()


func _expire() -> void:
	_clear_slows()
	queue_free()

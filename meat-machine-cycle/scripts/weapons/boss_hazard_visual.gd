## boss_hazard_visual.gd — rein zeichnende Hazard-Replik (M5-Politur).
## Visual-only Kopie .new()-gebauter Boss-Hazards (toxic_pool, toner_puddle) für Koop-Clients:
## kein Area2D, kein Timer, kein Schaden — der Host bleibt schadens-autoritativ. Selbst-expirierend
## über lifetime. Wird vom Arena-Helfer _coop_spawn_effect_class via Script.new() + init_props gebaut.
class_name BossHazardVisual
extends Node2D

@export var radius: float = 50.0
@export var fill_color: Color = Color(1.0, 0.0, 0.0, 0.28)
## a<=0 → kein Kern gezeichnet (toxic_pool nutzt keinen Kern, toner_puddle schon).
@export var core_color: Color = Color(0.0, 0.0, 0.0, 0.0)
@export var core_scale: float = 0.6
@export var ring_color: Color = Color(1.0, 0.0, 0.0, 0.65)
@export var ring_segments: int = 32
@export var ring_width: float = 2.0
@export var lifetime: float = 8.0

var _t: float = 0.0


func _ready() -> void:
	z_as_relative = false
	z_index = -4000  # über Floor/Zonen, unter Entities
	queue_redraw()


func _process(delta: float) -> void:
	_t += delta
	if lifetime > 0.0 and _t >= lifetime:
		queue_free()


func _draw() -> void:
	## LOWEND-R4-03: Kein Draw-Skip (Telegraph einer schadensrelevanten Zone) — Farben skalieren
	## mit vfx_alpha, Ring-Alpha geclampt, damit der Telegraph nie unsichtbar wird.
	var vfx_alpha: float = SettingsManager.get_vfx_alpha() if SettingsManager else 1.0
	var fill := fill_color
	fill.a *= vfx_alpha
	draw_circle(Vector2.ZERO, radius, fill)
	if core_color.a > 0.0:
		var core := core_color
		core.a *= vfx_alpha
		draw_circle(Vector2.ZERO, radius * core_scale, core)
	var ring := ring_color
	ring.a = maxf(ring.a * vfx_alpha, 0.3)
	draw_arc(Vector2.ZERO, radius, 0.0, TAU, ring_segments, ring, ring_width)

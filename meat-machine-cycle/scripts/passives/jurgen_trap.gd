class_name JurgenTrap
extends Area2D
## Juergen Falle: 15 DMG + SLOWED bei erstem Kontakt. Danach selbst zerstoeren.

const DMG: float = 15.0

const _SLOWED_DATA := preload("res://resources/status_effects/slowed_status.tres")

## Koop-Client-Replikat: rein visuell, keine Schadenslogik (Host ist autoritativ).
## Wird über init_props in wave_arena_main._rpc_spawn_effect VOR _ready gesetzt.
var is_player_projectile: bool = true
var visual_only: bool = false

var _triggered: bool = false

func _ready() -> void:
	collision_layer = 0
	collision_mask = 16
	# Koop-Client-Replikat (visual_only): keine Kollision/kein Schaden — der Host ist
	# autoritativ und macht den Schaden auf seiner eigenen Falle.
	if visual_only:
		monitoring = false
	else:
		monitoring = true
		area_entered.connect(_on_area_entered)
	# Falle nach 30s automatisch entfernen (child Timer wird bei fruehem Trigger/Free mit aufgeraeumt).
	var lifetime := Timer.new()
	lifetime.one_shot = true
	lifetime.wait_time = 30.0
	lifetime.timeout.connect(queue_free)
	add_child(lifetime)
	lifetime.start()


func _on_area_entered(area: Area2D) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if area is Hurtbox and not (area as Hurtbox).is_player:
		_trigger(area.get_parent(), area as Hurtbox)


func _trigger(target: Node, hurtbox: Hurtbox) -> void:
	if _triggered or not is_instance_valid(target):
		return
	_triggered = true
	# Hurtbox kommt bereits typgeprüft aus _on_area_entered — kein erneuter
	# Namens-Lookup (schlug bei Multi-Segment-Gegnern/Boss-Teilen still fehl).
	hurtbox.receive_hit(DMG, 0.0, Vector2.ZERO, self)
	if target.has_method("apply_status") and _SLOWED_DATA:
		target.apply_status(_SLOWED_DATA, self)
	queue_free()

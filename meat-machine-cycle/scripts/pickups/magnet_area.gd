## Magnet Area — Attached to Player, pulls nearby pickups (XP gems, health, redacted files).
## Radius kann durch Upgrades erhöht werden.
## Performance: Event-driven via area_entered (Layer 8 = Pickup layer).
## Alle Pickups müssen collision_layer = 1 << 7 haben.

class_name MagnetArea
extends Area2D

@export var magnet_radius: float = 100.0  # Basis-Radius (leicht erhöht)

var _base_radius: float
var _shape: CircleShape2D


func _ready() -> void:
	_base_radius = magnet_radius
	collision_layer = 0
	collision_mask = 1 << 7  # Layer 8: Pickup layer
	monitoring = true
	_shape = CircleShape2D.new()
	_shape.radius = magnet_radius
	var col := CollisionShape2D.new()
	col.shape = _shape
	add_child(col)
	area_entered.connect(_on_pickup_area_entered)
	if EventBus:
		EventBus.magnet_radius_changed.connect(_on_magnet_radius_changed)
	# Deferred initial scan: handle pickups already inside the radius at spawn time
	call_deferred("_scan_initial_pickups")


func _on_pickup_area_entered(area: Area2D) -> void:
	if area.has_method("start_magnetize"):
		area.start_magnetize(get_parent())


func _scan_initial_pickups() -> void:
	var parent_node := get_parent()
	for area: Area2D in get_overlapping_areas():
		if area.has_method("start_magnetize"):
			area.start_magnetize(parent_node)


## Für Upgrades: Radius vergrößern
func increase_radius(amount: float) -> void:
	magnet_radius += amount
	if _shape:
		_shape.radius = magnet_radius


func _on_magnet_radius_changed(multiplier: float) -> void:
	magnet_radius = _base_radius * multiplier
	if _shape:
		_shape.radius = magnet_radius


## STAB-101: EventBus (Autoload) ueberlebt die Magnet-Area (stirbt mit dem Spieler beim
## Szenenwechsel) — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if EventBus and EventBus.magnet_radius_changed.is_connected(_on_magnet_radius_changed):
		EventBus.magnet_radius_changed.disconnect(_on_magnet_radius_changed)

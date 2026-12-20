## Magnet Area — Attached to Player, pulls nearby pickups (XP gems, health, coins, magnets, redacted files).
## Radius kann durch Upgrades und Artefakte erhöht werden.
## Performance: Event-driven via area_entered (Layer 8 = Pickup layer) plus leichter
## 10-Hz-Näherungs-Fallback (fängt Wrap-Seam-Übergänge, Spawn-in-Radius und Broadphase-Grenzfälle auf).
## Alle Pickups müssen collision_layer = 1 << 7 und Gruppe "pickup" haben.

class_name MagnetArea
extends Area2D

@export var magnet_radius: float = 100.0  # Basis-Radius (leicht erhöht)

const PROXIMITY_SWEEP_INTERVAL: float = 0.10

var _base_radius: float
var _shape: CircleShape2D
var _sweep_accum: float = 0.0


func _ready() -> void:
	_base_radius = magnet_radius
	# Falls Meta-Boni (z.B. Magnet-Implantat) bereits vor setup_magnet() angewendet wurden,
	# den aktuellen magnet_multiplier direkt vom Spieler uebernehmen.
	var parent_node := get_parent()
	if parent_node:
		var st: Variant = parent_node.get("stats")
		if st != null and "magnet_multiplier" in st:
			var mult := float(st.magnet_multiplier)
			if is_finite(mult) and mult > 0.0:
				magnet_radius = _base_radius * mult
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


func _is_owner_eligible(parent_node: Node) -> bool:
	if not is_instance_valid(parent_node) or not (parent_node is Node2D):
		return false
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return false
	var hc: Variant = parent_node.get("health_component")
	if is_instance_valid(hc) and bool(hc.get("is_dead")):
		return false
	return true


func _on_pickup_area_entered(area: Area2D) -> void:
	var parent_node := get_parent()
	if _is_owner_eligible(parent_node) and area.has_method("start_magnetize"):
		area.start_magnetize(parent_node)


func _scan_initial_pickups() -> void:
	var parent_node := get_parent()
	if not _is_owner_eligible(parent_node):
		return
	for area_raw: Variant in get_overlapping_areas().duplicate():
		if is_instance_valid(area_raw) and (area_raw is Area2D) and area_raw.has_method("start_magnetize"):
			(area_raw as Area2D).start_magnetize(parent_node)
	_sweep_pickups_by_distance(parent_node as Node2D)


func _physics_process(delta: float) -> void:
	_sweep_accum += delta
	if _sweep_accum < PROXIMITY_SWEEP_INTERVAL:
		return
	_sweep_accum = 0.0
	var parent_node := get_parent()
	if _is_owner_eligible(parent_node):
		_sweep_pickups_by_distance(parent_node as Node2D)


## Distanz-Fallback (10 Hz): stellt sicher, dass kein Pickup im Magnet-Radius jemals liegenbleibt
## (z.B. nach Wrap-Shift, Radius-Upgrade oder Spawn direkt unter dem Spieler).
func _sweep_pickups_by_distance(owner_node: Node2D) -> void:
	var tree := get_tree()
	if not tree or tree.get_node_count_in_group(&"pickup") == 0:
		return
	var ppos := owner_node.global_position
	if not is_finite(ppos.x) or not is_finite(ppos.y):
		return
	var radius_sq := magnet_radius * magnet_radius
	for p_raw: Variant in tree.get_nodes_in_group(&"pickup"):
		if not is_instance_valid(p_raw) or not (p_raw is Node2D):
			continue
		var p := p_raw as Node2D
		if p.is_queued_for_deletion():
			continue
		if p is XPGem:
			var xg := p as XPGem
			if xg._being_magnetized or xg._being_collected:
				continue
			if xg.global_position.distance_squared_to(ppos) > radius_sq:
				continue
			xg.start_magnetize(owner_node)
			continue
		var pos := p.global_position
		if not is_finite(pos.x) or not is_finite(pos.y):
			continue
		if pos.distance_squared_to(ppos) > radius_sq:
			continue
		if not p.has_method("start_magnetize"):
			continue
		if bool(p.get("_being_magnetized")) or bool(p.get("_being_collected")):
			continue
		p.start_magnetize(owner_node)


## Für Upgrades: Radius vergrößern
func increase_radius(amount: float) -> void:
	if not is_finite(amount):
		return
	magnet_radius = maxf(10.0, magnet_radius + amount)
	if _shape:
		_shape.radius = magnet_radius
	var parent_node := get_parent()
	if _is_owner_eligible(parent_node):
		_sweep_pickups_by_distance(parent_node as Node2D)


func _on_magnet_radius_changed(multiplier: float) -> void:
	if not is_finite(multiplier) or multiplier <= 0.0:
		return
	var parent_node := get_parent()
	if EventBus and not EventBus.is_event_for_player(parent_node):
		return
	magnet_radius = maxf(10.0, _base_radius * multiplier)
	if _shape:
		_shape.radius = magnet_radius
	if _is_owner_eligible(parent_node):
		_sweep_pickups_by_distance(parent_node as Node2D)


## STAB-101: EventBus (Autoload) ueberlebt die Magnet-Area (stirbt mit dem Spieler beim
## Szenenwechsel) — Connection beim Freigeben trennen.
func _exit_tree() -> void:
	if EventBus and EventBus.magnet_radius_changed.is_connected(_on_magnet_radius_changed):
		EventBus.magnet_radius_changed.disconnect(_on_magnet_radius_changed)

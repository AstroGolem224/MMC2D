class_name PassiveGebaeudemanagement
extends PassiveEffectBase
## Juergen — Gebaeudemanagement
## Alle 8s: Spawnt eine Falle in der Naehe des Spielers, max 3 pro Raum.
## Bei Raumwechsel: alle aktiven Fallen entfernen, Zaehler reset.
## Falle: Area2D mit 15 DMG + SLOWED beim ersten Kontakt.

const TRAP_INTERVAL: float = 8.0
const TRAP_MIN_DIST: float = 80.0
const TRAP_MAX_DIST: float = 150.0
const MAX_TRAPS: int = 3

const _TRAP_SCENE := preload("res://scenes/passives/jurgen_trap.tscn")

var _timer: float = 0.0
var _active_traps: Array[Node] = []


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.room_entered.connect(_on_room_entered)


func process(delta: float) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	_timer += delta
	if _timer >= TRAP_INTERVAL:
		_timer = 0.0
		_spawn_trap()


func _on_room_entered(_room_index: int, _room_type: String) -> void:
	for trap in _active_traps:
		if is_instance_valid(trap):
			trap.queue_free()
	_active_traps.clear()
	_timer = 0.0


func _spawn_trap() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(controller) or not controller.is_inside_tree():
		return
	# Ungültige (gefreete) Fallen aussortieren — KEIN Array[Node].filter(): bei einem
	# gefreeten Element wirft der typisierte Lambda-Param ("Cannot convert argument from
	# Object to Object"), und die Rück-Zuweisung des untypisierten Filter-Ergebnisses an die
	# typisierte Member-Var crasht ("assign Array to Array[Node]") → _spawn_trap bricht ab dem
	# 2. Aufruf ab, sobald eine Falle getriggert/expired ist → Passive "zündet nur ein mal".
	# Expliziter Loop (siehe feedback_godot_typed_array_filter).
	var alive: Array[Node] = []
	for t in _active_traps:
		if is_instance_valid(t):
			alive.append(t)
	_active_traps = alive
	if _active_traps.size() >= MAX_TRAPS:
		return
	var angle := randf() * TAU
	var dist := randf_range(TRAP_MIN_DIST, TRAP_MAX_DIST)
	var offset := Vector2(cos(angle), sin(angle)) * dist
	var trap_pos := controller.global_position + offset
	if WrapMapData.active_map_data != null and not WrapMapData.active_map_data.is_point_walkable(trap_pos, 16.0):
		trap_pos = WrapMapData.active_map_data.find_safe_near_position(controller.global_position, TRAP_MIN_DIST, TRAP_MAX_DIST, 16.0)
	var trap: Node2D = _TRAP_SCENE.instantiate()
	if "_owner_player" in trap:
		trap.set("_owner_player", controller)
	trap.global_position = trap_pos
	# R3-STAB-01: Szenenwechsel-sicher (current_scene kann 1 Frame null sein).
	if not SceneHelper.spawn_into_scene(controller.get_tree(), trap):
		return
	_active_traps.append(trap)
	# Koop: Clients erhalten eine rein visuelle Kopie (visual_only → keine Kollision/Schaden;
	# der Host macht den Schaden auf seiner eigenen Falle). 30s-Auto-Free greift auch dort.
	if CoopManager.is_coop() and CoopManager.is_host():
		var arena := controller.get_tree().get_first_node_in_group("wave_arena")
		if arena and arena.has_method("_coop_spawn_effect"):
			arena.call("_coop_spawn_effect", _TRAP_SCENE.resource_path, trap_pos, {"visual_only": true})


func cleanup() -> void:
	for trap in _active_traps:
		if is_instance_valid(trap):
			trap.queue_free()
	_active_traps.clear()
	if EventBus and EventBus.room_entered.is_connected(_on_room_entered):
		EventBus.room_entered.disconnect(_on_room_entered)

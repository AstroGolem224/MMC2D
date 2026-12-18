class_name StateMachine
extends Node
## Node-basierte State Machine. Verwaltet State-Transitions und delegiert Input/Update.
##
## Abhaengigkeiten: Owner muss CharacterBody2D sein; Children muessen State sein.
## Verwendung: Als Child des Charakters; initial_state im Inspector oder erstes Child.

@export var initial_state: State = null

var state: State = null
var _initialized: bool = false
var _needs_process: bool = false
var _needs_input: bool = false
var external_physics_driver: bool = false
var physics_paused: bool = false


func _ready() -> void:
	var char_body: CharacterBody2D = owner as CharacterBody2D
	# Alle State-Children bekommen Referenz und verbinden ihr finished-Signal
	for child in get_children():
		if child is State:
			var st := child as State
			st.finished.connect(_transition_to)
			st.character = char_body
			if st.wants_update():
				_needs_process = true
			if st.wants_input():
				_needs_input = true
	state = initial_state if initial_state else (get_child(0) as State if get_child_count() > 0 else null)
	set_process(_needs_process)
	set_process_unhandled_input(_needs_input)
	# Deferred, damit _ready aller Children abgeschlossen ist
	call_deferred("_initialize_state")


func _initialize_state() -> void:
	if state and not _initialized:
		_initialized = true
		state.enter("")


func _unhandled_input(event: InputEvent) -> void:
	if CoopManager._active and owner != null:
		if not owner.is_multiplayer_authority():
			return
		# Host besitzt Authority fuer alle Spieler, darf aber nur den EIGENEN per lokalem Input steuern.
		if owner.has_method("_is_my_coop_player") and not owner._is_my_coop_player():
			return
	if GameManager and (GameManager.is_paused or GameManager.has_blocking_modal() or GameManager.current_state == GameManager.GameState.DEAD):
		return
	if state and _initialized:
		state.handle_input(event)


func _process(delta: float) -> void:
	if CoopManager._active and owner != null and not owner.is_multiplayer_authority():
		return
	if state and _initialized:
		state.update(delta)


func _physics_process(delta: float) -> void:
	if external_physics_driver or physics_paused:
		return
	if CoopManager._active and owner != null and not owner.is_multiplayer_authority():
		return
	if state and _initialized:
		state.physics_update(delta)


func step_physics(delta: float) -> void:
	if physics_paused:
		return
	if state and _initialized:
		state.physics_update(delta)


## True, wenn dieser Spieler im Koop einem anderen Peer gehört → keine lokale
## State-Simulation. Im SP immer false (owner ist der Player-CharacterBody2D).
func _is_remote_coop() -> bool:
	return CoopManager._active and owner != null and not owner.is_multiplayer_authority()


func transition_to(target_state_path: String, data: Dictionary = {}) -> void:
	_transition_to(target_state_path, data)


func _transition_to(target_state_path: String, data: Dictionary = {}) -> void:
	if not has_node(target_state_path):
		return  # State nicht vorhanden — im aktuellen State bleiben
	var previous_name: String = str(state.name) if state else ""
	if state:
		state.exit()
	state = get_node(target_state_path) as State
	# data ermoeglicht Uebergaben (z.B. Hurt: direction, force) ohne globale Variablen
	if state:
		state.enter(previous_name, data)

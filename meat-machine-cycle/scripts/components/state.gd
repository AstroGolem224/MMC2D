class_name State
extends Node
## Basis-Klasse für alle States (Player, Enemy, Boss).
## Jeder State ist ein Child-Node der StateMachine.
##
## Abhängigkeiten: StateMachine setzt `character` und verbindet `finished`.
## Verwendung: Als Child der StateMachine; Transitions über `finished.emit("StateName", {})`.

@warning_ignore("unused_signal")
signal finished(next_state_path: String, data: Dictionary)

## Debug: Wenn null, wurde character von StateMachine noch nicht gesetzt
var character: CharacterBody2D


func wants_input() -> bool:
	return false


func wants_update() -> bool:
	return false


func handle_input(_event: InputEvent) -> void:
	pass


func update(_delta: float) -> void:
	pass


func physics_update(_delta: float) -> void:
	pass


func enter(_previous_state_path: String, _data := {}) -> void:
	pass


func exit() -> void:
	pass

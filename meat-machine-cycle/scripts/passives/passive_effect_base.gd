class_name PassiveEffectBase
extends RefCounted
## Base class fuer alle Charakter-Passives.
## Jeder Charakter hat genau ein Passive, das fuer den gesamten Run aktiv ist.
##
## Lifecycle:
##   setup_passive(controller) -> process(delta) [jeder Frame] -> cleanup() [bei _exit_tree]
##
## Ableitungen verbinden sich in _on_passive_setup() selbst mit EventBus-Signalen
## und trennen diese in cleanup() wieder.

var controller: CharacterController
var stats: CharacterStats


func setup_passive(c: CharacterController) -> void:
	controller = c
	stats = c.stats
	_on_passive_setup()


## Override: Initialisierung, EventBus-Verbindungen herstellen.
func _on_passive_setup() -> void:
	pass


## Override: Wird jeden Physics-Frame vom CharacterController aufgerufen.
func process(_delta: float) -> void:
	pass


## Override: EventBus-Verbindungen trennen, aktive Boni entfernen.
func cleanup() -> void:
	pass

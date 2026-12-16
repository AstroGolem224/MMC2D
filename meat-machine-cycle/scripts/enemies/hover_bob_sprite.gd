extends Sprite2D
## Pseudo-Animation für statische, schwebende Gegner-Sprites (Single-Frame).
##
## Kein echtes Spritesheet — der Gegner bobbt vertikal per Sinus, um Schweben zu
## faken. default_flip_h = true wenn das Quell-PNG bereits nach links zeigt;
## überschreibt das pauschale flip_h aus enemy_base.gd.
##
## Der PixelShadow bleibt am Actor-Root auf dem Boden verankert und zieht sich
## beim Aufsteigen dezent zusammen — verkauft echtes Schweben im Pixelart-Stil.

const _FLIP_THRESHOLD: float = 10.0

## Vertikale Bob-Amplitude in lokalen Sprite-Pixeln (vor scale).
@export var bob_amplitude: float = 14.0
## Bob-Geschwindigkeit in Radiant pro Sekunde.
@export var bob_speed: float = 3.2
@export var default_flip_h: bool = false

var _t: float = 0.0
var _base_y: float = 0.0


func _ready() -> void:
	flip_h = default_flip_h
	_base_y = position.y


func _physics_process(delta: float) -> void:
	var parent := get_parent()
	if parent is CharacterBody2D:
		var vel: Vector2 = (parent as CharacterBody2D).velocity
		if absf(vel.x) > _FLIP_THRESHOLD:
			flip_h = default_flip_h != (vel.x < 0.0)
	_t += delta
	var bob: float = sin(_t * bob_speed) * bob_amplitude
	position.y = _base_y + bob
	if parent:
		var ps := parent.get_node_or_null("PixelShadow") as PixelShadow
		if ps:
			ps.set_hover_height(bob, bob_amplitude)

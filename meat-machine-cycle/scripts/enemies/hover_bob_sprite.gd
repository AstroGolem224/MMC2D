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
var _parent_body: CharacterBody2D = null
var _pixel_shadow: PixelShadow = null
var _shadow_lookup_attempts: int = 0


func _ready() -> void:
	flip_h = default_flip_h
	_base_y = position.y
	var p := get_parent()
	if p is CharacterBody2D:
		_parent_body = p as CharacterBody2D
	if p:
		_pixel_shadow = p.get_node_or_null("PixelShadow") as PixelShadow


func _physics_process(delta: float) -> void:
	if is_instance_valid(_parent_body):
		var vx: float = _parent_body.velocity.x
		if absf(vx) > _FLIP_THRESHOLD:
			flip_h = default_flip_h != (vx < 0.0)
	var bob: float = 0.0
	if SettingsManager and SettingsManager.get_reduced_motion():
		position.y = _base_y
	else:
		_t += delta
		bob = sin(_t * bob_speed) * bob_amplitude
		position.y = _base_y + bob
	if _pixel_shadow == null and _shadow_lookup_attempts < 4:
		_shadow_lookup_attempts += 1
		var p := get_parent()
		if p:
			_pixel_shadow = p.get_node_or_null("PixelShadow") as PixelShadow
	if is_instance_valid(_pixel_shadow):
		_pixel_shadow.set_hover_height(bob, bob_amplitude)

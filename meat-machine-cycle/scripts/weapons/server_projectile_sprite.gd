extends Sprite2D
## Pseudo-Animation für Server-Room-Enemy-Projektil (vfx_blitz).
##
## Statisches Sprite wirkt zu langweilig für "elektrisches Geschoss".
## Flippt alle FLIP_INTERVAL Sekunden zufällig H/V und tauscht subtil
## das Modulate → ergibt einen flackernden Blitz-Eindruck ohne separates
## Spritesheet.

const FLIP_INTERVAL: float = 0.06
const _COLOR_A: Color = Color(1.0, 1.0, 1.0, 1.0)
const _COLOR_B: Color = Color(0.75, 0.9, 1.3, 1.0)

var _timer: float = 0.0


func _process(delta: float) -> void:
	if SettingsManager and SettingsManager.get_reduced_motion():
		modulate = _COLOR_A
		return
	_timer += delta
	if _timer < FLIP_INTERVAL:
		return
	_timer -= FLIP_INTERVAL
	flip_h = randf() > 0.5
	flip_v = randf() > 0.5
	modulate = _COLOR_B if randf() > 0.5 else _COLOR_A

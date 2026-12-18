## pl_schrottsammler.gd
## Ranged-Enemy. Wirft Schrottteile. Mittlere HP, mittlere Reichweite.
## Bei 50% HP: kurze Bewegungs-Panic (3s erhoehte Geschwindigkeit).
class_name PlSchrottsammler
extends EnemyBase

const PANIC_HP_THRESHOLD: float = 0.5
const PANIC_SPEED_MULT: float = 1.8
const PANIC_DURATION: float = 3.0

var _panicked: bool = false


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not _panicked and health_component and health_component.max_hp > 0.0:
		var hp_frac: float = health_component.current_hp / float(health_component.max_hp)
		if hp_frac <= PANIC_HP_THRESHOLD:
			_trigger_panic()


func _trigger_panic() -> void:
	_panicked = true
	move_speed_multiplier *= PANIC_SPEED_MULT
	if sprite:
		sprite.modulate = Color(1.2, 0.6, 0.2, 1.0)
	var tween := create_tween()
	tween.tween_interval(PANIC_DURATION)
	tween.tween_callback(_end_panic)


func _end_panic() -> void:
	move_speed_multiplier /= PANIC_SPEED_MULT
	if sprite:
		sprite.modulate = Color.WHITE

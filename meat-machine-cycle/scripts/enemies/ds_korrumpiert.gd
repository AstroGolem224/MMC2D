## ds_korrumpiert.gd
## Melee-Berserker. Bei unter 35% HP: Geschwindigkeit x2.5, Kontaktschaden +50%.
## Blinkt rot/blau bei Berserker-Aktivierung.
class_name DsKorrumpiert
extends EnemyBase

const BERSERK_HP_THRESHOLD: float = 0.35
const BERSERK_SPEED_MULT: float = 2.5
const BERSERK_DAMAGE_MULT: float = 1.5

var _berserk_active: bool = false


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if not _berserk_active and health_component and health_component.max_hp > 0.0:
		var hp_frac: float = health_component.current_hp / float(health_component.max_hp)
		if hp_frac <= BERSERK_HP_THRESHOLD:
			_activate_berserk()


func _activate_berserk() -> void:
	_berserk_active = true
	move_speed_multiplier *= BERSERK_SPEED_MULT
	outgoing_damage_multiplier *= BERSERK_DAMAGE_MULT
	if is_instance_valid(sprite):
		if SettingsManager and SettingsManager.get_reduced_motion():
			sprite.modulate = Color(0.6, 0.2, 1.0, 1.0)
		else:
			var tween := create_tween()
			tween.set_loops(20)
			tween.tween_property(sprite, "modulate", Color(1.0, 0.1, 0.3, 1.0), 0.12)
			tween.tween_property(sprite, "modulate", Color(0.0, 0.8, 1.0, 1.0), 0.12)
			tween.tween_callback(func():
				if is_instance_valid(sprite):
					sprite.modulate = Color(0.6, 0.2, 1.0, 1.0))

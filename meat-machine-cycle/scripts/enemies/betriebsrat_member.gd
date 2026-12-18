## betriebsrat_member.gd
## Betriebsrat-Mitglied — eines von 5. Nutzt TribunalMember-Mechanik (Dead-State + Revive).
## Erweitert um: Shared-Damage-Pool (Koordinator verteilt), Tagesordnungs-Tempo.

class_name BetriebsratMember
extends TribunalMember

## Gesetzt vom Koordinator — ob dieses Mitglied der aktive Sprecher ist.
var is_active_speaker: bool = false:
	set(v):
		if v == is_active_speaker:
			return
		is_active_speaker = v
		_on_speaker_changed()

var _speaker_speed_bonus: float = 0.5


func _on_speaker_changed() -> void:
	if is_active_speaker:
		move_speed_multiplier += _speaker_speed_bonus
		## Gruener Pulse — "an der Reihe"
		if sprite:
			var tw := create_tween()
			tw.tween_property(sprite, "modulate", Color(0.5, 1.0, 0.5, 1.0), 0.2)
			tw.tween_property(sprite, "modulate", Color.WHITE, 0.3)
	else:
		## Symmetrisch zum Apply (plain +=) — kein maxf-Clamp, sonst werden
		## aktive externe Slows (multiplier < 1.0) mit-geloescht.
		move_speed_multiplier -= _speaker_speed_bonus


func _on_died() -> void:
	if _permanently_dead or _in_dead_state:
		return
	if boss_ref and is_instance_valid(boss_ref):
		if boss_ref.on_member_died(self):
			_enter_dead_state()
			return
	_normal_death()

class_name PassiveClassifiedIntel
extends PassiveEffectBase
## Carmen — Classified Intel
## Nach 2s Stillstand: Stealth (+20% Speed). Bricht bei Waffenfeuer ab.

const STILL_THRESHOLD: float = 2.0
const SPEED_BONUS_FRAC: float = 0.20

var _still_timer: float = 0.0
var _stealthed: bool = false


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.weapon_fired.connect(_on_weapon_fired)


func process(delta: float) -> void:
	var moving := controller.get_movement_input().length() > 0.1
	if moving:
		_still_timer = 0.0
	elif not _stealthed:
		_still_timer += delta
		if _still_timer >= STILL_THRESHOLD:
			_apply_stealth()


func _on_weapon_fired(weapon: Node, _dir: Vector2) -> void:
	if weapon != null and EventBus:
		var owner_p := EventBus.resolve_player_from_source(weapon)
		if CoopManager and CoopManager.is_coop():
			if owner_p != controller:
				return
		elif owner_p != null and owner_p != controller:
			return
	_still_timer = 0.0
	_break_stealth()


func _apply_stealth() -> void:
	_stealthed = true
	stats.is_stealthed = true
	# Multiplikativ an-/abmelden: kommutiert mit Zonen-Slows (kantine_pfuetze etc.),
	# additive Beträge wuerden bei Überlappung den move_speed dauerhaft verfälschen.
	stats.move_speed *= 1.0 + SPEED_BONUS_FRAC


func _break_stealth() -> void:
	if not _stealthed:
		return
	_stealthed = false
	stats.is_stealthed = false
	stats.move_speed /= 1.0 + SPEED_BONUS_FRAC


func cleanup() -> void:
	_break_stealth()
	if EventBus and EventBus.weapon_fired.is_connected(_on_weapon_fired):
		EventBus.weapon_fired.disconnect(_on_weapon_fired)

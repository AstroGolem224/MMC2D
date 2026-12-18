class_name PassiveBeamten
extends PassiveEffectBase
## Klaus — Beamten-Mentalitaet
## Dash auf halbe Strecke (50% Distanz, gleiche Speed/I-Frames/CD).
## +20% Armor + +10% DMG nach 5s Stillstand.
## Bonus wird bei Bewegung oder erhaltenem Treffer sofort entfernt.

const STILL_THRESHOLD: float = 5.0
const ARMOR_BONUS_FRAC: float = 0.20
const DMG_BONUS_FRAC: float = 0.10
const DASH_DISTANCE_MULT: float = 0.5

var _still_timer: float = 0.0
var _bonus_active: bool = false
var _added_armor: float = 0.0
var _added_dmg: float = 0.0


func _on_passive_setup() -> void:
	controller.dash_distance_mult = DASH_DISTANCE_MULT
	if EventBus:
		EventBus.player_damaged.connect(_on_damaged)


func process(delta: float) -> void:
	var moving := controller.get_movement_input().length() > 0.1
	if moving:
		_still_timer = 0.0
		_remove_bonus()
	else:
		_still_timer += delta
		if _still_timer >= STILL_THRESHOLD and not _bonus_active:
			_apply_bonus()


func _on_damaged(_amount: float, _source: Node) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	_still_timer = 0.0
	_remove_bonus()


func _apply_bonus() -> void:
	_bonus_active = true
	_added_armor = stats.armor * ARMOR_BONUS_FRAC
	_added_dmg = stats.damage_multiplier * DMG_BONUS_FRAC
	stats.armor += _added_armor
	stats.damage_multiplier += _added_dmg
	if EventBus:
		EventBus.passive_bonus_gained.emit("BEAMTEN_MENTALITAET")

func _remove_bonus() -> void:
	if not _bonus_active:
		return
	_bonus_active = false
	stats.armor -= _added_armor
	stats.damage_multiplier -= _added_dmg
	_added_armor = 0.0
	_added_dmg = 0.0
	if EventBus:
		EventBus.passive_bonus_lost.emit("BEAMTEN_MENTALITAET")


func cleanup() -> void:
	_remove_bonus()
	controller.dash_distance_mult = 1.0
	if EventBus and EventBus.player_damaged.is_connected(_on_damaged):
		EventBus.player_damaged.disconnect(_on_damaged)

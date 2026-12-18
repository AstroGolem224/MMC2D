class_name PassiveDIYImplantate
extends PassiveEffectBase
## Roxy — DIY-Implantate
## Wenn HP < 40%: +30% Speed + +10% Crit-Chance.
## Bonus wird bei HP-Aenderung (Schaden/Heilung) aktualisiert.

const HP_THRESHOLD: float = 0.40
const SPEED_BONUS_FRAC: float = 0.30
const CRIT_BONUS: float = 0.10

var _bonus_active: bool = false


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.player_damaged.connect(_on_damaged)
		EventBus.player_healed.connect(_on_healed)
	_update_bonus()


func _on_damaged(_amount: float, _source: Node) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	_update_bonus()


func _on_healed(_amount: float) -> void:
	if EventBus and not EventBus.is_event_for_player(controller):
		return
	_update_bonus()


func _update_bonus() -> void:
	if not stats:
		return
	var below := stats.get_hp_percent() < HP_THRESHOLD
	if below and not _bonus_active:
		_apply_bonus()
	elif not below and _bonus_active:
		_remove_bonus(false)


func _apply_bonus() -> void:
	_bonus_active = true
	# Multiplikativ an-/abmelden: kommutiert mit Zonen-Slows (kantine_pfuetze etc.),
	# additive Beträge wuerden bei Überlappung den move_speed dauerhaft verfälschen.
	stats.move_speed *= 1.0 + SPEED_BONUS_FRAC
	stats.crit_chance += CRIT_BONUS


func _remove_bonus(force: bool = false) -> void:
	if not _bonus_active:
		return
	if not force and stats and stats.no_implant_malus:
		return  # Schwarzmarkt-Garantie: Malus deaktiviert
	_bonus_active = false
	stats.move_speed /= 1.0 + SPEED_BONUS_FRAC
	stats.crit_chance -= CRIT_BONUS


func cleanup() -> void:
	_remove_bonus(true)
	if EventBus:
		if EventBus.player_damaged.is_connected(_on_damaged):
			EventBus.player_damaged.disconnect(_on_damaged)
		if EventBus.player_healed.is_connected(_on_healed):
			EventBus.player_healed.disconnect(_on_healed)

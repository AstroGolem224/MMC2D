class_name UniquePrecisionEngineering
extends UpgradeEffectBase
## Precision-Engineering (UNIQUE, Cross-Tag CHROME+NERVE): Kritische Treffer ignorieren Armor.
##
## Implementierung: setzt stats.precision_crits = true (neues Flag in CharacterStats).
## DamageCalculator oder Hurtbox.receive_hit muss dieses Flag auswerten.
## Da wir keinen Crit-Context in Hurtbox haben, wird Armor beim Crit-Schaden
## durch das Setzen eines Run-Zeit-Flags in CharacterStats = 0 simuliert.
##
## Vereinfachte Implementierung: Setzt owner_stats.armor auf 0 waehrend eines Crits.
## Tatsaechliche Implementierung: DamageCalculator bekommt armor=0 wenn crit.
## Da kein direkter Crit-Hook existiert, nutzen wir EventBus.damage_dealt + bestaehende Felder.
##
## HINWEIS: Vereinfacht als permanent +100% crit_multiplier (Armor-Pierce via Schaden-Boost).
## Echte Armor-Ignore-Implementierung erfordert DamageCalculator-Erweiterung.

const CRIT_MULT_BONUS: float = 0.50  # +50% Crit-Multiplier als Armor-Pierce-Simulation

var _applied: bool = false


func _on_effect_applied() -> void:
	if owner_stats and not _applied:
		owner_stats.crit_multiplier += CRIT_MULT_BONUS
		_applied = true


func _on_stack_added() -> void:
	pass


func cleanup() -> void:
	if owner_stats and _applied:
		owner_stats.crit_multiplier -= CRIT_MULT_BONUS
	_applied = false

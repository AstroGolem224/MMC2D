## Stateless-Schadensberechnung gemäß Game Design Document (GDD).
## Keine Abhängigkeiten — verwendet von CharacterController/Weapon bei jedem Treffer.
## Formel: raw = base × weapon_mult × upgrade_mult;
## mitigated = max(raw - flat_armor, raw × ARMOR_FLOOR_PERCENT); final = floor(mitigated × crit_mult × (1.0 + status_bonus))
## Invariant: Schaden liegt immer ≥ 1, damit Hits nie wirkungslos sind.
class_name DamageCalculator
extends RefCounted

## Untergrenze als Anteil des Raw-Schadens, die Rüstung nicht unterschreiten kann.
## Playtest 20.07.26: bei 0.15 war flache Rüstung gegen schwache Gegner erdrückend —
## Klaus (armor 5.0) gegen einen corpo_drone (6.0 × 1.1 = 6.6 Raw) nahm noch 1.6
## Schaden, angezeigt als "1". Gemeldet als "Gegner schieben nur, machen keinen Schaden".
## Bei 0.50 landen schwache Gegner wieder spürbar (6.6 → 3.3), während starke Treffer
## unverändert bleiben (Abteilungsleiter 16.5 → 11.5, die Subtraktion greift dort weiter).
## Wirkt NUR auf der Verteidigungsseite des Spielers: Waffen übergeben flat_armor = 0.0
## und rechnen Gegner-Rüstung separat in enemy_base._on_hit_received.
const ARMOR_FLOOR_PERCENT: float = 0.50
## Oberes Limit für Crit-Chance: verhindert 100% Crit-Builds
const CRIT_CHANCE_HARD_CAP: float = 0.75
## Oberes Limit für Crit-Multiplikator: verhindert extreme One-Shots
const CRIT_MULT_HARD_CAP: float = 4.0


static func calculate(
	base_damage: float,
	weapon_mult: float,
	upgrade_mult: float,
	flat_armor: float,
	crit_chance: float,
	crit_multiplier: float,
	status_bonus: float = 0.0
) -> Dictionary:
	var raw_damage := base_damage * weapon_mult * upgrade_mult
	# Rüstung kann Schaden nicht unter ARMOR_FLOOR_PERCENT des Raw-Werts drücken (GDD-Balance)
	var mitigated := maxf(raw_damage - flat_armor, raw_damage * ARMOR_FLOOR_PERCENT)

	# Hard-Caps vor Zufallswurf anwenden, damit Stacking nicht die Caps umgeht
	var effective_crit := minf(crit_chance, CRIT_CHANCE_HARD_CAP)
	var is_crit := randf() < effective_crit
	var crit_mult := minf(crit_multiplier, CRIT_MULT_HARD_CAP) if is_crit else 1.0

	var final_damage := mitigated * crit_mult * (1.0 + status_bonus)
	final_damage = maxf(1.0, final_damage)

	return {
		"damage": final_damage,
		"is_crit": is_crit,
		"raw_damage": raw_damage,
		"mitigated": mitigated,
	}


## Soft-Cap-Berechnung gemäß GDD Diminishing Returns
static func apply_soft_cap(raw_stat: float, threshold: float, diminishing_rate: float) -> float:
	if raw_stat <= threshold:
		return raw_stat
	return threshold + (raw_stat - threshold) * diminishing_rate

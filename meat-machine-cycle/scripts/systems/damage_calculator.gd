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
	var s_base := maxf(0.0, base_damage) if is_finite(base_damage) else 1.0
	var s_wmult := maxf(0.0, weapon_mult) if is_finite(weapon_mult) else 1.0
	var s_umult := maxf(0.0, upgrade_mult) if is_finite(upgrade_mult) else 1.0
	var s_armor := maxf(0.0, flat_armor) if is_finite(flat_armor) else 0.0
	var s_crit_ch := clampf(crit_chance, 0.0, CRIT_CHANCE_HARD_CAP) if is_finite(crit_chance) else 0.0
	var s_crit_m := clampf(crit_multiplier, 1.0, CRIT_MULT_HARD_CAP) if is_finite(crit_multiplier) else 1.0
	var s_status := maxf(-0.99, status_bonus) if is_finite(status_bonus) else 0.0

	var raw_damage := s_base * s_wmult * s_umult
	if not is_finite(raw_damage):
		raw_damage = 1.0
	# Rüstung kann Schaden nicht unter ARMOR_FLOOR_PERCENT des Raw-Werts drücken (GDD-Balance)
	var mitigated := maxf(raw_damage - s_armor, raw_damage * ARMOR_FLOOR_PERCENT)

	# Hard-Caps vor Zufallswurf anwenden, damit Stacking nicht die Caps umgeht
	var is_crit := randf() < s_crit_ch
	var crit_mult := s_crit_m if is_crit else 1.0

	var final_damage := mitigated * crit_mult * (1.0 + s_status)
	final_damage = maxf(1.0, final_damage) if is_finite(final_damage) else 1.0

	return {
		"damage": final_damage,
		"is_crit": is_crit,
		"raw_damage": raw_damage,
		"mitigated": mitigated,
	}


## Soft-Cap-Berechnung gemäß GDD Diminishing Returns
static func apply_soft_cap(raw_stat: float, threshold: float, diminishing_rate: float) -> float:
	if not is_finite(raw_stat):
		return 0.0
	if not is_finite(threshold) or not is_finite(diminishing_rate):
		return raw_stat
	if raw_stat <= threshold:
		return raw_stat
	return threshold + (raw_stat - threshold) * diminishing_rate

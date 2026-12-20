class_name CharacterStats
extends RefCounted
## Spieler-Stats gemäß GDD. Wird vom CharacterController gehalten.
##
## Abhängigkeiten: CharacterData (init_from_character_data), DamageCalculator (Soft Caps).
## Verwendung: CharacterController.stats; States lesen get_effective_* für Bewegung/Schaden.
## Invariante: Soft Caps begrenzen effektive Werte, um Balance zu sichern.

# GD-REV P2.3 / GD-009 — HP-Authority:
#   max_hp:     Autorität für das abgeleitete Basis-Max (aus CharacterData + Upgrades).
#               HealthComponent.max_hp ist der Laufzeit-Spiegel (Setup + _on_stats_recalculated).
#   current_hp: DERIVED MIRROR. Laufzeit-Autorität ist HealthComponent.current_hp; der Controller
#               spiegelt nach Damage/Heal/Revive hierher zurück. NICHT direkt als Quelle schreiben.
var max_hp: float = 100.0
var current_hp: float = 100.0
## NaN-Guard: behaelt den letzten finiten Wert und loggt den Schreiber mit Stacktrace —
## korrumpierende Zonen-/Buff-Writer (bekannte Bug-Familie SWARM-BUG-46/49/52) werden
## damit beim naechsten Auftreten sofort sichtbar, statt als NaN-Position zu kaskadieren.
var move_speed: float = 105.0:
	set(value):
		if is_finite(value):
			move_speed = value
		else:
			push_error("CharacterStats.move_speed: nicht-finiter Wert %s verworfen (Writer siehe Stacktrace)" % value)
var base_move_speed: float = 105.0
var base_damage: float = 10.0
var armor: float = 5.0
## Bug #19 (2026-05-28): "Cyber-Organik" Unique und ähnliche temporäre Buffs
## addieren hier statt zur Base-`armor`. So kann der HUD die transiente Schicht
## als zweite Bar darstellen, ohne dass Base + Temp im UI vermischt werden.
var temp_armor: float = 0.0
var crit_chance: float = 0.10
var crit_multiplier: float = 1.5
var dodge_chance: float = 0.05
var damage_multiplier: float = 1.0
var attack_speed_multiplier: float = 1.0
var luck: float = 0.0
var xp_multiplier: float = 1.0
var magnet_multiplier: float = 1.0
var projectile_count: int = 1
var projectile_pierce: int = 0
var projectile_split: int = 0
var projectile_size_scale: float = 1.0
var aoe_size_scale: float = 1.0
var passive_ability_id: String = ""
var is_stealthed: bool = false
var revive_on_lethal: bool = false     ## Kaffeefass-Exzess: einmalige Wiederbelebung
var no_implant_malus: bool = false     ## Schwarzmarkt-Garantie: entfernt DIY-Malus
var accuracy_malus_deg: float = 0.0   ## Koffein-Implantat: zufaelliger Streuwinkel in Grad pro Schuss
var healing_multiplier: float = 1.0    ## YOLO Protocol: skaliert empfangene Heilung (z.B. 1/3)
var incoming_damage_multiplier: float = 1.0  ## SWARM-BUG-10: Debuff-Slot (z.B. Aktionaers-Projektion +30%)
var status_duration_multiplier: float = 1.0  ## VOLT 3er-Synergie: +50% Status-Effekt-Dauer pro Tier
var flesh_synergy_heal_per_kill: float = 0.0 ## FLESH 3er-Synergie: +2 HP Heilung pro Gegner-Kill pro Tier
var temp_attack_speed_mult: float = 1.0      ## Temporaerer Overclock-Shrine Buff (1.0 = inaktiv)
var temp_move_speed_mult: float = 1.0        ## Temporaerer Overclock-Shrine Buff (1.0 = inaktiv)
var temp_xp_mult: float = 1.0                ## Temporaerer Overclock-Shrine Buff (1.0 = inaktiv)

## Soft Caps (GDD Sektion 7)
const CRIT_CHANCE_SOFT_CAP: float = 0.50
const ATTACK_SPEED_SOFT_CAP: float = 0.80
const MOVE_SPEED_SOFT_CAP: float = 0.60
const DAMAGE_PERCENT_SOFT_CAP: float = 1.50
const ARMOR_SOFT_CAP: float = 40.0
const MAX_DODGE_CHANCE: float = 0.60

var source_character_data: CharacterData = null


func init_from_character_data(data: CharacterData) -> void:
	source_character_data = data
	max_hp = float(data.max_health)
	current_hp = max_hp
	move_speed = float(data.movement_speed)
	base_move_speed = float(data.movement_speed)
	base_damage = float(data.base_damage)
	crit_chance = data.crit_chance
	crit_multiplier = data.crit_multiplier
	dodge_chance = data.dodge_chance
	armor = data.armor
	damage_multiplier = data.passive_damage_mult
	luck = data.passive_luck
	xp_multiplier = data.passive_xp_mult
	passive_ability_id = data.passive_ability_id


func is_alive() -> bool:
	return current_hp > 0.0


func get_hp_percent() -> float:
	if not is_finite(max_hp) or max_hp <= 0.0 or not is_finite(current_hp):
		return 0.0
	return clampf(current_hp / max_hp, 0.0, 1.0)


func heal(amount: float) -> float:
	if not is_finite(amount) or amount <= 0.0:
		return 0.0
	var old_hp := current_hp if is_finite(current_hp) else 0.0
	current_hp = minf(max_hp, old_hp + amount)
	return current_hp - old_hp


func get_effective_crit_chance() -> float:
	return DamageCalculator.apply_soft_cap(crit_chance, CRIT_CHANCE_SOFT_CAP, 0.5)


func get_effective_dodge_chance() -> float:
	if not is_finite(dodge_chance):
		return 0.0
	return clampf(dodge_chance, 0.0, MAX_DODGE_CHANCE)


func get_effective_move_speed() -> float:
	var base := maxf(0.0, base_move_speed) if is_finite(base_move_speed) else 0.0
	var buff := clampf(temp_move_speed_mult, 0.1, 3.0) if is_finite(temp_move_speed_mult) else 1.0
	if not is_finite(move_speed):
		return base * buff
	var clamped_speed := maxf(0.0, move_speed)
	if base <= 0.0:
		return clamped_speed * buff
	var bonus_percent := (clamped_speed - base) / base
	if bonus_percent > MOVE_SPEED_SOFT_CAP:
		var effective_bonus := DamageCalculator.apply_soft_cap(bonus_percent, MOVE_SPEED_SOFT_CAP, 0.5)
		return maxf(0.0, base * (1.0 + effective_bonus) * buff)
	return clamped_speed * buff


func get_effective_armor() -> float:
	var a := armor if is_finite(armor) else 0.0
	var ta := temp_armor if is_finite(temp_armor) else 0.0
	return DamageCalculator.apply_soft_cap(maxf(0.0, a + ta), ARMOR_SOFT_CAP, 0.5)


func get_effective_damage() -> float:
	var bd := maxf(0.0, base_damage) if is_finite(base_damage) else 0.0
	var dm := maxf(0.0, damage_multiplier) if is_finite(damage_multiplier) else 1.0
	var raw := bd * dm
	var cap := bd * (1.0 + DAMAGE_PERCENT_SOFT_CAP)
	return maxf(0.0, DamageCalculator.apply_soft_cap(raw, cap, 0.5))


func get_effective_attack_speed() -> float:
	var asm := maxf(0.1, attack_speed_multiplier) if is_finite(attack_speed_multiplier) else 1.0
	var bonus := asm - 1.0
	var buff := clampf(temp_attack_speed_mult, 0.1, 3.0) if is_finite(temp_attack_speed_mult) else 1.0
	return maxf(0.1, (1.0 + DamageCalculator.apply_soft_cap(bonus, ATTACK_SPEED_SOFT_CAP, 0.5)) * buff)

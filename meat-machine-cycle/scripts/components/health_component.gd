class_name HealthComponent
extends Node
## Wiederverwendbare Health-Komponente für Spieler und Gegner.
##
## Abhängigkeiten: Keine.
## Verwendung: Als Child von CharacterBody2D; Hurtbox ruft über hit_received -> take_damage.

signal health_changed(old_value: float, new_value: float, max_hp: float)
signal died
## Wie died, trägt aber den Verursacher (Kill-Attribution / Multiplayer "killed by").
## Wird bei Tod ZUSÄTZLICH zu died emittiert; killer kann null sein (z.B. reiner Umgebungsschaden).
signal killed_by(killer: Node)
signal damage_taken(amount: float, source: Node)

@export var max_hp: float = 100.0

var current_hp: float
var is_dead: bool = false
var invincible: bool = false
## Letzter attribuierter Schadensverursacher ("killed by"). Nur durch nicht-null source
## aktualisiert, damit ein sourceloser DoT/Umgebungs-Tick keinen bekannten Angreifer löscht.
var last_damage_source: Node = null
## Optionaler Pre-Death-Hook. Liefert er bei HP<=0 true, wird der Tod abgefangen
## (kein died-Signal); der Handler muss die HP selbst wiederherstellen (z.B. Revive-Schild).
var revive_handler: Callable = Callable()


func _ready() -> void:
	current_hp = max_hp
	last_damage_source = null


## Liefert den letzten attribuierten Schadensverursacher (null wenn keiner bekannt).
func get_killer() -> Node:
	return last_damage_source


func take_damage(amount: float, source: Node = null) -> float:
	# Invariante: Tote/Invincible nehmen keinen Schaden; amount<=0 ignoriert
	if is_dead or invincible or amount <= 0.0:
		return 0.0
	# Koop: HP ist host-autoritativ. Clients mutieren NIE lokal — current_hp/Tod kommen
	# vom Host (RPC, Task 3). Im SP/auf dem Host läuft alles normal. Zentrale Schleuse →
	# deckt ALLE Routen (Projektil, DoT, AOE-Zone, Body-Collision) in einem Gate ab.
	if CoopManager.is_coop() and not CoopManager.is_host():
		return 0.0
	if source != null:
		last_damage_source = source
	var old_hp := current_hp
	current_hp = maxf(0.0, current_hp - amount)
	health_changed.emit(old_hp, current_hp, max_hp)
	damage_taken.emit(amount, source)
	if current_hp <= 0.0:
		if revive_handler.is_valid() and revive_handler.call():
			return amount
		is_dead = true
		killed_by.emit(last_damage_source)
		died.emit()
	return amount


func heal(amount: float) -> float:
	if is_dead or amount <= 0.0:
		return 0.0
	var old_hp := current_hp
	current_hp = minf(max_hp, current_hp + amount)
	var healed := current_hp - old_hp
	if healed > 0.0:
		health_changed.emit(old_hp, current_hp, max_hp)
	return healed


func get_hp_percent() -> float:
	if max_hp <= 0.0:
		return 0.0
	return clampf(current_hp / max_hp, 0.0, 1.0)


func set_max_hp(value: float, heal_to_full: bool = false) -> void:
	max_hp = value
	if heal_to_full:
		current_hp = max_hp
	else:
		current_hp = minf(current_hp, max_hp)


func set_hp_from_fraction(fraction: float) -> void:
	current_hp = clampf(fraction * max_hp, 0.0, max_hp)
	health_changed.emit(0.0, current_hp, max_hp)

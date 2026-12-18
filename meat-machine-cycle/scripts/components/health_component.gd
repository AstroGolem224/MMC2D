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


## Liefert den letzten attribuierten Schadensverursacher (null wenn keiner bekannt oder bereits freigegeben).
func get_killer() -> Node:
	return last_damage_source if is_instance_valid(last_damage_source) else null


func take_damage(amount: float, source: Node = null) -> float:
	# Invariante: Tote/Invincible nehmen keinen Schaden; non-finite oder amount<=0 ignoriert
	if is_dead or invincible or not is_finite(amount) or amount <= 0.0:
		return 0.0
	# Koop: HP ist host-autoritativ. Clients mutieren NIE lokal — current_hp/Tod kommen
	# vom Host (RPC, Task 3). Im SP/auf dem Host läuft alles normal. Zentrale Schleuse →
	# deckt ALLE Routen (Projektil, DoT, AOE-Zone, Body-Collision) in einem Gate ab.
	var ml := Engine.get_main_loop() as SceneTree
	if ml != null and ml.root != null:
		var cm := ml.root.get_node_or_null("CoopManager")
		if cm != null and cm.is_coop() and not cm.is_host():
			return 0.0
	var valid_src: Node = source if is_instance_valid(source) else null
	if valid_src != null:
		last_damage_source = valid_src
	var old_hp := current_hp if is_finite(current_hp) else max_hp
	current_hp = maxf(0.0, old_hp - amount)
	health_changed.emit(old_hp, current_hp, max_hp)
	damage_taken.emit(amount, valid_src)
	if current_hp <= 0.0:
		if revive_handler.is_valid() and revive_handler.call():
			return amount
		is_dead = true
		killed_by.emit(get_killer())
		died.emit()
	return amount


func heal(amount: float) -> float:
	if is_dead or not is_finite(amount) or amount <= 0.0:
		return 0.0
	var old_hp := current_hp if is_finite(current_hp) else 0.0
	current_hp = minf(max_hp, old_hp + amount)
	var healed := current_hp - old_hp
	if healed > 0.0:
		health_changed.emit(old_hp, current_hp, max_hp)
	return healed


func get_hp_percent() -> float:
	if not is_finite(max_hp) or max_hp <= 0.0 or not is_finite(current_hp):
		return 0.0
	return clampf(current_hp / max_hp, 0.0, 1.0)


func set_max_hp(value: float, heal_to_full: bool = false) -> void:
	if not is_finite(value) or value <= 0.0:
		return
	max_hp = value
	if heal_to_full:
		current_hp = max_hp
	else:
		current_hp = clampf(current_hp, 0.0, max_hp) if is_finite(current_hp) else max_hp


func set_hp_from_fraction(fraction: float) -> void:
	if not is_finite(fraction) or not is_finite(max_hp) or max_hp <= 0.0:
		return
	current_hp = clampf(clampf(fraction, 0.0, 1.0) * max_hp, 0.0, max_hp)
	health_changed.emit(0.0, current_hp, max_hp)

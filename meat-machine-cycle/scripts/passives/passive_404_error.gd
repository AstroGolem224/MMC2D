class_name Passive404Error
extends PassiveEffectBase
## Unit-404 — 404 Error
## Jede 4. Attacke: DMG x3 + kurzer Stun des getroffenen Gegners.
## weapon_fired feuert NACH _fire_impl (Schaden bereits berechnet), daher wird der
## Boost nach dem (ATTACK_CYCLE-1)ten Schuss pre-applyed, damit Schuss 4 mit x3 feuert.

const ATTACK_CYCLE: int = 4
const BURST_MULT: float = 3.0
const STUN_DURATION: float = 0.5

var _attack_count: int = 0
var _burst_flag: bool = false
var _stun_next_hit: bool = false


func _on_passive_setup() -> void:
	if EventBus:
		EventBus.weapon_fired.connect(_on_weapon_fired)
		EventBus.enemy_damaged.connect(_on_enemy_damaged)


func _on_weapon_fired(_weapon: Node, _direction: Vector2) -> void:
	if _burst_flag:
		# Burst-Schuss hat gerade gefeuert — Mult zuruecksetzen, Stun fuer Einschlag armen.
		# Multiplikativ rueckrechnen statt absoluten Wert restaurieren: additive Boni,
		# die zwischen Schuss 3 und 4 dazukamen (Rage-Compiler etc.), bleiben erhalten.
		_burst_flag = false
		_stun_next_hit = true
		stats.damage_multiplier /= BURST_MULT
		_attack_count = 0
		return
	_attack_count += 1
	if _attack_count >= ATTACK_CYCLE - 1:
		# 3. Schuss gefeuert → Boost jetzt aktiv, damit Schuss 4 mit x3 berechnet wird
		_burst_flag = true
		stats.damage_multiplier *= BURST_MULT


func _on_enemy_damaged(enemy: Node, _damage: float) -> void:
	if not _stun_next_hit:
		return
	_stun_next_hit = false
	if is_instance_valid(enemy) and enemy.has_method("stun"):
		enemy.stun(STUN_DURATION)


func cleanup() -> void:
	if _burst_flag:
		stats.damage_multiplier /= BURST_MULT
		_burst_flag = false
	_stun_next_hit = false
	if EventBus:
		if EventBus.weapon_fired.is_connected(_on_weapon_fired):
			EventBus.weapon_fired.disconnect(_on_weapon_fired)
		if EventBus.enemy_damaged.is_connected(_on_enemy_damaged):
			EventBus.enemy_damaged.disconnect(_on_enemy_damaged)

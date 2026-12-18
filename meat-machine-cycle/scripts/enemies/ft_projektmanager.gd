## ft_projektmanager.gd
## Buff-Aura: Passiv-Support-Enemy. Bewegt sich langsam Richtung Spieler.
## Staerkt benachbarte Gegner in einem Radius (Geschwindigkeit + ausgehender Schaden).
## Stirbt normal ohne spezielle Mechanik.

class_name FtProjektmanager
extends EnemyBase

const AURA_RADIUS: float = 200.0
const AURA_RADIUS_SQ: float = AURA_RADIUS * AURA_RADIUS
const AURA_SPEED_BONUS: float = 0.25
const AURA_DAMAGE_BONUS: float = 0.20
const AURA_PULSE_INTERVAL: float = 1.5

var _aura_timer: float = 0.0
var _aura_active_targets: Array = []


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	_aura_timer += delta
	if _aura_timer >= AURA_PULSE_INTERVAL:
		_aura_timer = 0.0
		_apply_aura_pulse()


func _exit_tree() -> void:
	_remove_aura_buffs()
	super._exit_tree()


func _remove_aura_buffs() -> void:
	for e_raw: Variant in _aura_active_targets:
		if is_instance_valid(e_raw) and e_raw is EnemyBase and e_raw != self:
			var e := e_raw as EnemyBase
			## Symmetrisch zum Apply (plain +=) — KEIN maxf-Clamp, der wuerde
			## aktive externe Debuffs (z.B. SLOWED-Status < 1.0) loeschen.
			e.move_speed_multiplier -= AURA_SPEED_BONUS
			e.outgoing_damage_multiplier -= AURA_DAMAGE_BONUS
	_aura_active_targets.clear()


func _apply_aura_pulse() -> void:
	_remove_aura_buffs()

	var enemies := EnemyQueryCache.get_enemies()
	for node_raw: Variant in enemies:
		if not is_instance_valid(node_raw) or node_raw == self or not (node_raw is EnemyBase):
			continue
		var e := node_raw as EnemyBase
		if global_position.distance_squared_to(e.global_position) <= AURA_RADIUS_SQ:
			e.move_speed_multiplier += AURA_SPEED_BONUS
			e.outgoing_damage_multiplier += AURA_DAMAGE_BONUS
			_aura_active_targets.append(e)


func _on_died() -> void:
	_remove_aura_buffs()
	super._on_died()

## cl_bandbreiten_vampir.gd
## Ranged Leech. Auf Treffer: Heilt sich um 2 HP, reduziert Spieler-Angriffsgeschwindigkeit um 10%.
## Debuff kumuliert nicht: max. eine aktive Instanz, wird beim Tod entfernt.
class_name ClBandbreitenVampir
extends EnemyBase

const HEAL_PER_HIT: float = 2.0
const ATTACK_SPEED_DRAIN: float = 0.10
const DEBUFF_DURATION: float = 3.0

var _player_stats: CharacterStats = null
var _debuff_timer: float = 0.0
var _debuff_active: bool = false


func _process(delta: float) -> void:
	super._process(delta)
	if CoopManager._active and not is_multiplayer_authority():
		return
	if _debuff_active:
		_debuff_timer -= delta
		if _debuff_timer <= 0.0:
			_remove_debuff()


func _exit_tree() -> void:
	_remove_debuff()
	super._exit_tree()


func on_projectile_hit_player(player: Node) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		return
	if health_component:
		health_component.heal(HEAL_PER_HIT)
	var st := player.get("stats") as CharacterStats
	if not st:
		return
	if _debuff_active and _player_stats != st:
		_remove_debuff()
	_player_stats = st
	if not _debuff_active:
		_player_stats.attack_speed_multiplier -= ATTACK_SPEED_DRAIN
		_debuff_active = true
	_debuff_timer = DEBUFF_DURATION


func _remove_debuff() -> void:
	if _debuff_active and is_instance_valid(_player_stats):
		_player_stats.attack_speed_multiplier += ATTACK_SPEED_DRAIN
	_debuff_active = false
	_player_stats = null


func _on_died() -> void:
	_remove_debuff()
	super._on_died()

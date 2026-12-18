## cl_ransomware_waechter.gd
## Melee-Debuffer. Bei Treffer: Reduziert Angriffstempo des Spielers für 4s um 30%.
## Stapelt nicht (erneuter Treffer verlängert nur den Timer).
class_name ClRansomwareWaechter
extends EnemyBase

const DEBUFF_DURATION: float = 4.0
const ATTACK_SPEED_PENALTY: float = 0.30

var _debuff_timer: float = 0.0
var _debuff_active: bool = false
var _player_stats: CharacterStats = null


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


func on_hitbox_hit_player(player: Node) -> void:
	if CoopManager._active and not is_multiplayer_authority():
		return
	var st = player.get("stats") as CharacterStats
	if not st:
		return
	if _debuff_active and _player_stats != st:
		_remove_debuff()
	_player_stats = st
	if not _debuff_active:
		_player_stats.attack_speed_multiplier -= ATTACK_SPEED_PENALTY
		_debuff_active = true
	_debuff_timer = DEBUFF_DURATION


func _remove_debuff() -> void:
	if _debuff_active and is_instance_valid(_player_stats):
		_player_stats.attack_speed_multiplier += ATTACK_SPEED_PENALTY
	_debuff_active = false
	_player_stats = null


func _on_died() -> void:
	_remove_debuff()
	super._on_died()

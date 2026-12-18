class_name UniqueHostileTakeover
extends UpgradeEffectBase
## Hostile Takeover (UNIQUE, General): Bosse droppen +2 Scrap + garantiertes EPIC+ in der
## naechsten Upgrade-Auswahl. Normale Gegner haben +15% HP.
##
## Implementierung:
## - Boss-Bonus: on_enemy_killed-Callback via UpgradeManager (kein direkter EventBus-Connect).
##   Setzt upgrade_manager.legendary_inject_pending = true → naechste generate_choices()
##   injiziert eine EPIC/LEGENDARY Karte garantiert.
## - HP-Malus: RunManager.enemy_hp_multiplier += 0.15, wave_arena_main liest das beim Spawn.

const EXTRA_SCRAP: int = 2
const ENEMY_HP_MALUS_PERCENT: float = 0.15

var _applied: bool = false


func _on_effect_applied() -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if RunManager and not _applied:
		RunManager.enemy_hp_multiplier += ENEMY_HP_MALUS_PERCENT
		_applied = true
		if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
			CoopManager.host_broadcast_run_state()


func _on_stack_added() -> void:
	pass


func on_enemy_killed(enemy: Node, _pos: Vector2) -> void:
	if CoopManager and not CoopManager.should_simulate():
		return
	if not is_instance_valid(enemy):
		return
	if not enemy.is_in_group("boss"):
		return
	if EventBus:
		EventBus.scrap_gained.emit(EXTRA_SCRAP)
	elif RunManager:
		RunManager.scrap += EXTRA_SCRAP
	if upgrade_manager:
		upgrade_manager.legendary_inject_pending = true


func cleanup() -> void:
	if CoopManager and not CoopManager.should_simulate():
		_applied = false
		return
	if RunManager and _applied:
		RunManager.enemy_hp_multiplier = maxf(0.1, RunManager.enemy_hp_multiplier - ENEMY_HP_MALUS_PERCENT)
		_applied = false
		if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
			CoopManager.host_broadcast_run_state()
	else:
		_applied = false

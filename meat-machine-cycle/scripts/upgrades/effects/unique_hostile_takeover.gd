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


func _on_effect_applied() -> void:
	if RunManager:
		RunManager.enemy_hp_multiplier += ENEMY_HP_MALUS_PERCENT


func _on_stack_added() -> void:
	pass


func on_enemy_killed(enemy: Node, _pos: Vector2) -> void:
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
	if RunManager:
		RunManager.enemy_hp_multiplier -= ENEMY_HP_MALUS_PERCENT

## Bio-Extraktor — Effekt-Script.
## Heilt den Spieler um HEAL_PER_KILL HP direkt bei jedem Gegner-Kill.
## Skaliert mit stack_count (mehrfaches Aufsammeln des Upgrades stapelt).
## Beschreibung in upgrade_manager.gd: "Jeder Kill heilt 1 HP sofort."
class_name OnKillHealEffect
extends UpgradeEffectBase

const HEAL_PER_KILL: float = 1.0


func on_enemy_killed(_enemy: Node, _enemy_position: Vector2) -> void:
	heal_player(HEAL_PER_KILL * stack_count)

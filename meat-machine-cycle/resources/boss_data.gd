@tool
## Boss-spezifische Erweiterung von EnemyData. Phasen, Enrage-Threshold, Abilities.
class_name BossData
extends EnemyData

@export_group("Boss")
@export var boss_phase: int = 1
@export var phase_count: int = 1
@export var enrage_hp_threshold: float = 0.3
@export var enrage_speed_mult: float = 1.5
@export var enrage_damage_mult: float = 1.5
@export var special_ability_ids: Array[String] = []
@export var intro_dialog_id: String = ""
@export var death_dialog_id: String = ""

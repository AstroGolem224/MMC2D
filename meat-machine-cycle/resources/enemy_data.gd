@tool
## Data-Driven Gegnerkonfiguration. Verhalten über behavior_type.
## scene_path verweist auf den Pfad der tatsächlichen Szene; wird per load() bei Bedarf instantiiert.
class_name EnemyData
extends Resource

enum BehaviorType {
	PATROL_CHASE,
	RANGED_BURST,
	TANK_SHIELD,
	SUICIDE,
	SUPPORT
}

@export var enemy_id: StringName = &""
@export var display_name: String = ""
@export var behavior_type: BehaviorType = BehaviorType.PATROL_CHASE
@export var max_health: float = 30.0
@export var damage_on_contact: float = 10.0
@export var move_speed: float = 80.0
@export var attack_range: float = 150.0
@export var attack_cooldown: float = 1.0
@export var experience_value: int = 1
@export var loot_weight: float = 1.0
## True = Elite-Gegner (droppt 1 Meatcoin beim Tod, siehe enemy_base._on_died).
@export var is_elite: bool = false
@export var scene_path: String
@export var projectile_scene: PackedScene

@export_group("Behavior Params")
@export var heal_amount: float = 0.0
@export var heal_radius: float = 0.0
@export var heal_cooldown: float = 0.0
@export var burst_count: int = 0
@export var burst_interval: float = 0.12
@export var projectile_speed: float = 0.0
@export var shield_hp: float = 0.0
@export var suicide_radius: float = 0.0
@export var suicide_damage: float = 0.0

@export_group("Documentation")
## Mechanik-Beschreibung aus der Entity Bible. Was der Gegner tut, wie er sich verhält, Trigger-Bedingungen.
@export_multiline var description: String = ""
## Original-Spec-Werte aus der Entity Bible (Referenz, wenn aktuelle Stats vom Balancing-Multiplikator abweichen).
@export_multiline var spec_stats: String = ""

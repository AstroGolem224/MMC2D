## EnemyMetadata — editable tags for a single enemy class.
## Faction (HUMAN/ROBOT/MIX) is NOT stored here — it lives in enemy_base.gd::enemy_category.
@tool
class_name EnemyMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String

@export_enum("melee", "ranged", "summoner", "support", "hazard", "mixed") var combat_type: int = 0
@export_enum("small", "medium", "large", "boss-sized") var size_class: int = 1
@export_enum("trash", "elite", "mini-boss") var difficulty_tier: int = 0

@export var tags: PackedStringArray
@export_multiline var notes: String

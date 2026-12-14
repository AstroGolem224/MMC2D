## BossMetadata — editable tags for a single boss class.
## Phase description is NOT stored — rendered live from the class-level ## doc comment.
@tool
class_name BossMetadata
extends Resource

@export var class_name_ref: StringName
@export var script_path: String
@export var scene_path: String
@export_enum("normal", "elite", "hauptboss", "final") var boss_tier: int = 0
@export var role_tags: PackedStringArray
@export_multiline var designer_notes: String

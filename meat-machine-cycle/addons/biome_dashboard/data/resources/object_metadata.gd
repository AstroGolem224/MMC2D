## ObjectMetadata — editable tags for a decoration PNG or destructible scene.
@tool
class_name ObjectMetadata
extends Resource

@export var id: StringName                  # decoration: filename-without-ext; destructible: class_name
@export_enum("decoration", "destructible") var kind: int = 0
@export var asset_path: String
@export_enum("small", "medium", "large") var size_class: int = 1
@export var tags: PackedStringArray
@export var home_biomes: PackedStringArray  # seeded from source folder at first scan
@export_multiline var notes: String

## SectionBase — parent class for every detail section.
## Every section gets a BiomeView dict and rebuilds itself on `set_biome(view)`.
@tool
class_name BiomeDashboardSectionBase
extends PanelContainer

var view: Dictionary = {}


func set_biome(v: Dictionary) -> void:
	view = v
	_rebuild()


func _rebuild() -> void:
	push_error("SectionBase._rebuild not overridden in %s" % get_script().resource_path)

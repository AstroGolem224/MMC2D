## BiomeDashboard — root Control for the Main-Screen tab.
## Wires list → detail selection.
@tool
class_name BiomeDashboardRoot
extends Control

const BiomeRepository := preload("res://addons/biome_dashboard/data/biome_repository.gd")

var repository: BiomeRepository

@onready var _list: BiomeListPanel = $Split/BiomeListPanel
@onready var _detail: BiomeDetailPanel = $Split/BiomeDetailPanel


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	custom_minimum_size = Vector2(0, 400)
	repository = BiomeRepository.new()
	_list.biome_selected.connect(_on_biome_selected)
	request_refresh()


func request_refresh() -> void:
	repository.refresh()
	_list.populate(repository.biomes)
	_detail.clear()
	print("[BiomeDashboard] %d biomes loaded." % repository.biomes.size())


func _on_biome_selected(id: StringName) -> void:
	var view := repository.get_biome(id)
	if view.is_empty():
		_detail.clear()
		return
	_detail.show_biome(view)

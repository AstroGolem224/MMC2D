## BiomeDetailPanel — right pane. Hosts section instances inside a ScrollContainer.
## Sections are added one-per-task. Task 9 ships with HeaderSection.
@tool
class_name BiomeDetailPanel
extends ScrollContainer

const HeaderSection := preload("res://addons/biome_dashboard/ui/sections/header_section.gd")
const BossesSection := preload("res://addons/biome_dashboard/ui/sections/bosses_section.gd")
const EnemiesSection := preload("res://addons/biome_dashboard/ui/sections/enemies_section.gd")
const DecorationsSection := preload("res://addons/biome_dashboard/ui/sections/decorations_section.gd")
const DestructiblesSection := preload("res://addons/biome_dashboard/ui/sections/destructibles_section.gd")
const SoundtrackSection := preload("res://addons/biome_dashboard/ui/sections/soundtrack_section.gd")
const FloorSection := preload("res://addons/biome_dashboard/ui/sections/floor_section.gd")
const ExportSection := preload("res://addons/biome_dashboard/ui/sections/export_section.gd")

var _vbox: VBoxContainer
var _sections: Array = []


func _ready() -> void:
	_vbox = VBoxContainer.new()
	_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_vbox.add_theme_constant_override("separation", 12)
	add_child(_vbox)
	_build_sections()


func _build_sections() -> void:
	_sections.clear()
	for script in [HeaderSection, BossesSection, EnemiesSection,
				DecorationsSection, DestructiblesSection,
				SoundtrackSection, FloorSection, ExportSection]:
		var section = script.new()
		section.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_vbox.add_child(section)
		_sections.append(section)


func show_biome(view: Dictionary) -> void:
	for section in _sections:
		section.set_biome(view)


func clear() -> void:
	for section in _sections:
		section.set_biome({})

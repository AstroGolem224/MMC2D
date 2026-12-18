## Biome Dashboard — EditorPlugin entry.
## Registers a Main-Screen tab with the dashboard UI.
@tool
extends EditorPlugin

const DASHBOARD_SCENE := preload("res://addons/biome_dashboard/ui/biome_dashboard.tscn")

var _dashboard: Control


func _enter_tree() -> void:
	_dashboard = DASHBOARD_SCENE.instantiate()
	_dashboard.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_dashboard.size_flags_vertical = Control.SIZE_EXPAND_FILL
	EditorInterface.get_editor_main_screen().add_child(_dashboard)
	_dashboard.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dashboard.hide()


func _exit_tree() -> void:
	if is_instance_valid(_dashboard):
		if _dashboard.get_parent() != null:
			_dashboard.get_parent().remove_child(_dashboard)
		_dashboard.queue_free()
	_dashboard = null


func _has_main_screen() -> bool:
	return true


func _make_visible(visible: bool) -> void:
	if is_instance_valid(_dashboard):
		_dashboard.visible = visible


func _get_plugin_name() -> String:
	return "Biome Dashboard"


func _get_plugin_icon() -> Texture2D:
	return EditorInterface.get_base_control().get_theme_icon("Node", "EditorIcons")

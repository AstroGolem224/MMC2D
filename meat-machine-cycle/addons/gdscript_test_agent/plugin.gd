@tool
extends EditorPlugin
## Registriert das GDScript Test Agent-Dock im Editor.

var _dock: Control


func _enter_tree() -> void:
	var dock_script: GDScript = load("res://addons/gdscript_test_agent/agent_dock.gd") as GDScript
	if dock_script == null:
		push_error("GDScript Test Agent: agent_dock.gd konnte nicht geladen werden.")
		return
	_dock = dock_script.new()
	if _dock is Control:
		_dock.set_meta("editor_interface", get_editor_interface())
		if _dock.get("editor_interface") != null:
			_dock.editor_interface = get_editor_interface()
		add_control_to_bottom_panel(_dock, "GDScript Test Agent")


func _exit_tree() -> void:
	if _dock != null:
		remove_control_from_bottom_panel(_dock)
		_dock.queue_free()
		_dock = null

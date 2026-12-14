@tool
extends Control
## Dock-Inhalt für den GDScript Test Agent.
## Zeigt Godot-Pfad, Skript-Pfad, Run-Button und Ausgabe.

const CONFIG_PATH: String = "user://gdscript_test_agent.cfg"

var editor_interface: EditorInterface

var _godot_path_edit: LineEdit
var _script_path_edit: LineEdit
var _output: TextEdit
var _run_button: Button
var _status_label: Label
var _check_thread: Thread


func _ready() -> void:
	custom_minimum_size.y = 220
	_build_ui()
	_load_config()


func _build_ui() -> void:
	var margin: MarginContainer = MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	add_child(margin)

	var vbox: VBoxContainer = VBoxContainer.new()
	vbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.add_child(vbox)

	var title: Label = Label.new()
	title.text = "GDScript Test Agent"
	title.add_theme_font_size_override("font_size", 16)
	vbox.add_child(title)

	# Godot-Binary
	var h_godot: HBoxContainer = HBoxContainer.new()
	vbox.add_child(h_godot)
	var lbl_godot: Label = Label.new()
	lbl_godot.text = "Godot:"
	lbl_godot.custom_minimum_size.x = 60.0
	h_godot.add_child(lbl_godot)
	_godot_path_edit = LineEdit.new()
	_godot_path_edit.placeholder_text = "Pfad zur Godot-Binary (leer = diese Instanz)"
	_godot_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_godot.add_child(_godot_path_edit)
	var btn_browse_godot: Button = Button.new()
	btn_browse_godot.text = "..."
	btn_browse_godot.pressed.connect(_on_browse_godot)
	h_godot.add_child(btn_browse_godot)

	# Skript
	var h_script: HBoxContainer = HBoxContainer.new()
	vbox.add_child(h_script)
	var lbl_script: Label = Label.new()
	lbl_script.text = "Skript:"
	lbl_script.custom_minimum_size.x = 60.0
	h_script.add_child(lbl_script)
	_script_path_edit = LineEdit.new()
	_script_path_edit.placeholder_text = "res://pfad/zum/skript.gd"
	_script_path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_script.add_child(_script_path_edit)
	var btn_current: Button = Button.new()
	btn_current.text = "Aktuelles"
	btn_current.tooltip_text = "Aktuell geöffnetes Skript im Editor setzen"
	btn_current.pressed.connect(_on_use_current_script)
	h_script.add_child(btn_current)

	# Run + Befehl kopieren
	var h_buttons: HBoxContainer = HBoxContainer.new()
	vbox.add_child(h_buttons)
	_run_button = Button.new()
	_run_button.text = "Check (--check-only)"
	_run_button.pressed.connect(_on_run_check)
	h_buttons.add_child(_run_button)
	var btn_copy: Button = Button.new()
	btn_copy.text = "Befehl kopieren"
	btn_copy.tooltip_text = "Kopiert den Check-Befehl in die Zwischenablage (für Cursor/Terminal)."
	btn_copy.pressed.connect(_on_copy_command)
	h_buttons.add_child(btn_copy)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_color_override("font_color", Color.DARK_GRAY)
	vbox.add_child(_status_label)

	var hint: Label = Label.new()
	hint.text = "Cursor: Regel \"GDScript Test & Fix Agent\" nutzen oder Befehl einfügen → Agent verbessert Code bis Check durchläuft."
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color.DARK_GRAY)
	hint.add_theme_font_size_override("font_size", 11)
	vbox.add_child(hint)

	# Ausgabe
	var lbl_out: Label = Label.new()
	lbl_out.text = "Ausgabe:"
	vbox.add_child(lbl_out)
	_output = TextEdit.new()
	_output.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_output.editable = false
	_output.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	vbox.add_child(_output)


func _load_config() -> void:
	if not FileAccess.file_exists(CONFIG_PATH):
		return
	var f: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.READ)
	if f == null:
		return
	_godot_path_edit.text = f.get_line()
	f.close()


func _save_config() -> void:
	var f: FileAccess = FileAccess.open(CONFIG_PATH, FileAccess.WRITE)
	if f == null:
		return
	f.store_line(_godot_path_edit.text.strip_edges())
	f.close()


func _on_browse_godot() -> void:
	var fd: EditorFileDialog = EditorFileDialog.new()
	fd.file_mode = EditorFileDialog.FILE_MODE_OPEN_FILE
	fd.access = EditorFileDialog.ACCESS_FILESYSTEM
	fd.title = "Godot-Binary wählen"
	fd.add_filter("*.exe", "Windows executable")
	fd.add_filter("Godot*", "Godot")
	fd.add_filter("*", "All files")
	add_child(fd)
	fd.file_selected.connect(_on_godot_path_selected)
	fd.popup_centered_ratio(0.5)


func _on_godot_path_selected(path: String) -> void:
	_godot_path_edit.text = path
	_save_config()


func _get_check_command() -> String:
	var script_path: String = _script_path_edit.text.strip_edges()
	if script_path.is_empty():
		return ""
	if not script_path.begins_with("res://"):
		script_path = "res://" + script_path
	var godot_path: String = _godot_path_edit.text.strip_edges()
	if godot_path.is_empty():
		godot_path = OS.get_executable_path()
	var project_path: String = ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	# Pfade mit Leerzeichen in Anführungszeichen
	var godot_q: String = "\"%s\"" % godot_path if godot_path.contains(" ") else godot_path
	var project_q: String = "\"%s\"" % project_path if project_path.contains(" ") else project_path
	return "%s --path %s --script %s --check-only" % [godot_q, project_q, script_path]


func _on_copy_command() -> void:
	var cmd: String = _get_check_command()
	if cmd.is_empty():
		_status_label.text = "Skript-Pfad angeben, dann Befehl kopieren."
		return
	DisplayServer.clipboard_set(cmd)
	_status_label.text = "Befehl in Zwischenablage kopiert."
	_status_label.add_theme_color_override("font_color", Color.DARK_GRAY)


func _on_use_current_script() -> void:
	if editor_interface == null:
		_status_label.text = "Editor-Interface nicht gesetzt (Plugin?)."
		return
	var script_editor: ScriptEditor = editor_interface.get_script_editor()
	if script_editor == null:
		_status_label.text = "Script-Editor nicht verfügbar."
		return
	var current: Script = script_editor.get_current_script()
	if current == null:
		_status_label.text = "Kein Skript geöffnet."
		return
	_script_path_edit.text = current.resource_path
	_status_label.text = "Skript gesetzt: %s" % current.resource_path


func _on_run_check() -> void:
	var script_path: String = _script_path_edit.text.strip_edges()
	if script_path.is_empty():
		_status_label.text = "Bitte Skript-Pfad angeben (res://...)."
		return
	if not script_path.begins_with("res://"):
		script_path = "res://" + script_path
	_script_path_edit.text = script_path

	var godot_path: String = _godot_path_edit.text.strip_edges()
	if godot_path.is_empty():
		godot_path = OS.get_executable_path()
	_save_config()

	var project_path: String = ProjectSettings.globalize_path("res://").trim_suffix("/").trim_suffix("\\")
	var args: PackedStringArray = PackedStringArray([
		"--path", project_path,
		"--script", script_path,
		"--check-only"
	])

	_run_button.disabled = true
	_status_label.text = "Check läuft..."
	_output.text = ""

	if _check_thread != null and _check_thread.is_started():
		_check_thread.wait_to_finish()
	_check_thread = Thread.new()
	_check_thread.start(_thread_run_check.bind(godot_path, args))


func _thread_run_check(godot_path: String, args: PackedStringArray) -> void:
	var output: Array = []
	var read_stderr: bool = true
	var exit_code: int = OS.execute(godot_path, args, output, read_stderr, false)
	var text: String = "\n".join(output)
	call_deferred("_on_check_finished", exit_code, text)


func _on_check_finished(exit_code: int, output_text: String) -> void:
	if _check_thread != null and _check_thread.is_started():
		_check_thread.wait_to_finish()
		_check_thread = null

	_run_button.disabled = false
	_output.text = output_text
	if exit_code == 0:
		_status_label.text = "Check OK (Exit 0)."
		_status_label.add_theme_color_override("font_color", Color.GREEN)
	else:
		_status_label.text = "Check fehlgeschlagen (Exit %d)." % exit_code
		_status_label.add_theme_color_override("font_color", Color.RED)

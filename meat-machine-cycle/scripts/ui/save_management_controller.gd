## Save-Verwaltung — Overlay-Panel mit Reset / Export / Import (Feature SAVE 2026-06-04).
## Selbst-bauend (kein .tscn), instanziiert via SaveManagementPanel.new() durch das
## Hauptmenü — analog CreditsScreen. ESC oder "Zurück" schließt das Panel.
## Destruktive Aktionen (Reset/Import) sind durch ConfirmationDialog abgesichert;
## Export/Import nutzen einen nativen FileDialog. Feedback über ein Status-Label.
class_name SaveManagementPanel
extends CanvasLayer

const ICELAND := preload("res://assets/fonts/iceland_regular.ttf")
const SaveTransfer := preload("res://scripts/core/save_transfer.gd")

const CYAN  := Color(0.051, 0.910, 0.961, 1.0)
const RED   := Color(1.0, 0.45, 0.45, 1.0)
const GREEN := Color(0.45, 0.95, 0.55, 1.0)
const TEXT  := Color(0.824, 0.933, 0.961, 1.0)

signal closed

var _status: Label
var _export_dialog: FileDialog
var _import_dialog: FileDialog
var _reset_confirm: ConfirmationDialog
var _import_confirm: ConfirmationDialog
var _pending_import_path: String = ""


func _t(key: String) -> String:
	return Loc.t(key) if Loc else key


func _ready() -> void:
	layer = 80
	_build_ui()
	_build_dialogs()
	_connect_meta_signals()


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.0, 0.0, 0.0, 0.78)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.05, 0.09, 0.97)
	sb.border_color = CYAN
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 36.0
	sb.content_margin_right = 36.0
	sb.content_margin_top = 28.0
	sb.content_margin_bottom = 28.0
	panel.add_theme_stylebox_override("panel", sb)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.custom_minimum_size = Vector2(440.0, 0.0)
	panel.add_child(vbox)

	var title := Label.new()
	title.add_theme_font_override("font", ICELAND)
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", CYAN)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = _t("MENU_SAVE_MGMT")
	vbox.add_child(title)

	vbox.add_child(_make_separator())

	vbox.add_child(_make_button(_t("SAVE_EXPORT"), CYAN, _on_export_pressed))
	vbox.add_child(_make_button(_t("SAVE_IMPORT"), CYAN, _on_import_pressed))
	vbox.add_child(_make_button(_t("SAVE_RESET"), RED, _on_reset_pressed))

	_status = Label.new()
	_status.add_theme_font_override("font", ICELAND)
	_status.add_theme_font_size_override("font_size", 16)
	_status.add_theme_color_override("font_color", TEXT)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(440.0, 24.0)
	_status.text = ""
	vbox.add_child(_status)

	vbox.add_child(_make_separator())

	var back := _make_button(_t("SAVE_BACK"), TEXT, _close)
	vbox.add_child(back)
	back.call_deferred("grab_focus")


func _make_separator() -> HSeparator:
	var sep := HSeparator.new()
	sep.add_theme_color_override("color", Color(CYAN.r, CYAN.g, CYAN.b, 0.2))
	return sep


func _make_button(text: String, color: Color, handler: Callable) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_override("font", ICELAND)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", color)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_focus_color", Color.WHITE)
	btn.pressed.connect(handler)
	if SFX:
		btn.focus_entered.connect(func() -> void:
			if SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0))
		btn.mouse_entered.connect(func() -> void:
			if SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0))
	return btn


func _build_dialogs() -> void:
	var filter: PackedStringArray = PackedStringArray(["*.mmcsave ; " + _t("SAVE_FILE_FILTER")])

	_export_dialog = FileDialog.new()
	_export_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_export_dialog.file_mode = FileDialog.FILE_MODE_SAVE_FILE
	_export_dialog.use_native_dialog = true
	_export_dialog.filters = filter
	_export_dialog.title = _t("SAVE_DLG_EXPORT")
	_export_dialog.current_file = _default_export_filename()
	_export_dialog.file_selected.connect(_on_export_path_chosen)
	add_child(_export_dialog)

	_import_dialog = FileDialog.new()
	_import_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_import_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_import_dialog.use_native_dialog = true
	_import_dialog.filters = filter
	_import_dialog.title = _t("SAVE_DLG_IMPORT")
	_import_dialog.file_selected.connect(_on_import_path_chosen)
	add_child(_import_dialog)

	_reset_confirm = ConfirmationDialog.new()
	_reset_confirm.dialog_text = _t("SAVE_CONFIRM_RESET")
	_reset_confirm.confirmed.connect(_do_reset)
	add_child(_reset_confirm)

	_import_confirm = ConfirmationDialog.new()
	_import_confirm.dialog_text = _t("SAVE_CONFIRM_IMPORT")
	_import_confirm.confirmed.connect(_do_import)
	add_child(_import_confirm)


func _default_export_filename() -> String:
	var stamp := Time.get_datetime_string_from_system(false, false).replace(":", "").replace(" ", "_").replace("-", "")
	return "mmc_save_%s.mmcsave" % stamp


func _connect_meta_signals() -> void:
	if not MetaProgression:
		return
	MetaProgression.save_exported.connect(_on_save_exported)
	MetaProgression.save_export_failed.connect(_on_save_export_failed)
	MetaProgression.save_imported.connect(_on_save_imported)
	MetaProgression.save_import_failed.connect(_on_save_import_failed)
	MetaProgression.save_was_reset.connect(_on_save_was_reset)


# ─── Aktionen ───────────────────────────────────────────────────────────────

func _on_export_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_export_dialog.current_file = _default_export_filename()
	_export_dialog.popup_centered_ratio(0.6)


func _on_export_path_chosen(path: String) -> void:
	if MetaProgression:
		MetaProgression.export_save(path)


func _on_import_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_import_dialog.popup_centered_ratio(0.6)


func _on_import_path_chosen(path: String) -> void:
	_pending_import_path = path
	_import_confirm.popup_centered()


func _do_import() -> void:
	if MetaProgression and not _pending_import_path.is_empty():
		MetaProgression.import_save(_pending_import_path)
	_pending_import_path = ""


func _on_reset_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_reset_confirm.popup_centered()


func _do_reset() -> void:
	if MetaProgression:
		MetaProgression.reset_save()


# ─── Feedback ────────────────────────────────────────────────────────────────

func _set_status(text: String, color: Color) -> void:
	_status.add_theme_color_override("font_color", color)
	_status.text = text


func _on_save_exported(_path: String) -> void:
	_set_status(_t("SAVE_MSG_EXPORT_OK"), GREEN)


func _on_save_export_failed(_code: int) -> void:
	_set_status(_t("SAVE_ERR_WRITE"), RED)


func _on_save_imported(_path: String) -> void:
	_set_status(_t("SAVE_MSG_IMPORT_OK"), GREEN)


func _on_save_import_failed(code: int) -> void:
	_set_status(_import_error_text(code), RED)


func _on_save_was_reset() -> void:
	_set_status(_t("SAVE_MSG_RESET_OK"), GREEN)


func _import_error_text(code: int) -> String:
	match code:
		SaveTransfer.ImportResult.FILE_NOT_FOUND: return _t("SAVE_ERR_FILE_NOT_FOUND")
		SaveTransfer.ImportResult.READ_FAILED:    return _t("SAVE_ERR_READ")
		SaveTransfer.ImportResult.BAD_MAGIC:      return _t("SAVE_ERR_BAD_MAGIC")
		SaveTransfer.ImportResult.VERSION_TOO_NEW: return _t("SAVE_ERR_VERSION_TOO_NEW")
		SaveTransfer.ImportResult.CHECKSUM_MISMATCH: return _t("SAVE_ERR_CHECKSUM")
		SaveTransfer.ImportResult.INTEGRITY_FAILED: return _t("SAVE_ERR_INTEGRITY")
		SaveTransfer.ImportResult.WRITE_FAILED:   return _t("SAVE_ERR_WRITE")
		_: return _t("SAVE_ERR_READ")


# ─── Schließen ───────────────────────────────────────────────────────────────

func _close() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	closed.emit()
	queue_free()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()

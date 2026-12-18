## Save-Verwaltung — Pixelart-Terminal-Overlay fuer Reset / Export / Import (MMC2D v0.4).
## Selbst-bauend (kein .tscn), instanziiert via SaveManagementPanel.new() durch das
## Hauptmenue — analog CreditsScreen. ESC oder "Zurueck" schliesst das Panel.
## Destruktive Aktionen (Reset/Import) sind durch PixelMenuStyle ConfirmationDialog abgesichert;
## Export/Import nutzen einen nativen FileDialog. Feedback ueber eingelassenes Status-Inset.
class_name SaveManagementPanel
extends CanvasLayer

const SaveTransfer := preload("res://scripts/core/save_transfer.gd")

signal closed

var _status: Label
var _export_dialog: FileDialog
var _import_dialog: FileDialog
var _reset_confirm: ConfirmationDialog
var _import_confirm: ConfirmationDialog
var _pending_import_path: String = ""
var _buttons: Array[Button] = []


func _t(key: String) -> String:
	return Loc.t(key) if Loc else key


func _ready() -> void:
	layer = 80
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	_build_dialogs()
	_connect_meta_signals()


func _exit_tree() -> void:
	if not MetaProgression:
		return
	if MetaProgression.save_exported.is_connected(_on_save_exported):
		MetaProgression.save_exported.disconnect(_on_save_exported)
	if MetaProgression.save_export_failed.is_connected(_on_save_export_failed):
		MetaProgression.save_export_failed.disconnect(_on_save_export_failed)
	if MetaProgression.save_imported.is_connected(_on_save_imported):
		MetaProgression.save_imported.disconnect(_on_save_imported)
	if MetaProgression.save_import_failed.is_connected(_on_save_import_failed):
		MetaProgression.save_import_failed.disconnect(_on_save_import_failed)
	if MetaProgression.save_was_reset.is_connected(_on_save_was_reset):
		MetaProgression.save_was_reset.disconnect(_on_save_was_reset)


func _build_ui() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.015, 0.022, 0.036, 0.84)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(backdrop)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.name = "SaveTerminalPanel"
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(32.0, 26.0))
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.custom_minimum_size = Vector2(560.0, 0.0)
	panel.add_child(vbox)

	vbox.add_child(PixelMenuStyle.make_hazard_bar(12.0))

	var tag := Label.new()
	tag.text = "// MEAT CORP · DATENARCHIV //"
	tag.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	tag.add_theme_font_size_override("font_size", 14)
	tag.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(tag)

	var title := Label.new()
	title.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.text = _t("MENU_SAVE_MGMT").to_upper()
	vbox.add_child(title)

	vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.30)))

	_buttons.clear()
	var btn_export := _make_button(_t("SAVE_EXPORT"), &"cyan", _on_export_pressed)
	var btn_import := _make_button(_t("SAVE_IMPORT"), &"amber", _on_import_pressed)
	var btn_reset  := _make_button(_t("SAVE_RESET"), &"danger", _on_reset_pressed)
	vbox.add_child(btn_export)
	vbox.add_child(btn_import)
	vbox.add_child(btn_reset)

	var status_box := PanelContainer.new()
	status_box.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	status_box.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(18.0, 14.0))
	vbox.add_child(status_box)

	_status = Label.new()
	_status.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_status.add_theme_font_size_override("font_size", 15)
	_status.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL)
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status.custom_minimum_size = Vector2(480.0, 26.0)
	_status.text = "// BEREIT · FORMAT: .MMCSAVE //"
	status_box.add_child(_status)

	vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.24)))

	var back := _make_button(_t("SAVE_BACK"), &"cyan", _close)
	vbox.add_child(back)

	var hint := Label.new()
	hint.text = "[W/S] AUSWAHL  ·  [SPACE / ENTER] BESTAETIGEN  ·  [ESC] ZURUECK"
	hint.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	hint.add_theme_font_size_override("font_size", 12)
	hint.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(hint)

	_wire_focus_chain()
	back.call_deferred("grab_focus")


func _wire_focus_chain() -> void:
	for i in _buttons.size():
		var prev_b := _buttons[(i - 1 + _buttons.size()) % _buttons.size()]
		var next_b := _buttons[(i + 1) % _buttons.size()]
		_buttons[i].focus_neighbor_top = prev_b.get_path()
		_buttons[i].focus_neighbor_bottom = next_b.get_path()


func _make_button(text: String, variant: StringName, handler: Callable) -> Button:
	var btn := Button.new()
	btn.text = text.to_upper()
	PixelMenuStyle.apply_pixel_button(btn, variant, 18, 56.0)
	btn.pressed.connect(handler)
	if SFX:
		btn.focus_entered.connect(func() -> void:
			if SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0))
		btn.mouse_entered.connect(func() -> void:
			if SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0))
	_buttons.append(btn)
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
	_reset_confirm.title = _t("SAVE_RESET")
	_reset_confirm.dialog_text = _t("SAVE_CONFIRM_RESET")
	_reset_confirm.confirmed.connect(_do_reset)
	PixelMenuStyle.apply_pixel_dialog_theme(_reset_confirm)
	add_child(_reset_confirm)

	_import_confirm = ConfirmationDialog.new()
	_import_confirm.title = _t("SAVE_IMPORT")
	_import_confirm.dialog_text = _t("SAVE_CONFIRM_IMPORT")
	_import_confirm.confirmed.connect(_do_import)
	PixelMenuStyle.apply_pixel_dialog_theme(_import_confirm)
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
	_set_status(_t("SAVE_MSG_EXPORT_OK"), PixelMenuStyle.COL_GREEN_BRIGHT)


func _on_save_export_failed(_code: int) -> void:
	_set_status(_t("SAVE_ERR_WRITE"), PixelMenuStyle.COL_DANGER)


func _on_save_imported(_path: String) -> void:
	_set_status(_t("SAVE_MSG_IMPORT_OK"), PixelMenuStyle.COL_GREEN_BRIGHT)


func _on_save_import_failed(code: int) -> void:
	_set_status(_import_error_text(code), PixelMenuStyle.COL_DANGER)


func _on_save_was_reset() -> void:
	_set_status(_t("SAVE_MSG_RESET_OK"), PixelMenuStyle.COL_GREEN_BRIGHT)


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


# ─── Schliessen ──────────────────────────────────────────────────────────────

func _close() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	closed.emit()
	queue_free()


func _has_open_dialog() -> bool:
	for dlg: Variant in [_export_dialog, _import_dialog, _reset_confirm, _import_confirm]:
		if is_instance_valid(dlg) and (dlg as Window).visible:
			return true
	return false


func _unhandled_input(event: InputEvent) -> void:
	if _has_open_dialog() or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_close()
		return
	if event is InputEventKey and event.pressed and not (event as InputEventKey).echo and not _buttons.is_empty():
		var kc := (event as InputEventKey).keycode
		if kc == KEY_W or kc == KEY_S:
			var cur := 0
			for i in _buttons.size():
				if _buttons[i].has_focus():
					cur = i
					break
			var nxt := (cur + (1 if kc == KEY_S else -1) + _buttons.size()) % _buttons.size()
			_buttons[nxt].grab_focus()
			get_viewport().set_input_as_handled()

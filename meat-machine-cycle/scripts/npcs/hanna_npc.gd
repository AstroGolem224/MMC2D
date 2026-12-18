## Hanna aus der Buchhaltung — Safe-Zone NPC.
## Bietet Upgrade-Reroll fuer 10 Scrap an (max 3x pro Run).
## Emittiert EventBus.npc_reroll_requested — main.gd reagiert mit neuen Upgrade-Choices.

class_name HannaNpc
extends NpcBase

const MAX_REROLLS: int = 3
const SCRAP_COST: int = 10
const NPC_COLOR := Color(0.2, 0.85, 0.95, 1.0)

var _dialog_panel: PanelContainer = null


func _ready() -> void:
	npc_display_name = "Hanna (Buchhaltung)"
	super._ready()


func _create_visual() -> void:
	var icon := ColorRect.new()
	icon.color = Color(0.1, 0.3, 0.5, 0.9)
	icon.custom_minimum_size = Vector2(32, 40)
	icon.position = Vector2(-16, -40)
	add_child(icon)

	var label := Label.new()
	label.text = "H"
	label.add_theme_font_size_override("font_size", 22)
	label.add_theme_color_override("font_color", NPC_COLOR)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.position = Vector2(-16, -40)
	label.custom_minimum_size = Vector2(32, 40)
	add_child(label)


func _on_interacted() -> void:
	super._on_interacted()
	_show_dialog()


func _show_dialog() -> void:
	if _dialog_panel and is_instance_valid(_dialog_panel):
		return

	var rerolls_left: int = MAX_REROLLS - (RunManager.npc_rerolls_used if RunManager else 0)
	var scrap: int = RunManager.scrap if RunManager else 0

	_dialog_panel = _build_panel()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_dialog_panel.add_child(vbox)

	var title := Label.new()
	title.text = Loc.t("NPC_HANNA_TITLE")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", NPC_COLOR)
	vbox.add_child(title)

	var msg := Label.new()
	msg.text = Loc.t("NPC_HANNA_MSG") % [rerolls_left, scrap]
	msg.add_theme_font_size_override("font_size", 12)
	msg.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	vbox.add_child(msg)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	var btn_reroll := _build_button(Loc.t("NPC_HANNA_REROLL"), Color(0.051, 0.910, 0.961))
	btn_reroll.disabled = rerolls_left <= 0 or scrap < SCRAP_COST
	btn_reroll.pressed.connect(_on_reroll_pressed)
	btn_row.add_child(btn_reroll)

	var btn_close := _build_button(Loc.t("NPC_CLOSE"), Color(0.5, 0.5, 0.5))
	btn_close.pressed.connect(_close_dialog)
	btn_row.add_child(btn_close)

	add_child(_dialog_panel)
	_acquire_npc_pause()
	if not btn_reroll.disabled:
		btn_reroll.grab_focus.call_deferred()
	else:
		btn_close.grab_focus.call_deferred()


func _is_dialog_open() -> bool:
	return is_instance_valid(_dialog_panel)


func _close_dialog_from_cancel() -> void:
	_close_dialog()


func _on_reroll_pressed() -> void:
	if not RunManager:
		_close_dialog()
		return
	if RunManager.npc_rerolls_used >= MAX_REROLLS or RunManager.scrap < SCRAP_COST:
		_close_dialog()
		return
	RunManager.npc_rerolls_used += 1
	EventBus.scrap_gained.emit(-SCRAP_COST)
	_close_dialog()
	if EventBus:
		EventBus.npc_reroll_requested.emit()


func _exit_tree() -> void:
	if _dialog_panel and is_instance_valid(_dialog_panel):
		_close_dialog()
	else:
		_release_npc_pause()


func _close_dialog() -> void:
	var was_open := _dialog_panel != null and is_instance_valid(_dialog_panel)
	_release_npc_pause(was_open)
	if was_open:
		_dialog_panel.queue_free()
		_dialog_panel = null


func _build_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(-140, -160)
	panel.custom_minimum_size = Vector2(280, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.04, 0.07, 0.12, 0.96)
	style.border_color = NPC_COLOR
	style.set_border_width_all(1)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 10.0
	style.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", style)
	panel.process_mode = Node.PROCESS_MODE_ALWAYS
	return panel


func _build_button(text: String, color: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.add_theme_font_size_override("font_size", 12)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(color.r * 0.15, color.g * 0.15, color.b * 0.15, 0.9)
	style.border_color = color
	style.set_border_width_all(1)
	style.set_corner_radius_all(4)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 6.0
	style.content_margin_bottom = 6.0
	btn.add_theme_stylebox_override("normal", style)
	btn.add_theme_color_override("font_color", color)
	btn.process_mode = Node.PROCESS_MODE_ALWAYS
	return btn

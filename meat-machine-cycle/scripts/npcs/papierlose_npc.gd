## Der Papierlose #7 — Safe-Zone NPC.
## Gibt einen Boss-Mechanik-Hinweis als Text fuer 15 Scrap.
## boss_hint wird von der aktuellen Arena-Szene gesetzt (optional via EventBus/RunManager).

class_name PapierloserNpc
extends NpcBase

const SCRAP_COST: int = 15
const NPC_COLOR := Color(0.95, 0.75, 0.2, 1.0)

# Loc-Keys fuer Boss-Hinweise je Arena-Index (0=Buero, 1=Server, 2=CEO, 3+=Der Server)
const BOSS_HINT_KEYS: Array[String] = [
	"NPC_PAPIER_HINT_0",
	"NPC_PAPIER_HINT_1",
	"NPC_PAPIER_HINT_2",
	"NPC_PAPIER_HINT_3",
]

var _dialog_panel: PanelContainer = null
var _buy_btn: Button = null
var _hint_used: bool = false


func _ready() -> void:
	npc_display_name = "Der Papierlose #7"
	super._ready()


func _create_visual() -> void:
	var icon := ColorRect.new()
	icon.color = Color(0.3, 0.25, 0.05, 0.9)
	icon.custom_minimum_size = Vector2(32, 40)
	icon.position = Vector2(-16, -40)
	add_child(icon)

	var label := Label.new()
	label.text = "?"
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

	var scrap: int = RunManager.scrap if RunManager else 0
	var arena_idx: int = RunManager.arena_index if RunManager else 0
	var hint: String = Loc.t(BOSS_HINT_KEYS[clampi(arena_idx, 0, BOSS_HINT_KEYS.size() - 1)])

	_dialog_panel = _build_panel()

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	_dialog_panel.add_child(vbox)

	var title := Label.new()
	title.text = Loc.t("NPC_PAPIER_TITLE")
	title.add_theme_font_size_override("font_size", 14)
	title.add_theme_color_override("font_color", NPC_COLOR)
	vbox.add_child(title)

	var msg := Label.new()
	if _hint_used:
		msg.text = Loc.t("NPC_PAPIER_USED")
	else:
		msg.text = Loc.t("NPC_PAPIER_OFFER") % scrap
	msg.add_theme_font_size_override("font_size", 12)
	msg.add_theme_color_override("font_color", Color(0.85, 0.85, 0.85))
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(256, 0)
	vbox.add_child(msg)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_row)

	_buy_btn = null
	if not _hint_used:
		var btn_buy := _build_button(Loc.t("NPC_PAPIER_BUY"), NPC_COLOR)
		btn_buy.disabled = scrap < SCRAP_COST
		btn_buy.pressed.connect(func() -> void: _on_buy_pressed(msg, hint))
		btn_row.add_child(btn_buy)
		_buy_btn = btn_buy

	var btn_close := _build_button(Loc.t("NPC_CLOSE"), Color(0.5, 0.5, 0.5))
	btn_close.name = "CloseButton"
	btn_close.pressed.connect(_close_dialog)
	btn_row.add_child(btn_close)

	add_child(_dialog_panel)
	_acquire_npc_pause()
	if _buy_btn != null and not _buy_btn.disabled:
		_buy_btn.grab_focus.call_deferred()
	else:
		btn_close.grab_focus.call_deferred()


func _is_dialog_open() -> bool:
	return is_instance_valid(_dialog_panel)


func _close_dialog_from_cancel() -> void:
	_close_dialog()


func _on_buy_pressed(msg: Label, hint: String) -> void:
	if _hint_used:
		return
	if not RunManager or RunManager.scrap < SCRAP_COST:
		return
	EventBus.scrap_gained.emit(-SCRAP_COST)
	_hint_used = true
	if _buy_btn and is_instance_valid(_buy_btn):
		_buy_btn.disabled = true
	if msg and is_instance_valid(msg):
		msg.text = Loc.t("NPC_PAPIER_HINT_PREFIX") + hint
		msg.add_theme_color_override("font_color", NPC_COLOR)
	if is_instance_valid(_dialog_panel):
		var close_btn := _dialog_panel.find_child("CloseButton", true, false) as Button
		if is_instance_valid(close_btn):
			close_btn.grab_focus.call_deferred()


func _exit_tree() -> void:
	if _dialog_panel and is_instance_valid(_dialog_panel):
		_close_dialog()
	else:
		_release_npc_pause()


func _close_dialog() -> void:
	var was_open := _dialog_panel != null and is_instance_valid(_dialog_panel)
	_release_npc_pause(was_open)
	_buy_btn = null
	if was_open:
		_dialog_panel.queue_free()
		_dialog_panel = null


func _build_panel() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.position = Vector2(-140, -180)
	panel.custom_minimum_size = Vector2(280, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.05, 0.02, 0.96)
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

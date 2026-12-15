class_name WeaponSwapPanel
extends Control
## Pure local decision UI for Zone Capture weapon offers when all weapon slots are full.
## Slot 0 is the fixed starter weapon — only Slot 1 can be replaced (or decline for Coins + XP).
## Styled in MMC2D_v0.4's Neon-Cyber UITheme palette.

const INPUT_DELAY: float = 0.15
const ICON_SIZE := Vector2(148, 148)
const COLOR_CYAN := Color("58dfeb")
const COLOR_GOLD := Color("ffb84f")
const COLOR_TEXT := Color("eaf6ff")
const COLOR_MUTED := Color("9ab0c4")

var _player: Node = null
var _health: Node = null
var _pending_offers: Array[WeaponData] = []
var _active_offer: WeaponData = null
var _owns_pause: bool = false
var _input_delay: float = 0.0
var _holder: Control
var _overlay: ColorRect
var _content: Control
var _reward_label: Label
var _reward_icon: TextureRect
var _options: VBoxContainer
var _buttons: Array[Button] = []


func setup(local_player: Node) -> void:
	if is_instance_valid(_health) and _health.has_signal("died") and _health.died.is_connected(cancel_all):
		_health.died.disconnect(cancel_all)
	_player = local_player
	_health = _player.get_node_or_null("HealthComponent") if is_instance_valid(_player) else null
	if is_instance_valid(_health) and _health.has_signal("died"):
		_health.died.connect(cancel_all)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 60
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	hide()
	if EventBus:
		EventBus.weapon_swap_offered.connect(_on_swap_offered)
		EventBus.player_died.connect(_on_player_died)
		EventBus.room_entered.connect(_on_room_entered)
		EventBus.run_ended.connect(_on_run_ended)


func _exit_tree() -> void:
	cancel_all()
	setup(null)
	if EventBus:
		for entry in [
			[EventBus.weapon_swap_offered, _on_swap_offered],
			[EventBus.player_died, _on_player_died],
			[EventBus.room_entered, _on_room_entered],
			[EventBus.run_ended, _on_run_ended],
		]:
			if entry[0].is_connected(entry[1]):
				entry[0].disconnect(entry[1])


func _make_label(text: String, font: Font, size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if font:
		lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_rule() -> ColorRect:
	var line := ColorRect.new()
	line.custom_minimum_size = Vector2(0, 2)
	line.color = Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.35)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _make_button_box(bg: Color, border: Color, border_w: int = 2, glow_size: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	if glow_size > 0:
		sb.shadow_color = Color(border.r, border.g, border.b, 0.45)
		sb.shadow_size = glow_size
	return sb


func _build_ui() -> void:
	var f_orbitron: Font = UITheme.orbitron() if UITheme else null
	var f_barlow: Font = UITheme.barlow() if UITheme else null
	var f_mono: Font = UITheme.jetbrains() if UITheme else null

	_holder = Control.new()
	_holder.name = "Holder"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_overlay = ColorRect.new()
	_overlay.color = Color(0.024, 0.038, 0.062, 0.86)
	_holder.add_child(_overlay)
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_holder.add_child(_content)
	_content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(740, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var panel_sb := StyleBoxFlat.new()
	panel_sb.bg_color = Color(0.045, 0.068, 0.106, 0.97)
	panel_sb.border_color = Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.90)
	panel_sb.set_border_width_all(2)
	panel_sb.set_corner_radius_all(6)
	panel_sb.shadow_color = Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.35)
	panel_sb.shadow_size = 16
	panel_sb.content_margin_left = 30
	panel_sb.content_margin_right = 30
	panel_sb.content_margin_top = 24
	panel_sb.content_margin_bottom = 24
	panel.add_theme_stylebox_override("panel", panel_sb)
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 16)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	column.add_child(_make_label(Loc.t("SWAP_TITLE"), f_orbitron, 26, COLOR_CYAN))
	column.add_child(_make_rule())

	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 24)
	reward_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(reward_row)

	var well := PanelContainer.new()
	well.custom_minimum_size = ICON_SIZE
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var well_sb := StyleBoxFlat.new()
	well_sb.bg_color = Color(0.028, 0.044, 0.072, 0.98)
	well_sb.border_color = Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.65)
	well_sb.set_border_width_all(2)
	well_sb.set_corner_radius_all(4)
	well_sb.content_margin_left = 10
	well_sb.content_margin_right = 10
	well_sb.content_margin_top = 10
	well_sb.content_margin_bottom = 10
	well.add_theme_stylebox_override("panel", well_sb)
	reward_row.add_child(well)

	_reward_icon = TextureRect.new()
	_reward_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_reward_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_reward_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_reward_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_child(_reward_icon)

	var reward_text := VBoxContainer.new()
	reward_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	reward_text.alignment = BoxContainer.ALIGNMENT_CENTER
	reward_text.add_theme_constant_override("separation", 6)
	reward_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_row.add_child(reward_text)

	reward_text.add_child(_make_label("01  " + Loc.t("SWAP_NEW"), f_mono, 14, COLOR_GOLD))
	_reward_label = _make_label("", f_orbitron, 28, COLOR_TEXT)
	_reward_label.name = "RewardName"
	reward_text.add_child(_reward_label)

	column.add_child(_make_rule())

	var explanation := _make_label(Loc.t("SWAP_EXPLAIN"), f_barlow, 20, COLOR_TEXT)
	explanation.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(explanation)

	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 10)
	_options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_options)

	column.add_child(_make_label(Loc.t("SWAP_HINT"), f_barlow, 16, COLOR_MUTED))


func _on_swap_offered(weapon: WeaponData) -> void:
	if weapon == null or not is_instance_valid(_player):
		return
	_pending_offers.append(weapon)
	_try_show_next()


func _process(delta: float) -> void:
	if not is_instance_valid(_player) or _player.is_queued_for_deletion() \
			or (is_instance_valid(_health) and bool(_health.get("is_dead"))):
		cancel_all()
		return
	if visible and _other_modal_visible():
		_pending_offers.push_front(_active_offer)
		_active_offer = null
		hide()
		_release_pause()
	if not visible:
		_try_show_next()
		return
	_input_delay = maxf(0.0, _input_delay - delta)
	if _input_delay <= 0.0 and not Input.is_action_pressed("ui_accept") and not Input.is_physical_key_pressed(KEY_SPACE) and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		for button in _buttons:
			button.disabled = false


func _input(event: InputEvent) -> void:
	if not visible or _buttons.is_empty():
		return
	if not event.is_pressed() or event.is_echo():
		return
	var is_prev := event.is_action_pressed(&"ui_up") or event.is_action_pressed(&"ui_left") \
		or _is_phys_key(event, KEY_A) or _is_phys_key(event, KEY_W)
	var is_next := event.is_action_pressed(&"ui_down") or event.is_action_pressed(&"ui_right") \
		or _is_phys_key(event, KEY_D) or _is_phys_key(event, KEY_S)
	if is_prev or is_next:
		var cur := _focused_button_index()
		var step := -1 if is_prev else 1
		var nxt := posmod((cur if cur >= 0 else 0) + step, _buttons.size())
		_buttons[nxt].grab_focus()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_accept") or _is_phys_key(event, KEY_SPACE):
		var cur := _focused_button_index()
		if cur < 0:
			cur = 0
		if cur < _buttons.size() and not _buttons[cur].disabled:
			_buttons[cur].pressed.emit()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed(&"ui_cancel"):
		if not _buttons.is_empty() and not _buttons[_buttons.size() - 1].disabled:
			_on_choice(-1)
		get_viewport().set_input_as_handled()


func _is_phys_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and (event as InputEventKey).physical_keycode == keycode


func _focused_button_index() -> int:
	var owner := get_viewport().gui_get_focus_owner()
	for i in _buttons.size():
		if _buttons[i] == owner:
			return i
	return -1


func _try_show_next() -> void:
	if not is_node_ready() or visible or _pending_offers.is_empty() or _other_modal_visible():
		return
	if get_tree().paused:
		return
	_active_offer = _pending_offers.pop_front()
	_reward_label.text = _active_offer.weapon_name
	var view := CardView.from_weapon(_active_offer)
	_reward_icon.texture = view.icon if view else null

	for button in _buttons:
		_options.remove_child(button)
		button.queue_free()
	_buttons.clear()

	var manager := _player.get_node_or_null("WeaponManager")
	if manager:
		var weapons: Array = manager.get("_weapons")
		# Slot 0 = starter weapon (protected), only offer Slot 1+ for replacement.
		for index in range(1, weapons.size()):
			var data: WeaponData = weapons[index].weapon_data
			var wname: String = data.weapon_name if data else ("Waffe %d" % (index + 1))
			_add_option(Loc.t("SWAP_REPLACE") % wname, index, COLOR_CYAN)
	_add_option(Loc.t("SWAP_DECLINE"), -1, COLOR_GOLD)

	for index in _buttons.size():
		_buttons[index].focus_neighbor_top = _buttons[index].get_path_to(_buttons[posmod(index - 1, _buttons.size())])
		_buttons[index].focus_neighbor_bottom = _buttons[index].get_path_to(_buttons[(index + 1) % _buttons.size()])
		_buttons[index].focus_neighbor_left = _buttons[index].get_path_to(_buttons[index])
		_buttons[index].focus_neighbor_right = _buttons[index].get_path_to(_buttons[index])

	_input_delay = INPUT_DELAY
	show()
	modulate.a = 0.0
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)
	if CoopManager == null or not CoopManager.is_coop():
		_owns_pause = true
		get_tree().paused = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _add_option(text: String, index: int, accent: Color) -> void:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(0, 56)
	button.focus_mode = Control.FOCUS_ALL
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.disabled = true
	if UITheme:
		button.add_theme_font_override("font", UITheme.barlow())
	button.add_theme_font_size_override("font_size", 22)
	button.add_theme_color_override("font_color", COLOR_TEXT)
	button.add_theme_color_override("font_disabled_color", Color(COLOR_TEXT.r, COLOR_TEXT.g, COLOR_TEXT.b, 0.82))
	button.add_theme_color_override("font_hover_color", accent)
	button.add_theme_color_override("font_focus_color", accent)
	var sb_normal := _make_button_box(Color(0.08, 0.115, 0.17, 0.96), Color(accent.r, accent.g, accent.b, 0.48), 2, 0)
	var sb_focus := _make_button_box(Color(0.11, 0.17, 0.25, 0.98), accent, 2, 10)
	var sb_pressed := _make_button_box(Color(0.14, 0.22, 0.32, 0.98), accent, 2, 6)
	button.add_theme_stylebox_override("normal", sb_normal)
	button.add_theme_stylebox_override("disabled", sb_normal)
	button.add_theme_stylebox_override("hover", sb_focus)
	button.add_theme_stylebox_override("focus", sb_focus)
	button.add_theme_stylebox_override("pressed", sb_pressed)
	button.pressed.connect(_on_choice.bind(index))
	_options.add_child(button)
	_buttons.append(button)


func _on_choice(index: int) -> void:
	if not visible or _active_offer == null or _input_delay > 0.0:
		return
	if index != -1 and (index < 1 or index >= _buttons.size()):
		return
	_active_offer = null
	hide()
	_release_pause()
	if EventBus:
		EventBus.weapon_swap_chosen.emit(index)
	_try_show_next.call_deferred()


func _other_modal_visible() -> bool:
	if GameManager and GameManager.is_paused:
		return true
	var scope := get_parent()
	if scope == null:
		return false
	for modal_name in ["UpgradeSelection", "PauseMenu"]:
		var modal := scope.find_child(modal_name, true, false) as Control
		if modal and modal != self and modal.is_visible_in_tree():
			return true
	return false


func _release_pause() -> void:
	if _owns_pause and is_inside_tree() and not _other_modal_visible():
		get_tree().paused = false
	_owns_pause = false


func cancel_all() -> void:
	_pending_offers.clear()
	_active_offer = null
	hide()
	_release_pause()


func _on_player_died() -> void:
	if CoopManager == null or not CoopManager.is_coop() \
			or (is_instance_valid(_health) and bool(_health.get("is_dead"))):
		cancel_all()


func _on_room_entered(_index: int, _type: String) -> void:
	cancel_all()


func _on_run_ended(_stats: Dictionary) -> void:
	cancel_all()

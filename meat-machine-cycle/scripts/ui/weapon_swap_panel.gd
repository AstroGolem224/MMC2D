class_name WeaponSwapPanel
extends Control
## Pure local decision UI for Zone Capture weapon offers when all weapon slots are full.
## Slot 0 is the fixed starter weapon — only Slot 1 can be replaced (or decline for Coins + XP).
## Styled in MMC2D_v0.4's PixelMenuStyle terminal aesthetic.

const INPUT_DELAY: float = 0.15
const ICON_SIZE := Vector2(148, 148)
const COLOR_CYAN := PixelMenuStyle.COL_CYAN
const COLOR_GOLD := PixelMenuStyle.COL_AMBER_BRIGHT
const COLOR_TEXT := PixelMenuStyle.COL_PAPER
const COLOR_MUTED := PixelMenuStyle.COL_STEEL_DIM

var _player: Node = null
var _health: Node = null
var _pending_offers: Array[WeaponData] = []
var _active_offer: WeaponData = null
var _owns_pause: bool = false
var _input_delay: float = 0.0
var _holder: Control
var _overlay: ColorRect
var _content: Control
var _title_label: Label
var _new_badge_label: Label
var _explain_label: Label
var _hint_label: Label
var _reward_label: Label
var _reward_stats_label: Label
var _current_stats_label: Label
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
	if Loc and Loc.has_signal(&"language_changed") and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)


func _exit_tree() -> void:
	cancel_all()
	setup(null)
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if EventBus:
		for entry in [
			[EventBus.weapon_swap_offered, _on_swap_offered],
			[EventBus.player_died, _on_player_died],
			[EventBus.room_entered, _on_room_entered],
			[EventBus.run_ended, _on_run_ended],
		]:
			if entry[0].is_connected(entry[1]):
				entry[0].disconnect(entry[1])


func _on_language_changed(_lang: String = "") -> void:
	if is_instance_valid(_title_label):
		_title_label.text = Loc.t("SWAP_TITLE")
	if is_instance_valid(_new_badge_label):
		_new_badge_label.text = "01 // " + Loc.t("SWAP_NEW")
	if is_instance_valid(_explain_label):
		_explain_label.text = Loc.t("SWAP_EXPLAIN")
	if is_instance_valid(_hint_label):
		_hint_label.text = Loc.t("SWAP_HINT")
	if visible and _active_offer != null and is_instance_valid(_reward_label):
		_reward_label.text = _localized_weapon_title(_active_offer)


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
	return PixelMenuStyle.make_pixel_divider(Color(COLOR_CYAN.r, COLOR_CYAN.g, COLOR_CYAN.b, 0.35))


func _build_ui() -> void:
	var f_pixel: Font = PixelMenuStyle.FONT_PIXEL_BOLD
	var f_mono: Font = PixelMenuStyle.FONT_MONO

	_holder = Control.new()
	_holder.name = "Holder"
	_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_holder)
	_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	_overlay = ColorRect.new()
	_overlay.color = Color(0.015, 0.024, 0.042, 0.84)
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
	panel.name = "SwapTerminalPanel"
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.custom_minimum_size = Vector2(760, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(32.0, 26.0))
	center.add_child(panel)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(column)

	column.add_child(PixelMenuStyle.make_hazard_bar(10.0))

	_title_label = _make_label(Loc.t("SWAP_TITLE"), f_pixel, 24, COLOR_GOLD)
	_title_label.add_theme_constant_override("outline_size", 3)
	_title_label.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	column.add_child(_title_label)
	column.add_child(_make_rule())

	var reward_row := HBoxContainer.new()
	reward_row.add_theme_constant_override("separation", 24)
	reward_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(reward_row)

	var well := PanelContainer.new()
	well.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	well.custom_minimum_size = ICON_SIZE
	well.mouse_filter = Control.MOUSE_FILTER_IGNORE
	well.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(12.0, 12.0))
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
	reward_text.add_theme_constant_override("separation", 8)
	reward_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	reward_row.add_child(reward_text)

	_new_badge_label = _make_label("01 // " + Loc.t("SWAP_NEW"), f_mono, 14, COLOR_CYAN)
	reward_text.add_child(_new_badge_label)
	_reward_label = _make_label("", f_pixel, 24, COLOR_TEXT)
	_reward_label.name = "RewardName"
	reward_text.add_child(_reward_label)
	_reward_stats_label = _make_label("", f_mono, 15, COLOR_CYAN)
	_reward_stats_label.name = "RewardStats"
	reward_text.add_child(_reward_stats_label)

	column.add_child(_make_rule())

	_explain_label = _make_label(Loc.t("SWAP_EXPLAIN"), f_mono, 16, PixelMenuStyle.COL_STEEL)
	_explain_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	column.add_child(_explain_label)

	_current_stats_label = _make_label("", f_mono, 14, COLOR_MUTED)
	_current_stats_label.name = "CurrentWeaponStats"
	_current_stats_label.visible = false
	column.add_child(_current_stats_label)

	_options = VBoxContainer.new()
	_options.add_theme_constant_override("separation", 10)
	_options.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_options)

	_hint_label = _make_label(Loc.t("SWAP_HINT"), f_mono, 14, COLOR_MUTED)
	column.add_child(_hint_label)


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
		var unlocked_any := false
		for button in _buttons:
			if button.disabled:
				button.disabled = false
				unlocked_any = true
				var arr := button.get_node_or_null("PixelFocusArrow") as Control
				if arr:
					arr.visible = button.has_focus() or button.is_hovered()
		if unlocked_any and _focused_button_index() < 0 and not _buttons.is_empty():
			_buttons[0].grab_focus()


func _input(event: InputEvent) -> void:
	if not visible or _buttons.is_empty():
		return
	if OptionsMenu and OptionsMenu.visible:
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


func _localized_weapon_title(data: WeaponData) -> String:
	if data == null:
		return ""
	var key := "WEAPON_%s_NAME" % str(data.weapon_id).to_upper()
	if Loc:
		var translated := Loc.t(key)
		if translated != key:
			return translated
	return data.weapon_name


var _fade_tween: Tween = null


func _kill_fade_tween() -> void:
	if is_instance_valid(_fade_tween):
		_fade_tween.kill()
	_fade_tween = null


func _try_show_next() -> void:
	if not is_node_ready() or visible or _pending_offers.is_empty() or _other_modal_visible():
		return
	if get_tree().paused:
		return
	_active_offer = _pending_offers.pop_front()
	var view := CardView.from_weapon(_active_offer)
	_reward_label.text = _localized_weapon_title(_active_offer)
	_reward_icon.texture = view.icon if view else null
	if is_instance_valid(_reward_stats_label):
		_reward_stats_label.text = view.effect_fallback if view else ""

	for button in _buttons:
		_options.remove_child(button)
		button.queue_free()
	_buttons.clear()

	var cur_stat_parts: Array[String] = []
	var manager := _player.get_node_or_null("WeaponManager") if is_instance_valid(_player) else null
	if manager:
		var raw_weapons: Variant = manager.get("_weapons")
		if raw_weapons is Array:
			var weapons: Array = raw_weapons
			# Slot 0 = starter weapon (protected), only offer Slot 1+ for replacement.
			for index in range(1, weapons.size()):
				var w_raw: Variant = weapons[index]
				var data: WeaponData = w_raw.weapon_data if (is_instance_valid(w_raw) and "weapon_data" in w_raw) else null
				var wname: String = _localized_weapon_title(data) if data else ((Loc.t("SWAP_WEAPON_FALLBACK") if Loc else "Waffe %d") % (index + 1))
				if data != null:
					var cview := CardView.from_weapon(data)
					if cview != null and not cview.effect_fallback.is_empty():
						cur_stat_parts.append("%s  ·  %s" % [wname, cview.effect_fallback])
				_add_option(Loc.t("SWAP_REPLACE") % wname, index, COLOR_CYAN)
	if is_instance_valid(_current_stats_label):
		_current_stats_label.text = " // ".join(cur_stat_parts)
		_current_stats_label.visible = not cur_stat_parts.is_empty()
	_add_option(Loc.t("SWAP_DECLINE"), -1, COLOR_GOLD)

	for index in _buttons.size():
		_buttons[index].focus_neighbor_top = _buttons[index].get_path_to(_buttons[posmod(index - 1, _buttons.size())])
		_buttons[index].focus_neighbor_bottom = _buttons[index].get_path_to(_buttons[(index + 1) % _buttons.size()])
		_buttons[index].focus_neighbor_left = _buttons[index].get_path_to(_buttons[index])
		_buttons[index].focus_neighbor_right = _buttons[index].get_path_to(_buttons[index])

	_input_delay = INPUT_DELAY
	show()
	_kill_fade_tween()
	if SettingsManager and SettingsManager.get_reduced_motion():
		modulate.a = 1.0
	else:
		modulate.a = 0.0
		_fade_tween = create_tween()
		_fade_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
		_fade_tween.tween_property(self, "modulate:a", 1.0, 0.16).set_ease(Tween.EASE_OUT)
	if CoopManager == null or not CoopManager.is_coop():
		_owns_pause = true
		get_tree().paused = true
	if not _buttons.is_empty():
		_buttons[0].grab_focus()


func _add_option(text: String, index: int, _accent: Color) -> void:
	var button := Button.new()
	button.text = text
	button.focus_mode = Control.FOCUS_ALL
	button.disabled = true
	var variant: StringName = &"cyan" if index >= 0 else &"amber"
	PixelMenuStyle.apply_pixel_button(button, variant, 18, 58.0)
	# Waehrend INPUT_DELAY (0.15s) nicht ausgegraut wirken — Normal-Textur & volle Farbe behalten.
	button.add_theme_stylebox_override("disabled", button.get_theme_stylebox("normal"))
	button.add_theme_color_override("font_disabled_color", button.get_theme_color("font_color"))
	button.pressed.connect(_on_choice.bind(index))
	_options.add_child(button)
	_buttons.append(button)


func _on_choice(index: int) -> void:
	if not visible or _active_offer == null or _input_delay > 0.0:
		return
	if index != -1 and (index < 1 or index >= _buttons.size()):
		return
	_kill_fade_tween()
	_active_offer = null
	hide()
	_release_pause()
	if EventBus:
		EventBus.weapon_swap_chosen.emit(index)
	_try_show_next.call_deferred()


func _other_modal_visible() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return true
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
	_kill_fade_tween()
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

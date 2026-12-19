## Hauptmenue: Meta-Hub, Run-Start, Koop, Shop, Optionen, Credits, Quit.
## Pixelart-Terminal-Design (MMC2D v0.4) ueber dem MEAT-CORP-Nachtbuero.
## Volle Maus-, Tastatur- (W/S, Pfeile, Space/Enter) und Gamepad-Steuerung.
extends Control

const _CHEAT_COINS_CODE: String = "give5000"
const _CHEAT_COINS_AMOUNT: int   = 5000

var CHARACTERS: Array[CharacterData]:
	get: return ArenaBootstrap.ALL_CHARACTER_DATA

@onready var coins_label: Label = %CoinsLabel
@onready var _title_image: TextureRect = $TitleImage
@onready var _version_label: Label = %VersionLabel
@onready var _coins_badge: PanelContainer = %CoinsBadge

var _best_run_labels: Dictionary = {}
var _menu_buttons: Dictionary = {}
var _ordered_buttons: Array[Button] = []
var _cheat_buffer: String = ""
var _ui_root: Control = null
var _save_mgmt_btn: Button = null
var _nav_hint_label: Label = null
var _logo_bob_time: float = 0.0
var _logo_base_offset_top: float = 0.0
var _leaving: bool = false


func _ready() -> void:
	# PERF-202: Reines Menü → FPS hart auf 60 cappen + low_processor_usage_mode.
	# Verhindert ungekapptes Rendern der iGPU (Hitze/Coil-Whine) im Idle.
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	# RENDER-302: Reines Menü → Postprocess-Stack (CRT + Glow) aus.
	# Spart den BackBuffer-Pass + die Glow-Mip-Pyramide auf der iGPU.
	# Beim Verlassen (_exit_tree) wieder an, sofern das User-Setting es erlaubt.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)

	_apply_pixelart_styling()
	_update_coins()
	_update_version_label()
	_build_best_run_panel()
	if Loc:
		Loc.language_changed.connect(_on_language_changed)

	_setup_menu_button_texts()
	_setup_save_mgmt_link()
	_wire_focus_chain()
	_connect_menu_sfx()
	_setup_16_9_wrapper()
	if OptionsMenu and OptionsMenu.has_signal(&"closed") and not OptionsMenu.closed.is_connected(_on_options_closed):
		OptionsMenu.closed.connect(_on_options_closed)

	if _title_image:
		_logo_base_offset_top = _title_image.offset_top

	var new_run_btn := _get_menu_button("NewRunButton")
	if new_run_btn:
		new_run_btn.grab_focus()


func _process(delta: float) -> void:
	if not is_instance_valid(_title_image):
		return
	if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
		_title_image.offset_top = _logo_base_offset_top
		return
	_logo_bob_time = fmod(_logo_bob_time + delta, TAU / 1.6)
	_title_image.offset_top = _logo_base_offset_top + roundf(sin(_logo_bob_time * 1.6) * 3.0)


func _get_menu_button(btn_name: String) -> Button:
	var root: Node = _ui_root if _ui_root != null else self
	return root.get_node_or_null("MenuContainer/VBox/" + btn_name) as Button


func _apply_pixelart_styling() -> void:
	var menu_panel := get_node_or_null("MenuContainer") as PanelContainer
	if menu_panel:
		menu_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		menu_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(22.0, 18.0))

	var vbox := get_node_or_null("MenuContainer/VBox") as VBoxContainer
	if vbox:
		# Industrielle Kopfzeile (Hazard-Strip + Terminal-Tag) ganz oben im MenuContainer
		var header_wrap := VBoxContainer.new()
		header_wrap.name = "TerminalHeaderWrap"
		header_wrap.add_theme_constant_override("separation", 6)
		header_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

		var hazard := PixelMenuStyle.make_hazard_bar(10.0)
		header_wrap.add_child(hazard)

		var hrow := HBoxContainer.new()
		hrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tag := Label.new()
		tag.text = "// MEAT CORP · TERMINAL //"
		tag.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		tag.add_theme_font_size_override("font_size", 14)
		tag.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
		tag.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hrow.add_child(tag)

		var status_lbl := Label.new()
		status_lbl.text = "● ONLINE"
		status_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		status_lbl.add_theme_font_size_override("font_size", 13)
		status_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_GREEN)
		hrow.add_child(status_lbl)

		header_wrap.add_child(hrow)
		header_wrap.add_child(PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.32)))

		vbox.add_child(header_wrap)
		vbox.move_child(header_wrap, 0)

		# Dezenter Divider im QuitSpacer
		var spacer := vbox.get_node_or_null("QuitSpacer") as Control
		if spacer:
			var div := PixelMenuStyle.make_pixel_divider(Color(1.0, 0.168, 0.352, 0.35))
			div.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
			div.anchor_top = 0.5
			div.anchor_bottom = 0.5
			div.offset_top = -1.0
			div.offset_bottom = 1.0
			spacer.add_child(div)

		# Tastatur-Hinweis unten im Terminal
		_nav_hint_label = Label.new()
		_nav_hint_label.name = "NavHint"
		_nav_hint_label.text = "[W/S]  ·  [SPACE / ENTER]"
		_nav_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_nav_hint_label.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		_nav_hint_label.add_theme_font_size_override("font_size", 13)
		_nav_hint_label.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
		vbox.add_child(_nav_hint_label)

	# Pixelart 9-Slice Buttons
	var style_map: Array = [
		["NewRunButton",  &"amber",  22, 68.0],
		["CoopButton",    &"cyan",   20, 56.0],
		["ShopButton",    &"cyan",   20, 56.0],
		["OptionsButton", &"cyan",   20, 56.0],
		["CreditsButton", &"cyan",   20, 56.0],
		["QuitButton",    &"danger", 20, 56.0],
	]
	_ordered_buttons.clear()
	for entry: Array in style_map:
		var btn := get_node_or_null("MenuContainer/VBox/" + str(entry[0])) as Button
		if btn:
			PixelMenuStyle.apply_pixel_button(btn, entry[1] as StringName, int(entry[2]), float(entry[3]))
			_ordered_buttons.append(btn)

	# MeatCoins-Badge unten links
	if _coins_badge:
		_coins_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_coins_badge.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 22.0, 16.0, 6.0))


func _wire_focus_chain() -> void:
	var n: int = _ordered_buttons.size()
	if n == 0:
		return
	for i: int in range(n):
		var btn: Button = _ordered_buttons[i]
		var prev_btn: Button = _ordered_buttons[(i - 1 + n) % n]
		var next_btn: Button = _ordered_buttons[(i + 1) % n]
		btn.focus_neighbor_top = btn.get_path_to(prev_btn)
		btn.focus_neighbor_bottom = btn.get_path_to(next_btn)
		btn.focus_previous = btn.get_path_to(prev_btn)
		btn.focus_next = btn.get_path_to(next_btn)
		if is_instance_valid(_save_mgmt_btn):
			btn.focus_neighbor_right = btn.get_path_to(_save_mgmt_btn)
	if is_instance_valid(_save_mgmt_btn):
		var last_btn: Button = _ordered_buttons[n - 1]
		var first_btn: Button = _ordered_buttons[0]
		_save_mgmt_btn.focus_neighbor_left = _save_mgmt_btn.get_path_to(last_btn)
		_save_mgmt_btn.focus_neighbor_top = _save_mgmt_btn.get_path_to(last_btn)
		_save_mgmt_btn.focus_neighbor_bottom = _save_mgmt_btn.get_path_to(first_btn)
		_save_mgmt_btn.focus_previous = _save_mgmt_btn.get_path_to(last_btn)
		_save_mgmt_btn.focus_next = _save_mgmt_btn.get_path_to(first_btn)


func _update_version_label() -> void:
	var version_str: String = ProjectSettings.get_setting("application/config/version", "0.4")
	if _version_label:
		_version_label.text = "BUILD v" + version_str


func _setup_16_9_wrapper() -> void:
	var lb := ColorRect.new()
	lb.color = Color.BLACK
	lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lb)
	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_FIT
	arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(arc)
	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	arc.add_child(_ui_root)
	for child: Node in get_children().duplicate():
		if child != lb and child != arc:
			child.reparent(_ui_root, false)
	move_child(lb, 0)


## SAVE-T3: kompakter Pixelart-Button unten rechts -> oeffnet das Save-Verwaltungs-Panel.
func _setup_save_mgmt_link() -> void:
	var btn := Button.new()
	btn.name = "SaveMgmtButton"
	btn.text = Loc.t("MENU_SAVE_MGMT") if Loc else "SAVE-VERWALTUNG"
	btn.set("layout_mode", 1)
	btn.anchor_left = 1.0
	btn.anchor_top = 1.0
	btn.anchor_right = 1.0
	btn.anchor_bottom = 1.0
	btn.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btn.grow_vertical = Control.GROW_DIRECTION_BEGIN
	btn.offset_left = -280.0
	btn.offset_top = -54.0
	btn.offset_right = -24.0
	btn.offset_bottom = -16.0
	btn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	btn.add_theme_font_size_override("font_size", 13)
	btn.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	btn.add_theme_color_override("font_hover_color", PixelMenuStyle.COL_CYAN)
	btn.add_theme_color_override("font_focus_color", PixelMenuStyle.COL_CYAN)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var sb_n := PixelMenuStyle.make_badge_panel(false, 20.0, 14.0, 6.0)
	var sb_h := PixelMenuStyle.make_button_style(PixelMenuStyle.TEX_BTN_CYAN_H, 22.0, 14.0, 6.0)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.pressed.connect(_on_save_mgmt_pressed)
	add_child(btn)
	_save_mgmt_btn = btn


func _on_save_mgmt_pressed() -> void:
	if _leaving or _has_modal_overlay():
		return
	if SFX: SFX.play("menu_select", -5.0)
	var panel := SaveManagementPanel.new()
	panel.closed.connect(_on_save_mgmt_closed)
	if _ui_root:
		_ui_root.add_child(panel)
	else:
		add_child(panel)


func _on_save_mgmt_closed() -> void:
	_update_coins()
	_refresh_best_run_panel()
	_restore_menu_focus(_save_mgmt_btn)


func _on_options_closed() -> void:
	_restore_menu_focus(_get_menu_button("OptionsButton"))


func _restore_menu_focus(preferred: Button = null) -> void:
	if not is_inside_tree():
		return
	var target := preferred if is_instance_valid(preferred) and preferred.is_visible_in_tree() else _get_menu_button("NewRunButton")
	if is_instance_valid(target):
		target.grab_focus.call_deferred()


func _refresh_best_run_panel() -> void:
	var root: Node = _ui_root if _ui_root != null else self
	var old_panel := root.get_node_or_null("BestRunPanel")
	if old_panel:
		root.remove_child(old_panel)
		old_panel.queue_free()
	_best_run_labels.clear()
	_build_best_run_panel()
	if _ui_root != null:
		var new_panel := get_node_or_null("BestRunPanel")
		if new_panel:
			new_panel.reparent(_ui_root, false)


func _on_language_changed(_lang: String) -> void:
	_update_coins()
	if is_instance_valid(_save_mgmt_btn):
		_save_mgmt_btn.text = Loc.t("MENU_SAVE_MGMT") if Loc else "SAVE-VERWALTUNG"
	if MetaProgression:
		for key: String in _best_run_labels:
			var lbl: Label = _best_run_labels[key]
			if not is_instance_valid(lbl):
				continue
			match key:
				"header":        lbl.text = Loc.t("MENU_BEST_RUN")
				"lt_header":     lbl.text = Loc.t("MENU_TOTAL")
				"kills":
					lbl.text = "%s  %d" % [Loc.t("MENU_BEST_KILLS"), MetaProgression.best_kills]
				"level":
					lbl.text = "%s  %02d" % [Loc.t("MENU_BEST_LEVEL"), MetaProgression.best_level]
				"damage":
					lbl.text = "%s  %d" % [Loc.t("MENU_BEST_DAMAGE"), int(MetaProgression.best_damage)]
				"time":
					var t := int(MetaProgression.best_run_time)
					@warning_ignore("integer_division")
					lbl.text = "%s  %d:%02d" % [Loc.t("MENU_BEST_CLEAR"), t / 60, t % 60]
				"runs":
					lbl.text = "%s  %d" % [Loc.t("MENU_RUNS"), MetaProgression.runs_completed]
				"total_kills":
					lbl.text = "%s  %d" % [Loc.t("MENU_TOTAL_KILLS"), MetaProgression.total_kills_all_time]
				"playtime":
					var ts := int(MetaProgression.total_playtime_seconds)
					@warning_ignore("integer_division")
					lbl.text = "%s  %dh %02dm" % [Loc.t("MENU_PLAYTIME"), ts / 3600, (ts % 3600) / 60]
				"endless":
					lbl.text = "%s  %d" % [Loc.t("MENU_BEST_ENDLESS"), MetaProgression.best_endless_waves]
	for path: String in _menu_buttons:
		var entry: Dictionary = _menu_buttons[path]
		var btn: Button = entry["btn"]
		if is_instance_valid(btn):
			btn.text = Loc.t(entry["key"])


func _setup_menu_button_texts() -> void:
	var btn_defs := [
		{"path": "MenuContainer/VBox/NewRunButton",   "key": "MENU_NEW_RUN"},
		{"path": "MenuContainer/VBox/ShopButton",     "key": "MENU_BENEFITS"},
		{"path": "MenuContainer/VBox/OptionsButton",  "key": "MENU_CONTRACT"},
		{"path": "MenuContainer/VBox/CreditsButton",  "key": "MENU_HISTORY"},
		{"path": "MenuContainer/VBox/QuitButton",     "key": "MENU_RESIGN"},
	]
	for entry: Dictionary in btn_defs:
		var btn := get_node_or_null(entry["path"])
		if btn and btn is Button:
			btn.text = Loc.t(entry["key"])
			_menu_buttons[entry["path"]] = {"btn": btn, "key": entry["key"]}


func _update_coins() -> void:
	if coins_label and MetaProgression:
		var fmt := Loc.t("MENU_COINS") if Loc else "MeatCoins: %d"
		coins_label.text = fmt % MetaProgression.meat_coins


func _build_best_run_panel() -> void:
	if not MetaProgression or MetaProgression.runs_completed <= 0:
		return

	var has_best := MetaProgression.best_kills > 0
	var has_lifetime := MetaProgression.runs_completed > 0
	var has_endless := MetaProgression.best_endless_waves > 0
	var has_damage := MetaProgression.best_damage > 0.0

	var panel := PanelContainer.new()
	panel.name = "BestRunPanel"
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.set("layout_mode", 1)
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -356.0
	var base_height: float = 264.0 if has_best else 156.0
	if has_best and has_endless:
		base_height += 24.0
	if has_best and has_damage:
		base_height += 24.0
	panel.offset_top = -(base_height + 64.0)
	panel.offset_right = -24.0
	panel.offset_bottom = -64.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(18.0, 14.0))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	if has_best:
		var header := Label.new()
		header.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		header.add_theme_font_size_override("font_size", 13)
		header.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
		header.text = Loc.t("MENU_BEST_RUN") if Loc else "// BEST RUN //"
		_best_run_labels["header"] = header
		vbox.add_child(header)

		var kills_lbl := _make_stat_line(
			"%s  %d" % [Loc.t("MENU_BEST_KILLS") if Loc else "ELIMINIERUNGEN", MetaProgression.best_kills],
			PixelMenuStyle.COL_PAPER,
		)
		_best_run_labels["kills"] = kills_lbl
		vbox.add_child(kills_lbl)

		var level_lbl := _make_stat_line(
			"%s  %02d" % [Loc.t("MENU_BEST_LEVEL") if Loc else "LEVEL ERREICHT", MetaProgression.best_level],
			PixelMenuStyle.COL_PAPER,
		)
		_best_run_labels["level"] = level_lbl
		vbox.add_child(level_lbl)

		if has_damage:
			var damage_lbl := _make_stat_line(
				"%s  %d" % [Loc.t("MENU_BEST_DAMAGE") if Loc else "BESTER SCHADEN", int(MetaProgression.best_damage)],
				PixelMenuStyle.COL_PAPER,
			)
			_best_run_labels["damage"] = damage_lbl
			vbox.add_child(damage_lbl)

		if MetaProgression.best_run_time > 0.0:
			var t := int(MetaProgression.best_run_time)
			@warning_ignore("integer_division")
			var time_lbl := _make_stat_line(
				"%s  %d:%02d" % [Loc.t("MENU_BEST_CLEAR") if Loc else "FULL CLEAR", t / 60, t % 60],
				PixelMenuStyle.COL_AMBER_BRIGHT,
			)
			_best_run_labels["time"] = time_lbl
			vbox.add_child(time_lbl)

		if MetaProgression.best_endless_waves > 0:
			var endless_lbl := _make_stat_line(
				"%s  %d" % [Loc.t("MENU_BEST_ENDLESS") if Loc else "ENDLOS-WELLEN", MetaProgression.best_endless_waves],
				PixelMenuStyle.COL_AMBER,
			)
			_best_run_labels["endless"] = endless_lbl
			vbox.add_child(endless_lbl)

		vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.22)))

	if has_lifetime:
		var lt_header := Label.new()
		lt_header.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
		lt_header.add_theme_font_size_override("font_size", 12)
		lt_header.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
		lt_header.text = Loc.t("MENU_TOTAL") if Loc else "// GESAMT //"
		_best_run_labels["lt_header"] = lt_header
		vbox.add_child(lt_header)

		var runs_lbl := _make_stat_line(
			"%s  %d" % [Loc.t("MENU_RUNS") if Loc else "RUNS", MetaProgression.runs_completed],
			PixelMenuStyle.COL_STEEL_DIM,
			14,
		)
		_best_run_labels["runs"] = runs_lbl
		vbox.add_child(runs_lbl)

		var total_kills_lbl := _make_stat_line(
			"%s  %d" % [Loc.t("MENU_TOTAL_KILLS") if Loc else "KILLS GESAMT", MetaProgression.total_kills_all_time],
			PixelMenuStyle.COL_STEEL_DIM,
			14,
		)
		_best_run_labels["total_kills"] = total_kills_lbl
		vbox.add_child(total_kills_lbl)

		var total_time_s := int(MetaProgression.total_playtime_seconds)
		@warning_ignore("integer_division")
		var total_time_lbl := _make_stat_line(
			"%s  %dh %02dm" % [Loc.t("MENU_PLAYTIME") if Loc else "SPIELZEIT", total_time_s / 3600, (total_time_s % 3600) / 60],
			PixelMenuStyle.COL_STEEL_DIM,
			14,
		)
		_best_run_labels["playtime"] = total_time_lbl
		vbox.add_child(total_time_lbl)


func _make_stat_line(txt: String, col: Color, size: int = 15) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	lbl.add_theme_font_size_override("font_size", size)
	lbl.add_theme_color_override("font_color", col)
	lbl.text = txt
	return lbl


func _has_modal_overlay() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return true
	var root: Node = _ui_root if _ui_root != null else self
	for child: Node in root.get_children():
		if child is CreditsScreen or child is SaveManagementPanel:
			return true
	return false


func _input(event: InputEvent) -> void:
	if _leaving or _has_modal_overlay() or _ordered_buttons.is_empty():
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var key_event := event as InputEventKey
	var step := 0
	if key_event.keycode == KEY_W or key_event.physical_keycode == KEY_W or key_event.keycode == KEY_UP:
		step = -1
	elif key_event.keycode == KEY_S or key_event.physical_keycode == KEY_S or key_event.keycode == KEY_DOWN:
		step = 1
	elif key_event.keycode == KEY_D or key_event.physical_keycode == KEY_D or key_event.keycode == KEY_RIGHT:
		if is_instance_valid(_save_mgmt_btn) and _save_mgmt_btn.is_visible_in_tree():
			_save_mgmt_btn.grab_focus()
			get_viewport().set_input_as_handled()
		return
	elif key_event.keycode == KEY_A or key_event.physical_keycode == KEY_A or key_event.keycode == KEY_LEFT:
		var focused := get_viewport().gui_get_focus_owner()
		if focused == _save_mgmt_btn and not _ordered_buttons.is_empty():
			_ordered_buttons[_ordered_buttons.size() - 1].grab_focus()
			get_viewport().set_input_as_handled()
		return
	elif key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
		var focused := get_viewport().gui_get_focus_owner()
		if focused is Button and not (focused as Button).disabled and (_ordered_buttons.has(focused) or focused == _save_mgmt_btn):
			(focused as Button).emit_signal("pressed")
			get_viewport().set_input_as_handled()
		return

	if step != 0 and not _ordered_buttons.is_empty():
		var focused := get_viewport().gui_get_focus_owner()
		var idx := _ordered_buttons.find(focused)
		if idx < 0:
			idx = 0
		else:
			idx = (idx + step + _ordered_buttons.size()) % _ordered_buttons.size()
		_ordered_buttons[idx].grab_focus()
		get_viewport().set_input_as_handled()


func _on_random_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "random"
	var unlocked: Array = CHARACTERS.filter(func(c: CharacterData) -> bool:
		if c.is_unlocked:
			return true
		return MetaProgression != null and MetaProgression.has_character_unlocked(c.character_id))
	if unlocked.is_empty() and not CHARACTERS.is_empty():
		unlocked = [CHARACTERS[0]]
	if GameManager and not unlocked.is_empty():
		GameManager.selected_character = unlocked[randi() % unlocked.size()]
	get_tree().change_scene_to_file("res://scenes/ui/biome_select.tscn")


func _on_new_run_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "campaign"
	get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")


func _on_koop_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/coop_lobby.tscn")


func _on_endless_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "endless"
	get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")


func _on_options_pressed() -> void:
	if _leaving or _has_modal_overlay():
		return
	if SFX: SFX.play("menu_select", -5.0)
	if OptionsMenu:
		OptionsMenu.open()


func _on_shop_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/unlock_shop.tscn")


func _on_credits_pressed() -> void:
	if _leaving or _has_modal_overlay():
		return
	if SFX: SFX.play("menu_select", -5.0)
	var credits := CreditsScreen.new()
	credits.tree_exited.connect(_restore_menu_focus.bind(_get_menu_button("CreditsButton")), CONNECT_ONE_SHOT)
	if _ui_root:
		_ui_root.add_child(credits)
	else:
		add_child(credits)


func _on_quit_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().quit()


func _exit_tree() -> void:
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if OptionsMenu and OptionsMenu.has_signal(&"closed") and OptionsMenu.closed.is_connected(_on_options_closed):
		OptionsMenu.closed.disconnect(_on_options_closed)
	# PERF-202: User-FPS-Limit beim Verlassen des Menüs wiederherstellen.
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# RENDER-302: Menü-Mode aufheben.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _connect_menu_sfx() -> void:
	for btn_raw: Variant in get_tree().get_nodes_in_group("menu_button"):
		if is_instance_valid(btn_raw) and btn_raw is Button:
			_wire_button_sfx(btn_raw as Button)
	for child: Node in get_children():
		_wire_buttons_recursive(child)


func _wire_buttons_recursive(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Button:
			_wire_button_sfx(child as Button)
		if child.get_child_count() > 0:
			_wire_buttons_recursive(child)


func _wire_button_sfx(btn: Button) -> void:
	if not btn or not is_instance_valid(btn):
		return
	if not btn.focus_entered.is_connected(_on_btn_focus):
		btn.focus_entered.connect(_on_btn_focus)
	if not btn.mouse_entered.is_connected(_on_btn_hover):
		btn.mouse_entered.connect(_on_btn_hover)


func _on_btn_focus() -> void:
	if SFX and SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0)


func _on_btn_hover() -> void:
	if SFX and SFX.has_sound("menu_select"): SFX.play("menu_select", -18.0)


# ---------------------------------------------------------------------------
# Cheat code: type "give5000" anywhere in the main menu.
# Nur im Debug-Build — im Release-Export (Auslieferung) ist der Code tot.
# ---------------------------------------------------------------------------
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or _leaving or _has_modal_overlay():
		return
	if not (event is InputEventKey) or not event.pressed or event.echo:
		return
	var ch := char(event.unicode) if event.unicode > 0 else ""
	if ch.is_empty():
		return
	_cheat_buffer += ch
	if _cheat_buffer.length() > _CHEAT_COINS_CODE.length():
		_cheat_buffer = _cheat_buffer.right(_CHEAT_COINS_CODE.length())
	if _cheat_buffer == _CHEAT_COINS_CODE:
		_cheat_buffer = ""
		_on_cheat_coins()


func _on_cheat_coins() -> void:
	if MetaProgression:
		MetaProgression.add_coins(_CHEAT_COINS_AMOUNT)
	_update_coins()
	if SFX:
		SFX.play("menu_select", -6.0)
	if coins_label:
		var tween := create_tween()
		tween.tween_property(coins_label, "modulate", Color(1.0, 0.9, 0.2, 1.0), 0.1)
		tween.tween_property(coins_label, "modulate", Color.WHITE, 0.5)

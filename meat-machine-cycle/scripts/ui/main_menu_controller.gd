## Hauptmenue: Meta-Hub, Run-Start, Optionen, Credits, Quit.
## Layout: Links ausgerichtet (10% vom linken Rand), vertikal zentriert.
## 4 Hauptbuttons + sekundaere Links unten.
extends Control

const PIXEL_FONT := preload("res://assets/fonts/iceland_regular.ttf")

const _CHEAT_COINS_CODE: String = "give5000"
const _CHEAT_COINS_AMOUNT: int   = 5000

var CHARACTERS: Array[CharacterData]:
	get: return ArenaBootstrap.ALL_CHARACTER_DATA

@onready var coins_label: Label = $CoinsLabel
var _best_run_labels: Dictionary = {}
var _menu_buttons: Dictionary = {}
var _cheat_buffer: String = ""
var _ui_root: Control = null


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
	_update_coins()
	_build_best_run_panel()
	if Loc:
		Loc.language_changed.connect(_on_language_changed)
	var new_run_btn := get_node_or_null("MenuContainer/VBox/NewRunButton")
	if new_run_btn:
		new_run_btn.grab_focus()
	_setup_menu_button_texts()
	_connect_menu_sfx()
	var version_str: String = ProjectSettings.get_setting("application/config/version", "dev")
	var ver_lbl := Label.new()
	ver_lbl.set("layout_mode", 1)
	ver_lbl.anchor_left = 0.0
	ver_lbl.anchor_top = 1.0
	ver_lbl.anchor_right = 0.0
	ver_lbl.anchor_bottom = 1.0
	ver_lbl.offset_left = 10.0
	ver_lbl.offset_top = -28.0
	ver_lbl.offset_right = 200.0
	ver_lbl.offset_bottom = -8.0
	ver_lbl.text = "v" + version_str
	ver_lbl.add_theme_font_override("font", PIXEL_FONT)
	ver_lbl.add_theme_font_size_override("font_size", 12)
	ver_lbl.add_theme_color_override("font_color", Color(0.4, 0.4, 0.5, 0.6))
	add_child(ver_lbl)
	_setup_save_mgmt_link()
	_setup_16_9_wrapper()


func _setup_16_9_wrapper() -> void:
	var lb := ColorRect.new()
	lb.color = Color.BLACK
	lb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lb)
	var arc := AspectRatioContainer.new()
	arc.ratio = 16.0 / 9.0
	arc.stretch_mode = AspectRatioContainer.STRETCH_HEIGHT_CONTROLS_WIDTH
	arc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(arc)
	_ui_root = Control.new()
	arc.add_child(_ui_root)
	for child: Node in get_children().duplicate():
		if child != lb and child != arc:
			child.reparent(_ui_root, false)
	move_child(lb, 0)


## SAVE-T3: schlichter Textlink unten rechts -> oeffnet das Save-Verwaltungs-Panel.
func _setup_save_mgmt_link() -> void:
	var link := LinkButton.new()
	link.text = Loc.t("MENU_SAVE_MGMT") if Loc else "SAVE-VERWALTUNG"
	link.set("layout_mode", 1)
	link.anchor_left = 1.0
	link.anchor_top = 1.0
	link.anchor_right = 1.0
	link.anchor_bottom = 1.0
	link.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	link.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# Content-Groesse, in der unteren rechten Ecke verankert (waechst nach links/oben).
	link.offset_left = -16.0
	link.offset_top = -32.0
	link.offset_right = -16.0
	link.offset_bottom = -10.0
	link.add_theme_font_override("font", PIXEL_FONT)
	link.add_theme_font_size_override("font_size", 16)
	link.add_theme_color_override("font_color", Color(0.55, 0.78, 0.85, 0.75))
	link.add_theme_color_override("font_hover_color", Color(0.051, 0.910, 0.961, 1.0))
	link.add_theme_color_override("font_focus_color", Color(0.051, 0.910, 0.961, 1.0))
	link.pressed.connect(_on_save_mgmt_pressed)
	add_child(link)


func _on_save_mgmt_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var panel := SaveManagementPanel.new()
	panel.closed.connect(_update_coins)
	if _ui_root:
		_ui_root.add_child(panel)
	else:
		add_child(panel)


func _on_language_changed(_lang: String) -> void:
	_update_coins()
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
	panel.set("layout_mode", 1)
	panel.anchor_left = 1.0
	panel.anchor_top = 1.0
	panel.anchor_right = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_left = -300.0
	var base_height: float = 220.0 if has_best else 120.0
	if has_best and has_endless:
		base_height += 26.0
	if has_best and has_damage:
		base_height += 26.0
	panel.offset_top = -base_height
	panel.offset_right = -12.0
	# Untere Zeile fuer den Save-Verwaltungs-Link freihalten (SAVE-T3).
	panel.offset_bottom = -40.0
	panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.05, 0.09, 0.93)
	bg.border_color = Color(0.051, 0.910, 0.961, 0.65)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(4)
	bg.shadow_color = Color(0, 0, 0, 0.5)
	bg.shadow_size = 6
	bg.content_margin_left = 14.0
	bg.content_margin_right = 14.0
	bg.content_margin_top = 10.0
	bg.content_margin_bottom = 10.0
	panel.add_theme_stylebox_override("panel", bg)
	add_child(panel)
	move_child(panel, get_child_count() - 2)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 5)
	panel.add_child(vbox)

	if has_best:
		var header := Label.new()
		header.add_theme_font_override("font", PIXEL_FONT)
		header.add_theme_font_size_override("font_size", 14)
		header.add_theme_color_override("font_color", Color(0.051, 0.910, 0.961, 0.9))
		header.text = Loc.t("MENU_BEST_RUN") if Loc else "// BEST RUN //"
		_best_run_labels["header"] = header
		vbox.add_child(header)

		var kills_lbl := Label.new()
		kills_lbl.add_theme_font_override("font", PIXEL_FONT)
		kills_lbl.add_theme_font_size_override("font_size", 18)
		kills_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.92, 0.9))
		kills_lbl.text = "%s  %d" % [Loc.t("MENU_BEST_KILLS") if Loc else "ELIMINIERUNGEN", MetaProgression.best_kills]
		_best_run_labels["kills"] = kills_lbl
		vbox.add_child(kills_lbl)

		var level_lbl := Label.new()
		level_lbl.add_theme_font_override("font", PIXEL_FONT)
		level_lbl.add_theme_font_size_override("font_size", 18)
		level_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.92, 0.9))
		level_lbl.text = "%s  %02d" % [Loc.t("MENU_BEST_LEVEL") if Loc else "LEVEL ERREICHT", MetaProgression.best_level]
		_best_run_labels["level"] = level_lbl
		vbox.add_child(level_lbl)

		if has_damage:
			var damage_lbl := Label.new()
			damage_lbl.add_theme_font_override("font", PIXEL_FONT)
			damage_lbl.add_theme_font_size_override("font_size", 18)
			damage_lbl.add_theme_color_override("font_color", Color(0.85, 0.85, 0.92, 0.9))
			damage_lbl.text = "%s  %d" % [Loc.t("MENU_BEST_DAMAGE") if Loc else "BESTER SCHADEN", int(MetaProgression.best_damage)]
			_best_run_labels["damage"] = damage_lbl
			vbox.add_child(damage_lbl)

		if MetaProgression.best_run_time > 0.0:
			var t := int(MetaProgression.best_run_time)
			var time_lbl := Label.new()
			time_lbl.add_theme_font_override("font", PIXEL_FONT)
			time_lbl.add_theme_font_size_override("font_size", 18)
			time_lbl.add_theme_color_override("font_color", Color(0.788, 0.592, 0.165, 0.9))
			@warning_ignore("integer_division")
			time_lbl.text = "%s  %d:%02d" % [Loc.t("MENU_BEST_CLEAR") if Loc else "FULL CLEAR", t / 60, t % 60]
			_best_run_labels["time"] = time_lbl
			vbox.add_child(time_lbl)

		if MetaProgression.best_endless_waves > 0:
			var endless_lbl := Label.new()
			endless_lbl.add_theme_font_override("font", PIXEL_FONT)
			endless_lbl.add_theme_font_size_override("font_size", 18)
			endless_lbl.add_theme_color_override("font_color", Color(1.0, 0.5, 0.0, 0.9))
			endless_lbl.text = "%s  %d" % [Loc.t("MENU_BEST_ENDLESS") if Loc else "ENDLOS-WELLEN", MetaProgression.best_endless_waves]
			_best_run_labels["endless"] = endless_lbl
			vbox.add_child(endless_lbl)

		var sep := HSeparator.new()
		sep.add_theme_color_override("color", Color(0.051, 0.910, 0.961, 0.15))
		sep.add_theme_constant_override("separation", 6)
		vbox.add_child(sep)

	if has_lifetime:
		var lt_header := Label.new()
		lt_header.add_theme_font_override("font", PIXEL_FONT)
		lt_header.add_theme_font_size_override("font_size", 14)
		lt_header.add_theme_color_override("font_color", Color(0.788, 0.592, 0.165, 0.65))
		lt_header.text = Loc.t("MENU_TOTAL") if Loc else "// GESAMT //"
		_best_run_labels["lt_header"] = lt_header
		vbox.add_child(lt_header)

		var runs_lbl := Label.new()
		runs_lbl.add_theme_font_override("font", PIXEL_FONT)
		runs_lbl.add_theme_font_size_override("font_size", 16)
		runs_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.70, 0.85))
		runs_lbl.text = "%s  %d" % [Loc.t("MENU_RUNS") if Loc else "RUNS", MetaProgression.runs_completed]
		_best_run_labels["runs"] = runs_lbl
		vbox.add_child(runs_lbl)

		var total_kills_lbl := Label.new()
		total_kills_lbl.add_theme_font_override("font", PIXEL_FONT)
		total_kills_lbl.add_theme_font_size_override("font_size", 16)
		total_kills_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.70, 0.85))
		total_kills_lbl.text = "%s  %d" % [Loc.t("MENU_TOTAL_KILLS") if Loc else "KILLS GESAMT", MetaProgression.total_kills_all_time]
		_best_run_labels["total_kills"] = total_kills_lbl
		vbox.add_child(total_kills_lbl)

		var total_time_s := int(MetaProgression.total_playtime_seconds)
		var total_time_lbl := Label.new()
		total_time_lbl.add_theme_font_override("font", PIXEL_FONT)
		total_time_lbl.add_theme_font_size_override("font_size", 16)
		total_time_lbl.add_theme_color_override("font_color", Color(0.65, 0.65, 0.70, 0.85))
		@warning_ignore("integer_division")
		total_time_lbl.text = "%s  %dh %02dm" % [Loc.t("MENU_PLAYTIME") if Loc else "SPIELZEIT", total_time_s / 3600, (total_time_s % 3600) / 60]
		_best_run_labels["playtime"] = total_time_lbl
		vbox.add_child(total_time_lbl)


func _on_random_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "random"
	var unlocked: Array = CHARACTERS.filter(func(c: CharacterData) -> bool:
		if c.is_unlocked:
			return true
		return MetaProgression != null and MetaProgression.has_character_unlocked(c.character_id))
	if unlocked.is_empty():
		unlocked = [CHARACTERS[0]]
	if GameManager:
		GameManager.selected_character = unlocked[randi() % unlocked.size()]
	get_tree().change_scene_to_file("res://scenes/ui/biome_select.tscn")


func _on_new_run_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "campaign"
	get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")


func _on_koop_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/coop_lobby.tscn")


func _on_endless_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if GameManager:
		GameManager.game_mode = "endless"
	get_tree().change_scene_to_file("res://scenes/ui/character_select_new.tscn")



func _on_options_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if OptionsMenu:
		OptionsMenu.open()


func _on_shop_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/unlock_shop.tscn")


func _on_credits_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var credits := CreditsScreen.new()
	_ui_root.add_child(credits)


func _on_quit_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().quit()


func _exit_tree() -> void:
	# PERF-202: User-FPS-Limit beim Verlassen des Menüs wiederherstellen.
	# Folge-Menüs cappen in ihrem _ready erneut; Gameplay läuft wieder am Limit.
	if SettingsManager:
		SettingsManager.restore_user_fps()
	# RENDER-302: Menü-Mode aufheben. set_menu_mode(false) komponiert mit dem
	# User-Setting — Postprocess wird nur an, wenn der User es nicht global aus hat.
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _connect_menu_sfx() -> void:
	for btn: Node in get_tree().get_nodes_in_group("menu_button"):
		_wire_button_sfx(btn as Button)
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
	if not OS.is_debug_build():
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
		SFX.play("menu_select", 6.0)
	if coins_label:
		var tween := create_tween()
		tween.tween_property(coins_label, "modulate", Color(1.0, 0.85, 0.1, 1.0), 0.1)
		tween.tween_property(coins_label, "modulate", Color.WHITE, 0.5)

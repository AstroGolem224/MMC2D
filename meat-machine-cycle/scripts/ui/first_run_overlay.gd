## FirstRunOverlay — Einmaliges Control-Hint-Panel fuer neue Spieler.
## Wird nur beim ersten Run angezeigt (MetaProgression.runs_completed == 0).
## Pausiert den Tree (Lesezeit ohne tickende Spawns).
## Dismiss: Bestaetigen/Pause/Mausklick oder nach AUTO_DISMISS_DELAY Sekunden.
extends CanvasLayer

const AUTO_DISMISS_DELAY: float = 14.0

var _timer: float = 0.0
var _dimmer: ColorRect = null
var _panel: Control = null
var _bar: ProgressBar = null
var _dismissed: bool = false
var _paused_tree: bool = false
var _title_lbl: Label = null
var _sub_lbl: Label = null
var _tip_lbl: Label = null
var _dismiss_lbl: Label = null
var _hint_labels: Array[Array] = []  # [[key_lbl, val_lbl, key_id, val_id, fallback_k, fallback_v], ...]


func _ready() -> void:
	name = "FirstRunOverlay"
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	if Loc and Loc.has_signal(&"language_changed") and not Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.connect(_on_language_changed)
	## Arena anhalten, solange das Briefing offen ist (nur im SP — im Koop läuft Netzwerk weiter).
	if not (CoopManager and CoopManager.is_coop()) and get_tree() and not get_tree().paused:
		get_tree().paused = true
		_paused_tree = true


func _has_external_pause_owner() -> bool:
	if OptionsMenu and OptionsMenu.visible:
		return true
	if GameManager:
		if GameManager.is_paused:
			return true
		if GameManager.current_state in [
			GameManager.GameState.UPGRADE_SELECTION,
			GameManager.GameState.SHOP,
		]:
			return true
	var tree := get_tree()
	var scene := tree.current_scene if tree else null
	if is_instance_valid(scene):
		for modal_name: String in ["UpgradeSelection", "WeaponSwapPanel", "PauseMenu"]:
			var modal := scene.find_child(modal_name, true, false) as CanvasItem
			if modal != null and modal.is_visible_in_tree():
				return true
	return false


func _exit_tree() -> void:
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if not _dismissed and _paused_tree and get_tree():
		_dismissed = true
		_paused_tree = false
		if not _has_external_pause_owner():
			get_tree().paused = false


func _on_language_changed(_lang: String) -> void:
	_apply_localized_texts()


func _apply_localized_texts() -> void:
	if is_instance_valid(_title_lbl):
		_title_lbl.text = Loc.t("FRO_TITLE") if Loc else "// ERSTES BRIEFING //"
	if is_instance_valid(_sub_lbl):
		_sub_lbl.text = Loc.t("FRO_SUBTITLE") if Loc else "Willkommen bei MeatCorp. Ueberleben ist Pflicht."
	var hints: Array
	if Loc:
		hints = [
			[Loc.t("FRO_KEY_MOVE"),    Loc.t("FRO_VAL_MOVE")],
			[Loc.t("FRO_KEY_DASH"),    Loc.t("FRO_VAL_DASH")],
			[Loc.t("FRO_KEY_WEAPON"),  Loc.t("FRO_VAL_WEAPON")],
			[Loc.t("FRO_KEY_XP"),      Loc.t("FRO_VAL_XP")],
			[Loc.t("FRO_KEY_LEVELUP"), Loc.t("FRO_VAL_LEVELUP")],
			[Loc.t("FRO_KEY_PAUSE"),   Loc.t("FRO_VAL_PAUSE")],
			[Loc.t("FRO_KEY_COINS"),   Loc.t("FRO_VAL_COINS")],
		]
	else:
		hints = [
			["WASD / Pfeiltasten", "Bewegen"],
			["SHIFT / B", "Dash — kurz ausweichen"],
			["Automatisch", "Waffe feuert von allein"],
			["XP-Kugeln", "Einsammeln zum Leveln"],
			["LEVEL UP", "Upgrade waehlen"],
			["ESC", "Pause / Zurueck"],
			["Muenzen", "Nach dem Run sammeln"],
		]
	for i in mini(_hint_labels.size(), hints.size()):
		var entry: Array = _hint_labels[i]
		var k_lbl: Label = entry[0] as Label
		var v_lbl: Label = entry[1] as Label
		if is_instance_valid(k_lbl):
			k_lbl.text = str(hints[i][0])
		if is_instance_valid(v_lbl):
			v_lbl.text = str(hints[i][1])
	if is_instance_valid(_tip_lbl):
		_tip_lbl.text = Loc.t("FRO_TIP") if Loc else "Tipp: Waffen schalten sich mit Upgrades frei. Jeder Charakter hat andere Staerken."
	if is_instance_valid(_dismiss_lbl):
		_dismiss_lbl.text = Loc.t("FRO_DISMISS") if Loc else "[ ENTER / Klick zum Fortfahren ]"


func _process(delta: float) -> void:
	if _dismissed or _has_external_pause_owner():
		return
	_timer += delta
	if _bar:
		_bar.value = clampf(1.0 - _timer / AUTO_DISMISS_DELAY, 0.0, 1.0)
	if _timer >= AUTO_DISMISS_DELAY:
		_dismiss()


## Dismiss nur auf explizites Bestaetigen/Abbrechen/Pause/Mausklick — instinktives WASD beim
## Run-Start darf das Briefing nicht ungelesen wegdruecken.
func _unhandled_input(event: InputEvent) -> void:
	if _dismissed or _has_external_pause_owner():
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_dismiss()
		get_viewport().set_input_as_handled()


func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	if _dimmer and is_instance_valid(_dimmer):
		_dimmer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _paused_tree and get_tree():
		_paused_tree = false
		if not _has_external_pause_owner():
			get_tree().paused = false
	if _panel and not (SettingsManager and SettingsManager.get_reduced_motion()):
		var tween := create_tween()
		tween.tween_property(_panel, "modulate:a", 0.0, 0.35)
		if _dimmer and is_instance_valid(_dimmer):
			tween.parallel().tween_property(_dimmer, "modulate:a", 0.0, 0.35)
		tween.tween_callback(queue_free)
	else:
		queue_free()


func _build_ui() -> void:
	_hint_labels.clear()
	_dimmer = ColorRect.new()
	_dimmer.name = "Dimmer"
	_dimmer.color = Color(0.015, 0.024, 0.042, 0.72)
	_dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	## STOP konsumiert Mausklicks vor _unhandled_input — Klick-Dismiss direkt am Dimmer.
	_dimmer.gui_input.connect(func(ev: InputEvent) -> void:
		if _dismissed or _has_external_pause_owner():
			return
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_dismiss()
	)
	add_child(_dimmer)

	var center := CenterContainer.new()
	center.name = "BriefingCenter"
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_panel = PanelContainer.new()
	_panel.name = "BriefingTerminalPanel"
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.custom_minimum_size = Vector2(840.0, 0.0)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(38.0, 28.0))
	center.add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.add_child(vbox)

	var hazard := PixelMenuStyle.make_hazard_bar(10.0)
	vbox.add_child(hazard)

	# Title
	_title_lbl = _lbl("", 28, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_lbl.add_theme_constant_override("outline_size", 3)
	_title_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.03, 0.06, 0.95))
	vbox.add_child(_title_lbl)

	_sub_lbl = _lbl("", 16, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_sub_lbl)

	vbox.add_child(_sep())

	# Controls grid in Pixel-Inset-Well
	var grid_panel := PanelContainer.new()
	grid_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	grid_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(26.0, 18.0))
	vbox.add_child(grid_panel)

	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 40)
	grid.add_theme_constant_override("v_separation", 10)
	grid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grid_panel.add_child(grid)

	for _i in 7:
		var key_lbl := _lbl("", 15, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val_lbl := _lbl("", 16, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key_lbl)
		grid.add_child(val_lbl)
		_hint_labels.append([key_lbl, val_lbl])

	# Tip
	_tip_lbl = _lbl("", 15, PixelMenuStyle.COL_GREEN_BRIGHT, PixelMenuStyle.FONT_MONO)
	_tip_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(_tip_lbl)

	vbox.add_child(_sp(4))

	# Progress bar (auto-dismiss timer, crisp 0px pixel bar)
	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.value    = 1.0
	_bar.custom_minimum_size = Vector2(0, 8)
	_bar.show_percentage = false
	_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.032, 0.052, 0.084, 0.96)
	bar_bg.border_color = Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.35)
	bar_bg.set_border_width_all(1)
	bar_bg.set_corner_radius_all(0)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = PixelMenuStyle.COL_CYAN
	bar_fill.set_corner_radius_all(0)
	_bar.add_theme_stylebox_override("background", bar_bg)
	_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(_bar)

	# Dismiss hint
	_dismiss_lbl = _lbl("", 14, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_MONO)
	_dismiss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(_dismiss_lbl)
	_apply_localized_texts()


func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _sep() -> ColorRect:
	return PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.32))


func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c

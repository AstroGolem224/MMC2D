## FirstRunOverlay — Einmaliges Control-Hint-Panel fuer neue Spieler.
## Wird nur beim ersten Run angezeigt (MetaProgression.runs_completed == 0).
## Pausiert den Tree (Lesezeit ohne tickende Spawns).
## Dismiss: Bestaetigen/Pause/Mausklick oder nach AUTO_DISMISS_DELAY Sekunden.
extends CanvasLayer

const PIXEL_FONT := preload("res://assets/fonts/iceland_regular.ttf")
const JETBRAINS  := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

const AUTO_DISMISS_DELAY: float = 14.0

var _timer: float = 0.0
var _panel: Control = null
var _bar: ProgressBar = null
var _dismissed: bool = false


func _ready() -> void:
	layer = 8
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	## Arena anhalten, solange das Briefing offen ist (process_mode ALWAYS haelt uns am Leben).
	get_tree().paused = true


func _process(delta: float) -> void:
	if _dismissed:
		return
	_timer += delta
	if _bar:
		_bar.value = clampf(1.0 - _timer / AUTO_DISMISS_DELAY, 0.0, 1.0)
	if _timer >= AUTO_DISMISS_DELAY:
		_dismiss()


## Dismiss nur auf explizites Bestaetigen/Pause/Mausklick — instinktives WASD beim
## Run-Start darf das Briefing nicht ungelesen wegdruecken.
func _unhandled_input(event: InputEvent) -> void:
	if _dismissed:
		return
	if event.is_action_pressed(&"ui_accept") or event.is_action_pressed(&"pause"):
		_dismiss()
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_dismiss()
		get_viewport().set_input_as_handled()


func _dismiss() -> void:
	if _dismissed:
		return
	_dismissed = true
	get_tree().paused = false
	if _panel:
		var tween := create_tween()
		tween.tween_property(_panel, "modulate:a", 0.0, 0.35)
		tween.tween_callback(queue_free)
	else:
		queue_free()


func _build_ui() -> void:
	var dimmer := ColorRect.new()
	dimmer.color = Color(0.0, 0.0, 0.0, 0.52)
	dimmer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dimmer.mouse_filter = Control.MOUSE_FILTER_STOP
	## STOP konsumiert Mausklicks vor _unhandled_input — Klick-Dismiss direkt am Dimmer.
	dimmer.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed:
			_dismiss()
	)
	add_child(dimmer)

	_panel = PanelContainer.new()
	var ps := StyleBoxFlat.new()
	ps.bg_color = Color(0.04, 0.06, 0.10, 0.96)
	ps.border_color = Color(0.051, 0.910, 0.961, 0.85)
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(6)
	ps.content_margin_left = 48
	ps.content_margin_right = 48
	ps.content_margin_top = 36
	ps.content_margin_bottom = 32
	_panel.add_theme_stylebox_override("panel", ps)
	_panel.set_anchors_preset(Control.PRESET_CENTER)
	_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_panel.grow_vertical   = Control.GROW_DIRECTION_BOTH
	_panel.offset_left  = -420
	_panel.offset_right =  420
	_panel.offset_top   = -270
	_panel.offset_bottom =  270
	add_child(_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 14)
	_panel.add_child(vbox)

	# Title
	var title := _lbl(Loc.t("FRO_TITLE") if Loc else "// ERSTES BRIEFING //", 30, Color(0.051, 0.910, 0.961), PIXEL_FONT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(title)

	var sub := _lbl(Loc.t("FRO_SUBTITLE") if Loc else "Willkommen bei MeatCorp. Ueberleben ist Pflicht.", 17, Color(0.55, 0.55, 0.60), JETBRAINS)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(sub)

	vbox.add_child(_sep())
	vbox.add_child(_sp(4))

	# Controls grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 48)
	grid.add_theme_constant_override("v_separation", 10)
	vbox.add_child(grid)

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
	for pair in hints:
		var key_lbl := _lbl(pair[0], 18, Color(0.788, 0.592, 0.165), PIXEL_FONT)
		key_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var val_lbl := _lbl(pair[1], 18, Color(0.82, 0.82, 0.82, 0.9), JETBRAINS)
		val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(key_lbl)
		grid.add_child(val_lbl)

	vbox.add_child(_sp(10))
	vbox.add_child(_sep())
	vbox.add_child(_sp(4))

	# Tip
	var tip := _lbl(Loc.t("FRO_TIP") if Loc else "Tipp: Waffen schalten sich mit Upgrades frei. Jeder Charakter hat andere Staerken.", 15, Color(0.45, 0.75, 0.45, 0.85), JETBRAINS)
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(tip)

	vbox.add_child(_sp(12))

	# Progress bar (auto-dismiss timer)
	_bar = ProgressBar.new()
	_bar.min_value = 0.0
	_bar.max_value = 1.0
	_bar.value    = 1.0
	_bar.custom_minimum_size = Vector2(0, 4)
	_bar.show_percentage = false
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color(0.1, 0.1, 0.15)
	bar_bg.set_corner_radius_all(2)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color(0.051, 0.910, 0.961, 0.6)
	bar_fill.set_corner_radius_all(2)
	_bar.add_theme_stylebox_override("background", bar_bg)
	_bar.add_theme_stylebox_override("fill", bar_fill)
	vbox.add_child(_bar)

	# Dismiss hint
	var dismiss_lbl := _lbl(Loc.t("FRO_DISMISS") if Loc else "[ ENTER / Klick zum Fortfahren ]", 14, Color(0.35, 0.35, 0.40), JETBRAINS)
	dismiss_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(dismiss_lbl)


func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _sep() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_color_override("color", Color(0.051, 0.910, 0.961, 0.20))
	return s


func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

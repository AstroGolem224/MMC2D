## Pause-Menue: Sichtbarkeit mit GameManager.pause_game synchronisiert.
## PROCESS_MODE_ALWAYS noetig, damit Menue bei get_tree().paused reagieren kann.
## Input-Handling in _unhandled_input, damit andere Nodes nicht blockiert werden.
## NEUSTART: Resetzt Run via RunManager.start_run() und laedt aktuelle Szene neu.
extends Control

const _FONT_GENOS := preload("res://assets/fonts/genos_regular.ttf")

const _STAT_ROWS: Array = [
	["stat_hp",        "HP"],
	["stat_armor",     "RÜSTUNG"],
	["stat_dodge",     "DODGE"],
	["stat_dmg",       "DMG"],
	["stat_crit",      "CRIT"],
	["stat_critdmg",   "CRIT DMG"],
	["stat_multishot", "MULTISHOT"],
	["stat_split",     "SPLIT"],
	["stat_pierce",    "DURCHDRING"],
	["stat_atkspeed",  "ATK SPEED"],
	["stat_luck",      "GLÜCK"],
]

var _char_stats_grid: GridContainer = null
var _stat_value_labels: Dictionary = {}

func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus:
		EventBus.pause_toggled.connect(_on_pause_toggled)
	if Loc:
		Loc.language_changed.connect(_on_language_changed)
	_refresh_loc()
	_style_resume_button()
	_style_quit_buttons()
	_build_char_stats_grid()


## STAB-101: EventBus + Loc (Autoloads) ueberleben dieses szenengebundene Menue —
## Connections beim Szenenwechsel trennen.
func _exit_tree() -> void:
	if EventBus and EventBus.pause_toggled.is_connected(_on_pause_toggled):
		EventBus.pause_toggled.disconnect(_on_pause_toggled)
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)


func _build_char_stats_grid() -> void:
	var vbox := get_node_or_null("Modal/VBox") as VBoxContainer
	if not vbox:
		return

	var modal := get_node_or_null("Modal") as PanelContainer
	if modal:
		modal.offset_top    = -340.0
		modal.offset_bottom =  340.0

	var sep := HSeparator.new()
	sep.modulate = Color(0.055, 0.91, 0.957, 0.15)

	var grid := GridContainer.new()
	grid.name = "CharStatsGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 5)

	var stats_label := vbox.get_node_or_null("StatsLabel")
	var insert_idx: int = stats_label.get_index() + 1 if stats_label else vbox.get_child_count()
	vbox.add_child(sep)
	vbox.move_child(sep, insert_idx)
	vbox.add_child(grid)
	vbox.move_child(grid, insert_idx + 1)

	_char_stats_grid = grid
	_stat_value_labels.clear()
	for row in _STAT_ROWS:
		_build_stat_row(grid, row[0], row[1])


func _build_stat_row(grid: GridContainer, icon_id: String, lbl_text: String) -> void:
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 6)

	var icon_path := "res://assets/ui/stat_icons/%s.png" % icon_id
	if ResourceLoader.exists(icon_path):
		var tex := load(icon_path) as Texture2D
		if tex:
			var tex_rect := TextureRect.new()
			tex_rect.texture = tex
			tex_rect.custom_minimum_size = Vector2(14, 14)
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			left.add_child(tex_rect)

	var name_lbl := Label.new()
	name_lbl.text = lbl_text
	name_lbl.add_theme_font_override("font", _FONT_GENOS)
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.435, 0.545, 0.584, 1.0))
	name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(name_lbl)
	grid.add_child(left)

	var val_lbl := Label.new()
	val_lbl.text = "—"
	val_lbl.add_theme_font_override("font", _FONT_GENOS)
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", Color(0.055, 0.91, 0.957, 1.0))
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(val_lbl)

	_stat_value_labels[icon_id] = val_lbl


## Resume als "safe primary action" markieren (grüner Akzent) — visuelle Trennung von destruktiven Quit-Buttons.
func _style_resume_button() -> void:
	var btn := get_node_or_null("Modal/VBox/ResumeButton") as Button
	if not btn:
		return
	var safe_color := Color("#4ADE80")          # neon green
	var dim_safe := Color(safe_color.r, safe_color.g, safe_color.b, 0.55)
	var faint_safe := Color(safe_color.r, safe_color.g, safe_color.b, 0.18)

	btn.add_theme_color_override("font_color", safe_color)
	btn.add_theme_color_override("font_hover_color", Color("#A7F3D0"))
	btn.add_theme_color_override("font_focus_color", Color("#A7F3D0"))

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = faint_safe
	sb_n.border_color = dim_safe
	sb_n.set_border_width_all(2)
	sb_n.set_corner_radius_all(4)
	sb_n.content_margin_left = 32; sb_n.content_margin_right = 32
	sb_n.content_margin_top = 10; sb_n.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", sb_n)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(safe_color.r, safe_color.g, safe_color.b, 0.35)
	sb_h.border_color = safe_color
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)


func _style_quit_buttons() -> void:
	var danger_color := UITheme.DANGER if UITheme else Color(1.0, 0.168, 0.352)  # SWARM-UX-05: kanonisches Danger-Rot
	var dim_danger := Color(danger_color.r, danger_color.g, danger_color.b, 0.4)
	var faint_danger := Color(danger_color.r, danger_color.g, danger_color.b, 0.15)
	
	for path in ["Modal/VBox/QuitButton", "Modal/VBox/QuitDesktopButton"]:
		var btn := get_node_or_null(path) as Button
		if not btn:
			continue
		btn.add_theme_color_override("font_color", dim_danger)
		btn.add_theme_color_override("font_hover_color", danger_color)
		btn.add_theme_color_override("font_focus_color", danger_color)
		
		var sb_n := StyleBoxFlat.new()
		sb_n.bg_color = Color(0.03, 0.03, 0.04, 0.8)
		sb_n.border_color = dim_danger
		sb_n.set_border_width_all(1)
		sb_n.set_corner_radius_all(4)
		sb_n.content_margin_left = 32; sb_n.content_margin_right = 32
		sb_n.content_margin_top = 10; sb_n.content_margin_bottom = 10
		btn.add_theme_stylebox_override("normal", sb_n)
		
		var sb_h := sb_n.duplicate() as StyleBoxFlat
		sb_h.bg_color = faint_danger
		sb_h.border_color = danger_color
		btn.add_theme_stylebox_override("hover", sb_h)
		btn.add_theme_stylebox_override("pressed", sb_h)
		btn.add_theme_stylebox_override("focus", sb_h)


func _on_language_changed(_lang: String) -> void:
	_refresh_loc()


func _refresh_loc() -> void:
	if not Loc:
		return
	var title := get_node_or_null("Modal/VBox/Title")
	if title:
		title.text = "// %s //" % Loc.t("HUD_PAUSE")
	var resume_btn := get_node_or_null("Modal/VBox/ResumeButton")
	if resume_btn:
		resume_btn.text = Loc.t("HUD_RESUME")
	var restart_btn := get_node_or_null("Modal/VBox/RestartButton")
	if restart_btn:
		restart_btn.text = Loc.t("PAUSE_RESTART")
	var options_btn := get_node_or_null("Modal/VBox/OptionsButton")
	if options_btn:
		options_btn.text = Loc.t("HUD_OPTIONS")
	var quit_btn := get_node_or_null("Modal/VBox/QuitButton")
	if quit_btn:
		quit_btn.text = Loc.t("PAUSE_QUIT_MENU")
	var quit_desktop_btn := get_node_or_null("Modal/VBox/QuitDesktopButton")
	if quit_desktop_btn:
		quit_desktop_btn.text = Loc.t("MENU_QUIT")


func _on_pause_toggled(is_paused: bool) -> void:
	visible = is_paused
	if is_paused:
		_update_stats()
		_update_char_stats()


## _input statt _unhandled_input: wenn das Menue offen ist, schluckt Godot's GUI ESC als
## ui_cancel (Focus auf Buttons), bevor _unhandled_input feuert. Wir greifen frueh ab
## und akzeptieren das Event, damit's nicht zusaetzlich main.gd toggled.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	## Options-Overlay liegt NUR optisch ueber dem Pause-Menue — ESC dort darf nicht
	## das Spiel hinter dem offenen Options-Screen resumen (MMCOptions schließt selbst).
	if OptionsMenu and OptionsMenu.visible:
		return
	if event.is_action_pressed(&"pause"):
		_on_resume_pressed()
		get_viewport().set_input_as_handled()


func _show_pause() -> void:
	visible = true
	if GameManager:
		GameManager.pause_game()
	var resume_btn := get_node_or_null("Modal/VBox/ResumeButton")
	if resume_btn:
		resume_btn.grab_focus()


func _update_stats() -> void:
	var stats_label: Label = get_node_or_null("Modal/VBox/StatsLabel")
	if stats_label == null or not RunManager:
		return
	var stats := RunManager.get_run_stats()
	var total_secs := int(stats.get("time_seconds", 0.0))
	@warning_ignore("integer_division")
	var mins := total_secs / 60
	var secs := total_secs % 60
	var kills: int = stats.get("kills", 0)
	var level := RunManager.xp_level
	var t_time := Loc.t("HUD_TIME") if Loc else "ZEIT"
	var t_kills := Loc.t("HUD_KILLS") if Loc else "KILLS"
	var t_level := Loc.t("HUD_LEVEL") if Loc else "LEVEL"
	stats_label.text = "%s  %02d:%02d\n%s  %d\n%s  %d" % [t_time, mins, secs, t_kills, kills, t_level, level]


func _update_char_stats() -> void:
	if _stat_value_labels.is_empty():
		return

	var player: Node = get_tree().get_first_node_in_group("player")
	var stats: CharacterStats = null
	var hp_current := 0.0
	var hp_max     := 0.0

	if player:
		## get() nötig da CharacterController kein statisch bekannter Typ hier — verhindert false-positive Typfehler
		stats = player.get("stats") as CharacterStats
		var hc := player.get_node_or_null("HealthComponent")
		if hc:
			hp_current = hc.current_hp
			hp_max     = hc.max_hp

	_set_stat("stat_hp",        _fmt_hp(hp_current, hp_max))
	_set_stat("stat_armor",     "%d" % int(stats.get_effective_armor()) if stats else "—")
	_set_stat("stat_dodge",     _fmt_pct(minf(stats.dodge_chance, 1.0)) if stats else "—")
	_set_stat("stat_dmg",       "%.1f" % stats.get_effective_damage() if stats else "—")
	_set_stat("stat_crit",      _fmt_pct(stats.get_effective_crit_chance()) if stats else "—")
	_set_stat("stat_critdmg",   "%.1f ×" % stats.crit_multiplier if stats else "—")
	_set_stat("stat_multishot", "%d" % stats.projectile_count if stats else "—")
	_set_stat("stat_split",     "%d" % stats.projectile_split if stats else "—")
	_set_stat("stat_pierce",    "%d" % stats.projectile_pierce if stats else "—")
	_set_stat("stat_atkspeed",  _fmt_atkspd(stats))
	_set_stat("stat_luck",      "%d" % int(stats.luck) if stats else "—")


func _set_stat(id: String, value: String) -> void:
	if _stat_value_labels.has(id):
		(_stat_value_labels[id] as Label).text = value


func _fmt_hp(current: float, max_val: float) -> String:
	if max_val <= 0.0:
		return "—"
	return "%d / %d" % [int(current), int(max_val)]


func _fmt_pct(value: float) -> String:
	return "%d %%" % int(value * 100.0)


func _fmt_atkspd(stats: CharacterStats) -> String:
	if not stats:
		return "—"
	var bonus := int((stats.get_effective_attack_speed() - 1.0) * 100.0)
	return "+%d %%" % bonus if bonus >= 0 else "%d %%" % bonus


func _on_resume_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	visible = false
	if GameManager:
		GameManager.resume_game()


func _on_restart_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	visible = false
	if GameManager:
		GameManager.resume_game()
	var target: String
	if GameManager and GameManager.game_mode == "arena":
		target = "res://scenes/arenas/arena_main.tscn"
	elif RunManager and RunManager.selected_biome_scene != "":
		target = RunManager.selected_biome_scene
	else:
		target = RunManager.ARENA_SEQUENCE[0] if (RunManager and not RunManager.ARENA_SEQUENCE.is_empty()) else "res://scenes/arenas/main.tscn"
	var target_index := RunManager.selected_biome_index if RunManager else 0
	if RunManager:
		RunManager.prepare_retry(target, target_index)
	if GameManager:
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
		# LOAD-401: Restart lädt eine schwere Arena → threaded mit Loading-Overlay.
		GameManager.transition_to_scene(target)
	else:
		get_tree().change_scene_to_file(target)


func _on_options_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if OptionsMenu:
		OptionsMenu.open()


## Resume vor Quit noetig — GameManager speichert State; ohne resume bleibt Pause aktiv.
## Confirm-Dialog analog Desktop-Quit: Run-Fortschritt geht verloren.
func _on_quit_to_menu_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var dlg := ConfirmationDialog.new()
	dlg.title = Loc.t("PAUSE_QUIT_MENU_TITLE") if Loc else "Quit to Main Menu?"
	dlg.dialog_text = Loc.t("PAUSE_QUIT_MENU_CONFIRM") if Loc else "Current run progress will be lost."
	dlg.ok_button_text = Loc.t("PAUSE_QUIT_CONFIRM_OK") if Loc else "Quit"
	dlg.cancel_button_text = Loc.t("UI_CANCEL") if Loc else "Cancel"
	add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(func() -> void:
		visible = false
		if RunManager:
			RunManager.end_run()
		if GameManager:
			GameManager.resume_game()
			GameManager.quit_to_main_menu()
	)
	dlg.canceled.connect(dlg.queue_free)
	dlg.close_requested.connect(dlg.queue_free)

func _on_quit_game_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var dlg := ConfirmationDialog.new()
	dlg.title = Loc.t("PAUSE_QUIT_DESKTOP_TITLE") if Loc else "Quit to Desktop?"
	dlg.dialog_text = Loc.t("PAUSE_QUIT_DESKTOP_CONFIRM") if Loc else "Current run progress will be lost."
	dlg.ok_button_text = Loc.t("PAUSE_QUIT_CONFIRM_OK") if Loc else "Quit"
	dlg.cancel_button_text = Loc.t("UI_CANCEL") if Loc else "Cancel"
	add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(func() -> void:
		if GameManager:
			GameManager.resume_game()
		get_tree().quit()
	)
	dlg.canceled.connect(dlg.queue_free)
	dlg.close_requested.connect(dlg.queue_free)

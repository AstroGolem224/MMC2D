## Pause-Menue: 2-Spalten-Pixelart-Terminal (MMC2D v0.4).
## Sichtbarkeit mit GameManager.pause_game synchronisiert.
## PROCESS_MODE_ALWAYS noetig, damit Menue bei get_tree().paused reagieren kann.
## Links: Aktionen (WEITER, NEUSTART, OPTIONEN, HAUPTMENUE, BEENDEN) + Tastatur/Gamepad-Fokus.
## Rechts: Live-Mitarbeiterakte (Charakter/Biom, aktive Waffen-Icons, alle 11 Stats).
extends Control

const _STAT_ROWS: Array = [
	["stat_hp",        "PAUSE_STAT_HP",        "HP"],
	["stat_armor",     "PAUSE_STAT_ARMOR",     "ARMOR"],
	["stat_dodge",     "PAUSE_STAT_DODGE",     "DODGE"],
	["stat_dmg",       "PAUSE_STAT_DMG",       "DMG"],
	["stat_crit",      "PAUSE_STAT_CRIT",      "CRIT"],
	["stat_critdmg",   "PAUSE_STAT_CRITDMG",   "CRIT DMG"],
	["stat_multishot", "PAUSE_STAT_MULTISHOT", "MULTISHOT"],
	["stat_split",     "PAUSE_STAT_SPLIT",     "SPLIT"],
	["stat_pierce",    "PAUSE_STAT_PIERCE",    "PIERCE"],
	["stat_atkspeed",  "PAUSE_STAT_ATKSPEED",  "ATK SPEED"],
	["stat_luck",      "PAUSE_STAT_LUCK",      "LUCK"],
]

@onready var _modal: PanelContainer          = %Modal
@onready var _title_lbl: Label               = %Title
@onready var _context_lbl: Label             = %ContextLabel
@onready var _stats_badge: PanelContainer    = %StatsBadge
@onready var _stats_label: Label             = %StatsLabel
@onready var _resume_btn: Button             = %ResumeButton
@onready var _restart_btn: Button            = %RestartButton
@onready var _options_btn: Button            = %OptionsButton
@onready var _quit_btn: Button               = %QuitButton
@onready var _quit_desktop_btn: Button       = %QuitDesktopButton
@onready var _right_panel: PanelContainer    = %RightPanel
@onready var _right_vbox: VBoxContainer      = %RightVBox
@onready var _char_tag_lbl: Label            = %CharTag
@onready var _weapons_row: HBoxContainer     = %WeaponsRow
@onready var _char_stats_grid: GridContainer = %CharStatsGrid

var _stat_name_labels: Dictionary = {}
var _stat_value_labels: Dictionary = {}
var _ordered_buttons: Array[Button] = []
var _weapon_by_id: Dictionary = {}
var _active_confirm_dialog: ConfirmationDialog = null


func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w
	if EventBus:
		EventBus.pause_toggled.connect(_on_pause_toggled)
	if Loc:
		Loc.language_changed.connect(_on_language_changed)
	if OptionsMenu and OptionsMenu.has_signal(&"closed") and not OptionsMenu.closed.is_connected(_on_options_closed):
		OptionsMenu.closed.connect(_on_options_closed)
	_apply_pixelart_styling()
	_build_char_stats_grid()
	_refresh_loc()
	_wire_focus_chain()
	_wire_button_sfx()


## STAB-101: EventBus + Loc (Autoloads) ueberleben dieses szenengebundene Menue —
## Connections beim Szenenwechsel trennen.
func _exit_tree() -> void:
	if is_instance_valid(_active_confirm_dialog):
		_active_confirm_dialog.hide()
		_active_confirm_dialog.queue_free()
		_active_confirm_dialog = null
	if EventBus and EventBus.pause_toggled.is_connected(_on_pause_toggled):
		EventBus.pause_toggled.disconnect(_on_pause_toggled)
	if Loc and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if OptionsMenu and OptionsMenu.has_signal(&"closed") and OptionsMenu.closed.is_connected(_on_options_closed):
		OptionsMenu.closed.disconnect(_on_options_closed)


func _apply_pixelart_styling() -> void:
	if _modal:
		_modal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_modal.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(26.0, 20.0))

	var root_vbox := _modal.get_node_or_null("RootVBox") as VBoxContainer if _modal else null
	if root_vbox:
		# Industrieller Hazard-Strip ganz oben + Pixel-Trenner unter dem Header
		var hazard := PixelMenuStyle.make_hazard_bar(10.0)
		root_vbox.add_child(hazard)
		root_vbox.move_child(hazard, 0)

		var header_div := PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.34))
		root_vbox.add_child(header_div)
		root_vbox.move_child(header_div, 2)

	if _stats_badge:
		_stats_badge.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_stats_badge.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 22.0, 16.0, 8.0))

	if _right_panel:
		_right_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_right_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(18.0, 14.0))

	if _right_vbox:
		var div := PixelMenuStyle.make_pixel_divider(Color(0.153, 0.898, 1.0, 0.24))
		div.name = "DossierDivider"
		var grid_idx := _char_stats_grid.get_index() if _char_stats_grid else _right_vbox.get_child_count()
		_right_vbox.add_child(div)
		_right_vbox.move_child(div, grid_idx)

	var left_col := _resume_btn.get_parent() as VBoxContainer if _resume_btn else null
	if left_col:
		var spacer := left_col.get_node_or_null("DangerSpacer") as Control
		if spacer:
			var d_div := PixelMenuStyle.make_pixel_divider(Color(1.0, 0.168, 0.352, 0.35))
			d_div.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
			d_div.anchor_top = 0.5
			d_div.anchor_bottom = 0.5
			d_div.offset_top = -1.0
			d_div.offset_bottom = 1.0
			spacer.add_child(d_div)

	_style_resume_button()
	_style_standard_buttons()
	_style_quit_buttons()


## Resume als "safe primary action" markieren (gruener Pixel-Akzent) — visuelle Trennung von Quit-Buttons.
func _style_resume_button() -> void:
	if _resume_btn:
		PixelMenuStyle.apply_pixel_button(_resume_btn, &"green", 20, 62.0)


func _style_standard_buttons() -> void:
	if _restart_btn:
		PixelMenuStyle.apply_pixel_button(_restart_btn, &"cyan", 18, 54.0)
	if _options_btn:
		PixelMenuStyle.apply_pixel_button(_options_btn, &"cyan", 18, 54.0)


func _style_quit_buttons() -> void:
	var danger_color := UITheme.DANGER if UITheme else PixelMenuStyle.COL_DANGER  # SWARM-UX-05: kanonisches Danger-Rot
	for btn: Button in [_quit_btn, _quit_desktop_btn]:
		if not btn:
			continue
		PixelMenuStyle.apply_pixel_button(btn, &"danger", 18, 54.0)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_focus_color", danger_color.lightened(0.35))


func _wire_focus_chain() -> void:
	var in_coop: bool = CoopManager != null and CoopManager.is_coop()
	if _restart_btn:
		_restart_btn.visible = not in_coop
		_restart_btn.disabled = in_coop
	_ordered_buttons = []
	for b: Button in [_resume_btn, _restart_btn, _options_btn, _quit_btn, _quit_desktop_btn]:
		if b != null and b.visible and not b.disabled:
			_ordered_buttons.append(b)
	var n: int = _ordered_buttons.size()
	for i: int in range(n):
		var btn: Button = _ordered_buttons[i]
		var prev_btn: Button = _ordered_buttons[(i - 1 + n) % n]
		var next_btn: Button = _ordered_buttons[(i + 1) % n]
		btn.focus_neighbor_top = btn.get_path_to(prev_btn)
		btn.focus_neighbor_bottom = btn.get_path_to(next_btn)
		btn.focus_previous = btn.get_path_to(prev_btn)
		btn.focus_next = btn.get_path_to(next_btn)


func _wire_button_sfx() -> void:
	for btn: Button in _ordered_buttons:
		if not btn.focus_entered.is_connected(_on_btn_nav_sfx):
			btn.focus_entered.connect(_on_btn_nav_sfx)
		if not btn.mouse_entered.is_connected(_on_btn_nav_sfx):
			btn.mouse_entered.connect(_on_btn_nav_sfx)


func _on_btn_nav_sfx() -> void:
	if visible and SFX and SFX.has_sound("menu_select"):
		SFX.play("menu_select", -18.0)


func _build_char_stats_grid() -> void:
	if not _char_stats_grid:
		return
	for child: Node in _char_stats_grid.get_children():
		child.queue_free()
	_stat_name_labels.clear()
	_stat_value_labels.clear()
	for row: Array in _STAT_ROWS:
		var lbl_txt := Loc.t(str(row[1])) if Loc else str(row[2])
		_build_stat_cell(_char_stats_grid, str(row[0]), lbl_txt)


func _build_stat_cell(grid: GridContainer, icon_id: String, lbl_text: String) -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.055, 0.082, 0.125, 0.85)
	sb.border_color = Color(0.153, 0.898, 1.0, 0.22)
	sb.set_border_width_all(1)
	sb.content_margin_left = 12.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 11.0
	sb.content_margin_bottom = 11.0
	cell.add_theme_stylebox_override("panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 9)
	cell.add_child(hbox)

	var icon_path := "res://assets/ui/stat_icons/%s.png" % icon_id
	if ResourceLoader.exists(icon_path):
		var tex := load(icon_path) as Texture2D
		if tex:
			var tex_rect := TextureRect.new()
			tex_rect.texture = tex
			tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			tex_rect.custom_minimum_size = Vector2(22, 22)
			tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tex_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hbox.add_child(tex_rect)

	var name_lbl := Label.new()
	name_lbl.text = lbl_text
	name_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(name_lbl)

	var val_lbl := Label.new()
	val_lbl.text = "—"
	val_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	val_lbl.add_theme_font_size_override("font_size", 15)
	val_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hbox.add_child(val_lbl)

	grid.add_child(cell)
	_stat_name_labels[icon_id] = name_lbl
	_stat_value_labels[icon_id] = val_lbl


func _on_language_changed(_lang: String) -> void:
	_refresh_loc()
	if visible:
		_update_stats()
		_update_context_and_weapons()


const _ACTIONS_HEADER_LOC: Dictionary = {
	"de": "// TERMINAL-AKTIONEN //",
	"en": "// TERMINAL ACTIONS //",
	"fr": "// ACTIONS TERMINAL //",
	"it": "// AZIONI TERMINALE //",
	"es": "// ACCIONES TERMINAL //",
}

const _DOSSIER_HEADER_LOC: Dictionary = {
	"de": "// MITARBEITER-AKTE //",
	"en": "// EMPLOYEE DOSSIER //",
	"fr": "// DOSSIER EMPLOYÉ //",
	"it": "// DOSSIER DIPENDENTE //",
	"es": "// EXPEDIENTE EMPLEADO //",
}


func _refresh_loc() -> void:
	if not Loc:
		return
	var lang: String = Loc.get_language()
	if _title_lbl:
		_title_lbl.text = "// %s //" % Loc.t("HUD_PAUSE")
	var actions_hdr := get_node_or_null("%ActionsHeader") as Label
	if actions_hdr:
		actions_hdr.text = str(_ACTIONS_HEADER_LOC.get(lang, _ACTIONS_HEADER_LOC["en"]))
	var dossier_hdr := get_node_or_null("%DossierHeader") as Label
	if dossier_hdr:
		dossier_hdr.text = str(_DOSSIER_HEADER_LOC.get(lang, _DOSSIER_HEADER_LOC["en"]))
	for row: Array in _STAT_ROWS:
		var sid := str(row[0])
		if _stat_name_labels.has(sid) and is_instance_valid(_stat_name_labels[sid]):
			(_stat_name_labels[sid] as Label).text = Loc.t(str(row[1]))
	if _resume_btn:
		_resume_btn.text = Loc.t("HUD_RESUME")
	if _restart_btn:
		_restart_btn.text = Loc.t("PAUSE_RESTART")
	if _options_btn:
		_options_btn.text = Loc.t("HUD_OPTIONS")
	if _quit_btn:
		_quit_btn.text = Loc.t("PAUSE_QUIT_MENU")
	if _quit_desktop_btn:
		_quit_desktop_btn.text = Loc.t("MENU_QUIT")


func _on_pause_toggled(is_paused: bool) -> void:
	visible = is_paused
	if not is_paused:
		if is_instance_valid(_active_confirm_dialog):
			_active_confirm_dialog.hide()
			_active_confirm_dialog.queue_free()
			_active_confirm_dialog = null
		return
	_wire_focus_chain()
	_update_stats()
	_update_char_stats()
	_update_context_and_weapons()
	if _resume_btn:
		_resume_btn.grab_focus()


func _on_options_closed() -> void:
	if visible and is_inside_tree() and is_instance_valid(_options_btn):
		_options_btn.grab_focus.call_deferred()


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
	if _active_confirm_dialog != null and is_instance_valid(_active_confirm_dialog) and _active_confirm_dialog.visible:
		return
	if event.is_action_pressed(&"pause") or event.is_action_pressed(&"ui_cancel"):
		_on_resume_pressed()
		get_viewport().set_input_as_handled()
		return
	if event is InputEventKey and event.pressed and not event.echo and not _ordered_buttons.is_empty():
		var key_event := event as InputEventKey
		var step := 0
		if key_event.keycode == KEY_W or key_event.physical_keycode == KEY_W or key_event.keycode == KEY_UP:
			step = -1
		elif key_event.keycode == KEY_S or key_event.physical_keycode == KEY_S or key_event.keycode == KEY_DOWN:
			step = 1
		elif key_event.keycode == KEY_SPACE or key_event.keycode == KEY_ENTER or key_event.keycode == KEY_KP_ENTER:
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and _ordered_buttons.has(focused):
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


func _show_pause() -> void:
	if GameManager and GameManager.has_blocking_modal():
		return
	visible = true
	if GameManager:
		GameManager.pause_game()
	_wire_focus_chain()
	_update_stats()
	_update_char_stats()
	_update_context_and_weapons()
	if _resume_btn:
		_resume_btn.grab_focus()


func _update_stats() -> void:
	if _stats_label == null or not RunManager:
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
	var parts := "%s %02d:%02d   |   %s %d   |   %s %d" % [t_time, mins, secs, t_kills, kills, t_level, level]
	var max_combo: int = int(stats.get("max_combo", 0))
	if max_combo > 0:
		parts += "   |   %s x%d" % [Loc.t("RUN_STAT_MAX_COMBO") if Loc else "MAX COMBO", max_combo]
	var quests_done: int = int(stats.get("quests_completed", 0))
	if quests_done > 0:
		parts += "   |   %s %d" % [Loc.t("RUN_STAT_QUESTS") if Loc else "QUESTS", quests_done]
	_stats_label.text = parts


func _update_context_and_weapons() -> void:
	var player: Node = _get_local_player()
	var char_name := "—"
	if CoopManager and CoopManager.is_coop() and not CoopManager.local_character_id.is_empty():
		var local_cid := str(CoopManager.local_character_id)
		var cdata: Variant = player.get("character_data") if is_instance_valid(player) else null
		if cdata != null and cdata is Resource and str(cdata.get("character_name")) != "":
			char_name = str(cdata.get("character_name")).to_upper()
		elif GameManager and GameManager.selected_character != null and str(GameManager.selected_character.character_id) == local_cid:
			char_name = GameManager.selected_character.character_name.to_upper()
		else:
			var loc_key := "CHAR_NAME_%s" % local_cid.to_upper()
			var tr_name := Loc.t(loc_key) if Loc else loc_key
			char_name = (local_cid.replace("_", " ") if tr_name == loc_key else tr_name).to_upper()
	elif GameManager and GameManager.selected_character != null:
		char_name = GameManager.selected_character.character_name.to_upper()
	var biome_name := ""
	if RunManager:
		biome_name = ResultPixelAtmosphere.get_biome_display_name(ResultPixelAtmosphere.resolve_biome_index()).to_upper()

	var halted_txt := Loc.t("PAUSE_SYSTEM_HALTED") if Loc else "SYSTEM HALTED"
	if _char_tag_lbl:
		_char_tag_lbl.text = "ID: %s" % char_name
	if _context_lbl:
		if not biome_name.is_empty():
			_context_lbl.text = "● %s  ·  %s  ·  %s" % [halted_txt, char_name, biome_name]
		else:
			_context_lbl.text = "● %s  ·  %s" % [halted_txt, char_name]

	if not _weapons_row:
		return
	for child: Node in _weapons_row.get_children():
		child.queue_free()

	var weapon_ids: Array[StringName] = []
	if is_instance_valid(player):
		var wm := player.get_node_or_null("WeaponManager")
		if wm and wm.has_method("get_weapon_ids"):
			weapon_ids = wm.get_weapon_ids()
	if weapon_ids.is_empty() and RunManager and not RunManager.saved_weapon_ids.is_empty():
		for wid in RunManager.saved_weapon_ids:
			weapon_ids.append(StringName(wid))

	_weapons_row.visible = not weapon_ids.is_empty()
	for wid: StringName in weapon_ids:
		var wdata: WeaponData = _weapon_by_id.get(str(wid), null) as WeaponData
		var chip := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(0.06, 0.095, 0.145, 0.92)
		sb.border_color = Color(1.0, 0.549, 0.0, 0.55)
		sb.set_border_width_all(1)
		sb.content_margin_left = 6.0
		sb.content_margin_right = 10.0
		sb.content_margin_top = 4.0
		sb.content_margin_bottom = 4.0
		chip.add_theme_stylebox_override("panel", sb)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		chip.add_child(row)

		var w_icon: Texture2D = null
		var w_title: String = str(wid)
		if wdata != null:
			var view := CardView.from_weapon(wdata)
			w_icon = view.icon if (view != null and view.icon != null) else wdata.icon
			var fallback_title: String = view.title_fallback if (view != null and not view.title_fallback.is_empty()) else wdata.weapon_name
			if view != null and not view.title_key.is_empty() and Loc:
				var tr_title: String = Loc.t(view.title_key)
				w_title = fallback_title if tr_title == view.title_key else tr_title
			else:
				w_title = fallback_title

		if w_icon != null:
			var icon := TextureRect.new()
			icon.texture = w_icon
			icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			icon.custom_minimum_size = Vector2(28, 28)
			icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			row.add_child(icon)

		var wlbl := Label.new()
		wlbl.text = w_title.to_upper()
		wlbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL)
		wlbl.add_theme_font_size_override("font_size", 12)
		wlbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
		wlbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(wlbl)

		_weapons_row.add_child(chip)


func _get_local_player() -> Node:
	if PlayerQueryCache and PlayerQueryCache.has_method("get_local_player"):
		return PlayerQueryCache.get_local_player()
	if CoopManager and CoopManager.is_coop():
		for p in get_tree().get_nodes_in_group("player"):
			if is_instance_valid(p) and p.has_method("_is_my_coop_player") and bool(p.call("_is_my_coop_player")):
				return p
		return null
	return get_tree().get_first_node_in_group("player")


func _update_char_stats() -> void:
	if _stat_value_labels.is_empty():
		return

	var player: Node = _get_local_player()
	var stats: CharacterStats = null
	var hp_current := 0.0
	var hp_max     := 0.0

	if is_instance_valid(player):
		## get() nötig da CharacterController kein statisch bekannter Typ hier — verhindert false-positive Typfehler
		stats = player.get("stats") as CharacterStats
		var hc := player.get_node_or_null("HealthComponent")
		if is_instance_valid(hc):
			hp_current = hc.current_hp
			hp_max     = hc.max_hp

	_set_stat("stat_hp",        _fmt_hp(hp_current, hp_max))
	if _stat_value_labels.has("stat_hp"):
		var hp_lbl := _stat_value_labels["stat_hp"] as Label
		var hp_ratio := hp_current / maxf(hp_max, 1.0)
		var hp_col := PixelMenuStyle.COL_GREEN if hp_ratio > 0.5 else (PixelMenuStyle.COL_AMBER_BRIGHT if hp_ratio > 0.25 else PixelMenuStyle.COL_DANGER)
		hp_lbl.add_theme_color_override("font_color", hp_col)

	_set_stat("stat_armor",     "%d" % int(stats.get_effective_armor()) if stats else "—")
	_set_stat("stat_dodge",     _fmt_pct(stats.get_effective_dodge_chance()) if stats else "—")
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
	# IMP-048: Restart ist im Koop deaktiviert — Clients duerfen die Szene nicht einseitig wechseln.
	if CoopManager and CoopManager.is_coop():
		return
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
	if _active_confirm_dialog != null and is_instance_valid(_active_confirm_dialog) and _active_confirm_dialog.visible:
		return
	if SFX: SFX.play("menu_select", -5.0)
	var dlg := ConfirmationDialog.new()
	dlg.title = Loc.t("PAUSE_QUIT_MENU_TITLE") if Loc else "Quit to Main Menu?"
	dlg.dialog_text = Loc.t("PAUSE_QUIT_MENU_CONFIRM") if Loc else "Current run progress will be lost."
	dlg.ok_button_text = Loc.t("PAUSE_QUIT_CONFIRM_OK") if Loc else "Quit"
	dlg.cancel_button_text = Loc.t("UI_CANCEL") if Loc else "Cancel"
	PixelMenuStyle.apply_pixel_dialog_theme(dlg)
	add_child(dlg)
	_active_confirm_dialog = dlg
	dlg.popup_centered()
	dlg.confirmed.connect(func() -> void:
		_active_confirm_dialog = null
		visible = false
		if RunManager:
			RunManager.is_victory = false
			RunManager.end_run()
		if GameManager:
			GameManager.resume_game()
			GameManager.quit_to_main_menu()
	)
	var cleanup := func() -> void:
		if _active_confirm_dialog == dlg:
			_active_confirm_dialog = null
		dlg.queue_free()
		if visible and is_instance_valid(_quit_btn):
			_quit_btn.grab_focus.call_deferred()
	dlg.canceled.connect(cleanup)
	dlg.close_requested.connect(cleanup)


func _on_quit_game_pressed() -> void:
	if _active_confirm_dialog != null and is_instance_valid(_active_confirm_dialog) and _active_confirm_dialog.visible:
		return
	if SFX: SFX.play("menu_select", -5.0)
	var dlg := ConfirmationDialog.new()
	dlg.title = Loc.t("PAUSE_QUIT_DESKTOP_TITLE") if Loc else "Quit to Desktop?"
	dlg.dialog_text = Loc.t("PAUSE_QUIT_DESKTOP_CONFIRM") if Loc else "Current run progress will be lost."
	dlg.ok_button_text = Loc.t("PAUSE_QUIT_CONFIRM_OK") if Loc else "Quit"
	dlg.cancel_button_text = Loc.t("UI_CANCEL") if Loc else "Cancel"
	PixelMenuStyle.apply_pixel_dialog_theme(dlg)
	add_child(dlg)
	_active_confirm_dialog = dlg
	dlg.popup_centered()
	dlg.confirmed.connect(func() -> void:
		_active_confirm_dialog = null
		if GameManager:
			GameManager.resume_game()
		get_tree().quit()
	)
	var cleanup := func() -> void:
		if _active_confirm_dialog == dlg:
			_active_confirm_dialog = null
		dlg.queue_free()
		if visible and is_instance_valid(_quit_desktop_btn):
			_quit_desktop_btn.grab_focus.call_deferred()
	dlg.canceled.connect(cleanup)
	dlg.close_requested.connect(cleanup)

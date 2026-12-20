## Death Screen — Pixelart-Terminal "EMPLOYMENT TERMINATED" (MMC2D v0.4).
## Einheitlicher PixelMenuStyle ueber biom-spezifischem Hi-Bit-Pixelart-Backdrop
## mit Notbeleuchtungs-Atmosphaere, Live-Flatline-EKG, 2x3 Post-Mortem-Stats und
## Fail-Forward Next-Unlock-Hook. Volle Maus-, Tastatur- (W/S, Space/Enter) & Gamepad-Steuerung.
extends Control

const _DESIGN_W: float = 1920.0
const _DESIGN_H: float = 1080.0

var _ui_root: Control = null
var _biome_idx: int = 0
var _stat_labels: Dictionary = {}
var _retry_btn: Button = null
var _quit_btn: Button = null


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor_right = 1.0
	anchor_bottom = 1.0

	_biome_idx = ResultPixelAtmosphere.resolve_biome_index()
	if CoopManager and CoopManager.has_signal(&"session_ended") and not CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.connect(_on_coop_session_ended)

	var stats := RunManager.get_run_stats() if RunManager else {}
	var kills: int = stats.get("kills", 0)
	var raw_time: float = float(stats.get("time_seconds", 0.0))
	var time_s: float = maxf(0.0, raw_time) if is_finite(raw_time) else 0.0
	var raw_damage: float = float(stats.get("total_damage", 0.0))
	var damage: float = maxf(0.0, raw_damage) if is_finite(raw_damage) else 0.0
	@warning_ignore("integer_division")
	var minutes: int = int(time_s) / 60
	@warning_ignore("integer_division")
	var seconds: int = int(time_s) % 60
	var level: int = RunManager.xp_level if RunManager else 1

	# GD-REV P2.2 / GD-003: Reward zentral berechnen + idempotent verbuchen (kein UI-Mutieren).
	var _reward := RunRewardResolver.resolve({
		"outcome": "death",
		"kills": kills,
		"golden_parachute": MetaProgression.golden_parachute_active if MetaProgression else false,
		"scrap": RunManager.scrap if RunManager else 0,
	})
	# Delta-Modell: angezeigt wird das tatsaechlich gebuchte Delta — nach bereits
	# ausgezahlten Biom-Victories kann das 0 sein (Reward schon kassiert).
	var ncpfs: int = int(_reward.get("final_ncpfs", 0))
	if MetaProgression and RunManager:
		ncpfs = MetaProgression.book_run_reward(_reward, RunManager.run_id)

	_build_ui(kills, minutes, seconds, level, damage, ncpfs)

	if MetaProgression:
		var endless_waves: int = stats.get("endless_waves", 0)
		var rec := MetaProgression.check_and_update_highscores(kills, level, 0.0, false, damage, endless_waves)
		if rec["kills"] and _stat_labels.has("kills"):
			_add_record_badge(_stat_labels["kills"])
		if rec["level"] and _stat_labels.has("level"):
			_add_record_badge(_stat_labels["level"])
		if rec["damage"] and _stat_labels.has("damage"):
			_add_record_badge(_stat_labels["damage"])

	_wire_focus_chain()
	if is_instance_valid(_retry_btn) and not _retry_btn.disabled:
		_retry_btn.grab_focus.call_deferred()
	elif is_instance_valid(_quit_btn):
		_quit_btn.grab_focus.call_deferred()


func _exit_tree() -> void:
	if CoopManager and CoopManager.has_signal(&"session_ended") and CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.disconnect(_on_coop_session_ended)
	if SettingsManager:
		SettingsManager.restore_user_fps()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(false)


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible):
		return
	if event is InputEventKey and event.pressed and not (event as InputEventKey).echo:
		var kc := (event as InputEventKey).keycode
		if kc == KEY_W or kc == KEY_UP or kc == KEY_A or kc == KEY_LEFT:
			if is_instance_valid(_retry_btn) and not _retry_btn.disabled:
				_retry_btn.grab_focus()
				get_viewport().set_input_as_handled()
			elif is_instance_valid(_quit_btn):
				_quit_btn.grab_focus()
				get_viewport().set_input_as_handled()
		elif kc == KEY_S or kc == KEY_DOWN or kc == KEY_D or kc == KEY_RIGHT:
			if is_instance_valid(_quit_btn):
				_quit_btn.grab_focus()
				get_viewport().set_input_as_handled()


func _build_ui(kills: int, mins: int, secs: int, level: int, damage: float, ncpfs: int) -> void:
	var biome_meta := ResultPixelAtmosphere.get_biome_meta(_biome_idx)
	var biome_floor: String = String(biome_meta.get("floor", "01"))
	var biome_accent: Color = biome_meta.get("accent", PixelMenuStyle.COL_CYAN)
	var biome_name: String = ResultPixelAtmosphere.get_biome_display_name(_biome_idx).to_upper()
	var biome_sub: String = ResultPixelAtmosphere.get_biome_subtitle(_biome_idx)
	var char_info := ResultPixelAtmosphere.resolve_character_info()

	# 1) Letterbox-Untergrund
	var letterbox := ColorRect.new()
	letterbox.color = PixelMenuStyle.COL_VOID
	letterbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	letterbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(letterbox)

	# 2) Biom-spezifischer Hi-Bit-Pixelart-Backdrop (640x360 NEAREST)
	var bg_tex := TextureRect.new()
	bg_tex.name = "BiomeBackdrop"
	bg_tex.texture = ResultPixelAtmosphere.load_biome_backdrop(_biome_idx)
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	# 3) Dual-Mood Pixelart-Atmosphaere (Notbeleuchtung, Crimson-Beacon, Funken, Scanline-Glitch)
	var atmo := ResultPixelAtmosphere.new()
	atmo.name = "ResultAtmosphere"
	atmo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmo.setup(ResultPixelAtmosphere.Mode.DEATH, biome_accent)
	add_child(atmo)

	# 4) 16:9 Aspect-Ratio-Wrapper fuer alle Pixel-UI-Elemente
	var aspect := AspectRatioContainer.new()
	aspect.name = "AspectWrapper"
	aspect.ratio = _DESIGN_W / _DESIGN_H
	aspect.stretch_mode = AspectRatioContainer.STRETCH_FIT
	aspect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(aspect)

	_ui_root = Control.new()
	_ui_root.name = "UIRoot"
	_ui_root.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_ui_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ui_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	aspect.add_child(_ui_root)

	# ── Kopfzeile (Top Badge Bar) ──
	var top_bar := PanelContainer.new()
	top_bar.name = "TopHeaderBar"
	top_bar.anchor_left = 0.028; top_bar.anchor_right = 0.972
	top_bar.anchor_top = 0.024; top_bar.anchor_bottom = 0.090
	top_bar.add_theme_stylebox_override("panel", PixelMenuStyle.make_badge_panel(true, 28.0, 22.0, 10.0))
	_ui_root.add_child(top_bar)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 18)
	top_bar.add_child(top_row)

	var top_brand := _lbl("// MEAT CORP · POST-MORTEM //", 18, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	top_brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_brand)

	var top_sector := _lbl((Loc.t("DEATH_FLOOR_FMT") if Loc else "ETAGE %s · %s") % [biome_floor, biome_name], 16, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL)
	top_sector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_sector.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_sector)

	var top_status := _lbl("CONNECTION_TERMINATED // 403", 15, PixelMenuStyle.COL_DANGER_SOFT, PixelMenuStyle.FONT_MONO)
	top_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_status)

	# ── Linkes Haupt-Terminal-Panel (~50% Breite, rechts bleibt das Biom-Artwork frei!) ──
	var term := PanelContainer.new()
	term.name = "DeathTerminalPanel"
	term.anchor_left = 0.028; term.anchor_right = 0.530
	term.anchor_top = 0.108; term.anchor_bottom = 0.918
	term.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(30.0, 26.0))
	_ui_root.add_child(term)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 14)
	term.add_child(tv)

	tv.add_child(PixelMenuStyle.make_hazard_bar(12.0))

	# Post-Mortem Meta-Row
	var meta_row := HBoxContainer.new()
	meta_row.add_theme_constant_override("separation", 10)
	tv.add_child(meta_row)

	var pm_lbl := _lbl("// %s //" % Loc.t("DEATH_POSTMORTEM"), 15, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	pm_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_row.add_child(pm_lbl)

	var trace_lbl := _lbl("[REC] TRACE 0x9928-DEAD", 14, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_MONO)
	meta_row.add_child(trace_lbl)

	# Hero Header: EMPLOYMENT TERMINATED
	var header := _lbl(Loc.t("DEATH_HEADER"), 34, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_constant_override("outline_size", 4)
	header.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.95))
	tv.add_child(header)

	# Cause + Terminated-By Box
	var cause_box := PanelContainer.new()
	var csb := StyleBoxFlat.new()
	csb.bg_color = Color(0.14, 0.024, 0.046, 0.92)
	csb.border_color = PixelMenuStyle.COL_DANGER
	csb.border_width_left = 4
	csb.border_width_top = 1
	csb.border_width_right = 1
	csb.border_width_bottom = 1
	csb.content_margin_left = 16.0; csb.content_margin_right = 16.0
	csb.content_margin_top = 10.0; csb.content_margin_bottom = 10.0
	cause_box.add_theme_stylebox_override("panel", csb)
	tv.add_child(cause_box)

	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 4)
	cause_box.add_child(cv)

	var cause := _lbl(Loc.t("DEATH_CAUSE"), 15, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	cause.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(cause)

	var death_source: String = RunManager.last_damage_source if RunManager else ""
	var terminated_by_text := Loc.t("DEATH_TERM_BY") % death_source.to_upper() if death_source != "" else Loc.t("DEATH_TERM_UNKNOWN")
	var terminated_lbl := _lbl(terminated_by_text, 19, PixelMenuStyle.COL_DANGER_SOFT, PixelMenuStyle.FONT_PIXEL_BOLD)
	terminated_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cv.add_child(terminated_lbl)

	tv.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.38)))

	# 2x3 Pixel Stat Grid (kompakt & sauber proportioniert, laesst Luft fuer Buttons)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tv.add_child(grid)

	var runs_done: int = MetaProgression.runs_completed if MetaProgression else 0
	_add_grid_stat(grid, Loc.t("DEATH_STAT_KILLS"), "%d" % kills, PixelMenuStyle.COL_PAPER, "kills")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_DURATION"), "%d:%02d" % [mins, secs], PixelMenuStyle.COL_PAPER, "")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_LEVEL"), "%d" % level, PixelMenuStyle.COL_AMBER_BRIGHT, "level")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_DAMAGE"), "%d" % int(damage), PixelMenuStyle.COL_PAPER, "damage")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_PAY"), "%d MC" % ncpfs, PixelMenuStyle.COL_CYAN, "", Loc.t("DEATH_PAY_NOTE"))
	_add_grid_stat(grid, Loc.t("DEATH_DEPLOYMENTS"), "%d" % runs_done, PixelMenuStyle.COL_STEEL, "")

	var run_st := RunManager.get_run_stats() if RunManager else {}
	var r_combo := int(run_st.get("max_combo", 0))
	var r_quests := int(run_st.get("quests_completed", 0))
	var r_elites := int(run_st.get("quest_elites_killed", 0))
	if r_combo > 0 or r_quests > 0 or r_elites > 0:
		var extra_lbl := _lbl(
			"%s x%d   ·   %s %d   ·   %s %d" % [
				Loc.t("RUN_STAT_MAX_COMBO") if Loc else "MAX COMBO", r_combo,
				Loc.t("RUN_STAT_QUESTS") if Loc else "QUESTS", r_quests,
				Loc.t("RUN_STAT_ELITES") if Loc else "ELITES", r_elites,
			],
			13,
			PixelMenuStyle.COL_STEEL,
			PixelMenuStyle.FONT_MONO
		)
		extra_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tv.add_child(extra_lbl)

	# Fail-Forward Next-Unlock Bar
	var next_unlock := _get_cheapest_locked_unlock()
	if not next_unlock.is_empty():
		var coins: int = MetaProgression.meat_coins if MetaProgression else 0
		var missing: int = maxi(0, int(next_unlock["price"]) - coins)
		var nu_text: String
		if missing > 0:
			nu_text = Loc.t("DEATH_NEXT_UNLOCK") % [_unlock_display_name(next_unlock), missing]
		else:
			nu_text = Loc.t("DEATH_NEXT_UNLOCK_READY") % _unlock_display_name(next_unlock)

		var nu_panel := PanelContainer.new()
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.032, 0.088, 0.064, 0.92)
		nsb.border_color = PixelMenuStyle.COL_GREEN
		nsb.border_width_left = 4
		nsb.border_width_top = 1
		nsb.border_width_right = 1
		nsb.border_width_bottom = 1
		nsb.content_margin_left = 14.0; nsb.content_margin_right = 14.0
		nsb.content_margin_top = 8.0; nsb.content_margin_bottom = 8.0
		nu_panel.add_theme_stylebox_override("panel", nsb)
		tv.add_child(nu_panel)

		var nu_lbl := _lbl("▸ %s" % nu_text, 15, PixelMenuStyle.COL_GREEN_BRIGHT, PixelMenuStyle.FONT_MONO)
		nu_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		nu_panel.add_child(nu_lbl)

	# Action Buttons (PixelMenuStyle, volle Hoehe ohne Clipping)
	var btn_box := VBoxContainer.new()
	btn_box.add_theme_constant_override("separation", 12)
	btn_box.size_flags_vertical = Control.SIZE_SHRINK_END
	tv.add_child(btn_box)

	var is_coop_client := CoopManager != null and CoopManager.is_coop() and not CoopManager.is_host()
	_retry_btn = Button.new()
	_retry_btn.name = "RetryButton"
	if is_coop_client:
		_retry_btn.text = Loc.t("COOP_STATUS_CONNECTED_WAIT") if Loc else "Auf Host warten..."
		_retry_btn.disabled = true
	else:
		_retry_btn.text = Loc.t("DEATH_BTN_RETRY")
	PixelMenuStyle.apply_pixel_button(_retry_btn, &"amber", 20, 62.0)
	_retry_btn.pressed.connect(_on_retry_pressed)
	btn_box.add_child(_retry_btn)

	_quit_btn = Button.new()
	_quit_btn.name = "QuitButton"
	_quit_btn.text = Loc.t("DEATH_BTN_QUIT")
	PixelMenuStyle.apply_pixel_button(_quit_btn, &"danger", 18, 58.0)
	_quit_btn.pressed.connect(_on_continue_pressed)
	btn_box.add_child(_quit_btn)

	# ── Rechte Seite: Offene Biom-Buehne + schwebende Akten-Plaketten ──
	# 1) Oben rechts: Ausgefallener Mitarbeiter & Sektor-Plakette
	var plaque := PanelContainer.new()
	plaque.name = "SectorAgentPlaque"
	plaque.anchor_left = 0.625; plaque.anchor_right = 0.972
	plaque.anchor_top = 0.108; plaque.anchor_bottom = 0.252
	plaque.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(24.0, 22.0))
	_ui_root.add_child(plaque)

	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 16)
	plaque.add_child(prow)

	var char_portrait: Texture2D = char_info.get("portrait", null)
	if char_portrait != null:
		var p_frame := PanelContainer.new()
		p_frame.custom_minimum_size = Vector2(78, 78)
		p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pfb := StyleBoxFlat.new()
		pfb.bg_color = Color(0.03, 0.02, 0.035, 1.0)
		pfb.border_color = PixelMenuStyle.COL_DANGER
		pfb.set_border_width_all(2)
		pfb.content_margin_left = 3; pfb.content_margin_right = 3
		pfb.content_margin_top = 3; pfb.content_margin_bottom = 3
		p_frame.add_theme_stylebox_override("panel", pfb)
		prow.add_child(p_frame)

		var ptr := TextureRect.new()
		ptr.texture = char_portrait
		ptr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ptr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ptr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ptr.modulate = Color(0.88, 0.68, 0.72, 1.0)
		p_frame.add_child(ptr)

	var pcol := VBoxContainer.new()
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pcol.add_theme_constant_override("separation", 5)
	prow.add_child(pcol)

	pcol.add_child(_lbl(Loc.t("DEATH_PERSONNEL_DOWN") if Loc else "// PERSONAL-STATUS: AUSFALL //", 14, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD))
	pcol.add_child(_lbl(String(char_info.get("name", "KLAUS")), 22, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_PIXEL_BOLD))
	var sec_line := (Loc.t("DEATH_FLOOR_FMT") if Loc else "ETAGE %s · %s") % [biome_floor, biome_name]
	if not biome_sub.is_empty():
		sec_line += " — " + biome_sub
	var sec_lbl := _lbl(sec_line, 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	sec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pcol.add_child(sec_lbl)

	# 2) Unten rechts: Live-Flatline-EKG-Monitor
	var ecg_panel := PanelContainer.new()
	ecg_panel.name = "FlatlineMonitor"
	ecg_panel.anchor_left = 0.655; ecg_panel.anchor_right = 0.972
	ecg_panel.anchor_top = 0.720; ecg_panel.anchor_bottom = 0.918
	ecg_panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(22.0, 20.0))
	_ui_root.add_child(ecg_panel)

	var ev := VBoxContainer.new()
	ev.add_theme_constant_override("separation", 8)
	ecg_panel.add_child(ev)

	var eh := HBoxContainer.new()
	ev.add_child(eh)
	var e_title := _lbl(Loc.t("DEATH_BIOTELEMETRY") if Loc else "BIO-TELEMETRIE", 14, PixelMenuStyle.COL_DANGER, PixelMenuStyle.FONT_PIXEL_BOLD)
	e_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eh.add_child(e_title)
	eh.add_child(_lbl("PULSE: FLATLINE", 14, PixelMenuStyle.COL_DANGER_SOFT, PixelMenuStyle.FONT_MONO))

	var ecg_wave := _FlatlineEcgCanvas.new()
	ecg_wave.custom_minimum_size = Vector2(0.0, 74.0)
	ecg_wave.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ecg_wave.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ev.add_child(ecg_wave)

	var vitals := _lbl("VITALITY: 0.00%  ·  BRAIN: NULL  ·  ASSET_VALUE: 0.00 MC", 13, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_MONO)
	vitals.clip_text = true
	ev.add_child(vitals)

	# ── Fusszeile (Corporate Protocol Ticker + Steuerungs-Hint) ──
	var foot := PanelContainer.new()
	foot.name = "FooterTicker"
	foot.anchor_left = 0.028; foot.anchor_right = 0.972
	foot.anchor_top = 0.934; foot.anchor_bottom = 0.980
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.025, 0.032, 0.048, 0.94)
	fsb.border_color = Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.60)
	fsb.border_width_top = 2
	fsb.content_margin_left = 16.0; fsb.content_margin_right = 16.0
	fsb.content_margin_top = 6.0; fsb.content_margin_bottom = 6.0
	foot.add_theme_stylebox_override("panel", fsb)
	_ui_root.add_child(foot)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 18)
	foot.add_child(frow)

	var ticker := _lbl(
		"PROTOCOL 77-B: UPON FATALITY, ASSETS ARE RECLAIMED WITHIN 12 SECONDS. REPLACEMENTS ARE READY. DEBT NEVER DIES.",
		13,
		Color(PixelMenuStyle.COL_DANGER_SOFT.r, PixelMenuStyle.COL_DANGER_SOFT.g, PixelMenuStyle.COL_DANGER_SOFT.b, 0.88),
		PixelMenuStyle.FONT_MONO
	)
	ticker.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ticker.clip_text = true
	ticker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frow.add_child(ticker)

	var nav_hint := _lbl(Loc.t("DEATH_NAV_HINT") if Loc else "[W/S] AUSWAHL  ·  [SPACE / ENTER] BESTAETIGEN", 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	nav_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frow.add_child(nav_hint)


func _wire_focus_chain() -> void:
	if is_instance_valid(_retry_btn) and is_instance_valid(_quit_btn):
		_retry_btn.focus_neighbor_bottom = _quit_btn.get_path()
		_retry_btn.focus_neighbor_top = _quit_btn.get_path()
		_quit_btn.focus_neighbor_top = _retry_btn.get_path()
		_quit_btn.focus_neighbor_bottom = _retry_btn.get_path()


## Guenstigstes noch nicht gekauftes Shop-Item (Fail-Forward-Hook fuer den Footer).
## Katalog: MetaShopCatalog.ENTRIES — Boni/Artefakte tragen tier_prop, Waffen/
## Charaktere/Uniques laufen ueber ihre Kategorie-APIs (SWARM-ARCH-01).
func _get_cheapest_locked_unlock() -> Dictionary:
	if not MetaProgression:
		return {}
	var best: Dictionary = {}
	for e: Dictionary in MetaShopCatalog.ENTRIES:
		if int(e.get("price", 0)) <= 0:
			continue
		if _is_unlock_owned(e):
			continue
		if best.is_empty() or int(e["price"]) < int(best["price"]):
			best = e
	return best


const _BONI_LABELS: Dictionary = {
	&"hp": "VITAL CORE",
	&"speed": "MOBILITY MOD",
	&"atk_spd": "REFLEX CHIP",
	&"luck": "LUCK MODULE",
	&"aoe": "BLAST RADIUS",
	&"damage": "DAMAGE CORE",
	&"xp": "XP AMPLIFIER",
	&"start_upgrade": "LOADOUT PRIME",
}


## Nur Boni/Artefakte tragen ein "label" — Waffen/Charaktere/Uniques leiten den
## Anzeigenamen aus der id ab (capitalize macht aus snake_case Titel-Schreibweise).
func _unlock_display_name(e: Dictionary) -> String:
	var label := String(e.get("label", ""))
	if not label.is_empty():
		return label
	var id := StringName(e.get("id", &""))
	if _BONI_LABELS.has(id):
		return String(_BONI_LABELS[id])
	return String(id).capitalize()


func _is_unlock_owned(e: Dictionary) -> bool:
	if e.has("tier_prop"):
		var val = MetaProgression.get(e["tier_prop"])
		return bool(val) if val is bool else int(val) >= int(e.get("max_tier", 1))
	var id: StringName = StringName(e.get("id", &""))
	match e.get("category", &""):
		&"boni":
			match id:
				&"hp": return MetaProgression.hp_upgrades_bought >= 5
				&"speed": return MetaProgression.speed_upgrades_bought >= 3
				&"atk_spd": return MetaProgression.attack_speed_upgrades >= 3
				&"luck": return MetaProgression.luck_upgrades_bought >= 3
				&"aoe": return MetaProgression.aoe_upgrades_bought >= 3
				&"damage": return MetaProgression.damage_upgrades_bought >= 3
				&"xp": return MetaProgression.xp_upgrades_bought >= 3
				&"start_upgrade": return MetaProgression.start_upgrade_unlocked
			return true
		&"charaktere": return MetaProgression.has_character_unlocked(id)
		&"uniques": return MetaProgression.is_unique_unlocked(id)
		&"waffen": return MetaProgression.has_weapon_unlocked(id)
	# Unbekannte Kategorie: nicht als Kauf-Empfehlung anbieten.
	return true


func _add_grid_stat(grid: GridContainer, label_text: String, value_text: String, value_color: Color, record_key: String, sub_note: String = "") -> void:
	var cell := PanelContainer.new()
	cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cell.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cell.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(20.0, 14.0))
	grid.add_child(cell)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 4)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	cell.add_child(vbox)

	var lbl := _lbl(label_text, 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vbox.add_child(lbl)

	var val := _lbl(value_text, 28, value_color, PixelMenuStyle.FONT_PIXEL_BOLD)
	val.add_theme_constant_override("outline_size", 3)
	val.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.025, 0.92))
	vbox.add_child(val)

	if sub_note != "":
		var note := _lbl(sub_note, 12, Color(value_color.r, value_color.g, value_color.b, 0.80), PixelMenuStyle.FONT_MONO)
		vbox.add_child(note)

	if record_key != "":
		_stat_labels[record_key] = vbox


func _add_record_badge(container: Node) -> void:
	var badge := _lbl("★ " + Loc.t("DEATH_RECORD"), 13, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	container.add_child(badge)


func _lbl(text: String, font_size: int, col: Color, font_res: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_res if font_res != null else PixelMenuStyle.FONT_MONO)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


var _leaving: bool = false


func _on_coop_session_ended(_reason: String = "") -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if RunManager:
		RunManager.force_reset_run()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_continue_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	if CoopManager and CoopManager.is_coop():
		CoopManager.leave()
	if RunManager:
		RunManager.force_reset_run()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_retry_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	_leaving = true
	if SFX: SFX.play("menu_select", -5.0)
	var fallback_scene := "res://scenes/arenas/arena_main.tscn"
	if RunManager and not RunManager.ARENA_SEQUENCE.is_empty():
		fallback_scene = RunManager.ARENA_SEQUENCE[clampi(_biome_idx, 0, RunManager.ARENA_SEQUENCE.size() - 1)]
	var target_scene := RunManager.selected_biome_scene if RunManager and RunManager.selected_biome_scene != "" else fallback_scene
	var target_index := RunManager.selected_biome_index if RunManager else _biome_idx
	if RunManager:
		RunManager.prepare_retry(target_scene, target_index)
	if GameManager:
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
	if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
		CoopManager.broadcast_load_scene(target_scene, true)
		return
	if GameManager:
		# LOAD-401: Retry laedt eine schwere Arena -> threaded mit Loading-Overlay.
		GameManager.transition_to_scene(target_scene)
	else:
		get_tree().change_scene_to_file(target_scene)


## Kompaktes Pixel-EKG-Display (Flatline-Scanner fuer den Post-Mortem-Screen).
class _FlatlineEcgCanvas extends Control:
	var _scan_x: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		if SettingsManager and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion():
			return
		_scan_x = fposmod(_scan_x + delta * 0.42, 1.0)
		queue_redraw()

	func _draw() -> void:
		if size.x <= 4.0 or size.y <= 4.0:
			return
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.014, 0.024, 0.96))
		# Dezentes Pixel-Raster
		var grid_col := Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.14)
		var step := 14.0
		var gx := step
		while gx < size.x:
			draw_line(Vector2(gx, 0.0), Vector2(gx, size.y), grid_col, 1.0)
			gx += step
		var gy := step
		while gy < size.y:
			draw_line(Vector2(0.0, gy), Vector2(size.x, gy), grid_col, 1.0)
			gy += step

		var mid_y := floorf(size.y * 0.56)
		# Kurzer letzter Lebenszuck am linken Rand, danach tote Flatline
		var pts := PackedVector2Array([
			Vector2(0.0, mid_y),
			Vector2(size.x * 0.08, mid_y),
			Vector2(size.x * 0.10, mid_y - size.y * 0.34),
			Vector2(size.x * 0.13, mid_y + size.y * 0.24),
			Vector2(size.x * 0.16, mid_y - size.y * 0.08),
			Vector2(size.x * 0.19, mid_y),
			Vector2(size.x, mid_y),
		])
		draw_polyline(pts, Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.45), 4.0)
		draw_polyline(pts, PixelMenuStyle.COL_DANGER, 2.0)

		# Wandernder Scanner-Kopf
		var head_x := floorf(_scan_x * size.x)
		draw_rect(Rect2(head_x - 3.0, mid_y - 3.0, 6.0, 6.0), Color(1.0, 0.78, 0.82, 0.95))
		draw_rect(Rect2(Vector2.ZERO, size), Color(PixelMenuStyle.COL_DANGER.r, PixelMenuStyle.COL_DANGER.g, PixelMenuStyle.COL_DANGER.b, 0.40), false, 1.0)

## Victory / Success Screen — Pixelart-Terminal "PERFORMANCE REVIEW COMPLETE" (MMC2D v0.4).
## Einheitlicher PixelMenuStyle ueber biom-spezifischem Hi-Bit-Pixelart-Backdrop
## mit Sektor-Freigabe-Plakette, Leistungs-Stempel, Combat-Log & Bestwerten.
## Modi: INTER_ARENA (Weiter -> PUSS-Shop -> Naechstes Biom, ohne Formular 27B/6) | FINAL (Abspann).
## GDD-Formel: floor((rooms*2) + (kills*0.3) + (bosses*15) + (biomes*25) + time_bonus + streak_bonus)
extends Control

const _DESIGN_W: float = 1920.0
const _DESIGN_H: float = 1080.0

var _ui_root: Control = null
var _biome_idx: int = 0
var _is_final: bool = true
var _meatcoins: int = 0
var _stat_labels: Dictionary = {}  # key -> Row Control for record badges
var _old_kills: int = 0
var _old_level: int = 0
var _old_damage: float = 0.0
var _old_time: float = 0.0
var _old_endless: int = 0
var _continue_btn: Button = null


func _ready() -> void:
	if SettingsManager:
		SettingsManager.apply_menu_fps_cap()
	if MMCFxOverlay and MMCFxOverlay.has_method("set_menu_mode"):
		MMCFxOverlay.set_menu_mode(true)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anchor_right = 1.0
	anchor_bottom = 1.0

	_biome_idx = ResultPixelAtmosphere.resolve_biome_index()
	_is_final = true
	if RunManager:
		_is_final = _biome_idx >= RunManager.FINAL_ARENA_INDEX
	if CoopManager and CoopManager.has_signal(&"session_ended") and not CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.connect(_on_coop_session_ended)

	var stats := RunManager.get_run_stats() if RunManager else {}
	var kills: int = stats.get("kills", 0)
	var raw_time: float = float(stats.get("time_seconds", 0.0))
	var time_s: float = maxf(0.0, raw_time) if is_finite(raw_time) else 0.0
	var raw_damage: float = float(stats.get("total_damage", 0.0))
	var damage: float = maxf(0.0, raw_damage) if is_finite(raw_damage) else 0.0
	var endless_waves: int = stats.get("endless_waves", 0)
	@warning_ignore("integer_division")
	var minutes: int = int(time_s) / 60
	@warning_ignore("integer_division")
	var seconds: int = int(time_s) % 60
	var level: int = RunManager.xp_level if RunManager else 1

	# GD-REV P2.2 / GD-003: Reward-Berechnung + Verbuchung zentral & idempotent.
	# Screen rendert nur das Breakdown — keine UI-seitige Coin-/Streak-Mutation mehr.
	var _reward := RunRewardResolver.resolve({
		"outcome": "victory",
		"is_final": _is_final,
		"rooms": stats.get("rooms_cleared", 0),
		"kills": kills,
		"bosses": stats.get("bosses_killed", 0),
		"biomes": stats.get("biomes_completed", 0) if _is_final else 0,
		"time_s": time_s,
		"streak": MetaProgression.boss_kill_streak if MetaProgression else 0,
		"arena_index": _biome_idx,
	})
	# Delta-Modell: angezeigt wird, was DIESER Screen tatsaechlich auszahlt
	# (Zuwachs gegenueber bereits gebuchten Biomen), nicht die kumulative Formel.
	if MetaProgression and RunManager:
		_meatcoins = MetaProgression.book_run_reward(_reward, RunManager.run_id)
	else:
		_meatcoins = int(_reward.get("final_ncpfs", 0))

	if MetaProgression:
		_old_kills = MetaProgression.best_kills
		_old_level = MetaProgression.best_level
		_old_damage = MetaProgression.best_damage
		_old_time = MetaProgression.best_run_time
		_old_endless = MetaProgression.best_endless_waves

	_build_ui(kills, minutes, seconds, level, damage, endless_waves)

	if _is_final and MetaProgression:
		var rec := MetaProgression.check_and_update_highscores(kills, level, time_s, true, damage, endless_waves)
		for key: String in rec:
			if rec[key] and _stat_labels.has(key):
				_add_record_badge(_stat_labels[key])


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
	if has_node("CreditsConfirm") and event.is_action_pressed(&"ui_cancel"):
		var dlg := get_node_or_null("CreditsConfirm")
		if is_instance_valid(dlg):
			dlg.queue_free()
		if is_instance_valid(_continue_btn):
			_continue_btn.grab_focus.call_deferred()
		get_viewport().set_input_as_handled()


func _build_ui(kills: int, mins: int, secs: int, level: int, damage: float, endless_waves: int) -> void:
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
	# Kein lokales Scanlines-ColorRect — globales Postprocess-Stack kommt vom MMCFxOverlay.
	var bg_tex := TextureRect.new()
	bg_tex.name = "BiomeBackdrop"
	bg_tex.texture = ResultPixelAtmosphere.load_biome_backdrop(_biome_idx)
	bg_tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	bg_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tex)

	# 3) Dual-Mood Pixelart-Atmosphaere (Warm Amber/Cyan Triumph-Glanz & Daten-Funken)
	var atmo := ResultPixelAtmosphere.new()
	atmo.name = "ResultAtmosphere"
	atmo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	atmo.setup(
		ResultPixelAtmosphere.Mode.FINAL_VICTORY if _is_final else ResultPixelAtmosphere.Mode.VICTORY,
		biome_accent
	)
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

	var top_brand_txt := "// MEAT CORP · ZYKLUS ABGESCHLOSSEN //" if _is_final else "// MEAT CORP · LEISTUNGSPRUEFUNG //"
	var top_brand := _lbl(top_brand_txt, 18, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	top_brand.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_brand)

	var top_sector := _lbl("ETAGE %s · %s" % [biome_floor, biome_name], 16, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL)
	top_sector.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_sector.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_sector)

	var top_sess := _lbl("SESSION 882-MMC // [%02d:%02d]" % [mins, secs], 15, PixelMenuStyle.COL_GREEN_BRIGHT, PixelMenuStyle.FONT_MONO)
	top_sess.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_row.add_child(top_sess)

	# ── Linkes Haupt-Terminal-Panel (~51% Breite, rechts bleibt das Biom-Artwork frei!) ──
	var term := PanelContainer.new()
	term.name = "VictoryTerminalPanel"
	term.anchor_left = 0.028; term.anchor_right = 0.545
	term.anchor_top = 0.108; term.anchor_bottom = 0.918
	term.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(30.0, 26.0))
	_ui_root.add_child(term)

	var tv := VBoxContainer.new()
	tv.add_theme_constant_override("separation", 14)
	term.add_child(tv)

	tv.add_child(PixelMenuStyle.make_hazard_bar(12.0))

	# Data Log Tag Row
	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 10)
	tv.add_child(tag_row)

	var sh_lbl := _lbl("// %s //" % Loc.t("VIC_DATA_HEADER"), 15, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	sh_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_row.add_child(sh_lbl)

	tag_row.add_child(_lbl("[%02d:%02d]" % [mins, secs], 15, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_MONO))

	# Hero Title: PERFORMANCE REVIEW COMPLETE
	var header := _lbl(Loc.t("VIC_PERF_HEADER"), 28, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	header.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header.add_theme_constant_override("outline_size", 4)
	header.add_theme_color_override("font_outline_color", Color(0.015, 0.02, 0.035, 0.95))
	tv.add_child(header)

	# Grade Stamp Banner
	var grade_text := Loc.t("VIC_GRADE_A") if kills > 100 else (Loc.t("VIC_GRADE_B") if kills > 30 else Loc.t("VIC_GRADE_C"))
	var grade_color := PixelMenuStyle.COL_AMBER_BRIGHT if kills > 100 else (PixelMenuStyle.COL_GREEN_BRIGHT if kills > 30 else PixelMenuStyle.COL_DANGER_SOFT)
	var grade_box := PanelContainer.new()
	var gsb := StyleBoxFlat.new()
	gsb.bg_color = Color(grade_color.r * 0.14, grade_color.g * 0.14, grade_color.b * 0.14, 0.92)
	gsb.border_color = grade_color
	gsb.border_width_left = 4
	gsb.border_width_top = 1
	gsb.border_width_right = 1
	gsb.border_width_bottom = 1
	gsb.content_margin_left = 16.0; gsb.content_margin_right = 16.0
	gsb.content_margin_top = 10.0; gsb.content_margin_bottom = 10.0
	grade_box.add_theme_stylebox_override("panel", gsb)
	tv.add_child(grade_box)

	var grade_row := HBoxContainer.new()
	grade_row.add_theme_constant_override("separation", 10)
	grade_box.add_child(grade_row)

	var grade_tag := _lbl(Loc.t("VICTORY_GRADE_LABEL") if Loc else "BEWERTUNG:", 15, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	grade_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	grade_row.add_child(grade_tag)

	var grade := _lbl(grade_text, 22, grade_color, PixelMenuStyle.FONT_PIXEL_BOLD)
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	grade_row.add_child(grade)

	# Combat Stats Inset Panel
	var stats_box := PanelContainer.new()
	stats_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_box.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(24.0, 20.0))
	tv.add_child(stats_box)

	var rows_vbox := VBoxContainer.new()
	rows_vbox.add_theme_constant_override("separation", 4)
	rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stats_box.add_child(rows_vbox)

	var pb_kills := ("pb: %d" % _old_kills) if _old_kills > 0 else ""
	@warning_ignore("integer_division")
	var pb_time := ("pb: %d:%02d" % [int(_old_time) / 60, int(_old_time) % 60]) if _old_time > 0.0 else ""
	var pb_dmg  := ("pb: %d" % int(_old_damage)) if _old_damage > 0.0 else ""
	var pb_lvl  := ("pb: %d" % _old_level) if _old_level > 1 else ""
	var pb_end  := ("pb: %d" % _old_endless) if _old_endless > 0 else ""
	_add_stat(rows_vbox, Loc.t("VIC_STAT_KILLS"), "%d" % kills, PixelMenuStyle.COL_PAPER, "kills", pb_kills)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_DURATION"), "%d:%02d" % [mins, secs], PixelMenuStyle.COL_PAPER, "time", pb_time)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_DAMAGE"), "%d" % int(damage), PixelMenuStyle.COL_PAPER, "damage", pb_dmg)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_CREDITS"), "+%d MC" % _meatcoins, PixelMenuStyle.COL_GREEN_BRIGHT, "")
	_add_stat(rows_vbox, Loc.t("VIC_STAT_LEVEL"), "%d" % level, PixelMenuStyle.COL_AMBER_BRIGHT, "level", pb_lvl)
	if endless_waves > 0:
		_add_stat(rows_vbox, Loc.t("VIC_STAT_ENDLESS"), "%d" % endless_waves, PixelMenuStyle.COL_AMBER, "endless", pb_end)
	var v_st := RunManager.get_run_stats() if RunManager else {}
	var v_combo := int(v_st.get("max_combo", 0))
	var v_quests := int(v_st.get("quests_completed", 0))
	if v_combo > 0:
		_add_stat(rows_vbox, Loc.t("RUN_STAT_MAX_COMBO") if Loc else "MAX COMBO", "x%d" % v_combo, PixelMenuStyle.COL_CYAN, "")
	if v_quests > 0:
		_add_stat(rows_vbox, Loc.t("RUN_STAT_QUESTS") if Loc else "QUESTS", "%d" % v_quests, PixelMenuStyle.COL_GREEN_BRIGHT, "")

	# Inter-Arena: Naechste Station (PUSS-Shop -> Naechstes Biom)
	if not _is_final and RunManager:
		var next_box := PanelContainer.new()
		var nsb := StyleBoxFlat.new()
		nsb.bg_color = Color(0.036, 0.068, 0.112, 0.92)
		nsb.border_color = PixelMenuStyle.COL_CYAN
		nsb.border_width_left = 4
		nsb.border_width_top = 1
		nsb.border_width_right = 1
		nsb.border_width_bottom = 1
		nsb.content_margin_left = 16.0; nsb.content_margin_right = 16.0
		nsb.content_margin_top = 10.0; nsb.content_margin_bottom = 10.0
		next_box.add_theme_stylebox_override("panel", nsb)
		tv.add_child(next_box)

		var nv := VBoxContainer.new()
		nv.add_theme_constant_override("separation", 4)
		next_box.add_child(nv)

		var next_name := _get_next_arena_name().to_upper()
		nv.add_child(_lbl("%s  %s" % [Loc.t("VIC_NEXT_STATION").to_upper(), next_name], 16, PixelMenuStyle.COL_CYAN_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD))
		nv.add_child(_lbl(Loc.t("VIC_PUSS_STOPOVER"), 14, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO))

	# Finale: Charakter-Zitat
	if _is_final and RunManager:
		var char_id := RunManager.selected_character_id
		var quote_key := "QUOTE_" + str(char_id).strip_edges().to_upper()
		var quote := Loc.t(quote_key)
		if quote == quote_key:
			quote = ""
		if not quote.is_empty():
			var q_box := PanelContainer.new()
			var qsb := StyleBoxFlat.new()
			qsb.bg_color = Color(0.045, 0.062, 0.095, 0.92)
			qsb.border_color = PixelMenuStyle.COL_AMBER
			qsb.border_width_left = 4
			qsb.border_width_top = 1
			qsb.border_width_right = 1
			qsb.border_width_bottom = 1
			qsb.content_margin_left = 16.0; qsb.content_margin_right = 16.0
			qsb.content_margin_top = 10.0; qsb.content_margin_bottom = 10.0
			q_box.add_theme_stylebox_override("panel", qsb)
			tv.add_child(q_box)

			var q_lbl := _lbl('"%s"' % quote, 16, PixelMenuStyle.COL_CYAN_BRIGHT, PixelMenuStyle.FONT_MONO)
			q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			q_box.add_child(q_lbl)

	# Continue Button (PixelMenuStyle)
	var is_coop_client := CoopManager != null and CoopManager.is_coop() and not CoopManager.is_host()
	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	if _is_final:
		_continue_btn.text = Loc.t("VICTORY_BTN_CREDITS") if Loc else "ABSPANN"
	elif is_coop_client:
		_continue_btn.text = Loc.t("COOP_STATUS_CONNECTED_WAIT") if Loc else "Auf Host warten..."
		_continue_btn.disabled = true
	else:
		_continue_btn.text = Loc.t("VIC_BTN_NEXT")
	PixelMenuStyle.apply_pixel_button(_continue_btn, &"amber", 22, 66.0)
	_continue_btn.pressed.connect(_on_continue_pressed)
	tv.add_child(_continue_btn)
	if not _continue_btn.disabled:
		_continue_btn.grab_focus.call_deferred()

	# ── Rechte Seite: Offene Biom-Buehne + schwebende Sektor-Freigabe ──
	# 1) Oben rechts: Mitarbeiter & Etagen-Freigabe-Plakette
	var plaque := PanelContainer.new()
	plaque.name = "SectorClearedPlaque"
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
		pfb.bg_color = Color(0.025, 0.04, 0.07, 1.0)
		pfb.border_color = PixelMenuStyle.COL_AMBER_BRIGHT if _is_final else PixelMenuStyle.COL_CYAN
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
		p_frame.add_child(ptr)

	var pcol := VBoxContainer.new()
	pcol.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pcol.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pcol.add_theme_constant_override("separation", 5)
	prow.add_child(pcol)

	var clear_tag := (Loc.t("VICTORY_CLEAR_FINAL") if _is_final else Loc.t("VICTORY_CLEAR_FLOOR")) if Loc else ("// KAMPAGNE ABGESCHLOSSEN //" if _is_final else "// ETAGE GESAEUBERT //")
	var clear_col := PixelMenuStyle.COL_AMBER_BRIGHT if _is_final else PixelMenuStyle.COL_GREEN_BRIGHT
	pcol.add_child(_lbl(clear_tag, 14, clear_col, PixelMenuStyle.FONT_PIXEL_BOLD))
	pcol.add_child(_lbl(String(char_info.get("name", "KLAUS")), 22, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_PIXEL_BOLD))
	var sec_line := (Loc.t("DEATH_FLOOR_FMT") if Loc else "ETAGE %s · %s") % [biome_floor, biome_name]
	if not biome_sub.is_empty():
		sec_line += " — " + biome_sub
	var sec_lbl := _lbl(sec_line, 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	sec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	pcol.add_child(sec_lbl)

	# 2) Unten rechts: Corporate Freigabe-Telemetrie
	var telem := PanelContainer.new()
	telem.name = "ClearanceTelemetry"
	telem.anchor_left = 0.640; telem.anchor_right = 0.972
	telem.anchor_top = 0.768; telem.anchor_bottom = 0.918
	telem.add_theme_stylebox_override("panel", PixelMenuStyle.make_inset_panel(24.0, 20.0))
	_ui_root.add_child(telem)

	var tlv := VBoxContainer.new()
	tlv.add_theme_constant_override("separation", 7)
	tlv.alignment = BoxContainer.ALIGNMENT_CENTER
	telem.add_child(tlv)

	tlv.add_child(_lbl(Loc.t("VICTORY_SECTOR_PROTOCOL") if Loc else "// SEKTOR-PROTOKOLL //", 14, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD))
	var elev_txt := (Loc.t("VICTORY_ELEV_FINAL") if _is_final else Loc.t("VICTORY_ELEV_NEXT")) if Loc else ("AUFZUG: DACHGESCHOSS ERREICHT" if _is_final else "AUFZUG: FREIGEGEBEN → PUSS-SHOP")
	tlv.add_child(_lbl(Loc.t("VICTORY_COMPLIANCE_STATUS") if Loc else "● COMPLIANCE: 100%  ·  QUOTA: ERFUELLT", 14, PixelMenuStyle.COL_GREEN_BRIGHT, PixelMenuStyle.FONT_MONO))
	tlv.add_child(_lbl("▸ %s" % elev_txt, 14, PixelMenuStyle.COL_CYAN_BRIGHT, PixelMenuStyle.FONT_MONO))

	# ── Fusszeile ──
	var foot := PanelContainer.new()
	foot.name = "FooterBar"
	foot.anchor_left = 0.028; foot.anchor_right = 0.972
	foot.anchor_top = 0.934; foot.anchor_bottom = 0.980
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0.025, 0.036, 0.055, 0.94)
	fsb.border_color = Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.62)
	fsb.border_width_top = 2
	fsb.content_margin_left = 16.0; fsb.content_margin_right = 16.0
	fsb.content_margin_top = 6.0; fsb.content_margin_bottom = 6.0
	foot.add_theme_stylebox_override("panel", fsb)
	_ui_root.add_child(foot)

	var frow := HBoxContainer.new()
	frow.add_theme_constant_override("separation", 18)
	foot.add_child(frow)

	var ft_lbl := _lbl("ERR_MOTIVATION_NOT_FOUND // OVERTIME_LIMIT_EXCEEDED", 13, PixelMenuStyle.COL_GREEN, PixelMenuStyle.FONT_MONO)
	ft_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ft_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frow.add_child(ft_lbl)

	var nav_hint := _lbl(Loc.t("VICTORY_NAV_HINT") if Loc else "[SPACE / ENTER] WEITER", 13, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	nav_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	frow.add_child(nav_hint)


func _add_stat(vbox: VBoxContainer, label_text: String, value_text: String, value_color: Color, record_key: String, prev_best_text: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 46)
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var lbl := _lbl(label_text, 16, PixelMenuStyle.COL_STEEL, PixelMenuStyle.FONT_MONO)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	if prev_best_text != "":
		var pb := _lbl(prev_best_text, 14, PixelMenuStyle.COL_STEEL_DIM, PixelMenuStyle.FONT_MONO)
		pb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(pb)

	var val := _lbl(value_text, 24, value_color, PixelMenuStyle.FONT_PIXEL_BOLD)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val)

	vbox.add_child(row)
	vbox.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.16)))

	if record_key != "":
		_stat_labels[record_key] = row


func _add_record_badge(row: Node) -> void:
	var badge := _lbl("★ REC", 14, PixelMenuStyle.COL_CYAN, PixelMenuStyle.FONT_PIXEL_BOLD)
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(badge)


func _lbl(text: String, font_size: int, col: Color, font_res: Font = null) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font_res if font_res != null else PixelMenuStyle.FONT_MONO)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


func _on_coop_session_ended(_reason: String = "") -> void:
	if _leaving or not is_inside_tree():
		return
	if _is_final:
		return  # Final screen already has active ABSPANN button
	# Host disconnected while Client was waiting on disabled inter-arena Continue button -> return cleanly to main menu
	_leaving = true
	if RunManager:
		RunManager.force_reset_run()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _get_next_arena_name() -> String:
	var next_idx := _biome_idx + 1
	if RunManager and next_idx < RunManager.ARENA_NAMES.size():
		return ResultPixelAtmosphere.get_biome_display_name(next_idx)
	return "unknown zone"


var _leaving: bool = false


func _on_continue_pressed() -> void:
	if _leaving or not is_inside_tree():
		return
	if _is_final:
		if SFX: SFX.play("menu_select", -5.0)
		# Finale: Sicherheitsabfrage, dann Abspann. ESC im Abspann -> Menue (wie gehabt).
		_show_credits_confirm()
	else:
		if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
			return
		_leaving = true
		if SFX: SFX.play("menu_select", -5.0)
		if RunManager:
			RunManager.advance_arena()
		var next_scene := "res://scenes/ui/post_biome_selection.tscn"
		if CoopManager and CoopManager.is_coop() and CoopManager.is_host():
			CoopManager.broadcast_load_scene(next_scene)
		else:
			get_tree().change_scene_to_file(next_scene)


## Sicherheitsabfrage vor dem Abspann (nur Finale). Modaler PixelMenuStyle-Overlay.
func _show_credits_confirm() -> void:
	if _leaving or has_node("CreditsConfirm"):
		return
	var overlay := ColorRect.new()
	overlay.name = "CreditsConfirm"
	overlay.color = Color(0.015, 0.022, 0.036, 0.84)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var panel := PanelContainer.new()
	panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -350.0; panel.offset_right = 350.0
	panel.offset_top = -175.0; panel.offset_bottom = 175.0
	panel.add_theme_stylebox_override("panel", PixelMenuStyle.make_terminal_panel(32.0, 26.0))
	overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	vb.add_child(PixelMenuStyle.make_hazard_bar(12.0))

	var title := _lbl(Loc.t("VICTORY_CREDITS_TITLE") if Loc else "ZYKLUS ABGESCHLOSSEN", 24, PixelMenuStyle.COL_AMBER_BRIGHT, PixelMenuStyle.FONT_PIXEL_BOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var msg := _lbl(Loc.t("VICTORY_CREDITS_MSG") if Loc else "Abspann ansehen? Danach geht es ueber ESC zurueck ins Hauptmenue.", 16, PixelMenuStyle.COL_PAPER, PixelMenuStyle.FONT_MONO)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(msg)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)

	var yes := Button.new()
	yes.text = Loc.t("VICTORY_CREDITS_YES") if Loc else "ABSPANN ANSEHEN"
	yes.custom_minimum_size = Vector2(280.0, 56.0)
	PixelMenuStyle.apply_pixel_button(yes, &"amber", 16, 56.0)
	yes.pressed.connect(func() -> void:
		if _leaving:
			return
		if SFX: SFX.play("menu_select", -5.0)
		overlay.queue_free()
		_show_credits())
	row.add_child(yes)

	var no := Button.new()
	no.text = Loc.t("VICTORY_CREDITS_NO") if Loc else "ZURUECK"
	no.custom_minimum_size = Vector2(190.0, 56.0)
	PixelMenuStyle.apply_pixel_button(no, &"cyan", 16, 56.0)
	no.pressed.connect(func() -> void:
		if SFX: SFX.play("menu_select", -8.0)
		overlay.queue_free()
		if is_instance_valid(_continue_btn):
			_continue_btn.grab_focus.call_deferred())
	row.add_child(no)

	yes.focus_neighbor_top = yes.get_path_to(yes)
	yes.focus_neighbor_bottom = yes.get_path_to(yes)
	yes.focus_neighbor_left = yes.get_path_to(no)
	yes.focus_neighbor_right = yes.get_path_to(no)
	no.focus_neighbor_top = no.get_path_to(no)
	no.focus_neighbor_bottom = no.get_path_to(no)
	no.focus_neighbor_left = no.get_path_to(yes)
	no.focus_neighbor_right = no.get_path_to(yes)
	yes.grab_focus.call_deferred()


## Abspann einblenden — CreditsScreen ist ein CanvasLayer. skip_to_title: ESC/Klick
## wechselt zum Titelbildschirm statt das Overlay zu schliessen (sonst landet man
## wieder auf dem verbrauchten Victory-Screen und der Abspann loopt).
func _show_credits() -> void:
	if _leaving:
		return
	_leaving = true
	if CoopManager and CoopManager.is_coop():
		CoopManager.leave()
	if RunManager:
		RunManager.force_reset_run()
	var credits := CreditsScreen.new()
	credits.skip_to_title = true
	add_child(credits)

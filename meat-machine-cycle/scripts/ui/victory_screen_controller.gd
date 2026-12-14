## Victory Screen — Amber Cyberpunk "PERFORMANCE REVIEW COMPLETE"
## Programmatisch gebaut (kein .tscn Layout noetig).
## Modi: INTER_ARENA (Continue → PUSS-Shop → Next Arena) | FINAL (Continue → Credits).
## GDD-Formel: floor((rooms×2) + (kills×0.3) + (bosses×15) + (biomes×25) + time_bonus + streak_bonus)
extends Control

const FONT_BOLD := preload("res://assets/fonts/genos_bold.ttf")
const FONT_REG  := preload("res://assets/fonts/genos_regular.ttf")
const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const ORBITRON  := preload("res://assets/fonts/orbitron_bold.woff2")

const VOID       := Color("#050508")
const CHARCOAL   := Color("#111118")
const AMBER      := Color("#FF8C00")
const AMBER_GLOW := Color("#FFB347")
const TOXIC      := Color("#39FF14")
const HAZARD     := Color(1.0, 0.168, 0.352)  # = UITheme.DANGER (SWARM-UX-05: ein kanonisches Danger-Rot)
const SIGNAL_C   := Color("#00BFFF")
const SMOKE      := Color("#666677")
const PAPER      := Color("#E8E8D8")


var _is_final: bool = true
var _meatcoins: int = 0
var _stat_labels: Dictionary = {}  # key -> Label for record badges
var _old_kills: int = 0
var _old_level: int = 0
var _old_damage: float = 0.0
var _old_time: float = 0.0
var _old_endless: int = 0


func _ready() -> void:
	_is_final = true
	if RunManager:
		_is_final = RunManager.is_final_arena()

	var stats := RunManager.get_run_stats() if RunManager else {}
	var kills: int = stats.get("kills", 0)
	var time_s: float = stats.get("time_seconds", 0.0)
	var damage: float = stats.get("total_damage", 0.0)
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
		"arena_index": RunManager.arena_index if RunManager else 0,
	})
	# Delta-Modell: angezeigt wird, was DIESER Screen tatsächlich auszahlt
	# (Zuwachs gegenüber bereits gebuchten Biomen), nicht die kumulative Formel.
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


func _build_ui(kills: int, mins: int, secs: int, level: int, damage: float, endless_waves: int) -> void:
	# Background
	var bg := ColorRect.new()
	bg.color = VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Kein lokales Scanlines-Overlay: das ColorRect war ohne Shader nur ein weißer
	# 10%-Schleier — CRT/Scanlines kommen global vom MMCFxOverlay-Autoload.

	# Top bar
	var top_bar := Panel.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 56.0
	var tb_s := StyleBoxFlat.new()
	tb_s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.9)
	tb_s.border_color = AMBER
	tb_s.border_width_bottom = 2
	tb_s.set_corner_radius_all(0)
	top_bar.add_theme_stylebox_override("panel", tb_s)
	add_child(top_bar)

	var tb_lbl := _lbl("MEAT MACHINE CYCLE", 24, AMBER)
	tb_lbl.add_theme_font_override("font", ORBITRON)
	tb_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_lbl.offset_left = 24
	tb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_lbl)

	# Main content
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 64; scroll.offset_bottom = -48
	scroll.offset_left = 40; scroll.offset_right = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 24)
	scroll.add_child(content)

	# Header
	var header := _lbl(Loc.t("VIC_PERF_HEADER"), 32, AMBER_GLOW)
	header.add_theme_font_override("font", FONT_BOLD)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(header)

	var session_id := _lbl("SESSION_ID: 882-MM-CYCLE-PROD // TIMESTAMP: %02d:%02d" % [mins, secs], 12, SMOKE)
	session_id.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(session_id)

	# Stats panel
	var stats_panel := Panel.new()
	stats_panel.custom_minimum_size = Vector2(0, 380)
	var sp_s := StyleBoxFlat.new()
	sp_s.bg_color = CHARCOAL
	sp_s.border_color = AMBER
	sp_s.set_border_width_all(2)
	sp_s.set_corner_radius_all(0)
	sp_s.content_margin_left = 0; sp_s.content_margin_right = 0
	stats_panel.add_theme_stylebox_override("panel", sp_s)
	content.add_child(stats_panel)

	# Stats header
	var sh := Panel.new()
	sh.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	sh.offset_bottom = 40
	var sh_s := StyleBoxFlat.new()
	sh_s.bg_color = Color(AMBER.r, AMBER.g, AMBER.b, 0.1)
	sh_s.border_color = AMBER
	sh_s.border_width_bottom = 1
	sh_s.set_corner_radius_all(0)
	sh.add_theme_stylebox_override("panel", sh_s)
	stats_panel.add_child(sh)

	var sh_lbl := _lbl(Loc.t("VIC_DATA_HEADER"), 14, AMBER)
	sh_lbl.add_theme_font_override("font", FONT_BOLD)
	sh_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh_lbl.offset_left = 24
	sh_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sh.add_child(sh_lbl)

	var sh_time := _lbl("[%02d:%02d]" % [mins, secs], 12, AMBER)
	sh_time.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	sh_time.offset_right = -24
	sh_time.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	sh_time.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	sh.add_child(sh_time)

	# Stats rows
	var rows_vbox := VBoxContainer.new()
	rows_vbox.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rows_vbox.offset_top = 44
	rows_vbox.add_theme_constant_override("separation", 0)
	stats_panel.add_child(rows_vbox)

	var pb_kills := ("pb: %d" % _old_kills) if _old_kills > 0 else ""
	@warning_ignore("integer_division")
	var pb_time := ("pb: %d:%02d" % [int(_old_time) / 60, int(_old_time) % 60]) if _old_time > 0.0 else ""
	var pb_dmg  := ("pb: %d" % int(_old_damage)) if _old_damage > 0.0 else ""
	var pb_lvl  := ("pb: %d" % _old_level) if _old_level > 1 else ""
	var pb_end  := ("pb: %d" % _old_endless) if _old_endless > 0 else ""
	_add_stat(rows_vbox, Loc.t("VIC_STAT_KILLS"), "%d" % kills, PAPER, "kills", pb_kills)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_DURATION"), "%d:%02d" % [mins, secs], PAPER, "time", pb_time)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_DAMAGE"), "%d" % int(damage), PAPER, "damage", pb_dmg)
	_add_stat(rows_vbox, Loc.t("VIC_STAT_CREDITS"), "%d MC" % _meatcoins, TOXIC, "")
	_add_stat(rows_vbox, Loc.t("VIC_STAT_LEVEL"), "%d" % level, PAPER, "level", pb_lvl)
	if endless_waves > 0:
		_add_stat(rows_vbox, Loc.t("VIC_STAT_ENDLESS"), "%d" % endless_waves, Color(1.0, 0.5, 0.0), "endless", pb_end)

	# Grade + arena label
	var grade_text := Loc.t("VIC_GRADE_A") if kills > 100 else (Loc.t("VIC_GRADE_B") if kills > 30 else Loc.t("VIC_GRADE_C"))
	var grade_color := AMBER_GLOW if kills > 100 else (PAPER if kills > 30 else HAZARD)
	var grade := _lbl(grade_text, 36, grade_color)
	grade.add_theme_font_override("font", FONT_BOLD)
	grade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(grade)

	# Arena label (inter-arena mode)
	if not _is_final and RunManager:
		var arena_lbl := _lbl(Loc.t("VIC_NEXT_STATION") + " " + _get_next_arena_name(), 18, SIGNAL_C)
		arena_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		content.add_child(arena_lbl)

	# Final quote
	if _is_final and RunManager:
		var char_id := RunManager.selected_character_id
		var quote_key := "QUOTE_" + str(char_id).strip_edges().to_upper()
		var quote := Loc.t(quote_key)
		if quote == quote_key:
			quote = ""
		if not quote.is_empty():
			var q_lbl := _lbl('"' + quote + '"', 18, SIGNAL_C)
			q_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			content.add_child(q_lbl)

	# Continue button
	var btn_center := HBoxContainer.new()
	btn_center.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(btn_center)

	var continue_btn := Button.new()
	continue_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	continue_btn.text = "ABSPANN" if _is_final else Loc.t("VIC_BTN_NEXT")
	continue_btn.add_theme_font_override("font", FONT_BOLD)
	continue_btn.add_theme_font_size_override("font_size", 24)
	continue_btn.custom_minimum_size = Vector2(300, 56)
	var btn_s := StyleBoxFlat.new()
	btn_s.bg_color = AMBER
	btn_s.set_corner_radius_all(0)
	btn_s.content_margin_left = 32; btn_s.content_margin_right = 32
	btn_s.content_margin_top = 12; btn_s.content_margin_bottom = 12
	continue_btn.add_theme_stylebox_override("normal", btn_s)
	var btn_h := btn_s.duplicate() as StyleBoxFlat
	btn_h.bg_color = AMBER_GLOW
	continue_btn.add_theme_stylebox_override("hover", btn_h)
	continue_btn.add_theme_color_override("font_color", VOID)
	continue_btn.add_theme_color_override("font_hover_color", VOID)
	continue_btn.pressed.connect(_on_continue_pressed)
	btn_center.add_child(continue_btn)
	continue_btn.grab_focus.call_deferred()

	# Footer
	var footer := Panel.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -44.0
	var ft_s := StyleBoxFlat.new()
	ft_s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.9)
	ft_s.border_color = AMBER
	ft_s.border_width_top = 2
	ft_s.set_corner_radius_all(0)
	footer.add_theme_stylebox_override("panel", ft_s)
	add_child(footer)

	var ft_lbl := _lbl("ERR_MOTIVATION_NOT_FOUND // OVERTIME_LIMIT_EXCEEDED", 10, TOXIC)
	ft_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ft_lbl.offset_left = 16
	ft_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(ft_lbl)


func _add_stat(vbox: VBoxContainer, label_text: String, value_text: String, value_color: Color, record_key: String, prev_best_text: String = "") -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.custom_minimum_size = Vector2(0, 48)

	var lbl := _lbl(label_text, 14, SMOKE)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(lbl)

	if prev_best_text != "":
		var pb := _lbl(prev_best_text, 11, Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.65))
		pb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(pb)

	var val := _lbl(value_text, 22, value_color)
	val.add_theme_font_override("font", FONT_BOLD)
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(val)

	# Separator line
	var sep := ColorRect.new()
	sep.color = Color(AMBER.r, AMBER.g, AMBER.b, 0.12)
	sep.custom_minimum_size = Vector2(0, 1)

	vbox.add_child(row)
	vbox.add_child(sep)

	if record_key != "":
		_stat_labels[record_key] = row


func _add_record_badge(row: Node) -> void:
	var badge := _lbl("REC", 12, SIGNAL_C)
	badge.add_theme_font_override("font", FONT_BOLD)
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(badge)


func _lbl(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", JETBRAINS)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


func _get_next_arena_name() -> String:
	if not RunManager: return "unknown zone"
	var next_idx := RunManager.arena_index + 1
	if next_idx < RunManager.ARENA_NAMES.size():
		return RunManager.ARENA_NAMES[next_idx].to_lower()
	return "unknown zone"


func _on_continue_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if _is_final:
		# Finale: Sicherheitsabfrage, dann Abspann. ESC im Abspann -> Menue (wie gehabt).
		_show_credits_confirm()
	else:
		if RunManager: RunManager.advance_arena()
		get_tree().change_scene_to_file("res://scenes/ui/post_biome_selection.tscn")


## Sicherheitsabfrage vor dem Abspann (nur Finale). Modaler Overlay ueber dem Screen.
func _show_credits_confirm() -> void:
	if has_node("CreditsConfirm"):
		return
	var overlay := ColorRect.new()
	overlay.name = "CreditsConfirm"
	overlay.color = Color(0.0, 0.0, 0.0, 0.8)
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)

	var panel := Panel.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.offset_left = -270.0; panel.offset_right = 270.0
	panel.offset_top = -130.0; panel.offset_bottom = 130.0
	var ps := StyleBoxFlat.new()
	ps.bg_color = CHARCOAL
	ps.border_color = AMBER
	ps.set_border_width_all(2)
	ps.set_corner_radius_all(0)
	panel.add_theme_stylebox_override("panel", ps)
	overlay.add_child(panel)

	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.offset_left = 28.0; vb.offset_right = -28.0
	vb.offset_top = 26.0; vb.offset_bottom = -26.0
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var title := _lbl("ZYKLUS ABGESCHLOSSEN", 24, AMBER_GLOW)
	title.add_theme_font_override("font", FONT_BOLD)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(title)

	var msg := _lbl("Abspann ansehen? Danach geht es ueber ESC zurueck ins Hauptmenue.", 15, PAPER)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(480.0, 0.0)
	vb.add_child(msg)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 20)
	vb.add_child(row)

	var yes := _make_confirm_button("ABSPANN ANSEHEN", AMBER)
	yes.pressed.connect(func() -> void:
		if SFX: SFX.play("menu_select", -5.0)
		overlay.queue_free()
		_show_credits())
	row.add_child(yes)

	var no := _make_confirm_button("ZURUECK", SMOKE)
	no.pressed.connect(func() -> void:
		if SFX: SFX.play("menu_select", -8.0)
		overlay.queue_free())
	row.add_child(no)

	yes.grab_focus.call_deferred()


func _make_confirm_button(text: String, col: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 18)
	b.custom_minimum_size = Vector2(210.0, 48.0)
	var s := StyleBoxFlat.new()
	s.bg_color = col
	s.set_corner_radius_all(0)
	var h := s.duplicate() as StyleBoxFlat
	h.bg_color = AMBER_GLOW
	b.add_theme_stylebox_override("normal", s)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_color_override("font_color", VOID)
	b.add_theme_color_override("font_hover_color", VOID)
	return b


## Abspann einblenden — CreditsScreen ist ein CanvasLayer. skip_to_title: ESC/Klick
## wechselt zum Titelbildschirm statt das Overlay zu schließen (sonst landet man
## wieder auf dem verbrauchten Victory-Screen und der Abspann loopt).
func _show_credits() -> void:
	var credits := CreditsScreen.new()
	credits.skip_to_title = true
	add_child(credits)

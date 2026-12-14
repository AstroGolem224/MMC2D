## Death Screen — Amber Cyberpunk "EMPLOYMENT TERMINATED"
## Programmatisch gebaut. Hazard-Red Overlay, Glitch-Header, 2x2 Stats, Ticker.
extends Control

const FONT_BOLD := preload("res://assets/fonts/orbitron_bold.woff2")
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

var _stat_labels: Dictionary = {}


func _ready() -> void:
	var stats := RunManager.get_run_stats() if RunManager else {}
	var kills: int = stats.get("kills", 0)
	var time_s: float = stats.get("time_seconds", 0.0)
	var damage: float = stats.get("total_damage", 0.0)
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
	# Delta-Modell: angezeigt wird das tatsächlich gebuchte Delta — nach bereits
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


func _build_ui(kills: int, mins: int, secs: int, level: int, damage: float, ncpfs: int) -> void:
	# Background
	var bg := ColorRect.new()
	bg.color = VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Hazard red overlay
	var red_overlay := ColorRect.new()
	red_overlay.color = Color(HAZARD.r, HAZARD.g, HAZARD.b, 0.12)
	red_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	red_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(red_overlay)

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

	var tb_title := _lbl("MEAT MACHINE CYCLE", 24, AMBER)
	tb_title.add_theme_font_override("font", ORBITRON)
	tb_title.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_title.offset_left = 24
	tb_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_title)

	var tb_status := _lbl("CONNECTION_TERMINATED // 403", 12, HAZARD)
	tb_status.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_status.offset_right = -24
	tb_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tb_status.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_status)

	# Corner errors
	var err_left := _lbl("ERR_MOTIVATION_NOT_FOUND\nOVERTIME_LIMIT_EXCEEDED\nSYSTEM_HALT: STACK_OVERFLOW_BLOOD", 11, Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.5))
	err_left.position = Vector2(32, 72)
	add_child(err_left)

	var err_right := _lbl("[REC] REMOTE_LOG_ACTIVE\nTRACE_ID: 0x9928-MMC-DEAD", 11, Color(HAZARD.r, HAZARD.g, HAZARD.b, 0.5))
	err_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	err_right.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	err_right.offset_left = -300; err_right.offset_right = -32
	err_right.offset_top = 72; err_right.offset_bottom = 110
	add_child(err_right)

	# Main centered content
	var center := VBoxContainer.new()
	center.add_theme_constant_override("separation", 16)
	center.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	center.offset_left = -380; center.offset_right = 380
	center.offset_top = -280; center.offset_bottom = 320
	add_child(center)

	# Header: EMPLOYMENT TERMINATED
	var header := _lbl(Loc.t("DEATH_HEADER"), 56, HAZARD)
	header.add_theme_font_override("font", FONT_BOLD)
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(header)

	var cause := _lbl(Loc.t("DEATH_CAUSE"), 18, PAPER)
	cause.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(cause)

	var death_source: String = RunManager.last_damage_source if RunManager else ""
	var terminated_by_text := Loc.t("DEATH_TERM_BY") % death_source.to_upper() if death_source != "" else Loc.t("DEATH_TERM_UNKNOWN")
	var terminated_lbl := _lbl(terminated_by_text, 24, HAZARD)
	terminated_lbl.add_theme_font_override("font", FONT_BOLD)
	terminated_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	center.add_child(terminated_lbl)

	# Stat block (2x3-Grid + Footer mit Unlock-Fortschritt)
	var stat_panel := Panel.new()
	stat_panel.custom_minimum_size = Vector2(0, 340)
	var sp_s := StyleBoxFlat.new()
	sp_s.bg_color = CHARCOAL
	sp_s.border_color = HAZARD
	sp_s.set_border_width_all(2)
	sp_s.set_corner_radius_all(0)
	sp_s.content_margin_left = 32; sp_s.content_margin_right = 32
	sp_s.content_margin_top = 32; sp_s.content_margin_bottom = 32
	stat_panel.add_theme_stylebox_override("panel", sp_s)
	center.add_child(stat_panel)

	# POST-MORTEM label
	var pm_badge := _lbl(Loc.t("DEATH_POSTMORTEM"), 10, VOID)
	pm_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	pm_badge.offset_left = -3; pm_badge.offset_top = -12
	pm_badge.offset_right = 150; pm_badge.offset_bottom = 6
	var pm_bg := ColorRect.new()
	pm_bg.color = HAZARD
	pm_bg.custom_minimum_size = Vector2(150, 18)
	pm_bg.position = Vector2(-3, -12)
	stat_panel.add_child(pm_bg)
	stat_panel.add_child(pm_badge)

	# 2x2 stats grid
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 48)
	grid.add_theme_constant_override("v_separation", 24)
	grid.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grid.offset_left = 32; grid.offset_right = -32
	grid.offset_top = 24; grid.offset_bottom = -80
	stat_panel.add_child(grid)

	_add_grid_stat(grid, Loc.t("DEATH_STAT_KILLS"), "%d" % kills, PAPER, "kills")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_DURATION"), "%d:%02d" % [mins, secs], PAPER, "")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_LEVEL"), "%d" % level, AMBER, "level")
	_add_grid_stat(grid, Loc.t("DEATH_STAT_PAY"), "%d MC" % ncpfs, SIGNAL_C, "", Loc.t("DEATH_PAY_NOTE"))
	_add_grid_stat(grid, Loc.t("DEATH_STAT_DAMAGE"), "%d" % int(damage), PAPER, "damage")


	# Run history footer + Fail-Forward-Hook (Fortschritt zum naechsten Unlock)
	var unlock_bar := HBoxContainer.new()
	unlock_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	unlock_bar.offset_left = 32; unlock_bar.offset_right = -32
	unlock_bar.offset_top = -64; unlock_bar.offset_bottom = -24
	stat_panel.add_child(unlock_bar)

	var runs_done: int = MetaProgression.runs_completed if MetaProgression else 0
	var ul_lbl := _lbl(Loc.t("DEATH_DEPLOYMENTS"), 10, SMOKE)
	ul_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ul_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	unlock_bar.add_child(ul_lbl)

	var ul_pct := _lbl("%d" % runs_done, 12, SIGNAL_C)
	ul_pct.add_theme_font_override("font", FONT_BOLD)
	unlock_bar.add_child(ul_pct)

	var next_unlock := _get_cheapest_locked_unlock()
	if not next_unlock.is_empty():
		var coins: int = MetaProgression.meat_coins if MetaProgression else 0
		var missing: int = maxi(0, int(next_unlock["price"]) - coins)
		var nu_text: String
		if missing > 0:
			nu_text = Loc.t("DEATH_NEXT_UNLOCK") % [_unlock_display_name(next_unlock), missing]
		else:
			nu_text = Loc.t("DEATH_NEXT_UNLOCK_READY") % _unlock_display_name(next_unlock)
		var nu_lbl := _lbl(nu_text, 10, TOXIC)
		nu_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
		nu_lbl.offset_left = 32; nu_lbl.offset_right = -32
		nu_lbl.offset_top = -88; nu_lbl.offset_bottom = -68
		stat_panel.add_child(nu_lbl)

	# Buttons
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 24)
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	center.add_child(btn_row)

	var retry_btn := _make_btn(Loc.t("DEATH_BTN_RETRY"), AMBER)
	retry_btn.pressed.connect(_on_retry_pressed)
	btn_row.add_child(retry_btn)
	retry_btn.grab_focus()

	var quit_btn := _make_btn(Loc.t("DEATH_BTN_QUIT"), SMOKE)
	quit_btn.pressed.connect(_on_continue_pressed)
	btn_row.add_child(quit_btn)

	# Footer ticker
	var footer := Panel.new()
	footer.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	footer.offset_top = -36.0
	var ft_s := StyleBoxFlat.new()
	ft_s.bg_color = CHARCOAL
	ft_s.border_color = HAZARD
	ft_s.border_width_top = 1
	ft_s.set_corner_radius_all(0)
	footer.add_theme_stylebox_override("panel", ft_s)
	add_child(footer)

	var ticker := _lbl("CORPORATE PROTOCOL 77-B: UPON FATALITY, ASSETS MUST BE RECLAIMED WITHIN 12 SECONDS. REPLACEMENTS ARE READY. COMPLIANCE IS MANDATORY. DEBT NEVER DIES.", 10, Color(HAZARD.r, HAZARD.g, HAZARD.b, 0.6))
	ticker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ticker.offset_left = 16; ticker.offset_right = -16
	ticker.clip_text = true
	ticker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(ticker)

	# Ambient vitals (bottom right)
	var vitals := _lbl("VITALITY_INDEX: 0.00%\nPULSE: NULL\nBRAIN_ACTIVITY: FLATLINE\nASSET_VALUE: 0.00 MC", 10, Color(SMOKE.r, SMOKE.g, SMOKE.b, 0.4))
	vitals.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	vitals.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	vitals.offset_left = -220; vitals.offset_right = -32
	vitals.offset_top = -120; vitals.offset_bottom = -44
	add_child(vitals)


## Guenstigstes noch nicht gekauftes Shop-Item (Fail-Forward-Hook fuer den Footer).
## Katalog: MetaShopCatalog.ENTRIES — Boni/Artefakte tragen tier_prop, Waffen/
## Charaktere/Uniques laufen ueber ihre Kategorie-APIs (SWARM-ARCH-01).
func _get_cheapest_locked_unlock() -> Dictionary:
	if not MetaProgression:
		return {}
	var best: Dictionary = {}
	for e: Dictionary in MetaShopCatalog.ENTRIES:
		if _is_unlock_owned(e):
			continue
		if best.is_empty() or int(e["price"]) < int(best["price"]):
			best = e
	return best


## Nur Boni/Artefakte tragen ein "label" — Waffen/Charaktere/Uniques leiten den
## Anzeigenamen aus der id ab (capitalize macht aus snake_case Titel-Schreibweise).
func _unlock_display_name(e: Dictionary) -> String:
	var label := String(e.get("label", ""))
	if not label.is_empty():
		return label
	return String(e.get("id", "")).capitalize()


func _is_unlock_owned(e: Dictionary) -> bool:
	if e.has("tier_prop"):
		var val = MetaProgression.get(e["tier_prop"])
		return bool(val) if val is bool else int(val) > 0
	var id: StringName = StringName(e.get("id", &""))
	match e.get("category", &""):
		&"charaktere": return MetaProgression.has_character_unlocked(id)
		&"uniques": return MetaProgression.is_unique_unlocked(id)
		&"waffen": return MetaProgression.has_weapon_unlocked(id)
	# Unbekannte Kategorie: nicht als Kauf-Empfehlung anbieten.
	return true


func _add_grid_stat(grid: GridContainer, label_text: String, value_text: String, value_color: Color, record_key: String, sub_note: String = "") -> void:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 2)
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var lbl := _lbl(label_text, 10, SMOKE)
	vbox.add_child(lbl)
	var val := _lbl(value_text, 32, value_color)
	val.add_theme_font_override("font", ORBITRON)
	## Outline + Shadow: hebt Stat-Values als Terminal-Hero-Text hervor (AMBER glow für level, corp warning).
	val.add_theme_constant_override("outline_size", 4)
	val.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	val.add_theme_color_override("font_shadow_color", Color(value_color.r, value_color.g, value_color.b, 0.45))
	val.add_theme_constant_override("shadow_offset_x", 0)
	val.add_theme_constant_override("shadow_offset_y", 0)
	val.add_theme_constant_override("shadow_outline_size", 12)
	vbox.add_child(val)
	if sub_note != "":
		var note := _lbl(sub_note, 9, Color(value_color.r, value_color.g, value_color.b, 0.55))
		vbox.add_child(note)
	grid.add_child(vbox)
	if record_key != "":
		_stat_labels[record_key] = vbox


func _add_record_badge(container: Node) -> void:
	var badge := _lbl(Loc.t("DEATH_RECORD"), 11, SIGNAL_C)
	badge.add_theme_font_override("font", FONT_BOLD)
	container.add_child(badge)


func _lbl(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", JETBRAINS)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l


func _make_btn(text: String, border_color: Color) -> Button:
	var b := Button.new()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text
	b.add_theme_font_override("font", FONT_BOLD)
	b.add_theme_font_size_override("font_size", 20)
	b.custom_minimum_size = Vector2(280, 52)
	var n := StyleBoxFlat.new()
	n.bg_color = Color(0, 0, 0, 0)
	n.border_color = border_color
	n.set_border_width_all(2)
	n.set_corner_radius_all(0)
	n.content_margin_left = 24; n.content_margin_right = 24
	n.content_margin_top = 10; n.content_margin_bottom = 10
	b.add_theme_stylebox_override("normal", n)
	var h := n.duplicate() as StyleBoxFlat
	h.bg_color = Color(border_color.r, border_color.g, border_color.b, 0.1)
	b.add_theme_stylebox_override("hover", h)
	b.add_theme_color_override("font_color", PAPER)
	b.add_theme_color_override("font_hover_color", border_color)
	return b


func _on_continue_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _on_retry_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var target_scene := RunManager.selected_biome_scene if RunManager and RunManager.selected_biome_scene != "" else "res://scenes/arenas/main.tscn"
	var target_index := RunManager.selected_biome_index if RunManager else 0
	if RunManager:
		RunManager.prepare_retry(target_scene, target_index)
	if GameManager:
		GameManager.set_state(GameManager.GameState.RUN_ACTIVE)
		# LOAD-401: Retry lädt eine schwere Arena → threaded mit Loading-Overlay.
		GameManager.transition_to_scene(target_scene)
	else:
		get_tree().change_scene_to_file(target_scene)

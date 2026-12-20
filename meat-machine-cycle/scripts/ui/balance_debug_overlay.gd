## BalanceDebugOverlay — Ingame Debug-Slider für Live-Balancing (Spawnrate & XP).
## Toggle mit Taste `ß` (DE-QWERTZ: Unicode 0x00DF / KEY_SSHARP / physical KEY_MINUS).
## Nur aktiv in Debug-Builds, QA-Builds oder mit `MMC_BALANCE_DEBUG=1`.
## Geschlossen + Default-Werte (1.0x): 0 Visuals, 0 _process()-Kosten.
extends CanvasLayer

signal values_changed(spawn_rate_mult: float, xp_mult: float)

const CyberSliderScript := preload("res://ui/cyber/CyberSlider.gd")

const UNICODE_SSHARP: int = 0x00DF
const MIN_MULT: float = 0.0
const MAX_MULT: float = 5.0
const STEP_MULT: float = 0.05
const NUDGE_STEP: float = 0.10
const SPAWN_CAP_MULT_MAX: float = 3.0
const REFRESH_INTERVAL_S: float = 0.25

var spawn_rate_mult: float = 1.0
var xp_mult: float = 1.0

var _panel: PanelContainer = null
var _badge_panel: PanelContainer = null
var _badge_label: Label = null
var _spawn_slider: Control = null
var _spawn_value_label: Label = null
var _spawn_info_label: Label = null
var _xp_slider: Control = null
var _xp_value_label: Label = null
var _xp_info_label: Label = null
var _arena_status_label: Label = null
var _refresh_accum: float = 0.0
var _syncing_ui: bool = false


static func is_enabled() -> bool:
	return OS.is_debug_build() or OS.has_feature("qa") or OS.get_environment("MMC_BALANCE_DEBUG") == "1"


## Erkennt `ß` auf DE-QWERTZ (Wayland/X11/Windows/macOS) sowie die physische Taste rechts neben `0`.
static func is_toggle_key_event(event: InputEvent) -> bool:
	if not (event is InputEventKey):
		return false
	var ke := event as InputEventKey
	if not ke.pressed or ke.echo:
		return false
	if ke.ctrl_pressed or ke.alt_pressed or ke.meta_pressed:
		return false
	return ke.unicode == UNICODE_SSHARP \
		or int(ke.key_label) == UNICODE_SSHARP \
		or int(ke.keycode) == UNICODE_SSHARP \
		or ke.physical_keycode == KEY_MINUS


func _init() -> void:
	layer = 110
	name = "BalanceDebugOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	set_process(false)


func _exit_tree() -> void:
	set_process(false)


func _unhandled_input(event: InputEvent) -> void:
	if not is_enabled():
		return
	if not is_toggle_key_event(event):
		return
	var vp := get_viewport()
	if vp:
		var focus_owner := vp.gui_get_focus_owner()
		if focus_owner is LineEdit or focus_owner is TextEdit:
			return
	if OptionsMenu and OptionsMenu.visible and str(OptionsMenu.get("listening_key")) != "":
		return
	toggle()
	if vp:
		vp.set_input_as_handled()


func _process(delta: float) -> void:
	if _panel == null or not _panel.visible:
		set_process(false)
		return
	_refresh_accum += delta
	if _refresh_accum < REFRESH_INTERVAL_S:
		return
	_refresh_accum = 0.0
	_refresh_live_stats()


## ── Public Multiplier API ──────────────────────────────────────────

func get_spawn_rate_mult() -> float:
	if not is_enabled():
		return 1.0
	return spawn_rate_mult


## Hebt den Gegner-Cap bei erhöhter Spawnrate proportional mit an (bis 3.0x),
## damit >1.0x Spawnrate nicht sofort am Basis-Cap abprallt.
func get_spawn_cap_mult() -> float:
	if not is_enabled():
		return 1.0
	return clampf(spawn_rate_mult, 1.0, SPAWN_CAP_MULT_MAX)


func get_xp_mult() -> float:
	if not is_enabled():
		return 1.0
	return xp_mult


func has_active_overrides() -> bool:
	return not is_equal_approx(spawn_rate_mult, 1.0) or not is_equal_approx(xp_mult, 1.0)


func set_spawn_rate_mult(value: float) -> void:
	var clean := _sanitize_mult(value)
	if is_equal_approx(clean, spawn_rate_mult):
		return
	spawn_rate_mult = clean
	_sync_ui_from_state()
	_refresh_live_stats()
	print("[BalanceDebug] spawn_rate=%.2fx xp=%.2fx" % [spawn_rate_mult, xp_mult])
	values_changed.emit(spawn_rate_mult, xp_mult)


func set_xp_mult(value: float) -> void:
	var clean := _sanitize_mult(value)
	if is_equal_approx(clean, xp_mult):
		return
	xp_mult = clean
	_sync_ui_from_state()
	_refresh_live_stats()
	print("[BalanceDebug] spawn_rate=%.2fx xp=%.2fx" % [spawn_rate_mult, xp_mult])
	values_changed.emit(spawn_rate_mult, xp_mult)


func reset_defaults() -> void:
	var changed := has_active_overrides()
	spawn_rate_mult = 1.0
	xp_mult = 1.0
	_sync_ui_from_state()
	_refresh_live_stats()
	if changed:
		print("[BalanceDebug] reset -> spawn_rate=1.00x xp=1.00x")
		values_changed.emit(spawn_rate_mult, xp_mult)


## ── Panel Visibility API ───────────────────────────────────────────

func is_open() -> bool:
	return _panel != null and _panel.visible


func open() -> void:
	if not is_enabled():
		return
	_ensure_ui()
	_panel.visible = true
	_sync_ui_from_state()
	_refresh_accum = 0.0
	_refresh_live_stats()
	set_process(true)


func close() -> void:
	if _panel != null:
		_panel.visible = false
	_update_badge()
	set_process(false)


func toggle() -> void:
	if is_open():
		close()
	else:
		open()


func _sanitize_mult(v: float) -> float:
	if not is_finite(v):
		return 1.0
	var clamped := clampf(v, MIN_MULT, MAX_MULT)
	return snappedf(clamped, STEP_MULT)


## ── UI Construction ────────────────────────────────────────────────

func _ensure_ui() -> void:
	if _panel != null:
		return

	_panel = PanelContainer.new()
	_panel.name = "BalanceDebugPanel"
	_panel.position = Vector2(18, 18)
	_panel.custom_minimum_size = Vector2(360, 0)
	_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.024, 0.036, 0.058, 0.93)
	sb.border_color = PixelMenuStyle.COL_AMBER
	sb.set_border_width_all(2)
	sb.content_margin_left = 14.0
	sb.content_margin_right = 14.0
	sb.content_margin_top = 10.0
	sb.content_margin_bottom = 12.0
	_panel.add_theme_stylebox_override("panel", sb)
	add_child(_panel)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	_panel.add_child(root_vb)

	# Header
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	root_vb.add_child(hdr)

	var title_lbl := Label.new()
	title_lbl.text = "BALANCE DEBUG [ß]"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	title_lbl.add_theme_font_size_override("font_size", 15)
	title_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	hdr.add_child(title_lbl)

	var close_btn := _make_compact_button("×", PixelMenuStyle.COL_DANGER_SOFT)
	close_btn.name = "CloseDebugBtn"
	close_btn.custom_minimum_size = Vector2(28, 24)
	close_btn.pressed.connect(close)
	hdr.add_child(close_btn)

	root_vb.add_child(PixelMenuStyle.make_hazard_bar(6.0))

	# Slider 1: Spawnrate
	var spawn_widgets := _build_slider_block(
		root_vb,
		"SpawnRate",
		"SPAWNRATE",
		spawn_rate_mult,
		func(v: float) -> void:
			if not _syncing_ui:
				set_spawn_rate_mult(v),
		func(delta_v: float) -> void:
			set_spawn_rate_mult(spawn_rate_mult + delta_v)
	)
	_spawn_slider = spawn_widgets["slider"]
	_spawn_value_label = spawn_widgets["value_label"]
	_spawn_info_label = spawn_widgets["info_label"]

	root_vb.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_CYAN.r, PixelMenuStyle.COL_CYAN.g, PixelMenuStyle.COL_CYAN.b, 0.22)))

	# Slider 2: XP-Multiplikator
	var xp_widgets := _build_slider_block(
		root_vb,
		"XpMult",
		"XP-RATE",
		xp_mult,
		func(v: float) -> void:
			if not _syncing_ui:
				set_xp_mult(v),
		func(delta_v: float) -> void:
			set_xp_mult(xp_mult + delta_v)
	)
	_xp_slider = xp_widgets["slider"]
	_xp_value_label = xp_widgets["value_label"]
	_xp_info_label = xp_widgets["info_label"]

	root_vb.add_child(PixelMenuStyle.make_pixel_divider(Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.30)))

	# Footer: Live arena status + Reset
	var footer := HBoxContainer.new()
	footer.add_theme_constant_override("separation", 8)
	root_vb.add_child(footer)

	_arena_status_label = Label.new()
	_arena_status_label.name = "ArenaStatusLabel"
	_arena_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_arena_status_label.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_arena_status_label.add_theme_font_size_override("font_size", 12)
	_arena_status_label.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL_DIM)
	footer.add_child(_arena_status_label)

	var reset_btn := _make_compact_button("RESET 1.0x", PixelMenuStyle.COL_AMBER_BRIGHT)
	reset_btn.name = "ResetBalanceBtn"
	reset_btn.custom_minimum_size = Vector2(96, 26)
	reset_btn.pressed.connect(reset_defaults)
	footer.add_child(reset_btn)

	# Compact corner badge when panel is closed while overrides are active
	_badge_panel = PanelContainer.new()
	_badge_panel.name = "BalanceDebugBadge"
	_badge_panel.position = Vector2(18, 18)
	_badge_panel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_badge_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_panel.visible = false
	var bsb := StyleBoxFlat.new()
	bsb.bg_color = Color(0.024, 0.036, 0.058, 0.80)
	bsb.border_color = Color(PixelMenuStyle.COL_AMBER.r, PixelMenuStyle.COL_AMBER.g, PixelMenuStyle.COL_AMBER.b, 0.72)
	bsb.set_border_width_all(1)
	bsb.content_margin_left = 10.0
	bsb.content_margin_right = 10.0
	bsb.content_margin_top = 4.0
	bsb.content_margin_bottom = 4.0
	_badge_panel.add_theme_stylebox_override("panel", bsb)
	add_child(_badge_panel)

	_badge_label = Label.new()
	_badge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_badge_label.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	_badge_label.add_theme_font_size_override("font_size", 12)
	_badge_label.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)
	_badge_panel.add_child(_badge_label)


func _build_slider_block(
	parent: VBoxContainer,
	id_prefix: String,
	label_text: String,
	initial_val: float,
	on_change: Callable,
	on_nudge: Callable
) -> Dictionary:
	var block := VBoxContainer.new()
	block.add_theme_constant_override("separation", 4)
	parent.add_child(block)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	block.add_child(top_row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_PAPER)
	top_row.add_child(lbl)

	var val_lbl := Label.new()
	val_lbl.name = id_prefix + "ValueLabel"
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_PIXEL_BOLD)
	val_lbl.add_theme_font_size_override("font_size", 14)
	top_row.add_child(val_lbl)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 6)
	block.add_child(ctrl_row)

	var minus_btn := _make_compact_button("-", PixelMenuStyle.COL_CYAN)
	minus_btn.name = id_prefix + "MinusBtn"
	minus_btn.custom_minimum_size = Vector2(26, 24)
	minus_btn.pressed.connect(func() -> void: on_nudge.call(-NUDGE_STEP))
	ctrl_row.add_child(minus_btn)

	var sl: Control = CyberSliderScript.new()
	sl.name = id_prefix + "Slider"
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sl.custom_minimum_size = Vector2(220, 24)
	ctrl_row.add_child(sl)
	sl.call("setup", MIN_MULT, MAX_MULT, STEP_MULT, initial_val)
	# Kein Tastatur-Fokus auf dem Debug-Slider, damit WASD/Space im Spiel nie geklaut werden.
	var inner_slider := sl.get("_slider") as Control
	if inner_slider:
		inner_slider.focus_mode = Control.FOCUS_NONE
		inner_slider.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sl.connect("value_changed", on_change)

	var plus_btn := _make_compact_button("+", PixelMenuStyle.COL_CYAN)
	plus_btn.name = id_prefix + "PlusBtn"
	plus_btn.custom_minimum_size = Vector2(26, 24)
	plus_btn.pressed.connect(func() -> void: on_nudge.call(NUDGE_STEP))
	ctrl_row.add_child(plus_btn)

	var info_lbl := Label.new()
	info_lbl.name = id_prefix + "InfoLabel"
	info_lbl.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	info_lbl.add_theme_font_size_override("font_size", 12)
	info_lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_STEEL)
	block.add_child(info_lbl)

	return {
		"slider": sl,
		"value_label": val_lbl,
		"info_label": info_lbl,
	}


func _make_compact_button(text_str: String, accent: Color) -> Button:
	var btn := Button.new()
	btn.text = text_str
	btn.focus_mode = Control.FOCUS_NONE
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_font_override("font", PixelMenuStyle.FONT_MONO)
	btn.add_theme_font_size_override("font_size", 12)
	btn.add_theme_color_override("font_color", accent)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Color(0.04, 0.06, 0.10, 0.92)
	sb_n.border_color = Color(accent.r, accent.g, accent.b, 0.55)
	sb_n.set_border_width_all(1)
	sb_n.content_margin_left = 6.0
	sb_n.content_margin_right = 6.0
	sb_n.content_margin_top = 2.0
	sb_n.content_margin_bottom = 2.0
	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Color(accent.r * 0.25, accent.g * 0.25, accent.b * 0.25, 0.95)
	sb_h.border_color = accent
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_h)
	btn.add_theme_stylebox_override("focus", sb_h)
	return btn


func _sync_ui_from_state() -> void:
	if _panel != null:
		_syncing_ui = true
		if is_instance_valid(_spawn_slider):
			_spawn_slider.call("set_value", spawn_rate_mult)
		if is_instance_valid(_xp_slider):
			_xp_slider.call("set_value", xp_mult)
		_syncing_ui = false
		_style_value_label(_spawn_value_label, spawn_rate_mult, true)
		_style_value_label(_xp_value_label, xp_mult, false)
	_update_badge()


func _style_value_label(lbl: Label, val: float, pause_hint_at_zero: bool) -> void:
	if not is_instance_valid(lbl):
		return
	if val <= 0.001:
		lbl.text = "0.00x (PAUSE)" if pause_hint_at_zero else "0.00x (AUS)"
		lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_DANGER)
	elif is_equal_approx(val, 1.0):
		lbl.text = "1.00x"
		lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_CYAN)
	else:
		lbl.text = "%.2fx" % val
		lbl.add_theme_color_override("font_color", PixelMenuStyle.COL_AMBER_BRIGHT)


func _update_badge() -> void:
	var show_badge := has_active_overrides() and not is_open()
	if show_badge and _badge_panel == null:
		_ensure_ui()
		_panel.visible = false
	if _badge_panel == null:
		return
	_badge_panel.visible = show_badge
	if show_badge and is_instance_valid(_badge_label):
		_badge_label.text = "DBG [ß]  SPAWN %.2fx · XP %.2fx" % [spawn_rate_mult, xp_mult]


func _refresh_live_stats() -> void:
	if _panel == null or not _panel.visible:
		return
	var tree := get_tree()
	var scene := tree.current_scene if tree else null
	if scene != null and scene.has_method("get_balance_debug_snapshot"):
		var snap: Dictionary = scene.call("get_balance_debug_snapshot")
		var elapsed_s: float = float(snap.get("elapsed_s", 0.0))
		var base_iv: float = float(snap.get("base_interval_s", 0.0))
		var eff_iv: float = float(snap.get("eff_interval_s", INF))
		var alive: int = int(snap.get("enemies_alive", 0))
		var cap: int = int(snap.get("enemy_cap", 0))
		var lvl: int = int(snap.get("xp_level", 1))
		var xp_cur: int = int(snap.get("xp_current", 0))
		var xp_need: int = maxi(1, int(snap.get("xp_needed", 1)))
		var arena_idx: int = int(snap.get("arena_index", 0))

		if is_instance_valid(_spawn_info_label):
			var iv_txt := "%.2fs" % eff_iv if is_finite(eff_iv) else "PAUSE"
			_spawn_info_label.text = "Intervall: %s (Basis %.2fs) · Gegner: %d/%d" % [iv_txt, base_iv, alive, cap]
		if is_instance_valid(_xp_info_label):
			var lvl_ups := maxi(0, lvl - 1)
			var rate_txt := "%.2f Lvl/Min" % (float(lvl_ups) / (elapsed_s / 60.0)) if elapsed_s >= 5.0 else "— Lvl/Min"
			_xp_info_label.text = "Lvl %d · %d/%d XP · %s" % [lvl, xp_cur, xp_need, rate_txt]
		if is_instance_valid(_arena_status_label):
			var mins := int(elapsed_s) / 60
			var secs := int(elapsed_s) % 60
			_arena_status_label.text = "Biom %d · %02d:%02d" % [arena_idx + 1, mins, secs]
		return

	if is_instance_valid(_spawn_info_label):
		_spawn_info_label.text = "Cap-Faktor: %.2fx (aktiv in Arena)" % get_spawn_cap_mult()
	if is_instance_valid(_xp_info_label):
		_xp_info_label.text = "Wirkt auf alle XP-Gems & Quest-XP"
	if is_instance_valid(_arena_status_label):
		_arena_status_label.text = "Menü · gilt ab Run-Start"

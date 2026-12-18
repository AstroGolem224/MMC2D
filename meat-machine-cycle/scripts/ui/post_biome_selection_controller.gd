## PUSS — Pixelart-Materialausgabe nach Biom-Win (MMC-Logik, ohne Formular 27B/6).
## Spieler kauft im Biom gefundene Power-Ups mit RunManager.scrap (Preis nach Rarity);
## unbezahlte Drops verfallen beim WEITER, gekaufte behalten genau 1 Stack.
## Optional: eine Zweitwaffe vergessen (Slot 0 Starterwaffe geschützt -> setzt
## RunManager.weapon_offer_pending = true für sofortiges Waffenangebot beim nächsten Level-Up).
## Weiter springt direkt ins nächste Biom (RunManager.get_next_arena_scene()).
class_name PostBiomeSelectionController
extends Control

const FONT_PIXEL_BOLD := preload("res://assets/fonts/silkscreen_bold.ttf")
const FONT_PIXEL      := preload("res://assets/fonts/silkscreen_regular.ttf")
const FONT_HEAD       := preload("res://assets/fonts/barlowcondensed_extrabold.woff2")
const FONT_MONO       := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const BG_TEX_PATH     := "res://assets/ui/puss_shop/puss_bg_pixel.png"

# Pixelart-Cyberpunk-Palette (MMC2D_v0.4)
const COL_VOID        := Color("#070a10")
const COL_PANEL_BG    := Color(0.035, 0.048, 0.074, 0.94)
const COL_HEADER_BG   := Color(0.022, 0.032, 0.052, 0.98)
const COL_ROW_BG      := Color(0.055, 0.075, 0.112, 0.92)
const COL_ROW_FOCUS   := Color(0.088, 0.128, 0.184, 0.98)
const COL_ROW_BOUGHT  := Color(0.045, 0.105, 0.078, 0.94)
const COL_ROW_MARKED  := Color(0.140, 0.048, 0.062, 0.95)
const COL_BORDER_DIM  := Color("#26384a")
const COL_AMBER       := Color("#FF8C00")
const COL_AMBER_BRIGHT := Color("#FFB84F")
const COL_CYAN        := Color("#27E5FF")
const COL_CYAN_DIM    := Color("#6EB8C8")
const COL_GREEN       := Color("#3BE07C")
const COL_DANGER      := Color(1.0, 0.168, 0.352)
const COL_PAPER       := Color("#EEF4FA")
const COL_SMOKE       := Color("#7A8FA3")

const RARITY_LABELS: Dictionary = {
	UpgradeData.Rarity.COMMON:    "COMMON",
	UpgradeData.Rarity.UNCOMMON:  "UNCOMMON",
	UpgradeData.Rarity.RARE:      "RARE",
	UpgradeData.Rarity.EPIC:      "EPIC",
	UpgradeData.Rarity.LEGENDARY: "LEGENDARY",
	UpgradeData.Rarity.CURSED:    "CURSED",
	UpgradeData.Rarity.UNIQUE:    "UNIQUE",
}

const ROW_H: float = 102.0
const ICON_SIZE: float = 70.0
const COUNT_ANIM_S: float = 0.28

enum Tab { OFFER, WEAPON, RUN }
enum Kind { BOUGHT, BUYABLE, EXPENSIVE, EMPTY, KEEP, MARKED, ACTION, DANGER }

# --- State ---
var _pool: Array[UpgradeData] = []
var _bought: Dictionary = {}
var _weapon_to_forget: String = ""
var _weapon_by_id: Dictionary = {}
var _spent: int = 0
var _scrap_shown: int = 0
var _tabs_present: Array[int] = []
var _current_tab: int = 0
var _tab_buttons: Array[Button] = []
var _rows: Array[Button] = []
var _tab_focus: Dictionary = {}
var _last_focus: Button = null
var _leaving: bool = false

# --- UI refs ---
var _sub_lbl: Label = null
var _rec_k_lbl: Label = null
var _scr_k_lbl: Label = null
var _scrap_val_lbl: Label = null
var _receipt_val_lbl: Label = null
var _next_biome_lbl: Label = null
var _tabs_box: HBoxContainer = null
var _info_banner: PanelContainer = null
var _info_banner_lbl: Label = null
var _scroll: ScrollContainer = null
var _rows_box: VBoxContainer = null
var _continue_btn: Button = null
var _stats_summary_lbl: Label = null
var _hint_lbl: Label = null
var _modal_overlay: ColorRect = null
var _count_tween: Tween = null


func _build_pool() -> void:
	_pool.clear()
	var seen: Array[StringName] = []
	if not RunManager:
		return
	for ud: UpgradeData in RunManager.biome_drops:
		if ud != null and not seen.has(ud.upgrade_id):
			seen.append(ud.upgrade_id)
			_pool.append(ud)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w
	_build_pool()
	_scrap_shown = RunManager.scrap if RunManager else 0

	_tabs_present = [Tab.OFFER]
	if RunManager and RunManager.saved_weapon_ids.size() >= 2:
		_tabs_present.append(Tab.WEAPON)
	_tabs_present.append(Tab.RUN)

	_build_ui()
	_switch_tab(0, false)

	if Loc and Loc.has_signal(&"language_changed"):
		Loc.language_changed.connect(_on_language_changed)
	if CoopManager and CoopManager.has_signal(&"session_ended") and not CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.connect(_on_coop_session_ended)


func _exit_tree() -> void:
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
		_count_tween = null
	if Loc and Loc.has_signal(&"language_changed") and Loc.language_changed.is_connected(_on_language_changed):
		Loc.language_changed.disconnect(_on_language_changed)
	if CoopManager and CoopManager.has_signal(&"session_ended") and CoopManager.session_ended.is_connected(_on_coop_session_ended):
		CoopManager.session_ended.disconnect(_on_coop_session_ended)
	if OptionsMenu and OptionsMenu.has_signal(&"closed") and OptionsMenu.closed.is_connected(_restore_focus):
		OptionsMenu.closed.disconnect(_restore_focus)


func _is_coop_client() -> bool:
	return CoopManager != null and CoopManager.is_coop() and not CoopManager.is_host()


func _on_coop_session_ended(_reason: String = "") -> void:
	if _leaving or not is_inside_tree():
		return
	_leaving = true
	if RunManager:
		RunManager.force_reset_run()
	get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")


func _t(key: String) -> String:
	return Loc.t(key) if Loc else key


func _res(key: String, fallback: String) -> String:
	if key.is_empty() or not Loc:
		return fallback
	var translated: String = Loc.t(key)
	return fallback if translated == key else translated


func _next_arena_name() -> String:
	if not RunManager:
		return ""
	var n := RunManager.get_current_arena_name()
	return n.to_upper() if not n.is_empty() else ""


func _unbought_count() -> int:
	var n := 0
	for ud: UpgradeData in _pool:
		if not _bought.has(ud.upgrade_id):
			n += 1
	return n


func _load_bg_texture() -> Texture2D:
	if ResourceLoader.exists(BG_TEX_PATH):
		var r := ResourceLoader.load(BG_TEX_PATH)
		if r is Texture2D:
			return r as Texture2D
	var abs_path := ProjectSettings.globalize_path(BG_TEX_PATH)
	if FileAccess.file_exists(abs_path):
		var img := Image.load_from_file(abs_path)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


# ---------------------------------------------------------------------------
# UI-Aufbau (simpler Pixelart-Stil über Pixelart-Ausgabeschalter)
# ---------------------------------------------------------------------------
func _build_ui() -> void:
	var base := ColorRect.new()
	base.color = COL_VOID
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(base)

	var bg_tex := _load_bg_texture()
	if bg_tex != null:
		var bg := TextureRect.new()
		bg.name = "PixelBackdrop"
		bg.texture = bg_tex
		bg.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(bg)

	var dim := ColorRect.new()
	dim.name = "BackdropDim"
	dim.color = Color(0.014, 0.020, 0.032, 0.44)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# Zentrierte Pixel-Konsole (lässt Lampen/Rolltor oben, Klingel/Waage seitlich & Boden unten frei)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var frame := PanelContainer.new()
	frame.name = "ShopConsole"
	frame.custom_minimum_size = Vector2(1540.0, 910.0)
	frame.add_theme_stylebox_override("panel", _pixel_box(COL_PANEL_BG, COL_AMBER, 4, 0, 0))
	center.add_child(frame)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 0)
	frame.add_child(root_vb)

	root_vb.add_child(_build_header())
	root_vb.add_child(_build_divider(COL_AMBER, 2))
	root_vb.add_child(_build_tab_bar())
	root_vb.add_child(_build_divider(COL_BORDER_DIM, 2))
	root_vb.add_child(_build_body())
	root_vb.add_child(_build_divider(COL_CYAN, 2))
	root_vb.add_child(_build_footer())


func _build_header() -> Control:
	var header := PanelContainer.new()
	header.add_theme_stylebox_override("panel", _pixel_box(COL_HEADER_BG, Color.TRANSPARENT, 0, 26, 14))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 20)
	header.add_child(hb)

	# Links: Logo + Untertitel + Nächstes Biom
	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 4)
	hb.add_child(left_vb)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 16)
	left_vb.add_child(title_row)

	var logo := _lbl("PUSS", FONT_PIXEL_BOLD, 40, COL_AMBER)
	title_row.add_child(logo)

	_sub_lbl = _lbl("// %s" % _t("PUSS_FORM_NAME").to_upper(), FONT_PIXEL, 18, COL_CYAN_DIM)
	_sub_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	title_row.add_child(_sub_lbl)

	_next_biome_lbl = _lbl("", FONT_MONO, 17, COL_CYAN)
	left_vb.add_child(_next_biome_lbl)

	# Rechts: Scrap-Zähler + Quittung
	var right_hb := HBoxContainer.new()
	right_hb.add_theme_constant_override("separation", 16)
	right_hb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hb.add_child(right_hb)

	var receipt_box := PanelContainer.new()
	receipt_box.add_theme_stylebox_override("panel", _pixel_box(Color(0.04, 0.055, 0.085, 0.95), COL_BORDER_DIM, 2, 18, 8))
	right_hb.add_child(receipt_box)

	var rec_vb := VBoxContainer.new()
	rec_vb.add_theme_constant_override("separation", 2)
	receipt_box.add_child(rec_vb)
	_rec_k_lbl = _lbl(_t("PUSS_RECEIPT"), FONT_PIXEL, 14, COL_SMOKE)
	_rec_k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rec_vb.add_child(_rec_k_lbl)
	_receipt_val_lbl = _lbl("0 SCRAP", FONT_PIXEL_BOLD, 22, COL_PAPER)
	_receipt_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	rec_vb.add_child(_receipt_val_lbl)

	var scrap_box := PanelContainer.new()
	scrap_box.name = "ScrapBox"
	scrap_box.add_theme_stylebox_override("panel", _pixel_box(Color(0.09, 0.06, 0.02, 0.96), COL_AMBER, 2, 22, 8))
	right_hb.add_child(scrap_box)

	var scr_vb := VBoxContainer.new()
	scr_vb.add_theme_constant_override("separation", 2)
	scrap_box.add_child(scr_vb)
	_scr_k_lbl = _lbl(_t("PUSS_SCRAP"), FONT_PIXEL, 14, COL_AMBER_BRIGHT)
	_scr_k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scr_vb.add_child(_scr_k_lbl)
	_scrap_val_lbl = _lbl(str(_scrap_shown), FONT_PIXEL_BOLD, 32, COL_AMBER_BRIGHT)
	_scrap_val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	scr_vb.add_child(_scrap_val_lbl)

	_refresh_header_texts()
	return header


func _build_tab_bar() -> Control:
	var bar := PanelContainer.new()
	bar.add_theme_stylebox_override("panel", _pixel_box(Color(0.028, 0.040, 0.062, 0.96), Color.TRANSPARENT, 0, 26, 8))

	_tabs_box = HBoxContainer.new()
	_tabs_box.add_theme_constant_override("separation", 12)
	bar.add_child(_tabs_box)

	_tab_buttons.clear()
	for i in _tabs_present.size():
		var btn := Button.new()
		btn.name = "Tab%d" % i
		btn.focus_mode = Control.FOCUS_NONE
		btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		btn.add_theme_font_override("font", FONT_PIXEL_BOLD)
		btn.add_theme_font_size_override("font_size", 18)
		btn.pressed.connect(_on_tab_pressed.bind(i))
		_tabs_box.add_child(btn)
		_tab_buttons.append(btn)

	_update_tab_labels_and_styles()
	return bar


func _build_body() -> Control:
	var margin := MarginContainer.new()
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 12)
	margin.add_theme_constant_override("margin_bottom", 12)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 10)
	margin.add_child(body_vb)

	# Hinweisbanner (sichtbar im Tab WAFFE VERGESSEN)
	_info_banner = PanelContainer.new()
	_info_banner.add_theme_stylebox_override("panel", _pixel_box(Color(0.04, 0.09, 0.12, 0.94), COL_CYAN, 2, 16, 10))
	_info_banner.visible = false
	body_vb.add_child(_info_banner)

	_info_banner_lbl = _lbl(_t("PUSS_STARTER_LOCKED"), FONT_MONO, 17, COL_PAPER)
	_info_banner_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_banner.add_child(_info_banner_lbl)

	_scroll = ScrollContainer.new()
	_scroll.name = "OfferScroll"
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body_vb.add_child(_scroll)

	_rows_box = VBoxContainer.new()
	_rows_box.name = "Rows"
	_rows_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_box.add_theme_constant_override("separation", 10)
	_scroll.add_child(_rows_box)

	return margin


func _build_footer() -> Control:
	var footer := PanelContainer.new()
	footer.add_theme_stylebox_override("panel", _pixel_box(COL_HEADER_BG, Color.TRANSPARENT, 0, 26, 14))

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 18)
	footer.add_child(hb)

	var left_vb := VBoxContainer.new()
	left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 4)
	hb.add_child(left_vb)

	_stats_summary_lbl = _lbl("", FONT_MONO, 17, COL_PAPER)
	left_vb.add_child(_stats_summary_lbl)

	_hint_lbl = _lbl(_t("PUSS_HINT_KEYS"), FONT_MONO, 14, COL_SMOKE)
	left_vb.add_child(_hint_lbl)

	_continue_btn = Button.new()
	_continue_btn.name = "ContinueButton"
	_continue_btn.focus_mode = Control.FOCUS_NONE
	_continue_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_continue_btn.custom_minimum_size = Vector2(300.0, 58.0)
	_continue_btn.add_theme_font_override("font", FONT_PIXEL_BOLD)
	_continue_btn.add_theme_font_size_override("font_size", 22)
	_continue_btn.add_theme_color_override("font_color", COL_VOID)
	_continue_btn.add_theme_color_override("font_hover_color", COL_VOID)
	_continue_btn.add_theme_color_override("font_pressed_color", COL_VOID)
	_continue_btn.add_theme_stylebox_override("normal", _pixel_box(COL_AMBER, COL_AMBER_BRIGHT, 2, 24, 10))
	_continue_btn.add_theme_stylebox_override("hover", _pixel_box(COL_AMBER_BRIGHT, COL_PAPER, 2, 24, 10))
	_continue_btn.add_theme_stylebox_override("pressed", _pixel_box(COL_AMBER, COL_PAPER, 2, 24, 10))
	_continue_btn.pressed.connect(_on_continue_requested)
	hb.add_child(_continue_btn)

	_refresh_footer_texts()
	return footer


func _refresh_header_texts() -> void:
	if is_instance_valid(_sub_lbl):
		_sub_lbl.text = "// %s" % _t("PUSS_FORM_NAME").to_upper()
	if is_instance_valid(_rec_k_lbl):
		_rec_k_lbl.text = _t("PUSS_RECEIPT")
	if is_instance_valid(_scr_k_lbl):
		_scr_k_lbl.text = _t("PUSS_SCRAP")
	if is_instance_valid(_scrap_val_lbl):
		_scrap_val_lbl.text = str(_scrap_shown)
	if is_instance_valid(_receipt_val_lbl):
		_receipt_val_lbl.text = "%d %s" % [_spent, _t("PUSS_SCRAP")]
	if is_instance_valid(_next_biome_lbl):
		var next_name := _next_arena_name()
		_next_biome_lbl.text = "%s: %s" % [_t("PUSS_NEXT_BIOME"), next_name] if not next_name.is_empty() else ""


func _refresh_footer_texts() -> void:
	if is_instance_valid(_continue_btn):
		var client_wait := _is_coop_client()
		_continue_btn.disabled = client_wait
		_continue_btn.text = _t("COOP_STATUS_CONNECTED_WAIT") if client_wait else _t("PUSS_BTN_CONTINUE")
	if is_instance_valid(_hint_lbl):
		_hint_lbl.text = _t("PUSS_HINT_KEYS")
	if is_instance_valid(_stats_summary_lbl):
		var coins := MetaProgression.meat_coins if MetaProgression else 0
		var kills := RunManager.kills_this_run if RunManager else 0
		var time_s: float = RunManager.get_run_stats().get("time_seconds", 0.0) if RunManager else 0.0
		_stats_summary_lbl.text = "MEATCOINS: %d   ·   %s: %d   ·   %s: %s" % [
			coins,
			_t("HUD_KILLS"), kills,
			_t("HUD_TIME"), RunStatsBar.format_time(time_s),
		]


func _update_tab_labels_and_styles() -> void:
	for i in _tab_buttons.size():
		var btn := _tab_buttons[i]
		var tid: int = _tabs_present[i]
		match tid:
			Tab.OFFER:
				btn.text = "%s (%d)" % [_t("PUSS_TAB_OFFER"), _pool.size()]
			Tab.WEAPON:
				btn.text = _t("PUSS_BTN_FORGET_WEAPON")
			Tab.RUN:
				btn.text = _t("PUSS_TAB_RUN")
		var active := (i == _current_tab)
		if active:
			var st := _pixel_box(Color(0.11, 0.075, 0.025, 0.98), COL_AMBER, 2, 18, 8)
			st.border_width_bottom = 4
			btn.add_theme_stylebox_override("normal", st)
			btn.add_theme_stylebox_override("hover", st)
			btn.add_theme_stylebox_override("pressed", st)
			btn.add_theme_color_override("font_color", COL_AMBER_BRIGHT)
			btn.add_theme_color_override("font_hover_color", COL_AMBER_BRIGHT)
		else:
			var st_off := _pixel_box(Color(0.045, 0.060, 0.088, 0.90), COL_BORDER_DIM, 2, 18, 8)
			var st_hov := _pixel_box(Color(0.075, 0.102, 0.145, 0.95), COL_CYAN_DIM, 2, 18, 8)
			btn.add_theme_stylebox_override("normal", st_off)
			btn.add_theme_stylebox_override("hover", st_hov)
			btn.add_theme_stylebox_override("pressed", st_hov)
			btn.add_theme_color_override("font_color", COL_SMOKE)
			btn.add_theme_color_override("font_hover_color", COL_PAPER)


# ---------------------------------------------------------------------------
# Tabs & Zeilenaufbau
# ---------------------------------------------------------------------------
func _tab_id() -> int:
	return _tabs_present[_current_tab]


func _on_tab_pressed(index: int) -> void:
	if index != _current_tab:
		_switch_tab(index, true)


func _step_tab(delta: int) -> void:
	_switch_tab(posmod(_current_tab + delta, _tabs_present.size()), true)


func _switch_tab(tab_index: int, audible: bool) -> void:
	if _last_focus != null:
		_tab_focus[_current_tab] = _rows.find(_last_focus)
	_current_tab = clampi(tab_index, 0, _tabs_present.size() - 1)
	if audible and SFX:
		SFX.play("menu_select", -8.0)
	_update_tab_labels_and_styles()
	if is_instance_valid(_info_banner):
		var tid := _tab_id()
		if tid == Tab.OFFER and not _pool.is_empty():
			_info_banner.visible = true
			_info_banner.add_theme_stylebox_override("panel", _pixel_box(Color(0.09, 0.06, 0.02, 0.94), COL_AMBER, 2, 16, 10))
			if is_instance_valid(_info_banner_lbl):
				_info_banner_lbl.text = _t("PUSS_OFFER_HINT")
		elif tid == Tab.WEAPON:
			_info_banner.visible = true
			_info_banner.add_theme_stylebox_override("panel", _pixel_box(Color(0.04, 0.09, 0.12, 0.94), COL_CYAN, 2, 16, 10))
			if is_instance_valid(_info_banner_lbl):
				_info_banner_lbl.text = _t("PUSS_STARTER_LOCKED")
		else:
			_info_banner.visible = false
	_rebuild_rows()
	var want := clampi(int(_tab_focus.get(_current_tab, 0)), 0, maxi(0, _rows.size() - 1))
	if is_instance_valid(_scroll):
		_scroll.scroll_vertical = 0
	if not _rows.is_empty():
		_rows[want].grab_focus.call_deferred()


func _entries_for_tab(tab: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	match tab:
		Tab.OFFER:
			if _pool.is_empty():
				out.append({"tab": Tab.OFFER, "empty": true})
			else:
				for ud: UpgradeData in _pool:
					out.append({"tab": Tab.OFFER, "ud": ud})
		Tab.WEAPON:
			if RunManager:
				# Slot 0 (Startwaffe) ist geschützt — nur Zweitwaffen ab Index 1 können vergessen werden.
				for wid: String in RunManager.saved_weapon_ids.slice(1):
					out.append({"tab": Tab.WEAPON, "wid": wid})
		Tab.RUN:
			out.append({"tab": Tab.RUN, "act": &"continue"})
			out.append({"tab": Tab.RUN, "act": &"settings"})
			out.append({"tab": Tab.RUN, "act": &"quit"})
	return out


func _state_of(entry: Dictionary) -> Dictionary:
	if entry.has("act"):
		var k := Kind.DANGER if StringName(entry["act"]) == &"quit" else Kind.ACTION
		return {"kind": k, "price": 0}
	if bool(entry.get("empty", false)):
		return {"kind": Kind.EMPTY, "price": 0}
	if entry.has("wid"):
		var k := Kind.MARKED if _weapon_to_forget == String(entry["wid"]) else Kind.KEEP
		return {"kind": k, "price": 0}
	var ud: UpgradeData = entry["ud"]
	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	var kind := Kind.EXPENSIVE
	if _bought.has(ud.upgrade_id):
		kind = Kind.BOUGHT
	elif RunManager != null and RunManager.scrap >= price:
		kind = Kind.BUYABLE
	return {"kind": kind, "price": price}


func _rebuild_rows() -> void:
	_last_focus = null
	for r: Button in _rows:
		if is_instance_valid(r):
			_rows_box.remove_child(r)
			r.free()
	_rows.clear()

	var entries := _entries_for_tab(_tab_id())
	for i in entries.size():
		var row := _make_row(entries[i], i)
		_rows_box.add_child(row)
		_rows.append(row)
		_fill_row(row)

	for i in _rows.size():
		var r := _rows[i]
		r.focus_neighbor_top = r.get_path_to(_rows[maxi(i - 1, 0)])
		r.focus_neighbor_bottom = r.get_path_to(_rows[mini(i + 1, _rows.size() - 1)])
		r.focus_neighbor_left = r.get_path_to(r)
		r.focus_neighbor_right = r.get_path_to(r)


func _make_row(entry: Dictionary, index: int) -> Button:
	var row := Button.new()
	row.name = "Row%02d" % (index + 1)
	row.custom_minimum_size = Vector2(0.0, ROW_H)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	row.set_meta("entry", entry)
	row.set_meta("index", index)
	if entry.has("act") and StringName(entry["act"]) == &"continue" and _is_coop_client():
		row.disabled = true
	row.pressed.connect(_on_row_pressed.bind(row))
	row.focus_entered.connect(_on_row_focused.bind(row))
	row.focus_exited.connect(_on_row_unfocused.bind(row))
	row.mouse_entered.connect(func() -> void:
		if not _modal_open() and is_instance_valid(row):
			row.grab_focus()
	)
	return row


func _fill_row(row: Button) -> void:
	if row.has_meta(&"deny_tween"):
		var old_tw = row.get_meta(&"deny_tween")
		if old_tw is Tween and (old_tw as Tween).is_valid():
			(old_tw as Tween).kill()
		row.remove_meta(&"deny_tween")
	for c in row.get_children():
		row.remove_child(c)
		c.queue_free()

	var entry: Dictionary = row.get_meta("entry")
	var st := _state_of(entry)
	var kind: int = int(st["kind"])
	var price: int = int(st["price"])
	var focused := row.has_focus()

	# Zeilen-Rahmen je nach Status & Fokus
	var bg := COL_ROW_BG
	var border := COL_BORDER_DIM
	var bw := 2
	if kind == Kind.BOUGHT:
		bg = COL_ROW_BOUGHT
		border = COL_GREEN
	elif kind == Kind.MARKED:
		bg = COL_ROW_MARKED
		border = COL_DANGER
	if focused:
		bg = COL_ROW_FOCUS if kind != Kind.BOUGHT and kind != Kind.MARKED else bg.lightened(0.08)
		border = COL_CYAN if kind != Kind.DANGER and kind != Kind.MARKED else COL_DANGER
		bw = 3

	var row_style := _pixel_box(bg, border, bw, 0, 0)
	if focused:
		row_style.border_width_left = 7
	row.add_theme_stylebox_override("normal", row_style)
	row.add_theme_stylebox_override("hover", row_style)
	row.add_theme_stylebox_override("pressed", row_style)
	row.add_theme_stylebox_override("focus", row_style)

	var content := HBoxContainer.new()
	content.name = "Content"
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	content.offset_left = 18.0
	content.offset_right = -18.0
	content.offset_top = 10.0
	content.offset_bottom = -10.0
	content.add_theme_constant_override("separation", 18)
	row.add_child(content)

	# 1) Nummer
	var num := _lbl("%02d" % (int(row.get_meta("index")) + 1), FONT_PIXEL_BOLD, 18, COL_CYAN if focused else COL_SMOKE)
	num.custom_minimum_size.x = 44.0
	num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	num.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(num)

	# 2) Pixel-Icon-Box (bei Upgrades & Waffen)
	var view := _view_of(entry)
	if entry.has("ud") or entry.has("wid"):
		var rarity_col := view.rarity_color if view != null else COL_AMBER
		var icon_frame := PanelContainer.new()
		icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_frame.custom_minimum_size = Vector2(ICON_SIZE, ICON_SIZE)
		icon_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon_frame.add_theme_stylebox_override("panel", _pixel_box(Color(0.025, 0.035, 0.055, 0.98), rarity_col, 2, 5, 5))
		content.add_child(icon_frame)

		var icon_rect := TextureRect.new()
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.texture = view.icon if view != null else null
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.modulate.a = 0.45 if (kind == Kind.EXPENSIVE and not focused) else 1.0
		icon_frame.add_child(icon_rect)

	# 3) Name + Rarity/Status-Badge + 1-zeilige Wirkung
	var text_vb := VBoxContainer.new()
	text_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.add_theme_constant_override("separation", 4)
	content.add_child(text_vb)

	var top_line := HBoxContainer.new()
	top_line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_theme_constant_override("separation", 12)
	text_vb.add_child(top_line)

	var name_col := COL_DANGER if kind == Kind.DANGER else (COL_SMOKE if (kind == Kind.EXPENSIVE and not focused) or kind == Kind.EMPTY else COL_PAPER)
	var name_lbl := _lbl(_entry_name(entry, view), FONT_HEAD, 28, name_col)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_line.add_child(name_lbl)

	if entry.has("ud"):
		var ud: UpgradeData = entry["ud"]
		var r_col := CardColors.rarity_color(ud.rarity)
		var r_lbl := _lbl("[%s]" % str(RARITY_LABELS.get(ud.rarity, "COMMON")), FONT_PIXEL_BOLD, 14, r_col)
		r_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(r_lbl)
	elif kind == Kind.MARKED:
		var m_lbl := _lbl("[%s]" % _t("PUSS_STAMP_FORGET"), FONT_PIXEL_BOLD, 14, COL_DANGER)
		m_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		m_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_line.add_child(m_lbl)

	var eff := _entry_effect(entry, view)
	if not eff.is_empty():
		var eff_lbl := _lbl(eff, FONT_MONO, 17, Color("#B8CDDC") if kind != Kind.EXPENSIVE else COL_SMOKE)
		eff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		eff_lbl.clip_text = true
		eff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_vb.add_child(eff_lbl)

	# 4) Preisspalte (nur bei Angeboten)
	if entry.has("ud"):
		var price_lbl := _lbl("%d %s" % [price, _t("PUSS_SCRAP")], FONT_PIXEL_BOLD, 20,
			COL_GREEN if kind == Kind.BOUGHT else (COL_DANGER if kind == Kind.EXPENSIVE else COL_AMBER_BRIGHT))
		price_lbl.name = "PriceLabel"
		price_lbl.custom_minimum_size.x = 200.0
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		price_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		content.add_child(price_lbl)

	# 5) Status-/Aktions-Chip rechts
	var badge := _make_status_chip(kind, focused)
	if badge != null:
		content.add_child(badge)


func _make_status_chip(kind: int, focused: bool) -> Control:
	var txt := ""
	var bg := Color.TRANSPARENT
	var border := COL_BORDER_DIM
	var fg := COL_PAPER
	match kind:
		Kind.BOUGHT:
			txt = "✓ %s" % _t("PUSS_STAMP")
			bg = Color(0.06, 0.22, 0.13, 0.98)
			border = COL_GREEN
			fg = COL_GREEN
		Kind.BUYABLE:
			txt = _t("PUSS_ACT_BUY")
			bg = COL_AMBER if focused else Color(0.14, 0.09, 0.02, 0.95)
			border = COL_AMBER_BRIGHT if focused else COL_AMBER
			fg = COL_VOID if focused else COL_AMBER_BRIGHT
		Kind.EXPENSIVE:
			txt = _t("PUSS_TOO_EXPENSIVE")
			bg = Color(0.10, 0.04, 0.05, 0.85)
			border = Color(0.45, 0.15, 0.20, 0.85)
			fg = COL_DANGER
		Kind.KEEP:
			txt = _t("PUSS_ACT_MARK") if focused else _t("PUSS_STATE_KEEP")
			bg = Color(0.06, 0.12, 0.16, 0.95) if focused else Color(0.04, 0.06, 0.09, 0.90)
			border = COL_CYAN if focused else COL_BORDER_DIM
			fg = COL_CYAN if focused else COL_SMOKE
		Kind.MARKED:
			txt = _t("PUSS_ACT_UNMARK") if focused else _t("PUSS_STAMP_FORGET")
			bg = Color(0.28, 0.06, 0.09, 0.98)
			border = COL_DANGER
			fg = COL_PAPER
		Kind.ACTION:
			txt = "ENTER" if focused else "→"
			bg = Color(0.06, 0.16, 0.20, 0.95) if focused else Color(0.04, 0.06, 0.09, 0.85)
			border = COL_CYAN if focused else COL_BORDER_DIM
			fg = COL_CYAN if focused else COL_SMOKE
		Kind.DANGER:
			txt = _t("PUSS_CONFIRM_QUIT_OK") if focused else "!"
			bg = COL_DANGER if focused else Color(0.16, 0.04, 0.06, 0.90)
			border = COL_DANGER
			fg = COL_VOID if focused else COL_DANGER
		_:
			return null

	var chip := PanelContainer.new()
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.custom_minimum_size = Vector2(190.0, 46.0)
	chip.add_theme_stylebox_override("panel", _pixel_box(bg, border, 2, 14, 6))

	var lbl := _lbl(txt, FONT_PIXEL_BOLD, 16, fg)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(lbl)
	return chip


func _view_of(entry: Dictionary) -> CardView:
	if entry.has("ud"):
		return CardView.from_upgrade(entry["ud"] as UpgradeData)
	if entry.has("wid"):
		var wd: WeaponData = _weapon_by_id.get(String(entry["wid"]), null)
		return CardView.from_weapon(wd) if wd != null else null
	return null


func _entry_name(entry: Dictionary, view: CardView) -> String:
	if entry.has("act"):
		match StringName(entry["act"]):
			&"continue": return _t("PUSS_RUN_CONTINUE")
			&"settings": return _t("PUSS_BTN_SETTINGS")
			_: return _t("PUSS_BTN_QUIT")
	if bool(entry.get("empty", false)):
		return _t("PUSS_EMPTY").to_upper()
	if view != null:
		return _res(view.title_key, view.title_fallback).to_upper()
	return String(entry.get("wid", "")).capitalize().to_upper()


func _entry_effect(entry: Dictionary, view: CardView) -> String:
	if entry.has("act"):
		match StringName(entry["act"]):
			&"continue":
				var lost := _unbought_count()
				return (_t("PUSS_CONFIRM_LOST") % lost) if lost > 0 else _t("PUSS_RUN_CONTINUE_FX")
			&"settings": return _t("PUSS_RUN_SETTINGS_FX")
			_: return _t("PUSS_RUN_QUIT_FX")
	if bool(entry.get("empty", false)) or view == null:
		return ""
	var raw := _res(view.effect_key, view.effect_fallback)
	return _strip_bbcode(raw).replace("\n", " · ").strip_edges()


static func _strip_bbcode(s: String) -> String:
	var out := ""
	var in_tag := false
	for i in s.length():
		var ch := s[i]
		if ch == "[":
			in_tag = true
		elif ch == "]":
			in_tag = false
		elif not in_tag:
			out += ch
	return out


# ---------------------------------------------------------------------------
# Fokus, Kauf, Waffe vergessen, Aktionen
# ---------------------------------------------------------------------------
func _on_row_focused(row: Button) -> void:
	_last_focus = row
	_fill_row(row)
	_ensure_row_visible(row)


func _on_row_unfocused(row: Button) -> void:
	if is_instance_valid(row) and row.is_inside_tree():
		_fill_row(row)


func _ensure_row_visible(row: Button) -> void:
	if not is_instance_valid(_scroll) or not is_instance_valid(row):
		return
	var idx := int(row.get_meta("index"))
	var top := float(idx) * (ROW_H + 10.0)
	var bottom := top + ROW_H
	var view_h := _scroll.size.y
	if view_h <= 0.0:
		return
	if top < float(_scroll.scroll_vertical):
		_scroll.scroll_vertical = int(top)
	elif bottom > float(_scroll.scroll_vertical) + view_h:
		_scroll.scroll_vertical = int(bottom - view_h)


func _on_row_pressed(row: Button) -> void:
	if _modal_open() or _leaving:
		return
	var entry: Dictionary = row.get_meta("entry")
	var st := _state_of(entry)
	match int(st["kind"]):
		Kind.BUYABLE:
			_buy_card(entry["ud"] as UpgradeData, row)
		Kind.EXPENSIVE:
			_deny_row(row)
		Kind.KEEP, Kind.MARKED:
			_toggle_weapon(String(entry["wid"]))
		Kind.ACTION, Kind.DANGER:
			match StringName(entry["act"]):
				&"continue": _on_continue_requested()
				&"settings": _on_settings_clicked()
				_: _on_quit_clicked()


func _buy_card(ud: UpgradeData, row: Button = null) -> void:
	if ud == null or _bought.has(ud.upgrade_id):
		return
	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	if not RunManager or RunManager.scrap < price:
		_deny_row(row)
		return
	var before := RunManager.scrap
	RunManager.scrap -= price
	if EventBus:
		EventBus.scrap_gained.emit(0)
	_bought[ud.upgrade_id] = true
	_spent += price
	if SFX:
		SFX.play("menu_select", -4.0)
	_refresh_all_rows()
	_animate_counters(before, RunManager.scrap, _spent - price, _spent)


func _toggle_weapon(weapon_id: String) -> void:
	if _weapon_to_forget == weapon_id:
		_weapon_to_forget = ""
	else:
		_weapon_to_forget = weapon_id
	if SFX:
		SFX.play("menu_select", -6.0)
	_refresh_all_rows()


func _refresh_all_rows() -> void:
	for r: Button in _rows:
		if is_instance_valid(r):
			_fill_row(r)
	_refresh_header_texts()


func _animate_counters(scrap_from: int, scrap_to: int, spent_from: int, spent_to: int) -> void:
	if _count_tween != null and _count_tween.is_valid():
		_count_tween.kill()
	var reduced := SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	if reduced:
		_scrap_shown = scrap_to
		_refresh_header_texts()
		return
	_count_tween = create_tween().set_parallel(true)
	_count_tween.tween_method(func(v: float) -> void:
		_scrap_shown = int(roundf(v))
		if is_instance_valid(_scrap_val_lbl):
			_scrap_val_lbl.text = str(_scrap_shown)
	, float(scrap_from), float(scrap_to), COUNT_ANIM_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_count_tween.tween_method(func(v: float) -> void:
		if is_instance_valid(_receipt_val_lbl):
			_receipt_val_lbl.text = "%d %s" % [int(roundf(v)), _t("PUSS_SCRAP")]
	, float(spent_from), float(spent_to), COUNT_ANIM_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func _deny_row(row: Button) -> void:
	if SFX:
		SFX.play("click_2", -5.0)
	if not is_instance_valid(row):
		return
	var reduced := SettingsManager != null and SettingsManager.has_method("get_reduced_motion") and SettingsManager.get_reduced_motion()
	var content := row.get_node_or_null("Content") as Control
	if content != null and not reduced:
		if row.has_meta(&"deny_tween"):
			var old_tw = row.get_meta(&"deny_tween")
			if old_tw is Tween and (old_tw as Tween).is_valid():
				(old_tw as Tween).kill()
		var tw := create_tween()
		row.set_meta(&"deny_tween", tw)
		var offsets: Array[float] = [10.0, -10.0, 6.0, 0.0]
		for dx: float in offsets:
			tw.tween_property(content, "offset_left", 18.0 + dx, 0.05)
			tw.parallel().tween_property(content, "offset_right", -18.0 + dx, 0.05)


# ---------------------------------------------------------------------------
# Weiter (direkt ins nächste Biom — Formular 27B/6 entfällt!) / Optionen / Quit
# ---------------------------------------------------------------------------
func _on_continue_requested() -> void:
	if _leaving or _modal_open() or _is_coop_client():
		return
	if SFX:
		SFX.play("menu_select", -5.0)
	var unbought := _unbought_count()
	if unbought == 0:
		_do_weiter()
		return
	var msg := "%s\n%s" % [_t("PUSS_CONFIRM_LOST") % unbought, _t("PUSS_CONFIRM_CONTINUE")]
	_show_confirm_modal(_t("PUSS_FORM_NAME"), msg, _t("HUD_RESUME"), false, _do_weiter)


func _on_settings_clicked() -> void:
	if _modal_open():
		return
	if SFX:
		SFX.play("menu_select", -6.0)
	if OptionsMenu:
		if OptionsMenu.has_signal(&"closed") and not OptionsMenu.closed.is_connected(_restore_focus):
			OptionsMenu.closed.connect(_restore_focus, CONNECT_ONE_SHOT)
		OptionsMenu.open()


func _on_quit_clicked() -> void:
	if _modal_open():
		return
	if SFX:
		SFX.play("menu_select", -6.0)
	_show_confirm_modal(_t("PUSS_BTN_QUIT"), _t("PUSS_CONFIRM_QUIT"), _t("PUSS_CONFIRM_QUIT_OK"), true, _do_quit)


func _do_weiter() -> void:
	if _leaving:
		return
	if CoopManager and CoopManager.is_coop() and not CoopManager.is_host():
		return
	_leaving = true
	if RunManager:
		# Alle Drops dieses Bioms vollständig abziehen, dann jedes gekaufte mit genau 1 Stack wieder eintragen.
		for ud: UpgradeData in RunManager.biome_drops:
			if ud != null:
				RunManager.applied_upgrade_ids.erase(ud.upgrade_id)
		var _readded: Dictionary = {}
		for ud: UpgradeData in RunManager.biome_drops:
			if ud != null and _bought.has(ud.upgrade_id) and not _readded.has(ud.upgrade_id):
				_readded[ud.upgrade_id] = true
				RunManager.applied_upgrade_ids.append(ud.upgrade_id)

		if not _weapon_to_forget.is_empty():
			RunManager.saved_weapon_ids.erase(_weapon_to_forget)
			RunManager.weapon_offer_pending = true

		RunManager.biome_drops.clear()

	# Zählt als Zwischen-Biom-Station (hält Jürgen-Unlock & 10-Stationen-Achievement ohne Formular 27B/6 erreichbar).
	if EventBus:
		EventBus.event_room_complete.emit()

	# Direkt ins nächste Biom (Formular 27B/6 / EventRoom entfällt!).
	var next_scene := "res://scenes/arenas/main.tscn"
	if RunManager:
		var arena_scene := RunManager.get_next_arena_scene()
		if not arena_scene.is_empty():
			next_scene = arena_scene
	if CoopManager and CoopManager.is_coop():
		if CoopManager.is_host():
			CoopManager.broadcast_load_scene(next_scene)
		return
	if GameManager:
		GameManager.transition_to_scene(next_scene)
	else:
		get_tree().change_scene_to_file(next_scene)


func _do_quit() -> void:
	if _leaving:
		return
	_leaving = true
	if RunManager:
		RunManager.is_victory = false
		RunManager.end_run()
	if GameManager:
		GameManager.quit_to_main_menu()


# ---------------------------------------------------------------------------
# Pixelart-Confirm-Modal
# ---------------------------------------------------------------------------
func _modal_open() -> bool:
	if is_instance_valid(_modal_overlay):
		return true
	return OptionsMenu != null and OptionsMenu.visible


func _show_confirm_modal(title_text: String, body_text: String, ok_text: String, danger: bool, on_ok: Callable) -> void:
	if is_instance_valid(_modal_overlay):
		return
	var accent := COL_DANGER if danger else COL_AMBER
	_modal_overlay = ColorRect.new()
	_modal_overlay.name = "ConfirmModal"
	_modal_overlay.color = Color(0.01, 0.015, 0.025, 0.92)
	_modal_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_modal_overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(660.0, 270.0)
	panel.add_theme_stylebox_override("panel", _pixel_box(COL_PANEL_BG, accent, 3, 28, 24))
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 18)
	panel.add_child(vb)

	var ttl := _lbl(title_text.to_upper(), FONT_PIXEL_BOLD, 24, accent)
	ttl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(ttl)

	var msg := _lbl(body_text, FONT_MONO, 18, COL_PAPER)
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	msg.custom_minimum_size = Vector2(580.0, 0.0)
	vb.add_child(msg)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	vb.add_child(btn_row)

	var ok_btn := Button.new()
	ok_btn.name = "ModalOk"
	ok_btn.text = ok_text.to_upper()
	ok_btn.custom_minimum_size = Vector2(230.0, 50.0)
	ok_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	ok_btn.add_theme_font_override("font", FONT_PIXEL_BOLD)
	ok_btn.add_theme_font_size_override("font_size", 18)
	ok_btn.add_theme_color_override("font_color", COL_VOID)
	ok_btn.add_theme_color_override("font_hover_color", COL_VOID)
	ok_btn.add_theme_color_override("font_focus_color", COL_VOID)
	ok_btn.add_theme_color_override("font_pressed_color", COL_VOID)
	ok_btn.add_theme_stylebox_override("normal", _pixel_box(accent, COL_PAPER, 2, 18, 8))
	ok_btn.add_theme_stylebox_override("hover", _pixel_box(accent.lightened(0.18), COL_PAPER, 2, 18, 8))
	ok_btn.add_theme_stylebox_override("focus", _pixel_box(accent.lightened(0.18), COL_CYAN, 3, 18, 8))
	ok_btn.add_theme_stylebox_override("pressed", _pixel_box(accent, COL_PAPER, 2, 18, 8))
	ok_btn.pressed.connect(func() -> void:
		_close_confirm_modal()
		on_ok.call()
	)
	btn_row.add_child(ok_btn)

	var cancel_btn := Button.new()
	cancel_btn.name = "ModalCancel"
	cancel_btn.text = _t("UI_CANCEL").to_upper()
	cancel_btn.custom_minimum_size = Vector2(230.0, 50.0)
	cancel_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cancel_btn.add_theme_font_override("font", FONT_PIXEL_BOLD)
	cancel_btn.add_theme_font_size_override("font_size", 18)
	cancel_btn.add_theme_color_override("font_color", COL_PAPER)
	cancel_btn.add_theme_color_override("font_hover_color", COL_PAPER)
	cancel_btn.add_theme_color_override("font_focus_color", COL_PAPER)
	cancel_btn.add_theme_stylebox_override("normal", _pixel_box(COL_ROW_BG, COL_BORDER_DIM, 2, 18, 8))
	cancel_btn.add_theme_stylebox_override("hover", _pixel_box(COL_ROW_FOCUS, COL_CYAN, 2, 18, 8))
	cancel_btn.add_theme_stylebox_override("focus", _pixel_box(COL_ROW_FOCUS, COL_CYAN, 3, 18, 8))
	cancel_btn.pressed.connect(_close_confirm_modal)
	btn_row.add_child(cancel_btn)

	ok_btn.focus_neighbor_top = ok_btn.get_path_to(ok_btn)
	ok_btn.focus_neighbor_bottom = ok_btn.get_path_to(ok_btn)
	ok_btn.focus_neighbor_left = ok_btn.get_path_to(cancel_btn)
	ok_btn.focus_neighbor_right = ok_btn.get_path_to(cancel_btn)
	cancel_btn.focus_neighbor_top = cancel_btn.get_path_to(cancel_btn)
	cancel_btn.focus_neighbor_bottom = cancel_btn.get_path_to(cancel_btn)
	cancel_btn.focus_neighbor_left = cancel_btn.get_path_to(ok_btn)
	cancel_btn.focus_neighbor_right = cancel_btn.get_path_to(ok_btn)

	ok_btn.grab_focus.call_deferred()


func _close_confirm_modal() -> void:
	if is_instance_valid(_modal_overlay):
		_modal_overlay.queue_free()
		_modal_overlay = null
	_restore_focus.call_deferred()


func _restore_focus() -> void:
	if not is_inside_tree() or _rows.is_empty() or _modal_open():
		return
	var target := _last_focus if is_instance_valid(_last_focus) and _last_focus.is_inside_tree() else _rows[0]
	target.grab_focus()


# ---------------------------------------------------------------------------
# Tastatur- & Gamepad-Navigation
# ---------------------------------------------------------------------------
func _input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible) or not event.is_pressed() or event.is_echo():
		return
	if is_instance_valid(_modal_overlay):
		if event.is_action_pressed("ui_cancel"):
			_close_confirm_modal()
			get_viewport().set_input_as_handled()
			return
		var ok_btn := _modal_overlay.find_child("ModalOk", true, false) as Button
		var cancel_btn := _modal_overlay.find_child("ModalCancel", true, false) as Button
		if is_instance_valid(ok_btn) and is_instance_valid(cancel_btn):
			if _is_key(event, KEY_A) or _is_key(event, KEY_D) or event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right"):
				if get_viewport().gui_get_focus_owner() == ok_btn:
					cancel_btn.grab_focus()
				else:
					ok_btn.grab_focus()
				get_viewport().set_input_as_handled()
				return
			if _is_key(event, KEY_SPACE):
				var f := get_viewport().gui_get_focus_owner()
				if f == ok_btn or f == cancel_btn:
					if not (f as Button).disabled:
						(f as Button).pressed.emit()
				elif not ok_btn.disabled:
					ok_btn.pressed.emit()
				get_viewport().set_input_as_handled()
				return
		return
	if _modal_open():
		return
	if event is InputEventJoypadMotion:
		return

	var step := 0
	if event.is_action_pressed("ui_page_down") or event.is_action_pressed("ui_right") or _is_key(event, KEY_E) or _is_key(event, KEY_D) or _is_pad(event, JOY_BUTTON_RIGHT_SHOULDER):
		step = 1
	elif event.is_action_pressed("ui_page_up") or event.is_action_pressed("ui_left") or _is_key(event, KEY_Q) or _is_key(event, KEY_A) or _is_pad(event, JOY_BUTTON_LEFT_SHOULDER):
		step = -1
	if step != 0:
		_step_tab(step)
		get_viewport().set_input_as_handled()
		return

	if not _rows.is_empty():
		var row_step := 0
		if _is_key(event, KEY_S):
			row_step = 1
		elif _is_key(event, KEY_W):
			row_step = -1
		if row_step != 0:
			var cur := _rows.find(get_viewport().gui_get_focus_owner())
			var nxt := posmod((cur if cur >= 0 else 0) + row_step, _rows.size())
			_rows[nxt].grab_focus()
			get_viewport().set_input_as_handled()
			return
		if _is_key(event, KEY_SPACE):
			var focused := get_viewport().gui_get_focus_owner()
			if focused is Button and _rows.has(focused):
				if not (focused as Button).disabled:
					(focused as Button).pressed.emit()
			elif not _rows.is_empty() and not _rows[0].disabled:
				_rows[0].pressed.emit()
			get_viewport().set_input_as_handled()
			return


func _unhandled_input(event: InputEvent) -> void:
	if _leaving or (OptionsMenu and OptionsMenu.visible):
		return
	if event.is_action_pressed("ui_cancel") and not _modal_open():
		var run_idx := _tabs_present.find(Tab.RUN)
		if run_idx >= 0 and _current_tab != run_idx:
			_switch_tab(run_idx, true)
		get_viewport().set_input_as_handled()


func _is_key(event: InputEvent, keycode: Key) -> bool:
	return event is InputEventKey and (event as InputEventKey).physical_keycode == keycode


func _is_pad(event: InputEvent, button: JoyButton) -> bool:
	return event is InputEventJoypadButton and (event as InputEventJoypadButton).button_index == button


func _on_language_changed(_lang: String = "") -> void:
	_refresh_header_texts()
	_refresh_footer_texts()
	_update_tab_labels_and_styles()
	_switch_tab(_current_tab, false)


# ---------------------------------------------------------------------------
# Style- & Label-Helfer
# ---------------------------------------------------------------------------
func _pixel_box(bg: Color, border: Color, bw: int, pad_x: float, pad_y: float) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(bw)
	s.set_corner_radius_all(0)
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


func _build_divider(col: Color, h: int) -> ColorRect:
	var r := ColorRect.new()
	r.color = col
	r.custom_minimum_size = Vector2(0.0, float(h))
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


func _lbl(text: String, font: Font, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l

## PUSS — Power-Up Scrap-Shop am Biom-Ende. Spieler KAUFT gefundene Powerups
## mit RunManager.scrap (Preis nach Rarity); unbezahlte werden beim WEITER
## entfernt. Sidebar: Weiter (Confirm) / Waffe vergessen / Settings / Quit
## (Confirm; Meatcoins sind bereits vom Victory-Screen gebucht).
class_name PostBiomeSelectionController
extends Control

# --- Fonts & Colors (gleiche Quellen wie victory_screen_controller.gd) ---
const FONT_BOLD := preload("res://assets/fonts/genos_bold.ttf")
const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const ORBITRON  := preload("res://assets/fonts/orbitron_bold.woff2")

const VOID       := Color("#050508")
const CHARCOAL   := Color("#111118")
const SIDEBAR_BG := Color("#0a0a10")
const BORDER_DIM := Color("#222230")
const AMBER      := Color("#FF8C00")
const AMBER_GLOW := Color("#FFB347")
const SMOKE      := Color("#666677")
const PAPER      := Color("#E8E8D8")
const C_WEAPON   := Color("#ffaa44")
const C_QUIT     := Color(1.0, 0.168, 0.352)  # = UITheme.DANGER (SWARM-UX-05: ein kanonisches Danger-Rot)

const TOP_BAR_H: float = 88.0
const STATS_BAR_H: float = 56.0
const SIDEBAR_W: float = 220.0

# --- State ---
var _pool: Array[UpgradeData] = []
var _bought: Dictionary = {}
var _weapon_to_forget: String = ""
var _weapon_buttons: Dictionary = {}
var _pager: ScrapShopCardPager
var _stats_bar: RunStatsBar
var _shop_view: Control
var _weapon_view: Control
var _weapons_btn: Button
var _weapon_by_id: Dictionary = {}


# ---------------------------------------------------------------------------
# Pool aufbauen: biome_drops deduplizieren (je Upgrade-ID einmal)
# ---------------------------------------------------------------------------
func _build_pool() -> void:
	_pool.clear()
	var seen: Array[StringName] = []
	if not RunManager:
		return
	for ud: UpgradeData in RunManager.biome_drops:
		if not seen.has(ud.upgrade_id):
			seen.append(ud.upgrade_id)
			_pool.append(ud)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# LOAD4-01: by_id-Dict aus preloadeter Waffendaten-Liste (Muster
	# character_select_new_controller.gd) — für _get_weapon_name().
	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w
	_build_pool()
	_build_ui()


# ---------------------------------------------------------------------------
# UI-Aufbau
# ---------------------------------------------------------------------------
func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	_build_top_bar()
	_build_sidebar()
	_build_main_area()
	_build_stats_bar()
	_show_view("shop")


func _build_top_bar() -> void:
	var top_bar := Panel.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = TOP_BAR_H
	var tb_s := StyleBoxFlat.new()
	tb_s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.9)
	tb_s.border_color = AMBER
	tb_s.border_width_bottom = 2
	tb_s.set_corner_radius_all(0)
	top_bar.add_theme_stylebox_override("panel", tb_s)
	add_child(top_bar)

	var tb_lbl := _lbl("PUSS", 48, AMBER)
	tb_lbl.add_theme_font_override("font", ORBITRON)
	tb_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_lbl.offset_left = 24
	tb_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_lbl)

	var tb_right := _lbl("POWER-UP SCRAP-SHOP", 22, SMOKE)
	tb_right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_right.offset_right = -24
	tb_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tb_right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_right)


func _build_sidebar() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_LEFT_WIDE)
	panel.offset_top = TOP_BAR_H
	panel.offset_bottom = -STATS_BAR_H
	panel.offset_right = SIDEBAR_W
	var s := StyleBoxFlat.new()
	s.bg_color = SIDEBAR_BG
	s.border_color = BORDER_DIM
	s.border_width_right = 1
	s.content_margin_left = 10
	s.content_margin_right = 10
	s.content_margin_top = 14
	s.content_margin_bottom = 14
	panel.add_theme_stylebox_override("panel", s)
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	panel.add_child(vbox)

	var weiter := _sidebar_btn(Loc.t("PUSS_BTN_CONTINUE") if Loc else "WEITER →", PAPER)
	weiter.pressed.connect(_on_weiter_clicked)
	vbox.add_child(weiter)
	weiter.grab_focus.call_deferred()

	_weapons_btn = _sidebar_btn(Loc.t("PUSS_BTN_FORGET_WEAPON") if Loc else "WAFFE VERGESSEN", PAPER)
	var weapon_count: int = RunManager.saved_weapon_ids.size() if RunManager else 0
	_weapons_btn.disabled = weapon_count < 2
	_weapons_btn.pressed.connect(_on_weapons_clicked)
	vbox.add_child(_weapons_btn)

	var settings := _sidebar_btn(Loc.t("PUSS_BTN_SETTINGS") if Loc else "SETTINGS", PAPER)
	settings.pressed.connect(_on_settings_clicked)
	vbox.add_child(settings)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var quit := _sidebar_btn(Loc.t("PUSS_BTN_QUIT") if Loc else "QUIT TO MAIN-MENU", C_QUIT)
	var q_normal := quit.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
	q_normal.border_color = Color("#5a1a1a")
	q_normal.set_border_width_all(1)
	quit.add_theme_stylebox_override("normal", q_normal)
	var q_hover := q_normal.duplicate() as StyleBoxFlat
	q_hover.bg_color = Color(0.3, 0.05, 0.05, 1.0)
	q_hover.border_color = C_QUIT
	quit.add_theme_stylebox_override("hover", q_hover)
	quit.add_theme_stylebox_override("pressed", q_hover)
	quit.pressed.connect(_on_quit_clicked)
	vbox.add_child(quit)


func _sidebar_btn(text: String, col: Color) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", JETBRAINS)
	btn.add_theme_font_size_override("font_size", 18)
	btn.add_theme_color_override("font_color", col)
	btn.add_theme_color_override("font_hover_color", AMBER_GLOW if col == PAPER else col.lightened(0.2))
	btn.add_theme_color_override("font_focus_color", col)
	btn.add_theme_color_override("font_disabled_color", SMOKE)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	normal.border_width_left = 3
	normal.border_color = Color(0.0, 0.0, 0.0, 0.0)
	normal.content_margin_left = 12
	normal.content_margin_right = 12
	normal.content_margin_top = 10
	normal.content_margin_bottom = 10
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("focus", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = CHARCOAL
	hover.border_color = AMBER
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	var disabled := normal.duplicate() as StyleBoxFlat
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn


func _build_main_area() -> void:
	var main := MarginContainer.new()
	main.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main.offset_left = SIDEBAR_W
	main.offset_top = TOP_BAR_H
	main.offset_bottom = -STATS_BAR_H
	main.add_theme_constant_override("margin_left", 16)
	main.add_theme_constant_override("margin_right", 16)
	main.add_theme_constant_override("margin_top", 16)
	main.add_theme_constant_override("margin_bottom", 12)
	add_child(main)

	_pager = ScrapShopCardPager.new()
	_pager.buy_requested.connect(_buy_card)
	main.add_child(_pager)
	_pager.setup(_pool)
	_shop_view = _pager

	_weapon_view = _build_weapon_view()
	main.add_child(_weapon_view)


func _build_stats_bar() -> void:
	_stats_bar = RunStatsBar.new()
	_stats_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_stats_bar.offset_top = -STATS_BAR_H
	add_child(_stats_bar)


## Hauptbereich umschalten: "shop" (Pager) oder "weapons" (Waffe vergessen).
func _show_view(view: String) -> void:
	if _shop_view:
		_shop_view.visible = view == "shop"
	if _weapon_view:
		_weapon_view.visible = view == "weapons"


# ---------------------------------------------------------------------------
# Sidebar-Aktionen
# ---------------------------------------------------------------------------
func _on_weiter_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	var unbought := 0
	for ud: UpgradeData in _pool:
		if not _bought.has(ud.upgrade_id):
			unbought += 1
	var text: String = Loc.t("PUSS_CONFIRM_CONTINUE") if Loc else "Weiter zum nächsten Biom?"
	if unbought > 0:
		var lost: String = (Loc.t("PUSS_CONFIRM_LOST") if Loc else "%d nicht gekaufte Power-Ups gehen verloren.") % unbought
		text = "%s\n%s" % [lost, text]
	_confirm(text, Loc.t("HUD_RESUME") if Loc else "WEITER", _do_weiter)


func _on_weapons_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_show_view("shop" if (_weapon_view and _weapon_view.visible) else "weapons")


func _on_settings_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if OptionsMenu:
		OptionsMenu.open()


func _on_quit_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_confirm(Loc.t("PUSS_CONFIRM_QUIT") if Loc else "Run beenden und zum Hauptmenü?\nDeine Meatcoins aus diesem Run wurden bereits gutgeschrieben.",
		Loc.t("PUSS_CONFIRM_QUIT_OK") if Loc else "RUN BEENDEN", _do_quit)


func _confirm(text: String, ok_text: String, on_ok: Callable) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = text
	dlg.ok_button_text = ok_text
	dlg.cancel_button_text = Loc.t("UI_CANCEL").to_upper() if Loc else "ABBRECHEN"
	add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(on_ok)
	dlg.confirmed.connect(dlg.queue_free)
	dlg.canceled.connect(dlg.queue_free)


# ---------------------------------------------------------------------------
# Powerup kaufen (Bedingungen unverändert zu vorher)
# ---------------------------------------------------------------------------
func _buy_card(ud: UpgradeData) -> void:
	if _bought.has(ud.upgrade_id):
		return
	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	if not RunManager or RunManager.scrap < price:
		if SFX: SFX.play("click_2", -5.0)
		if _stats_bar: _stats_bar.flash_scrap_insufficient()
		return
	RunManager.scrap -= price
	if EventBus: EventBus.scrap_gained.emit(0)  # HUD-/Stats-Refresh-Ping
	_bought[ud.upgrade_id] = true
	if SFX: SFX.play("menu_select", -5.0)
	if _pager: _pager.set_bought(ud.upgrade_id)
	if _stats_bar: _stats_bar.refresh()


# ---------------------------------------------------------------------------
# Weiter: nicht Gekaufte entfernen, Waffe vergessen, Szene -> Event-Room
# ---------------------------------------------------------------------------
func _do_weiter() -> void:
	if RunManager:
		# Playtest 20.07.26 — zwei Fehler in einer Zeile:
		#   1. `erase()` entfernt nur das ERSTE Vorkommen. Ein dreimal eingesammeltes
		#      Upgrade behielt also zwei Stacks, obwohl es nicht gekauft wurde
		#      ("ich nehme alles mit, nicht nur die Shop-Käufe").
		#   2. Gekaufte Upgrades behielten JEDEN im Biom gesammelten Stack. Ein Kauf von
		#      "+1 Projektil" startete das nächste Biom mit 4er-Projektil
		#      ("ein Upgrade kaufen heißt, man nimmt alle von der Sorte mit").
		# Korrekt: alle Drops dieses Bioms komplett abziehen (biome_drops enthält je
		# Einsammlung einen Eintrag, ein erase pro Eintrag räumt also sauber ab), danach
		# jedes gekaufte Upgrade mit GENAU EINEM Stack wieder eintragen.
		# Upgrades aus früheren Biomen sind davon unberührt — die wurden an ihrem
		# eigenen PUSS bereits gefiltert.
		for ud: UpgradeData in RunManager.biome_drops:
			RunManager.applied_upgrade_ids.erase(ud.upgrade_id)
		var _readded: Dictionary = {}
		for ud: UpgradeData in RunManager.biome_drops:
			if _bought.has(ud.upgrade_id) and not _readded.has(ud.upgrade_id):
				_readded[ud.upgrade_id] = true
				RunManager.applied_upgrade_ids.append(ud.upgrade_id)

		if not _weapon_to_forget.is_empty():
			RunManager.saved_weapon_ids.erase(_weapon_to_forget)

		RunManager.biome_drops.clear()

	# LOAD-401: Event-Room ist eine Room-Szene (Decorations etc.) → threaded.
	var _next: String = RunManager.EVENT_ROOM_SCENE if RunManager else "res://scenes/rooms/event_room.tscn"
	if GameManager:
		GameManager.transition_to_scene(_next)
	else:
		get_tree().change_scene_to_file(_next)


# ---------------------------------------------------------------------------
# Quit: Run "erfolgreich" abbrechen. Die Meatcoins-Auszahlung ist zu diesem
# Zeitpunkt bereits passiert: PUSS wird ausschließlich vom Victory-Screen aus
# betreten, und der bucht book_run_reward(run_id) unmittelbar davor (Delta-
# Modell) — ein erneutes Booking desselben Standes hier wäre immer ein 0-Delta.
# ---------------------------------------------------------------------------
func _do_quit() -> void:
	if RunManager:
		RunManager.end_run()
	if GameManager:
		GameManager.quit_to_main_menu()


# ---------------------------------------------------------------------------
# Waffen-View (Waffe zum Vergessen markieren)
# ---------------------------------------------------------------------------
func _build_weapon_view() -> Control:
	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	vbox.visible = false

	vbox.add_child(_section_label(Loc.t("PUSS_FORGET_TITLE") if Loc else "WAFFE VERGESSEN (OPTIONAL)"))

	if RunManager and RunManager.saved_weapon_ids.size() >= 2:
		var flow := HFlowContainer.new()
		flow.add_theme_constant_override("h_separation", 8)
		flow.add_theme_constant_override("v_separation", 8)
		vbox.add_child(flow)

		for weapon_id: String in RunManager.saved_weapon_ids:
			var weapon_name := _get_weapon_name(weapon_id)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(260, 104)
			btn.focus_mode = Control.FOCUS_NONE

			var normal_s := StyleBoxFlat.new()
			normal_s.bg_color = Color(0.07, 0.05, 0.0, 1.0)
			normal_s.border_color = C_WEAPON
			normal_s.set_border_width_all(1)
			normal_s.set_corner_radius_all(3)
			normal_s.content_margin_left = 16
			normal_s.content_margin_right = 16
			normal_s.content_margin_top = 12
			normal_s.content_margin_bottom = 12
			btn.add_theme_stylebox_override("normal", normal_s)

			var hover_s := normal_s.duplicate() as StyleBoxFlat
			hover_s.bg_color = Color(0.12, 0.08, 0.0, 1.0)
			btn.add_theme_stylebox_override("hover", hover_s)

			var btn_vbox := VBoxContainer.new()
			btn_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn.add_child(btn_vbox)

			var type_lbl := _lbl(Loc.t("PUSS_WEAPON_TYPE") if Loc else "WAFFE", 16, C_WEAPON)
			type_lbl.modulate.a = 0.55
			type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_vbox.add_child(type_lbl)

			var name_lbl := _lbl(weapon_name, 22, PAPER)
			name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_vbox.add_child(name_lbl)

			btn.pressed.connect(_toggle_weapon.bind(weapon_id))
			_weapon_buttons[weapon_id] = btn
			flow.add_child(btn)

		var hint := _lbl(Loc.t("PUSS_FORGET_HINT") if Loc else "Klicken zum Markieren — nochmal klicken zum Abwählen.\nDie markierte Waffe wird beim WEITER vergessen.", 18, SMOKE)
		hint.modulate.a = 0.5
		vbox.add_child(hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var back := Button.new()
	back.text = Loc.t("PUSS_BTN_BACK") if Loc else "← ZURÜCK ZUM SHOP"
	back.focus_mode = Control.FOCUS_NONE
	back.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back.add_theme_font_override("font", JETBRAINS)
	back.add_theme_font_size_override("font_size", 18)
	back.add_theme_color_override("font_color", AMBER)
	back.add_theme_color_override("font_hover_color", AMBER_GLOW)
	var back_s := StyleBoxFlat.new()
	back_s.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	back_s.border_color = AMBER
	back_s.set_border_width_all(1)
	back_s.set_corner_radius_all(3)
	back_s.content_margin_left = 18
	back_s.content_margin_right = 18
	back_s.content_margin_top = 6
	back_s.content_margin_bottom = 6
	back.add_theme_stylebox_override("normal", back_s)
	var back_h := back_s.duplicate() as StyleBoxFlat
	back_h.bg_color = Color(1.0, 0.55, 0.0, 0.15)
	back.add_theme_stylebox_override("hover", back_h)
	back.pressed.connect(func() -> void:
		if SFX: SFX.play("click_2", -8.0)
		_show_view("shop")
	)
	vbox.add_child(back)

	return vbox


func _toggle_weapon(weapon_id: String) -> void:
	if _weapon_to_forget == weapon_id:
		_weapon_to_forget = ""
	else:
		_weapon_to_forget = weapon_id
	_refresh_weapon_buttons()


func _refresh_weapon_buttons() -> void:
	for wid: String in _weapon_buttons:
		var btn: Button = _weapon_buttons[wid]
		if not is_instance_valid(btn):
			continue
		if wid == _weapon_to_forget:
			btn.modulate = Color(1.0, 0.3, 0.3)
		else:
			btn.modulate = Color.WHITE


func _get_weapon_name(weapon_id: String) -> String:
	# LOAD4-01: Dict-Lookup statt Waffen-Szene laden+instanziieren+freen —
	# ALL_WEAPON_DATA liegt bereits preloaded im Speicher, kein Disk-IO.
	var wd: WeaponData = _weapon_by_id.get(weapon_id, null)
	if wd and not wd.weapon_name.is_empty():
		return wd.weapon_name
	return weapon_id


# ---------------------------------------------------------------------------
# Label-Helfer
# ---------------------------------------------------------------------------
func _section_label(text: String) -> Label:
	var lbl := _lbl(text, 18, Color(0.35, 0.35, 0.35, 1.0))
	lbl.add_theme_font_override("font", FONT_BOLD)
	return lbl


func _lbl(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", JETBRAINS)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l

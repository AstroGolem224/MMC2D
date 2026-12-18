class_name ScrapShopCardPager
extends VBoxContainer
## PUSS-Shop: PowerupCard-Karten mit Scrap-Preis-Footer und ◀/▶-Pagination.
## Reine Anzeige + Klick-Weiterleitung — Kauf-Logik bleibt im Controller.

signal buy_requested(ud: UpgradeData)

const POWERUP_CARD_SCENE: PackedScene = preload("res://scenes/ui/cards/powerup_card.tscn")
const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
# CardColors ist eine globale Klasse (class_name in card_colors.gd) — NICHT preloaden.

const CARDS_PER_PAGE: int = 5
const CARD_SIZE := Vector2(399, 482)
const CARD_GAP: float = 20.0
const AMBER := Color("#FF8C00")
const SMOKE := Color("#666677")
const BOUGHT_GREEN := Color(0.6, 1.0, 0.6, 1.0)
const BOUGHT_TEXT := Color("#99ff99")

var _pool: Array[UpgradeData] = []
var _page: int = 0
var _slots: Array[Control] = []
var _card_controls: Dictionary = {}   # upgrade_id -> Control (Klickfläche)
var _price_labels: Dictionary = {}    # upgrade_id -> Label
var _bought: Dictionary = {}          # upgrade_id -> true
var _hover_tweens: Dictionary = {}    # upgrade_id -> Tween
var _cards_center: CenterContainer
var _cards_hbox: HBoxContainer
var _pager_bar: HBoxContainer
var _page_label: Label
var _prev_btn: Button
var _next_btn: Button


## Anzahl Seiten für n Karten (0 Karten -> 0 Seiten).
static func page_count(total_cards: int) -> int:
	if total_cards <= 0:
		return 0
	return int(ceil(float(total_cards) / float(CARDS_PER_PAGE)))


## Seite in [0, pages-1] halten (pages 0 -> Seite 0).
static func clamp_page(page: int, pages: int) -> int:
	return clampi(page, 0, maxi(0, pages - 1))


func _ready() -> void:
	resized.connect(_fit_scale)


func setup(pool: Array[UpgradeData]) -> void:
	_pool = pool
	_page = 0
	_build()


## Karte als gekauft markieren: grün, Preis -> GEKAUFT, Klick tot.
func set_bought(upgrade_id: StringName) -> void:
	_bought[upgrade_id] = true
	var tw: Tween = _hover_tweens.get(upgrade_id)
	if tw and is_instance_valid(tw):
		tw.kill()
	var card: Control = _card_controls.get(upgrade_id)
	if card:
		card.modulate = BOUGHT_GREEN
		card.scale = Vector2.ONE
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var pl: Label = _price_labels.get(upgrade_id)
	if pl:
		pl.text = Loc.t("PUSS_BOUGHT") if Loc else "GEKAUFT ✓"
		pl.add_theme_color_override("font_color", BOUGHT_TEXT)


func _build() -> void:
	for tw_val in _hover_tweens.values():
		if tw_val is Tween and (tw_val as Tween).is_valid():
			(tw_val as Tween).kill()
	for c in get_children():
		c.queue_free()
	_slots.clear()
	_card_controls.clear()
	_price_labels.clear()
	_hover_tweens.clear()
	_bought.clear()
	add_theme_constant_override("separation", 12)

	if _pool.is_empty():
		var hint := Label.new()
		hint.text = Loc.t("PUSS_EMPTY") if Loc else "Keine Power-Ups gefunden."
		hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hint.size_flags_vertical = Control.SIZE_EXPAND_FILL
		hint.add_theme_font_override("font", JETBRAINS)
		hint.add_theme_font_size_override("font_size", 24)
		hint.add_theme_color_override("font_color", SMOKE)
		add_child(hint)
		_cards_hbox = null
		_pager_bar = null
		return

	_cards_center = CenterContainer.new()
	_cards_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(_cards_center)

	_cards_hbox = HBoxContainer.new()
	_cards_hbox.add_theme_constant_override("separation", int(CARD_GAP))
	_cards_center.add_child(_cards_hbox)

	for ud: UpgradeData in _pool:
		var slot := _make_slot(ud)
		_slots.append(slot)
		_cards_hbox.add_child(slot)

	_pager_bar = HBoxContainer.new()
	_pager_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	_pager_bar.add_theme_constant_override("separation", 24)
	add_child(_pager_bar)

	_prev_btn = _nav_btn("◀")
	_prev_btn.pressed.connect(func() -> void: _change_page(-1))
	_pager_bar.add_child(_prev_btn)

	_page_label = Label.new()
	_page_label.add_theme_font_override("font", JETBRAINS)
	_page_label.add_theme_font_size_override("font_size", 18)
	_page_label.add_theme_color_override("font_color", SMOKE)
	_pager_bar.add_child(_page_label)

	_next_btn = _nav_btn("▶")
	_next_btn.pressed.connect(func() -> void: _change_page(1))
	_pager_bar.add_child(_next_btn)

	_refresh_page()
	_fit_scale.call_deferred()


func _make_slot(ud: UpgradeData) -> Control:
	var slot := VBoxContainer.new()
	slot.add_theme_constant_override("separation", 8)
	slot.size_flags_vertical = Control.SIZE_SHRINK_CENTER

	var card := Control.new()
	card.custom_minimum_size = CARD_SIZE
	card.pivot_offset = CARD_SIZE / 2.0
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var powerup_card := POWERUP_CARD_SCENE.instantiate() as PowerupCard
	card.add_child(powerup_card)
	powerup_card.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	powerup_card.setup(CardView.from_upgrade(ud))

	card.mouse_entered.connect(_on_card_hover.bind(ud.upgrade_id, true))
	card.mouse_exited.connect(_on_card_hover.bind(ud.upgrade_id, false))
	card.gui_input.connect(_on_card_input.bind(ud))
	slot.add_child(card)
	_card_controls[ud.upgrade_id] = card

	var price := ScrapShopCatalog.price_for_rarity(ud.rarity)
	var p_lbl := Label.new()
	p_lbl.text = (Loc.t("PUSS_PRICE") if Loc else "%d SCRAP") % price
	p_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_lbl.add_theme_font_override("font", JETBRAINS)
	p_lbl.add_theme_font_size_override("font_size", 22)
	p_lbl.add_theme_color_override("font_color", CardColors.rarity_color(ud.rarity))
	slot.add_child(p_lbl)
	_price_labels[ud.upgrade_id] = p_lbl

	return slot


func _nav_btn(text: String) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_override("font", JETBRAINS)
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", AMBER)
	btn.add_theme_color_override("font_hover_color", Color("#FFB347"))
	btn.add_theme_color_override("font_disabled_color", SMOKE)
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.0, 0.0, 0.0, 0.0)
	s.border_color = AMBER
	s.set_border_width_all(1)
	s.set_corner_radius_all(3)
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	btn.add_theme_stylebox_override("normal", s)
	var hover := s.duplicate() as StyleBoxFlat
	hover.bg_color = Color(1.0, 0.55, 0.0, 0.15)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", hover)
	var disabled := s.duplicate() as StyleBoxFlat
	disabled.border_color = SMOKE
	btn.add_theme_stylebox_override("disabled", disabled)
	return btn


func _change_page(delta: int) -> void:
	var pages := page_count(_pool.size())
	var new_page := clamp_page(_page + delta, pages)
	if new_page == _page:
		return
	_page = new_page
	if SFX: SFX.play("click_2", -8.0)
	_refresh_page()


func _refresh_page() -> void:
	var pages := page_count(_pool.size())
	_page = clamp_page(_page, pages)
	for i in _slots.size():
		@warning_ignore("integer_division")
		_slots[i].visible = (i / CARDS_PER_PAGE) == _page
	if _pager_bar:
		_pager_bar.visible = pages > 1
		_page_label.text = (Loc.t("PUSS_PAGE") if Loc else "SEITE %d / %d") % [_page + 1, maxi(pages, 1)]
		_prev_btn.disabled = _page <= 0
		_next_btn.disabled = _page >= pages - 1


## Kartenreihe runterskalieren, wenn 5 Karten nicht in die Breite passen
## (gleicher Mechanismus wie upgrade_selection_controller._fit_cards_to_viewport).
func _fit_scale() -> void:
	if size.x <= 0.0:
		return
	if _cards_hbox == null:
		return
	var required := CARDS_PER_PAGE * CARD_SIZE.x + (CARDS_PER_PAGE - 1) * CARD_GAP
	var available := size.x - 32.0
	var f := 1.0
	if available < required:
		f = maxf(0.45, available / required)
	_cards_hbox.scale = Vector2(f, f)
	_cards_hbox.pivot_offset = Vector2(_cards_hbox.size.x * 0.5, 0.0)


func _on_card_hover(upgrade_id: StringName, is_hovering: bool) -> void:
	if _bought.has(upgrade_id):
		return
	var card: Control = _card_controls.get(upgrade_id)
	if card == null or not is_instance_valid(card):
		return
	var old: Tween = _hover_tweens.get(upgrade_id)
	if old and is_instance_valid(old):
		old.kill()
	if SettingsManager and SettingsManager.get_reduced_motion():
		card.scale = Vector2.ONE
		return
	var target := Vector2(1.035, 1.035) if is_hovering else Vector2.ONE
	var tween := card.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tweens[upgrade_id] = tween
	tween.tween_property(card, "scale", target, 0.12)


func _on_card_input(event: InputEvent, ud: UpgradeData) -> void:
	if _bought.has(ud.upgrade_id):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			buy_requested.emit(ud)

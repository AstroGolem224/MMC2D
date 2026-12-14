# PUSS — Power-Up Scrap-Shop Redesign Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Der Biom-Ende-Shop (`post_biome_selection_controller.gd`) bekommt das PUSS-Layout: Sidebar links (Weiter/Waffe vergessen/Settings/Quit mit Meatcoin-Payout), PowerupCard-Karten mit Icons + Scrap-Preis-Footer und ◀/▶-Pagination (5/Seite) in der Mitte, Stats-Leiste (Scrap/Meatcoins/Kills/Zeit) unten.

**Architecture:** Ansatz B aus der Spec (`docs/superpowers/specs/2026-06-10-puss-scrap-shop-redesign-design.md`): Controller bleibt Orchestrator (Sidebar, Confirm-Dialoge, Kauf-Logik, Quit-Payout); neu: `ScrapShopCardPager` (Karten + Pagination, statisch testbare Seiten-Mathematik) und `RunStatsBar` (untere Leiste, EventBus-live). Karten = bestehende `powerup_card.tscn` + `CardView.from_upgrade()` (liefert Rarity-Rahmen + Icons via `powerup_icon_<id>`).

**Tech Stack:** Godot 4.6 / GDScript, Code-built UI (keine neuen .tscn). Tests: statische Suiten im Szenen-Runner `tests/features/run_tests.tscn`.

**Arbeitsverzeichnis:** `/home/itiger013/MMC/musing-mclaren-a46842/meat-machine-cycle` (Worktree, Branch `claude/intelligent-lamarr-7e6924`).

**PMTool:** Vor Task 1 einen Task „PUSS Scrap-Shop Redesign" anlegen und auf in-progress setzen (`http://100.115.61.30:8000`), nach Task 4 schließen.

**Verifizierte Fakten (nicht erneut prüfen):**
- `PowerupCard` (`scenes/ui/cards/powerup_card.tscn`, 399×482) + `CardView.from_upgrade(ud)` rendern Rarity-Rahmen, Icon, Titel/Effekt/Flavor lokalisiert. `setup()` darf vor `_ready()` gerufen werden.
- `CardColors` (`scripts/ui/card_colors.gd`): globale Klasse (`class_name CardColors`), `static rarity_color(rarity:int) -> Color` — direkt nutzen, NICHT preloaden (Namenskollision).
- `ScrapShopCatalog.price_for_rarity(rarity:int) -> int` (25/50/75/150/250/165/250).
- `RunManager`: `scrap`, `kills_this_run`, `arena_index`, `run_id`, `biome_drops`, `applied_upgrade_ids`, `saved_weapon_ids`, `get_run_stats()` (Keys: `rooms_cleared, kills, bosses_killed, biomes_completed, time_seconds, …`), `end_run()`, `EVENT_ROOM_SCENE`.
- `MetaProgression`: `meat_coins`, `boss_kill_streak`, `book_run_reward(breakdown, run_id)` — **idempotent pro run_id**.
- `RunRewardResolver.resolve({outcome:"victory", is_final, rooms, kills, bosses, biomes, time_s, streak, arena_index})` → Dict mit `final_ncpfs`.
- `GameManager.quit_to_main_menu()` existiert; `OptionsMenu` ist Autoload mit `open()`.
- EventBus-Signale `scrap_gained(amount)`, `meat_coins_earned(amount)` existieren — **keine neuen Signale anlegen** (sonst schlägt der Domain-Map-Drift-Test p43 zu).
- Keine bestehenden Tests referenzieren `post_biome` — nichts anzupassen.
- Test-Suiten laufen als SZENE (`run_tests.tscn`), NICHT via `--script` (Autoloads!). Suite-Pattern: `extends RefCounted`, `func run() -> Dictionary {passed, failed, failures}`.

---

### Task 1: ScrapShopCardPager (Karten + Pagination)

**Files:**
- Create: `scripts/ui/scrap_shop_card_pager.gd`
- Test: `tests/features/test_scrap_shop_pager.gd`
- Modify: `tests/features/run_tests.gd` (Suite registrieren)

- [ ] **Step 1: Failing Test schreiben** — `tests/features/test_scrap_shop_pager.gd`:

```gdscript
extends RefCounted
## PUSS-Pager: Seiten-Mathematik + Smoke-Load der Shop-Szene.
const Pager = preload("res://scripts/ui/scrap_shop_card_pager.gd")

func run() -> Dictionary:
	var f: Array[String] = []
	var p := 0

	# Seitenzahl: 5 Karten pro Seite
	var pages_want := {0: 0, 1: 1, 5: 1, 6: 2, 10: 2, 11: 3}
	for n: int in pages_want:
		var got: int = Pager.page_count(n)
		if got == pages_want[n]: p += 1
		else: f.append("page_count(%d)=%d, want %d" % [n, got, pages_want[n]])

	# Clamping: [eingabe, seiten, erwartet]
	var clamp_cases := [[0, 0, 0], [0, 1, 0], [-1, 3, 0], [2, 3, 2], [5, 3, 2]]
	for c: Array in clamp_cases:
		var got: int = Pager.clamp_page(int(c[0]), int(c[1]))
		if got == int(c[2]): p += 1
		else: f.append("clamp_page(%d,%d)=%d, want %d" % [c[0], c[1], got, c[2]])

	# Smoke: Shop-Szene lädt und instanziert (kein add_to_tree, kein _ready)
	var ps: PackedScene = load("res://scenes/ui/post_biome_selection.tscn")
	if ps == null:
		f.append("post_biome_selection.tscn lädt nicht")
	else:
		var inst := ps.instantiate()
		if inst == null:
			f.append("post_biome_selection.tscn instanziert nicht")
		else:
			inst.free()
			p += 1

	return {"passed": p, "failed": f.size(), "failures": f}
```

- [ ] **Step 2: Suite registrieren** — in `tests/features/run_tests.gd` im `suites`-Array ergänzen (hinter `test_scrap_shop_catalog.gd`):

```gdscript
		"res://tests/features/test_scrap_shop_pager.gd",
```

- [ ] **Step 3: Test laufen lassen → FAIL erwartet**

```bash
godot --headless --import --path . > /dev/null 2>&1
godot --headless --path . res://tests/features/run_tests.tscn
```

Erwartet: Lade-/Parse-Fehler der Suite („scrap_shop_card_pager.gd not found") bzw. FAIL — Datei existiert noch nicht.

- [ ] **Step 4: Pager implementieren** — `scripts/ui/scrap_shop_card_pager.gd` (komplette Datei):

```gdscript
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
	var card: Control = _card_controls.get(upgrade_id)
	if card:
		card.modulate = BOUGHT_GREEN
		card.scale = Vector2.ONE
		card.mouse_default_cursor_shape = Control.CURSOR_ARROW
	var pl: Label = _price_labels.get(upgrade_id)
	if pl:
		pl.text = "GEKAUFT ✓"
		pl.add_theme_color_override("font_color", BOUGHT_TEXT)


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_slots.clear()
	_card_controls.clear()
	_price_labels.clear()
	_hover_tweens.clear()
	add_theme_constant_override("separation", 12)

	if _pool.is_empty():
		var hint := Label.new()
		hint.text = "Keine Power-Ups gefunden."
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
	_fit_scale()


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
	p_lbl.text = "%d SCRAP" % price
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
		_page_label.text = "SEITE %d / %d" % [_page + 1, maxi(pages, 1)]
		_prev_btn.disabled = _page <= 0
		_next_btn.disabled = _page >= pages - 1


## Kartenreihe runterskalieren, wenn 5 Karten nicht in die Breite passen
## (gleicher Mechanismus wie upgrade_selection_controller._fit_cards_to_viewport).
func _fit_scale() -> void:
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
	if card == null:
		return
	var old: Tween = _hover_tweens.get(upgrade_id)
	if old and is_instance_valid(old):
		old.kill()
	var target := Vector2(1.035, 1.035) if is_hovering else Vector2.ONE
	var tween := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hover_tweens[upgrade_id] = tween
	tween.tween_property(card, "scale", target, 0.12)


func _on_card_input(event: InputEvent, ud: UpgradeData) -> void:
	if _bought.has(ud.upgrade_id):
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			buy_requested.emit(ud)
```

- [ ] **Step 5: Test laufen lassen → PASS**

```bash
godot --headless --import --path . > /dev/null 2>&1
godot --headless --path . res://tests/features/run_tests.tscn
```

Erwartet: `PASS <n> / FAIL 0` — die 12 neuen Checks (6 page_count + 5 clamp + 1 Smoke) grün, alte Suiten unverändert grün.

- [ ] **Step 6: Commit**

```bash
git add scripts/ui/scrap_shop_card_pager.gd tests/features/test_scrap_shop_pager.gd tests/features/run_tests.gd
git add scripts/ui/scrap_shop_card_pager.gd.uid 2>/dev/null || true
git commit -m "feat(shop): ScrapShopCardPager — PowerupCards mit Preis-Footer + Pagination

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 2: RunStatsBar (untere Stats-Leiste)

**Files:**
- Create: `scripts/ui/run_stats_bar.gd`
- Test: `tests/features/test_run_stats_bar.gd`
- Modify: `tests/features/run_tests.gd` (Suite registrieren)

- [ ] **Step 1: Failing Test schreiben** — `tests/features/test_run_stats_bar.gd`:

```gdscript
extends RefCounted
## PUSS-Stats-Bar: Zeitformatierung MM:SS.
const Bar = preload("res://scripts/ui/run_stats_bar.gd")

func run() -> Dictionary:
	var f: Array[String] = []
	var p := 0
	var want := {0.0: "00:00", 59.9: "00:59", 60.0: "01:00", 754.0: "12:34", 3600.0: "60:00", -5.0: "00:00"}
	for secs: float in want:
		var got: String = Bar.format_time(secs)
		if got == want[secs]: p += 1
		else: f.append("format_time(%s)=%s, want %s" % [secs, got, want[secs]])
	return {"passed": p, "failed": f.size(), "failures": f}
```

- [ ] **Step 2: Suite registrieren** — in `tests/features/run_tests.gd` im `suites`-Array ergänzen (hinter `test_scrap_shop_pager.gd`):

```gdscript
		"res://tests/features/test_run_stats_bar.gd",
```

- [ ] **Step 3: Test laufen lassen → FAIL erwartet** (Datei fehlt)

```bash
godot --headless --path . res://tests/features/run_tests.tscn
```

- [ ] **Step 4: Stats-Bar implementieren** — `scripts/ui/run_stats_bar.gd` (komplette Datei):

```gdscript
class_name RunStatsBar
extends PanelContainer
## PUSS-Shop: untere Stats-Leiste — SCRAP · MEATCOINS · KILLS · ZEIT.
## Scrap/Meatcoins live über EventBus; Kills/Zeit als Snapshot beim refresh().

const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")

const VOID := Color("#050508")
const CHARCOAL := Color("#111118")
const AMBER := Color("#FF8C00")
const PAPER := Color("#E8E8D8")
const C_SCRAP := Color("#b44fff")
const C_KILLS := Color("#ff4444")
const C_TIME := Color("#4a7aff")

var _values: Dictionary = {}   # key -> Wert-Label
var _chips: Dictionary = {}    # key -> Chip-PanelContainer
var _flash_tween: Tween = null


static func format_time(seconds: float) -> String:
	var total := maxi(0, int(seconds))
	@warning_ignore("integer_division")
	return "%02d:%02d" % [total / 60, total % 60]


func _ready() -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.92)
	s.border_color = AMBER
	s.border_width_top = 2
	s.content_margin_left = 20
	s.content_margin_right = 20
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	add_theme_stylebox_override("panel", s)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	row.add_theme_constant_override("separation", 10)
	add_child(row)

	_add_chip(row, "scrap", "SCRAP", C_SCRAP)
	_add_chip(row, "coins", "MEATCOINS", AMBER)
	_add_chip(row, "kills", "KILLS", C_KILLS)
	_add_chip(row, "time", "ZEIT", C_TIME)

	if EventBus:
		if not EventBus.scrap_gained.is_connected(_on_scrap_changed):
			EventBus.scrap_gained.connect(_on_scrap_changed)
		if not EventBus.meat_coins_earned.is_connected(_on_coins_changed):
			EventBus.meat_coins_earned.connect(_on_coins_changed)
	refresh()


## STAB-101: EventBus (Autoload) überlebt diese szenengebundene Leiste.
func _exit_tree() -> void:
	if EventBus:
		if EventBus.scrap_gained.is_connected(_on_scrap_changed):
			EventBus.scrap_gained.disconnect(_on_scrap_changed)
		if EventBus.meat_coins_earned.is_connected(_on_coins_changed):
			EventBus.meat_coins_earned.disconnect(_on_coins_changed)


func refresh() -> void:
	_set_value("scrap", str(RunManager.scrap) if RunManager else "0")
	_set_value("coins", str(MetaProgression.meat_coins) if MetaProgression else "0")
	_set_value("kills", str(RunManager.kills_this_run) if RunManager else "0")
	var time_s: float = RunManager.get_run_stats().get("time_seconds", 0.0) if RunManager else 0.0
	_set_value("time", format_time(time_s))


## Kurzes rotes Aufblitzen des Scrap-Chips (Kauf ohne Guthaben).
func flash_scrap_insufficient() -> void:
	var chip: Control = _chips.get("scrap")
	if chip == null:
		return
	if _flash_tween and is_instance_valid(_flash_tween):
		_flash_tween.kill()
	chip.modulate = Color(1.0, 0.3, 0.3, 1.0)
	_flash_tween = create_tween()
	_flash_tween.tween_property(chip, "modulate", Color.WHITE, 0.35)


func _add_chip(row: HBoxContainer, key: String, title: String, col: Color) -> void:
	var chip := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = CHARCOAL
	s.set_corner_radius_all(3)
	s.content_margin_left = 12
	s.content_margin_right = 12
	s.content_margin_top = 4
	s.content_margin_bottom = 4
	chip.add_theme_stylebox_override("panel", s)
	row.add_child(chip)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 8)
	chip.add_child(hbox)

	var name_lbl := Label.new()
	name_lbl.text = title
	name_lbl.add_theme_font_override("font", JETBRAINS)
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.add_theme_color_override("font_color", col)
	hbox.add_child(name_lbl)

	var value_lbl := Label.new()
	value_lbl.text = "0"
	value_lbl.add_theme_font_override("font", JETBRAINS)
	value_lbl.add_theme_font_size_override("font_size", 16)
	value_lbl.add_theme_color_override("font_color", PAPER)
	hbox.add_child(value_lbl)

	_chips[key] = chip
	_values[key] = value_lbl


func _set_value(key: String, text: String) -> void:
	var lbl: Label = _values.get(key)
	if lbl:
		lbl.text = text


func _on_scrap_changed(_amount: int) -> void:
	_set_value("scrap", str(RunManager.scrap) if RunManager else "0")


func _on_coins_changed(_amount: int) -> void:
	_set_value("coins", str(MetaProgression.meat_coins) if MetaProgression else "0")
```

- [ ] **Step 5: Test laufen lassen → PASS**

```bash
godot --headless --import --path . > /dev/null 2>&1
godot --headless --path . res://tests/features/run_tests.tscn
```

Erwartet: `PASS <n> / FAIL 0` (6 neue format_time-Checks grün).

- [ ] **Step 6: Commit**

```bash
git add scripts/ui/run_stats_bar.gd tests/features/test_run_stats_bar.gd tests/features/run_tests.gd
git add scripts/ui/run_stats_bar.gd.uid 2>/dev/null || true
git commit -m "feat(shop): RunStatsBar — Scrap/Meatcoins/Kills/Zeit-Leiste

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 3: Controller-Umbau auf PUSS-Layout

**Files:**
- Modify: `scripts/ui/post_biome_selection_controller.gd` (komplett ersetzen)

Verhalten, das UNVERÄNDERT bleiben muss: `_build_pool()` (Dedup), Kauf-Bedingungen in `_buy_card` (Preis nach Rarity, `scrap_gained.emit(0)`-Ping), Weiter-Logik (nicht Gekaufte aus `applied_upgrade_ids` löschen, Waffe vergessen, `biome_drops.clear()`, Szene → `EVENT_ROOM_SCENE`).

Neu: Sidebar (Weiter+Confirm / Waffe vergessen als View-Toggle / Settings / Quit+Confirm+Payout), Pager statt Pool-Sektion, Stats-Bar statt Scrap-Label, kein fixer WEITER-Button mehr.

- [ ] **Step 1: Controller ersetzen** — kompletter neuer Inhalt von `scripts/ui/post_biome_selection_controller.gd`:

```gdscript
## PUSS — Power-Up Scrap-Shop am Biom-Ende. Spieler KAUFT gefundene Powerups
## mit RunManager.scrap (Preis nach Rarity); unbezahlte werden beim WEITER
## entfernt. Sidebar: Weiter (Confirm) / Waffe vergessen / Settings / Quit
## (Confirm + Meatcoin-Payout über RunRewardResolver, idempotent).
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
const C_QUIT     := Color("#ff4444")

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

	var weiter := _sidebar_btn("WEITER →", PAPER)
	weiter.pressed.connect(_on_weiter_clicked)
	vbox.add_child(weiter)
	weiter.grab_focus.call_deferred()

	_weapons_btn = _sidebar_btn("WAFFE VERGESSEN", PAPER)
	var weapon_count: int = RunManager.saved_weapon_ids.size() if RunManager else 0
	_weapons_btn.disabled = weapon_count < 2
	_weapons_btn.pressed.connect(_on_weapons_clicked)
	vbox.add_child(_weapons_btn)

	var settings := _sidebar_btn("SETTINGS", PAPER)
	settings.pressed.connect(_on_settings_clicked)
	vbox.add_child(settings)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var quit := _sidebar_btn("QUIT TO MAIN-MENU", C_QUIT)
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
	var text := "Weiter zum nächsten Biom?"
	if unbought > 0:
		text = "%d nicht gekaufte Power-Ups gehen verloren.\nWeiter zum nächsten Biom?" % unbought
	_confirm(text, "WEITER", _do_weiter)


func _on_weapons_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_show_view("shop" if (_weapon_view and _weapon_view.visible) else "weapons")


func _on_settings_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if OptionsMenu:
		OptionsMenu.open()


func _on_quit_clicked() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	_confirm("Run beenden und zum Hauptmenü?\nDeine bisher verdienten Meatcoins werden ausgezahlt.",
		"RUN BEENDEN", _do_quit)


func _confirm(text: String, ok_text: String, on_ok: Callable) -> void:
	var dlg := ConfirmationDialog.new()
	dlg.dialog_text = text
	dlg.ok_button_text = ok_text
	dlg.cancel_button_text = "ABBRECHEN"
	add_child(dlg)
	dlg.popup_centered()
	dlg.confirmed.connect(on_ok)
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
		for ud: UpgradeData in RunManager.biome_drops:
			if not _bought.has(ud.upgrade_id):
				RunManager.applied_upgrade_ids.erase(ud.upgrade_id)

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
# Quit: Run "erfolgreich" abbrechen — Meatcoins zum aktuellen Stand auszahlen.
# Gleicher Pfad wie victory_screen_controller; book_run_reward ist idempotent
# pro run_id, ein Doppel-Booking ist damit ausgeschlossen.
# ---------------------------------------------------------------------------
func _do_quit() -> void:
	if RunManager and MetaProgression:
		var stats: Dictionary = RunManager.get_run_stats()
		var breakdown := RunRewardResolver.resolve({
			"outcome": "victory",
			"is_final": false,
			"rooms": stats.get("rooms_cleared", 0),
			"kills": stats.get("kills", 0),
			"bosses": stats.get("bosses_killed", 0),
			"biomes": 0,
			"time_s": stats.get("time_seconds", 0.0),
			"streak": MetaProgression.boss_kill_streak,
			"arena_index": RunManager.arena_index,
		})
		MetaProgression.book_run_reward(breakdown, RunManager.run_id)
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

	vbox.add_child(_section_label("WAFFE VERGESSEN (OPTIONAL)"))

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

			var type_lbl := _lbl("WAFFE", 16, C_WEAPON)
			type_lbl.modulate.a = 0.55
			type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_vbox.add_child(type_lbl)

			var name_lbl := _lbl(weapon_name, 22, PAPER)
			name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			btn_vbox.add_child(name_lbl)

			btn.pressed.connect(_toggle_weapon.bind(weapon_id))
			_weapon_buttons[weapon_id] = btn
			flow.add_child(btn)

		var hint := _lbl("Klicken zum Markieren — nochmal klicken zum Abwählen.\nDie markierte Waffe wird beim WEITER vergessen.", 18, SMOKE)
		hint.modulate.a = 0.5
		vbox.add_child(hint)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	var back := Button.new()
	back.text = "← ZURÜCK ZUM SHOP"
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
	var path := "res://scenes/weapons/%s.tscn" % weapon_id
	if not ResourceLoader.exists(path):
		return weapon_id
	var scene := load(path) as PackedScene
	if not scene:
		return weapon_id
	var node := scene.instantiate()
	if not node:
		return weapon_id
	var wd: WeaponData = node.get("weapon_data")
	var result := wd.weapon_name if wd and not wd.weapon_name.is_empty() else weapon_id
	node.free()
	return result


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
```

- [ ] **Step 2: Verifizieren — Suiten + Compile**

```bash
godot --headless --import --path . > /dev/null 2>&1
godot --headless --path . res://tests/features/run_tests.tscn
```

Erwartet: `PASS <n> / FAIL 0` — insbesondere der Szenen-Smoke-Check aus Task 1 (lädt jetzt den NEUEN Controller). Import-Lauf ohne SCRIPT-ERROR-Zeilen zum Shop-Code.

- [ ] **Step 3: Commit**

```bash
git add scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(shop): PUSS-Layout — Sidebar, PowerupCard-Pager, Stats-Bar, Quit mit Payout

Co-Authored-By: Claude Fable 5 <noreply@anthropic.com>"
```

---

### Task 4: Integration & Verifikation

- [ ] **Step 1: Volle Test-Suite**

```bash
bash tests/run_all.sh
```

Erwartet: grün bis auf die 3 dokumentierten pre-existing main-Failures (biome-count, features-als-Szene, domain-map — siehe Memory `project_eventbus_domain_map_drift_test`). KEINE neuen Failures.

- [ ] **Step 2: Manueller Spielcheck** (Matthias oder via Editor-Run): Run starten, Biom abschließen, im PUSS prüfen:
  1. Karten zeigen Icon, Rarity-Rahmen, Titel, Preis; Kauf zieht Scrap ab (Stats-Bar live), Karte wird grün „GEKAUFT ✓".
  2. Kauf ohne Guthaben: SFX + roter Scrap-Chip-Flash, kein Abzug.
  3. >5 Powerups: ◀/▶ blättert, „SEITE x/y" stimmt, ◀ auf Seite 1 / ▶ auf letzter Seite disabled; Kaufzustand überlebt Blättern.
  4. WEITER → Confirm-Dialog (Anzahl nicht gekaufter Powerups im Text) → Event-Room; nur Gekaufte wirken in der nächsten Arena.
  5. WAFFE VERGESSEN (bei ≥2 Waffen): View-Wechsel, Markieren/Abwählen, ZURÜCK; markierte Waffe ist nach WEITER weg. Bei <2 Waffen: Eintrag disabled.
  6. SETTINGS öffnet das Options-Menü und lässt sich schließen.
  7. QUIT → Confirm → Hauptmenü; Meatcoin-Kontostand ist um `final_ncpfs` gestiegen (Unlock-Shop checken). Danach Victory eines neuen Runs: Auszahlung normal (kein Doppel-/Fehl-Booking).
- [ ] **Step 3: Bugs aus Step 2 fixen** (systematic-debugging, falls nötig), Suiten erneut grün.
- [ ] **Step 4: PMTool-Task schließen.**
- [ ] **Step 5: Abschluss** — `superpowers:finishing-a-development-branch` (Merge-/PR-Entscheidung mit Matthias).

---

## Risiken

- **CenterContainer + skalierte HBox**: `scale` geht nicht in die Layout-Größe ein — bei sehr schmalen Viewports kann die Kartenreihe optisch über die Ränder ragen (gleiches bekanntes Verhalten wie im Level-Up-Screen). Akzeptiert; Floor 0.45.
- **ConfirmationDialog-Optik**: native Godot-Dialoge sind nicht im MMC-Stil. Bewusst akzeptiert (Pause-Menü macht es genauso); Restyling wäre ein eigener Task.
- **`grab_focus` auf Sidebar-WEITER**: Gamepad-Navigation der Karten ist nicht Teil dieses Plans (war auch vorher nicht vorhanden).

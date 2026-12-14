# Post-Biome Selection Screen — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Nach jedem Biom-Ende (außer dem letzten) erscheint ein Screen auf dem der Spieler aus den neu gesammelten Powerups 1 Epic, 2 Rare, 3 Common und 1 Cursed/Unique zum Weiterführen in die nächste Arena auswählt. Nicht gewählte Drops werden aus `RunManager.applied_upgrade_ids` entfernt. Optionaler Waffen-Footer erlaubt das Vergessen einer Waffe.

**Architecture:** `RunManager` (Autoload) speichert `biome_drops: Array[UpgradeData]` — UpgradeData ist ein Resource, überlebt Scene-Wechsel. Victory Screen leitet nach `advance_arena()` zu `post_biome_selection.tscn` weiter. Dort wird die Auswahl getroffen, nicht-gewählte IDs werden aus `applied_upgrade_ids` gelöscht, dann geht es weiter zum Event Room. Das nächste `restore_upgrades()` baut CharacterStats sauber neu aus den verbleibenden IDs. Kein in-place Stat-Rollback nötig.

**Tech Stack:** Godot 4.4, GDScript, RunManager Autoload, UpgradeData Resource, WeaponData Resource

---

## File Map

| Aktion | Pfad | Zweck |
|---|---|---|
| Modify | `scripts/core/run_manager.gd` | biome_drops Array + Tracking in _on_upgrade_collected + Reset |
| Modify | `scripts/ui/victory_screen_controller.gd` | _on_continue_pressed: non-final → post_biome_selection.tscn |
| Create | `scripts/ui/post_biome_selection_controller.gd` | Screen-Logik: SlotType, Selektion, UI, Waffen-Footer, Transition |
| Create | `scenes/ui/post_biome_selection.tscn` | Minimal-Scene: Control + Script |
| Create | `tests/run_manager/test_biome_drops.gd` | Unit-Test: biome_drops Tracking-Logik |

---

## Task 1: RunManager — biome_drops Feld + Tracking

**Files:**
- Modify: `meat-machine-cycle/scripts/core/run_manager.gd:27` (Felder-Block)
- Modify: `meat-machine-cycle/scripts/core/run_manager.gd:147-153` (_reset_state)
- Modify: `meat-machine-cycle/scripts/core/run_manager.gd:344-349` (_on_upgrade_collected)

- [ ] **Step 1: biome_drops Feld hinzufügen**

In `run_manager.gd` nach Zeile 27 (`var applied_upgrade_ids: Array[StringName] = []`):

```gdscript
var biome_drops: Array[UpgradeData] = []
```

- [ ] **Step 2: biome_drops in _reset_state() leeren**

In `_reset_state()` nach `applied_upgrade_ids.clear()` (Zeile 150):

```gdscript
biome_drops.clear()
```

- [ ] **Step 3: biome_drops in _on_upgrade_collected() befüllen**

`_on_upgrade_collected()` (aktuell Zeile 344) so anpassen:

```gdscript
func _on_upgrade_collected(upgrade_data: Resource) -> void:
	if upgrade_data == null:
		return
	var uid: StringName = upgrade_data.get("upgrade_id") if upgrade_data.get("upgrade_id") else &""
	if uid != &"" and not applied_upgrade_ids.has(uid):
		applied_upgrade_ids.append(uid)
	if upgrade_data is UpgradeData:
		biome_drops.append(upgrade_data as UpgradeData)
```

- [ ] **Step 4: Godot-Editor öffnen, Szene laden, Errors/Warnings prüfen**

Keine Fehler erwartet.

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/core/run_manager.gd
git commit -m "feat(run-manager): track biome_drops per arena for post-biome selection"
```

---

## Task 2: Test — biome_drops Tracking

**Files:**
- Create: `meat-machine-cycle/tests/run_manager/test_biome_drops.gd`

- [ ] **Step 1: Testdatei schreiben**

```gdscript
## Tests für RunManager.biome_drops — prüft Tracking und Reset.
## Ohne Autoload-Kontext: RunManager wird direkt instanziiert.
extends RefCounted

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	# --- Setup: RunManager-Instanz direkt, kein Autoload ---
	var rm := Node.new()
	rm.set_script(load("res://scripts/core/run_manager.gd"))
	# _reset_state() über direkte Methode aufrufen
	rm.call("_reset_state")

	# --- Test 1: biome_drops leer nach Reset ---
	var drops: Array = rm.get("biome_drops")
	if drops != null and drops.is_empty():
		passed += 1
	else:
		failures.append("biome_drops not empty after _reset_state: %s" % str(drops))

	# --- Test 2: _on_upgrade_collected trägt UpgradeData ein ---
	var ud := UpgradeData.new()
	ud.upgrade_id = &"test_upgrade"
	ud.rarity = UpgradeData.Rarity.COMMON
	rm.call("_on_upgrade_collected", ud)
	var drops2: Array = rm.get("biome_drops")
	if drops2.size() == 1 and drops2[0] == ud:
		passed += 1
	else:
		failures.append("biome_drops should have 1 entry after collect, got: %d" % drops2.size())

	# --- Test 3: applied_upgrade_ids auch befüllt ---
	var ids: Array = rm.get("applied_upgrade_ids")
	if ids.has(&"test_upgrade"):
		passed += 1
	else:
		failures.append("applied_upgrade_ids missing test_upgrade: %s" % str(ids))

	# --- Test 4: Reset leert biome_drops ---
	rm.call("_reset_state")
	var drops3: Array = rm.get("biome_drops")
	if drops3.is_empty():
		passed += 1
	else:
		failures.append("biome_drops not cleared after second _reset_state")

	rm.free()
	return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 2: Test manuell ausführen**

Im Godot-Editor: GDScript-Konsole oder Debug-Szene. Erwartetes Ergebnis:
```
passed: 4, failed: 0
```

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/tests/run_manager/test_biome_drops.gd
git commit -m "test(run-manager): unit test for biome_drops tracking"
```

---

## Task 3: VictoryScreen Routing ändern

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/victory_screen_controller.gd:337-345` (_on_continue_pressed)

- [ ] **Step 1: _on_continue_pressed anpassen**

Aktueller Code (Zeile 337):
```gdscript
func _on_continue_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if _is_final:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	else:
		if RunManager: RunManager.advance_arena()
		get_tree().change_scene_to_file(
			RunManager.EVENT_ROOM_SCENE if RunManager else "res://scenes/rooms/event_room.tscn"
		)
```

Ersetzen durch:
```gdscript
func _on_continue_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)
	if _is_final:
		get_tree().change_scene_to_file("res://scenes/ui/main_menu.tscn")
	else:
		if RunManager: RunManager.advance_arena()
		get_tree().change_scene_to_file("res://scenes/ui/post_biome_selection.tscn")
```

- [ ] **Step 2: Prüfen im Editor (Warnungen, Parse-Fehler)**

Keine Fehler erwartet. Die Scene `post_biome_selection.tscn` existiert noch nicht — das führt zu einem Laufzeitfehler, wird in Task 5 behoben.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/victory_screen_controller.gd
git commit -m "feat(victory-screen): route non-final continue to post_biome_selection"
```

---

## Task 4: PostBiomeSelectionController — Skeleton + reine Logik

**Files:**
- Create: `meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd`

- [ ] **Step 1: Datei anlegen mit Konstanten, Enums und reiner Logik**

```gdscript
## Post-Biome Selection Screen — Spieler wählt aus Biom-Drops welche Powerups
## in die nächste Arena mitgenommen werden. Nicht gewählte werden aus
## RunManager.applied_upgrade_ids entfernt.
class_name PostBiomeSelectionController
extends Control

# --- Fonts & Colors (gleiche Quellen wie victory_screen_controller.gd) ---
const FONT_BOLD := preload("res://assets/fonts/genos_bold.ttf")
const JETBRAINS := preload("res://assets/fonts/jetbrainsmono_regular.woff2")
const ORBITRON  := preload("res://assets/fonts/orbitron_bold.woff2")

const VOID      := Color("#050508")
const CHARCOAL  := Color("#111118")
const AMBER     := Color("#FF8C00")
const AMBER_GLOW := Color("#FFB347")
const SMOKE     := Color("#666677")
const PAPER     := Color("#E8E8D8")
const C_COMMON  := Color("#888888")
const C_RARE    := Color("#4a7aff")
const C_EPIC    := Color("#b44fff")
const C_SPECIAL := Color("#ff4444")
const C_WEAPON  := Color("#ffaa44")

# --- Slot-System ---
enum SlotType { COMMON, RARE, EPIC, SPECIAL }
const SLOT_CAPACITY: Dictionary = {
	SlotType.COMMON: 3,
	SlotType.RARE: 2,
	SlotType.EPIC: 1,
	SlotType.SPECIAL: 1,
}

# --- State ---
var _pool: Array[UpgradeData] = []          # deduplizierte Biom-Drops (je ID einmal)
var _selection: Dictionary = {}             # SlotType → Array[UpgradeData]
var _weapon_to_forget: String = ""
var _card_buttons: Dictionary = {}          # upgrade_id:StringName → Button
var _slot_labels: Dictionary = {}           # "SlotType_index" → Label
var _weapon_buttons: Dictionary = {}        # weapon_id:String → Button


# ---------------------------------------------------------------------------
# Rarity → SlotType Mapping (pure Logik, unit-testbar)
# ---------------------------------------------------------------------------
static func get_slot_type(rarity: UpgradeData.Rarity) -> SlotType:
	match rarity:
		UpgradeData.Rarity.COMMON, UpgradeData.Rarity.UNCOMMON:
			return SlotType.COMMON
		UpgradeData.Rarity.RARE:
			return SlotType.RARE
		UpgradeData.Rarity.EPIC, UpgradeData.Rarity.LEGENDARY:
			return SlotType.EPIC
		_:
			return SlotType.SPECIAL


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


# ---------------------------------------------------------------------------
# Prüft ob für einen SlotType noch Kapazität frei ist
# ---------------------------------------------------------------------------
func _has_slot_capacity(slot_type: SlotType) -> bool:
	var current: Array = _selection.get(slot_type, [])
	return current.size() < SLOT_CAPACITY.get(slot_type, 0)


# ---------------------------------------------------------------------------
# Karte auswählen/abwählen
# ---------------------------------------------------------------------------
func _toggle_card(ud: UpgradeData) -> void:
	var st := get_slot_type(ud.rarity)
	var arr: Array = _selection.get(st, [])
	if arr.has(ud):
		arr.erase(ud)
	elif _has_slot_capacity(st):
		arr.append(ud)
	_selection[st] = arr
	_refresh_cards()
	_refresh_slot_labels()


# ---------------------------------------------------------------------------
# Waffe zum Vergessen markieren / abwählen
# ---------------------------------------------------------------------------
func _toggle_weapon(weapon_id: String) -> void:
	if _weapon_to_forget == weapon_id:
		_weapon_to_forget = ""
	else:
		_weapon_to_forget = weapon_id
	_refresh_weapon_buttons()


# ---------------------------------------------------------------------------
# Alle Karten-Buttons optisch aktualisieren (gewählt = gedimmt)
# ---------------------------------------------------------------------------
func _refresh_cards() -> void:
	var selected_ids: Array[StringName] = []
	for st_key in _selection:
		for ud: UpgradeData in _selection[st_key]:
			selected_ids.append(ud.upgrade_id)
	for uid in _card_buttons:
		var btn: Button = _card_buttons[uid]
		if not is_instance_valid(btn):
			continue
		btn.modulate.a = 0.28 if selected_ids.has(uid) else 1.0


# ---------------------------------------------------------------------------
# Slot-Labels aktualisieren
# ---------------------------------------------------------------------------
func _refresh_slot_labels() -> void:
	for st in SlotType.values():
		var arr: Array = _selection.get(st, [])
		var cap: int = SLOT_CAPACITY.get(st, 0)
		for i in cap:
			var key := "%d_%d" % [st, i]
			var lbl: Label = _slot_labels.get(key)
			if not is_instance_valid(lbl):
				continue
			if i < arr.size():
				lbl.text = arr[i].upgrade_name
				lbl.modulate.a = 1.0
			else:
				lbl.text = "— leer —"
				lbl.modulate.a = 0.35


# ---------------------------------------------------------------------------
# Waffen-Buttons optisch aktualisieren
# ---------------------------------------------------------------------------
func _refresh_weapon_buttons() -> void:
	for wid in _weapon_buttons:
		var btn: Button = _weapon_buttons[wid]
		if not is_instance_valid(btn):
			continue
		if wid == _weapon_to_forget:
			btn.modulate = Color(1.0, 0.3, 0.3)
		else:
			btn.modulate = Color.WHITE
```

- [ ] **Step 2: Parse-Fehler im Editor prüfen**

Script in Godot öffnen. Erwartet: keine Fehler.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(post-biome): controller skeleton — slot logic, pool dedup, toggle handlers"
```

---

## Task 5: PostBiomeSelectionController — _ready + UI-Aufbau

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd` (append)

- [ ] **Step 1: _ready() und _build_ui() hinzufügen**

Am Ende der Datei anfügen:

```gdscript
# ---------------------------------------------------------------------------
# _ready: Daten laden, State initialisieren, UI aufbauen
# ---------------------------------------------------------------------------
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for st in SlotType.values():
		_selection[st] = []
	_build_pool()
	_build_ui()


func _build_ui() -> void:
	# Hintergrund
	var bg := ColorRect.new()
	bg.color = VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# Top Bar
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

	var tb_right := _lbl("MITNAHME INS NÄCHSTE LEVEL", 11, SMOKE)
	tb_right.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tb_right.offset_right = -24
	tb_right.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tb_right.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	top_bar.add_child(tb_right)

	# Scroll-Bereich
	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.offset_top = 64
	scroll.offset_bottom = -56
	scroll.offset_left = 40
	scroll.offset_right = -40
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)

	var content := VBoxContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_theme_constant_override("separation", 16)
	scroll.add_child(content)

	_build_slots_section(content)
	_add_separator(content)
	_build_pool_section(content)

	# Waffen-Footer nur wenn >=2 Waffen vorhanden
	if RunManager and RunManager.saved_weapon_ids.size() >= 2:
		_add_separator(content)
		_build_weapon_section(content)

	# Weiter-Button (unten fixiert)
	var btn_bar := Panel.new()
	btn_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	btn_bar.offset_top = -52.0
	var bb_s := StyleBoxFlat.new()
	bb_s.bg_color = Color(VOID.r, VOID.g, VOID.b, 0.92)
	bb_s.border_color = AMBER
	bb_s.border_width_top = 2
	bb_s.set_corner_radius_all(0)
	btn_bar.add_theme_stylebox_override("panel", bb_s)
	add_child(btn_bar)

	var weiter_btn := Button.new()
	weiter_btn.text = "WEITER →"
	weiter_btn.add_theme_font_override("font", FONT_BOLD)
	weiter_btn.add_theme_font_size_override("font_size", 18)
	weiter_btn.custom_minimum_size = Vector2(240, 40)
	weiter_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	weiter_btn.offset_right = -24
	var ws := StyleBoxFlat.new()
	ws.bg_color = AMBER
	ws.set_corner_radius_all(0)
	ws.content_margin_left = 24
	ws.content_margin_right = 24
	ws.content_margin_top = 8
	ws.content_margin_bottom = 8
	weiter_btn.add_theme_stylebox_override("normal", ws)
	var wsh := ws.duplicate() as StyleBoxFlat
	wsh.bg_color = AMBER_GLOW
	weiter_btn.add_theme_stylebox_override("hover", wsh)
	weiter_btn.add_theme_color_override("font_color", VOID)
	weiter_btn.add_theme_color_override("font_hover_color", VOID)
	weiter_btn.pressed.connect(_on_weiter_pressed)
	btn_bar.add_child(weiter_btn)
	weiter_btn.grab_focus.call_deferred()
```

- [ ] **Step 2: _build_slots_section hinzufügen**

```gdscript
func _build_slots_section(parent: VBoxContainer) -> void:
	parent.add_child(_section_label("GESICHERTE SLOTS"))

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 6)
	parent.add_child(flow)

	# Alle SlotTypes in fester Reihenfolge rendern (nur wenn Pool den Typ enthält)
	var present_types := _get_present_slot_types()
	for st in [SlotType.EPIC, SlotType.RARE, SlotType.COMMON, SlotType.SPECIAL]:
		if not present_types.has(st):
			continue
		var cap: int = SLOT_CAPACITY[st]
		for i in cap:
			var panel := Panel.new()
			panel.custom_minimum_size = Vector2(110, 44)
			var ps := StyleBoxFlat.new()
			ps.bg_color = Color(0.08, 0.08, 0.08, 1.0)
			ps.border_color = _slot_color(st)
			ps.set_border_width_all(1)
			ps.set_corner_radius_all(3)
			ps.content_margin_left = 8
			ps.content_margin_right = 8
			ps.content_margin_top = 4
			ps.content_margin_bottom = 4
			panel.add_theme_stylebox_override("panel", ps)

			var vbox := VBoxContainer.new()
			panel.add_child(vbox)

			var lbl_type := _lbl(_slot_type_name(st), 8, _slot_color(st))
			lbl_type.modulate.a = 0.6
			vbox.add_child(lbl_type)

			var lbl_val := _lbl("— leer —", 10, PAPER)
			lbl_val.modulate.a = 0.35
			vbox.add_child(lbl_val)
			_slot_labels["%d_%d" % [st, i]] = lbl_val

			flow.add_child(panel)


func _get_present_slot_types() -> Array[SlotType]:
	var types: Array[SlotType] = []
	for ud: UpgradeData in _pool:
		var st := get_slot_type(ud.rarity)
		if not types.has(st):
			types.append(st)
	return types
```

- [ ] **Step 3: Hilfsmethoden hinzufügen**

```gdscript
func _slot_color(st: SlotType) -> Color:
	match st:
		SlotType.EPIC:    return C_EPIC
		SlotType.RARE:    return C_RARE
		SlotType.COMMON:  return C_COMMON
		_:                return C_SPECIAL


func _slot_type_name(st: SlotType) -> String:
	match st:
		SlotType.EPIC:    return "EPIC ×1"
		SlotType.RARE:    return "RARE ×2"
		SlotType.COMMON:  return "COMMON ×3"
		_:                return "CURSED/UNIQUE ×1"


func _section_label(text: String) -> Label:
	var lbl := _lbl(text, 9, Color(0.35, 0.35, 0.35, 1.0))
	lbl.add_theme_font_override("font", FONT_BOLD)
	return lbl


func _add_separator(parent: VBoxContainer) -> void:
	var sep := ColorRect.new()
	sep.color = Color(1.0, 1.0, 1.0, 0.06)
	sep.custom_minimum_size = Vector2(0, 1)
	parent.add_child(sep)


func _lbl(text: String, font_size: int, col: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", JETBRAINS)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", col)
	return l
```

- [ ] **Step 4: Parse-Fehler im Editor prüfen**

- [ ] **Step 5: Commit**

```bash
git add meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(post-biome): _ready, UI scaffold, slot section"
```

---

## Task 6: PostBiomeSelectionController — Pool-Karten

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd` (append)

- [ ] **Step 1: _build_pool_section hinzufügen**

```gdscript
func _build_pool_section(parent: VBoxContainer) -> void:
	parent.add_child(_section_label("POOL — DIESES BIOMS"))

	if _pool.is_empty():
		parent.add_child(_lbl("Keine Powerups gefunden.", 11, SMOKE))
		return

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)

	for ud: UpgradeData in _pool:
		var rarity_col := _rarity_color(ud.rarity)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(120, 72)
		btn.focus_mode = Control.FOCUS_NONE

		var normal_s := StyleBoxFlat.new()
		normal_s.bg_color = Color(0.07, 0.07, 0.07, 1.0)
		normal_s.border_color = rarity_col
		normal_s.set_border_width_all(1)
		normal_s.set_corner_radius_all(3)
		normal_s.content_margin_left = 8
		normal_s.content_margin_right = 8
		normal_s.content_margin_top = 6
		normal_s.content_margin_bottom = 6
		btn.add_theme_stylebox_override("normal", normal_s)

		var hover_s := normal_s.duplicate() as StyleBoxFlat
		hover_s.bg_color = Color(0.12, 0.12, 0.12, 1.0)
		hover_s.border_color = rarity_col.lightened(0.3)
		btn.add_theme_stylebox_override("hover", hover_s)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vbox)

		var r_lbl := _lbl(_rarity_name(ud.rarity).to_upper(), 8, rarity_col)
		r_lbl.modulate.a = 0.75
		r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(r_lbl)

		var n_lbl := _lbl(ud.upgrade_name, 11, PAPER)
		n_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		n_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(n_lbl)

		var st := get_slot_type(ud.rarity)
		var d_lbl := _lbl(_slot_type_name(st), 8, rarity_col)
		d_lbl.modulate.a = 0.45
		d_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(d_lbl)

		btn.pressed.connect(_toggle_card.bind(ud))
		_card_buttons[ud.upgrade_id] = btn
		flow.add_child(btn)


func _rarity_color(rarity: UpgradeData.Rarity) -> Color:
	match rarity:
		UpgradeData.Rarity.EPIC, UpgradeData.Rarity.LEGENDARY: return C_EPIC
		UpgradeData.Rarity.RARE:                                return C_RARE
		UpgradeData.Rarity.CURSED, UpgradeData.Rarity.UNIQUE:  return C_SPECIAL
		_:                                                       return C_COMMON


func _rarity_name(rarity: UpgradeData.Rarity) -> String:
	match rarity:
		UpgradeData.Rarity.COMMON:    return "Common"
		UpgradeData.Rarity.UNCOMMON:  return "Uncommon"
		UpgradeData.Rarity.RARE:      return "Rare"
		UpgradeData.Rarity.EPIC:      return "Epic"
		UpgradeData.Rarity.LEGENDARY: return "Legendary"
		UpgradeData.Rarity.CURSED:    return "Cursed"
		UpgradeData.Rarity.UNIQUE:    return "Unique"
		_:                            return "Unknown"
```

- [ ] **Step 2: Parse-Fehler im Editor prüfen**

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(post-biome): pool card grid mit Klick-Handler"
```

---

## Task 7: PostBiomeSelectionController — Waffen-Footer

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd` (append)

- [ ] **Step 1: _build_weapon_section hinzufügen**

```gdscript
func _build_weapon_section(parent: VBoxContainer) -> void:
	parent.add_child(_section_label("WAFFE VERGESSEN (OPTIONAL)"))

	var flow := HFlowContainer.new()
	flow.add_theme_constant_override("h_separation", 8)
	flow.add_theme_constant_override("v_separation", 8)
	parent.add_child(flow)

	for weapon_id: String in RunManager.saved_weapon_ids:
		var weapon_name := _get_weapon_name(weapon_id)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(130, 52)
		btn.focus_mode = Control.FOCUS_NONE

		var normal_s := StyleBoxFlat.new()
		normal_s.bg_color = Color(0.07, 0.05, 0.0, 1.0)
		normal_s.border_color = C_WEAPON
		normal_s.set_border_width_all(1)
		normal_s.set_corner_radius_all(3)
		normal_s.content_margin_left = 8
		normal_s.content_margin_right = 8
		normal_s.content_margin_top = 6
		normal_s.content_margin_bottom = 6
		btn.add_theme_stylebox_override("normal", normal_s)

		var hover_s := normal_s.duplicate() as StyleBoxFlat
		hover_s.bg_color = Color(0.12, 0.08, 0.0, 1.0)
		btn.add_theme_stylebox_override("hover", hover_s)

		var vbox := VBoxContainer.new()
		vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(vbox)

		var type_lbl := _lbl("WAFFE", 8, C_WEAPON)
		type_lbl.modulate.a = 0.55
		type_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(type_lbl)

		var name_lbl := _lbl(weapon_name, 11, PAPER)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vbox.add_child(name_lbl)

		btn.pressed.connect(_toggle_weapon.bind(weapon_id))
		_weapon_buttons[weapon_id] = btn
		flow.add_child(btn)

	var hint := _lbl("Klicken zum Markieren — nochmal klicken zum Abwählen", 9, SMOKE)
	hint.modulate.a = 0.5
	parent.add_child(hint)


func _get_weapon_name(weapon_id: String) -> String:
	var path := "res://scenes/weapons/%s.tscn" % weapon_id
	if not ResourceLoader.exists(path):
		return weapon_id
	var scene := load(path) as PackedScene
	if not scene:
		return weapon_id
	var node := scene.instantiate()
	var wd: WeaponData = node.get("weapon_data") if node else null
	var result := wd.weapon_name if wd and not wd.weapon_name.is_empty() else weapon_id
	node.free()
	return result
```

- [ ] **Step 2: Parse-Fehler prüfen**

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(post-biome): weapon footer mit toggle-Logik"
```

---

## Task 8: PostBiomeSelectionController — Finalisierung + Transition

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd` (append)

- [ ] **Step 1: _on_weiter_pressed hinzufügen**

```gdscript
func _on_weiter_pressed() -> void:
	if SFX: SFX.play("menu_select", -5.0)

	if RunManager:
		# Ermittle IDs die aus biome_drops NICHT ausgewählt wurden
		var kept_ids: Array[StringName] = []
		for st_key in _selection:
			for ud: UpgradeData in _selection[st_key]:
				kept_ids.append(ud.upgrade_id)

		# Entferne alle biome_drop-IDs die nicht in kept_ids sind aus applied_upgrade_ids
		for ud: UpgradeData in RunManager.biome_drops:
			if not kept_ids.has(ud.upgrade_id):
				RunManager.applied_upgrade_ids.erase(ud.upgrade_id)

		# Waffe vergessen
		if not _weapon_to_forget.is_empty():
			RunManager.saved_weapon_ids.erase(_weapon_to_forget)

		# biome_drops zurücksetzen (gehört zum nächsten Biom neu befüllt)
		RunManager.biome_drops.clear()

	get_tree().change_scene_to_file(
		RunManager.EVENT_ROOM_SCENE if RunManager else "res://scenes/rooms/event_room.tscn"
	)
```

- [ ] **Step 2: Parse-Fehler prüfen**

Kein Fehler erwartet.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/post_biome_selection_controller.gd
git commit -m "feat(post-biome): finalisierung — applied_upgrade_ids bereinigen, Transition zum Event Room"
```

---

## Task 9: Scene-Datei erstellen

**Files:**
- Create: `meat-machine-cycle/scenes/ui/post_biome_selection.tscn`

- [ ] **Step 1: .tscn Datei anlegen**

```
[gd_scene load_steps=2 format=3 uid="uid://post_biome_selection_01"]

[ext_resource type="Script" path="res://scripts/ui/post_biome_selection_controller.gd" id="1_script"]

[node name="PostBiomeSelection" type="Control"]
layout_mode = 3
anchors_preset = 15
anchor_right = 1.0
anchor_bottom = 1.0
grow_horizontal = 2
grow_vertical = 2
script = ExtResource("1_script")
```

- [ ] **Step 2: Godot öffnet und validiert die Scene**

Im Editor: Scene öffnen. Es darf kein Fehler im Output erscheinen.

- [ ] **Step 3: Commit**

```bash
git add meat-machine-cycle/scenes/ui/post_biome_selection.tscn
git commit -m "feat(post-biome): scene file post_biome_selection.tscn"
```

---

## Task 10: Manueller Smoke-Test

- [ ] **Step 1: Spiel starten, einen Run beginnen**

Charakter wählen, erstes Biom spielen (mindestens 1 Upgrade aufheben).

- [ ] **Step 2: Biom abschließen**

Prüfen: Victory Screen erscheint nach 2s Delay.

- [ ] **Step 3: "Weiter" auf Victory Screen drücken**

Erwartetes Verhalten:
- Post-Biome-Selection-Screen erscheint
- Slot-Leiste zeigt Slots für die Rarity-Typen der gesammelten Drops
- Pool zeigt Karten für die gesammelten Drops (korrekte Rarity-Farben)
- Waffen-Footer erscheint wenn ≥2 Waffen vorhanden

- [ ] **Step 4: Karten anklicken und Slots füllen**

Erwartetes Verhalten:
- Karte wird optisch gedimmt (modulate.a = 0.28)
- Entsprechender Slot zeigt den Upgrade-Namen
- Klick auf dimmed Karte: Auswahl wird rückgängig gemacht

- [ ] **Step 5: Waffe markieren (falls Footer sichtbar)**

Erwartetes Verhalten:
- Waffen-Button wird rot gefärbt
- Nochmals klicken: Farbe zurück

- [ ] **Step 6: "Weiter" drücken**

Erwartetes Verhalten:
- Event Room oder nächste Arena lädt
- Nicht-gewählte Biom-Drops sind in der nächsten Arena nicht aktiv
- Vergessene Waffe ist weg

- [ ] **Step 7: Letztes Biom abschließen**

Erwartetes Verhalten:
- Post-Biome-Selection-Screen erscheint **nicht**
- Victory Screen leitet direkt zu Main Menu

---

## Bekannte Einschränkungen

- **Stacking über Biome hinweg**: `RunManager.applied_upgrade_ids` ist dedupliziert (je ID ein Eintrag, auch bei multiplen Stacks). Das ist eine Einschränkung des bestehenden Systems. Wählt der Spieler einen Drop ab, verliert er alle Stacks dieser ID — auch solche aus früheren Biomen. Gilt nur für Upgrades die in einem späteren Biom nochmal gefunden werden.
- **Synergy-Tier Neuberechnung**: Da `restore_upgrades()` die Synergien fresh berechnet (basierend auf `applied_upgrade_ids`), wird ein Synergy-Tier das durch das Entfernen eines Drops unterschritten wird im nächsten Biom korrekt nicht angewendet. Das Stat-Delta wird durch den frischen Aufbau automatisch korrekt.

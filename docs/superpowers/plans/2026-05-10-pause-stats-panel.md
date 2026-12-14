# Pause Menu — Character Stat Grid Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the single-line StatsLabel in the pause menu with a full 10-stat character overview (2-column grid) plus 10 PNG-style SVG stat icons.

**Architecture:** SVG icons are saved to `assets/ui/stat_icons/` and imported by Godot 4. The GridContainer is built once in `_ready()` (via `_build_char_stats_grid()`); stat values are updated on each pause via `_update_char_stats()`. No new autoloads or scenes — everything lives in `pause_menu_controller.gd`.

**Tech Stack:** GDScript, Godot 4 SVG import, CharacterStats, HealthComponent

---

## File Map

| File | Action |
|---|---|
| `assets/ui/stat_icons/stat_hp.svg` | CREATE — heart icon |
| `assets/ui/stat_icons/stat_armor.svg` | CREATE — shield icon |
| `assets/ui/stat_icons/stat_dodge.svg` | CREATE — dash arrow icon |
| `assets/ui/stat_icons/stat_dmg.svg` | CREATE — lightning bolt icon |
| `assets/ui/stat_icons/stat_crit.svg` | CREATE — 4-pointed star icon |
| `assets/ui/stat_icons/stat_critdmg.svg` | CREATE — star + × icon |
| `assets/ui/stat_icons/stat_multishot.svg` | CREATE — 3 arrows icon |
| `assets/ui/stat_icons/stat_split.svg` | CREATE — Y-fork icon |
| `assets/ui/stat_icons/stat_pierce.svg` | CREATE — arrow-through-circle icon |
| `assets/ui/stat_icons/stat_atkspeed.svg` | CREATE — clock icon |
| `scripts/ui/pause_menu_controller.gd` | MODIFY — grid build + stat update logic |

---

## Task 1: Create SVG stat icons

**Files:**
- Create: `meat-machine-cycle/assets/ui/stat_icons/` (10 SVG files)

All icons: 16×16 viewBox, cyan `#00D9FF` on transparent background.

- [ ] **Step 1: Create the `stat_icons` directory and write all 10 SVG files**

```bash
mkdir -p /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/ui/stat_icons
```

Write `stat_hp.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M8 14 C8 14 1.5 9.5 1.5 5.5 C1.5 3 3.5 1.5 5.5 2.5 C6.5 3 8 4.5 8 4.5 C8 4.5 9.5 3 10.5 2.5 C12.5 1.5 14.5 3 14.5 5.5 C14.5 9.5 8 14 8 14 Z" fill="#00D9FF"/>
</svg>
```

Write `stat_armor.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M8 1.5 L14 4.5 L14 9 C14 12.5 11 14.5 8 15.5 C5 14.5 2 12.5 2 9 L2 4.5 Z" fill="none" stroke="#00D9FF" stroke-width="1.5" stroke-linejoin="round"/>
</svg>
```

Write `stat_dodge.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M1 8 L10 8 M7 5 L10 8 L7 11" stroke="#00D9FF" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <line x1="13" y1="3.5" x2="13" y2="12.5" stroke="#00D9FF" stroke-width="2" stroke-linecap="round" stroke-dasharray="2.5 2"/>
</svg>
```

Write `stat_dmg.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <polygon points="10,1 5,9 9,9 6,15 11,7 7,7" fill="#00D9FF"/>
</svg>
```

Write `stat_crit.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M8 1 L9.5 6.5 L15 8 L9.5 9.5 L8 15 L6.5 9.5 L1 8 L6.5 6.5 Z" fill="#00D9FF"/>
</svg>
```

Write `stat_critdmg.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M7 0.5 L8 5 L12.5 6 L8 7 L7 11.5 L6 7 L1.5 6 L6 5 Z" fill="#00D9FF"/>
  <path d="M11 11 L15 15 M15 11 L11 15" stroke="#00D9FF" stroke-width="2" stroke-linecap="round"/>
</svg>
```

Write `stat_multishot.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <g stroke="#00D9FF" stroke-width="1.5" fill="none" stroke-linecap="round" stroke-linejoin="round">
    <path d="M1 4 L13 4 L11 2 M13 4 L11 6"/>
    <path d="M1 8 L14 8 L12 6 M14 8 L12 10"/>
    <path d="M1 12 L13 12 L11 10 M13 12 L11 14"/>
  </g>
</svg>
```

Write `stat_split.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <path d="M8 1.5 L8 8 M8 8 L3 14 M8 8 L13 14" stroke="#00D9FF" stroke-width="2" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
```

Write `stat_pierce.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <circle cx="8" cy="8" r="4.5" fill="none" stroke="#00D9FF" stroke-width="1.5"/>
  <path d="M1 8 L15 8 M12 5.5 L15 8 L12 10.5" stroke="#00D9FF" stroke-width="1.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
</svg>
```

Write `stat_atkspeed.svg`:
```xml
<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16">
  <circle cx="8" cy="9" r="5.5" fill="none" stroke="#00D9FF" stroke-width="1.5"/>
  <path d="M8 5.5 L8 9 L11 9" stroke="#00D9FF" stroke-width="1.5" fill="none" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="M11 1.5 L13 4" stroke="#00D9FF" stroke-width="1.5" stroke-linecap="round"/>
  <path d="M5 1.5 L3 4" stroke="#00D9FF" stroke-width="1.5" stroke-linecap="round"/>
</svg>
```

- [ ] **Step 2: Verify all 10 files exist**

```bash
ls /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/ui/stat_icons/
```

Expected output: 10 `.svg` files listed.

- [ ] **Step 3: Commit**

```bash
git -C /home/itiger013/Dokumente/Github/MMC add meat-machine-cycle/assets/ui/stat_icons/
git -C /home/itiger013/Dokumente/Github/MMC commit -m "feat(assets): 10 SVG stat icons fuer Pause-Menu-Grid"
```

---

## Task 2: Build the CharStatsGrid in pause_menu_controller.gd

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/pause_menu_controller.gd`

Add the grid scaffold: constants, member variables, `_build_char_stats_grid()`, `_build_stat_row()`, and hook into `_ready()`.

- [ ] **Step 1: Add constants and member variables after the existing `extends Control` line**

In `pause_menu_controller.gd`, insert after line 5 (`extends Control`):

```gdscript
const _FONT_GENOS := preload("res://assets/fonts/genos_regular.ttf")

const _STAT_ROWS: Array = [
	["stat_hp",        "HP"],
	["stat_armor",     "RÜSTUNG"],
	["stat_dodge",     "DODGE"],
	["stat_dmg",       "DMG"],
	["stat_crit",      "CRIT"],
	["stat_critdmg",   "CRIT DMG"],
	["stat_multishot", "MULTISHOT"],
	["stat_split",     "SPLIT"],
	["stat_pierce",    "DURCHDRING"],
	["stat_atkspeed",  "ATK SPEED"],
]

var _char_stats_grid: GridContainer = null
var _stat_value_labels: Dictionary = {}
```

- [ ] **Step 2: Add `_build_char_stats_grid()` and `_build_stat_row()` methods**

Add these two functions before `_on_pause_toggled`:

```gdscript
func _build_char_stats_grid() -> void:
	var vbox := get_node_or_null("Modal/VBox") as VBoxContainer
	if not vbox:
		return

	var modal := get_node_or_null("Modal") as PanelContainer
	if modal:
		modal.offset_top    = -340.0
		modal.offset_bottom =  340.0

	var sep := HSeparator.new()
	sep.modulate = Color(0.055, 0.91, 0.957, 0.15)

	var grid := GridContainer.new()
	grid.name = "CharStatsGrid"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 16)
	grid.add_theme_constant_override("v_separation", 5)

	var stats_label := vbox.get_node_or_null("StatsLabel")
	var insert_idx: int = stats_label.get_index() + 1 if stats_label else vbox.get_child_count()
	vbox.add_child(sep)
	vbox.move_child(sep, insert_idx)
	vbox.add_child(grid)
	vbox.move_child(grid, insert_idx + 1)

	_char_stats_grid = grid
	_stat_value_labels.clear()
	for row in _STAT_ROWS:
		_build_stat_row(grid, row[0], row[1])


func _build_stat_row(grid: GridContainer, icon_id: String, lbl_text: String) -> void:
	var left := HBoxContainer.new()
	left.add_theme_constant_override("separation", 6)

	var icon_path := "res://assets/ui/stat_icons/%s.svg" % icon_id
	if ResourceLoader.exists(icon_path):
		var tex := load(icon_path) as Texture2D
		if tex:
			var tr := TextureRect.new()
			tr.texture = tex
			tr.custom_minimum_size = Vector2(14, 14)
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			left.add_child(tr)

	var name_lbl := Label.new()
	name_lbl.text = lbl_text
	name_lbl.add_theme_font_override("font", _FONT_GENOS)
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(0.435, 0.545, 0.584, 1.0))
	name_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left.add_child(name_lbl)
	grid.add_child(left)

	var val_lbl := Label.new()
	val_lbl.text = "—"
	val_lbl.add_theme_font_override("font", _FONT_GENOS)
	val_lbl.add_theme_font_size_override("font_size", 14)
	val_lbl.add_theme_color_override("font_color", Color(0.055, 0.91, 0.957, 1.0))
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	grid.add_child(val_lbl)

	_stat_value_labels[icon_id] = val_lbl
```

- [ ] **Step 3: Call `_build_char_stats_grid()` at the end of `_ready()`**

In the existing `_ready()` function, add as the last line:
```gdscript
	_build_char_stats_grid()
```

The full `_ready()` becomes:
```gdscript
func _ready() -> void:
	visible = false
	process_mode = Node.PROCESS_MODE_ALWAYS
	if EventBus:
		EventBus.pause_toggled.connect(_on_pause_toggled)
	if Loc:
		Loc.language_changed.connect(_on_language_changed)
	_refresh_loc()
	_style_resume_button()
	_style_quit_buttons()
	_build_char_stats_grid()
```

- [ ] **Step 4: Verify the script has no parse errors**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle && grep -n "_build_char_stats_grid\|_char_stats_grid\|_stat_value_labels\|_STAT_ROWS\|_FONT_GENOS" scripts/ui/pause_menu_controller.gd
```

Expected: Lines showing each of these identifiers defined and used.

- [ ] **Step 5: Commit**

```bash
git -C /home/itiger013/Dokumente/Github/MMC add meat-machine-cycle/scripts/ui/pause_menu_controller.gd
git -C /home/itiger013/Dokumente/Github/MMC commit -m "feat(ui): CharStatsGrid-Scaffold im Pause-Menu (_ready, _build)"
```

---

## Task 3: Implement _update_char_stats() and connect to pause event

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/pause_menu_controller.gd`

Add stat-reading logic and wire it into `_on_pause_toggled`.

- [ ] **Step 1: Add `_update_char_stats()` and helper functions**

Add these functions before `_on_resume_pressed`:

```gdscript
func _update_char_stats() -> void:
	if _stat_value_labels.is_empty():
		return

	var player: Node = get_tree().get_first_node_in_group("player")
	var stats: CharacterStats = null
	var hp_current := 0.0
	var hp_max     := 0.0

	if player:
		stats = player.get("stats") as CharacterStats
		var hc := player.get_node_or_null("HealthComponent")
		if hc:
			hp_current = hc.current_hp
			hp_max     = hc.max_hp

	_set_stat("stat_hp",        _fmt_hp(hp_current, hp_max))
	_set_stat("stat_armor",     "%d" % int(stats.get_effective_armor()) if stats else "—")
	_set_stat("stat_dodge",     _fmt_pct(stats.dodge_chance) if stats else "—")
	_set_stat("stat_dmg",       "%.1f" % stats.get_effective_damage() if stats else "—")
	_set_stat("stat_crit",      _fmt_pct(stats.get_effective_crit_chance()) if stats else "—")
	_set_stat("stat_critdmg",   "%.1f ×" % stats.crit_multiplier if stats else "—")
	_set_stat("stat_multishot", "%d" % stats.projectile_count if stats else "—")
	_set_stat("stat_split",     "%d" % stats.projectile_split if stats else "—")
	_set_stat("stat_pierce",    "%d" % stats.projectile_pierce if stats else "—")
	_set_stat("stat_atkspeed",  _fmt_atkspd(stats))


func _set_stat(id: String, value: String) -> void:
	if _stat_value_labels.has(id):
		(_stat_value_labels[id] as Label).text = value


func _fmt_hp(current: float, max_val: float) -> String:
	if max_val <= 0.0:
		return "—"
	return "%d / %d" % [int(current), int(max_val)]


func _fmt_pct(value: float) -> String:
	return "%d %%" % int(value * 100.0)


func _fmt_atkspd(stats: CharacterStats) -> String:
	if not stats:
		return "—"
	var bonus := int((stats.get_effective_attack_speed() - 1.0) * 100.0)
	return "+%d %%" % bonus if bonus >= 0 else "%d %%" % bonus
```

- [ ] **Step 2: Update `_on_pause_toggled` to call `_update_char_stats()`**

The existing function:
```gdscript
func _on_pause_toggled(is_paused: bool) -> void:
	visible = is_paused
	if is_paused:
		_update_stats()
```

Replace with:
```gdscript
func _on_pause_toggled(is_paused: bool) -> void:
	visible = is_paused
	if is_paused:
		_update_stats()
		_update_char_stats()
```

- [ ] **Step 3: Verify no duplicate symbol definitions**

```bash
grep -c "func _fmt_hp\|func _fmt_pct\|func _fmt_atkspd\|func _set_stat\|func _update_char_stats" /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/scripts/ui/pause_menu_controller.gd
```

Expected: `5` (one definition each).

- [ ] **Step 4: Commit**

```bash
git -C /home/itiger013/Dokumente/Github/MMC add meat-machine-cycle/scripts/ui/pause_menu_controller.gd
git -C /home/itiger013/Dokumente/Github/MMC commit -m "feat(ui): _update_char_stats — liest CharacterStats in Pause-Grid"
```

---

## Task 4: Manual smoke test in Godot Editor

- [ ] **Step 1: Open Godot, run the game, start a run, press ESC**

Verify:
- Pause menu shows 10 stat rows below the ZEIT/KILLS/LEVEL line
- Each row has a cyan SVG icon on the left, a dim label, and a cyan value on the right
- HP shows `current / max` (not `—`)
- ATK SPEED shows `+0 %` for a fresh run (or correct bonus value)
- Modal is tall enough — no rows are clipped

- [ ] **Step 2: Pick up an upgrade (e.g. Multishot-Implantat), pause again**

Verify MULTISHOT value increased from 1 to 2.

- [ ] **Step 3: If icons don't appear**

Check Godot import log for SVG import errors. If Godot failed to import, verify SVG syntax:
```bash
grep -l "xmlns" /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle/assets/ui/stat_icons/*.svg | wc -l
```
Expected: `10`

If icons show as missing pink rectangles, the SVG scale on import may need adjustment — in Godot Editor: select one SVG in FileSystem → Import tab → set `SVG > Scale` to `1.0` → Reimport All.

- [ ] **Step 4: Final commit if any tweaks were made**

```bash
git -C /home/itiger013/Dokumente/Github/MMC add -u
git -C /home/itiger013/Dokumente/Github/MMC commit -m "fix(ui): Pause-Stats-Grid Tweaks nach Smoke-Test"
```

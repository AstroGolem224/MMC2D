# Character Select — Full Rewrite Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Den Character-Selector-Screen komplett nach dem Cyberpunk-Pixel-Art-Screenshot und JSON-Spec umbauen (Approach B: Full Rewrite).

**Architecture:** WeaponData bekommt ein neues `AttackType`-Enum-Feld. Alle Waffen-.tres-Dateien werden befüllt. `character_select_new_controller.gd` wird vollständig neu geschrieben — alle Build-Funktionen ersetzt, Gameplay-Logik (Navigation, Animation, Unlock, Debug) unverändert übernommen.

**Tech Stack:** Godot 4, GDScript, CyberTheme-Palette, Orbitron/Rajdhani/ShareTechMono Fonts

**Spec:** `docs/superpowers/specs/2026-05-11-character-select-redesign.md`

---

## File Map

| Datei | Änderung |
|-------|----------|
| `meat-machine-cycle/resources/weapon_data.gd` | `AttackType` enum + `attack_type` field + `attack_type_label()` |
| `meat-machine-cycle/tests/weapon_data/test_attack_type_label.gd` | Neuer Test |
| `meat-machine-cycle/tests/weapon_data/run_tests.gd` | Neuer Test-Runner |
| `meat-machine-cycle/resources/weapons/*.tres` (21 Dateien) | `attack_type = N` hinzufügen (nur non-PROJECTILE) |
| `meat-machine-cycle/scripts/ui/character_select_new_controller.gd` | Full Rewrite `_build_*` + `_refresh()` + neue Refs |

---

## Task 1: WeaponData — AttackType Enum + Label-Helper

**Files:**
- Modify: `meat-machine-cycle/resources/weapon_data.gd`
- Create: `meat-machine-cycle/tests/weapon_data/test_attack_type_label.gd`
- Create: `meat-machine-cycle/tests/weapon_data/run_tests.gd`

- [ ] **Step 1.1: Test schreiben**

Erstelle `meat-machine-cycle/tests/weapon_data/test_attack_type_label.gd`:

```gdscript
extends RefCounted

func run() -> Dictionary:
	var failures: Array[String] = []
	var passed := 0

	var w := WeaponData.new()

	w.attack_type = WeaponData.AttackType.PROJECTILE
	if w.attack_type_label() == "Projektil":
		passed += 1
	else:
		failures.append("PROJECTILE label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.AOE
	if w.attack_type_label() == "AOE":
		passed += 1
	else:
		failures.append("AOE label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.MINION
	if w.attack_type_label() == "Minion":
		passed += 1
	else:
		failures.append("MINION label wrong: '%s'" % w.attack_type_label())

	w.attack_type = WeaponData.AttackType.MELEE
	if w.attack_type_label() == "Nahkampf":
		passed += 1
	else:
		failures.append("MELEE label wrong: '%s'" % w.attack_type_label())

	return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 1.2: Test-Runner schreiben**

Erstelle `meat-machine-cycle/tests/weapon_data/run_tests.gd`:

```gdscript
## Weapon-Data-Tests.
## Invoke: godot --headless --path meat-machine-cycle --script res://tests/weapon_data/run_tests.gd
extends SceneTree

func _init() -> void:
	var suite: Object = load("res://tests/weapon_data/test_attack_type_label.gd").new()
	var result: Dictionary = suite.run()
	print("---")
	print("PASS %d / FAIL %d" % [result.get("passed", 0), result.get("failed", 0)])
	for f in result.get("failures", []):
		print("  FAIL: %s" % f)
	quit(1 if result.get("failed", 0) > 0 else 0)
```

- [ ] **Step 1.3: Test laufen lassen (soll FAIL)**

```bash
cd /home/itiger013/Dokumente/Github/MMC
godot --headless --path meat-machine-cycle --script res://tests/weapon_data/run_tests.gd 2>&1
```

Erwartete Ausgabe: Fehler wegen fehlendem `AttackType` / `attack_type_label`.

- [ ] **Step 1.4: Implementation in weapon_data.gd**

Öffne `meat-machine-cycle/resources/weapon_data.gd`. Füge nach `class_name WeaponData` / vor `@export var weapon_id` ein:

```gdscript
enum AttackType { PROJECTILE, AOE, MINION, MELEE }
```

Füge nach `@export var armor_pierce: float = 0.0` ein:

```gdscript
@export var attack_type: AttackType = AttackType.PROJECTILE

func attack_type_label() -> String:
	match attack_type:
		AttackType.PROJECTILE: return "Projektil"
		AttackType.AOE:        return "AOE"
		AttackType.MINION:     return "Minion"
		AttackType.MELEE:      return "Nahkampf"
	return "Projektil"
```

- [ ] **Step 1.5: Test laufen lassen (soll PASS)**

```bash
cd /home/itiger013/Dokumente/Github/MMC
godot --headless --path meat-machine-cycle --script res://tests/weapon_data/run_tests.gd 2>&1
```

Erwartete Ausgabe:
```
---
PASS 4 / FAIL 0
```

- [ ] **Step 1.6: Commit**

```bash
git add meat-machine-cycle/resources/weapon_data.gd \
        meat-machine-cycle/tests/weapon_data/test_attack_type_label.gd \
        meat-machine-cycle/tests/weapon_data/run_tests.gd
git commit -m "feat(weapon-data): add AttackType enum + attack_type_label()"
```

---

## Task 2: Waffen-.tres Dateien befüllen

**Files:**
- Modify: `meat-machine-cycle/resources/weapons/*.tres` (21 Dateien, nur non-PROJECTILE)

Enum-Werte: `PROJECTILE=0` (default, kein Eintrag nötig), `AOE=1`, `MINION=2`, `MELEE=3`

- [ ] **Step 2.1: AOE-Waffen setzen (`attack_type = 1`)**

In den `[resource]`-Abschnitt jeder dieser .tres-Dateien die Zeile `attack_type = 1` einfügen:

- `resources/weapons/co2_feuerloescher_data.tres`
- `resources/weapons/dauer_praesentation_data.tres`
- `resources/weapons/kaffeekanne_data.tres`
- `resources/weapons/compliance_megaphon_data.tres`
- `resources/weapons/mikrowelle_data.tres`
- `resources/weapons/pager_bombe_data.tres`
- `resources/weapons/usb_granate_data.tres`
- `resources/weapons/powerpoint_data.tres`

Beispiel für `co2_feuerloescher_data.tres` — der `[resource]`-Block soll enden mit:
```
...
armor_pierce = 0.0
attack_type = 1
```

- [ ] **Step 2.2: MINION-Waffen setzen (`attack_type = 2`)**

In den `[resource]`-Abschnitt einfügen:

- `resources/weapons/ausbildungsleiter_data.tres`
- `resources/weapons/automatische_heftmaschine_data.tres`
- `resources/weapons/fallakte_data.tres`
- `resources/weapons/meeting_protokoll_data.tres`
- `resources/weapons/spreadsheet_data.tres`

- [ ] **Step 2.3: MELEE-Waffen setzen (`attack_type = 3`)**

In den `[resource]`-Abschnitt einfügen:

- `resources/weapons/aktenkoffer_data.tres`
- `resources/weapons/kettensaege_data.tres`
- `resources/weapons/locher_data.tres`
- `resources/weapons/taschenmesser_data.tres`
- `resources/weapons/wischmopp_data.tres`
- `resources/weapons/kabel_peitsche_data.tres`
- `resources/weapons/mainframe_stab_data.tres`
- `resources/weapons/schluesselband_data.tres`

- [ ] **Step 2.4: Prüfen dass Godot die .tres laden kann**

```bash
cd /home/itiger013/Dokumente/Github/MMC
godot --headless --path meat-machine-cycle --quit 2>&1 | grep -i "error\|parse" | head -20
```

Erwartetes Ergebnis: keine `parse error` oder `failed to load` Zeilen für Waffen-Ressourcen.

- [ ] **Step 2.5: Commit**

```bash
git add meat-machine-cycle/resources/weapons/
git commit -m "feat(weapons): set attack_type on all non-PROJECTILE weapon resources"
```

---

## Task 3: Controller — Skeleton, Konstanten, Refs, Helpers

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd`

Ziel dieses Tasks: Datei-Header, alle `const`/`var`-Deklarationen und alle Hilfsfunktionen schreiben. Noch keine Build-Logik.

- [ ] **Step 3.1: Datei-Header und Konstanten ersetzen**

Ersetze den gesamten Bereich von Zeile 1 bis zur letzten `const`-Zeile (vor `var SPRITESHEETS`) mit:

```gdscript
## Character Select v2 — Carousel + Stat-Panel (UI Design Guide 2.4)
## Full Rewrite nach Cyberpunk-Pixel-Art-Spec 2026-05-11.
## Navigation: <- -> Buttons oder Pfeiltasten. ESC = zurueck.
extends Control

const ORBITRON   := preload("res://hud/fonts/Orbitron-Bold.ttf")
const RAJDHANI   := preload("res://hud/fonts/Rajdhani-SemiBold.ttf")
const MONO       := preload("res://hud/fonts/ShareTechMono-Regular.ttf")
const JETBRAINS  := preload("res://hud/fonts/ShareTechMono-Regular.ttf")
const CRT_SHADER := preload("res://assets/shaders/crt_overlay.gdshader")
const BTN_MAGENTA      := preload("res://assets/ui/btn_main_cyan.png")
const BTN_MAGENTA_GLOW := preload("res://assets/ui/btn_main_cyan_glow.png")

const BG_VOID        := CyberTheme.BG_VOID
const BG_SURFACE     := CyberTheme.BG_SURFACE
const ACCENT_CYAN    := CyberTheme.ACCENT_CYAN
const ACCENT_CYAN_L  := CyberTheme.ACCENT_CYAN_L
const ACCENT_MAGENTA := CyberTheme.ACCENT_MAGENTA
const ACCENT_MAGENTA_L := CyberTheme.ACCENT_MAGENTA_L
const ACCENT_GOLD    := CyberTheme.ACCENT_GOLD
const ACCENT_GREEN   := CyberTheme.ACCENT_GREEN
const ACCENT_RED     := CyberTheme.ACCENT_RED
const TEXT_INK       := CyberTheme.TEXT_INK
const TEXT_DIM       := CyberTheme.TEXT_DIM
const TEXT_FAINT     := CyberTheme.TEXT_FAINT
const ACCENT_AMBER   := CyberTheme.ACCENT_AMBER

const ANIM_FPS := 8.0
```

- [ ] **Step 3.2: Variablen-Block ersetzen**

Ersetze den Block von `var SPRITESHEETS` bis kurz vor `func _ready()` mit:

```gdscript
const ALL_WEAPON_IDS: Array[String] = [
	"staubsauger", "toaster_arm", "mikrowelle", "biohazard_spitter",
	"spreadsheet", "meeting_protokoll", "dauer_praesentation", "buro_tacker",
	"kabel_peitsche", "powerpoint", "aktenkoffer", "der_locher",
	"redacted_file", "der_wischmopp", "ping", "kettensaegen_regenschirm",
	"schluesselband_des_ruins", "compliance_megaphon", "improvisiertes_taschenmesser",
	"pager_bombe", "co2_feuerloescher", "kaffeekanne_flammenwerfer",
	"staplerpistole", "locher_shotgun", "usb_granate", "gas9", "papier_shuriken",
	"fallakte", "grease_gun", "mainframe_stab", "ausbildungsleiter",
	"automatische_heftmaschine",
]

var SPRITESHEETS: Dictionary = {}
var _portrait_textures: Dictionary = {}
var _weapon_by_id: Dictionary = {}

var CHARACTERS: Array:
	get: return ArenaBootstrap.ALL_CHARACTER_DATA

var _idx: int = 0

# Debug refs
var _dbg_toggle_btn: Button = null
var _dbg_panel: PanelContainer = null
var _dbg_char_dd: OptionButton = null
var _dbg_biome_dd: OptionButton = null
var _dbg_weapon_dds: Array = []
var _dbg_powerup_rows: Array = []

# Carousel refs (3 Slots: prev / active / next)
var _portraits:    Array = []
var _name_lbls:    Array = []
var _lock_lbls:    Array = []
var _card_bgs:     Array = []
var _anim_atlases: Array = []

# Animation state
var _anim_timer: float = 0.0
var _anim_frame: int   = 0

# Rechtes Panel — Charakter
var _lbl_name:         Label = null
var _lbl_bio:          Label = null
var _lbl_passive_name: Label = null
var _lbl_passive_desc: Label = null
var _lbl_hp:           Label = null
var _lbl_spd:          Label = null
var _lbl_atk:          Label = null
var _lbl_crit:         Label = null
var _lbl_armor:        Label = null
var _lbl_flavor:       Label = null
var _lbl_lock:         Label = null
var _start_btn:        Button = null

# Rechtes Panel — Waffe
var _wpn_icon:       TextureRect = null
var _lbl_wpn_name:   Label = null
var _lbl_wpn_proj:   Label = null
var _lbl_wpn_rate:   Label = null
var _lbl_wpn_dmg:    Label = null
var _lbl_wpn_status: Label = null
```

- [ ] **Step 3.3: `_ready()` aktualisieren**

Ersetze `func _ready()`:

```gdscript
func _ready() -> void:
	for data: CharacterData in CHARACTERS:
		if not data:
			push_warning("CharacterSelect: null CharacterData in CHARACTERS array")
			continue
		if data.spritesheet_path != "":
			var tex: Texture2D = load(data.spritesheet_path)
			if tex:
				SPRITESHEETS[data.character_id] = tex
			else:
				push_warning("CharacterSelect: spritesheet missing: %s" % data.spritesheet_path)
		if data.card_sprite_path != "":
			var tex: Texture2D = load(data.card_sprite_path)
			if tex:
				_portrait_textures[data.character_id] = tex
			else:
				push_warning("CharacterSelect: card sprite missing: %s" % data.card_sprite_path)
	for w: WeaponData in ArenaBootstrap.ALL_WEAPON_DATA:
		_weapon_by_id[str(w.weapon_id)] = w
	_build_ui()
	_refresh()
```

- [ ] **Step 3.4: Hilfsfunktionen schreiben**

Ersetze alle alten Helper-Funktionen (`_lbl`, `_sp`, `_sep`, `_empty_sb`, `_nav_btn`, `_add_stat_row`, `_make_slot`, `_make_atlas`) mit:

```gdscript
# ── Helpers ────────────────────────────────────────────────────────────────────

func _lbl(text: String, font_size: int, color: Color, font: FontFile) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", font_size)
	l.add_theme_color_override("font_color", color)
	return l


func _sp(h: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c


func _sep_color(color: Color, alpha: float = 1.0) -> HSeparator:
	var s := HSeparator.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(color.r, color.g, color.b, alpha)
	sb.content_margin_top = 1.0
	sb.content_margin_bottom = 0.0
	s.add_theme_stylebox_override("separator", sb)
	return s


func _sep() -> HSeparator:
	return _sep_color(ACCENT_CYAN, 0.28)


func _empty_sb(h_margin: int, v_margin: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)
	sb.content_margin_left   = h_margin; sb.content_margin_right  = h_margin
	sb.content_margin_top    = v_margin; sb.content_margin_bottom = v_margin
	return sb


func _nav_btn(text: String) -> Button:
	var b := Button.new()
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.text = text
	b.flat = true
	b.add_theme_font_override("font", ORBITRON)
	b.add_theme_font_size_override("font_size", 24)
	b.add_theme_color_override("font_color",       TEXT_DIM)
	b.add_theme_color_override("font_hover_color", ACCENT_CYAN)
	var sb := _empty_sb(12, 4)
	b.add_theme_stylebox_override("normal",  sb)
	b.add_theme_stylebox_override("focus",   sb)
	b.add_theme_stylebox_override("pressed", sb)
	b.add_theme_stylebox_override("hover",   sb)
	return b


func _add_stat_row(parent: VBoxContainer, label: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label, 12, TEXT_DIM, MONO)
	key.custom_minimum_size = Vector2(96, 0)
	row.add_child(key)
	var val := _lbl("--", 12, ACCENT_CYAN, MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _add_weapon_stat_row(parent: VBoxContainer, label: String) -> Label:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)
	var key := _lbl(label, 11, TEXT_DIM, MONO)
	key.custom_minimum_size = Vector2(86, 0)
	row.add_child(key)
	var val := _lbl("--", 11, ACCENT_CYAN, MONO)
	val.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(val)
	return val


func _status_label(w: WeaponData) -> String:
	if not w or not w.status_effect:
		return "—"
	match w.status_effect.status_type:
		StatusEffectData.StatusType.BURNING:     return "Brand"
		StatusEffectData.StatusType.TOXIC:       return "Giftig"
		StatusEffectData.StatusType.FROZEN:      return "Gefroren"
		StatusEffectData.StatusType.OVERCLOCKED: return "Übertaktet"
		StatusEffectData.StatusType.CORRUPTED:   return "Korrupt"
		StatusEffectData.StatusType.SLOWED:      return "Verlangsamt"
		StatusEffectData.StatusType.WEAKENED:    return "Geschwächt"
		StatusEffectData.StatusType.SILENCED:    return "Stumm"
		StatusEffectData.StatusType.MARKED:      return "Markiert"
		StatusEffectData.StatusType.BLEED:       return "Blutend"
		StatusEffectData.StatusType.CONFUSED:    return "Verwirrt"
	return "—"


class CarouselSlot:
	var card:     PanelContainer
	var portrait: TextureRect
	var name_lbl: Label
	var lock_lbl: Label
	var bg_style: StyleBoxFlat


func _make_slot(is_active: bool) -> CarouselSlot:
	var slot := CarouselSlot.new()
	var bg := StyleBoxFlat.new()
	bg.bg_color     = Color(0.012, 0.027, 0.047, 0.95) if is_active else Color(0.008, 0.016, 0.031, 0.8)
	bg.border_color = ACCENT_MAGENTA if is_active else ACCENT_CYAN_L
	bg.set_border_width_all(1)
	bg.content_margin_left   = 12; bg.content_margin_right  = 12
	bg.content_margin_top    = 12; bg.content_margin_bottom = 10

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", bg)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.modulate = Color.WHITE if is_active else Color(1, 1, 1, 0.55)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 8)
	card.add_child(vbox)

	var portrait := TextureRect.new()
	portrait.custom_minimum_size = Vector2(220, 280) if is_active else Vector2(140, 185)
	portrait.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	vbox.add_child(portrait)

	var name_lbl := Label.new()
	name_lbl.add_theme_font_override("font", ORBITRON)
	name_lbl.add_theme_font_size_override("font_size", 14 if is_active else 11)
	name_lbl.add_theme_color_override("font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vbox.add_child(name_lbl)

	var lock_lbl := Label.new()
	lock_lbl.add_theme_font_override("font", MONO)
	lock_lbl.add_theme_font_size_override("font_size", 10 if is_active else 9)
	lock_lbl.add_theme_color_override("font_color", ACCENT_RED)
	lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lock_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lock_lbl.visible = false
	vbox.add_child(lock_lbl)

	slot.card = card; slot.portrait = portrait
	slot.name_lbl = name_lbl; slot.lock_lbl = lock_lbl; slot.bg_style = bg
	return slot


func _make_atlas(data: CharacterData, frame: int) -> Texture2D:
	var sheet: Texture2D = SPRITESHEETS.get(data.character_id)
	if sheet:
		var fw := float(sheet.get_width())  / float(data.sprite_hframes)
		var fh := float(sheet.get_height()) / float(data.sprite_vframes)
		var total := data.sprite_total_frames if data.sprite_total_frames > 0 else data.sprite_hframes
		var f := frame % total
		var col := f % data.sprite_hframes
		@warning_ignore("integer_division")
		var row := f / data.sprite_hframes
		var atlas := AtlasTexture.new()
		atlas.atlas  = sheet
		atlas.region = Rect2(col * fw, row * fh, fw, fh)
		return atlas
	return _portrait_textures.get(data.character_id, null) as Texture2D
```

- [ ] **Step 3.5: Commit**

```bash
git add meat-machine-cycle/scripts/ui/character_select_new_controller.gd
git commit -m "refactor(char-select): rewrite header, vars, helpers (skeleton)"
```

---

## Task 4: _build_ui() — Hintergrund, Titel, DBG-Button, Split, Footer

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd`

- [ ] **Step 4.1: `_build_ui()` komplett ersetzen**

Ersetze die gesamte `_build_ui()` Funktion:

```gdscript
# ── Build ──────────────────────────────────────────────────────────────────────

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.color = BG_VOID
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	# DBG-Button (immer sichtbar, oben links)
	_build_dbg_button()

	# Titelzeile mit Dekorationslinien
	var title_row := HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	title_row.anchor_left   = 0.0; title_row.anchor_top    = 0.0
	title_row.anchor_right  = 1.0; title_row.anchor_bottom = 0.0
	title_row.offset_left   = 48;  title_row.offset_right  = -48
	title_row.offset_top    = 14;  title_row.offset_bottom = 50
	add_child(title_row)

	var line_l := ColorRect.new()
	line_l.color = ACCENT_MAGENTA
	line_l.custom_minimum_size = Vector2(0, 1)
	line_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_l.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	title_row.add_child(line_l)

	var title_lbl := _lbl(Loc.t("CHAR_SELECT_TITLE"), 20, ACCENT_MAGENTA, ORBITRON)
	title_lbl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	title_row.add_child(title_lbl)

	var line_r := ColorRect.new()
	line_r.color = ACCENT_CYAN
	line_r.custom_minimum_size = Vector2(0, 1)
	line_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line_r.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	title_row.add_child(line_r)

	# Haupt-Split: Carousel links, Info-Panel rechts
	var split := HBoxContainer.new()
	split.add_theme_constant_override("separation", 16)
	split.anchor_left   = 0.0; split.anchor_top    = 0.0
	split.anchor_right  = 1.0; split.anchor_bottom = 1.0
	split.offset_left   = 24;  split.offset_right  = -24
	split.offset_top    = 52;  split.offset_bottom = -84
	add_child(split)

	_build_left_panel(split)
	_build_right_panel(split)

	# Footer: Zurück links, Start rechts
	var footer := HBoxContainer.new()
	footer.anchor_left   = 0.0; footer.anchor_top    = 1.0
	footer.anchor_right  = 1.0; footer.anchor_bottom = 1.0
	footer.offset_left   = 24;  footer.offset_right  = -24
	footer.offset_top    = -80; footer.offset_bottom = -8
	add_child(footer)

	_build_back_btn(footer)
	var footer_spacer := Control.new()
	footer_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_spacer)
	_build_start_btn(footer)

	# CRT overlay (deaktiviert)
	var crt_mat := ShaderMaterial.new()
	crt_mat.shader = CRT_SHADER
	crt_mat.set_shader_parameter("scanline_opacity", 0.14)
	crt_mat.set_shader_parameter("grain_opacity", 0.025)
	crt_mat.set_shader_parameter("time_scale", 1.0)
	var crt := ColorRect.new()
	crt.visible = false
	crt.material = crt_mat
	crt.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	crt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crt.color = Color(1, 1, 1, 1)
	add_child(crt)

	if OS.is_debug_build():
		_build_debug_panel()
```

- [ ] **Step 4.2: `_build_dbg_button()` hinzufügen**

Füge direkt nach `_build_ui()` ein:

```gdscript
func _build_dbg_button() -> void:
	_dbg_toggle_btn = Button.new()
	_dbg_toggle_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_dbg_toggle_btn.text = "[DBG]"
	_dbg_toggle_btn.flat = true
	_dbg_toggle_btn.add_theme_font_override("font", JETBRAINS)
	_dbg_toggle_btn.add_theme_font_size_override("font_size", 12)
	_dbg_toggle_btn.add_theme_color_override("font_color",       ACCENT_AMBER)
	_dbg_toggle_btn.add_theme_color_override("font_hover_color", Color.WHITE)
	var tb_sb := _empty_sb(8, 6)
	_dbg_toggle_btn.add_theme_stylebox_override("normal",  tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("hover",   tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("focus",   tb_sb)
	_dbg_toggle_btn.add_theme_stylebox_override("pressed", tb_sb)
	_dbg_toggle_btn.anchor_left   = 0.0; _dbg_toggle_btn.anchor_top    = 0.0
	_dbg_toggle_btn.anchor_right  = 0.0; _dbg_toggle_btn.anchor_bottom = 0.0
	_dbg_toggle_btn.offset_left   = 8;   _dbg_toggle_btn.offset_top    = 8
	_dbg_toggle_btn.offset_right  = 80;  _dbg_toggle_btn.offset_bottom = 40
	if not OS.is_debug_build():
		_dbg_toggle_btn.modulate.a = 0.3
		_dbg_toggle_btn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dbg_toggle_btn)
```

- [ ] **Step 4.3: Footer-Buttons als eigene Funktionen**

Ersetze den alten inline-Back/Start-Button-Code (der bis `footer.add_child(_start_btn)` geht) und füge zwei Funktionen ein:

```gdscript
func _build_back_btn(footer: HBoxContainer) -> void:
	var back_btn := Button.new()
	back_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	back_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	back_btn.custom_minimum_size = Vector2(260, 64)
	back_btn.text = Loc.t("CHAR_SELECT_BACK")
	back_btn.add_theme_font_override("font", ORBITRON)
	back_btn.add_theme_font_size_override("font_size", 22)
	var bsb_n := StyleBoxTexture.new()
	bsb_n.texture = BTN_MAGENTA
	bsb_n.content_margin_left = 47.0; bsb_n.content_margin_right  = 47.0
	bsb_n.content_margin_top  =  7.0; bsb_n.content_margin_bottom =  7.0
	back_btn.add_theme_stylebox_override("normal", bsb_n)
	var bsb_h := StyleBoxTexture.new()
	bsb_h.texture = BTN_MAGENTA_GLOW
	bsb_h.content_margin_left = 47.0; bsb_h.content_margin_right  = 47.0
	bsb_h.content_margin_top  =  7.0; bsb_h.content_margin_bottom =  7.0
	bsb_h.expand_margin_top    = -10.0
	bsb_h.expand_margin_bottom =  10.0
	back_btn.add_theme_stylebox_override("hover",   bsb_h)
	back_btn.add_theme_stylebox_override("pressed", bsb_h)
	back_btn.add_theme_stylebox_override("focus",   StyleBoxEmpty.new())
	back_btn.add_theme_color_override("font_color",         ACCENT_MAGENTA)
	back_btn.add_theme_color_override("font_hover_color",   Color.WHITE)
	back_btn.add_theme_color_override("font_pressed_color", Color.WHITE)
	back_btn.pressed.connect(_go_back)
	footer.add_child(back_btn)


func _build_start_btn(footer: HBoxContainer) -> void:
	_start_btn = Button.new()
	_start_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_start_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_start_btn.custom_minimum_size = Vector2(260, 64)
	_start_btn.text = Loc.t("CHAR_SELECT_START")
	_start_btn.add_theme_font_override("font", ORBITRON)
	_start_btn.add_theme_font_size_override("font_size", 22)
	var fsb_n := StyleBoxTexture.new()
	fsb_n.texture = BTN_MAGENTA
	fsb_n.content_margin_left = 47.0; fsb_n.content_margin_right  = 47.0
	fsb_n.content_margin_top  =  7.0; fsb_n.content_margin_bottom =  7.0
	_start_btn.add_theme_stylebox_override("normal", fsb_n)
	var fsb_h := StyleBoxTexture.new()
	fsb_h.texture = BTN_MAGENTA_GLOW
	fsb_h.content_margin_left = 47.0; fsb_h.content_margin_right  = 47.0
	fsb_h.content_margin_top  =  7.0; fsb_h.content_margin_bottom =  7.0
	fsb_h.expand_margin_top    = -10.0
	fsb_h.expand_margin_bottom =  10.0
	_start_btn.add_theme_stylebox_override("hover",   fsb_h)
	_start_btn.add_theme_stylebox_override("pressed", fsb_h)
	var fsb_d := StyleBoxFlat.new()
	fsb_d.bg_color = Color(0.02, 0.03, 0.04, 0.7)
	fsb_d.border_color = TEXT_FAINT
	fsb_d.set_border_width_all(1)
	fsb_d.content_margin_left = 47; fsb_d.content_margin_right  = 47
	fsb_d.content_margin_top  =  7; fsb_d.content_margin_bottom =  7
	_start_btn.add_theme_stylebox_override("disabled", fsb_d)
	_start_btn.add_theme_stylebox_override("focus",    StyleBoxEmpty.new())
	_start_btn.add_theme_color_override("font_color",          ACCENT_MAGENTA)
	_start_btn.add_theme_color_override("font_hover_color",    Color.WHITE)
	_start_btn.add_theme_color_override("font_pressed_color",  Color.WHITE)
	_start_btn.add_theme_color_override("font_disabled_color", TEXT_FAINT)
	_start_btn.pressed.connect(_on_start)
	footer.add_child(_start_btn)
```

- [ ] **Step 4.4: Commit**

```bash
git add meat-machine-cycle/scripts/ui/character_select_new_controller.gd
git commit -m "feat(char-select): _build_ui, DBG-button, title deco, footer buttons"
```

---

## Task 5: _build_left_panel() — Carousel

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd`

- [ ] **Step 5.1: `_build_left_panel()` ersetzen**

```gdscript
func _build_left_panel(split: HBoxContainer) -> void:
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.size_flags_stretch_ratio = 3.0
	left.add_theme_constant_override("separation", 0)
	split.add_child(left)

	var card_wrap := CenterContainer.new()
	card_wrap.size_flags_vertical   = Control.SIZE_EXPAND_FILL
	card_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_child(card_wrap)

	var card_row := HBoxContainer.new()
	card_row.add_theme_constant_override("separation", 20)
	card_row.alignment = BoxContainer.ALIGNMENT_CENTER
	card_wrap.add_child(card_row)

	for i in 3:
		var is_active := i == 1
		var slot := _make_slot(is_active)
		card_row.add_child(slot.card)
		_portraits.append(slot.portrait)
		_name_lbls.append(slot.name_lbl)
		_lock_lbls.append(slot.lock_lbl)
		_card_bgs.append(slot.bg_style)
		_anim_atlases.append(null)

	var nav := HBoxContainer.new()
	nav.alignment = BoxContainer.ALIGNMENT_CENTER
	nav.add_theme_constant_override("separation", 40)
	nav.custom_minimum_size = Vector2(0, 68)
	left.add_child(nav)

	var prev_btn := _nav_btn("<")
	prev_btn.pressed.connect(func() -> void: _nav(-1))
	nav.add_child(prev_btn)

	var hint := _lbl(Loc.t("CHAR_SELECT_HINT"), 13, TEXT_DIM, JETBRAINS)
	hint.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hint.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	nav.add_child(hint)

	var next_btn := _nav_btn(">")
	next_btn.pressed.connect(func() -> void: _nav(1))
	nav.add_child(next_btn)
```

- [ ] **Step 5.2: Commit**

```bash
git add meat-machine-cycle/scripts/ui/character_select_new_controller.gd
git commit -m "feat(char-select): _build_left_panel carousel"
```

---

## Task 6: _build_right_panel() — Info-Panel

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd`

- [ ] **Step 6.1: `_build_right_panel()` komplett ersetzen**

```gdscript
func _build_right_panel(split: HBoxContainer) -> void:
	var right := PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_stretch_ratio = 2.0
	var rp := StyleBoxFlat.new()
	rp.bg_color = BG_SURFACE
	rp.set_border_width_all(1)
	rp.border_color = Color(ACCENT_CYAN.r, ACCENT_CYAN.g, ACCENT_CYAN.b, 0.5)
	rp.content_margin_left   = 22; rp.content_margin_right  = 22
	rp.content_margin_top    = 18; rp.content_margin_bottom = 18
	right.add_theme_stylebox_override("panel", rp)
	split.add_child(right)

	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 4)
	rv.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(rv)

	# ── 8.1 Header: Name + Dots ──
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 4)
	rv.add_child(header_row)

	_lbl_name = _lbl("", 24, ACCENT_MAGENTA, ORBITRON)
	_lbl_name.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	header_row.add_child(_lbl_name)

	var dots := _lbl("...........", 11, Color(ACCENT_CYAN.r, ACCENT_CYAN.g, ACCENT_CYAN.b, 0.4), MONO)
	dots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dots.horizontal_alignment  = HORIZONTAL_ALIGNMENT_RIGHT
	dots.vertical_alignment    = VERTICAL_ALIGNMENT_CENTER
	header_row.add_child(dots)

	rv.add_child(_sp(3))

	# ── 8.2 Bio + Passiv ──
	_lbl_bio = _lbl("", 13, TEXT_INK, RAJDHANI)
	_lbl_bio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_bio)

	rv.add_child(_sp(5))

	_lbl_passive_name = _lbl("", 11, ACCENT_CYAN_L, MONO)
	rv.add_child(_lbl_passive_name)

	_lbl_passive_desc = _lbl("", 11, TEXT_DIM, RAJDHANI)
	_lbl_passive_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_passive_desc)

	rv.add_child(_sp(6))
	rv.add_child(_sep())
	rv.add_child(_sp(5))

	# ── 8.3 Stats ──
	_lbl_hp    = _add_stat_row(rv, "HP")
	_lbl_spd   = _add_stat_row(rv, "SPEED")
	_lbl_atk   = _add_stat_row(rv, "DMG")
	_lbl_crit  = _add_stat_row(rv, "CRIT CHANCE")
	_lbl_armor = _add_stat_row(rv, "ARMOR")

	rv.add_child(_sp(5))
	rv.add_child(_sep())
	rv.add_child(_sp(7))

	# ── 8.4 Waffen-Section ──
	var wpn_header := HBoxContainer.new()
	wpn_header.add_theme_constant_override("separation", 8)
	rv.add_child(wpn_header)

	var wpn_title := _lbl("STANDARD-WAFFE", 13, ACCENT_MAGENTA, ORBITRON)
	wpn_title.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	wpn_header.add_child(wpn_title)

	var wpn_line := ColorRect.new()
	wpn_line.color = Color(ACCENT_MAGENTA.r, ACCENT_MAGENTA.g, ACCENT_MAGENTA.b, 0.45)
	wpn_line.custom_minimum_size = Vector2(0, 1)
	wpn_line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wpn_line.size_flags_vertical   = Control.SIZE_SHRINK_CENTER
	wpn_header.add_child(wpn_line)

	rv.add_child(_sp(7))

	var wpn_row := HBoxContainer.new()
	wpn_row.add_theme_constant_override("separation", 12)
	rv.add_child(wpn_row)

	_wpn_icon = TextureRect.new()
	_wpn_icon.custom_minimum_size = Vector2(64, 64)
	_wpn_icon.expand_mode  = TextureRect.EXPAND_IGNORE_SIZE
	_wpn_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_wpn_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wpn_row.add_child(_wpn_icon)

	var wpn_vbox := VBoxContainer.new()
	wpn_vbox.add_theme_constant_override("separation", 2)
	wpn_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wpn_row.add_child(wpn_vbox)

	_lbl_wpn_name = _lbl("", 14, ACCENT_MAGENTA, ORBITRON)
	_lbl_wpn_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wpn_vbox.add_child(_lbl_wpn_name)

	wpn_vbox.add_child(_sp(3))

	_lbl_wpn_proj   = _add_weapon_stat_row(wpn_vbox, "PROJEKTIL")
	_lbl_wpn_rate   = _add_weapon_stat_row(wpn_vbox, "FEUERRATE")
	_lbl_wpn_dmg    = _add_weapon_stat_row(wpn_vbox, "SCHADEN")
	_lbl_wpn_status = _add_weapon_stat_row(wpn_vbox, "STATUS")

	rv.add_child(_sp(7))
	rv.add_child(_sep_color(ACCENT_MAGENTA, 0.4))
	rv.add_child(_sp(5))

	# ── 8.5 Flavor-Text ──
	_lbl_flavor = _lbl("", 11, TEXT_DIM, RAJDHANI)
	_lbl_flavor.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_flavor)

	rv.add_child(_sp(4))

	_lbl_lock = _lbl("", 12, ACCENT_RED, MONO)
	_lbl_lock.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_lbl_lock)

	var flex := Control.new()
	flex.size_flags_vertical = Control.SIZE_EXPAND_FILL
	rv.add_child(flex)
```

- [ ] **Step 6.2: Commit**

```bash
git add meat-machine-cycle/scripts/ui/character_select_new_controller.gd
git commit -m "feat(char-select): _build_right_panel with weapon section"
```

---

## Task 7: _refresh() + _update_anim_frames() + Debug-Panel

**Files:**
- Modify: `meat-machine-cycle/scripts/ui/character_select_new_controller.gd`

- [ ] **Step 7.1: `_refresh()` ersetzen**

```gdscript
func _refresh() -> void:
	var n := CHARACTERS.size()
	var indices := [(_idx - 1 + n) % n, _idx, (_idx + 1) % n]

	for i in 3:
		var data: CharacterData = CHARACTERS[indices[i]]
		var is_active  := i == 1
		var unlocked   := _is_unlocked(data)

		var atlas := _make_atlas(data, 0)
		_anim_atlases[i] = atlas
		_portraits[i].texture  = atlas
		_portraits[i].modulate = Color.WHITE if unlocked else Color(0.3, 0.3, 0.35)

		if unlocked:
			_name_lbls[i].text = data.character_name.to_upper()
			_name_lbls[i].add_theme_color_override(
				"font_color", ACCENT_MAGENTA if is_active else TEXT_DIM)
			_lock_lbls[i].visible = false
		else:
			_name_lbls[i].text = Loc.t("CHAR_SELECT_LOCKED")
			_name_lbls[i].add_theme_color_override("font_color", ACCENT_RED)
			var progress := _get_unlock_progress(data.character_id)
			if progress != "":
				_lock_lbls[i].text    = progress
				_lock_lbls[i].visible = true
			else:
				_lock_lbls[i].visible = false

		var bg: StyleBoxFlat = _card_bgs[i]
		bg.border_color = ACCENT_MAGENTA if is_active else ACCENT_CYAN_L
		bg.shadow_size  = 0

	var d: CharacterData = CHARACTERS[_idx]

	# Charakter-Stats
	_lbl_name.text  = d.character_name.to_upper()
	_lbl_bio.text   = d.description
	_lbl_hp.text    = str(d.max_health)
	_lbl_spd.text   = str(d.movement_speed)
	_lbl_atk.text   = str(d.base_damage)
	_lbl_crit.text  = "%.0f%%" % (d.crit_chance * 100.0)
	_lbl_armor.text = str(int(d.armor))

	# Passiv
	var pid     := d.passive_ability_id
	var ploc    := "PASSIVE_" + pid.to_upper()
	var pdesc   := Loc.t(ploc)
	_lbl_passive_name.text = "// " + pid.replace("_", " ").to_upper()
	_lbl_passive_desc.text = pdesc if pdesc != ploc else ""

	# Waffe
	var wdata: WeaponData = _weapon_by_id.get(d.starting_weapon_id, null)
	if wdata:
		_lbl_wpn_name.text   = wdata.weapon_name.to_upper()
		_lbl_wpn_proj.text   = wdata.attack_type_label()
		_lbl_wpn_rate.text   = "%.1f/s" % wdata.fire_rate
		_lbl_wpn_dmg.text    = str(int(wdata.damage))
		_lbl_wpn_status.text = _status_label(wdata)
		var icon: Texture2D  = wdata.icon
		if not icon:
			icon = load("res://assets/weapons/" + d.starting_weapon_id + ".png") as Texture2D
		_wpn_icon.texture = icon
	else:
		_lbl_wpn_name.text   = d.starting_weapon_id.to_upper()
		_lbl_wpn_proj.text   = "—"
		_lbl_wpn_rate.text   = "—"
		_lbl_wpn_dmg.text    = "—"
		_lbl_wpn_status.text = "—"
		_wpn_icon.texture    = null

	# Flavor-Text
	if _lbl_flavor:
		_lbl_flavor.text = Loc.t("FLAVOR_" + d.character_id.to_upper())

	# Lock-Status
	var cur_unlocked := _is_unlocked(d)
	if not cur_unlocked:
		var progress := _get_unlock_progress(d.character_id)
		var req := d.unlock_requirement
		_lbl_lock.text = "// locked  --  " + req + ("  " + progress if progress != "" else "")
	else:
		_lbl_lock.text = ""
	_start_btn.disabled = not cur_unlocked
```

- [ ] **Step 7.2: `_build_debug_panel()` anpassen**

Im bestehenden `_build_debug_panel()` den Abschnitt "Toggle-Button erstellen" (erste ~25 Zeilen die `toggle` aufbauen) löschen und durch diese zwei Zeilen am **Ende** der Funktion ersetzen:

```gdscript
	# Toggle-Button (bereits in _build_dbg_button() erstellt) verbinden
	if _dbg_toggle_btn:
		_dbg_toggle_btn.pressed.connect(
			func() -> void: _dbg_panel.visible = not _dbg_panel.visible)
```

- [ ] **Step 7.3: Commit**

```bash
git add meat-machine-cycle/scripts/ui/character_select_new_controller.gd
git commit -m "feat(char-select): _refresh with weapon section + passive + crit stat"
```

---

## Task 8: Visueller Smoke-Test

- [ ] **Step 8.1: Godot headless parse-check**

```bash
cd /home/itiger013/Dokumente/Github/MMC
godot --headless --path meat-machine-cycle --quit 2>&1 | grep -E "error|parse|ERROR" | grep -v "^$" | head -20
```

Erwartetes Ergebnis: keine Zeilen (oder nur unrelated Warnings).

- [ ] **Step 8.2: Szene im Editor öffnen und visuell prüfen**

Godot-Editor starten, `scenes/ui/character_select_new.tscn` öffnen (F6 = Run Scene).

Checkliste:
- [ ] `[DBG]`-Button sichtbar oben links
- [ ] Titel "CHARAKTER AUSWAHL" mit Dekorationslinien links/rechts
- [ ] Carousel: 3 Karten, Active zentriert + größer, Magenta-Border
- [ ] Rechtes Panel: Name, Bio, Passive-Name + Beschreibung, Trennlinie
- [ ] Stats: HP / SPEED / DMG / CRIT CHANCE / ARMOR mit Werten
- [ ] Waffen-Sektion: STANDARD-WAFFE Header, Icon, Waffen-Name + 4 Rows
- [ ] Flavor-Text unten
- [ ] Navigation mit A/D oder Pfeiltasten wechselt Charakter
- [ ] Start-Button disabled bei locked Charakter

- [ ] **Step 8.3: Final commit**

```bash
git add -A
git commit -m "feat(char-select): full redesign complete — cyberpunk pixel-art spec"
```

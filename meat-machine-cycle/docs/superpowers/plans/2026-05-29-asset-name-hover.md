# Asset-Name on Hover + Inspect-Freeze — Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Beim Mouse-Hover über ein beliebiges Spielobjekt (Spieler, Gegner, Bosse, Deko, Pickups, Projektile) dessen Namen am Cursor anzeigen — toggelbar in den Gameplay-Optionen (default AUS) — plus Taste **P** als Inspect-Freeze, der das Spiel einfriert und Namen immer zeigt (Bugreporting).

**Architecture:** Ein zentraler `HoverNameProbe` (Node2D, `PROCESS_MODE_ALWAYS`) pollt pro Frame die Maus-Weltposition und macht eine `PhysicsPointQueryParameters2D`-Abfrage gegen den `direct_space_state`. Treffer werden über eine reine, statische `HoverNameResolver`-Klasse priorisiert und in einen Anzeigenamen aufgelöst. Das HUD (`MMCHud`) besitzt das Cursor-Label und den Inspect-Indikator. `arena_main` routet die Tasten P/ESC. Setting läuft über das bestehende `SettingsManager`/`MMCOptions`-Muster.

**Tech Stack:** Godot 4, GDScript. Custom SceneTree-Test-Runner (kein GUT).

**Projektpfad:** `/home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle/` (CLAUDE.md nennt fälschlich `/home/itiger013/Github/MMC` — existiert nicht).

**Spec:** `/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/asset-name-hover-design.md`
**PMTool-Task:** `7c39fa6c-8e24-4594-9b58-c9476d17724e`

**Test-Run-Kommando (gesamte Suite):**
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Es gibt keinen Einzeltest-Filter; der Runner führt alle `tests/biome_dashboard/test_*.gd` aus und druckt `PASS n / FAIL m`. „Fehlschlag sehen" = Zeile `FAIL: [test_datei] …` in der Ausgabe finden.

---

## File Structure

**Neu:**
- `scripts/systems/hover_name_resolver.gd` — reine statische Logik (humanize, resolve_display_name, Priorisierung). Keine Scene/Autoload-Abhängigkeit → headless unit-testbar.
- `scripts/systems/hover_name_probe.gd` — Node2D: Maus-Polling, Point Query, Inspect-Freeze-State, treibt HUD an.
- `tests/biome_dashboard/test_hover_name_resolver.gd` — Tests für die reine Logik.
- `tests/biome_dashboard/test_settings_asset_names.gd` — Persistenz-Roundtrip des neuen Settings.

**Geändert:**
- `scripts/core/settings_manager.gd` — Feld + Getter/Setter + Load/Save für `show_asset_names_on_hover`.
- `options/MMCOptions.gd` — settings-Dict, `_build_gameplay()`-Zeile, Bridge in beide Richtungen.
- `scripts/core/loc.gd` — Key `OPT_DESC_ASSET_NAMES` in 5 Sprachen.
- `project.godot` — Input-Action `inspect_freeze` = P.
- `hud/MMCHud.gd` — Cursor-Label + Inspect-Indikator (im Code erzeugt) + öffentliche API.
- `scripts/arena_main.gd` — Probe instanziieren/registrieren; P/ESC-Routing in `_unhandled_input`.
- `scripts/characters/character_controller.gd` — `get_display_name()` für den Spielernamen.

---

## Task 1: HoverNameResolver — humanize()

**Files:**
- Create: `scripts/systems/hover_name_resolver.gd`
- Test: `tests/biome_dashboard/test_hover_name_resolver.gd`

- [ ] **Step 1: Write the failing test**

Create `tests/biome_dashboard/test_hover_name_resolver.gd`:
```gdscript
## Tests for HoverNameResolver — pure name logic for asset-name-on-hover.
extends RefCounted

const Resolver := preload("res://scripts/systems/hover_name_resolver.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var cases := {
        "XPGem": "XP Gem",
        "cubicle_drone": "Cubicle Drone",
        "Wall@3": "Wall",
        "ScrapPickup": "Scrap Pickup",
        "bullet": "Bullet",
        "HRManager": "HR Manager",
    }
    for raw in cases:
        var got: String = Resolver.humanize(raw)
        if got == cases[raw]: passed += 1
        else: failures.append("humanize(%s) = '%s', expected '%s'" % [raw, got, cases[raw]])

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

- [ ] **Step 2: Run test to verify it fails**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: FAIL — `Could not load .../hover_name_resolver.gd` bzw. `humanize` nicht vorhanden (Datei existiert noch nicht).

- [ ] **Step 3: Write minimal implementation**

Create `scripts/systems/hover_name_resolver.gd`:
```gdscript
## HoverNameResolver — pure, static helpers for the asset-name-on-hover feature.
## Keine Scene-/Autoload-Abhängigkeit → headless unit-testbar.
class_name HoverNameResolver
extends RefCounted


## Wandelt einen rohen Node-/ID-Namen in einen lesbaren Anzeigenamen.
## snake_case + camelCase/PascalCase → Title Case mit Leerzeichen.
## Godot-Dedup-Suffix ("@123") und Bindestriche werden behandelt.
static func humanize(raw: String) -> String:
    var s := raw
    var at := s.find("@")
    if at != -1:
        s = s.substr(0, at)
    s = s.replace("_", " ").replace("-", " ")

    var out := ""
    for i in s.length():
        var c := s[i]
        if i > 0:
            var prev := s[i - 1]
            var c_upper := _is_upper(c)
            var prev_lower := _is_lower(prev)
            var next_lower := i + 1 < s.length() and _is_lower(s[i + 1])
            if c_upper and (prev_lower or (_is_upper(prev) and next_lower)):
                out += " "
        out += c

    var words := out.split(" ", false)
    var res: Array[String] = []
    for w in words:
        if w == "":
            continue
        if w == w.to_upper():
            res.append(w)                       # Akronyme bleiben (XP, HR)
        else:
            res.append(w.substr(0, 1).to_upper() + w.substr(1))
    return " ".join(res)


static func _is_upper(c: String) -> bool:
    return c != c.to_lower() and c == c.to_upper()


static func _is_lower(c: String) -> bool:
    return c != c.to_upper() and c == c.to_lower()
```

- [ ] **Step 4: Run test to verify it passes**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --script res://tests/biome_dashboard/run_tests.gd
```
Expected: PASS — keine `FAIL:`-Zeile für `test_hover_name_resolver.gd`; `humanize`-Fälle zählen 6 passed.

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/systems/hover_name_resolver.gd tests/biome_dashboard/test_hover_name_resolver.gd
git commit -m "feat(hover): add HoverNameResolver.humanize with tests"
```

---

## Task 2: HoverNameResolver — resolve_display_name() & Priorisierung

**Files:**
- Modify: `scripts/systems/hover_name_resolver.gd`
- Test: `tests/biome_dashboard/test_hover_name_resolver.gd`

- [ ] **Step 1: Write the failing test**

Replace the whole body of `run()` in `tests/biome_dashboard/test_hover_name_resolver.gd` with the version below (keeps the humanize cases, adds resolve + priority). The test builds throwaway `Node`s and frees them.
```gdscript
func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    # ── humanize ───────────────────────────────────────────────
    var cases := {
        "XPGem": "XP Gem",
        "cubicle_drone": "Cubicle Drone",
        "Wall@3": "Wall",
        "ScrapPickup": "Scrap Pickup",
        "bullet": "Bullet",
        "HRManager": "HR Manager",
    }
    for raw in cases:
        var got: String = Resolver.humanize(raw)
        if got == cases[raw]: passed += 1
        else: failures.append("humanize(%s) = '%s', expected '%s'" % [raw, got, cases[raw]])

    # ── resolve: get_display_name() hook wins ──────────────────
    var hook := preload("res://tests/biome_dashboard/fixtures/hover_double_hook.gd").new()
    if Resolver.resolve_display_name(hook) == "Hooked Name": passed += 1
    else: failures.append("hook resolve = '%s'" % Resolver.resolve_display_name(hook))
    hook.free()

    # ── resolve: enemy_data.display_name ───────────────────────
    var enemy := preload("res://tests/biome_dashboard/fixtures/hover_double_enemy.gd").new()
    if Resolver.resolve_display_name(enemy) == "Cubicle Drone": passed += 1
    else: failures.append("enemy resolve = '%s'" % Resolver.resolve_display_name(enemy))
    enemy.free()

    # ── resolve: meta display_name ─────────────────────────────
    var deco := Node.new()
    deco.name = "PlantPropA"
    deco.set_meta("display_name", "Office Plant")
    if Resolver.resolve_display_name(deco) == "Office Plant": passed += 1
    else: failures.append("meta resolve = '%s'" % Resolver.resolve_display_name(deco))
    deco.free()

    # ── resolve: humanize fallback on node.name ────────────────
    var raw_node := Node.new()
    raw_node.name = "XPGem"
    if Resolver.resolve_display_name(raw_node) == "XP Gem": passed += 1
    else: failures.append("fallback resolve = '%s'" % Resolver.resolve_display_name(raw_node))
    raw_node.free()

    # ── priority: enemy beats decoration ───────────────────────
    var e := Node.new(); e.add_to_group("enemy")
    var d := Node.new(); d.add_to_group("decoration")
    var best := Resolver.pick_best([d, e])
    if best == e: passed += 1
    else: failures.append("pick_best should pick enemy over decoration")
    e.free(); d.free()

    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

Create fixture `tests/biome_dashboard/fixtures/hover_double_hook.gd`:
```gdscript
extends Node
func get_display_name() -> String:
    return "Hooked Name"
```

Create fixture `tests/biome_dashboard/fixtures/hover_double_enemy.gd`:
```gdscript
extends Node

var enemy_data := _EData.new()

class _EData:
    var display_name: String = "Cubicle Drone"
```

- [ ] **Step 2: Run test to verify it fails**

Run the suite command. Expected: FAIL — `resolve_display_name`/`pick_best` nicht vorhanden (`Invalid call`), Fixtures bzw. Methoden fehlen.

- [ ] **Step 3: Write minimal implementation**

Add to `scripts/systems/hover_name_resolver.gd` (above the `_is_upper` helpers):
```gdscript
## Gruppe → Priorität. Höchster Wert gewinnt, wenn mehrere Collider unter dem Cursor liegen.
const _GROUP_PRIORITY := {
    "player": 100,
    "boss": 90,
    "enemy": 80,
    "pickup": 60,
    "projectile": 40,
    "decoration": 20,
}


## Höchste Gruppenpriorität eines Nodes (0 wenn in keiner bekannten Gruppe).
static func priority_for(node: Node) -> int:
    var best := 0
    for g in _GROUP_PRIORITY:
        if node.is_in_group(g):
            var p: int = int(_GROUP_PRIORITY[g])
            if p > best:
                best = p
    return best


## Wählt aus einer Liste von Nodes den mit höchster Priorität.
static func pick_best(nodes: Array) -> Node:
    var best: Node = null
    var best_p := -1
    for n in nodes:
        if n == null or not is_instance_valid(n):
            continue
        var p := priority_for(n)
        if p > best_p:
            best_p = p
            best = n
    return best


## Löst den Anzeigenamen eines Nodes über die Prioritätskette auf.
static func resolve_display_name(node: Node) -> String:
    if node == null or not is_instance_valid(node):
        return ""
    if node.has_method("get_display_name"):
        var hooked: String = str(node.call("get_display_name"))
        if hooked != "":
            return hooked
    var ed: Variant = node.get("enemy_data")
    if ed != null and is_instance_valid(ed):
        var dn: Variant = ed.get("display_name")
        if dn != null and str(dn) != "":
            return str(dn)
    if node.has_meta("display_name"):
        var m := str(node.get_meta("display_name"))
        if m != "":
            return m
    return humanize(node.name)
```

- [ ] **Step 4: Run test to verify it passes**

Run the suite command. Expected: PASS — keine `FAIL:`-Zeile für `test_hover_name_resolver.gd` (11 passed: 6 humanize + 4 resolve + 1 priority).

> Hinweis: `is_in_group()` auf einem Node außerhalb des SceneTrees funktioniert in Godot 4. Falls der Priority-Test wider Erwarten fehlschlägt, ist das ein echter Bug-Hinweis — dann via systematic-debugging prüfen (nicht den Test aufweichen).

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/systems/hover_name_resolver.gd tests/biome_dashboard/test_hover_name_resolver.gd tests/biome_dashboard/fixtures/hover_double_hook.gd tests/biome_dashboard/fixtures/hover_double_enemy.gd
git commit -m "feat(hover): add resolve_display_name + priority with tests"
```

---

## Task 3: SettingsManager — show_asset_names_on_hover

**Files:**
- Modify: `scripts/core/settings_manager.gd` (Feld nach Z.51, Getter nach Z.131, Setter nach Z.213, Load nach Z.287, Save nach Z.323)
- Test: `tests/biome_dashboard/test_settings_asset_names.gd`

- [ ] **Step 1: Write the failing test**

Create `tests/biome_dashboard/test_settings_asset_names.gd`:
```gdscript
## Verifies the asset-names setting default + getter/setter on SettingsManager.
extends RefCounted

const SM := preload("res://scripts/core/settings_manager.gd")


func run() -> Dictionary:
    var failures: Array[String] = []
    var passed := 0

    var sm: Object = SM.new()

    # Default ist AUS.
    if sm.get_show_asset_names_on_hover() == false: passed += 1
    else: failures.append("default should be false, got %s" % sm.get_show_asset_names_on_hover())

    # Setter wirkt.
    sm.set_show_asset_names_on_hover(true)
    if sm.get_show_asset_names_on_hover() == true: passed += 1
    else: failures.append("after set(true) should be true")

    sm.free()
    return {"passed": passed, "failed": failures.size(), "failures": failures}
```

> Der Test instanziiert das Script direkt (nicht den Autoload). `set_show_asset_names_on_hover` ruft intern `save_settings()` — das schreibt `user://settings.cfg` headless harmlos. Kein Roundtrip-Read nötig, da `save_settings()`/`load_settings()` ein erprobtes Muster sind.

- [ ] **Step 2: Run test to verify it fails**

Run the suite command. Expected: FAIL — `get_show_asset_names_on_hover` nicht vorhanden (`Invalid call`).

- [ ] **Step 3: Write minimal implementation**

In `scripts/core/settings_manager.gd`, nach `var _show_damage_numbers: bool = true` (Z.45) neue Zeile:
```gdscript
var _show_asset_names_on_hover: bool = false
```

Nach dem `get_show_damage_numbers`-Getter (Z.130-131) ergänzen:
```gdscript
func get_show_asset_names_on_hover() -> bool:
	return _show_asset_names_on_hover
```

Nach dem `set_show_damage_numbers`-Setter ergänzen:
```gdscript
func set_show_asset_names_on_hover(val: bool) -> void:
	_show_asset_names_on_hover = val
	save_settings()
```

In der Load-Funktion (bei den anderen `cfg.get_value("settings", …)`-Zeilen, ~Z.287) ergänzen:
```gdscript
	_show_asset_names_on_hover = bool(cfg.get_value("settings", "show_asset_names_on_hover", false))
```

In der Save-Funktion (bei den anderen `cfg.set_value("settings", …)`-Zeilen, ~Z.323) ergänzen:
```gdscript
	cfg.set_value("settings", "show_asset_names_on_hover", _show_asset_names_on_hover)
```

> Exakte Funktionsnamen/Zeilen vor dem Edit per `grep -n "set_show_damage_numbers\|cfg.set_value(\"settings\"\|cfg.get_value(\"settings\"" scripts/core/settings_manager.gd` verifizieren — die Anker stammen aus der Code-Analyse, nicht raten.

- [ ] **Step 4: Run test to verify it passes**

Run the suite command. Expected: PASS — keine `FAIL:`-Zeile für `test_settings_asset_names.gd` (2 passed).

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/core/settings_manager.gd tests/biome_dashboard/test_settings_asset_names.gd
git commit -m "feat(settings): persist show_asset_names_on_hover (default off)"
```

---

## Task 4: Loc-Key + project.godot Input-Action

Reine Daten-/Config-Edits, kein automatisierter Test (manuelle Verifikation am Ende).

**Files:**
- Modify: `scripts/core/loc.gd` (nach der `OPT_DESC_DMG_NUMBERS`-Zeile, ~Z.121)
- Modify: `project.godot` ([input], nach dem `pause`-Block ~Z.104)

- [ ] **Step 1: Loc-Key ergänzen**

In `scripts/core/loc.gd`, direkt nach der `"OPT_DESC_DMG_NUMBERS"`-Zeile einfügen:
```gdscript
	"OPT_DESC_ASSET_NAMES":  {"de": "Asset-Namen beim Hover anzeigen", "en": "Show asset names on hover",   "fr": "Afficher les noms au survol",  "it": "Mostra nomi al passaggio",     "es": "Mostrar nombres al pasar"},
```

- [ ] **Step 2: Input-Action ergänzen**

In `project.godot`, im `[input]`-Abschnitt direkt nach dem schließenden `}` des `pause`-Blocks einfügen:
```
inspect_freeze={
"deadzone": 0.5,
"events": [Object(InputEventKey,"resource_local_to_scene":false,"resource_name":"","device":-1,"window_id":0,"alt_pressed":false,"shift_pressed":false,"ctrl_pressed":false,"meta_pressed":false,"pressed":false,"keycode":0,"physical_keycode":80,"key_label":0,"unicode":112,"location":0,"echo":false,"script":null)
]
}
```

- [ ] **Step 3: Verifizieren, dass das Projekt lädt**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://scripts/core/loc.gd
```
Expected: kein Parse-Fehler. Zusätzlich Suite erneut laufen lassen (keine neuen Fehler).

- [ ] **Step 4: Commit**

```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/core/loc.gd project.godot
git commit -m "feat(hover): add OPT_DESC_ASSET_NAMES loc key + inspect_freeze input (P)"
```

---

## Task 5: MMCOptions — Toggle in Gameplay-Tab + Bridge

**Files:**
- Modify: `options/MMCOptions.gd` (settings-Dict ~Z.71, `_build_gameplay` ~Z.483, `_pull_from_settings_manager` ~Z.213, `_on_internal_settings_changed` ~Z.242)

Kein automatisierter UI-Test (Custom-Harness deckt UI nicht ab) — manuelle Verifikation in Task 9.

- [ ] **Step 1: settings-Dict erweitern**

In `options/MMCOptions.gd` die `settings`-Dictionary-Deklaration: in der Zeile mit `"colorblind"` … `"vfx_alpha": 1.0,` den Eintrag ergänzen (gleiche Zeile oder neue Zeile davor):
```gdscript
	"show_asset_names_on_hover": false,
```
(Reihenfolge im Dict ist egal; sauber direkt nach `"show_damage_numbers": true,`.)

- [ ] **Step 2: Toggle-Row in `_build_gameplay()`**

In `_build_gameplay()` direkt nach der `Damage Numbers`-Zeile einfügen:
```gdscript
	_toggle_row("Asset Names on Hover", Loc.t("OPT_DESC_ASSET_NAMES"), "show_asset_names_on_hover")
```

- [ ] **Step 3: Bridge pull (SettingsManager → UI)**

In `_pull_from_settings_manager()` nach der `settings["show_damage_numbers"] = …`-Zeile einfügen:
```gdscript
	settings["show_asset_names_on_hover"] = SettingsManager.get_show_asset_names_on_hover()
```

- [ ] **Step 4: Bridge push (UI → SettingsManager)**

In `_on_internal_settings_changed()` nach der `SettingsManager.set_show_damage_numbers(…)`-Zeile einfügen:
```gdscript
	SettingsManager.set_show_asset_names_on_hover(bool(s.get("show_asset_names_on_hover", false)))
```

- [ ] **Step 5: Parse-Check + Commit**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://options/MMCOptions.gd
```
Expected: kein Parse-Fehler.
```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add options/MMCOptions.gd
git commit -m "feat(options): add Asset Names on Hover toggle to gameplay tab"
```

---

## Task 6: Spielername — get_display_name() am Player

**Files:**
- Modify: `scripts/characters/character_controller.gd` (Methode ergänzen; Gruppen-Add ist Z.48)

- [ ] **Step 1: Methode hinzufügen**

In `scripts/characters/character_controller.gd` eine neue Methode ergänzen (am Ende der Datei oder bei den anderen public Methoden):
```gdscript
## Liefert den Anzeigenamen des Spielers für das Hover-Name-Feature.
func get_display_name() -> String:
	if GameManager and GameManager.selected_character:
		var n := str(GameManager.selected_character.character_name)
		if n != "":
			return n
	return "Player"
```

- [ ] **Step 2: Parse-Check + Commit**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://scripts/characters/character_controller.gd
```
Expected: kein Parse-Fehler.
```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/characters/character_controller.gd
git commit -m "feat(hover): player exposes get_display_name (character name)"
```

---

## Task 7: MMCHud — Cursor-Label + Inspect-Indikator + API

**Files:**
- Modify: `hud/MMCHud.gd` (Nodes im `_ready()` erzeugen, API-Methoden ergänzen)

Label/Indikator werden im Code als Kinder von `$Root` erzeugt (keine fragile .tscn-Bearbeitung).

- [ ] **Step 1: Member-Variablen + Setup**

In `hud/MMCHud.gd` bei den `@onready`-Vars ergänzen:
```gdscript
var _hover_name_label: Label
var _inspect_label: Label
```

Eine Setup-Funktion ergänzen und am Ende von `_ready()` aufrufen (`_ready()` per `grep -n "func _ready" hud/MMCHud.gd` finden; Aufruf `_setup_hover_ui()` als letzte Zeile dort einfügen):
```gdscript
func _setup_hover_ui() -> void:
	_hover_name_label = Label.new()
	_hover_name_label.name = "HoverNameLabel"
	_hover_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hover_name_label.visible = false
	_hover_name_label.z_index = 100
	_hover_name_label.add_theme_color_override("font_color", C_SECONDARY)
	_hover_name_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_hover_name_label.add_theme_constant_override("outline_size", 6)
	root.add_child(_hover_name_label)

	_inspect_label = Label.new()
	_inspect_label.name = "InspectIndicator"
	_inspect_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_inspect_label.visible = false
	_inspect_label.text = "⏸ INSPECT"
	_inspect_label.add_theme_color_override("font_color", C_PRIMARY)
	_inspect_label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	_inspect_label.add_theme_constant_override("outline_size", 6)
	_inspect_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_inspect_label.position = Vector2(0, 24)
	root.add_child(_inspect_label)
```

- [ ] **Step 2: Öffentliche API**

In `hud/MMCHud.gd` ergänzen:
```gdscript
## Zeigt den Asset-Namen am Cursor (screen_pos in Viewport-Koordinaten).
func show_hover_name(text: String, screen_pos: Vector2) -> void:
	if _hover_name_label == null:
		return
	_hover_name_label.text = text
	var offset := Vector2(14, 14)
	var pos := screen_pos + offset
	var vp := get_viewport().get_visible_rect().size
	var lbl_size := _hover_name_label.get_minimum_size()
	pos.x = clampf(pos.x, 0.0, maxf(0.0, vp.x - lbl_size.x))
	pos.y = clampf(pos.y, 0.0, maxf(0.0, vp.y - lbl_size.y))
	_hover_name_label.position = pos
	_hover_name_label.visible = true


func hide_hover_name() -> void:
	if _hover_name_label:
		_hover_name_label.visible = false


func set_inspect_active(active: bool) -> void:
	if _inspect_label:
		_inspect_label.visible = active
```

- [ ] **Step 3: Parse-Check + Commit**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://hud/MMCHud.gd
```
Expected: kein Parse-Fehler.
```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add hud/MMCHud.gd
git commit -m "feat(hud): hover-name label + inspect indicator API"
```

---

## Task 8: HoverNameProbe + arena_main-Verkabelung

**Files:**
- Create: `scripts/systems/hover_name_probe.gd`
- Modify: `scripts/arena_main.gd` (Probe in `_ready` instanziieren; `_unhandled_input` ~Z.685 erweitern)

- [ ] **Step 1: Probe-Script schreiben**

Create `scripts/systems/hover_name_probe.gd`:
```gdscript
## HoverNameProbe — pollt die Maus, findet das Objekt darunter (Physics Point Query)
## und treibt das HUD-Cursor-Label. Hält außerdem den Inspect-Freeze-State (Taste P).
## Läuft auch bei get_tree().paused (PROCESS_MODE_ALWAYS).
extends Node2D

const Resolver := preload("res://scripts/systems/hover_name_resolver.gd")

const _RELEVANT_GROUPS := ["player", "boss", "enemy", "pickup", "projectile", "decoration"]
const _DECO_FALLBACK_RADIUS := 48.0

var _hud: MMCHud
var inspect_active: bool = false


func setup(hud: MMCHud) -> void:
	_hud = hud


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _process(_dt: float) -> void:
	var enabled := inspect_active or (SettingsManager and SettingsManager.get_show_asset_names_on_hover())
	if not enabled:
		if _hud:
			_hud.hide_hover_name()
		return

	var world_pos := get_global_mouse_position()
	var target := _entity_under_cursor(world_pos)
	if target == null:
		target = _nearest_decoration(world_pos)

	if target == null:
		if _hud:
			_hud.hide_hover_name()
		return

	var name_text := Resolver.resolve_display_name(target)
	if name_text == "" or _hud == null:
		if _hud:
			_hud.hide_hover_name()
		return
	_hud.show_hover_name(name_text, get_viewport().get_mouse_position())


## Point Query an der Mausposition; liefert den höchstpriorisierten Entity-Root.
func _entity_under_cursor(world_pos: Vector2) -> Node:
	var space := get_world_2d().direct_space_state
	var params := PhysicsPointQueryParameters2D.new()
	params.position = world_pos
	params.collide_with_areas = true
	params.collide_with_bodies = true
	params.collision_mask = 0xFFFFFFFF
	var hits := space.intersect_point(params, 32)
	var entities: Array = []
	for h in hits:
		var c: Object = h.get("collider")
		if c is Node:
			entities.append(_entity_root(c as Node))
	return Resolver.pick_best(entities)


## Klettert von einem Collider zum sinnvollen Entity-Root (Gruppe/enemy_data/meta).
func _entity_root(c: Node) -> Node:
	var n: Node = c
	while n != null:
		if n.has_method("get_display_name") or n.get("enemy_data") != null or n.has_meta("display_name"):
			return n
		for g in _RELEVANT_GROUPS:
			if n.is_in_group(g):
				return n
		n = n.get_parent()
	return c


## Fallback für rein visuelle Deko ohne Collision.
func _nearest_decoration(world_pos: Vector2) -> Node:
	if not DecorationQueryCache:
		return null
	var best: Node2D = null
	var best_d := _DECO_FALLBACK_RADIUS
	for d in DecorationQueryCache.get_decorations():
		if not is_instance_valid(d):
			continue
		var dist := d.global_position.distance_to(world_pos)
		if dist < best_d:
			best_d = dist
			best = d
	return best


# ── Inspect-Freeze API (von arena_main aufgerufen) ─────────────────
func toggle_inspect() -> void:
	if not inspect_active:
		if GameManager and GameManager.is_paused:
			return                      # nicht starten, wenn schon Menü-pausiert
		inspect_active = true
		get_tree().paused = true
	else:
		exit_inspect()
		return
	if _hud:
		_hud.set_inspect_active(true)


func exit_inspect() -> void:
	if not inspect_active:
		return
	inspect_active = false
	get_tree().paused = false
	if _hud:
		_hud.set_inspect_active(false)


func is_inspect_active() -> bool:
	return inspect_active
```

- [ ] **Step 2: Probe in arena_main instanziieren**

In `scripts/arena_main.gd`: Member-Variable bei den anderen Vars ergänzen:
```gdscript
var _hover_probe: Node2D
```

In `_ready()` (per `grep -n "func _ready" scripts/arena_main.gd` finden) am Ende ergänzen (HUD-Pfad ist `UI/HUD` laut arena_main.tscn; defensiv über `find_child`):
```gdscript
	_hover_probe = preload("res://scripts/systems/hover_name_probe.gd").new()
	_hover_probe.name = "HoverNameProbe"
	add_child(_hover_probe)
	var hud_node := find_child("HUD", true, false)
	if hud_node and hud_node is MMCHud:
		_hover_probe.setup(hud_node)
```

- [ ] **Step 3: P/ESC-Routing in `_unhandled_input`**

Die bestehende `_unhandled_input`-Funktion (Z.685-691) ersetzen durch:
```gdscript
func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"inspect_freeze"):
		if _hover_probe:
			_hover_probe.toggle_inspect()
		return
	if event.is_action_pressed(&"pause"):
		if _hover_probe and _hover_probe.is_inspect_active():
			_hover_probe.exit_inspect()
			return
		if GameManager:
			if GameManager.is_paused:
				GameManager.resume_game()
			else:
				GameManager.pause_game()
```

- [ ] **Step 4: Parse-Check**

Run:
```bash
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://scripts/systems/hover_name_probe.gd
godot --headless --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle --check-only --script res://scripts/arena_main.gd
```
Expected: kein Parse-Fehler. Suite erneut laufen lassen — alle bisherigen Tests weiter grün.

- [ ] **Step 5: Commit**

```bash
cd /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle
git add scripts/systems/hover_name_probe.gd scripts/arena_main.gd
git commit -m "feat(hover): HoverNameProbe + arena P/ESC routing for inspect-freeze"
```

---

## Task 9: Manuelle In-Game-Verifikation

**Files:** keine (Verifikation).

- [ ] **Step 1: Spiel starten, Optionen prüfen**

Spiel starten (`godot --path /home/itiger013/MMC/busy-cohen-2ef493/meat-machine-cycle`), Optionen → Gameplay öffnen.
Erwartet: Toggle „Asset Names on Hover" sichtbar, default **OFF**, Beschreibung lokalisiert (de: „Asset-Namen beim Hover anzeigen").

- [ ] **Step 2: Toggle AN → Hover testen**

Toggle anschalten, Arena betreten. Maus über Gegner / Spieler / Deko / Pickup / Projektil bewegen.
Erwartet: Name erscheint am Cursor (Gegner = `display_name`, Spieler = Charaktername, Rest = Meta- oder humanisierter Node-Name). Label klebt am Cursor, wird am Rand geclamped.

- [ ] **Step 3: Toggle AUS → kein Hover-Name**

Erwartet: bei deaktiviertem Toggle erscheint im normalen Spiel kein Name.

- [ ] **Step 4: Inspect-Freeze (P)**

Im Spiel **P** drücken (Toggle egal, auch AUS).
Erwartet: Spiel friert ein (kein Pausenmenü!), „⏸ INSPECT" oben sichtbar, Namen erscheinen beim Hovern. **P** erneut → weiter. Im Inspect **ESC** → beendet Inspect (öffnet **nicht** das Pausenmenü). ESC ohne Inspect → normales Pausenmenü wie bisher.

- [ ] **Step 5: Settings-Persistenz**

Toggle AN, Spiel beenden, neu starten → Toggle weiterhin AN (`user://settings.cfg`).

- [ ] **Step 6: Optionale Namensverfeinerung (nur bei unschönen Fallback-Namen)**

Falls Pickups/Projektile/Deko hässliche Node-Namen zeigen: an den Spawn-Stellen `set_meta("display_name", "<schöner Name>")` setzen. Spawn-Stellen finden:
```bash
grep -rn "add_to_group(\"pickup\"\|add_to_group(\"projectile\"\|add_to_group(&\"pickup\"\|add_to_group(&\"projectile\"" scripts/
grep -rn "instantiate()" scripts/rooms/arena_room_decorator.gd
```
Die tatsächlichen Gruppennamen für Pickups/Projektile hier verifizieren und ggf. in `HoverNameResolver._GROUP_PRIORITY` / `HoverNameProbe._RELEVANT_GROUPS` ergänzen, falls sie abweichen (z.B. `"loot"`, `"gem"`, `"enemy_projectile"`). Commit nur, wenn etwas geändert wurde.

- [ ] **Step 7: PMTool-Task schließen**

Done-Column-ID ermitteln und Task `7c39fa6c-8e24-4594-9b58-c9476d17724e` nach Done verschieben (pmtool-Skill, Schritt 3).

---

## Self-Review-Notiz (Plan-Autor)

- **Spec-Coverage:** Erkennung (T8/A), alle Asset-Typen via Resolver-Kette (T1/T2/T6), Toggle in Gameplay-Optionen + Persistenz (T3/T5), default AUS (T3), Spielername (T6), Label am Cursor + Clamping (T7), Inspect-Freeze P + ESC-Interplay + kein Pausenmenü (T8), Indikator (T7/T8), Loc-Beschreibung ×5 (T4). Alle Spec-Punkte abgedeckt.
- **Offene Verifikation zur Laufzeit:** exakte Gruppennamen für Pickups/Projektile (T9.6); `is_in_group()` außerhalb des Trees (T2-Test deckt das ab).
- **Typkonsistenz:** `show_hover_name/hide_hover_name/set_inspect_active` (HUD), `setup/toggle_inspect/exit_inspect/is_inspect_active` (Probe), `get_show_asset_names_on_hover/set_…` (SettingsManager), `humanize/resolve_display_name/pick_best/priority_for` (Resolver) — über Tasks hinweg einheitlich verwendet.

# Biom 01 — Spritesheets, Elites & VFX Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Neue 3×3 256px Spritesheets in alle Biom-01-Szenen einbauen, HR-Tribunal-Elites in Arena-Spawn-Tabellen verdrahten und fehlende VFX implementieren.

**Architecture:** Alle Trash/Elite/Boss-Szenen bekommen die neuen `of_*_3x3_256.png`-Sheets via `hover_loop_sprite.gd` (Ausnahme: Patch Tuesday bleibt auf eigenem Script mit aktualisierten Frame-Counts, Boss-Scenes behalten script-gesteuerte Animation). HR-Tribunal wird als reguläre Elite-Gruppe in `ENDLESS_ELITE_TYPES` eingetragen. VFX werden inline per GDScript-Tween oder GPUParticles2D realisiert — kein neuer Shader.

**Tech Stack:** Godot 4, GDScript, hover_loop_sprite.gd, Line2D, GPUParticles2D, Tween API

---

## Bereits implementiert — kein Action Required

| Enemy | VFX |
|-------|-----|
| HR Manager | Glitch-Shader-Material auf Sprite |
| Compliance Officer | Pulsende dunkelblaue Dome (inline _ComplianceDome-Klasse) |
| Performance Reviewer | 3 Telegraph-Laserlinien verengen sich vor Burst-Schuss |
| Printer Jam | Toner-Puddles P2+P3, Sog, Patch-Tuesday-Spawn |
| Abteilungsleiter | Speed-Eskalation (110→340→480), Sprite-Streckung bei Charge |
| CEO Mech | Phase-Glow-Shader, Laser-Sweep, Goldbar-Salve |

---

## File Map

**Modify (Szenen):**
- `scenes/enemies/01_office/cubicle_drone.tscn`
- `scenes/enemies/01_office/corpo_drone.tscn`
- `scenes/enemies/01_office/clipboard_karen.tscn`
- `scenes/enemies/01_office/corpo_agent.tscn`
- `scenes/enemies/01_office/firewall.tscn`
- `scenes/enemies/01_office/spam_bot.tscn`
- `scenes/enemies/01_office/patch_tuesday.tscn`
- `scenes/enemies/01_office/hr_manager.tscn`
- `scenes/enemies/01_office/compliance_officer.tscn`
- `scenes/enemies/01_office/performance_reviewer.tscn`
- `scenes/enemies/01_office/printer_jam_boss.tscn`
- `scenes/enemies/01_office/abteilungsleiter_boss.tscn`
- `scenes/enemies/01_office/ceo_mech.tscn`

**Modify (Scripts):**
- `scripts/enemies/patch_tuesday_sprite.gd` — COLS/ROWS/TOTAL_FRAMES 4×4→3×3
- `scripts/enemies/ceo_mech.gd` — WALK_TOTAL_FRAMES + WALK_FRAME_ORDER für 3×3
- `scripts/arena_main.gd` — HR-Tribunal in ENEMY_SCENES + ENDLESS_ELITE_TYPES

**Create (Scripts für neue VFX):**
- `scripts/enemies/vfx/cubicle_drone_wobble.gd` — Y-Bobble-Tween
- `scripts/enemies/vfx/corpo_drone_trail.gd` — Line2D-Spur
- `scripts/enemies/spam_bot.gd` — extends EnemyBase, Paper-Shower GPUParticles2D
- `scripts/enemies/corpo_agent.gd` — extends EnemyBase, Afterimage-Clones
- `scripts/enemies/firewall_enemy.gd` — extends EnemyBase, Cyan-Shield-Flash

---

## Task 1: Godot-Import für neue Texturen triggern

**Ziel:** `.import`-Dateien für alle neuen PNGs generieren lassen.

**Files:** Keine Änderung — nur Godot-Command.

- [ ] **Schritt 1: Editor-Import ausführen**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --editor --quit 2>&1 | tail -20
```

Erwartetes Ergebnis: Godot schreibt `.import`-Dateien für alle neuen PNGs in `assets/biomes/01_office/enemies/`. Fehler werden ausgegeben wenn Szenen kaputt sind.

- [ ] **Schritt 2: Import-Dateien prüfen**

```bash
ls assets/biomes/01_office/enemies/trash/*.import
ls assets/biomes/01_office/enemies/elites/*.import
ls assets/biomes/01_office/enemies/bosses/*.import
```

Erwartetes Ergebnis: Für jede neue `.png` eine `.import`-Datei.

---

## Task 2: 7 Trash-Szenen aktualisieren

**Scale-Referenz (biom06):** `pl_akten_zombie_3x3_256.png` → scale `0.2932`. Biom01-Trash soll etwas größer wirken (`0.30`), Firewall etwas massiver (`0.40`).

### 2a: cubicle_drone.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/cubicle_drone.tscn`:

```
# Alte ext_resource (Texture2D) ersetzen:
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_cubicle_drone_3x3_256.png" id="11_sheet"]

# Sprite-Script-Zeile:
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="12_sprite"]

# Sprite-Node-Block (scale, hframes, vframes, script, neue Props):
[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("11_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("12_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true
```

**Löschen:** Den Import von `office_drone_sprite.gd` (altes Script) aus den `[ext_resource]`-Zeilen entfernen wenn nicht mehr referenziert.

- [ ] **Schritt 2: Headless-Verify**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
```

Erwartung: Keine Fehler.

### 2b: corpo_drone.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/corpo_drone.tscn`, Texture und Sprite-Block ersetzen:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_corpo_drone_3x3_256.png" id="9_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true
```

`walk_loop_sprite.gd` aus ext_resources entfernen wenn nicht anderweitig referenziert.

### 2c: clipboard_karen.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/clipboard_karen.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_clipboard_karen_3x3_256.png" id="9_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true
```

### 2d: corpo_agent.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/corpo_agent.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_corpo_agent_3x3_256.png" id="9_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true
```

### 2e: firewall.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/firewall.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_firewall_3x3_256.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="11_sprite"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.40, 0.40)
texture = ExtResource("10_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("11_sprite")
default_flip_h = false
loop_fps = 6.0
pause_when_idle = true
```

### 2f: spam_bot.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/spam_bot.tscn`, `hover_bob_sprite.gd` durch `hover_loop_sprite.gd` ersetzen:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_spam_bot_3x3_256.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="11_sprite"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("10_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("11_sprite")
default_flip_h = true
loop_fps = 8.0
pause_when_idle = false
```

`pause_when_idle = false` weil der Spam Bot schwebt und immer animiert.

### 2g: patch_tuesday.tscn + patch_tuesday_sprite.gd

- [ ] **Schritt 1: Script-Konstanten aktualisieren**

In `scripts/enemies/patch_tuesday_sprite.gd`, Zeilen 8–10:

```gdscript
# ALT:
const WALK_FPS: float = 12.0
const COLS: int = 4
const ROWS: int = 4
const TOTAL_FRAMES: int = 16

# NEU:
const WALK_FPS: float = 8.0
const COLS: int = 3
const ROWS: int = 3
const TOTAL_FRAMES: int = 9
```

- [ ] **Schritt 2: Szene bearbeiten**

In `scenes/enemies/01_office/patch_tuesday.tscn`:

```
# Alte walk_sheet Texture ersetzen:
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/trash/of_trash_patch_tuesday_3x3_256.png" id="9_walk_sheet"]

# Sprite-Node:
[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.30, 0.30)
texture = ExtResource("9_walk_sheet")
script = ExtResource("10_sprite")
```

**Hinweis:** `patch_tuesday_sprite.gd` setzt `hframes`/`vframes` selbst in `_ready()` via `COLS`/`ROWS` — deshalb KEINE `hframes`/`vframes`-Props in der Szene nötig. Die Script-Konstanten steuern alles.

- [ ] **Schritt 3: Headless-Verify**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
```

---

## Task 3: 3 Elite-Szenen aktualisieren

**Scale für Elites:** `0.42` — HR Manager multipliziert per Script mit 1.4 → effektiv `0.588`. HP-Wert gemäß GDD: 600.

### 3a: hr_manager.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/hr_manager.tscn`:

```
# Texture:
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/elites/of_elite_hr_manager_3x3_256.png" id="9_sheet"]
# Sprite-Script:
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

# Root-Node — enemy_category hinzufügen:
[node name="HRManager" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 1
enemy_data = ExtResource("2_data")

# Sprite-Node:
[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.42, 0.42)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true

# HealthComponent:
[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("7_health")
max_hp = 600.0
```

### 3b: compliance_officer.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/compliance_officer.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/elites/of_elite_compliance_officer_3x3_256.png" id="9_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

[node name="ComplianceOfficer" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 1
enemy_data = ExtResource("2_data")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.42, 0.42)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("7_health")
max_hp = 600.0
```

### 3c: performance_reviewer.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/performance_reviewer.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/elites/of_elite_performance_reviewer_3x3_256.png" id="9_sheet"]
[ext_resource type="Script" path="res://scripts/enemies/hover_loop_sprite.gd" id="10_sprite"]

[node name="PerformanceReviewer" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 1
enemy_data = ExtResource("2_data")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.42, 0.42)
texture = ExtResource("9_sheet")
hframes = 3
vframes = 3
frame = 0
script = ExtResource("10_sprite")
default_flip_h = false
loop_fps = 8.0
pause_when_idle = true

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("7_health")
max_hp = 600.0
```

- [ ] **Schritt 2: Headless-Verify + Commit**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
git add scenes/enemies/01_office/hr_manager.tscn scenes/enemies/01_office/compliance_officer.tscn scenes/enemies/01_office/performance_reviewer.tscn
git commit -m "feat(biom01): Elite-Szenen auf neue 3x3-256px-Sheets (HP 600, enemy_category=1)"
```

---

## Task 4: 3 Boss-Szenen aktualisieren

Boss-Scripts steuern ihre Animation selbst (`_boss_sprite.frame` / `_tick_sprite_anim`). Wir tauschen nur Texture + hframes/vframes. Der Boss-Script-Loop `(frame + 1) % (hframes * vframes)` funktioniert automatisch für 3×3=9 Frames.

### 4a: printer_jam_boss.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/printer_jam_boss.tscn`, Texture-Zeile und Sprite-Block:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/bosses/of_boss_printer_jam_3x3_256.png" id="5_tex"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.55, 0.55)
texture = ExtResource("5_tex")
hframes = 3
vframes = 3
```

**Hinweis:** Der Printer Jam Boss ist stationär und hat **keine** `abteilungsleiter_boss.gd`-Stretch-Logik — plain Sprite2D ohne Sprite-Script ist korrekt (Boss-Script controllt Frame direkt).

### 4b: abteilungsleiter_boss.tscn

- [ ] **Schritt 1: Szene bearbeiten**

In `scenes/enemies/01_office/abteilungsleiter_boss.tscn`:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/bosses/of_boss_der_abteilungsleiter_3x3_256.png" id="5_tex"]

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.66, 0.66)
texture = ExtResource("5_tex")
hframes = 3
vframes = 3
```

**Hinweis:** `abteilungsleiter_boss.gd` speichert `_base_sprite_scale = _boss_sprite.scale` in `_ready()` und multipliziert bei Charge — das funktioniert nahtlos mit dem neuen Scale-Wert.

### 4c: ceo_mech.tscn + ceo_mech.gd

Das CEO Mech Script hat hardcoded `WALK_FRAME_ORDER` und `WALK_TOTAL_FRAMES`.

- [ ] **Schritt 1: ceo_mech.gd anpassen**

In `scripts/enemies/ceo_mech.gd`:

```gdscript
# ALT:
const WALK_TOTAL_FRAMES: int = 16
const WALK_FRAME_ORDER: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 13]

# NEU:
const WALK_TOTAL_FRAMES: int = 9
const WALK_FRAME_ORDER: Array[int] = [0, 1, 2, 3, 4, 5, 6, 7, 8]
```

- [ ] **Schritt 2: ceo_mech.tscn bearbeiten**

In `scenes/enemies/01_office/ceo_mech.tscn`, WalkSprite-Block:

```
[ext_resource type="Texture2D" path="res://assets/biomes/01_office/enemies/bosses/of_boss_ceo_mech_3x3_256.png" id="10_walk_sheet"]

[node name="WalkSprite" type="Sprite2D" parent="."]
scale = Vector2(0.80, 0.80)
texture = ExtResource("10_walk_sheet")
hframes = 3
vframes = 3
frame = 0
```

- [ ] **Schritt 3: Headless-Verify + Commit**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
git add scenes/enemies/01_office/ scripts/enemies/ceo_mech.gd scripts/enemies/patch_tuesday_sprite.gd
git commit -m "feat(biom01): alle Gegner auf neue 3x3-256px-Spritesheets umgestellt"
```

---

## Task 5: HR-Tribunal Elites in Arena-Spawn-Tabellen verdrahten

Aktuell sind `hr_manager`, `compliance_officer`, `performance_reviewer` NICHT in `arena_main.gd`. Sie sollen in `ENDLESS_ELITE_TYPES` erscheinen sobald der Endless-Modus (nach finalem Boss) läuft.

**Files:** `scripts/arena_main.gd`

- [ ] **Schritt 1: ENEMY_SCENES erweitern**

In `scripts/arena_main.gd`, `ENEMY_SCENES`-Dict (nach Zeile 19, vor der schließenden `}`):

```gdscript
# In ENEMY_SCENES hinzufügen:
"hr_manager": preload("res://scenes/enemies/01_office/hr_manager.tscn"),
"compliance_officer": preload("res://scenes/enemies/01_office/compliance_officer.tscn"),
"performance_reviewer": preload("res://scenes/enemies/01_office/performance_reviewer.tscn"),
```

- [ ] **Schritt 2: ENDLESS_ELITE_TYPES erweitern**

In `scripts/arena_main.gd`, `ENDLESS_ELITE_TYPES` Array (Zeile ~45):

```gdscript
# ALT:
const ENDLESS_ELITE_TYPES: Array[String] = [
    "abteilungsleiter", "clipboard_karen", "corpo_agent", "printer_elite"
]

# NEU:
const ENDLESS_ELITE_TYPES: Array[String] = [
    "abteilungsleiter", "clipboard_karen", "corpo_agent", "printer_elite",
    "hr_manager", "compliance_officer", "performance_reviewer"
]
```

**Warum kein `boss_ref`?** `TribunalMember.boss_ref` ist null wenn eigenständig gespawnt — alle `if boss_ref and ...`-Guards greifen korrekt, Revive-Mechanik funktioniert dennoch (nur der koordinierende Boss-Tod-Counter fehlt, der ist für Arena-Elites nicht nötig).

- [ ] **Schritt 3: Headless-Verify + Commit**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
git add scripts/arena_main.gd
git commit -m "feat(arena): HR-Tribunal (hr_manager/compliance/performance_reviewer) in ENDLESS_ELITE_TYPES"
```

---

## Task 6: VFX — Cubicle Drone Y-Bobble

**Spec:** "Y-Wobble-Tweening (Bobbing). Blitzt bei Treffer für 2 Frames weiß auf."

Der Treffer-Flash (weiß, 2 Frames) ist via EnemyBase Hit-Flash bereits vorhanden (`enemy_base.gd`). Wir fügen nur das Y-Bobble hinzu.

**File:** Neu: `scripts/enemies/vfx/cubicle_drone_wobble.gd`

- [ ] **Schritt 1: Script erstellen**

```gdscript
extends Node
## Cubicle Drone: Y-Bobble-Tween auf dem Sprite-Node des Parent.

const BOBBLE_HEIGHT: float = 4.0
const BOBBLE_PERIOD: float = 1.2


func _ready() -> void:
    var parent := get_parent()
    if not parent or not parent is Node2D:
        return
    var spr := parent.get_node_or_null("Sprite")
    if not spr or not spr is Node2D:
        return
    var origin: float = (spr as Node2D).position.y
    var tw := create_tween().set_loops().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tw.tween_property(spr, "position:y", origin - BOBBLE_HEIGHT, BOBBLE_PERIOD * 0.5)
    tw.tween_property(spr, "position:y", origin, BOBBLE_PERIOD * 0.5)
```

- [ ] **Schritt 2: Szene einbinden**

In `scenes/enemies/01_office/cubicle_drone.tscn` einen neuen Node hinzufügen:

```
[ext_resource type="Script" path="res://scripts/enemies/vfx/cubicle_drone_wobble.gd" id="13_wobble"]

[node name="YBobble" type="Node" parent="."]
script = ExtResource("13_wobble")
```

- [ ] **Schritt 3: Commit**

```bash
git add scripts/enemies/vfx/cubicle_drone_wobble.gd scenes/enemies/01_office/cubicle_drone.tscn
git commit -m "feat(vfx): Cubicle Drone Y-Bobble-Tween"
```

---

## Task 7: VFX — Corpo Drone Line2D Bewegungsspur

**Spec:** "Hinterlässt einen feinen, transparenten Bewegungsschweif via Line2D."

**File:** Neu: `scripts/enemies/vfx/corpo_drone_trail.gd`

- [ ] **Schritt 1: Script erstellen**

```gdscript
extends Node2D
## Corpo Drone: transparenter Line2D-Bewegungsschweif.
## Fügt Positionen in eine Line2D ein, lässt älteste via Alpha faden.

const MAX_POINTS: int = 12
const TRAIL_COLOR: Color = Color(0.6, 0.8, 1.0, 0.35)
const SAMPLE_DIST_SQ: float = 16.0   # Neue Position erst wenn >4px Bewegung

var _line: Line2D
var _last_pos: Vector2 = Vector2.INF


func _ready() -> void:
    _line = Line2D.new()
    _line.width = 3.0
    _line.default_color = TRAIL_COLOR
    _line.z_index = -1
    add_child(_line)


func _physics_process(_delta: float) -> void:
    var parent := get_parent()
    if not parent or not parent is Node2D:
        return
    var pos: Vector2 = (parent as Node2D).global_position
    if pos.distance_squared_to(_last_pos) < SAMPLE_DIST_SQ:
        return
    _last_pos = pos
    _line.add_point(pos)
    if _line.get_point_count() > MAX_POINTS:
        _line.remove_point(0)
    # Alpha-Gradient: ältester Punkt = unsichtbar, neuester = voll
    var gradient := Gradient.new()
    gradient.colors = [Color(TRAIL_COLOR.r, TRAIL_COLOR.g, TRAIL_COLOR.b, 0.0), TRAIL_COLOR]
    gradient.offsets = [0.0, 1.0]
    _line.gradient = gradient
```

- [ ] **Schritt 2: Szene einbinden**

In `scenes/enemies/01_office/corpo_drone.tscn`:

```
[ext_resource type="Script" path="res://scripts/enemies/vfx/corpo_drone_trail.gd" id="13_trail"]

[node name="Trail" type="Node2D" parent="."]
script = ExtResource("13_trail")
```

- [ ] **Schritt 3: Commit**

```bash
git add scripts/enemies/vfx/corpo_drone_trail.gd scenes/enemies/01_office/corpo_drone.tscn
git commit -m "feat(vfx): Corpo Drone Line2D Bewegungsschweif"
```

---

## Task 8: VFX — Spam Bot Paper-Shower (GPUParticles2D)

**Spec:** "Zerplatzt bei Tod in einen Schauer aus hunderten flachen, weißen Mail-Pixeln via GPUParticles2D."

Der Spam Bot nutzt `enemy_base.gd` als Script. Wir erstellen eine dedizierte Subklasse um den Death-Hook zu implementieren.

**Files:**
- Neu: `scripts/enemies/spam_bot.gd`
- Modify: `scenes/enemies/01_office/spam_bot.tscn` (script Referenz)

- [ ] **Schritt 1: spam_bot.gd erstellen**

```gdscript
class_name SpamBot
extends EnemyBase
## Spam Bot: Bei Tod GPUParticles2D Paper-Shower spawnen.

const PARTICLE_COUNT: int = 80
const SHOWER_LIFETIME: float = 1.4


func _on_died() -> void:
    _spawn_paper_shower()
    super._on_died()


func _spawn_paper_shower() -> void:
    if not is_inside_tree():
        return
    var root := get_tree().current_scene
    if not root:
        return
    var particles := GPUParticles2D.new()
    particles.global_position = global_position
    particles.amount = PARTICLE_COUNT
    particles.lifetime = SHOWER_LIFETIME
    particles.one_shot = true
    particles.explosiveness = 0.95
    particles.z_index = 10
    var mat := ParticleProcessMaterial.new()
    mat.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
    mat.emission_sphere_radius = 8.0
    mat.direction = Vector3(0.0, -1.0, 0.0)
    mat.initial_velocity_min = 60.0
    mat.initial_velocity_max = 180.0
    mat.angular_velocity_min = -360.0
    mat.angular_velocity_max = 360.0
    mat.gravity = Vector3(0.0, 180.0, 0.0)
    mat.scale_min = 1.5
    mat.scale_max = 4.5
    mat.color = Color(1.0, 1.0, 1.0, 0.9)
    mat.color_ramp = _make_fade_gradient()
    particles.process_material = mat
    root.call_deferred("add_child", particles)
    # Auto-cleanup nach Lebensdauer
    var tw := create_tween()
    tw.tween_interval(SHOWER_LIFETIME + 0.2)
    tw.tween_callback(particles.queue_free)


func _make_fade_gradient() -> Gradient:
    var g := Gradient.new()
    g.colors = [Color(1.0, 1.0, 1.0, 0.9), Color(1.0, 1.0, 1.0, 0.0)]
    g.offsets = [0.0, 1.0]
    return g
```

- [ ] **Schritt 2: spam_bot.tscn anpassen**

In `scenes/enemies/01_office/spam_bot.tscn`, Script-Referenz ändern:

```
# ALT:
[ext_resource type="Script" path="res://scripts/enemies/enemy_base.gd" id="1_script"]
# NEU:
[ext_resource type="Script" path="res://scripts/enemies/spam_bot.gd" id="1_script"]

# Root-Node Script-Prop bleibt gleich (zeigt auf id "1_script")
```

- [ ] **Schritt 3: Headless-Verify + Commit**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
git add scripts/enemies/spam_bot.gd scenes/enemies/01_office/spam_bot.tscn
git commit -m "feat(vfx): Spam Bot Paper-Shower GPUParticles2D bei Tod"
```

---

## Task 9: VFX — Corpo Agent Afterimages

**Spec:** "Zieht beim schnellen Laufen dithered Afterimages (Schattenkopien) hinter sich her."

Realisiert via periodisches Spawnen einer kurzlebigen Sprite2D-Kopie am aktuellen Sprite-Transform.

**Files:**
- Neu: `scripts/enemies/corpo_agent.gd`
- Modify: `scenes/enemies/01_office/corpo_agent.tscn`

- [ ] **Schritt 1: corpo_agent.gd erstellen**

```gdscript
class_name CorpoAgent
extends EnemyBase
## Corpo Agent: Afterimage-Clones bei schneller Bewegung (>90 px/s).

const AFTERIMAGE_INTERVAL: float = 0.07
const AFTERIMAGE_LIFETIME: float = 0.22
const AFTERIMAGE_ALPHA: float = 0.35
const SPEED_THRESHOLD: float = 90.0

var _afterimage_timer: float = 0.0


func _physics_process(delta: float) -> void:
    super._physics_process(delta)
    if velocity.length() < SPEED_THRESHOLD:
        return
    _afterimage_timer -= delta
    if _afterimage_timer > 0.0:
        return
    _afterimage_timer = AFTERIMAGE_INTERVAL
    _spawn_afterimage()


func _spawn_afterimage() -> void:
    if not sprite or not is_inside_tree():
        return
    var s := sprite as Sprite2D
    var clone := Sprite2D.new()
    clone.texture = s.texture
    clone.hframes = s.hframes
    clone.vframes = s.vframes
    clone.frame = s.frame
    clone.flip_h = s.flip_h
    clone.global_transform = s.global_transform
    clone.modulate = Color(0.5, 0.7, 1.0, AFTERIMAGE_ALPHA)
    clone.z_index = z_index - 1
    var root := get_tree().current_scene
    if not root:
        return
    root.call_deferred("add_child", clone)
    var tw := create_tween()
    tw.tween_property(clone, "modulate:a", 0.0, AFTERIMAGE_LIFETIME)
    tw.tween_callback(clone.queue_free)
```

- [ ] **Schritt 2: corpo_agent.tscn anpassen**

```
[ext_resource type="Script" path="res://scripts/enemies/corpo_agent.gd" id="1_script"]
```

- [ ] **Schritt 3: Commit**

```bash
git add scripts/enemies/corpo_agent.gd scenes/enemies/01_office/corpo_agent.tscn
git commit -m "feat(vfx): Corpo Agent Afterimage-Clones bei schneller Bewegung"
```

---

## Task 10: VFX — Firewall Cyan Barrikaden-Flash

**Spec:** "Bei Frontaltreffer flackert ein grell-cyanfarbenes, horizontales Barrikaden-Gitter-VFX auf."

Implementierung: Bei jedem Treffer (Hurtbox) kurzes Modulate-Flash. Die "Frontal"-Unterscheidung können wir simplifizieren — jeder Treffer triggert den Flash (Richtungsprüfung würde Hitbox-Layer-Analyse erfordern).

**Files:**
- Neu: `scripts/enemies/firewall_enemy.gd`
- Modify: `scenes/enemies/01_office/firewall.tscn`

- [ ] **Schritt 1: firewall_enemy.gd erstellen**

`EnemyBase._ready()` verbindet `hurtbox.hit_received` bereits intern und ruft `_on_hit_received()` auf — einfach override.

```gdscript
class_name FirewallEnemy
extends EnemyBase
## Firewall: Cyan-Flash bei jedem Treffer.

const FLASH_COLOR: Color = Color(0.0, 1.0, 1.0, 1.0)
const FLASH_DURATION: float = 0.08


func _on_hit_received(_damage: float, _knockback: float, _dir: Vector2, _source: Node) -> void:
    super._on_hit_received(_damage, _knockback, _dir, _source)
    _flash_cyan()


func _flash_cyan() -> void:
    if not sprite:
        return
    var s := sprite as CanvasItem
    if not s:
        return
    var original := s.modulate
    var tw := create_tween()
    tw.tween_property(s, "modulate", FLASH_COLOR, 0.02)
    tw.tween_property(s, "modulate", original, FLASH_DURATION)
```

- [ ] **Schritt 3: firewall.tscn anpassen**

```
[ext_resource type="Script" path="res://scripts/enemies/firewall_enemy.gd" id="1_script"]
```

- [ ] **Schritt 4: Headless-Verify + Commit**

```bash
godot --editor --quit 2>&1 | grep -i "error\|failed" | head -20
git add scripts/enemies/firewall_enemy.gd scenes/enemies/01_office/firewall.tscn
git commit -m "feat(vfx): Firewall Cyan-Flash bei Treffer"
```

---

## Task 11: Gesamtverifikation + Finaler Commit

- [ ] **Schritt 1: Editor-Verifikation**

```bash
cd /home/itiger013/Dokumente/Github/MMC/meat-machine-cycle
godot --editor --quit 2>&1 | grep -i "error\|parse\|failed\|invalid" | head -30
```

Erwartung: Keine Fehler. Alle 13 Szenen laden sauber.

- [ ] **Schritt 2: Import-Dateien zu Git hinzufügen**

```bash
git add assets/biomes/01_office/enemies/trash/*.import
git add assets/biomes/01_office/enemies/elites/*.import
git add assets/biomes/01_office/enemies/bosses/*.import
git status
```

- [ ] **Schritt 3: Memory aktualisieren**

Wenn alles grün: Implementierungs-Status in `memory/project_biome01_spritesheet_update.md` festhalten.

---

## VFX-Status-Übersicht

| Enemy | VFX | Status |
|-------|-----|--------|
| Cubicle Drone | Y-Bobble | Task 6 |
| Corpo Drone | Line2D Trail | Task 7 |
| Hopper Zecke | Squash&Stretch | **SKIP** (kein neues Sheet, in Biom05) |
| Spam Bot | Paper-Shower | Task 8 |
| Corpo Agent | Afterimages | Task 9 |
| Firewall | Cyan-Flash | Task 10 |
| Floating Excel | Boden-Gitter | **P3** (kein neues Sheet) |
| Clipboard Karen | Heal-Laser | **P3** (komplexes Targeting) |
| Healbot Mk.II | Ring-Welle | **P3** (kein neues Sheet) |
| Patch Tuesday | Update-Zone/Ladebalken | **P3** (Explosion-VFX vorhanden) |
| HR Manager | Glitch-Shader | ✓ FERTIG |
| Compliance Officer | Pulsende Kuppel | ✓ FERTIG |
| Performance Reviewer | Targeting-Laser | ✓ FERTIG |
| Printer Jam | Toner-Puddles | ✓ FERTIG (CD-Ringe P3) |
| Abteilungsleiter | Speed/Stretch | ✓ FERTIG |
| CEO Mech | Phase-Glow/Laser | ✓ FERTIG |

---

## Execution Handoff

Plan gespeichert. Zwei Ausführungsoptionen:

**1. Subagent-Driven (empfohlen)** — ein Subagent pro Task, Review zwischen Tasks
**2. Inline** — Tasks in dieser Session, Checkpoint nach jedem Task

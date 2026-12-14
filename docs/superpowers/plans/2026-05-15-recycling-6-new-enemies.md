# Recycling: 6 New Enemies Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Add 6 new trash-mob enemies to Biom 06 (Recycling) per spec in `UMBRA-Notes/DDs/MMC/2026-05-14_biome_06_recycling_enemies.md`.

**Architecture:** Each enemy follows the existing data-driven pattern — `EnemyData.tres` + scene with `EnemyBase` root + `StateMachine` child with state nodes. Three new shared state scripts (`pl_akten_charge`, `pl_ergonomie_dash`, `enemy_looter`). Two helper sub-scenes (toner puddle, mahnschreiben swarm spawner). One small `EnemyData` refactor to support CSV-driven burst params. Asset prep: slice the 3×2 source sheet into 6 single-frame PNGs.

**Tech Stack:** Godot 4, GDScript, ImageMagick (asset slicing).

**Spec source:** [2026-05-14_biome_06_recycling_enemies.md](/home/itiger013/Dokumente/UMBRA-Notes/DDs/MMC/2026-05-14_biome_06_recycling_enemies.md)

**Spec deviations** (documented, agreed during planning):
- `ScrapPickup` scene/group does **not** exist in the project. Scrap is signaled via `EventBus.scrap_gained` directly. Schrott-Räuber's "Looter" mechanic loots **XP gems on the ground** (existing `XPGem` nodes in group `"xp_gem"`) and emits `EventBus.scrap_gained` burst on death instead of physically spawning ScrapPickups.
- `_spawn_aoe_ring` helper from boss code: copy as local helper inside `pl_schrott_raeuber.gd`.

---

## File Structure

### New files (asset + per-enemy)
For each enemy `<id>` in `{pl_akten_zombie, pl_toner_anomalie, pl_festplatten_spucker, pl_ergonomie_reiter, pl_mahnschreiben, pl_schrott_raeuber}`:

- `meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/<id>.png` — sliced single-frame sprite (512×512 from source sheet)
- `meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/<id>.png.import` — Godot import metadata (auto-generated on first editor open)
- `meat-machine-cycle/resources/enemies/06_recycling/<id>_data.tres` — EnemyData
- `meat-machine-cycle/scenes/enemies/06_recycling/<id>.tscn` — Scene
- `meat-machine-cycle/scripts/enemies/<id>.gd` — Script (`extends EnemyBase`)
- `meat-machine-cycle/data/biome_dashboard/enemies/<id>.tres` — Dashboard registry entry

### New shared state scripts
- `meat-machine-cycle/scripts/enemies/states/pl_akten_charge.gd`
- `meat-machine-cycle/scripts/enemies/states/pl_ergonomie_dash.gd`
- `meat-machine-cycle/scripts/enemies/states/enemy_looter.gd`

### New helpers / sub-scenes
- `meat-machine-cycle/scripts/enemies/_helpers/enemy_idle_anim.gd` — static bob tween helper
- `meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_puddle.tscn` + `pl_toner_puddle.gd`
- `meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn` + `pl_mahnschreiben_swarm_spawner.gd`

### Modified
- `meat-machine-cycle/resources/enemy_data.gd` — add `@export var burst_interval: float = 0.12`
- `meat-machine-cycle/scripts/enemies/states/enemy_attack_ranged.gd` — read `burst_count` + `burst_interval` from `EnemyData`
- `meat-machine-cycle/data/enemies.csv` — add 6 rows
- `meat-machine-cycle/scripts/rooms/recycling_arena_main.gd` — preload + spawn 6 new enemies

---

## Phase 0: Asset prep + EnemyData refactor

### Task 0.1: Slice the source sheet into 6 sprites (✅ DONE — verified)

Source: `meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/recycling_enemies2.png` (1536×1024, RGBA).

**Note:** Source sheet is NOT a clean grid — sprites have varying sizes and offsets. Naïve `-crop 512x512` clips wings, feet, and dripping details. Use alpha-based connected-component extraction with 6px padding.

Sprite-to-position mapping (verified via flood-fill on alpha channel + visual inspection):

| Enemy ID | bbox (x0,y0)-(x1,y1) | Cropped size |
|---|---|---|
| `pl_akten_zombie` | (85,50)-(449,458) | 377×421 |
| `pl_toner_anomalie` | (557,65)-(935,443) | 391×391 |
| `pl_festplatten_spucker` | (1027,54)-(1436,457) | 422×416 |
| `pl_ergonomie_reiter` | (63,516)-(395,922) | 345×419 |
| `pl_mahnschreiben` | (483,553)-(994,900) | 524×360 (wide due to wing-span) |
| `pl_schrott_raeuber` | (1064,512)-(1441,927) | 390×428 |

Slicing was performed via a Python+PIL script using alpha>32 mask, 8-px dilation for connectivity, BFS-based connected components, then bounding box of original (non-dilated) foreground per region with 6px padding. Result was visually verified — no clipping.

- [x] **Step 1: Sprites exist** at `meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_<id>.png`. Verify:

```bash
identify meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_akten_zombie.png \
         meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_toner_anomalie.png \
         meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_festplatten_spucker.png \
         meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_ergonomie_reiter.png \
         meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_mahnschreiben.png \
         meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_schrott_raeuber.png
```

Expected sizes per table above.

- [ ] **Step 2: Commit asset slicing**

```bash
git add meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_akten_zombie.png \
        meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_toner_anomalie.png \
        meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_festplatten_spucker.png \
        meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_ergonomie_reiter.png \
        meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_mahnschreiben.png \
        meat-machine-cycle/assets/biomes/06_recycling/enemies/trash/pl_schrott_raeuber.png
git commit -m "chore(assets): slice recycling_enemies2 into 6 trash-mob sprites"
```

### Task 0.1b: Scene sprite scales (informational — applied in Phase 1-6 scenes)

Existing recycling enemies use sprites of 683×683 with `scale = Vector2(0.09, 0.09)` → rendered ≈ 61×61 px. New sprites are smaller (~400px), so they need bigger scales to render at comparable in-game size. Target in-game body ≈ 60-70 px:

| Enemy | Sprite px | `scale` (Vector2) |
|---|---|---|
| `pl_akten_zombie` | 377×421 | (0.16, 0.16) |
| `pl_toner_anomalie` | 391×391 | (0.17, 0.17) |
| `pl_festplatten_spucker` | 422×416 | (0.16, 0.16) |
| `pl_ergonomie_reiter` | 345×419 | (0.17, 0.17) |
| `pl_mahnschreiben` | 524×360 | (0.09, 0.09) (deliberately small flier) |
| `pl_schrott_raeuber` | 390×428 | (0.16, 0.16) |

These scale values are used in the scene definitions in Phase 1-6 below.

### Task 0.2: Add `burst_interval` to EnemyData

**Files:**
- Modify: `meat-machine-cycle/resources/enemy_data.gd:32`

- [ ] **Step 1: Add export**

Replace this block in `enemy_data.gd`:

```gdscript
@export_group("Behavior Params")
@export var heal_amount: float = 0.0
@export var heal_radius: float = 0.0
@export var heal_cooldown: float = 0.0
@export var burst_count: int = 0
@export var projectile_speed: float = 0.0
@export var shield_hp: float = 0.0
@export var suicide_radius: float = 0.0
@export var suicide_damage: float = 0.0
```

…with:

```gdscript
@export_group("Behavior Params")
@export var heal_amount: float = 0.0
@export var heal_radius: float = 0.0
@export var heal_cooldown: float = 0.0
@export var burst_count: int = 0
@export var burst_interval: float = 0.12
@export var projectile_speed: float = 0.0
@export var shield_hp: float = 0.0
@export var suicide_radius: float = 0.0
@export var suicide_damage: float = 0.0
```

- [ ] **Step 2: Refactor `enemy_attack_ranged.gd` to read from EnemyData**

In `meat-machine-cycle/scripts/enemies/states/enemy_attack_ranged.gd`, replace lines 6-9:

```gdscript
var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _burst_count: int = 0
var _burst_timer: float = 0.0
const BURST_SIZE: int = 1
const BURST_INTERVAL: float = 0.12
var _retreat_speed: float = 100.0
```

…with:

```gdscript
var _enemy: EnemyBase
var _attack_timer: float = 0.0
var _burst_count: int = 0
var _burst_timer: float = 0.0
var _retreat_speed: float = 100.0


func _get_burst_size() -> int:
	if _enemy and _enemy.enemy_data and _enemy.enemy_data.burst_count > 0:
		return _enemy.enemy_data.burst_count
	return 1


func _get_burst_interval() -> float:
	if _enemy and _enemy.enemy_data and _enemy.enemy_data.burst_interval > 0.0:
		return _enemy.enemy_data.burst_interval
	return 0.12
```

Then replace `BURST_INTERVAL` (line 43) with `_get_burst_interval()` and `BURST_SIZE` (line 48) with `_get_burst_size()`.

- [ ] **Step 3: Headless boot to verify no parse errors**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "error|fail" | head -20
```

Expected: No errors related to `enemy_data.gd` or `enemy_attack_ranged.gd`. (Pre-existing unrelated errors OK.)

- [ ] **Step 4: Commit**

```bash
git add meat-machine-cycle/resources/enemy_data.gd \
        meat-machine-cycle/scripts/enemies/states/enemy_attack_ranged.gd
git commit -m "refactor(enemies): EnemyData drives burst_count + burst_interval"
```

### Task 0.3: Idle-bob helper

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/_helpers/enemy_idle_anim.gd`

- [ ] **Step 1: Write helper**

```gdscript
## enemy_idle_anim.gd
## Statischer Helper. Erzeugt einen looping Y-Bob-Tween für Single-Frame-Sprites.

class_name EnemyIdleAnim
extends RefCounted


static func start_bob(sprite: Node2D, amplitude: float = 1.5, period: float = 1.0) -> Tween:
	if not sprite or not sprite.is_inside_tree():
		return null
	var base_y := sprite.position.y
	var tween := sprite.create_tween()
	tween.set_loops()
	tween.tween_property(sprite, "position:y", base_y - amplitude, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(sprite, "position:y", base_y, period * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tween
```

- [ ] **Step 2: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/_helpers/enemy_idle_anim.gd
git commit -m "feat(enemies): add idle-bob helper for single-frame sprites"
```

---

## Phase 1: Akten-Zombie (`pl_akten_zombie`)

**Mechanic:** Direction-locked charge. New state `pl_akten_charge` locks direction on entry, doesn't re-home. Falls back to melee on contact.

### Task 1.1: New state script

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/states/pl_akten_charge.gd`

- [ ] **Step 1: Write state**

```gdscript
## pl_akten_charge.gd
## Direction-locked chase. Lockt Richtung beim Enter, kein Re-Homing.
## Exit nach Attack wenn im Range — keinen Idle-Exit (gibt nie auf).

extends State

var _enemy: EnemyBase
var _locked_dir: Vector2 = Vector2.ZERO
var _attack_range: float = 40.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if _enemy:
		_locked_dir = _enemy.get_direction_to_player()
		if _enemy.enemy_data:
			_attack_range = _enemy.enemy_data.attack_range


func physics_update(_delta: float) -> void:
	if not _enemy:
		return
	var dist_sq := _enemy.get_distance_squared_to_player()
	if dist_sq <= _attack_range * _attack_range:
		var sm := get_parent()
		if sm and sm.has_node("Attack"):
			finished.emit("Attack", {})
			return
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 110.0) * _enemy.move_speed_multiplier
	_enemy.velocity = _locked_dir * speed + _enemy.knockback_velocity
	_enemy.move_and_slide()
```

### Task 1.2: EnemyData resource

**Files:**
- Create: `meat-machine-cycle/resources/enemies/06_recycling/pl_akten_zombie_data.tres`

- [ ] **Step 1: Write .tres**

```gdscript
[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_akten_zombie"
display_name = "Der Akten-Zombie"
behavior_type = 0
max_health = 60.0
damage_on_contact = 8.0
move_speed = 110.0
attack_range = 40.0
attack_cooldown = 1.0
experience_value = 4
loot_weight = 1.0
scene_path = "res://scenes/enemies/06_recycling/pl_akten_zombie.tscn"
projectile_scene = null
```

### Task 1.3: Enemy script

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/pl_akten_zombie.gd`

- [ ] **Step 1: Write script**

```gdscript
## pl_akten_zombie.gd
## Direction-locked Charger. Visiert Player beim Sehen an, läuft stur weiter.
## Auf 50% HP: Sprite-Effekt (Papierstrudel) optional — fürs erste plain.

class_name PlAktenZombie
extends EnemyBase


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.5, 1.0)
```

### Task 1.4: Scene

**Files:**
- Create: `meat-machine-cycle/scenes/enemies/06_recycling/pl_akten_zombie.tscn`

- [ ] **Step 1: Write scene file**

```
[gd_scene load_steps=12 format=3 uid="uid://pl_akten_zombie_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_akten_zombie.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_akten_zombie_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/pl_akten_charge.gd" id="5_charge"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_attack_melee.gd" id="6_attack"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="7_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="8_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="9_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_akten_zombie.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/components/hitbox.gd" id="11_hitbox"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 11.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 13.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hit"]
radius = 13.0

[node name="PlAktenZombie" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 0
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.16, 0.16)
texture = ExtResource("10_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("5_charge")

[node name="Attack" type="Node" parent="StateMachine"]
script = ExtResource("6_attack")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("7_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("8_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("9_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="Hitbox" type="Area2D" parent="."]
script = ExtResource("11_hitbox")
source_is_player = false
damage = 8.0
knockback_force = 80.0

[node name="HitboxShape" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("CircleShape2D_hit")
```

### Task 1.5: Headless verification + commit

- [ ] **Step 1: Headless boot**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "pl_akten|error.*akten" | head -10
```

Expected: No errors mentioning `pl_akten_zombie`.

- [ ] **Step 2: Commit**

```bash
git add meat-machine-cycle/scripts/enemies/states/pl_akten_charge.gd \
        meat-machine-cycle/scripts/enemies/pl_akten_zombie.gd \
        meat-machine-cycle/resources/enemies/06_recycling/pl_akten_zombie_data.tres \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_akten_zombie.tscn
git commit -m "feat(enemies): add Akten-Zombie with direction-locked charge"
```

---

## Phase 2: Toner-Anomalie (`pl_toner_anomalie`)

**Mechanic:** Slow chase; periodically drops orange puddle that slows + ticks damage.

### Task 2.1: Toner puddle sub-scene

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/pl_toner_puddle.gd`
- Create: `meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_puddle.tscn`

- [ ] **Step 1: Write puddle script**

```gdscript
## pl_toner_puddle.gd
## Bleibende Toner-Pfütze. Slows + Tick-DMG auf Spieler im Radius.
## Lifetime 4s, dann queue_free.

class_name PlTonerPuddle
extends Area2D

const LIFETIME: float = 4.0
const TICK_INTERVAL: float = 0.5
const TICK_DAMAGE: float = 6.0
const SLOW_MULT: float = 0.5

var _elapsed: float = 0.0
var _tick: float = 0.0
var _player_inside: Node = null


func _ready() -> void:
	z_as_relative = false
	z_index = -1
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _process(delta: float) -> void:
	_elapsed += delta
	if _elapsed >= LIFETIME:
		queue_free()
		return
	if not _player_inside or not is_instance_valid(_player_inside):
		return
	_tick += delta
	if _tick >= TICK_INTERVAL:
		_tick = 0.0
		if _player_inside.has_method("take_damage"):
			_player_inside.take_damage(TICK_DAMAGE, self)


func _on_body_entered(body: Node) -> void:
	if body.is_in_group("player"):
		_player_inside = body
		if "move_speed_multiplier" in body:
			body.move_speed_multiplier *= SLOW_MULT


func _on_body_exited(body: Node) -> void:
	if body == _player_inside:
		if "move_speed_multiplier" in body:
			body.move_speed_multiplier /= SLOW_MULT
		_player_inside = null


func _exit_tree() -> void:
	if _player_inside and is_instance_valid(_player_inside) and "move_speed_multiplier" in _player_inside:
		_player_inside.move_speed_multiplier /= SLOW_MULT
```

- [ ] **Step 2: Write puddle scene**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_puddle.tscn`:

```
[gd_scene load_steps=3 format=3 uid="uid://pl_toner_puddle_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_toner_puddle.gd" id="1_script"]

[sub_resource type="CircleShape2D" id="CircleShape2D_zone"]
radius = 60.0

[node name="PlTonerPuddle" type="Area2D"]
collision_layer = 0
collision_mask = 2
script = ExtResource("1_script")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_zone")

[node name="Visual" type="Sprite2D" parent="."]
modulate = Color(1.0, 0.55, 0.1, 0.55)
```

### Task 2.2: Toner-Anomalie EnemyData, script, scene

- [ ] **Step 1: Write `pl_toner_anomalie_data.tres`**

`meat-machine-cycle/resources/enemies/06_recycling/pl_toner_anomalie_data.tres`:

```
[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_toner_anomalie"
display_name = "Die Toner-Anomalie"
behavior_type = 0
max_health = 110.0
damage_on_contact = 4.0
move_speed = 35.0
attack_range = 40.0
attack_cooldown = 1.5
experience_value = 8
loot_weight = 1.2
scene_path = "res://scenes/enemies/06_recycling/pl_toner_anomalie.tscn"
projectile_scene = null
```

- [ ] **Step 2: Write `pl_toner_anomalie.gd`**

`meat-machine-cycle/scripts/enemies/pl_toner_anomalie.gd`:

```gdscript
## pl_toner_anomalie.gd
## Langsamer Blob. Hinterlässt alle 2.5s eine Toner-Pfütze (Slow + Tick-DMG).

class_name PlTonerAnomalie
extends EnemyBase

const PUDDLE_SCENE := preload("res://scenes/enemies/06_recycling/pl_toner_puddle.tscn")
const PUDDLE_INTERVAL: float = 2.5

var _puddle_timer: float = 1.0


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.0, 1.2)


func _process(delta: float) -> void:
	_puddle_timer -= delta
	if _puddle_timer <= 0.0:
		_puddle_timer = PUDDLE_INTERVAL
		_drop_puddle()


func _drop_puddle() -> void:
	var parent := get_parent()
	if not parent:
		return
	var puddle := PUDDLE_SCENE.instantiate()
	puddle.global_position = global_position
	parent.call_deferred("add_child", puddle)
```

- [ ] **Step 3: Write `pl_toner_anomalie.tscn`**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_anomalie.tscn`:

```
[gd_scene load_steps=12 format=3 uid="uid://pl_toner_anomalie_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_toner_anomalie.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_toner_anomalie_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_chase.gd" id="5_chase"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_attack_melee.gd" id="6_attack"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="7_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="8_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="9_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_toner_anomalie.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/components/hitbox.gd" id="11_hitbox"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 13.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 15.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hit"]
radius = 15.0

[node name="PlTonerAnomalie" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 2
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.17, 0.17)
texture = ExtResource("10_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("5_chase")

[node name="Attack" type="Node" parent="StateMachine"]
script = ExtResource("6_attack")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("7_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("8_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("9_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="Hitbox" type="Area2D" parent="."]
script = ExtResource("11_hitbox")
source_is_player = false
damage = 4.0
knockback_force = 60.0

[node name="HitboxShape" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("CircleShape2D_hit")
```

### Task 2.3: Commit Phase 2

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "toner|puddle" | head -10
```

Expected: No errors.

```bash
git add meat-machine-cycle/scripts/enemies/pl_toner_puddle.gd \
        meat-machine-cycle/scripts/enemies/pl_toner_anomalie.gd \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_puddle.tscn \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_toner_anomalie.tscn \
        meat-machine-cycle/resources/enemies/06_recycling/pl_toner_anomalie_data.tres
git commit -m "feat(enemies): add Toner-Anomalie with slow-puddle drop"
```

---

## Phase 3: Festplatten-Spucker (`pl_festplatten_spucker`)

**Mechanic:** Ranged burst (3 projectiles, 0.15s interval). Uses refactored `enemy_attack_ranged.gd` via `burst_count` + `burst_interval` in `.tres`.

### Task 3.1: EnemyData

**Files:**
- Create: `meat-machine-cycle/resources/enemies/06_recycling/pl_festplatten_spucker_data.tres`

- [ ] **Step 1: Write .tres**

```
[gd_resource type="Resource" script_class="EnemyData" load_steps=3 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]
[ext_resource type="PackedScene" path="res://scenes/weapons/enemy_projectile.tscn" id="2_proj"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_festplatten_spucker"
display_name = "Der Festplatten-Spucker"
behavior_type = 1
max_health = 80.0
damage_on_contact = 7.0
move_speed = 60.0
attack_range = 320.0
attack_cooldown = 2.5
experience_value = 6
loot_weight = 1.0
scene_path = "res://scenes/enemies/06_recycling/pl_festplatten_spucker.tscn"
projectile_scene = ExtResource("2_proj")
burst_count = 3
burst_interval = 0.15
projectile_speed = 220.0
```

### Task 3.2: Script + Scene

- [ ] **Step 1: Write `pl_festplatten_spucker.gd`**

```gdscript
## pl_festplatten_spucker.gd
## Schwerer Robot mit Festplatten-Burst (3x Splitter pro Salve).
## Verhalten kommt aus EnemyData (burst_count, burst_interval) + enemy_attack_ranged.

class_name PlFestplattenSpucker
extends EnemyBase


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 0.8, 1.4)
```

- [ ] **Step 2: Write `pl_festplatten_spucker.tscn`**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_festplatten_spucker.tscn`:

```
[gd_scene load_steps=12 format=3 uid="uid://pl_festplatten_spucker_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_festplatten_spucker.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_festplatten_spucker_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_chase.gd" id="5_chase"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_attack_ranged.gd" id="6_attack"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="7_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="8_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="9_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_festplatten_spucker.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/components/hitbox.gd" id="11_hitbox"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 13.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 15.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hit"]
radius = 15.0

[node name="PlFestplattenSpucker" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 1
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.16, 0.16)
texture = ExtResource("10_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("5_chase")

[node name="Attack" type="Node" parent="StateMachine"]
script = ExtResource("6_attack")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("7_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("8_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("9_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="Hitbox" type="Area2D" parent="."]
script = ExtResource("11_hitbox")
source_is_player = false
damage = 7.0
knockback_force = 80.0

[node name="HitboxShape" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("CircleShape2D_hit")
```

### Task 3.3: Commit Phase 3

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "festplatten" | head -10
git add meat-machine-cycle/scripts/enemies/pl_festplatten_spucker.gd \
        meat-machine-cycle/resources/enemies/06_recycling/pl_festplatten_spucker_data.tres \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_festplatten_spucker.tscn
git commit -m "feat(enemies): add Festplatten-Spucker (ranged 3-burst)"
```

---

## Phase 4: Ergonomie-Reiter (`pl_ergonomie_reiter`)

**Mechanic:** Telegraph (0.5s yellow flash) → Dash (1.2s max, wall-bounces up to 3x) → back to chase.

### Task 4.1: Dash state

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/states/pl_ergonomie_dash.gd`

- [ ] **Step 1: Write state**

```gdscript
## pl_ergonomie_dash.gd
## Telegraph → Dash mit Wall-Bounce → Chase.
## Phases:
##   "telegraph" (0.5s): velocity=0, sprite modulate yellow, kein DMG
##   "dash" (max 1.2s): velocity=dash_dir*DASH_SPEED, bei Wall-Collision reflektieren (max 3 bounces)

extends State

const TELEGRAPH_TIME: float = 0.5
const DASH_MAX_TIME: float = 1.2
const DASH_SPEED: float = 280.0
const MAX_BOUNCES: int = 3

var _enemy: EnemyBase
var _phase: String = "telegraph"
var _phase_timer: float = 0.0
var _dash_dir: Vector2 = Vector2.ZERO
var _bounces: int = 0
var _hitbox: Hitbox = null


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	if not _enemy:
		return
	_hitbox = _enemy.get_node_or_null("Hitbox") as Hitbox
	_phase = "telegraph"
	_phase_timer = 0.0
	_bounces = 0
	_dash_dir = _enemy.get_direction_to_player()
	if _enemy.sprite:
		_enemy.sprite.modulate = Color(1.4, 1.4, 0.4, 1.0)
	if _hitbox:
		_hitbox.set_active(false)


func exit() -> void:
	if _enemy and _enemy.sprite:
		_enemy.sprite.modulate = Color.WHITE
	if _hitbox:
		_hitbox.set_active(false)


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	_phase_timer += delta
	match _phase:
		"telegraph":
			_enemy.velocity = _enemy.knockback_velocity
			_enemy.move_and_slide()
			if _phase_timer >= TELEGRAPH_TIME:
				_phase = "dash"
				_phase_timer = 0.0
				if _enemy.sprite:
					_enemy.sprite.modulate = Color.WHITE
				if _hitbox:
					_hitbox.set_active(true)
		"dash":
			_enemy.velocity = _dash_dir * DASH_SPEED + _enemy.knockback_velocity
			_enemy.move_and_slide()
			var collided := false
			for i in _enemy.get_slide_collision_count():
				var col := _enemy.get_slide_collision(i)
				if col:
					_dash_dir = _dash_dir.bounce(col.get_normal()).normalized()
					collided = true
					break
			if collided:
				_bounces += 1
				if _bounces >= MAX_BOUNCES:
					finished.emit("Chase", {})
					return
			if _phase_timer >= DASH_MAX_TIME:
				finished.emit("Chase", {})
```

### Task 4.2: EnemyData + Script + Scene

- [ ] **Step 1: Write `pl_ergonomie_reiter_data.tres`**

```
[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_ergonomie_reiter"
display_name = "Der Ergonomie-Reiter"
behavior_type = 0
max_health = 100.0
damage_on_contact = 12.0
move_speed = 90.0
attack_range = 60.0
attack_cooldown = 3.5
experience_value = 8
loot_weight = 1.3
scene_path = "res://scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn"
projectile_scene = null
```

- [ ] **Step 2: Write `pl_ergonomie_reiter.gd`**

```gdscript
## pl_ergonomie_reiter.gd
## Zombie auf Bürostuhl. Chase → Dash mit Wall-Bounce → Chase.
## Dash-Cooldown läuft im Chase-State implizit über attack_cooldown.

class_name PlErgonomieReiter
extends EnemyBase

const DASH_TRIGGER_RANGE: float = 280.0
const DASH_COOLDOWN: float = 3.5

var _dash_cooldown: float = 1.0


func _ready() -> void:
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.0, 0.8)


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _dash_cooldown > 0.0:
		_dash_cooldown -= delta
		return
	var dist := get_distance_to_player()
	if dist > 60.0 and dist < DASH_TRIGGER_RANGE:
		var sm := get_node_or_null("StateMachine")
		if sm and sm.has_node("Attack") and sm.state and sm.state.name == "Chase":
			sm.transition_to("Attack", {})
			_dash_cooldown = DASH_COOLDOWN
```

- [ ] **Step 3: Write `pl_ergonomie_reiter.tscn`**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn`:

```
[gd_scene load_steps=12 format=3 uid="uid://pl_ergonomie_reiter_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_ergonomie_reiter.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_ergonomie_reiter_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_chase.gd" id="5_chase"]
[ext_resource type="Script" path="res://scripts/enemies/states/pl_ergonomie_dash.gd" id="6_attack"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="7_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="8_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="9_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_ergonomie_reiter.png" id="10_sheet"]
[ext_resource type="Script" path="res://scripts/components/hitbox.gd" id="11_hitbox"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 12.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 14.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hit"]
radius = 14.0

[node name="PlErgonomieReiter" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 0
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.17, 0.17)
texture = ExtResource("10_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("5_chase")

[node name="Attack" type="Node" parent="StateMachine"]
script = ExtResource("6_attack")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("7_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("8_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("9_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="Hitbox" type="Area2D" parent="."]
script = ExtResource("11_hitbox")
source_is_player = false
damage = 12.0
knockback_force = 140.0

[node name="HitboxShape" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("CircleShape2D_hit")
```

### Task 4.3: Commit Phase 4

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "ergonomie" | head -10
git add meat-machine-cycle/scripts/enemies/states/pl_ergonomie_dash.gd \
        meat-machine-cycle/scripts/enemies/pl_ergonomie_reiter.gd \
        meat-machine-cycle/resources/enemies/06_recycling/pl_ergonomie_reiter_data.tres \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn
git commit -m "feat(enemies): add Ergonomie-Reiter with telegraph→dash→bounce"
```

---

## Phase 5: Mahnschreiben (`pl_mahnschreiben`) + Swarm-Spawner

**Mechanic:** Small homing-flier (slerp toward player). Spawner spawns 4 at a time.

### Task 5.1: EnemyData + Script + Scene

- [ ] **Step 1: Write `pl_mahnschreiben_data.tres`**

```
[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_mahnschreiben"
display_name = "Das Rote Mahnschreiben"
behavior_type = 0
max_health = 12.0
damage_on_contact = 3.0
move_speed = 140.0
attack_range = 30.0
attack_cooldown = 0.5
experience_value = 2
loot_weight = 0.3
scene_path = "res://scenes/enemies/06_recycling/pl_mahnschreiben.tscn"
projectile_scene = null
```

- [ ] **Step 2: Write `pl_mahnschreiben.gd`**

```gdscript
## pl_mahnschreiben.gd
## Homing-Flieger. Slerpt zum Player. Eigenes _physics_process, kein Chase-State.

class_name PlMahnschreiben
extends EnemyBase

const HOMING_TURN_RATE: float = 8.0

var _vel_dir: Vector2 = Vector2.ZERO


func _ready() -> void:
	super._ready()
	_vel_dir = get_direction_to_player()
	if _vel_dir == Vector2.ZERO:
		_vel_dir = Vector2.RIGHT


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if not is_instance_valid(target):
		_find_player()
		return
	var to_player := get_direction_to_player()
	_vel_dir = _vel_dir.slerp(to_player, HOMING_TURN_RATE * delta).normalized()
	var speed: float = (enemy_data.move_speed if enemy_data else 140.0) * move_speed_multiplier
	velocity = _vel_dir * speed + knockback_velocity
	move_and_slide()
	if sprite:
		(sprite as Node2D).rotation = _vel_dir.angle()
```

- [ ] **Step 3: Write `pl_mahnschreiben.tscn`**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben.tscn`:

```
[gd_scene load_steps=10 format=3 uid="uid://pl_mahnschreiben_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_mahnschreiben.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_mahnschreiben_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="5_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="6_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="7_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_mahnschreiben.png" id="8_sheet"]
[ext_resource type="Script" path="res://scripts/components/hitbox.gd" id="9_hitbox"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 7.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 9.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hit"]
radius = 9.0

[node name="PlMahnschreiben" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 0
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.09, 0.09)
texture = ExtResource("8_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("5_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("6_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("7_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")

[node name="Hitbox" type="Area2D" parent="."]
script = ExtResource("9_hitbox")
source_is_player = false
damage = 3.0
knockback_force = 30.0

[node name="HitboxShape" type="CollisionShape2D" parent="Hitbox"]
shape = SubResource("CircleShape2D_hit")
```

### Task 5.2: Swarm spawner

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/pl_mahnschreiben_swarm_spawner.gd`
- Create: `meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn`

- [ ] **Step 1: Write spawner script**

```gdscript
## pl_mahnschreiben_swarm_spawner.gd
## Spawnt 4 Mahnschreiben in 30px-Radius. Gibt sich selbst frei.

class_name PlMahnschreibenSwarmSpawner
extends Node2D

const SWARM_COUNT: int = 4
const SPAWN_RADIUS: float = 30.0
const MAHN_SCENE := preload("res://scenes/enemies/06_recycling/pl_mahnschreiben.tscn")


func _ready() -> void:
	var parent := get_parent()
	if not parent:
		queue_free()
		return
	for i in SWARM_COUNT:
		var enemy := MAHN_SCENE.instantiate()
		var offset := Vector2(randf_range(-SPAWN_RADIUS, SPAWN_RADIUS), randf_range(-SPAWN_RADIUS, SPAWN_RADIUS))
		enemy.global_position = global_position + offset
		parent.call_deferred("add_child", enemy)
	queue_free()
```

- [ ] **Step 2: Write spawner scene**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn`:

```
[gd_scene load_steps=2 format=3 uid="uid://pl_mahn_spawner_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_mahnschreiben_swarm_spawner.gd" id="1_script"]

[node name="PlMahnschreibenSwarmSpawner" type="Node2D"]
script = ExtResource("1_script")
```

### Task 5.3: Commit Phase 5

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "mahnschreiben" | head -10
git add meat-machine-cycle/scripts/enemies/pl_mahnschreiben.gd \
        meat-machine-cycle/scripts/enemies/pl_mahnschreiben_swarm_spawner.gd \
        meat-machine-cycle/resources/enemies/06_recycling/pl_mahnschreiben_data.tres \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben.tscn \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn
git commit -m "feat(enemies): add Mahnschreiben homing-flier + 4-pack swarm spawner"
```

---

## Phase 6: Schrott-Räuber (`pl_schrott_raeuber`) + Looter state

**Mechanic:** Singleton (max 1 active). Loots XP gems on ground. On death: emit scrap-jackpot via `EventBus.scrap_gained`, screen-shake, yellow ring.

### Task 6.1: Looter state

**Files:**
- Create: `meat-machine-cycle/scripts/enemies/states/enemy_looter.gd`

- [ ] **Step 1: Write state**

```gdscript
## enemy_looter.gd
## Generic Looter. Sucht XP-Gems im Radius, sammelt ein (akkumuliert "stolen_value").
## Wenn kein Pickup im Radius: Flee vom Player. Wenn Player zu weit (>1500px): despawn.
## Erwartet, dass Owner-Enemy `stolen_scrap_value: int` als var hat.

extends State

const PICKUP_GROUP: StringName = &"xp_gem"
const SEARCH_INTERVAL: float = 0.5
const PICKUP_REACH: float = 24.0
const PICKUP_SEARCH_RADIUS: float = 600.0
const FLEE_DISTANCE: float = 1500.0
const FLEE_SPEED_MULT: float = 1.4
const LOOT_SPEED_MULT: float = 0.9

var _enemy: EnemyBase
var _target_pickup: Node = null
var _search_timer: float = 0.0


func enter(_previous_state_path: String, _data := {}) -> void:
	_enemy = character as EnemyBase
	_target_pickup = null
	_search_timer = 0.0


func physics_update(delta: float) -> void:
	if not _enemy:
		return
	if _enemy.get_distance_to_player() > FLEE_DISTANCE:
		_enemy.queue_free()
		return
	_search_timer -= delta
	if _search_timer <= 0.0:
		_search_timer = SEARCH_INTERVAL
		_target_pickup = _find_nearest_pickup()
	var speed: float = (_enemy.enemy_data.move_speed if _enemy.enemy_data else 130.0) * _enemy.move_speed_multiplier
	if is_instance_valid(_target_pickup):
		var dir := (_target_pickup.global_position - _enemy.global_position)
		var dist := dir.length()
		if dist <= PICKUP_REACH:
			_consume_pickup(_target_pickup)
			_target_pickup = null
			return
		_enemy.velocity = (dir / maxf(dist, 0.001)) * speed * LOOT_SPEED_MULT + _enemy.knockback_velocity
	else:
		var flee := -_enemy.get_direction_to_player()
		_enemy.velocity = flee * speed * FLEE_SPEED_MULT + _enemy.knockback_velocity
	_enemy.move_and_slide()


func _find_nearest_pickup() -> Node:
	var nodes := _enemy.get_tree().get_nodes_in_group(PICKUP_GROUP)
	var best: Node = null
	var best_dist_sq := PICKUP_SEARCH_RADIUS * PICKUP_SEARCH_RADIUS
	for n in nodes:
		if not (n is Node2D) or not is_instance_valid(n):
			continue
		var d_sq := _enemy.global_position.distance_squared_to((n as Node2D).global_position)
		if d_sq < best_dist_sq:
			best_dist_sq = d_sq
			best = n
	return best


func _consume_pickup(p: Node) -> void:
	if not is_instance_valid(p):
		return
	if "stolen_scrap_value" in _enemy:
		var gain := 1
		if "value" in p:
			gain = maxi(1, int(p.value))
		_enemy.stolen_scrap_value += gain
	p.queue_free()
```

### Task 6.2: Schrott-Räuber EnemyData, script, scene

- [ ] **Step 1: Write `pl_schrott_raeuber_data.tres`**

```
[gd_resource type="Resource" script_class="EnemyData" load_steps=2 format=3]

[ext_resource type="Script" uid="uid://cm5rqsro73jvu" path="res://resources/enemy_data.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"pl_schrott_raeuber"
display_name = "Der Schrott-Räuber"
behavior_type = 0
max_health = 70.0
damage_on_contact = 0.0
move_speed = 130.0
attack_range = 0.0
attack_cooldown = 0.0
experience_value = 15
loot_weight = 0.5
scene_path = "res://scenes/enemies/06_recycling/pl_schrott_raeuber.tscn"
projectile_scene = null
```

- [ ] **Step 2: Write `pl_schrott_raeuber.gd`**

```gdscript
## pl_schrott_raeuber.gd
## Looter. Sammelt XP-Gems ein. Beim Tod: Jackpot — scrap_gained-Burst + Yellow Ring + Hit-Freeze.
## Singleton: max 1 aktiv pro Arena (Anti-Cheese).

class_name PlSchrottRaeuber
extends EnemyBase

static var _active_count: int = 0

const JACKPOT_MULT: int = 3
const JACKPOT_FLOOR: int = 5
const RING_RADIUS: float = 80.0
const RING_COLOR := Color(1.0, 0.85, 0.2, 1.0)
const HIT_FREEZE_MS: int = 50

var stolen_scrap_value: int = 0


func _ready() -> void:
	if _active_count >= 1:
		queue_free()
		return
	_active_count += 1
	super._ready()
	if sprite and sprite is Node2D:
		EnemyIdleAnim.start_bob(sprite as Node2D, 1.2, 1.0)


func _exit_tree() -> void:
	super._exit_tree()
	_active_count = maxi(0, _active_count - 1)


func _on_died() -> void:
	if EventBus:
		EventBus.enemy_killed.emit(self, global_position)
		if is_instance_valid(_last_hit_source) and _last_hit_source.is_in_group("ally"):
			EventBus.ally_enemy_killed.emit()
	var bonus := maxi(JACKPOT_FLOOR, stolen_scrap_value * JACKPOT_MULT)
	if EventBus:
		EventBus.scrap_gained.emit(bonus)
	if ScreenShakeSystem:
		ScreenShakeSystem.hit_freeze(HIT_FREEZE_MS)
	_spawn_jackpot_ring()
	if get_parent():
		var luck: float = 0.0
		var ctrl := target as CharacterController if target is CharacterController else null
		if ctrl and ctrl.stats:
			luck = ctrl.stats.luck
		HealthPickup.try_drop(get_parent(), global_position, luck)
	_spawn_death_vfx()
	_play_death_sound()
	queue_free()


func _spawn_jackpot_ring() -> void:
	var scene_root := get_tree().current_scene
	if not scene_root:
		return
	var ring := Node2D.new()
	scene_root.add_child(ring)
	ring.global_position = global_position
	var line := Line2D.new()
	line.default_color = RING_COLOR
	line.width = 4.0
	line.closed = true
	var points: PackedVector2Array = []
	var segments := 24
	for i in segments:
		var a := TAU * float(i) / float(segments)
		points.append(Vector2(cos(a), sin(a)) * RING_RADIUS)
	line.points = points
	ring.add_child(line)
	var tw := ring.create_tween()
	tw.tween_property(ring, "scale", Vector2(1.6, 1.6), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(line, "modulate:a", 0.0, 0.35)
	tw.tween_callback(ring.queue_free)
```

- [ ] **Step 3: Write `pl_schrott_raeuber.tscn`**

`meat-machine-cycle/scenes/enemies/06_recycling/pl_schrott_raeuber.tscn`:

```
[gd_scene load_steps=11 format=3 uid="uid://pl_schrott_raeuber_01"]

[ext_resource type="Script" path="res://scripts/enemies/pl_schrott_raeuber.gd" id="1_script"]
[ext_resource type="Resource" path="res://resources/enemies/06_recycling/pl_schrott_raeuber_data.tres" id="2_enemy_data"]
[ext_resource type="Script" path="res://scripts/components/state_machine.gd" id="3_sm"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_idle.gd" id="4_idle"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_looter.gd" id="5_loot"]
[ext_resource type="Script" path="res://scripts/enemies/states/enemy_dead.gd" id="6_dead"]
[ext_resource type="Script" path="res://scripts/components/health_component.gd" id="7_health"]
[ext_resource type="Script" path="res://scripts/components/hurtbox.gd" id="8_hurtbox"]
[ext_resource type="Texture2D" path="res://assets/biomes/06_recycling/enemies/trash/pl_schrott_raeuber.png" id="9_sheet"]

[sub_resource type="CircleShape2D" id="CircleShape2D_body"]
radius = 11.0

[sub_resource type="CircleShape2D" id="CircleShape2D_hurt"]
radius = 13.0

[node name="PlSchrottRaeuber" type="CharacterBody2D"]
collision_layer = 4
collision_mask = 5
script = ExtResource("1_script")
enemy_category = 0
enemy_data = ExtResource("2_enemy_data")

[node name="CollisionShape2D" type="CollisionShape2D" parent="."]
shape = SubResource("CircleShape2D_body")

[node name="Sprite" type="Sprite2D" parent="."]
scale = Vector2(0.16, 0.16)
texture = ExtResource("9_sheet")

[node name="StateMachine" type="Node" parent="."]
script = ExtResource("3_sm")

[node name="Idle" type="Node" parent="StateMachine"]
script = ExtResource("4_idle")

[node name="Chase" type="Node" parent="StateMachine"]
script = ExtResource("5_loot")

[node name="Dead" type="Node" parent="StateMachine"]
script = ExtResource("6_dead")

[node name="HealthComponent" type="Node" parent="."]
script = ExtResource("7_health")

[node name="Hurtbox" type="Area2D" parent="."]
collision_layer = 8
collision_mask = 2
script = ExtResource("8_hurtbox")
is_player = false

[node name="HurtboxShape" type="CollisionShape2D" parent="Hurtbox"]
shape = SubResource("CircleShape2D_hurt")
```

**Note:** `Idle` state's exit-transition fires `"Chase"`, which routes to the Looter state node (named "Chase" in this scene). This re-uses the existing Idle→Chase transition without modifying `enemy_idle.gd`.

### Task 6.3: Verify XP-gem group membership

- [ ] **Step 1: Check that XP gems are in group `"xp_gem"`**

```bash
grep -n 'add_to_group\|"xp_gem"' meat-machine-cycle/scripts/pickups/xp_gem.gd 2>&1 | head -5
```

Expected: at least one match for `add_to_group("xp_gem")` or similar. If not present, add it as part of this task:

If missing, edit `meat-machine-cycle/scripts/pickups/xp_gem.gd` `_ready` to call `add_to_group(&"xp_gem")`. Otherwise skip.

### Task 6.4: Commit Phase 6

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "schrott_raeuber|looter" | head -10
git add meat-machine-cycle/scripts/enemies/states/enemy_looter.gd \
        meat-machine-cycle/scripts/enemies/pl_schrott_raeuber.gd \
        meat-machine-cycle/resources/enemies/06_recycling/pl_schrott_raeuber_data.tres \
        meat-machine-cycle/scenes/enemies/06_recycling/pl_schrott_raeuber.tscn \
        meat-machine-cycle/scripts/pickups/xp_gem.gd
git commit -m "feat(enemies): add Schrott-Raeuber looter with jackpot-drop"
```

(Drop the `xp_gem.gd` line from the add list if that file was not modified.)

---

## Phase 7: CSV + Dashboard + Arena wiring

### Task 7.1: Add 6 rows to `enemies.csv`

**Files:**
- Modify: `meat-machine-cycle/data/enemies.csv` (insert after existing `pl_*` rows, alphabetic-ish)

- [ ] **Step 1: Insert rows**

Append these 6 rows (after `pl_schrottsammler,…` line):

```
pl_akten_zombie,Der Akten-Zombie,06_recycling,PATROL_CHASE,60.0,8.0,110.0,40.0,1.0,4,1.0,res://scenes/enemies/06_recycling/pl_akten_zombie.tscn,,,,,,,,,,
pl_ergonomie_reiter,Der Ergonomie-Reiter,06_recycling,PATROL_CHASE,100.0,12.0,90.0,60.0,3.5,8,1.3,res://scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn,,,,,,,,,,
pl_festplatten_spucker,Der Festplatten-Spucker,06_recycling,RANGED_BURST,80.0,7.0,60.0,320.0,2.5,6,1.0,res://scenes/enemies/06_recycling/pl_festplatten_spucker.tscn,res://scenes/weapons/enemy_projectile.tscn,,,,3,220.0,,,,
pl_mahnschreiben,Das Rote Mahnschreiben,06_recycling,PATROL_CHASE,12.0,3.0,140.0,30.0,0.5,2,0.3,res://scenes/enemies/06_recycling/pl_mahnschreiben.tscn,,,,,,,,,,
pl_schrott_raeuber,Der Schrott-Räuber,06_recycling,PATROL_CHASE,70.0,0.0,130.0,0.0,0.0,15,0.5,res://scenes/enemies/06_recycling/pl_schrott_raeuber.tscn,,,,,,,,,,
pl_toner_anomalie,Die Toner-Anomalie,06_recycling,PATROL_CHASE,110.0,4.0,35.0,40.0,1.5,8,1.2,res://scenes/enemies/06_recycling/pl_toner_anomalie.tscn,,,,,,,,,,
```

Note the column count must match the existing 21-column header (`enemy_id,display_name,zone,behavior_type,max_health,damage_on_contact,move_speed,attack_range,attack_cooldown,experience_value,loot_weight,scene_path,projectile_scene_path,heal_amount,heal_radius,heal_cooldown,burst_count,projectile_speed,shield_hp,suicide_radius,suicide_damage`). For `pl_festplatten_spucker`, the `burst_count`=3 and `projectile_speed`=220 go in columns 17 and 18; `burst_interval` is set via .tres only since CSV doesn't have that column yet (out of scope for this plan; .tres values are authoritative).

### Task 7.2: Add 6 dashboard entries

**Files:**
- Create: `meat-machine-cycle/data/biome_dashboard/enemies/pl_*.tres` × 6

- [ ] **Step 1: Inspect existing dashboard format for one existing recycling enemy**

```bash
cat meat-machine-cycle/data/biome_dashboard/enemies/pl_ausgestossener.tres
```

- [ ] **Step 2: Copy + adapt for each new enemy**

Create six new files in `data/biome_dashboard/enemies/` matching the structure of `pl_ausgestossener.tres` but with the new IDs/names. Concretely each file follows the pattern:

```
[gd_resource type="Resource" script_class="EnemyDashboardEntry" load_steps=2 format=3]

[ext_resource type="Script" path="res://addons/biome_dashboard/data/enemy_dashboard_entry.gd" id="1_script"]

[resource]
script = ExtResource("1_script")
enemy_id = &"<id>"
display_name = "<Name>"
zone = "06_recycling"
```

Adapt fields to match `pl_ausgestossener.tres`'s actual properties — if it has more fields, mirror them with the new enemy's values from `enemies.csv`.

### Task 7.3: Wire into `recycling_arena_main.gd`

**Files:**
- Modify: `meat-machine-cycle/scripts/rooms/recycling_arena_main.gd:16-25` (ENEMY_SCENES) and `:204-219` (`_spawn_enemy`)

- [ ] **Step 1: Add preloads to `ENEMY_SCENES`**

Replace the current `ENEMY_SCENES` block (currently includes 3 existing pl_ + 3 umstrukturierung + 3 bosses) with:

```gdscript
const ENEMY_SCENES: Dictionary = {
	"pl_ausgestossener": preload("res://scenes/enemies/06_recycling/pl_ausgestossener.tscn"),
	"pl_schrottsammler": preload("res://scenes/enemies/06_recycling/pl_schrottsammler.tscn"),
	"pl_flickmacher":    preload("res://scenes/enemies/06_recycling/pl_flickmacher.tscn"),
	"pl_akten_zombie":   preload("res://scenes/enemies/06_recycling/pl_akten_zombie.tscn"),
	"pl_toner_anomalie": preload("res://scenes/enemies/06_recycling/pl_toner_anomalie.tscn"),
	"pl_festplatten_spucker": preload("res://scenes/enemies/06_recycling/pl_festplatten_spucker.tscn"),
	"pl_ergonomie_reiter":    preload("res://scenes/enemies/06_recycling/pl_ergonomie_reiter.tscn"),
	"pl_mahnschreiben_swarm": preload("res://scenes/enemies/06_recycling/pl_mahnschreiben_swarm_spawner.tscn"),
	"pl_schrott_raeuber":     preload("res://scenes/enemies/06_recycling/pl_schrott_raeuber.tscn"),
	"ft_umstrukturierung_klein":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_klein.tscn"),
	"ft_umstrukturierung_mittel": preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_mittel.tscn"),
	"ft_umstrukturierung_gross":  preload("res://scenes/enemies/05_fleshtek_lab/ft_umstrukturierung_gross.tscn"),
	"fleischwolf_ki":    preload("res://scenes/enemies/shared/fleischwolf_ki.tscn"),
	"pl_schrottgolem":   preload("res://scenes/enemies/06_recycling/pl_schrottgolem_boss.tscn"),
	"pl_aktenvernichter": preload("res://scenes/enemies/06_recycling/pl_aktenvernichter_boss.tscn"),
}
```

- [ ] **Step 2: Extend `_spawn_enemy` types-array**

Replace the current `_spawn_enemy` function body (the `types` array + selection logic) with:

```gdscript
func _spawn_enemy(_progress: float) -> void:
	if EnemyQueryCache.get_enemies().size() >= MAX_ENEMIES:
		return
	var types: Array[String] = ["pl_ausgestossener", "pl_akten_zombie"]
	if _wave_timer > 20.0:
		types.append("pl_toner_anomalie")
	if _wave_timer > 30.0:
		types.append("pl_schrottsammler")
		types.append("ft_umstrukturierung_klein")
	if _wave_timer > 45.0:
		types.append("pl_festplatten_spucker")
	if _wave_timer > 60.0:
		types.append("ft_umstrukturierung_mittel")
	if _wave_timer > 75.0:
		types.append("pl_mahnschreiben_swarm")
	if _wave_timer > 90.0:
		types.append("pl_flickmacher")
		types.append("pl_ergonomie_reiter")
	if _wave_timer > 120.0:
		types.append("pl_schrott_raeuber")
	if _wave_timer > 150.0:
		types.append("ft_umstrukturierung_gross")
	if _wave_timer > 180.0:
		types.append("pl_schrottsammler")
		types.append("pl_flickmacher")

	var type_name: String = types[randi() % types.size()]
	var scene: PackedScene = ENEMY_SCENES.get(type_name)
	if not scene:
		return
	var enemy: Node = scene.instantiate()
	if RunManager and RunManager.enemy_hp_multiplier != 1.0:
		var hc := enemy.get_node_or_null("HealthComponent") as HealthComponent
		if hc:
			hc.max_hp *= RunManager.enemy_hp_multiplier
	room.add_child(enemy)
	enemy.global_position = _get_spawn_position()
```

### Task 7.4: Commit Phase 7

- [ ] **Step 1: Headless boot + commit**

```bash
cd meat-machine-cycle && godot --headless --quit 2>&1 | grep -iE "error|fail" | grep -iE "recycling|pl_" | head -20
git add meat-machine-cycle/data/enemies.csv \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_akten_zombie.tres \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_toner_anomalie.tres \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_festplatten_spucker.tres \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_ergonomie_reiter.tres \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_mahnschreiben.tres \
        meat-machine-cycle/data/biome_dashboard/enemies/pl_schrott_raeuber.tres \
        meat-machine-cycle/scripts/rooms/recycling_arena_main.gd
git commit -m "feat(recycling): wire 6 new trash mobs into arena + CSV + dashboard"
```

---

## Phase 8: Manual playtest verification

This is **not** a step that runs in CI — it's a human handoff.

- [ ] **Step 1: Open Godot editor, run `main_recycling.tscn`** (or via biome-select UI → Recycling).

- [ ] **Step 2: 6-minute manual playtest. Verify:**
  - All 6 new enemy types appear over time per spawn schedule.
  - No Godot errors in console related to new enemy IDs.
  - Akten-Zombie charges in straight line.
  - Toner-Anomalie drops puddle every ~2.5s; player slowed in puddle.
  - Festplatten-Spucker fires 3-burst.
  - Ergonomie-Reiter telegraphs (yellow flash) then dashes, bounces off walls.
  - Mahnschreiben spawner places 4 letters that home in.
  - Schrott-Räuber appears only as single instance, collects gems if any are around, drops scrap-jackpot on death.

- [ ] **Step 3: File follow-up tasks** for any tuning issues (HP, speed, telegraphs) in PMTool.

---

## Self-Review Notes

- **Spec coverage:** All 6 enemies have tasks. State scripts: 3 new (`pl_akten_charge`, `pl_ergonomie_dash`, `enemy_looter`) — matches spec. Helpers: idle_anim + toner_puddle + mahnschreiben_swarm_spawner — matches spec. EnemyData refactor: `burst_count`/`burst_interval` — matches spec. CSV + dashboard + arena wiring covered in Phase 7. Spec deviation re. `ScrapPickup` documented at top.
- **Placeholder scan:** All code blocks contain complete code. No "TBD"/"implement later" remain.
- **Type consistency:** State names ("Idle", "Chase", "Attack", "Dead") consistent across all scenes. Class names match spec. `stolen_scrap_value` is `int`, matches both state and Räuber script.
- **Known gap:** `data/enemies.csv` has no `burst_interval` column; `.tres` is authoritative. Future task: extend CSV + `import_entity_data.py` if needed.

## Architecture & Technical Design

### endlosmodus architektur

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/endlosmodus_architektur.md`

</details>

﻿# MMC Endlosmodus — Architektur-Dokumentation

Stand: 2026-03-30

---

#### 1. Uebersicht

MMC verwendet zwei Wave-Systeme:

1. **WaveArenaMain** (Biom-Arenen): Zeitgebundene Runs (90-360s), automatisches Ende bei Timer-Ablauf
2. **arena_main.gd** (Kampagne): 9-Minuten-Kampagne mit 3 Boss-Wellen, danach Endless Mode

Beide Systeme teilen sich den gleichen InfiniteArenaFloor fuer das Rendering und die Projektil-/Gegner-Mechaniken.

---

#### 2. Wave-System (WaveArenaMain)

##### 2.1 Klassenstruktur

```
WaveArenaMain (Base)
  |-- kantine_arena_main.gd     Biom 04 — 300s, 18+ Gegner, Chefkoch-Boss
  |-- fleshtek_arena_main.gd    Biom 05 — 300s, 7 Gegner, Betriebsrat-Boss
  |-- recycling_arena_main.gd Biom 06 — 300s, 3 Gegner, kein Boss (pure wave)
  |-- server_biome_arena_main.gd Biom 07 — Boss nach 180s Wave-Phase
  |-- gym_arena_main.gd         Biom 08 — 360s, 16 Gegner, Mini+Boss+AGO
  |-- cloud_arena_main.gd       Biom 09 — Boss nach 240s Wave-Phase
```

##### 2.2 Subklassen-Hooks

Jede Arena implementiert:

| Hook | Return | Pflicht | Zweck |
|------|--------|---------|-------|
| `_get_wave_duration()` | float | Ja | Gesamtdauer der Welle in Sekunden |
| `_get_spawn_interval_start()` | float | Ja | Spawn-Intervall am Anfang (langsam) |
| `_get_spawn_interval_min()` | float | Ja | Spawn-Intervall am Ende (schnell) |
| `_get_enemy_scenes()` | Dictionary | Ja | {name: PackedScene} aller Gegner |
| `_create_floor()` | Node2D | Ja | Floor-Instanz (InfiniteArenaFloor) |
| `_create_decorator()` | ArenaRoomDecorator | Nein | Objekt-Spawning (Kisten, Heals) |
| `_on_arena_ready()` | void | Nein | Post-Setup (Intro-Banner etc.) |
| `_get_wall_top_y()` | float | Nein | Obere Wand Y (-100 default) |
| `_get_wall_bottom_y()` | float | Nein | Untere Wand Y (393 default) |

##### 2.3 Wave-Timer-Mechanik

```
_ready()
  |-- _wave_active = true
  |-- _spawn_timer = _get_spawn_interval_start()

_process(delta)
  |-- if not _wave_active: return
  |-- _wave_timer += delta
  |-- _spawn_timer += delta
  |-- _upgrade_timer += delta
  |
  |-- progress = clamp(_wave_timer / WAVE_DURATION, 0, 1)
  |-- current_interval = lerp(start_interval, min_interval, progress)
  |
  |-- if _spawn_timer >= current_interval:
  |     |-- _spawn_timer = 0
  |     |-- _spawn_enemy(progress)
  |
  |-- if _upgrade_timer >= 30s:
  |     |-- _offer_upgrade()
  |
  |-- if _wave_timer >= WAVE_DURATION:
        |-- _on_wave_complete() --> Victory
```

**Spawn-Intervall-Kurve:**
- t=0: 2.0s (langsam, Aufwaermphase)
- t=50%: 1.4s (Mittelfeld)
- t=100%: 0.8s (Maximum-Druck)
- Formel: `lerpf(start, min, progress)` — lineare Interpolation

##### 2.4 Spawn-Position

**Korridor-Modus (Standard):**
```
Spieler-Position ± (Viewport-Halbe + 80px, +120px) auf der X-Achse
Y: Zufaellig zwischen wall_top + 20 und wall_bottom - 20
```

**Open-Arena (Gym, Cloud, etc.):**
```
Zufaelliger Winkel (0 - TAU)
Distanz: 400-640px (je nach Arena)
Position: Spieler + cos/sin(angle) * dist
```

##### 2.5 Wand-System

```
WALL_TOP_Y:    -100.0 (default)
WALL_BOTTOM_Y:  393.0 (default)    --> 493px Korridor-Hoehe
WALL_HALF_WIDTH: 100,000.0         --> Horizontal unendlich
WALL_THICKNESS:  32.0

Varianten:
- Standard:     -100 bis  393  (493px)
- Kantine:      -420 bis  713  (1133px, Platz fuer Tische)
- recycling:  ±100,000       (Endless, keine Waende)
- CEO:          Keine Waende    (offene 360°-Arena)
```

---

#### 3. Floor-System (InfiniteArenaFloor)

##### 3.1 Tile-Rendering-Pipeline

```
_process(delta)
  |-- Wenn Spieler > 32px bewegt:
        |-- _last_draw_pos = player.position
        |-- queue_redraw()
        |-- _cleanup_cache()

_draw()
  |-- Kamera-Viewport-Grenzen berechnen (zoom-korrigiert)
  |-- col_start/col_end aus cam_x + view_half_w + margin
  |
  |-- if _endless:
  |     |-- row_start/row_end auch aus cam_y + view_half_h
  |     |-- Fuer jede (col, row): _get_tile_endless(col, row)
  |
  |-- else (Korridor):
        |-- row = 0 bis ROW_COUNT-1 (feste 10 Reihen)
        |-- Fuer jede (col, row): _get_tile(col, row)
```

##### 3.2 Tile-Generierung

```
_compute_tile(col, row)
  |-- Zeile 0 / ROW_COUNT-1 --> Edge-Tile (Rand)
  |-- bucket = _tile_bucket(col, row)  --> Hash 0-9
  |-- bucket >= 9 (10%) --> _pick_rare()
  |-- bucket <  9 (90%) --> _pick_main()

_tile_bucket(col, row)
  |-- h = col XOR (row << 16)
  |-- h = ((h >> 16) ^ h) * 0x45d9f3b   (2x Multiply-Shift Hash)
  |-- h = ((h >> 16) ^ h) * 0x45d9f3b
  |-- return abs(h) % 10
```

**Tile-Verteilung pro Subklasse:**

| Floor | Main-Anteil | Rare-Anteil | Rare-Constraint |
|-------|-------------|-------------|-----------------|
| Standard | 90% | 10% | Keine 2 gleichen Rare-Tiles nebeneinander |
| recyclingFloor | 80% (Main_03) + 10% (Main_01/02) | 10% (7 Varianten) | Custom _compute_tile() |
| GymFloor | 80% (5 dark) | 20% (4 chrome/mirror) | bucket >= 8 |
| CloudFloor | 80% (2 cyan/circuit) | 20% (6 glitch/404) | bucket >= 8 |

##### 3.3 Endless vs. Korridor

| Eigenschaft | Korridor | Endless |
|-------------|----------|---------|
| _endless Flag | false | true (height > 10000) |
| Vertikale Tiles | Fixe 10 Reihen (ROW_COUNT) | Dynamisch aus Camera-Y |
| Tile-Groesse | height / 10 | Default 49.3px |
| Cache | Max 2000 Tiles | Max 2000 Tiles |
| Redraw-Trigger | 32px Spieler-Bewegung | 32px Spieler-Bewegung |

##### 3.4 Tile-Cache

```
MAX_CACHE_SIZE: 2000 Eintraege
Key: Vector2i(col, row)

_get_tile(col, row):
  |-- if key in _tile_cache: return cached
  |-- tex = _compute_tile(col, row)
  |-- if cache.size < MAX: cache[key] = tex
  |-- return tex

_cleanup_cache():
  |-- if cache.size > MAX:
        |-- 25% aelteste Eintraege entfernen
```

---

#### 4. Boss-Spawn-Ketten

##### 4.1 Einfach (Server Biome)

```
Wave-Phase (180s) --> Boss spawnt --> Boss stirbt --> Victory
```

##### 4.2 Dreifach-Kette (Gym Arena)

```
Wave startet
  |-- t=120s: Mini-Boss (Betriebspruefer) spawnt
  |-- t=240s: Boss (Fitnessinstruktor) spawnt
  |     |-- EventBus.boss_died --> _on_fitnessinstruktor_died()
  |           |-- await 2.5s
  |           |-- AGO spawnt (Endgame)
  |           |-- EventBus.boss_died --> _on_boss_died()
  |                 |-- _wave_timer = WAVE_DURATION - 3s
  |                 |-- Wave endet in 3s --> Victory
```

##### 4.3 Kampagne → Endless (arena_main.gd)

```
Timer: 0s ──────────────────────────────────────> 540s+
  |
  |-- 0-180s:   Gegner-Wellen (skalieren mit Zeit)
  |-- t=180s:   BOSS-WELLE 1: CEO Mech (1.0x HP)
  |-- 180-360s: Gegner-Wellen (staerker)
  |-- t=360s:   BOSS-WELLE 2: HR Tribunal (1.5x HP)
  |-- 360-540s: Gegner-Wellen (noch staerker)
  |-- t=540s:   BOSS-WELLE 3: Fleischwolf-KI x2 (1.0x HP je)
  |
  |-- Alle 3 Wellen besiegt:
        |-- _start_endless_mode()
        |-- "ENDLESS MODE AKTIVIERT" (orange)
        |
        |-- Alle 40s: _advance_endless_wave()
              |-- Welle 1: +25% HP, -7% Spawn-Intervall
              |-- Welle 2: +50% HP, -14% Spawn-Intervall
              |-- Welle N: +(N*25)% HP, -(N*7)% Spawn-Intervall
              |
              |-- Spawn-Groesse: min(7 + N, 15) Gegner/Welle
              |-- Max Gegner: 90 (statt 69 normal)
              |-- Boden: Intervall = max(0.2, MIN * (1 - N*0.07))
              |
              |-- Spieler stirbt --> Victory (alle Bosse besiegt)
```

---

#### 5. Endless-Mode Skalierung

##### 5.1 Konstanten

| Konstante | Wert | Bedeutung |
|-----------|------|-----------|
| ENDLESS_WAVE_INTERVAL | 40.0s | Zeit zwischen Schwierigkeitsstufen |
| ENDLESS_HP_SCALE_PER_WAVE | 0.25 | +25% HP pro Welle |
| ENDLESS_SPAWN_BOOST_PER_WAVE | 0.07 | -7% Spawn-Intervall pro Welle |
| ENDLESS_MAX_ENEMIES | 90 | Max gleichzeitige Gegner |

##### 5.2 Skalierungstabelle

| Welle | HP-Multiplikator | Spawn-Faktor | Gegner/Welle | Effektives Intervall |
|-------|------------------|--------------|--------------|----------------------|
| 0 | 1.00x | 100% | 7 | 0.50s |
| 1 | 1.25x | 93% | 8 | 0.47s |
| 2 | 1.50x | 86% | 9 | 0.43s |
| 3 | 1.75x | 79% | 10 | 0.40s |
| 5 | 2.25x | 65% | 12 | 0.33s |
| 8 | 3.00x | 44% | 15 (max) | 0.22s |
| 11 | 3.75x | 23% | 15 (max) | 0.20s (floor) |

##### 5.3 HUD-Anzeige

```
Normal:   "03:24" (Countdown)
Endless:  "WELLE 3" (orange, kein Timer)
```

---

#### 6. Sieg- und Niederlage-Bedingungen

| Situation | Trigger | Ergebnis |
|-----------|---------|----------|
| Timer-Ablauf (WaveArenaMain) | _wave_timer >= WAVE_DURATION | Victory Screen |
| Boss getoetat (Server/Cloud) | _on_boss_died() | Victory Screen |
| Boss-Kette komplett (Gym) | AGO stirbt --> _wave_timer near end | Victory Screen |
| Spieler stirbt (normal) | EventBus.player_died | Death Screen |
| Spieler stirbt (Endless) | _on_player_died() | Victory Screen (Survival-Score) |
| Alle Kampagne-Bosse tot | 3 Boss-Wellen besiegt | Endless Mode startet |

---

#### 7. Architektur-Diagramm (Komponentenuebersicht)

```
WaveArenaMain
  |-- player (CharacterBody2D)
  |-- room (Node2D)
  |     |-- Floor (InfiniteArenaFloor / Subklasse)
  |     |-- RoomDecorator (ArenaRoomDecorator)
  |     |-- Walls (StaticBody2D x2)
  |     |-- Enemies (dynamisch spawned)
  |
  |-- UI (CanvasLayer)
  |     |-- HUD (Timer, HP, XP-Bar)
  |     |-- UpgradeSelection (Upgrade-Karten)
  |     |-- PauseMenu
  |
  |-- _upgrade_manager (UpgradeManager)
  |-- _xp_manager (XPManager)
  |-- MusicManager (Autoload)
  |-- EventBus (Autoload)
  |-- RunManager (Autoload)
  |-- MetaProgression (Autoload)
  |-- GameManager (Autoload)
```

---

#### 8. Datenfluss: Spawn bis Tod

```
1. _process() --> _spawn_timer >= interval
2. _spawn_enemy(progress)
   |-- types[] basierend auf _wave_timer Schwellenwerten
   |-- zufaelliger Typ aus types[]
   |-- scene.instantiate()
   |-- RunManager.enemy_hp_multiplier anwenden
   |-- room.add_child(enemy)
   |-- enemy.position = _get_spawn_position()

3. Gegner lebt:
   |-- EnemyBase._physics_process() --> Bewegung / Angriff
   |-- HealthComponent empfaengt Schaden
   |-- bei HP <= 0: HealthComponent.died.emit()
   |     |-- EnemyBase._on_died() --> XP-Drop, Loot
   |     |-- enemy.queue_free()

4. Boss-Interaktion:
   |-- EventBus.boss_died.emit()
   |-- Arena-spezifischer Handler
   |-- Naechster Boss / Wave-Ende / Endless-Start
```

---

#### 9. Konfiguration: Neue Arena hinzufuegen

Checkliste fuer ein neues Biom:

1. Floor-Script: `[biom]_floor.gd` extends InfiniteArenaFloor
   - `_get_tile_config()` oder `_compute_tile()` override
   - Tile-Pfade in consts
2. Arena-Script: `[biom]_arena_main.gd` extends WaveArenaMain
   - Alle Pflicht-Hooks implementieren
   - `_create_floor()` -> Floor-Instanz
   - `_on_arena_ready()` -> Intro-Banner
3. Scene: `scenes/main_[biom].tscn`
   - Gleiche Struktur wie main_server_biome.tscn
   - Nur Script-Pfad aendern
4. Registrierung: `biome_select_controller.gd`
   - BIOME_DATA Dictionary anhaengen
5. Lokalisierung: `loc.gd`
   - BIOME_N_NAME, BIOME_N_SUBTITLE, BIOME_N_DESC

### FleshTek Floor — Tile Generator Architektur

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/architecture_fleshtek_floor.md`

</details>

> Stand: 2026-04-09 · Godot 4.x / GDScript  
> Betrifft: Biom 06 (FleshTek Lab) & Biom 07 (FleshTek Outpost)

---

#### Inhaltsverzeichnis

1. [Überblick](#1-überblick)
2. [Klassen-Hierarchie](#2-klassen-hierarchie)
3. [Scene Tree](#3-scene-tree)
4. [FleshTekFloor — Tile Generation Pipeline](#4-fleshtekfloor--tile-generation-pipeline)
5. [Hash-Funktion & Determinismus](#5-hash-funktion--determinismus)
6. [Zonen-System (Region Clustering)](#6-zonen-system-region-clustering)
7. [Corruption System](#7-corruption-system)
8. [Draw Pipeline](#8-draw-pipeline)
9. [Cache & Performance](#9-cache--performance)
10. [Arena Lifecycle & Boss Waves](#10-arena-lifecycle--boss-waves)
11. [Lab vs. Outpost — Unterschiede](#11-lab-vs-outpost--unterschiede)
12. [Asset-Referenz](#12-asset-referenz)

---

#### 1. Überblick

Das FleshTek-Tile-System erzeugt einen **unendlich scrollenden Boden** ohne TileMap oder TileSet. Stattdessen nutzt `FleshTekFloor` Godots Low-Level `_draw()`-API, um Tiles aus zwei Sprite-Sheets (clean + corrupt) dynamisch um die Kamera herum zu zeichnen.

**Kern-Features:**
- Deterministisches, pseudozufälliges Layout via Custom Hash (`_hash2`)
- 3 Sprite-Sheets: Clean (6 Tiles), Corrupt (3 Tiles), **Rare Detail** (3 Tiles) = **12 Source-Tiles**
- 5×5-Tile Regionen mit dominantem Tile-Typ (Metall/Fleisch/Stein)
- Dynamisches Corruption-System (0%→50% über Spielzeit)
- **Rare-Tiles** (2–5%, steigt mit Corruption) für visuelle Akzente
- Flip-Varianten (H/V) für visuelle Abwechslung → **48 visuelle Varianten** (12×4 Flips)
- Dictionary-Cache mit Auto-Eviction bei >2000 Einträgen

---

#### 2. Klassen-Hierarchie

```mermaid
classDiagram
    class Node2D

    class WaveArenaMain {
        <<class_name>>
        +_wave_timer: float
        +_spawn_timer: float
        +_wave_active: bool
        +player: CharacterBody2D
        +room: Node2D
        +hud_layer: CanvasLayer
        +_ready()
        +_process(delta)
        +_setup_floor()
        +_create_floor() Node2D*
        +_create_decorator() ArenaRoomDecorator*
        +_get_wave_duration() float*
        +_get_enemy_scenes() Dictionary*
        +_spawn_enemy(progress)
        +_on_wave_complete()
    }

    class FleshTekOutpostArenaMain {
        -_fleshtek_floor: FleshTekFloor
        -_boss_wave: int
        +WAVE_DURATION = 9999.0
        +BOSS1_SPAWN_TIME = 150.0
        +MAX_ENEMIES = 75
        +_create_floor() Node2D
        +_process(delta)
        +_spawn_rnd_prototyp()
        +_spawn_chef_biologin()
        +_spawn_inkubator()
        +_on_boss_died()
    }

    class FleshTekArenaMain {
        -_fleshtek_floor: FleshTekFloor
        -_boss_wave: int
        -_member_refs: Array~Node~
        +BETRIEBSRAT_SPAWN_TIME = 180.0
        +_create_floor() Node2D
        +_create_decorator() ArenaRoomDecorator
        +_process(delta)
        +_spawn_betriebsrat()
        +_trigger_fusion()
    }

    class FleshTekFloor {
        <<class_name>>
        +TARGET_DRAW_SIZE = 62.0
        +MARGIN_TILES = 3
        +MAX_CACHE = 2000
        +REDRAW_THRESHOLD = 32.0
        -_clean: Array~AtlasTexture~
        -_corrupt: Array~AtlasTexture~
        +corruption: float
        -_cache: Dictionary
        -_player: Node2D
        -_last_draw_pos: Vector2
        +_ready()
        +_process(delta)
        +set_corruption(t: float)
        +_draw()
        -_draw_tile(tx, ty)
        -_compute_tile(tx, ty) Array
        -_pick_tile(tx, ty) Texture2D
        -_hash2(x, y) int
    }

    Node2D <|-- WaveArenaMain
    WaveArenaMain <|-- FleshTekOutpostArenaMain
    WaveArenaMain <|-- FleshTekArenaMain
    Node2D <|-- FleshTekFloor
    FleshTekOutpostArenaMain --> FleshTekFloor : creates & drives
    FleshTekArenaMain --> FleshTekFloor : creates & drives
```

---

#### 3. Scene Tree

```mermaid
graph TD
    subgraph main_fleshtek_outpost.tscn
        Main["Main (Node2D)<br/>script: fleshtek_outpost_arena_main.gd"]
        Room["Room (CombatRoom)<br/>instance: combat_room.tscn"]
        Player["Player (CharacterBody2D)<br/>instance: player.tscn"]
        UI["UI (CanvasLayer)"]
        HUD["HUD<br/>instance: hud.tscn"]
        Upgrade["UpgradeSelection<br/>instance: upgrade_selection.tscn"]
        Pause["PauseMenu<br/>instance: pause_menu.tscn"]
        Floor["FleshTekFloor (Node2D)<br/>🔧 dynamisch erzeugt in _setup_floor()"]

        Main --> Room
        Main --> UI
        Room --> Player
        Room --> Floor
        UI --> HUD
        UI --> Upgrade
        UI --> Pause
    end

    style Floor fill:#2d5a1e,stroke:#5a5,color:#fff
```

**Wichtig:** `FleshTekFloor` wird **nicht** in der `.tscn` definiert, sondern von `WaveArenaMain._setup_floor()` zur Laufzeit instanziiert:

1. `_setup_floor()` entfernt den Default-`Floor` aus `combat_room.tscn`
2. Ruft `_create_floor()` auf → `FleshTekFloor.new()`
3. Fügt den neuen Floor-Node dem `Room` hinzu

---

#### 4. FleshTekFloor — Tile Generation Pipeline

```mermaid
flowchart TD
    A["_process(delta)"] --> B{"Player gefunden?"}
    B -- Nein --> C["get_nodes_in_group('player')<br/>Cache _player Referenz"]
    B -- Ja --> D{"Spieler bewegt ><br/>REDRAW_THRESHOLD (32px)?"}
    D -- Nein --> SKIP["Frame überspringen"]
    D -- Ja --> E["_last_draw_pos = player.position<br/>queue_redraw()"]
    E --> F["_draw()"]
    F --> G["Camera2D Position + Zoom holen"]
    G --> H["Sichtbaren Bereich berechnen<br/>+ MARGIN_TILES (3) Puffer"]
    H --> I["Tile-Grid-Grenzen bestimmen<br/>x_min..x_max, y_min..y_max"]
    I --> J["For tx in range(x_min, x_max+1):<br/>  For ty in range(y_min, y_max+1):"]
    J --> K["_draw_tile(tx, ty)"]
    K --> L{"Im Cache?"}
    L -- Ja --> M["Texture + Flips aus Cache laden"]
    L -- Nein --> N["_compute_tile(tx, ty)"]
    N --> O["_pick_tile(tx, ty) → Texture2D"]
    N --> P["flip_h = _hash2(tx*7, ty*13) % 2<br/>flip_v = _hash2(tx*11, ty*3) % 2"]
    O --> Q["In Cache speichern"]
    P --> Q
    Q --> M
    M --> R{"Flip nötig?"}
    R -- Nein --> S["draw_texture_rect(tex, dst)"]
    R -- Ja --> T["draw_set_transform(center, 0, scale)<br/>draw_texture_rect mit Offset<br/>draw_set_transform_matrix(IDENTITY)"]

    style F fill:#1a3a5c,stroke:#3af,color:#fff
    style O fill:#5a2d1e,stroke:#f85,color:#fff
    style N fill:#5a2d1e,stroke:#f85,color:#fff
```

---

#### 5. Hash-Funktion & Determinismus

Der Generator nutzt eine **deterministische Integer-Hash-Funktion**, damit gleiche Tile-Koordinaten immer das gleiche Ergebnis liefern — unabhängig von Frame-Reihenfolge oder Player-Richtung.

```gdscript
func _hash2(x: int, y: int) -> int:
    var h: int = x ^ (y << 16)
    h = ((h >> 16) ^ h) * 0x45d9f3b
    h = ((h >> 16) ^ h) * 0x45d9f3b
    h = (h >> 16) ^ h
    return absi(h)
```

```mermaid
flowchart LR
    X["x"] --> XOR["x XOR (y << 16)"]
    Y["y"] --> XOR
    XOR --> MIX1["(h >> 16 XOR h) × 0x45d9f3b"]
    MIX1 --> MIX2["(h >> 16 XOR h) × 0x45d9f3b"]
    MIX2 --> FINAL["(h >> 16 XOR h) → absi()"]
    FINAL --> RESULT["Deterministischer int ≥ 0"]
```

**Verwendung mit verschiedenen Seeds:**

| Zweck | Aufruf | Modulo |
|-------|--------|--------|
| Region-Typ (Metall/Fleisch/Stein) | `_hash2(region_x * 31, region_y * 17)` | `% 3` |
| Clean vs. Corrupt Entscheidung | `_hash2(tx, ty)` | `% 100` |
| Corrupt-Typ Selektion | `_hash2(tx * 5, ty * 7)` | `% 100` |
| Corrupt-Fallback | `_hash2(tx * 3, ty * 11)` | `% 3` |
| Variety innerhalb Region | `_hash2(tx * 13, ty * 29)` | `% 100` |
| Variety-Typ Offset | `_hash2(tx * 19, ty * 23)` | `% 2` |
| Flip Horizontal | `_hash2(tx * 7, ty * 13)` | `% 2` |
| Flip Vertikal | `_hash2(tx * 11, ty * 3)` | `% 2` |

Durch **verschiedene Multiplikatoren** auf `tx`/`ty` pro Entscheidung wird vermieden, dass die Outputs korrelieren.

---

#### 6. Zonen-System (Region Clustering)

Die Welt wird in **5×5-Tile Regionen** unterteilt. Jede Region hat einen dominanten Tile-Typ.

```mermaid
flowchart TD
    COORD["Tile-Koordinate (tx, ty)"] --> REG["region_x = floor(tx / 5)<br/>region_y = floor(ty / 5)"]
    REG --> HASH["region_type = _hash2(rx*31, ry*17) % 3"]
    HASH --> TYPE{"region_type"}
    TYPE -- 0 --> METALL["🔩 Braunes Metallgitter<br/>(dominant in dieser Region)"]
    TYPE -- 1 --> FLEISCH["🫀 Fleischgewebe<br/>(dominant in dieser Region)"]
    TYPE -- 2 --> STEIN["🪨 Rissiger Stein<br/>(dominant in dieser Region)"]

    METALL --> MIX["75% dominant, 25% alternativer Typ"]
    FLEISCH --> MIX
    STEIN --> MIX
```

**Visuelles Beispiel (schematisch):**

```
┌─────────────┬─────────────┬─────────────┐
│  Region A   │  Region B   │  Region C   │
│  METALL     │  FLEISCH    │  STEIN      │
│  (dominant) │  (dominant) │  (dominant) │
│  5×5 Tiles  │  5×5 Tiles  │  5×5 Tiles  │
│  75% M      │  75% F      │  75% S      │
│  25% F|S    │  25% M|S    │  25% M|F    │
├─────────────┼─────────────┼─────────────┤
│  Region D   │  Region E   │  Region F   │
│  STEIN      │  METALL     │  FLEISCH    │
│  ...        │  ...        │  ...        │
└─────────────┴─────────────┴─────────────┘
```

---

#### 7. Corruption System

Das Corruption-System verschiebt die Tile-Verteilung über die Spielzeit von „sauber" zu „korrumpiert".

##### Corruption-Progression

```mermaid
flowchart LR
    subgraph Arena _process
        TIMER["_wave_timer"] --> CALC["corruption = min(timer / divisor, 1.0)"]
        CALC --> SET["floor.set_corruption(t)"]
    end

    SET --> CLAMP["t = clamp(t, 0.0, 1.0)"]
    CLAMP --> DIFF{"Δ > 0.01?"}
    DIFF -- Nein --> NOOP["Nichts tun"]
    DIFF -- Ja --> CLEAR["_cache.clear()"]
    CLEAR --> REDRAW["queue_redraw()"]
```

| Arena | Divisor | Volle Corruption nach |
|-------|---------|----------------------|
| Outpost (Biom 07) | 450s | 7.5 Minuten |
| Lab (Biom 06) | 540s | 9.0 Minuten |

##### Verteilungs-Shift

```mermaid
graph LR
    subgraph "t = 0.0 (Start)"
        C0["Clean: 92%"] ~~~ CR0["Corrupt: 8%"]
    end
    subgraph "t = 0.5 (Mitte)"
        C5["Clean: 76%"] ~~~ CR5["Corrupt: 24%"]
    end
    subgraph "t = 1.0 (Voll)"
        C1["Clean: 60%"] ~~~ CR1["Corrupt: 40%"]
    end
```

**Formel:**
```
corrupt_pct = lerp(8, 40, corruption)
```

##### Tile-Auswahl mit Corruption + Rare

```mermaid
flowchart TD
    START["_pick_tile(tx, ty)"] --> HASH["h = _hash2(tx, ty) % 1000"]
    HASH --> RARE_CMP{"h < rare_threshold?<br/>(20–50 per mille)"}
    RARE_CMP -- Ja --> RARE_PATH["Rare Path"]
    RARE_CMP -- Nein --> CMP{"h < corrupt_pct + rare?<br/>(80–400 per mille)"}
    CMP -- Ja --> CORRUPT_PATH["Corrupt Path"]
    CMP -- Nein --> CLEAN_PATH["Clean Path"]

    RARE_PATH --> RH["rare_h = _hash2(tx*37, ty*41) % 100"]
    RH --> RCHK{"rare_h < 65?"}
    RCHK -- Ja --> RREGION["_rare[region_type]"]
    RCHK -- Nein --> RRAND["_rare[random % 3]"]

    CORRUPT_PATH --> CH["corrupt_h = _hash2(tx*5, ty*7) % 100"]
    CH --> CHK{"corrupt_h < 70?"}
    CHK -- Ja --> CREGION["_corrupt[region_type]"]
    CHK -- Nein --> CRAND["_corrupt[random % 3]"]

    CLEAN_PATH --> VH["variety_h = _hash2(tx*13, ty*29) % 100"]
    VH --> VCHK{"variety_h < 75?"}
    VCHK -- Ja --> DOMINANT["_clean[region_type]"]
    VCHK -- Nein --> ALT["_clean[alt]<br/>(region_type+1 oder +2) % 3"]

    style RARE_PATH fill:#3a1a5a,stroke:#a5f,color:#fff
    style CORRUPT_PATH fill:#5a1a1a,stroke:#f55,color:#fff
    style CLEAN_PATH fill:#1a3a1a,stroke:#5f5,color:#fff
```

---

#### 8. Draw Pipeline

##### Sichtbarkeitsberechnung

```mermaid
flowchart TD
    CAM["Camera2D.global_position + zoom"] --> VP["viewport_size / (2 × zoom) = view_half"]
    VP --> MARGIN["margin = 62px × 3 = 186px"]
    MARGIN --> BOUNDS["x_min = floor((cam.x - view_half.x - margin) / 62)<br/>x_max = ceil((cam.x + view_half.x + margin) / 62)<br/>y_min = floor((cam.y - view_half.y - margin) / 62)<br/>y_max = ceil((cam.y + view_half.y + margin) / 62)"]
    BOUNDS --> LOOP["Doppel-Loop: tx × ty Iterationen"]
```

##### Flip-Rendering

Tiles werden per `draw_set_transform` um ihr Zentrum gespiegelt, um mit 12 Quell-Tiles **visuell 48 Varianten** zu erzeugen (12 Tiles × 4 Flip-Kombinationen).

```mermaid
flowchart LR
    subgraph "Flip-Kombinationen pro Tile"
        ORIG["Original"] --> FH["Flip H"]
        ORIG --> FV["Flip V"]
        ORIG --> FHV["Flip H+V"]
    end
```

| flip_h | flip_v | Transform |
|--------|--------|-----------|
| false | false | Direkt `draw_texture_rect` |
| true | false | scale.x = -1 um Tile-Center |
| false | true | scale.y = -1 um Tile-Center |
| true | true | scale = (-1, -1) um Tile-Center |

---

#### 9. Cache & Performance

```mermaid
flowchart TD
    REQ["_draw_tile(tx, ty)"] --> LOOKUP{"_cache[Vector2i(tx,ty)]<br/>vorhanden?"}
    LOOKUP -- Hit --> USE["Array [tex, flip_h, flip_v] nutzen"]
    LOOKUP -- Miss --> COMPUTE["_compute_tile(tx, ty)<br/>+ _pick_tile(tx, ty)"]
    COMPUTE --> STORE["_cache[key] = [tex, flip_h, flip_v]"]
    STORE --> USE

    USE --> DRAW["Tile zeichnen"]
    DRAW --> SIZE{"_cache.size() > 2000?"}
    SIZE -- Ja --> FLUSH["_cache.clear()<br/>(Hard Eviction)"]
    SIZE -- Nein --> DONE["Weiter"]
```

**Optimierungsmechanismen:**

| Mechanismus | Wert | Effekt |
|-------------|------|--------|
| `REDRAW_THRESHOLD` | 32px | Kein Redraw solange Spieler sich < 32px bewegt hat |
| `MAX_CACHE` | 2000 | Hard-Eviction bei Überlauf (keine LRU-Logik) |
| `MARGIN_TILES` | 3 | 3 Tiles Puffer um Viewport → keine Pop-Ins |
| `z_index` | -10 | Floor immer hinter allem anderen |
| Corruption Delta-Check | 0.01 | Cache wird nur bei signifikanter Corruption-Änderung geflusht |

**Typische Tile-Counts pro Frame:**
- Bei Zoom 1.0 und 1152×648 Viewport: ~12×13 = ~156 Tiles + Margin ≈ ~240 Tiles
- Jeder Tile ist ein `draw_texture_rect` Call (kein Batching)

---

#### 10. Arena Lifecycle & Boss Waves

##### Outpost Arena (Biom 07)

```mermaid
sequenceDiagram
    participant R as _ready()
    participant P as _process()
    participant F as FleshTekFloor
    participant B as Boss System
    participant V as Victory

    R->>R: _setup_floor() → FleshTekFloor.new()
    R->>R: _on_arena_ready() → Intro Banner
    R->>R: _wave_active = true

    loop Every Frame
        P->>P: _wave_timer += delta
        P->>F: set_corruption(timer / 450)
        P->>P: _spawn_enemy() wenn Intervall erreicht
    end

    Note over P: timer ≥ 150s
    P->>B: _spawn_rnd_prototyp()
    B->>B: MusicManager.play_boss()

    Note over B: Boss 1 stirbt
    B->>B: _on_boss_died() → _boss_wave = 2
    B-->>B: await 3s
    B->>B: _spawn_chef_biologin()

    Note over B: Boss 2 stirbt
    B->>B: _on_boss_died() → _boss_wave = 3
    B-->>B: await 3s
    B->>B: _spawn_inkubator()

    Note over B: Boss 3 stirbt
    B->>V: _wave_active = false
    V->>V: _trigger_victory()
    V->>V: change_scene → victory_screen
```

##### Enemy-Roster Scaling (Outpost)

```mermaid
gantt
    title Enemy-Typen nach Spielzeit (Outpost)
    dateFormat s
    axisFormat %Ss

    section Immer
    ft_umstrukturierung_klein  :a1, 0, 9999s
    ft_umstrukturierung_mittel :a2, 0, 9999s

    section Ab 30s
    ft_debugger :b1, 30, 9999s

    section Ab 60s
    ft_biomasse_blob :c1, 60, 9999s
    ft_autonomer_arm :c2, 60, 9999s

    section Ab 100s
    ft_umstrukturierung_gross :d1, 100, 9999s
    ft_revisions_loop         :d2, 100, 9999s

    section Boss ab 150s
    R&D-Prototyp     :crit, e1, 150, 200s
    Chef-Biologin    :crit, e2, after e1, 200s
    Inkubator        :crit, e3, after e2, 200s
```

---

#### 11. Lab vs. Outpost — Unterschiede

Beide Arenen verwenden **denselben `FleshTekFloor`**, aber mit unterschiedlicher Konfiguration:

| Eigenschaft | Outpost (Biom 07) | Lab (Biom 06) |
|------------|-------------------|---------------|
| Script | `fleshtek_outpost_arena_main.gd` | `fleshtek_arena_main.gd` |
| Corruption Divisor | 450s | 540s |
| Boss 1 Spawn | 150s | 180s |
| Boss Sequence | R&D-Prototyp → Chef-Biologin → Inkubator | Betriebsrat (3-Member Fusion) → CWO → Agile Transformation |
| Decorator | **Keiner** | ArenaRoomDecorator (blood_machine, specimen_jar) |
| Spawn Interval Start | 1.8s | 2.0s |
| Spawn Interval Min | 0.55s | 0.6s |
| Wände | Keine (±100000) | Keine (±100000) |
| Enemy-Roster | 7 Typen | 8 Typen (+ft_projektmanager) |
| Max Enemies | 75 | 75 |

```mermaid
graph TB
    subgraph Shared
        FTF["FleshTekFloor<br/>(fleshtek_floor.gd)"]
        WAM["WaveArenaMain<br/>(wave_arena_main.gd)"]
    end

    subgraph "Biom 07 — Outpost"
        OUT["fleshtek_outpost_arena_main.gd"]
        OUT_SCENE["main_fleshtek_outpost.tscn"]
        OUT_BOSS["R&D → Biologin → Inkubator"]
    end

    subgraph "Biom 06 — Lab"
        LAB["fleshtek_arena_main.gd"]
        LAB_SCENE["main_fleshtek.tscn"]
        LAB_BOSS["Betriebsrat → CWO → Agile"]
        LAB_DECO["ArenaRoomDecorator"]
    end

    WAM --> OUT
    WAM --> LAB
    OUT --> FTF
    LAB --> FTF
    OUT --> OUT_SCENE
    LAB --> LAB_SCENE
    OUT --> OUT_BOSS
    LAB --> LAB_BOSS
    LAB --> LAB_DECO
```

---

#### 12. Asset-Referenz

##### Sprite Sheets

| Const | Pfad | Inhalt |
|-------|------|--------|
| `_SHEET_RARE` | `res://assets/tiles/fleshtek_outpost/Outpost_tiles1.png` | 3 rare Detail-Tiles (1026×343) |
| `_SHEET_CLEAN` | `res://assets/tiles/fleshtek_outpost/Outpost_tiles2.png` | 3 clean Tiles (Metall, Fleisch, Stein) |
| `_SHEET_CORRUPT` | `res://assets/tiles/fleshtek_outpost/Outpost_tiles3.png` | 3 corrupt Tiles (Metall+Ranken, Fleisch+Nähte, Stein+Riss) |

##### Atlas-Slicing (automatisch in `_ready()`)

```mermaid
flowchart LR
    subgraph "Outpost_tiles1.png (Rare)"
        RT0["Tile R0<br/>Metall + dichte Ranken"]
        RT1["Tile R1<br/>Fleisch + Detail-Nähte"]
        RT2["Tile R2<br/>Stein + toxischer Riss"]
    end

    subgraph "Outpost_tiles2.png (Clean)"
        CT0["Tile 0<br/>Metallgitter"]
        CT1["Tile 1<br/>Fleischgewebe"]
        CT2["Tile 2<br/>Rissiger Stein"]
    end

    subgraph "Outpost_tiles3.png (Corrupt)"
        CR0["Tile 3<br/>Metall + Ranken"]
        CR1["Tile 4<br/>Fleisch + Nähte"]
        CR2["Tile 5<br/>Stein + Riss"]
    end

    CT0 -. "corruption" .-> CR0
    CT1 -. "corruption" .-> CR1
    CT2 -. "corruption" .-> CR2
    CT0 -. "rare (2-5%)" .-> RT0
    CT1 -. "rare (2-5%)" .-> RT1
    CT2 -. "rare (2-5%)" .-> RT2
```

Das Slicing teilt jedes Sheet in 3 gleich breite Spalten:
```
tile_width  = floor(sheet.width / 3)
tile_height = sheet.height
region[i]   = Rect2(i * tile_width, 0, tile_width, tile_height)
```

##### Nicht-referenzierte Assets im selben Ordner

- `Outpost_tiles.png` — nicht geladen

---

*Erstellt: 2026-04-09 · Quelle: `fleshtek_floor.gd`, `fleshtek_outpost_arena_main.gd`, `wave_arena_main.gd`, `fleshtek_arena_main.gd`*

### Meat Machine Cycle — Projektstruktur

<details><summary>Sources</summary>

- `meat-machine-cycle/PROJECT_STRUCTURE.md`

</details>

2D Top-Down Roguelite (Vampire-Survivors-Style). Godot 4, GDScript.
Klaus Fleisch kämpft sich durch 9 korporative Biome von der Büro-Hölle bis zur Bio-Fabrik.

---

#### Autoloads (project.godot)

| Singleton | Zweck |
|---|---|
| **EventBus** | Signale für Run, Player, Combat, Meta (entkoppelte Kommunikation) |
| **GameManager** | Spielzustand (MAIN_MENU, PLAYING, PAUSED, VICTORY, …), Pause, Szenenwechsel |
| **RunManager** | Aktueller Run: Biom-Index, Kill-/Boss-Counter, HP/XP-Multiplikatoren, Arena-Save |
| **MetaProgression** | MeatCoins™, permanente Upgrades, max_unlocked_biome, Speicherung in `user://` |
| **Loc** | Lokalisierung (Deutsch/Englisch), `Loc.t("KEY")` |
| **MusicManager** | Musik-Layer: `play_arena()`, `play_boss()`, `stop()` |
| **SFX / SfxConnector** | Sound-Effekte — Bus-basiert, entkoppelt vom Gameplay |
| **SettingsManager** | Auflösung, Lautstärke, Fullscreen |
| **EnemyQueryCache** | Gecachte Gegner-Liste für Frame-übergreifende Queries |
| **DecorationQueryCache** | Gecachte Dekorations-Liste |
| **ScreenShakeSystem** | Screen-Shake-Impulse |
| **GamepadManager** | Controller-Unterstützung |
| **Achievements** | Steam/Offline-Achievements |
| **SteamManager** | Steam-SDK-Wrapper |
| **Telemetry** | Anonyme Spielstatistiken |
| **UITheme** | Globale UI-Styles |
| **OptionsMenu** | Pause-Menü / Options-Overlay |

---

#### Biome-Übersicht

| # | Ordner | Arena-Script | Boss |
|---|---|---|---|
| 1 | `01_office` | `wave_arena_main.gd` | Betriebsrat-Boss (3 Phasen) |
| 2 | `02_server_room` | `server_room_main.gd` | Server-Rack Triplex (3 Racks) |
| 3 | `03_ceo` | `ceo_arena_main.gd` | 3 Boss-Wellen (Megalith→Construct→Reorg) |
| 4 | `04_cafeteria` | `kantine_arena_main.gd` | — |
| 5 | `05_fleshtek_lab` | `fleshtek_arena_main.gd` | — |
| 6 | `06_recycling` | `recycling_arena_main.gd` | — |
| 7 | `07_fleshtek_outpost` | `fleshtek_outpost_arena_main.gd` | — |
| 8 | `08_gym` | `gym_arena_main.gd` | — |
| 9 | `09_cloud` | `cloud_arena_main.gd` | — |

---

#### Ordnerstruktur

```
scenes/
  characters/     player.tscn, allies/
  weapons/        alle Waffen-Szenen
  enemies/
    01_office/    Büro-Gegner
    02_server_room/ Server-Gegner + Server-Rack-Bosse
    03_ceo/       CEO-Gegner + 3 Boss-Szenen
    04_cafeteria/ … 09_cloud/
    shared/       biom-übergreifende Gegner
  rooms/          Arena-Szenen (main_*.tscn)
  ui/             HUD, Upgrade-Screen, Victory, Death, Menus

scripts/
  core/           event_bus, game_manager, run_manager, meta_progression,
                  arena_bootstrap, enemy_query_cache, decoration_query_cache
  characters/     character_controller, character_stats, player_controller
  weapons/        weapon_base, weapon_manager, projectile,
                  + je ein Script pro Waffenart (43 Weapon-Scripts)
  upgrades/
    upgrade_manager.gd        Alle Upgrades als UpgradeData registriert
    upgrade_effect_base.gd    Basis-Klasse für Effekt-Scripts
    effects/                  28 Effekt-Scripts (on_kill_heal, biohazard_spitter, …)
  enemies/        enemy_base, server_rack_boss, rnd_prototyp_boss,
                  states/ (idle, chase, dead, …), ai_behaviors/
  passives/       12 passive Effekte (passive_effect_base + 11 Konkrete)
  rooms/          Floor-Klassen, Arena-Mains, Decorator-System (siehe unten)
  ui/             HUD, Upgrade-Auswahl, Unlock-Shop, Character-Select

resources/
  enemies/        EnemyData .tres pro Gegner-Typ
  weapons/        WeaponData .tres pro Waffe
  upgrades/       UpgradeData (falls .tres-basiert)
  status_effects/ StatusEffect-Resources

assets/
  biomes/01_office … 09_cloud/
    tiles/        Boden-Tiles (Hauptsheet + slices/)
    decorations/  Deko-PNGs (werden von ArenaRoomDecorator geladen)
    destructibles/ Zerstörbare Objekte (HEALTH / XP-Drop)
  sfx/            Soundeffekte
  music/          Musik-Layer
  shaders/        shadow_blur.gdshader, …
```

---

#### Arena / Floor-System

##### Klassen-Hierarchie

```
Node2D
└── InfiniteArenaFloor          (scripts/rooms/infinite_arena_floor.gd)
    ├── ServerRoomFloor         (scripts/rooms/server_room_floor.gd)
    │     Rotation-fähiges Tile-Rendering, Kabelleitungs-Spalten,
    │     Gitter-Tile exklusiv neben Kabel-Spalten, Prop-Nodes (Racks, Batterien)
    ├── OfficeBueroFloor
    ├── CeoFloor
    ├── GymFloor
    ├── KantineFloor  (u.a.)
    └── (weitere Biom-Floor-Klassen)

Node2D
└── WaveArenaMain               (scripts/rooms/wave_arena_main.gd)
    ├── ServerRoomMain          Schlauch-Arena, Server-Rack Triplex Boss nach 240s
    ├── CeoArenaMain            Offene Arena, 3 Boss-Wellen (180/360/540s)
    ├── GymArenaMain
    ├── KantineArenaMain  (u.a.)
    └── (weitere Arena-Mains)
```

##### ArenaRoomDecorator (`scripts/rooms/arena_room_decorator.gd`)

Infinite-Scrolling Dekorations-System für alle Arenen.

**Konfigurierbare @export-Variablen:**

| Variable | Standard | Beschreibung |
|---|---|---|
| `asset_folder` | office-Pfad | Ordner mit Deko-PNGs |
| `destructibles_folder` | `""` | Ordner für HEALTH/XP-Drops |
| `water_dispenser_files` | office-Defaults | Basenames → HEALTH-Drop |
| `snack_machine_files` | office-Defaults | Basenames → XP-Drop |
| `target_world_size` | `50.0` | Ziel-Darstellungsgröße (px, längste Achse) |
| `decoration_density` | `1.0` | Spawn-Dichte |
| `spawn_radius` | `1200.0` | Spawn-Radius um Spieler (px) |
| `desk_asset_paths` | `[]` | PNGs für Schreibtisch-Cluster |
| `desk_cluster_density` | `3` | 1 von N Zonen bekommt Cluster |
| `desk_spacing` | `110.0` | Mitte-zu-Mitte Abstand (px) |
| `desk_scale_mult` | `1.8` | Skalierungs-Multiplikator für Desks |
| `desk_iso_y_step` | `0.0` | Y-Versatz pro Spalte (isometrische Diagonale) |
| `desk_col_range` | `(3,10)` | Spalten pro Cluster (min,max) |
| `desk_row_range` | `(2,8)` | Reihen pro Cluster (min,max) |

**Schreibtisch-Cluster-Diagonale:**
`desk_iso_y_step = desk_spacing * 0.5` erzeugt ein klassisches 2:1-Isometrie-Verhältnis.
CEO-Konfiguration: `desk_spacing=95, desk_iso_y_step=47, desk_scale_mult=1.5`.

---

#### Upgrade / PowerUp-System

**Registrierung:** Alle Upgrades sind in `upgrade_manager.gd` via `_create_upgrade()` hinterlegt.
**Effekt-Scripts:** Erben von `UpgradeEffectBase`. Hooks: `on_enemy_killed()`, `_on_effect_applied()`, `cleanup()`.

**Wichtige Werte (Stand aktuell):**

| Upgrade | ID | Effekt |
|---|---|---|
| Bio-Extraktor | `bio_extraktor` | **+1 HP** pro Kill (skaliert mit Stack-Count) |
| Biohazard Sucker | `biohazard_spitter` | Spawnt Pfütze bei Kill; **+1 HP** wenn drübergelaufen |
| Stack Overflow | `stack_overflow` | Nach 10 Kills: 50 AoE-Schaden an alle sichtbaren Gegner |
| Random Access Memory | `random_access_memory` | +1 Extra-Item bei Upgrade-Auswahl |

**Passiv-System:** `scripts/passives/` — 12 passive Effekte, aktiviert via `PassiveEffectBase`.

---

#### Server-Raum (Biom 2) — Tile-Regeln

`ServerRoomFloor._calc_tile_rot()` implementiert ein deterministisches 6×4-Zonen-System:

- **Kabel-Spalten** (`_is_kabel_spalte(col)`, ~1/11 Spalten): Kabel-Edge-Tiles, immer `rot=1` (90° → vertikal, nie horizontal)
- **Kabel-Nachbar-Spalten** (col±1 einer Kabel-Spalte): exklusiv `_gitter_texture` (server_room_tiles2.png)
- **MAIN-Zone** (60%): tiles0/tiles1 + new_tile im 5×5-Patch-System mit dominantem Tile
- **DARK-Zone** (20%): rare tiles mit Rotation
- **EDGE-MIX-Zone** (20%): fällt durch zu MAIN (keine zufälligen Kabel-Tiles)

**Wichtig:** `server_room_tiles2.png` (Gitter) ist **nicht** im Main-Pool — es erscheint ausschließlich als Kabel-Nachbar.

---

#### Steuerung

- **WASD** — Bewegung
- **Maus / Rechter Stick** — Zielrichtung
- **Linksklick / R2** — Primärfeuer
- **Controller** — vollständig unterstützt (GamepadManager)

---

#### Neue Inhalte hinzufügen

**Waffe:**
1. `WeaponData`-Resource (`.tres`) anlegen
2. Szene mit `WeaponBase`-Script + weapon_data-Zuweisung
3. Unter `WeaponManager` des Players einhängen

**Upgrade:**
1. `_create_upgrade()` Eintrag in `upgrade_manager.gd`
2. Eigenes Effekt-Script (erbt `UpgradeEffectBase`) falls nötig
3. `EventBus.enemy_killed` / `on_enemy_killed()` für passive Effekte

**Gegner:**
1. Szene mit `EnemyBase`, optional `EnemyData`-Resource
2. AI über State-Machine (`enemy_idle`, `enemy_chase`, `enemy_dead`)
3. In `ENEMY_SCENES`-Dictionary des Arena-Mains eintragen

**Biom/Arena:**
1. Neuen Ordner in `assets/biomes/0X_name/` anlegen (tiles/, decorations/, destructibles/)
2. `XFloor` extends `InfiniteArenaFloor` mit `_get_tile_config()` Override
3. `XArenaMain` extends `WaveArenaMain` mit `_create_floor()`, `_create_decorator()`, `_spawn_enemy()`

---

#### Referenz

- Godot 4 Docs: https://docs.godotengine.org/en/stable/
- GDD: `GAME_DESIGN.docx` (extern)

### Enemy Reorganization Mapping

<details><summary>Sources</summary>

- `.claude/ENEMY_REORG_MAPPING.md`

</details>

Erstellt: 2026-03-31
Status: Dokumentation vor Umsetzung

#### Aktueller Stand

- **129 .tscn** in `scenes/enemies/` (flach)
- **125 .tres** in `resources/enemies/` (flach)
- **Zielordner existieren bereits** (Step 1 abgeschlossen):
  - `scenes/enemies/{01_office, 02_server_room, 03_ceo, 04_cafeteria, 05_fleshtek_lab, 06_papierlosen, 08_gym, 09_cloud, shared}/`
  - `resources/enemies/{01_office, 02_server_room, 03_ceo, 04_cafeteria, 05_fleshtek_lab, 06_papierlosen, 08_gym, 09_cloud, shared}/`

#### Mismatches (bekannt)

##### .tres ohne passende .tscn (Boss-Daten mit anderem Dateinamen)
| .tres | Vermutung |
|-------|-----------|
| `betriebsrat_member_data.tres` | betriebsrat_boss.tscn (Boss = 05_fleshtek_lab) |
| `der_server_data.tres` | der_server_boss.tscn (Boss = shared) |
| `gym_aktionaer_data.tres` | die_ago_boss.tscn? (Boss = 08_gym) |
| `gym_fitnessinstruktor_data.tres` | der_fitnessinstruktor_boss.tscn (Boss = 08_gym) |
| `kantine_chefkoch_data.tres` | der_chefkoch_boss.tscn (Boss = 04_cafeteria) |
| `pl_aktenvernichter_data.tres` | pl_aktenvernichter_boss.tscn (Boss = 06_papierlosen) |
| `pl_schrottgolem_data.tres` | pl_schrottgolem_boss.tscn (Boss = 06_papierlosen) |

##### .tscn ohne passende .tres (Bosse/Spezialeinheiten)
| .tscn | Anmerkung |
|-------|-----------|
| `ally_drone.tscn` | Weapon-Summon, kein Enemy-Data |
| `betriebsrat_boss.tscn` | Data = betriebsrat_member_data.tres |
| `der_chefkoch_boss.tscn` | Data = kantine_chefkoch_data.tres |
| `der_fitnessinstruktor_boss.tscn` | Data = gym_fitnessinstruktor_data.tres |
| `der_server_boss.tscn` | Data = der_server_data.tres |
| `die_ago_boss.tscn` | Data = gym_aktionaer_data.tres? |
| `gym_perf_zone.tscn` | Area-Effekt, kein Character |
| `hr_tribunal.tscn` | Evtl. eigene Logik ohne _data |
| `kantine_pfuetze.tscn` | Hazard, kein Character |
| `pl_aktenvernichter_boss.tscn` | Data = pl_aktenvernichter_data.tres |
| `pl_schrottgolem_boss.tscn` | Data = pl_schrottgolem_data.tres |

---

#### Biom-Mapping: Scenes (.tscn)

##### 01_office (Buerohoelle) — arena_main.gd
Geladen von: `scripts/arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `cubicle_drone.tscn` | arena_main, main |
| `spam_bot.tscn` | arena_main |
| `patch_tuesday.tscn` | arena_main, main |
| `firewall.tscn` | arena_main |
| `clipboard_karen.tscn` | arena_main |
| `corpo_agent.tscn` | arena_main |
| `corpo_drone.tscn` | arena_main |
| `hopper_zecke.tscn` | arena_main |
| `abteilungsleiter.tscn` | arena_main |
| `printer_jam.tscn` | arena_main |
| `floating_excel.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `compliance_officer.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `hr_manager.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `healbot_mkii.tscn` | (kein preload gefunden, aber Office-Enemy) |
| `performance_reviewer.tscn` | (kein preload gefunden, aber Office-Enemy) |

##### 02_server_room (Server-Katakomben) — server_room_main.gd
Geladen von: `scripts/rooms/server_room_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `sr_bit_siphon.tscn` | server_room_main |
| `sr_logic_bomb.tscn` | server_room_main |
| `sr_data_wraith.tscn` | server_room_main |
| `sr_packet_sniffer.tscn` | server_room_main |
| `sr_io_warden.tscn` | server_room_main |
| `sr_bus_pirate.tscn` | server_room_main |
| `sr_stack_overflow.tscn` | server_room_main |
| `sr_garbage_collector.tscn` | server_room_main |
| `sr_kernel_crasher.tscn` | server_room_main |
| `sr_janitor.tscn` | (sr_-Prefix = server_room) |
| `sr_kabelarm.tscn` | (sr_-Prefix = server_room) |
| `sr_kabelmann.tscn` | (sr_-Prefix = server_room) |
| `sr_server_kopf.tscn` | (sr_-Prefix = server_room) |
| `sr_spider.tscn` | (sr_-Prefix = server_room) |
| `sr_update_runner.tscn` | (sr_-Prefix = server_room) |
| `boss_v2.tscn` | (Server Room Boss) |

##### 03_ceo (Penthouse-Etage) — ceo_arena_main.gd
Geladen von: `scripts/rooms/ceo_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ceo_exec_assistant.tscn` | ceo_arena_main |
| `ceo_portfolio.tscn` | ceo_arena_main |
| `ceo_shareholder.tscn` | ceo_arena_main |
| `ceo_hr_inquisitor.tscn` | ceo_arena_main |
| `ceo_luxury_drone.tscn` | ceo_arena_main |
| `ceo_bodyguard.tscn` | ceo_arena_main |
| `ceo_profit_prophet.tscn` | ceo_arena_main |
| `ceo_legal_droid.tscn` | ceo_arena_main |
| `ceo_board_member.tscn` | ceo_arena_main |
| `ceo_pr_proton.tscn` | ceo_arena_main |
| `ceo_lobbyist.tscn` | ceo_arena_main |
| `ceo_quarterly_reviewer.tscn` | ceo_arena_main |
| `ceo_golden_handshake.tscn` | ceo_arena_main |
| `ceo_tax_evader.tscn` | ceo_arena_main |
| `ceo_merger_megalith.tscn` | ceo_arena_main |
| `ceo_acquisition_ace.tscn` | ceo_arena_main |
| `ceo_corporate_espion.tscn` | ceo_arena_main |
| `ceo_boardroom_bouncer.tscn` | ceo_arena_main |
| `ceo_mech.tscn` | ceo_arena_main, arena_main |
| `ceo_megafon.tscn` | (ceo_-Prefix) |
| `ceo_kellner.tscn` | (ceo_-Prefix) |
| `ceo_schild_traeger.tscn` | (ceo_-Prefix) |
| `ceo_zigarre.tscn` | (ceo_-Prefix) |
| `hr_council_1.tscn` | (CEO-Biom Sub-Boss) |
| `hr_council_2.tscn` | (CEO-Biom Sub-Boss) |
| `hr_council_3.tscn` | (CEO-Biom Sub-Boss) |
| `hr_tribunal.tscn` | ceo_arena_main, arena_main, main |

##### 04_cafeteria — kantine_arena_main.gd
Geladen von: `scripts/rooms/kantine_arena_main.gd`

| Datei | Klasse | Preloaded in |
|-------|--------|-------------|
| `kt_meat_grinder.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_butcher.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_dish_washer.tscn` | Trash (Melee) | kantine_arena_main |
| `kt_slicer_drone.tscn` | Trash (Projektil) | kantine_arena_main |
| `kt_pest_bot.tscn` | Trash (Projektil) | kantine_arena_main |
| `kt_spoon_striker.tscn` | Trash (Tank) | kantine_arena_main |
| `kt_microwave_mimic.tscn` | Trash (Suicide) | kantine_arena_main |
| `kantine_bewertungs_bot.tscn` | Trash (Named) | kantine_arena_main |
| `kantine_tablett_traeger.tscn` | Trash (Named) | kantine_arena_main |
| `kt_chef_automaton.tscn` | Elite (Tank) | kantine_arena_main |
| `kantine_koch.tscn` | Elite (Projektil) | kantine_arena_main |
| `kantine_reinigungskraft.tscn` | Elite (Melee) | kantine_arena_main |
| `kantine_pfuetze.tscn` | Hazard | (Kantine-Prefix) |
| `kantine_suppentopf_boss.tscn` | Boss | kantine_arena_main (BOSS_SCENE) |
| `der_chefkoch_boss.tscn` | Boss | kantine_arena_main |

##### 05_fleshtek_lab (FleshTek Labors) — fleshtek_arena_main.gd
Geladen von: `scripts/rooms/fleshtek_arena_main.gd` + `scripts/main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ft_umstrukturierung_gross.tscn` | fleshtek_arena_main, main |
| `ft_umstrukturierung_mittel.tscn` | fleshtek_arena_main, main |
| `ft_umstrukturierung_klein.tscn` | fleshtek_arena_main, main |
| `ft_debugger.tscn` | fleshtek_arena_main, main |
| `ft_projektmanager.tscn` | fleshtek_arena_main, main |
| `ft_biomasse_blob.tscn` | fleshtek_arena_main, main |
| `ft_revisions_loop.tscn` | fleshtek_arena_main, main |
| `ft_autonomer_arm.tscn` | (ft_-Prefix) |
| `ft_betriebsrat_fusion.tscn` | (ft_-Prefix) |
| `betriebsrat_boss.tscn` | fleshtek_arena_main (BOSS_SCENE), main |

##### 06_papierlosen (Die Papierlosen) — papierlosen_arena_main.gd
Geladen von: `scripts/rooms/papierlosen_arena_main.gd` + `scripts/main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `pl_ausgestossener.tscn` | papierlosen_arena_main, main |
| `pl_schrottsammler.tscn` | papierlosen_arena_main, main |
| `pl_flickmacher.tscn` | papierlosen_arena_main, main |
| `pl_schrottgolem_boss.tscn` | papierlosen_arena_main (MINIBOSS) |
| `pl_aktenvernichter_boss.tscn` | papierlosen_arena_main (BOSS) |

##### 08_gym (Firmenfitnessstudio) — gym_arena_main.gd
Geladen von: `scripts/rooms/gym_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `gy_treadmill_victim.tscn` | gym_arena_main |
| `gy_dumbbell_tosser.tscn` | gym_arena_main |
| `gy_cardio_zombie.tscn` | gym_arena_main |
| `gy_sauna_ghost.tscn` | gym_arena_main |
| `gy_crossfit_fanatic.tscn` | gym_arena_main |
| `gy_lockerroom_brute.tscn` | gym_arena_main |
| `gy_towel_whipper.tscn` | gym_arena_main |
| `gy_yoga_weirdo.tscn` | gym_arena_main |
| `gy_mirror_clone.tscn` | gym_arena_main |
| `gy_weight_lifter.tscn` | gym_arena_main |
| `gy_reception_drone.tscn` | gym_arena_main |
| `gy_supplement_seller.tscn` | gym_arena_main |
| `gym_personal_trainer.tscn` | gym_arena_main |
| `gym_spinning_klasse.tscn` | gym_arena_main |
| `gym_protein_shaker.tscn` | gym_arena_main |
| `gym_kpi_monster.tscn` | gym_arena_main |
| `gym_betriebspruefer.tscn` | gym_arena_main (BETRIEBSPRUEFER_SCENE) |
| `gym_perf_zone.tscn` | (Area-Effekt, Gym-Prefix) |
| `der_fitnessinstruktor_boss.tscn` | gym_arena_main (BOSS_SCENE) |
| `die_ago_boss.tscn` | gym_arena_main (AGO_SCENE) |

##### 09_cloud (Die Cloud) — cloud_arena_main.gd
Geladen von: `scripts/rooms/cloud_arena_main.gd`

| Datei | Preloaded in |
|-------|-------------|
| `ds_datenpaket.tscn` | cloud_arena_main, server_biome_arena_main, main |
| `ds_korrumpiert.tscn` | cloud_arena_main, server_biome_arena_main, main |
| `ds_integritaet.tscn` | cloud_arena_main, server_biome_arena_main, main |

##### shared (In mehreren Biomen verwendet)
| Datei | Verwendet in |
|-------|-------------|
| `ally_drone.tscn` | meeting_protokoll_weapon.gd (Weapon-Summon) |
| `der_server_boss.tscn` | server_biome_arena_main, cloud_arena_main, main |
| `fleischwolf_ki.tscn` | ceo_arena_main, arena_main, server_room_main |
| `hr_tribunal.tscn` | ceo_arena_main, arena_main, main |

---

#### Biom-Mapping: Resources (.tres)

Folgen dem gleichen Biom-Mapping wie .tscn (gleiches Prefix).
Zusätzlich die Mismatched-Boss-Daten:

| .tres | Zielordner |
|-------|-----------|
| `betriebsrat_member_data.tres` | 05_fleshtek_lab |
| `der_server_data.tres` | shared |
| `gym_aktionaer_data.tres` | 08_gym |
| `gym_fitnessinstruktor_data.tres` | 08_gym |
| `kantine_chefkoch_data.tres` | 04_cafeteria |
| `pl_aktenvernichter_data.tres` | 06_papierlosen |
| `pl_schrottgolem_data.tres` | 06_papierlosen |

---

#### Scripts die aktualisiert werden muessen (Preload-Pfade)

| Script | Anzahl Pfade | Biome referenziert |
|--------|-----------|--------------------|
| `scripts/arena_main.gd` | 13 | 01_office + shared |
| `scripts/main.gd` | 19 | 01_office, 05, 06, 09, shared |
| `scripts/rooms/server_room_main.gd` | 10 | 02_server_room + shared |
| `scripts/rooms/ceo_arena_main.gd` | 21 | 03_ceo + shared |
| `scripts/rooms/kantine_arena_main.gd` | 29 | 04_cafeteria |
| `scripts/rooms/fleshtek_arena_main.gd` | 8 | 05_fleshtek_lab |
| `scripts/rooms/papierlosen_arena_main.gd` | 5 | 06_papierlosen |
| `scripts/rooms/server_biome_arena_main.gd` | 4 | 09_cloud + shared |
| `scripts/rooms/gym_arena_main.gd` | 19 | 08_gym |
| `scripts/rooms/cloud_arena_main.gd` | 4 | 09_cloud + shared |
| `scripts/weapons/meeting_protokoll_weapon.gd` | 1 | shared |

**Total: ~133 preload()-Pfade in 11 Scripts**

---

#### Zusammenfassung Dateien pro Zielordner

| Zielordner | .tscn | .tres |
|------------|-------|-------|
| 01_office | 15 | 15 |
| 02_server_room | 16 | 15 |
| 03_ceo | 27 | 26 |
| 04_cafeteria | 30 | 29 |
| 05_fleshtek_lab | 10 | 10 |
| 06_papierlosen | 5 | 5 |
| 08_gym | 20 | 18 |
| 09_cloud | 3 | 3 |
| shared | 3 | 4 |
| **Summe** | **129** | **125** |

### MMC Knowledge Sources

<details><summary>Sources</summary>

- `meat-machine-cycle/docs/knowledge_sources.md`

</details>

#### Purpose
This file is the short index for the most important MMC knowledge sources. It exists to make NotebookLM ingestion and future project handoffs easier.

#### Recommended Ingestion Order
1. `MMC_NotebookLM_Briefing.md`
2. `MMC_Full_Overview.md`
3. `docs/MASTER_GDD.md`
4. `docs/MMC GDD_v4.md`
5. `docs/IMPLEMENTATION_STATUS.md`
6. `docs/entity_bible_v2.0.md`
7. `docs/endlosmodus_architektur.md`
8. `improvements_2026-03-30_1.md`
9. `improvements_2026-03-31_1.md`

#### Primary Sources
| File | Role | Use When |
| --- | --- | --- |
| `MMC_NotebookLM_Briefing.md` | Compact canonical briefing | You need fast orientation, architecture context, and the current high-level truth |
| `MMC_Full_Overview.md` | Full authoritative project snapshot | You need detailed retrieval, entity lookup, system references, or doc-vs-code discrepancies |
| `project.godot` | Runtime bootstrap and autoload truth | You need the main scene, autoloads, input map, or physics layer definitions |

#### Design Sources
| File | Role | Use When |
| --- | --- | --- |
| `docs/MASTER_GDD.md` | Core design vision and original pillar framing | You need the main pitch, pillars, setting, and broad design intent |
| `docs/MMC GDD_v4.md` | Arena-flow update | You need the newer survival-focused direction and updated boss/biome framing |
| `docs/entity_bible_v2.0.md` | Entity lore and content bible | You need character, enemy, boss, weapon, and world flavor detail |
| `docs/UI_design_guide.md` | UI style system | You need visual language, font, or interface intent |

#### Implementation Sources
| File | Role | Use When |
| --- | --- | --- |
| `docs/IMPLEMENTATION_STATUS.md` | Planned vs implemented snapshot | You need a fast gap analysis between design and current code |
| `docs/endlosmodus_architektur.md` | Wave and endless-mode architecture | You need arena structure, flow logic, scaling, or wall/spawn rules |
| `docs/asset_summary.md` | Asset inventory support | You need a lighter asset-oriented cross-check |

#### Audit Sources
| File | Role | Use When |
| --- | --- | --- |
| `improvements_2026-03-30_1.md` | Code and UX audit | You need the major bugs and maintainability risks from the March 30 pass |
| `improvements_2026-03-31_1.md` | Follow-up audit | You need the newer combat, balance, and UX findings from the March 31 pass |
| `docs/mmc-nightly-review-2026-03-*.md` | Rolling review history | You need architecture drift, regression history, or previous review context |

#### Practical Guidance
- Start with `MMC_NotebookLM_Briefing.md` if you want the shortest reliable mental model.
- Use `MMC_Full_Overview.md` as the main retrieval source once the broad picture is loaded.
- Prefer code and `project.godot` over older planning docs when there is a direct conflict.
- Treat `docs/MASTER_GDD.md` and `docs/MMC GDD_v4.md` together, not in isolation, because the project currently contains both campaign-era and arena-era logic.
- Use the March audit files before making gameplay fixes, because they already identify several open correctness and UX issues.

#### Current Canon
If only two files are ingested, the recommended pair is:

1. `MMC_NotebookLM_Briefing.md`
2. `MMC_Full_Overview.md`

That pair gives the best mix of speed, breadth, and retrieval depth for the current MMC worktree.

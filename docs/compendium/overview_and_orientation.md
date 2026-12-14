## Overview & Orientation

### MMC

<details><summary>Sources</summary>

- `README.md`

</details>

Meat-Machine-Cycle

### MMC Full Overview

<details><summary>Sources</summary>

- `meat-machine-cycle/MMC_Full_Overview.md`

</details>

﻿# Meat Machine Cycle — Full Project Overview

> **Version:** 2026-04-09 | **Engine:** Godot 4.6 | **Language:** GDScript | **Status:** Active Development (Pre-Release)
> **Primary knowledge source for Google NotebookLM.** Self-contained, no dead links, no placeholders.

---

#### Source Manifest

| Category | Count | Notes |
|----------|-------|-------|
| Docs read | 71 files | GDDs, Entity Bibles, audits, reviews, fabric prompts, guides |
| Scripts read | 289 `.gd` files | core, enemies, weapons, rooms, ui, upgrades, passives, vfx, pickups |
| Scenes read | 258 `.tscn` files | characters, enemies, arenas, rooms, weapons, ui, vfx, pickups, passives |
| Resources read | 197 `.tres` files | characters (10), enemies (148), weapons (27), status effects (12) |
| Assets catalogued | 1545 files across 15+ directories | characters, tiles, enemies, bosses, sliced_assets, sfx, music, weapons, ui, fonts, shaders, drops |
| Project config | `project.godot` — 17 autoloads, input mappings, physics layers, rendering config |

---

#### Chapter 1 — Project Identity & Vision

##### Full Title
**Meat Machine Cycle** (MMC)

##### Tagline
*"Kündige deinen Vertrag — mit Gewalt."*

##### Genre
Top-down roguelite survivor in the style of Vampire Survivors. Auto-attack combat with manual movement, dodge-dash, and build-crafting through randomized upgrades.

##### Theme & Aesthetic
Corporate dystopia satire set in **Neo-Regensburg, 2089**. MeatCorp is a mega-corporation where employees are cybernetically augmented, expendable, and trapped in an endless work cycle. The visual style is **32×32 pixel art** with a neon-terminal UI aesthetic (Orbitron + JetBrains Mono fonts, CRT scanlines, glassmorphism panels). The tone balances dark humor with absurdist German corporate culture — performance reviews are literal combat encounters, HR departments are tribunals, and the CEO pilots a mech suit.

> **Doc vs. Code discrepancy:** GDDv3 references "Neo-Düsseldorf" while MASTER_GDD and all later documents use "Neo-Regensburg." The codebase (Loc strings, UI text) uses Neo-Regensburg.

##### Key Inspirations
Vampire Survivors, Brotato, Hades (meta-progression), Office Space (corporate satire), Akira (cyberpunk aesthetic).

##### Target Platforms
PC (Steam) primary. Godot 4.6 with GL Compatibility renderer. Display: 1920×1080 native, stretch mode `canvas_items`, aspect `expand`. Target 60 FPS.

##### Core Design Pillars (from MASTER_GDD)

1. **Corporate Absurdity** — Every mechanic, enemy, and item is a satirical take on corporate life
2. **Meaningful Choices** — Upgrades, weapons, and character builds create real decision tension
3. **One-More-Run Addiction** — Sessions are 25–35 minutes; meta-progression ensures permanent growth
4. **Tight Combat** — Responsive controls, juicy VFX, satisfying damage feedback
5. **Build Diversity** — 10 characters × 27 weapons × synergy tags = hundreds of viable builds

##### Elevator Pitch
Meat Machine Cycle is a Vampire Survivors-style roguelite set in a dystopian mega-corporation. You play as one of ten cybernetically augmented office workers fighting through procedurally generated floors of corporate hell — from cubicle farms to server rooms to the CEO's penthouse. Kill hordes of bureaucratic enemies, collect absurd office-supply weapons, and stack corporate "benefits" (upgrades) to survive increasingly chaotic waves. Die, earn MeatCoins, unlock permanent upgrades at the meta-shop, and try again. The cycle never ends — but maybe this time you'll make it to the top floor.

##### Current Development Status
The codebase contains 289 scripts, 258 scenes, and 197 resource files. All 10 playable characters are implemented with scenes, resources, and passive abilities. Eight biomes have arena scenes with enemy rosters and boss encounters. The weapon system supports 27 weapons with projectile, melee, AOE, burst, and utility types. The upgrade system has 50+ upgrades including 13 character-specific uniques. Core systems (RunManager, UpgradeManager, MetaProgression, EventBus) are functional. Steam integration exists but has known issues with leaderboard callbacks. Multiple UI screens are implemented (title, main menu, character select, biome select, HUD, pause, upgrade selection, death, victory, unlock shop). Outstanding issues include run lifecycle edge cases, XP save/restore gaps, and UI polish items as documented in nightly reviews through 2026-04-09.

---

#### Chapter 2 — Architecture & Technical Overview

##### Project Folder Structure

```
meat-machine-cycle/
├── project.godot              # Main config: autoloads, input, display, physics layers
├── data/
│   └── campaign_data.json     # Arena sequence for campaign mode
├── scripts/
│   ├── core/                  # Singletons: GameManager, RunManager, EventBus, SettingsManager, etc.
│   ├── characters/            # CharacterController, PlayerSprite, state machine states
│   ├── enemies/               # EnemyBase, 80+ enemy scripts, states/, ai_behaviors/
│   ├── weapons/               # WeaponBase, WeaponManager, 30+ weapon scripts, Projectile
│   ├── rooms/                 # Arena controllers per biome, WaveArenaMain, floor scripts
│   ├── ui/                    # Screen controllers: HUD, menus, selection screens
│   ├── upgrades/              # UpgradeManager, UpgradeEffectBase, 27 effect scripts
│   ├── components/            # HealthComponent, Hitbox, Hurtbox, StatusEffectComponent
│   ├── pickups/               # XPManager, XPGem, HealthPickup, MagnetArea
│   ├── passives/              # PassiveEffectBase + 10 character passive scripts
│   ├── vfx/                   # ImpactVFX, HitOverlayVFX, DeathSplatter
│   ├── systems/               # ScreenShake
│   ├── npcs/                  # KioskNPC, HannaNPC, PapierNPC
│   └── tools/                 # Test agent addon
├── scenes/
│   ├── characters/            # 10 player scenes (player.tscn, carmen.tscn, etc.)
│   ├── enemies/               # 154 enemy scenes in biome subfolders (01_office/ through 09_cloud/)
│   ├── arenas/                # 10 arena entry scenes (main.tscn, main_server_room.tscn, etc.)
│   ├── rooms/                 # arena_room.tscn, combat_room.tscn, event_room.tscn
│   ├── weapons/               # 59 weapon + projectile scenes
│   ├── ui/                    # 10 UI scenes (title_screen, main_menu, hud, etc.)
│   ├── vfx/                   # 8 VFX scenes
│   ├── pickups/               # xp_gem.tscn, redacted_file.tscn
│   └── passives/              # jurgen_trap.tscn
├── resources/
│   ├── characters/            # 10 CharacterData .tres
│   ├── enemies/               # 148 EnemyData .tres (biome subfolders)
│   ├── weapons/               # 27 WeaponData .tres
│   ├── status_effects/        # 12 StatusEffectData .tres
│   └── enemy_data.gd, weapon_data.gd, status_effect_data.gd  # Resource class definitions
├── assets/
│   ├── characters/            # 81 files — spritesheets, portraits, card images
│   ├── tiles/                 # 275 files — by biome (Office, Kantine, Server_Room, etc.)
│   ├── enemies/               # 99 files — enemy spritesheets
│   ├── bosses/                # 21 files — by biome folder
│   ├── sliced_assets/         # 566 files — sliced spritesheets by biome
│   ├── weapons/               # 113 files
│   ├── sfx/                   # 198 files
│   ├── music/                 # 56 files
│   ├── ui/                    # 60 files
│   ├── fonts/                 # 43 files (Orbitron, JetBrains Mono, Barlow, Iceland, Rubik)
│   ├── shaders/               # 14 files (CRT, shadow_blur, colorblind, glitch)
│   └── drops/                 # 6 files — XP gem, health pickup sprites
└── docs/                      # Design documents, audits, reviews
```

##### Autoloads (Singletons)

Registered in `project.godot` in this order:

| Autoload | Script | Purpose |
|----------|--------|---------|
| EventBus | `scripts/core/event_bus.gd` | Central signal hub — no logic, only signal declarations |
| SettingsManager | `scripts/core/settings_manager.gd` | Persists settings to `user://settings.cfg`; audio, display, gameplay, keybindings |
| Loc | `scripts/core/loc.gd` | DE/EN localization via `Loc.t("KEY")` dictionary |
| GameManager | `scripts/core/game_manager.gd` | Game state enum (MAIN_MENU, RUN_ACTIVE, UPGRADE_SELECTION, etc.), pause control |
| RunManager | `scripts/core/run_manager.gd` | Run-lifetime tracking: kills, scrap, arena index, HP persistence, upgrades, timers |
| MetaProgression | `scripts/core/meta_progression.gd` | MeatCoins, NCPF, permanent unlocks, save/load |
| SFX | `scripts/core/sfx_manager.gd` | Sound effect playback pool |
| SfxConnector | `scripts/core/sfx_connector.gd` | Connects EventBus signals to SFX calls |
| MusicManager | `scripts/core/music_manager.gd` | Background music with crossfade |
| OptionsMenu | `scripts/ui/options_menu_controller.gd` | Global options overlay |
| UITheme | `scripts/core/ui_theme.gd` | Design tokens: colors, fonts, StyleBox factories |
| ScreenShakeSystem | `scripts/systems/screen_shake.gd` | Camera shake on impact |
| GamepadManager | `scripts/core/gamepad_manager.gd` | Gamepad detection, deadzone, rumble |
| Achievements | `scripts/core/achievement_tracker.gd` | Achievement tracking and Steam integration |
| SteamManager | `scripts/core/steam_manager.gd` | Steam API wrapper: leaderboards, presence, stats |
| Telemetry | `scripts/core/telemetry.gd` | Analytics/telemetry data collection |
| EnemyQueryCache | `scripts/core/enemy_query_cache.gd` | Cached spatial queries for enemies (avoids per-frame group scans) |

##### Core System Relationships

**RunManager** is the backbone of a play session. It loads the `ARENA_SEQUENCE` from `campaign_data.json`, tracks `arena_index`, `rooms_cleared`, `kills_this_run`, `scrap`, `xp_level`, `xp_current`, and `applied_upgrade_ids`. It persists HP fraction between arenas via `save_player_state()` / `restore_player_state()`. Key constants: `MINIBOSS_INTERVAL = 5`, `BOSS_INTERVAL = 10`, `EVENT_ROOM_SCENE = "res://scenes/rooms/event_room.tscn"`. Enemy scaling uses `enemy_hp_multiplier` (set per biome via `arena_scale × diff_mult × 1.2 × 0.9`) and `enemy_damage_multiplier` (= `diff_mult` only, no arena scale) plus a flat `biome_damage_bonus` ([0, 2, 3, 4, 5, 6, 7, 8, 9] per arena index). The bonus is converted into a per-enemy multiplier in `enemy_base._ready()`: `outgoing_damage_multiplier *= (base_dmg + bonus) / base_dmg`.

**CharacterData** (`scripts/core/character_data.gd`) is a Resource class with exported fields: `max_health`, `movement_speed`, `base_damage`, `pickup_radius`, `crit_chance`, `crit_multiplier`, `dodge_chance`, `armor`, `passive_ability_id`, `starting_weapon_id`, `sprite_hframes/vframes`, `passive_damage_mult`, `passive_luck`, `passive_xp_mult`. Factory methods like `create_klaus()`, `create_roxy()`, etc. set character-specific values.

**UpgradeManager** (`scripts/upgrades/upgrade_manager.gd`) manages the upgrade pool with weighted random selection, tag-based synergies (CHROME, NERVE, GLITCH, FLESH, VOLT), unique upgrade queuing, and a pity system that increases rare+ chances after common streaks. Synergy rule: 3 stacks of same tag grants a bonus (CHROME: +10 flat armor, NERVE: ×1.15 move speed, GLITCH: +1 extra upgrade choice). Dual-tag thresholds (3+ of two different tags) queue character-specific unique upgrades.

**HealthComponent** (`scripts/components/health_component.gd`) provides `take_damage(amount, source)`, `heal(amount)`, signals `health_changed`, `died`, `damage_taken`. Exports `max_hp = 100`. Supports `invincible` flag.

**WeaponBase** (`scripts/weapons/weapon_base.gd`) handles auto-fire/auto-aim, cooldown calculation from `weapon_data.fire_rate * owner attack_speed`, damage via `DamageCalculator` with crit, multishot spread (`SPREAD_ANGLE_DEG = 12`), auto-aim range (`AUTO_AIM_RANGE_MULT = 1.5`). Respects `SettingsManager.get_manual_fire()`.

##### Signal Flow

```
Player Hit → Hurtbox.hit_received → HealthComponent.take_damage
  → EventBus.player_damaged → HUD update, passive triggers
  → HealthComponent.health_changed → HP bar update
  → if dead: HealthComponent.died → EventBus.player_died
    → GameManager.state = DEAD → DeathScreen shown

Enemy Kill → EnemyBase._on_died
  → EventBus.enemy_killed → RunManager.kills++, XP drop, scrap
  → UpgradeManager effect callbacks (on_enemy_killed)
  → Passive callbacks → MetaProgression tracking

Level Up → XPManager.xp >= threshold
  → EventBus.player_leveled_up → GameManager.state = UPGRADE_SELECTION
  → UpgradeManager rolls 3 cards → UI shown → player picks
  → EventBus.upgrade_collected → stats applied
```

##### Scene Loading

Biome arenas are loaded via `get_tree().change_scene_to_file()`. Each arena scene (e.g., `main_kantine.tscn`) has a root Node2D with an arena controller script (e.g., `kantine_arena_main.gd`), a Room child (instanced `combat_room.tscn` or `arena_room.tscn`), the Player character, and a UI CanvasLayer with HUD, UpgradeSelection, and PauseMenu. Campaign progression transitions through `RunManager.complete_arena()` → EventBus.arena_complete → VictoryScreen → next arena or EventRoom.

---

#### Chapter 3 — Game Flow & Loop

##### Full Session Flow

1. **Title Screen** (`scenes/ui/title_screen.tscn`) — Video background, glitch shader, press any key
2. **Main Menu** (`scenes/ui/main_menu.tscn`) — Campaign / Arena / Endless mode selection, MeatCoin display, links to Unlock Shop
3. **Character Select** (`scenes/ui/character_select_new.tscn`) — Grid of 10 characters with stats preview, locked/unlocked state
4. **Biome Select** (`scenes/ui/biome_select.tscn`) — Available biomes with preview images, difficulty indicators
5. **Run Start** — `RunManager.start_run()` initializes counters, `GameManager.state = RUN_ACTIVE`
6. **Arena Combat** — Waves of enemies spawn, player kills them, collects XP gems and scrap
7. **Level Up** — XP threshold reached → `UPGRADE_SELECTION` state → 3 upgrade cards shown → player picks one
8. **Boss Wave** — At wave intervals, boss spawns with HP bar and indicator UI
9. **Arena Complete** — `EventBus.arena_complete` → VictoryScreen (stats summary, continue/exit)
10. **Inter-Arena** — Event Room (quiz/reward) or Shop (Kiosk NPC) between arenas
11. **Death** → DeathScreen (stats, retry/quit) → MeatCoins earned → meta progression saved
12. **Victory** → VictoryScreen (full run stats) → return to menu

##### Wave/Spawn Logic

The primary combat controller is `WaveArenaMain` (`scripts/rooms/wave_arena_main.gd`), used by most biome arenas. It manages:
- **Spawn intervals** that decrease over time (interpolated from start to min values)
- **Enemy count caps** (default ~90 max, varies by biome)
- **Boss spawn timers** (biome-specific, typically at 3–5 minute marks)
- **Wave escalation** — enemy types rotate and intensify over the arena duration

Each biome arena subclass (e.g., `kantine_arena_main.gd`, `gym_arena_main.gd`) overrides enemy pools, boss scenes, timing, and biome-specific mechanics.

##### Endless Mode

Described in `docs/endlosmodus_architektur.md`: After the campaign's final boss, `InfiniteArenaFloor` generates endless hash-based tiles. Scaling per wave: +25% enemy HP, −7% spawn interval, capped at ~90 enemies. Every 40 seconds a new wave tier begins.

##### Difficulty Scaling

`SettingsManager` defines difficulty multipliers: EASY 0.75×, NORMAL 1.0×, HARD 1.25×, INSANE 1.5×. These multiply enemy HP and damage. Per-biome multipliers from `dungeon_generator.gd`: `biome_hp_mult = [1.0, 1.6, 2.4, 3.5, 3.5, 4.0, 4.5]`. Room-level scaling: `room_scale = 1.0 + room_index * 0.08`. Base enemy count per room: `clamp(4 + room_index, 4, 14)`.

##### XP & Leveling

`XPManager`: `BASE_XP_TO_LEVEL = 16`, `XP_SCALING = 1.2`. Formula: `xp_to_next_level = int(16 * pow(1.2, level - 1))`. XP gems come in three sizes: SMALL (2 XP), MEDIUM (4 XP), LARGE (13 XP). Boss kills drop 5 small + 3 medium + 1 large. Level ups trigger upgrade selection.

##### Win/Loss Conditions

- **Win:** Defeat the final boss of the campaign sequence → VictoryScreen
- **Loss:** Player HP reaches 0 → DeathScreen
- **Endless:** No win condition — survive as long as possible, track waves survived

---

#### Chapter 4 — Screens & Menus

##### Title Screen
- **Scene:** `scenes/ui/title_screen.tscn`
- **Controller:** `scripts/ui/title_screen.gd`
- **Purpose:** Splash screen with animated video background, glitch shader on title text
- **UI elements:** Title label ("MEAT MACHINE CYCLE"), "Press Any Key" prompt, CRT scanline overlay
- **Transitions:** Any input → Main Menu

##### Main Menu
- **Scene:** `scenes/ui/main_menu.tscn`
- **Controller:** `scripts/ui/main_menu_controller.gd`
- **Purpose:** Mode selection and meta-progression hub
- **UI elements:** Campaign button, Arena button, Endless button, Unlock Shop button, Options button, Quit button, MeatCoin counter label, video background, CRT overlay
- **Transitions:** Mode select → Character Select; Shop → Unlock Shop; Options → Options overlay

##### Character Select
- **Scene:** `scenes/ui/character_select_new.tscn`
- **Controller:** `scripts/ui/character_select_controller.gd`
- **Purpose:** Choose one of 10 playable characters
- **UI elements:** Character grid (cards with portrait, name, stats), stat preview panel (HP, speed, damage, crit, dodge, armor), passive ability description, starting weapon display, lock/unlock overlay, select/back buttons
- **Data displayed:** CharacterData fields from `.tres` resources, unlock status from MetaProgression
- **Transitions:** Select → Biome Select; Back → Main Menu

##### Biome Select
- **Scene:** `scenes/ui/biome_select.tscn`
- **Controller:** `scripts/ui/biome_select_controller.gd`
- **Purpose:** Choose starting biome/arena
- **UI elements:** Biome cards with preview images, name, difficulty indicator, lock state
- **Transitions:** Select → Arena load; Back → Character Select

##### In-Run HUD
- **Scene:** `scenes/ui/hud.tscn`
- **Controller:** `scripts/ui/hud_controller.gd`
- **Purpose:** Real-time combat information overlay
- **UI elements:** HP bar (bottom, 30% width, flashes red ≤30%), weapon slots (top-left, 6 slots, 16×16 icons), passive icons (top-right), timer (top-center), XP bar (bottom), kill counter, scrap counter, level indicator, boss HP bar (when boss active), enemy danger indicators, damage numbers (floating)
- **Data displayed:** HealthComponent values, RunManager stats, UpgradeManager active upgrades

##### Pause Menu
- **Scene:** `scenes/ui/pause_menu.tscn`
- **Controller:** `scripts/ui/pause_menu_controller.gd`
- **Purpose:** Pause game, access options, restart or quit
- **UI elements:** Resume button, Restart button, Options button, Quit to Menu button, semi-transparent overlay
- **Transitions:** Resume → back to gameplay; Restart → reload arena; Options → Options overlay; Quit → Main Menu

##### Upgrade Selection
- **Scene:** `scenes/ui/upgrade_selection.tscn`
- **Controller:** `scripts/ui/upgrade_selection_controller.gd`
- **Purpose:** Choose one of 3 randomly rolled upgrades on level up
- **UI elements:** 3 upgrade cards in HBox (name, description, rarity glow, icon, tag indicators), reroll button (if available), skip button
- **Data displayed:** UpgradeData name, description, rarity, synergy tags
- **Transitions:** Pick card → apply upgrade → resume gameplay

##### Death Screen
- **Scene:** `scenes/ui/death_screen.tscn`
- **Controller:** `scripts/ui/death_screen_controller.gd`
- **Purpose:** Display run results after death
- **UI elements:** "YOU DIED" header, run stats (time survived, enemies killed, damage dealt, rooms cleared), MeatCoins earned, retry button, quit to menu button
- **Transitions:** Retry → reload arena; Quit → Main Menu

##### Victory Screen
- **Scene:** `scenes/ui/victory_screen.tscn`
- **Controller:** `scripts/ui/victory_screen_controller.gd`
- **Purpose:** Display results after arena clear or final victory
- **UI elements:** Stats summary, continue button (to next arena), exit button, MeatCoins earned
- **Transitions:** Continue → next arena / Event Room; Exit → Main Menu

##### Unlock Shop
- **Scene:** `scenes/ui/unlock_shop.tscn`
- **Controller:** `scripts/ui/unlock_shop_controller.gd`
- **Purpose:** Spend MeatCoins and NCPF on permanent unlocks
- **UI elements:** 5 tabs (Boni/permanent upgrades, Waffen/weapons, Charaktere/characters, Artefakte/artifacts, Leistungspaket/corporate benefits), item grid per tab, cost display, purchase button, currency counters, CRT overlay
- **Transitions:** Back → Main Menu

##### Event Room
- **Scene:** `scenes/rooms/event_room.tscn`
- **Controller:** `scripts/rooms/event_room.gd`
- **Purpose:** Inter-arena narrative encounter with choices
- **UI elements:** Background, event description text, 3 choice buttons (A/B/C), continue button, reward display
- **Data displayed:** Quiz questions with reward percentages (30%/10%/0%/−15 scrap)
- **Transitions:** Choice → reward applied → next arena

##### Settings / Options
- **Controller:** `scripts/ui/options_menu_controller.gd` (autoload overlay)
- **Purpose:** Audio, display, gameplay, accessibility settings
- **Settings available:** Master/SFX/Music volume (default 1.0/0.8/0.7), resolution (1280×720 through 2560×1440), VSync toggle, difficulty (Easy/Normal/Hard/Insane), screen shake toggle, colorblind mode (Deuteranopie/Protanopie/Tritanopie), gamepad deadzone (0.2), rumble toggle, VFX alpha (1.0), gore mode (Splatter/Classic/Off), language (DE/EN), manual fire toggle, damage numbers toggle
- **Persistence:** Saved to `user://settings.cfg`

---

#### Chapter 5 — Characters (Playable)

##### Klaus
**Resource:** `resources/characters/klaus_data.tres`
**Scene:** `scenes/characters/player.tscn`
**Script:** `scripts/characters/character_controller.gd`

**Stats:** Max HP: 100 | Move Speed: 105 | Base Damage: 10 | Crit: 10% / 1.5× | Dodge: 5% | Armor: 5 | Pickup Radius: 50
**Starting Weapon:** Toaster Arm (`toaster_arm`)
**Passive:** Beamten-Mentalität (`beamten_mentalitaet`) — bureaucratic resilience
**Spritesheet:** `assets/characters/Klaus_Spritesheet5x4.png` (5×4, 20 frames)

**Lore:** "Zuverlässiger Durchschnitts-Angestellter" — Klaus is the reliable everyman, a mid-level bureaucrat who has survived MeatCorp through sheer mediocrity. Every morning: 5 forms, 3 coffee breaks, 1 existential crisis.
**Design notes:** The default starter character. Balanced stats, no extreme strengths or weaknesses. Beamten-Mentalität passive provides steady survivability.

##### Roxy
**Resource:** `resources/characters/roxy_data.tres`
**Scene:** `scenes/characters/roxy.tscn`
**Script:** `scripts/characters/character_controller.gd`

**Stats:** Max HP: 80 | Move Speed: 120 | Base Damage: 10 | Crit: 10% / 1.5× | Dodge: 5% | Armor: 5
**Starting Weapon:** Staubsauger (`staubsauger`)
**Passive:** DIY-Implantate (`diy_implantate`) — self-installed cybernetics with unpredictable effects
**Spritesheet:** `assets/characters/Roxy_Spritesheet6x6.png` (6×6, 36 frames)

**Lore:** DIY-Cyber-Punk who installed her own implants. "Das Implantat hat beim dritten Einbau endlich funktioniert." Fast but fragile. Operates outside MeatCorp's official augmentation program.

##### Sabine
**Resource:** `resources/characters/sabine_data.tres`
**Scene:** `scenes/characters/sabine.tscn`

**Stats:** Max HP: 95 | Move Speed: 260 | Base Damage: 10 | Crit/Dodge/Armor: set per resource
**Starting Weapon:** Der Locher (`der_locher`)
**Passive:** Regulatorisch (`regulatorisch`) — regulatory compliance aura
**Spritesheet:** `assets/characters/sabine_comp_spriteheet14.png` (4×4, 14 frames)

**Lore:** "Sachbearbeiterin" — Sabine processes everything by the book. Her passive creates a regulatory field that affects nearby entities. "Antrag auf Genehmigung der Genehmigung liegt vor."

##### Unit-404
**Resource:** `resources/characters/unit_404_data.tres`
**Scene:** `scenes/characters/unit_404.tscn`

**Stats:** Max HP: 60 | Move Speed: 340 | Base Damage: 10 | Crit: 20% | Dodge: high
**Starting Weapon:** Die Mikrowelle (`mikrowelle`)
**Passive:** 404 Error (`404_error`) — glitch-based evasion and damage
**Spritesheet:** `assets/characters/unit_404_spritesheet28.png` (6×5, 28 frames)

**Lore:** "Defekter Kampfbot" — A malfunctioning combat bot from MeatCorp's security division. "FEHLER: Barista-Modul nicht gefunden." Extremely fast but fragile. High crit chance reflects unpredictable glitch behavior.

##### Dr. Fleisch
**Resource:** `resources/characters/dr_fleisch_data.tres`
**Scene:** `scenes/characters/dr_fleisch.tscn`

**Stats:** Max HP: 140 | Move Speed: 250 | Base Damage: 10 | Armor: 12
**Starting Weapon:** Biohazard Spitter (`biohazard_spitter`)
**Passive:** Organisch (`organisch`) — 1 HP/s regen, kills heal 1% max HP, damage taken grants +5% damage for 5s (max 5 stacks)
**Spritesheet:** `assets/characters/dr_fleisch_spritesheet15.png` (4×4, 15 frames)

**Lore:** "War mal Chirurg" — A former surgeon who went too far with organic augmentation. "Die Anamnese lautet: unheilbar awesome." Tank archetype with self-sustain through the Organisch passive.

##### Carmen
**Resource:** `resources/characters/carmen_data.tres`
**Scene:** `scenes/characters/carmen.tscn`

**Stats:** Max HP: 55 | Move Speed: 350 | Base Damage: 10
**Starting Weapon:** Redacted File (`redacted_file`)
**Passive:** Classified Intel (`classified_intel`) — stealth and intelligence gathering
**Spritesheet:** `assets/characters/Carmen_Spritesheet6x6.png` (6×6, 36 frames)

**Lore:** "Geheimdienstlerin" — MeatCorp's internal espionage agent. "[DIESER SATZ IST ALS STRENG GEHEIM EINGESTUFT]." Glass cannon with extreme speed and stealth mechanics.

##### Kosta
**Resource:** `resources/characters/kosta_data.tres`
**Scene:** `scenes/characters/kosta.tscn`

**Stats:** Max HP: 80 | Move Speed: 290 | Passive Luck: 0.15 | Passive XP Mult: 1.25
**Starting Weapon:** Schwebende Tabellenkalkulation (`spreadsheet`)
**Passive:** Praktikanten-Glück (`praktikanten_glueck`) — intern's luck boosts XP gain and upgrade rarity
**Spritesheet:** `assets/characters/kosta_der_praktikant_spritesheet15.png` (4×4, 15 frames)

**Lore:** "Findet immer den besten Kaffee" — The eternal intern who stumbles into success. "Kaffee ist keine Droge, es ist ein Lebensstil." Built for loot and XP farming with innate luck and XP multiplier bonuses.

##### Ingrid
**Resource:** `resources/characters/ingrid_data.tres`
**Scene:** `scenes/characters/ingrid.tscn`

**Stats:** Max HP: 70 | Move Speed: 310 | Passive Damage Mult: 0.7 (30% base damage penalty)
**Starting Weapon:** Meeting-Protokoll (`meeting_protokoll`)
**Passive:** Delegation (`delegation`) — ally kills grant +4% damage per stack (max 6), 3 ally kills heal 1 HP
**Spritesheet:** `assets/characters/ingrid_spritesheet12.png` (4×3, 12 frames)

**Lore:** "Delegiert alles" — A middle manager who never does her own work. "Ich hab das an meine Drohnen delegiert." Starts weak but scales with summon/ally synergies. Her 30% damage penalty is offset by stacking delegation bonuses.

##### Jürgen
**Resource:** `resources/characters/jurgen_data.tres`
**Scene:** `scenes/characters/jurgen.tscn`

**Stats:** Max HP: 120 | Move Speed: 240
**Starting Weapon:** Der Wischmopp (`der_wischmopp`)
**Passive:** Gebäudemanagement (`gebaeudemanagement`) — facilities management, trap deployment
**Spritesheet:** `assets/characters/Juergen_Spritesheet5x5.png` (5×5, 25 frames)

**Lore:** "Gebäudemanager" — The building manager who knows every vent shaft and maintenance tunnel. "Etage 3, Lüftungsschacht 7B — mein Reich." Deploys Jürgen Traps (scene: `scenes/passives/jurgen_trap.tscn`) that damage enemies walking over them.

##### Null
**Resource:** `resources/characters/null_data.tres`
**Scene:** `scenes/characters/null.tscn`

**Stats:** Max HP: 75 | Move Speed: 300
**Starting Weapon:** Ping (`ping`)
**Passive:** Datenexfiltration (`datenexfiltration`) — data theft from marked enemies
**Spritesheet:** `assets/characters/null_spritesheet12.png` (4×3, 12 frames)

**Lore:** "Fehler 000" — A data entity that shouldn't exist. Communicates in binary: "01001000 01000001 01001100 01001100 01001111 00111111" Marks enemies for bonus damage and information extraction.

---

#### Chapter 6 — Enemies & Bosses

##### Biome 01 — Office (Büro)

###### Cubicle Drone
**Resource:** `resources/enemies/01_office/cubicle_drone_data.tres`
**Scene:** `scenes/enemies/01_office/cubicle_drone.tscn`
**Stats:** HP 30 | Speed 120 | Damage 8 | Behavior: PATROL_CHASE
**AI:** Basic chase state machine (Idle → Chase → Attack Melee). The most common fodder enemy.
**Lore:** Mindless office worker drone, still filing TPS reports in death.

###### Hopper-Zecke
**Resource:** `resources/enemies/05_fleshtek_lab/hopper_zecke_data.tres`
**Scene:** `scenes/enemies/05_fleshtek_lab/hopper_zecke.tscn`
**Biom:** 05 — fleshtek_lab (zuvor irrtümlich Büro)
**Stats:** HP 25 | Speed 175 | Damage 9 | Behavior: PATROL_CHASE
**AI:** Fast melee chaser. Low HP, high aggression.

###### Spam Bot
**Resource:** `resources/enemies/01_office/spam_bot_data.tres`
**Scene:** `scenes/enemies/01_office/spam_bot.tscn`
**Stats:** HP 30 | Speed 90 | Damage 8 | Behavior: RANGED_BURST
**AI:** Ranged attacker firing `spambot_projectile.tscn`. Kites at distance.

###### Floating Excel
**Resource:** `resources/enemies/01_office/floating_excel_data.tres`
**Scene:** `scenes/enemies/01_office/floating_excel.tscn`
**Stats:** HP 100 | Speed 55 | Damage 8 | Behavior: PATROL_CHASE
**AI:** Slow tanky chaser. A floating spreadsheet that absorbs punishment.

###### Firewall
**Resource:** `resources/enemies/01_office/firewall_data.tres`
**Scene:** `scenes/enemies/01_office/firewall.tscn`
**Stats:** HP 72 | Speed 50 | Damage 12 | Behavior: TANK_SHIELD
**AI:** Shield-bearing tank. Slow but high damage, blocks incoming fire from one direction.

###### Corpo Agent
**Resource:** `resources/enemies/01_office/corpo_agent_data.tres`
**Scene:** `scenes/enemies/01_office/corpo_agent.tscn`
**Stats:** HP 40 | Speed 130 | Damage 9.6 | Behavior: RANGED_BURST
**AI:** Ranged burst attacker. Corporate security with moderate stats.

###### Clipboard Karen
**Resource:** `resources/enemies/01_office/clipboard_karen_data.tres`
**Scene:** `scenes/enemies/01_office/clipboard_karen.tscn`
**Stats:** HP 44 | Speed 100 | Damage 6.4 | Behavior: SUPPORT
**AI:** Support healer. Heals nearby allies, stays at medium range.

###### Corpo-Drone
**Resource:** `resources/enemies/01_office/corpo_drone_data.tres`
**Scene:** `scenes/enemies/01_office/corpo_drone.tscn`
**Stats:** HP 20 | Speed 165 | Damage 6 | Behavior: PATROL_CHASE
**AI:** Fast, fragile drone. Swarm enemy.

###### Patch Tuesday
**Resource:** `resources/enemies/01_office/patch_tuesday_data.tres`
**Scene:** `scenes/enemies/01_office/patch_tuesday.tscn`
**Stats:** HP 20 | Speed 140 | Damage 32 | Behavior: SUICIDE
**AI:** Suicide bomber. Rushes player, explodes at ≤30px for 25 damage in 60px radius. High risk/reward.

###### Printer Jam (Mini-Boss)
**Resource:** `resources/enemies/01_office/printer_jam_data.tres`
**Scene:** `scenes/enemies/01_office/printer_jam.tscn` / `printer_jam_boss.tscn`
**Script:** `scripts/enemies/printer_jam_boss.gd`
**Stats:** HP 320 | Speed 0 (stationary) | Damage 9.6 | Behavior: RANGED_BURST
**Boss Mechanics:** 3 phases of radial projectile bursts. Phase 1: 5 shots, Phase 2: 8 shots at 13 damage, Phase 3: 12 shots at 16 damage. Stationary turret boss. Fires `printer_jam_projectile.tscn`.

###### HR Manager (Tribunal Member)
**Resource:** `resources/enemies/01_office/hr_manager_data.tres`
**Scene:** `scenes/enemies/01_office/hr_manager.tscn`
**Script:** `scripts/enemies/hr_manager.gd`
**Stats:** HP 600 | Speed 90 | Damage 8

###### Compliance Officer (Tribunal Member)
**Resource:** `resources/enemies/01_office/compliance_officer_data.tres`
**Script:** `scripts/enemies/compliance_officer.gd`
**Stats:** HP 600 | Speed 80 | Damage 14
**Special:** While alive, grants 50% damage reduction to other tribunal members.

###### Performance Reviewer (Tribunal Member)
**Resource:** `resources/enemies/01_office/performance_reviewer_data.tres`
**Script:** `scripts/enemies/performance_reviewer.gd`
**Stats:** HP 600 | Speed 100 | Damage 10
**AI:** Ranged DPS with 3-burst attack pattern.

###### Der Abteilungsleiter (Boss)
**Resource:** `resources/enemies/01_office/abteilungsleiter_data.tres`
**Scene:** `scenes/enemies/01_office/abteilungsleiter_boss.tscn`
**Script:** `scripts/enemies/abteilungsleiter_boss.gd`
**Stats:** HP 240 | Speed 200 | Damage 12
**Boss Mechanics:** Multi-phase charge boss. Phase 1: chase at 110 speed. Phase 2 (60% HP): charge at 340 speed, spawns drones. Phase 3 (25% HP): charge at 480, spawns Corpo Agents. FROZEN status stops charges.

###### HR-Tribunal (Boss)
**Scene:** `scenes/enemies/01_office/hr_tribunal.tscn` (via `scenes/enemies/03_ceo/hr_tribunal.tscn`)
**Script:** `scripts/enemies/hr_tribunal_boss.gd`
**Mechanics:** 3-member tribunal (HR Manager, Compliance Officer, Performance Reviewer). Each downed member revives after 10s at 30% HP. While Compliance Officer lives, others take 50% reduced damage. Second death during down-state prevents revive. Last member death triggers `EventBus.boss_died`.

##### Biome 02 — Server Room

###### Spinnen-Drohne
**Resource:** `resources/enemies/02_server_room/sr_spider_data.tres`
**Stats:** HP 18 | Speed 155 | Damage 5 | PATROL_CHASE

###### Kabel-Arm
**Resource:** `resources/enemies/02_server_room/sr_kabelarm_data.tres`
**Stats:** HP 25 | Speed 125 | Damage 8 | PATROL_CHASE

###### Update-Runner
**Resource:** `resources/enemies/02_server_room/sr_update_runner_data.tres`
**Stats:** HP 28 | Speed 140 | Damage 18 | PATROL_CHASE

###### Logic-Bomb
**Resource:** `resources/enemies/02_server_room/sr_logic_bomb_data.tres`
**Stats:** HP 35 | Speed 150 | Damage 45 | SUICIDE
**AI:** Suicide bomber — rushes and detonates for massive damage.

###### Bit-Siphon
**Resource:** `resources/enemies/02_server_room/sr_bit_siphon_data.tres`
**Stats:** HP 45 | Speed 110 | Damage 10 | RANGED_BURST

###### Bus-Pirate
**Resource:** `resources/enemies/02_server_room/sr_bus_pirate_data.tres`
**Stats:** HP 55 | Speed 130 | Damage 8 | PATROL_CHASE

###### Zombie-Hausmeister
**Resource:** `resources/enemies/02_server_room/sr_janitor_data.tres`
**Stats:** HP 55 | Speed 55 | Damage 9 | PATROL_CHASE

###### Kabel-Techniker
**Resource:** `resources/enemies/02_server_room/sr_kabelmann_data.tres`
**Stats:** HP 35 | Speed 80 | Damage 7 | PATROL_CHASE

###### Garbage-Collector
**Resource:** `resources/enemies/02_server_room/sr_garbage_collector_data.tres`
**Stats:** HP 65 | Speed 90 | Damage 5 | SUPPORT

###### Data-Wraith
**Resource:** `resources/enemies/02_server_room/sr_data_wraith_data.tres`
**Stats:** HP 40 | Speed 140 | Damage 18 | PATROL_CHASE

###### Packet-Sniffer
**Resource:** `resources/enemies/02_server_room/sr_packet_sniffer_data.tres`
**Stats:** HP 50 | Speed 100 | Damage 12 | RANGED_BURST

###### Stack-Overflow
**Resource:** `resources/enemies/02_server_room/sr_stack_overflow_data.tres`
**Stats:** HP 120 | Speed 70 | Damage 25 | TANK_SHIELD

###### I/O-Warden
**Resource:** `resources/enemies/02_server_room/sr_io_warden_data.tres`
**Stats:** HP 90 | Speed 60 | Damage 15 | TANK_SHIELD

###### Kernel-Crasher
**Resource:** `resources/enemies/02_server_room/sr_kernel_crasher_data.tres`
**Stats:** HP 150 | Speed 50 | Damage 35 | TANK_SHIELD

###### Server Rack Bosses
Three variants of stationary rack bosses (`server_rack_boss.gd`):
- **Kühlsystem-Rack** (HP 350, stationary, damage 12) — Cryo rings, CryoHazardZone spawns, Cascade Phase 2. Has `revive_shield` mechanic.
- **Prozessor-Rack** (HP 450, speed 30, ranged burst)
- **Datenspeicher-Rack** (HP 600, stationary, damage 18)

###### Das Hochspannungsrelais (Boss)
**Resource:** `resources/enemies/02_server_room/sr_relais_data.tres`
**Script:** `scripts/enemies/server_relais_boss.gd`
**Stats:** HP 3000 | Speed 95 | Damage 18
**Mechanics:** Lightning-arc teleport, surge attacks, Blackout Cascade in Phase 2. Optional `revive_shield` grants +20% HP once.

###### Der Redundanzserver (Boss)
**Resource:** `resources/enemies/02_server_room/sr_redundanz_data.tres`
**Script:** `scripts/enemies/server_redundanz_boss.gd`
**Stats:** HP 2800 | Speed 55 | Damage 14
**Mechanics:** Salvos + minion spawns. Arena links a `revive_target` to another boss for shield mechanics.

###### Mainframe-Cluster (Boss)
**Resource:** `resources/enemies/02_server_room/mainframe_cluster_data.tres`
**Script:** `scripts/enemies/mainframe_cluster_boss.gd`
**Stats:** HP 1400 | Speed 70 | Damage 14
**Mechanics:** Triple-burst rack attacks, spawns `ds_datenpaket` minions, Phase 3 rotating projectile ring.

##### Biome 03 — CEO Penthouse

Notable enemies include:
- **CEO-Bodyguard** (HP 250, speed 120, damage 40, TANK) — Elite melee guard
- **Tax-Evader** (HP 65, speed 155, damage 18) — Fast hit-and-run
- **Golden-Handshake Bot** (HP 150, speed 120, damage 20, TANK) — Armored enforcer
- **Shareholder-Sentinel** (HP 70, speed 100, damage 30, RANGED) — High-damage ranged
- **Lobbyist-Laser** (HP 120, speed 95, damage 28, RANGED)
- **Board-Member** (HP 400, speed 60, damage 35, TANK) — Heavy tank
- **Kellner** (HP 22, speed 135, damage 7) — Fast weak fodder

###### CEO-Mech (Boss)
**Script:** `scripts/enemies/ceo_mech.gd`
**Stats:** HP 800 | Speed 160 | Damage 18
**Boss Mechanics:** 3 phases. Laser sweep (LASER_DMG 18), projectile salvos, ground slam, drone spawns, aerial bombs (BOMB_DMG 30). Each phase escalates attack frequency and adds new abilities. Emits `phase_changed` signal.

###### Board Member Construct (Boss)
**Resource:** `resources/enemies/03_ceo/board_member_construct_boss_data.tres`
**Script:** `scripts/enemies/board_member_construct_boss.gd`
**Stats:** HP 1600 | Speed 80 | Damage 28
**Mechanics:** At 50% HP, divides into a clone (`is_clone`). Original fires 6-way spread, clone fires 4-way. Only the original reports `boss_hp_changed`.

###### Merger-Megalith (Boss)
**Resource:** `resources/enemies/03_ceo/merger_megalith_boss_data.tres`
**Script:** `scripts/enemies/merger_megalith_boss.gd`
**Stats:** HP 2000 | Speed 55 | Damage 30
**Mechanics:** Absorbs regular enemies within 160px, gaining +3% max HP per absorption. Charge attack + shockwave ring. Phase transitions at 60% and 25% HP.

###### Reorg-Committee (Boss)
**Resource:** `resources/enemies/03_ceo/reorg_committee_boss_data.tres`
**Script:** `scripts/enemies/reorg_committee_boss.gd`
**Stats:** HP 1800 | Speed 85 | Damage 22
**Mechanics:** Rotates between TANK/HEALER/DPS roles every 8s (5s in Phase 2). Tank mode: 40% DR + charge. Healer: self-heal + entry spread. DPS: burst + Phase 3 rotating ring. Phases at 50% and 20% HP.

##### Biome 04 — Kantine

> **Design-Entscheidung (2026-06-01) — Roster-Kuratierung.** Der ursprüngliche Über-Bestand
> von 28 Trash/Elite-Typen wurde auf ein kuratiertes **9 Trash + 3 Elite + 2 Boss** reduziert.
> Auswahlkriterien: dedizierte Sprite-Art vorhanden + Archetyp-Abdeckung (Tank / Projektil /
> Melee-Chaser / Suicide) in beiden Klassen. `kt_microwave_mimic` wurde dabei zum **Suicider**
> umgebaut (überhitzt → explodiert, `enemy_suicide.gd`). 16 Typen ohne Art/Profil wurden komplett
> entfernt (Scene + .tres + Spawn-Ref + CSV).

**Trash (9):**
- **Meat-Grinder Mk.I** / **Metzger-Koch** / **Dish-Washer** — Melee Chaser (PATROL_CHASE)
- **Slicer-Drone** / **Pest-Control Bot** — Projektil (RANGED_BURST)
- **Spoon-Striker** — Tank (TANK_SHIELD)
- **Microwave-Mimic** — Suicide (SUICIDE, Radius 60 / 20 DMG)
- **Bewertungs-Bot** (`kantine_bewertungs_bot.gd`) — Tank/Support, 0.4× incoming für Verbündete in 200px
- **Tablett-Träger** (`kantine_tablett_traeger.gd`, WANDER_SPEED 110) — Swarm-Melee, Kontakt → 8 Tabletts je 10 DMG

**Elite (3, selten ab 90s):**
- **Chef-Automaton** (`kt_chef_automaton`, HP 260) — Tank-Elite (TANK_SHIELD)
- **Kantinen-Koch** (`kantine_koch.gd`, HP 124) — Ranged-Elite, wirft `KantineSuppenterrine` alle 3.5s (1.75s Rage <30% HP)
- **Reinigungskraft** (`kantine_reinigungskraft.gd`, HP 169) — Melee-Elite, Wischzonen + Rage 8s (Slam 35 DMG); CONFUSED leitet Targeting auf Chefkoch um

**Entfernt (16):** Zombie-Koch, Freezer-Ghost, Vending-Vanguard, Bento-Bot, Burnout-Manager,
Kettensägen-Koch, Condiment-Crusader, Dumbwaiter-Drone, Fork-Fiend, Kitchen-Mascot, Mail-Drohne,
Napkin-Nimble, Nutrient-Enforcer, Salad-Tosser, Schild-Trooper, Steam-Vent Specter.

###### Der Chefkoch (Boss)
**Script:** `scripts/enemies/der_chefkoch_boss.gd` + `kantine_chefkoch.gd`
**Stats:** Koch HP 600, plus Kessel (pot) as secondary target
**Mechanics:** Node2D with Koch + Kessel. Koch chases. `tagesmenü_ready` triggers: Kessel cooks a random enemy → 15s buff (+30% speed, +20% outgoing damage) for other enemies. Destroying Kessel triggers `enter_rage` (+60% speed, halved menu cooldown).

###### Suppentopf-Ungetüm (Boss)
**Resource:** `resources/enemies/04_cafeteria/kantine_suppentopf_boss_data.tres`
**Script:** `scripts/enemies/kantine_suppentopf_boss.gd`
**Stats:** HP 3500
**Mechanics:** 3 phases: soup fan attacks, slam, carpet bombing, spawns Meat-Grinder minions with cap.

##### Biome 05 — FleshTek Lab

Notable enemies:
- **Projektmanager** (`ft_projektmanager.gd`) — Aura 200px: +25% speed, +20% outgoing damage to nearby enemies
- **Debugger** (`ft_debugger.gd`) — One-time revive at 50% HP after 1.5s death delay
- **Umstrukturierung** (`ft_umstrukturierung.gd`) — On death, spawns N smaller copies
- **Biomasse-Blob** (`ft_biomasse_blob.gd`) — 2-hit shield before taking HP damage; shield break causes stun; regenerates after 8s
- **Revisions-Loop** (`ft_revisions_loop.gd`) — Observes kills, after 4s reanimates the best-stat corpse at 40% HP (once per instance)
- **Autonomer Arm** (`ft_autonomer_arm.gd`) — Basic chase enemy

###### Betriebsrat (Boss)
**Script:** `scripts/enemies/betriebsrat_boss.gd`
**Mechanics:** 5× `BetriebsratMember`. 15s revive timer, 40% HP on revive. Every 20s: Tagesordnung (speaker rotation, others pause 1.5s). When 3+ permanently dead → triggers Fusion Phase.

###### Betriebsrat Fusion (Boss Phase 3)
**Script:** `scripts/enemies/ft_betriebsrat_fusion.gd`
**Mechanics:** Chase + flesh/neuro rings + minion spawns. At 50% HP: Phase 2 with rotating fusion beams.

###### Agile Transformation (Boss)
**Script:** `scripts/enemies/agile_transformation_boss.gd`
**Stats:** Chase 90 | Teleport + spread
**Mechanics:** Scope-Creep: gains −15% incoming damage per phase transition.

###### Chief Wellbeing Officer (Boss)
**Script:** `scripts/enemies/chief_wellbeing_officer_boss.gd`
**Stats:** Chase 75
**Mechanics:** Toxic pool placement + spread. Phase 2+: heals from active pools.

##### Biome 07 — Fleshtek Outpost (Außenposten)

###### Der Forscher (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_forscher_data.tres`
**Script:** `scripts/enemies/ft_o_forscher.gd`
**Stats:** HP 130 | Speed 95 | Damage 16 | RANGED_BURST | Range 280 | Cooldown 2.0s | XP 10
**AI:** Ranged attacker, hält Distanz.

###### Die Überwachungsdrohne (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_drohne_data.tres`
**Script:** `scripts/enemies/ft_o_drohne.gd`
**Stats:** HP 60 | Speed 155 | Damage 14 | RANGED_BURST | Range 340 | Cooldown 1.8s | XP 6
**AI:** Schneller Ranged-Angreifer, fragil.

###### Der Kortex-Glob (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_kortex_glob_data.tres`
**Script:** `scripts/enemies/ft_o_kortex_glob.gd`
**Stats:** HP 300 | Speed 65 | Damage 28 | PATROL_CHASE | XP 14
**Mechanics:** Schild absorbiert 3 Treffer → 1.8s Stun. Regeneriert nach 10s.

###### Die Synapse-Spinne (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_synapse_spinne_data.tres`
**Script:** `scripts/enemies/ft_o_synapse_spinne.gd`
**Stats:** HP 95 | Speed 125 | Damage 20 | PATROL_CHASE | XP 9
**Mechanics:** Tod → spawnt 2× Überwachungsdrohne.

###### Der Bohr-Läufer (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_bohr_laeufer_data.tres`
**Script:** `scripts/enemies/ft_o_bohr_laeufer.gd`
**Stats:** HP 70 | Speed 155 | Damage 22 | PATROL_CHASE | XP 8
**Mechanics:** Enrage bei ≤25% HP → Geschwindigkeit ×2.0, roter Tint.

###### Das Testsubjekt (Trash)
**Resource:** `resources/enemies/07_fleshtek_outpost/ft_o_testsubjekt_data.tres`
**Script:** `scripts/enemies/ft_o_testsubjekt.gd`
**Stats:** HP 380 | Speed 50 | Damage 35 | PATROL_CHASE | XP 18
**AI:** Langsamer Melee-Tank, kein Special.

###### Chef-Biologin (Boss)
**Script:** `scripts/enemies/chef_biologin_boss.gd`
**Mechanics:** Tentacle sweep + blob spawns + tracking shot in Phase 3.

###### R&D-Prototyp (Boss)
**Script:** `scripts/enemies/rnd_prototyp_boss.gd`
**Mechanics:** Trail pools (DoT), overclock bursts, Phase 3: permanent overclock + spread.

###### Inkubator (Boss)
**Script:** `scripts/enemies/inkubator_boss.gd`
**Mechanics:** Stationary. Spawns blobs + arms. Rotating projectile shots.

##### Biome 06 — Recycling (Die Papierlosen)

###### Ausgestossener
**Resource:** `resources/enemies/06_recycling/pl_ausgestossener_data.tres`
**Stats:** HP 28 | Speed 155 | Damage 8 | PATROL_CHASE

###### Flickmacher
**Resource:** `resources/enemies/06_recycling/pl_flickmacher_data.tres`
**Script:** `scripts/enemies/pl_flickmacher.gd`
**Stats:** HP 50 | Speed 85 | Damage 6
**AI:** Heal-state support enemy.

###### Schrottsammler
**Resource:** `resources/enemies/06_recycling/pl_schrottsammler_data.tres`
**Script:** `scripts/enemies/pl_schrottsammler.gd`
**Stats:** HP 38 | Speed 110 | Damage 10 | RANGED_BURST
**AI:** Panics at 50% HP (speed ×1.8 for 3s).

###### Schrottgolem (Boss)
**Resource:** `resources/enemies/06_recycling/pl_schrottgolem_data.tres`
**Script:** `scripts/enemies/pl_schrottgolem_boss.gd`
**Stats:** HP 800 | Speed 55 | Damage 25
**Mechanics:** Slow chase, charge attack, ground slam (35 damage, 120px). On death: spawns 3× Schrottsammler.

###### Aktenvernichter (Boss)
**Script:** `scripts/enemies/pl_aktenvernichter_boss.gd`
**Stats:** Chase 85→140 in Phase 2
**Mechanics:** Shred-burst attacks. Phase 2 spawns Flickmacher helpers.

##### Biome 08 — Gym (Fitnessstudio)

Notable enemies:
- **Cardio-Zombie** (`gy_cardio_zombie.gd`, speed 56) — slow chase
- **Treadmill-Victim** (`gy_treadmill_victim.gd`, speed 143) — fast chase
- **CrossFit-Fanatiker** (`gy_crossfit_fanatic.gd`, speed 131) — burst damage (240 over 0.5s, 3s cooldown)
- **Dumbbell-Tosser** (`gy_dumbbell_tosser.gd`) — Kiting, 22 damage, 2.5s cooldown
- **Mirror-Klon** (`gy_mirror_clone.gd`, speed 101) — On first death: splits into 2 clones at 50 HP each
- **Sauna-Ghost** (`gy_sauna_ghost.gd`, speed 98) — Heat damage aura: 6 DPS in 60px every 1.5s
- **Supplement-Seller** (`gy_supplement_seller.gd`) — Heals allies 20 HP every 3s in 200px radius
- **Yoga-Irrer** (`gy_yoga_weirdo.gd`, speed 109) — Dodge teleport every 4s, 130px
- **Protein-Shaker** (`gym_protein_shaker.gd`) — Rush 150 speed. On death or BURNING: explosion 50 damage (120/240px), leaves GymPerfZone
- **Personal Trainer** (`gym_personal_trainer.gd`) — Aura: +25% speed, +15% damage to allies. BURNING disables bands for 4s
- **KPI-Monster** (`gym_kpi_monster.gd`) — Quarterly evolution every 30s: Q1→Q4 (HP 200→800, scaling speed/damage/size). Q4: shockwave steps
- **Spinning-Klasse** (`gym_spinning_klasse.gd`) — Single HP pool, 5 "bikes" in orbit. Contact 45 damage, KB 300. FROZEN stops orbit
- **Betriebsprüfer** (`gym_betriebspruefer.gd`) — Scrap drain (5→10), Nachforderung buffs enemies +20% damage for 5s. Melee 40 + stun 1.5s
- **Aktionär** (`gym_aktionaer.gd`) — Stationary (1500 HP). Every 15s: marks target for +30% incoming damage for 5s

###### Der Fitnessinstruktor (Boss)
**Script:** `scripts/enemies/der_fitnessinstruktor_boss.gd` + `gym_fitnessinstruktor.gd`
**Stats:** HP 1200
**Mechanics:** CARDIO/MORPH/STRENGTH phase rotation. Kettlebell (22 damage), Groundwave (60 damage, 200px). Below 50% HP: faster phase transitions. MORPH phase: incoming damage ×2. Below 30% HP: MAXIMALPULS permanent phase.

###### Gewichtheber (Boss)
**Script:** `scripts/enemies/gewichtheber_boss.gd`
**Stats:** HP 1800 | Chase 55→130
**Mechanics:** Slam chains, shockwaves at player footprint, contact 35 damage.

###### Die AGO (Boss)
**Script:** `scripts/enemies/die_ago_boss.gd`
**Mechanics:** Manages 4× Aktionär sub-bosses. Spawns new sub-bosses at 60/75/30s intervals. "Goldene Aktie" on Aktionär death: remaining get HP×2, outgoing×1.5.

##### Biome 09 — Cloud (Datenstrom)

###### Datenpaket
**Resource:** `resources/enemies/09_cloud/ds_datenpaket_data.tres`
**Script:** `scripts/enemies/ds_datenpaket.gd`
**Stats:** HP 22 | Speed 175 | Damage 9 | RANGED_BURST

###### Korrumpiertes Protokoll
**Script:** `scripts/enemies/ds_korrumpiert.gd`
**Stats:** HP 55 | Speed 100 | Damage 14
**AI:** Below 35% HP: speed ×2.5, outgoing damage ×1.5.

###### System-Integrität
**Script:** `scripts/enemies/ds_integritaet.gd`
**Stats:** HP 70 | Speed 65 | Damage 5
**AI:** Pulse every 1.5s: −30% incoming damage for neighbors in 220px radius.

###### Die Korruption (Boss Phase 1)
**Resource:** `resources/enemies/09_cloud/server_cloud_boss_p1_data.tres`
**Script:** `scripts/enemies/server_cloud_boss_p1.gd`
**Stats:** HP 5000 | Speed 48 | Damage 22
**Mechanics:** Data-Stream attacks, Firewall-Laser, Corruption-Bomb, minion spawns. Emits `phase_transition_ready` on death → transitions to Phase 3.

###### Das Void-Protokoll (Boss Phase 3)
**Resource:** `resources/enemies/09_cloud/server_cloud_boss_p3_data.tres`
**Script:** `scripts/enemies/server_cloud_boss_p3.gd`
**Stats:** HP 7500 | Speed 30 | Damage 30
**Mechanics:** Void-Cascade, Void-Beam, Blackout (fullscreen + AoEs), minion spawns. "Reality Collapse" at Phase 2 (50% HP): slow + %max_hp damage.

##### Shared / Cross-Biome Bosses

###### Der Server
**Resource:** `resources/enemies/shared/der_server_data.tres`
**Script:** `scripts/enemies/der_server_boss.gd`
**Stats:** HP 8000 | Speed 80 | Damage 20
**Mechanics:** 3 phases: Salvo, Glitch-Teleport, Ring, Minions. "Überlast" mode: invulnerable + speed 3.5× + Datenstrom. HP scales with MetaProgression sum.

###### Fleischwolf-KI
**Resource:** `resources/enemies/shared/fleischwolf_ki_data.tres`
**Script:** `scripts/enemies/fleischwolf_ki.gd`
**Stats:** HP 5000 | Speed 130 | Damage 18
**Mechanics:** 3 phases. Phase 2: spawns office enemies + salvo + ring. "Überlast": invulnerable + speed boost. Contact hitbox fallback: 18 damage.

---

#### Chapter 7 — Biomes & Arenas

##### Office (Biom 01)
**Arena scene:** `scenes/arenas/main.tscn`
**Controller:** `scripts/main.gd` + `scripts/rooms/wave_arena_main.gd`
**Visual identity:** Office tileset (`assets/tiles/Office/`), cubicle-gray palette, fluorescent lighting. Carpet floors, desk obstacles, printer stations.
**Enemy roster:** Cubicle Drone, Spam Bot, Floating Excel, Firewall, Corpo Agent, Clipboard Karen, Corpo-Drone, Patch Tuesday
**Bosses:** Printer Jam (mini), Abteilungsleiter, HR-Tribunal
**Story:** Ground floor of MeatCorp HQ. The mundane cubicle farm where the cycle begins. Every drone was once someone with dreams.

##### Server Room (Biom 02)
**Arena scene:** `scenes/arenas/main_server_room.tscn` + `scenes/arenas/main_server_biome.tscn`
**Controller:** `scripts/rooms/server_room_main.gd` + `scripts/rooms/server_biome_arena_main.gd`
**Visual identity:** Server rack tileset (`assets/tiles/Server_Room/`), blue/green terminal glow, cable tangles, blinking LEDs.
**Enemy roster:** Spinnen-Drohne, Kabel-Arm, Update-Runner, Logic-Bomb, Bit-Siphon, Bus-Pirate, Zombie-Hausmeister, Kabel-Techniker, Garbage-Collector, Data-Wraith, Packet-Sniffer, Stack-Overflow, I/O-Warden, Kernel-Crasher
**Bosses:** Server Rack trio (Kühlsystem/Prozessor/Datenspeicher), Hochspannungsrelais, Redundanzserver, Mainframe-Cluster
**Story:** MeatCorp's data backbone. The servers are alive — corrupted AI processes hunt intruders.

##### CEO Penthouse (Biom 03)
**Arena scene:** `scenes/arenas/main_ceo_arena.tscn`
**Controller:** `scripts/rooms/ceo_arena_main.gd`
**Visual identity:** Penthouse tileset (`assets/tiles/Penthouse/`, `CEO/`), gold/marble luxury, executive furniture.
**Enemy roster:** CEO-Bodyguard, Tax-Evader, Golden-Handshake Bot, Shareholder-Sentinel, Lobbyist-Laser, Board-Member, Kellner, Schild-Träger, Zigarre-Cyborg, HR-Inquisitor, Luxury-Drone, Corporate-Espion, Executive-Assistant, and more (30 total)
**Bosses:** CEO-Mech, Board Member Construct, Merger-Megalith, Reorg-Committee
**Story:** The top floor. Where MeatCorp's executives feast while the workers below are ground through the cycle. Gold-plated excess hiding mechanical brutality.

##### Kantine (Biom 04)
**Arena scene:** `scenes/arenas/main_kantine.tscn`
**Controller:** `scripts/rooms/kantine_arena_main.gd`
**Visual identity:** Kitchen tileset (`assets/tiles/Kantine/`), stainless steel, food splatter, steam vents.
**Enemy roster (kuratiert):** 9 Trash (Meat-Grinder, Metzger-Koch, Dish-Washer, Slicer-Drone, Pest-Control Bot, Spoon-Striker, Microwave-Mimic, Bewertungs-Bot, Tablett-Träger) + 3 Elite (Chef-Automaton, Kantinen-Koch, Reinigungskraft) + 2 Boss
**Bosses:** Der Chefkoch, Suppentopf-Ungetüm
**Unique mechanic:** Puddle zones (`KantinePfuetze`) that slow and deal DoT. Suppenterrine projectiles create puddles on impact.
**Story:** MeatCorp's cafeteria. The food is technically edible. The chef is technically human. The health inspector was technically never seen again.

##### FleshTek Lab (Biom 05)
**Arena scene:** `scenes/arenas/main_fleshtek.tscn`
**Controller:** `scripts/rooms/fleshtek_arena_main.gd`
**Visual identity:** Lab tileset (`assets/tiles/FleshTek/`), organic-tech hybrid, bio-tanks, exposed wiring merged with flesh.
**Enemy roster:** Projektmanager, Debugger, Umstrukturierung (splits on death), Biomasse-Blob, Revisions-Loop, Autonomer Arm, Betriebsrat-Members A/B/C
**Bosses:** Betriebsrat (5-member + Fusion), Agile Transformation, Chief Wellbeing Officer, Chef-Biologin, R&D-Prototyp, Inkubator
**Story:** MeatCorp's R&D division where human augmentation experiments go wrong. The Betriebsrat (workers' council) has been augmented beyond recognition.

##### Recycling (Biom 06 — Die Papierlosen)
**Arena scene:** `scenes/arenas/main_recycling.tscn`
**Controller:** `scripts/rooms/recycling_arena_main.gd`
**Visual identity:** Recycling tileset (`assets/tiles/recycling/`), scrap metal, rust, industrial waste.
**Enemy roster:** Ausgestossener, Flickmacher, Schrottsammler
**Bosses:** Schrottgolem, Aktenvernichter, Fleischwolf-KI (shared)
**Story:** Where discarded employees and broken machines end up. The Papierlosen (undocumented) survive on scraps and rage.

##### Gym (Biom 08 — Fitnessstudio)
**Arena scene:** `scenes/arenas/main_gym.tscn`
**Controller:** `scripts/rooms/gym_arena_main.gd`
**Visual identity:** Gym tileset (`assets/tiles/gym/`), exercise equipment, mirrors, locker rooms.
**Enemy roster:** 20+ enemies including Cardio-Zombie, Treadmill-Victim, CrossFit-Fanatiker, Dumbbell-Tosser, Mirror-Klon, Sauna-Ghost, Supplement-Seller, Yoga-Irrer, Protein-Shaker, Personal Trainer, KPI-Monster, Spinning-Klasse, Betriebsprüfer, Aktionär
**Bosses:** Der Fitnessinstruktor, Gewichtheber, Die AGO
**Unique mechanic:** GymPerfZone — 8s buff zones left by Protein-Shaker explosions that boost speed +40% for both players and enemies.
**Story:** MeatCorp's mandatory wellness program. Performance metrics are enforced at the molecular level.

##### Cloud (Biom 09 — Datenstrom)
**Arena scene:** `scenes/arenas/main_cloud.tscn`
**Controller:** `scripts/rooms/cloud_arena_main.gd`
**Visual identity:** Cloud tileset (`assets/tiles/cloud/`), digital void, data streams, corruption patterns.
**Enemy roster:** Datenpaket, Korrumpiertes Protokoll, System-Integrität
**Bosses:** Die Korruption (Phase 1), Das Void-Protokoll (Phase 3)
**Story:** MeatCorp's cloud infrastructure — a digital hell where corrupted data takes physical form. The final frontier of the cycle.

---

#### Chapter 8 — Weapons & Projectiles

##### Toaster Arm
**Script:** `scripts/weapons/toaster_arm_weapon.gd` | **Data:** `resources/weapons/toaster_arm_data.tres`
**Stats:** Damage 4 | Fire Rate 3.0 | Projectile Speed 500 | Range 400
**Type:** Ranged auto-fire. Klaus's starter. Fires toast-shaped projectiles.

##### Büro-Tacker
**Script:** `scripts/weapons/buro_tacker_weapon.gd` | **Data:** `resources/weapons/buro_tacker_data.tres`
**Stats:** Damage 5 | Fire Rate 1.5 | Projectile Speed 520 | Range 350
**Type:** Ranged. Rapid staple fire.

##### Staplerpistole
**Data:** `resources/weapons/staplerpistole_data.tres`
**Stats:** Damage 4 | Fire Rate 5.0 | Projectile Speed 580 | Range 300
**Status:** Bleed (100% chance). Extreme fire rate, low per-hit damage. DoT stacking weapon.

##### Der Locher
**Script:** `scripts/weapons/der_locher_weapon.gd` | **Data:** `resources/weapons/locher_data.tres`
**Stats:** Damage 22 | Fire Rate 1.3 | Range 50 | Armor Pierce 5
**Type:** Melee. Sabine's starter. High damage per hit, short range.

##### Locher-Shotgun
**Data:** `resources/weapons/locher_shotgun_data.tres`
**Stats:** Damage 18 | Fire Rate 0.85 | Projectile Speed 450 | Range 200 | Pierce 3
**Type:** Ranged burst. Shotgun spread of hole-punched paper.

##### Kettensägen-Regenschirm
**Script:** `scripts/weapons/kettensaege_weapon.gd` | **Data:** `resources/weapons/kettensaege_data.tres`
**Stats:** Damage 18 | Fire Rate 1.8 | Range 65
**Type:** Melee. Fast swing, moderate range.

##### Improvisiertes Taschenmesser
**Script:** `scripts/weapons/taschenmesser_weapon.gd` | **Data:** `resources/weapons/taschenmesser_data.tres`
**Stats:** Damage 18 | Fire Rate 2.2 | Range 50
**Type:** Melee. Fastest melee weapon, very short range.

##### Der Wischmopp
**Data:** `resources/weapons/wischmopp_data.tres`
**Stats:** Damage 12 | Fire Rate 1.8 | Range 90
**Type:** Melee. Jürgen's starter. Wide sweep area.

##### Aktenkoffer des Schmerzes
**Data:** `resources/weapons/aktenkoffer_data.tres`
**Stats:** Damage 15 | Fire Rate 2.0 | Range 50
**Type:** Melee. Slams briefcase into enemies.

##### Kabel-Peitsche
**Data:** `resources/weapons/kabel_peitsche_data.tres`
**Stats:** Damage 12 | Fire Rate 2.5 | Projectile Speed 900 | Range 140
**Type:** Ranged/melee hybrid. Fast projectile with short range creates a whip effect.

##### Papier-Shuriken Set
**Script:** `scripts/weapons/papier_shuriken_weapon.gd` | **Data:** `resources/weapons/papier_shuriken_data.tres`
**Stats:** Damage 22 | Fire Rate 1.1 | Projectile Speed 360 | Range 250
**Type:** Ranged burst. Status: Slowed (30% chance).

##### Biohazard Spitter
**Data:** `resources/weapons/biohazard_spitter_data.tres`
**Stats:** Damage 5 | Fire Rate 1.4 | Projectile Speed 280 | Range 260
**Type:** Ranged. Status: Toxic Biohazard (65% chance, 4 DPS for 3s). Dr. Fleisch's starter.

##### Ping
**Data:** `resources/weapons/ping_data.tres`
**Stats:** Damage 4 | Fire Rate 4.0 | Projectile Speed 600 | Range 400
**Type:** Ranged. Status: Marked (100% chance, 5s). Null's starter. Low damage but marks all targets for bonus damage.

##### Redacted File
**Data:** `resources/weapons/redacted_file_data.tres`
**Stats:** Damage 14 | Fire Rate 1.8 | Projectile Speed 500 | Range 280
**Type:** Ranged. Status: Silenced (100% chance, 3s). Carmen's starter.

##### GAS-9 Gehaltsflinte
**Data:** `resources/weapons/gas9_data.tres`
**Stats:** Damage 15 | Fire Rate 0.7 | Projectile Speed 420 | Range 180
**Type:** Ranged. Status: Weakened (35% chance, +35% incoming damage for 4s).

##### Retro-Pager (Pager-Bombe)
**Script:** `scripts/weapons/pager_bombe_weapon.gd` | **Data:** `resources/weapons/pager_bombe_data.tres`
**Stats:** Damage 22 | Fire Rate 0.5 | Projectile Speed 180 | Range 300
**Type:** Ranged burst. Creates slow zones on impact.

##### USB-Stick Granate
**Script:** `scripts/weapons/usb_granate_weapon.gd` | **Data:** `resources/weapons/usb_granate_data.tres`
**Stats:** Damage 18 | Fire Rate 0.4 | Projectile Speed 220 | Range 260
**Type:** Ranged. Explosive grenade.

##### Die Mikrowelle
**Data:** `resources/weapons/mikrowelle_data.tres`
**Stats:** Damage 12 | Fire Rate 0.18 | Range 300
**Type:** AOE. Unit-404's starter. Slow rotation, continuous damage area.

##### Die Dauer-Präsentation
**Data:** `resources/weapons/dauer_praesentation_data.tres`
**Stats:** Damage 10 | Fire Rate 1.0 | Range 120
**Type:** AOE. Persistent damage zone around the player.

##### Kaffeekanne-Flammenwerfer
**Script:** `scripts/weapons/kaffeekanne_flammenwerfer_weapon.gd` | **Data:** `resources/weapons/kaffeekanne_data.tres`
**Stats:** Damage 8 | Fire Rate 1.5 | Range 120
**Type:** AOE. Cone-shaped flame spray.

##### CO2-Feuerlöscher
**Script:** `scripts/weapons/co2_feuerloescher_weapon.gd` | **Data:** `resources/weapons/co2_feuerloescher_data.tres`
**Stats:** Damage 10 | Fire Rate 0.7 | Range 180
**Type:** AOE. Extinguisher blast.

##### Compliance-Megaphon
**Data:** `resources/weapons/megaphon_data.tres`
**Stats:** Damage 6 | Fire Rate 0.8 | Range 250
**Type:** AOE. Sonic cone.

##### Staubsauger
**Data:** `resources/weapons/staubsauger_data.tres`
**Stats:** Damage 6 | Fire Rate 4.5 | Projectile Speed 400 | Range 320
**Type:** Ranged. Roxy's starter. High fire rate, low damage.

##### Schwebende Tabellenkalkulation (Spreadsheet)
**Data:** `resources/weapons/spreadsheet_data.tres`
**Stats:** Damage 12 | Fire Rate 0.2 | Range 200
**Type:** Utility. Kosta's starter. Orbiting spreadsheet.

##### Meeting-Protokoll
**Data:** `resources/weapons/meeting_protokoll_data.tres`
**Stats:** Damage 6 | Fire Rate 0.25 | Range 250
**Type:** Utility. Ingrid's starter. Summon-based weapon.

##### Schlüsselband des Ruins
**Data:** `resources/weapons/schluesselband_data.tres`
**Stats:** Damage 10 | Fire Rate 0 | Range 0
**Type:** Utility. Passive/orbiting weapon.

##### PowerPoint-Fernbedienung
**Data:** `resources/weapons/powerpoint_data.tres`
**Stats:** Damage 8 | Fire Rate 0.9 | Projectile Speed 480 | Range 300
**Type:** Ranged. Fires presentation slides as projectiles.

---

#### Chapter 9 — Upgrade System

##### Upgrade Structure

Upgrades are defined inline in `upgrade_manager.gd` via `_create_upgrade()` calls. Each upgrade has: `id`, `name`, `description`, `rarity` (COMMON through LEGENDARY, plus CURSED and UNIQUE), `tags` (CHROME/NERVE/GLITCH/FLESH/VOLT), `max_stacks`, and stat bonuses (`bonus_*` fields). Some upgrades have associated effect scripts in `scripts/upgrades/effects/`.

##### How UpgradeManager Selects Upgrades

1. Player levels up → `UpgradeManager` rolls 3 upgrades (4 if GLITCH synergy active)
2. Weighted random selection based on rarity weights, influenced by player's `luck` stat
3. Base rarity weights: COMMON `max(0.1, 4.0 - luck*0.05)`, UNCOMMON `2.0 + luck*0.01`, RARE `1.0 + luck*0.03`, EPIC `max(0.5, 0.5 + luck*0.03)`, LEGENDARY `max(0.25, 0.25 + luck*0.04)`, CURSED `0.25`, UNIQUE `0` (never in random pool)
4. **Pity system:** After 3+ consecutive COMMON picks, COMMON weight decreases (×0.75/0.5/0.25 at streaks 3/4/5) while RARE+ weights increase (×1.5/2.0/3.0)
5. Upgrades that are maxed out (at `max_stacks`) are excluded from rolls

##### Synergy System

**Tags:** CHROME, NERVE, GLITCH, FLESH, VOLT

**Single-tag bonus at 3 stacks:**
- CHROME: +10 flat armor
- NERVE: ×1.15 move speed
- GLITCH: +1 extra upgrade choice per level-up

**Dual-tag bonus (3+ of each in a pair):** Queues a character-specific unique upgrade:
- CHROME + FLESH → `cyber_organik`
- NERVE + CHROME → `neural_interface`
- GLITCH + FLESH → `viral_code`
- CHROME + NERVE → `precision_engineering`
- GLITCH + VOLT → `system_malfunction`

##### Full Upgrade List

###### Stat Upgrades (COMMON–LEGENDARY)

| ID | Name | Effect | Rarity | Tags |
|----|------|--------|--------|------|
| koffein_basis | Koffein Basis | +5% speed | COMMON | NERVE |
| bio_expansion_s/m/l | Bio-Expansion S/M/L | +5/10/20 max HP | COMMON/UNCOMMON/RARE | FLESH |
| subdermal_patch | Subdermal-Patch | +40% armor | UNCOMMON | CHROME |
| praezisions_chip | Präzisions-Chip | +10% crit chance | UNCOMMON | CHROME |
| todesstoss_modul | Todesstoss-Modul | +25% crit damage | RARE | CHROME |
| xp_booster | XP-Booster | +25% XP gain | COMMON | — |
| magnet_spule_s/m/l | Magnet-Spule S/M/L | +5/10/20% magnet radius | COMMON/UNCOMMON/RARE | — |
| glueck_chip_s/m/l | Glücks-Chip S/M/L | +5/10/15 luck | COMMON/UNCOMMON/RARE | — |
| attackspeed_s/m/l | Angriffsgeschwindigkeit S/M/L | +10/20/35% attack speed | COMMON/UNCOMMON/RARE | NERVE |
| aoe_expander_s/m/l | AOE-Expander S/M/L | +10/15/20% AOE size | COMMON/UNCOMMON/RARE | — |

###### Effect Upgrades (with scripts)

| ID | Name | Effect | Rarity |
|----|------|--------|--------|
| discount_panzerung | Discount-Panzerung | +50% armor, but 5% chance on hit: lose 25 armor for 3s | UNCOMMON |
| glass_cannon_chip | Glass Cannon Chip | +100% damage, −50% max HP | CURSED |
| rage_compiler | Rage-Compiler | +3% damage per kill (max +30%), resets per room | RARE |
| spam_filter | Spam-Filter | 20% dodge vs projectiles | UNCOMMON |
| koffein_implantat | Koffein-Implantat | +10% speed + accuracy malus | UNCOMMON |
| on_kill_heal | Bio-Extraktor | Heal on kill | RARE |
| multishot | Multishot-Implantat | +1 projectile, ±12° spread | EPIC |
| pierce | Panzerbrechend | +1 pierce | RARE |
| split | Splittergeschoss | Split on hit | RARE |
| projectile_size | Massekaliber | +25% projectile size/hitbox | UNCOMMON |
| biohazard_spitter | Biohazard Sucker | Heal from walking over corpses | RARE |
| stack_overflow | Stack Overflow | 10 kills in room → 50 AOE damage to visible enemies | EPIC |
| glitch_404 | 404 Not Found | Every 4th hit: 50% chance of +300% bonus damage | LEGENDARY |
| yolo_protocol | YOLO Protocol | First hit per enemy: ×2 damage, but blocks healing | CURSED |

###### Unique Upgrades (13 total, max_stacks=1, never in random pool)

| ID | Name | Effect | Source |
|----|------|--------|--------|
| unique_kaffeefass_exzess | Kaffeefass-Exzess | Revive on lethal hit → AoE 80px, 40 damage | Character unique (Klaus) |
| unique_schwarzmarkt_garantie | Schwarzmarkt-Garantie | Removes implant malus penalties | Character unique |
| unique_akte_x7 | Akte X-7 | 50% kill chance: spawn Redacted File pickup | Character unique (Carmen) |
| unique_rootkit | Rootkit | 50% of marked enemy's received damage splashes 120px | Character unique (Null) |
| unique_unpaid_overtime | Unpaid Overtime | +10% move speed every 10s (max 10 stacks), resets on room clear | Character unique |
| unique_cyber_organik | Cyber-Organik | +1 armor every 10s; excess healing → 50% as temp armor | Dual-tag: CHROME+FLESH |
| unique_neural_interface | Neural-Interface | Dash chains lightning (damage = move_speed, 4 targets, 150px) | Dual-tag: NERVE+CHROME |
| unique_viral_code | Viral-Code | 30% on status-kill: spread status to nearest enemy 180px | Dual-tag: GLITCH+FLESH |
| unique_precision_engineering | Precision-Engineering | +0.5 crit multiplier | Dual-tag: CHROME+NERVE |
| unique_system_malfunction | System-Malfunction | Kill overclocked enemy: explosion (50% of enemy's max HP, 100px) | Dual-tag: GLITCH+VOLT |
| unique_golden_parachute | Golden Parachute | Keep scrap on death (converts to NCPF) | General |
| unique_hostile_takeover | Hostile Takeover | +15% enemy HP globally; boss kill: +2 scrap + next level-up guarantees LEGENDARY | General |
| unique_nda_breach | NDA Breach | Reveals full minimap | General |

##### Upgrade UI

On level-up, `GameManager.state = UPGRADE_SELECTION`. `UpgradeSelectionController` displays 3 cards (4 with GLITCH synergy) in a horizontal row. Each card shows: name, description, rarity border glow (rarity-to-color mapping from `UITheme`), synergy tag icons. Player clicks a card → `UpgradeManager.apply_upgrade()` → stats updated → gameplay resumes.

---

#### Chapter 10 — Tiles & Visual Assets

##### Tileset Inventory by Biome

| Biome | Tileset Directory | File Count | Key Files |
|-------|-------------------|------------|-----------|
| Office | `assets/tiles/Office/` | 35 | Office floor, desk, cubicle wall tiles |
| Server Room | `assets/tiles/Server_Room/` | 22 | Rack tiles, cable floor, LED panels |
| CEO Penthouse | `assets/tiles/Penthouse/` + `CEO/` | 30 | Marble, gold trim, executive furniture |
| Kantine | `assets/tiles/Kantine/` | 18 | Steel counter, kitchen floor, food station |
| FleshTek | `assets/tiles/FleshTek/` + `fleshtek_outpost/` | 24 | Bio-organic, lab equipment, flesh-tech hybrid |
| Recycling | `assets/tiles/recycling/` | 26 | Scrap metal, rust, industrial waste |
| Gym | `assets/tiles/gym/` | 4 | `Gym_Tileset*.png` |
| Cloud | `assets/tiles/cloud/` | 2 | Digital void patterns |
| Parking Lot | `assets/tiles/Parking_Lot/` | 32 | Asphalt, parking lines |
| Tech | `assets/tiles/Tech/` | 18 | Generic tech surfaces |
| Beach | `assets/tiles/Beach/` | 16 | *(future/unused)* |

##### Sliced Assets

Pre-sliced spritesheets in `assets/sliced_assets/` organized by biome (566 files total). Each biome subfolder contains `sliced/` (individual enemy/NPC sprites), `objects/` (decoration objects), and `tiles/` (floor/wall tiles). Slicing format: 342×342px per cell from 1026×1026 3×3 grid sheets.

| Subfolder | Files | Contents |
|-----------|-------|----------|
| buero/ | 20 | Office enemies, objects |
| serverroom/ | 44 | Server biome sprites |
| CEO-Floor/ | 54 | CEO penthouse sprites |
| Kantine/ | 66 | Kitchen enemies, food objects |
| fleshtek/ | 38 | Lab enemies, bio-objects |
| recycling/ | 52 | Scrap enemies, recycling objects |
| gym/ | 114 | Gym enemies, equipment |
| cloud/ | 28 | Data entities, digital objects |
| output/ | 74 | Processed/misc output |
| rusted/rotted/clean | 64 | Variant tilesets (decay states) |

##### Spritesheet Standards

- **Player characters:** Varying formats (Klaus 5×4, Roxy 6×6, Sabine 4×4, etc.). Scale 0.08 for Klaus V2 (386×622px frames).
- **Enemies:** `EnemySprite` uses 6×7 grid (directional animation). `EnemySpriteStatic` for non-animated enemies.
- **Animation rows:** South/East/North for directional movement, with flip for West.
- **Frame naming:** `*_grid_XX.png` pattern for sliced assets.
- **Boss sheets:** Larger format, e.g., CEO-Mech 3840×3840. Firewall has non-standard 6×7 layout.

##### Boss Asset Status

| Biome | Boss | Asset File | Status |
|-------|------|-----------|--------|
| 1 Büro | Printer Jam | `bosses/1_buero/PrinterJam_Boss1.png` | Present |
| 1 Büro | Abteilungsleiter | `bosses/1_buero/Department_Head_Boss2.png` | Present |
| 1 Büro | CEO-Mech | `bosses/1_buero/CEO_Mech_Boss3.png` | Present |
| 2 Server | Mainframe | `bosses/2_server_catacombs/Mainframe_Boss1.png` | Present |
| 3 CEO | Merger-Megalith | `bosses/3_CEO_penthouse/Merger_Megalith_Boss1.png` | Present |
| 3 CEO | Board Member Construct | `bosses/3_CEO_penthouse/Board_Member_Construct_Boss2.png` | Present |
| 3 CEO | Reorg-Committee | `bosses/3_CEO_penthouse/Reorg_Committee_Boss3.png` | Present |
| 4 Recycling | Fleischwolf-KI | `bosses/4_recycling/fleischwolf_ki_Boss1.png` | Present |
| 4 Recycling | Schrottgolem | `bosses/4_recycling/schrottgolem_Boss2.png` | Present |
| 4 Recycling | Aktenvernichter | `bosses/4_recycling/aktenvernichter_Boss3.png` | Present |
| 5 Kantine | Chefkoch | `bosses/5_kantine/Chefkoch_Boss1.png` | Present |
| 6 FleshTek | Betriebsrat | `bosses/6_fleshtek_lab/der_betriebsrat__Boss1.png` | Present |
| 6 FleshTek | CWO | `bosses/6_fleshtek_lab/CWO_Boss2.png` | Present |
| 6 FleshTek | Agile Transformation | `bosses/6_fleshtek_lab/agile_transformation_Boss3.png` | Present |
| 7 FleshTek Outpost | R&D Prototyp | `bosses/7_fleshtek_outpost/rnd_prototyp_Boss1.png` | Present |
| 7 FleshTek Outpost | Chef-Biologin | `bosses/7_fleshtek_outpost/chief_biologist_Boss2.png` | Present |
| 7 FleshTek Outpost | Inkubator | `bosses/7_fleshtek_outpost/incubator_Boss3.png` | Present |
| 8 Gym | Fitnessinstruktor | `bosses/8_gym/fitness_instructor_Boss1.png` | Present |
| 8 Gym | Spinning-Klasse | `bosses/8_gym/spinning_class_Boss2.png` | Present |
| 8 Gym | Gewichtheber | `bosses/8_gym/weight_lifter_Boss3a.png` | Present |

---

#### Chapter 11 — Story, Lore & World

##### World Premise

**Neo-Regensburg, 2089.** MeatCorp is the dominant mega-corporation, having absorbed all competition through hostile takeovers and forced mergers. Every citizen is an employee — augmented, monitored, and expendable. The corporate campus is a self-contained world: office floors, server rooms, executive penthouses, industrial kitchens, research labs, recycling plants, gyms, and cloud data centers. There is no "outside." The cycle of work, death, and re-augmentation continues endlessly.

##### The "Run" as Narrative

Each run represents an employee's attempt to climb the corporate ladder by force — fighting through increasingly powerful departments until they reach the CEO. Death is not permanent: MeatCorp recycles its workers, resetting them with partial memory. The meta-progression (MeatCoins, NCPF) represents corporate loyalty points accumulated across cycles. The satire lies in the absurdity: your "benefits package" is combat upgrades, your "performance review" is a boss fight, and "career advancement" means literally fighting to the top floor.

##### Key Factions

- **MeatCorp** — The mega-corporation. Its lower floors are mundane offices; upper floors are gilded excess. The CEO pilots a combat mech.
- **FleshTek** — MeatCorp's R&D division. Specializes in organic-cybernetic augmentation. The Betriebsrat (workers' council) here has been grotesquely augmented.
- **Die Papierlosen** (Recycling) — Former employees discarded by the system. Live in the recycling sub-levels, building weapons from scrap.
- **Der Datenstrom** (Cloud) — MeatCorp's corrupted cloud infrastructure. Data entities have gained sentience and hostility.

##### Biome Narrative Progression

1. **Office** — The mundane starting point. Cubicle workers, spam bots, and printer jams. Your first taste of corporate violence.
2. **Server Room** — Below the offices. MeatCorp's digital nervous system, crawling with data parasites and rogue AI.
3. **CEO Penthouse** — The top floor. Gold-plated excess, corporate bodyguards, and the CEO-Mech.
4. **Kantine** — MeatCorp's cafeteria. The Chefkoch rules with an iron ladle. The food fights back.
5. **FleshTek Lab** — Where human augmentation goes wrong. The Betriebsrat has fused into something inhuman.
6. **Recycling** — The bottom of MeatCorp. Scrap golems and document shredders guard the forgotten.
7. **Gym** — Mandatory corporate wellness. KPI Monsters evolve quarterly. The Fitnessinstruktor is relentless.
8. **Cloud** — The digital afterlife. Die Korruption and Das Void-Protokoll guard the deepest layer of MeatCorp's data.

##### Character Stories

Each of the 10 playable characters represents a different archetype within the corporate dystopia:
- **Klaus** — The everyman bureaucrat who filed one form too many
- **Roxy** — The DIY punk who augments herself outside official channels
- **Sabine** — The regulatory officer whose compliance aura is literal
- **Unit-404** — A broken combat bot that was supposed to serve coffee
- **Dr. Fleisch** — A surgeon who took self-modification too far
- **Carmen** — MeatCorp's own intelligence agent gone rogue
- **Kosta** — The eternal intern who thrives on luck and caffeine
- **Ingrid** — The middle manager who never lifts a finger (her drones do it)
- **Jürgen** — The building manager who knows every secret passage
- **Null** — A data ghost, a glitch in the system that shouldn't exist

##### Endings (from GDD)

Two planned endings:
1. **Kündige den Vertrag** — Reject the system. Break free from the cycle.
2. **Übernimm den Cycle** — Become the new boss. The cycle continues with you at the top.
After either ending: NG+ with ghost-data encounters from previous runs.

> **Doc vs. Code discrepancy:** NG+ and ending mechanics are documented in GDDs but not yet implemented in code.

---

#### Chapter 12 — Game Design Document Summary

##### Source Documents

The project contains multiple GDD iterations:
- **MASTER_GDD.md** (v1.0, 2026-03-20) — Authoritative consolidated document
- **MMC GDD_v4.md** (arena-focused update) — Introduced WaveArenaMain flow
- **GDDv3.md** (v3.0) — Earlier version, some different naming
- **game_design_document_v2.0.md** (v2.3, 2026-03-15) — Full 24-chapter version

##### Core Design Goals (from MASTER_GDD)

> "Corporate Absurdity as the lens through which every mechanic is filtered. The mundane horrors of office life become literal gameplay."

> "One-More-Run addiction through meaningful progression and varied builds. No two runs should feel the same."

> "Tight Combat — 60 FPS, responsive input, juicy VFX. Every hit should feel impactful."

##### Target Player Experience

A 25–35 minute run where the player starts weak and grows into an unstoppable force through smart upgrade choices. The corporate satire provides constant humor and surprise. Meta-progression ensures even failed runs contribute to permanent power growth.

##### Planned vs. Implemented Features

| Feature | Design Status | Code Status |
|---------|--------------|-------------|
| 10 playable characters | Designed with full stats | All 10 implemented with scenes, resources, passives |
| 27 weapons | Designed with stats | All 27 implemented |
| 8 biomes | Designed | All 8 have arena scenes and enemy rosters |
| Wave-based combat | Designed | Implemented via WaveArenaMain |
| Upgrade system with synergies | Designed | Implemented with 50+ upgrades |
| Meta-progression (MeatCoins, NCPF) | Designed | MetaProgression autoload exists |
| Steam integration | Planned | SteamManager exists with known issues |
| NG+ / Endings | Designed in GDD | Not implemented |
| Event rooms | Designed | event_room.tscn exists with quiz system |
| Kiosk NPC shop | Designed | kiosk_npc.gd implemented (Granate 8, Schild 12, Koffein 5, Pille 15 scrap) |
| Colorblind mode | Planned | Implemented in SettingsManager (3 modes) |
| Campaign mode (linear biome sequence) | Designed | campaign_data.json + dungeon_generator exists |
| Endless mode | Designed | InfiniteArenaFloor + scaling logic exists |

##### Balance Philosophy

- **Damage formula:** `max(1, damage - effective_armor) * incoming_multiplier`
- **Crit cap:** 75% chance, 4.0× multiplier
- **I-frames:** 0.5s after hit, 0.3s during dash, 2.0s after revive
- **Scrap per enemy:** 1–3 base × difficulty multiplier
- **Biome HP multipliers:** [1.0, 1.6, 2.4, 3.5, 3.5, 4.0, 4.5]
- **Biome damage bonus (additive):** [+0, +2, +3, +4, +5, +6, +7, +8, +9] per arena index — added to each enemy's `damage_on_contact` base before the difficulty multiplier is applied
- **Room scaling:** +8% per room index

##### Notable Design Changes

| Topic | Old (GDD v3) | Current (MASTER/Code) |
|-------|-------------|----------------------|
| Setting | Neo-Düsseldorf | Neo-Regensburg |
| CEO-Mech phases | 3 phases | 3 phases in code (4 in GDD v4) |
| Null passive | +20% on marked | Datenexfiltration (broader) |
| Ground Smoke VFX | Planned | Stub only in code |
| Room-to-room progression | 10 rooms per biome | Wave-based arena (WaveArenaMain) |

---

#### Chapter 13 — Debug Menu & Developer Tools

##### Debug Access

Debug features are embedded in `RunManager` and arena controllers rather than a separate debug menu. Key debug infrastructure:

##### Debug Features in Code

| Feature | Location | How to Trigger |
|---------|----------|---------------|
| Biome jump | `RunManager.apply_debug_overrides()` | Set `debug_arena_index` before run start |
| God mode | `HealthComponent.invincible = true` | Set via code or debug flag |
| Spawn specific enemy | Arena controllers' spawn methods | Direct scene instantiation |
| Force upgrade | `UpgradeManager.apply_upgrade(id)` | Call directly |
| Skip to boss | Arena controllers | Modify wave timer |
| HP/Damage multiplier override | `RunManager.enemy_hp_multiplier` / `enemy_damage_multiplier` | Set before run |
| Endless mode test | Start via main menu "Endless" button | Available in UI |
| XP level override | `XPManager` | Modify `current_level` / `xp_to_next_level` |
| Scrap override | `RunManager.scrap` | Direct assignment |

##### Developer Shortcuts

- **Pause/Unpause:** Esc key (`pause` input action)
- **Print debug output:** Various `print()` calls throughout codebase (noted as cleanup target in audits)
- **Test agent addon:** `addons/gdscript_test_agent/` — GDScript test automation plugin (enabled in `project.godot`)

##### Gore Mode Settings

`SettingsManager.get_gore_mode()` returns:
- **0** = Splatter (default) — full gore VFX
- **1** = Classic Explosion — less graphic
- **2** = Off — no death VFX

---

#### Chapter 14 — Known Issues & Current State

##### Based on Code Analysis and Nightly Reviews (through 2026-04-09)

###### Critical Issues

1. **Run lifecycle edge cases** — `WaveArenaMain` does not always call `start_run()` on non-transition entry; `end_run()` fires at inter-arena checkpoints causing telemetry/meta inflation; retry paths sometimes desync `arena_index`
2. **XP save/restore gaps** — `arena_bootstrap` drops level-1 partial XP; boss wave completions omit XP snapshot; `restore_upgrades` missing pity/counter state
3. **Steam leaderboard callbacks** — `CONNECT_ONE_SHOT` drops later board responses; `find_or_create` may miss synchronous cached emit; pending-name FIFO assumption
4. **SettingsManager fullscreen** — Fifth resolution option (Vollbild) unreachable due to index clamping vs UI option count
5. **`project.godot` corruption** — Audio bus lines found inside `[rendering]` section

###### Gameplay Issues

6. **Damage number ×100 display bug** — DamageNumber component had scaling issue (partially fixed per improvements_report)
7. **USB-Granate double explode** — Guard added in April 2026 improvements
8. **Empty enemy pool crash** — `main.gd` and other arenas can crash on modulo with empty type array
9. **CEO-Mech `Engine.time_scale` freeze** — If boss freed during time_scale modification, game can permanently slow
10. **EnemyQueryCache.invalidate() never called** — After mass clear, cache becomes stale

###### Technical Debt

11. **Large monolithic files** — options_menu, meta_progression, HUD, character_select, upgrade_manager, main.gd, event_room all flagged for splitting
12. **Duplicate HUD construction** — Code-built UI in multiple controllers
13. **Decoration scans** — `weapon_base.gd` and floor scripts perform per-frame group scans
14. **Tween stacking** — Several scripts create tweens without `.kill()` on previous
15. **`print()` debug output** — Numerous debug prints remain in production code

###### Content Gaps

16. **Cloud biome** — Only 3 regular enemies + 2 boss phases; thinnest enemy roster
17. **Recycling biome** — Only 5 enemy types total
18. **Ground Smoke VFX** — Stub scene, no particle implementation
19. **SFX gaps** — Multiple biomes missing sound effects per sprite_report
20. **Some boss sprites use placeholders** — e.g., Kantine boss previously used Spambot sprite

###### Improvements Applied (from improvements_report_2026-04-07)

- USB-Granate double-explode guard
- ft_debugger `died` signal connection
- RunManager null character guard
- DamageNumber ×100 fix
- SteamManager `set_process(false)` on init fail
- HUD caching on `main.gd` and `arena_main.gd`
- StatusEffect `_to_remove_cache` allocation fix
- Enemy sprite flip consolidated to `enemy_base`
- Endless wave label visibility fix
- First-run gamepad dismiss
- Biome preview image fix (FleshTek/Recycling)
- Global menu_select SFX

---

#### Chapter 15 — Status Effects

| Status | Type ID | Duration | Effect |
|--------|---------|----------|--------|
| Toxic | 0 | 5s | 3 DPS, tick 0.5s, max 1 stack |
| Burning | 1 | 3s | 5 DPS, tick 0.5s, max 1 stack |
| Frozen | 2 | 3s | +30% incoming damage, movement stop |
| Overclocked | 3 | 10s | +25% incoming damage |
| Corrupted | 4 | 4s | +15% incoming damage, max 3 stacks |
| Slowed | 5 | 4s | Reduced movement speed |
| Weakened | 6 | 4s | +35% incoming damage |
| Silenced | 7 | 3s | Disables special abilities |
| Marked | 8 | 5s | Bonus damage from all sources |
| Bleed | 9 | 4s | 2 DPS, tick 0.5s, max 5 stacks |
| Confused | 10 | 3s | Redirects targeting |
| Toxic (Biohazard variant) | 0 | 3s | 4 DPS, tick 0.5s |

---

#### Chapter 16 — Economy & Meta-Progression

##### In-Run Economy: Scrap

- **Source:** Enemy kills drop 1–3 scrap (before difficulty multiplier)
- **Spending:** Kiosk NPC items (Granate 8, Schild 12, Koffein 5, Überstunden-Pille 15), Hanna NPC (Reroll 10)
- **Persistence:** Scrap resets each run unless Golden Parachute unique is active

##### Meta-Currency: MeatCoins

- **Earned:** End-of-run reward based on performance (kills, rooms, bosses, time)
- **Spending:** Unlock Shop permanent upgrades across 5 tabs

##### Meta-Currency: NCPF (Corporate Benefits)

- **Source:** Special achievements, biome clears, Golden Parachute conversion
- **Categories:** Character unlocks (costs 500–800+ conditions), Weapon unlocks, Permanent tier upgrades, Artifacts (300–500 NCPF), MeatCorp Plus subscriptions (30–50 NCPF/run with cancellation penalties)

##### Character Unlock Conditions (from docs)

| Character | NCPF Cost | Condition |
|-----------|-----------|-----------|
| Klaus | 0 | Starter (always unlocked) |
| Roxy | 500 | Clear Biom 1 |
| Unit-404 | 800 | Beat any boss without taking damage |
| Dr. Fleisch | — | *(varies by doc version)* |
| Kosta | — | *(varies by doc version)* |
| Others | — | *(unlock conditions in MetaProgression code)* |

---

#### Chapter 17 — Passive Abilities

Each character has a unique passive implemented as a `PassiveEffectBase` subclass:

| Character | Passive ID | Script | Effect |
|-----------|-----------|--------|--------|
| Klaus | `beamten_mentalitaet` | `passive_beamten.gd` | Bureaucratic resilience |
| Roxy | `diy_implantate` | `passive_diy.gd` | Self-augmentation bonuses |
| Sabine | `regulatorisch` | `passive_regulatorisch.gd` | Regulatory compliance aura |
| Unit-404 | `404_error` | `passive_404.gd` | Glitch evasion |
| Dr. Fleisch | `organisch` | `passive_organisch.gd` | 1 HP/s regen, +5% DMG per hit taken (max 5 stacks, 5s), 1% max HP heal on kill |
| Carmen | `classified_intel` | `passive_classified.gd` | Stealth and intel |
| Kosta | `praktikanten_glueck` | `passive_praktikant.gd` | +15% luck, +25% XP mult (from CharacterData) |
| Ingrid | `delegation` | `passive_delegation.gd` | +4% damage per ally kill (max 6 stacks, 5s), 3 ally kills = 1 HP heal |
| Jürgen | `gebaeudemanagement` | `passive_gebaeudemanagement.gd` | Trap deployment |
| Null | `datenexfiltration` | `passive_datenexfiltration.gd` | Data theft from marked enemies |

The `CharacterController.PASSIVE_MAP` dictionary maps passive IDs to their script classes. Passives are instantiated during character setup via `setup_passive(controller)` and receive `process(delta)` calls each frame.

---

#### Chapter 18 — Audio

##### Music System

`MusicManager` autoload handles background music with crossfade. Music files are stored in `assets/music/` (56 files). Each biome can specify its track.

##### SFX System

`SFX` autoload provides a pooled `AudioStreamPlayer` system. `SfxConnector` autoload connects EventBus signals to appropriate sound effects. SFX files are in `assets/sfx/` (198 files).

**Death sound limiter:** Max 5 simultaneous death sounds in `death_sound_player` group. Volume: -3dB, pitch variation: 0.9–1.1.

##### Known Audio Gaps (from sprite_report)

Multiple biomes have missing or placeholder SFX for specific enemy types and boss encounters. The SFX directory contains a broad collection but mapping to all 150+ enemy types is incomplete.

---

#### Chapter 19 — Glossary

##### Game Mechanics Terms

| Term | Definition |
|------|-----------|
| **Run** | A single play session from character select to death or victory |
| **Arena** | A biome-specific combat zone where wave-based enemies spawn |
| **Wave** | A group of enemies spawned together; arenas consist of escalating waves |
| **Biome** | A themed floor/area of MeatCorp (Office, Server Room, etc.) |
| **Scrap** | In-run currency dropped by enemies, spent at NPCs |
| **MeatCoins** | Meta-currency earned per run, spent on permanent unlocks |
| **NCPF** | Neuro-Corporate Participation Fund — premium meta-currency for special unlocks |
| **Synergy Tag** | Category on upgrades (CHROME/NERVE/GLITCH/FLESH/VOLT) that unlock bonuses at thresholds |
| **Unique Upgrade** | Character-specific or dual-tag capstone upgrade (max 1 stack, not in random pool) |
| **I-Frames** | Invincibility frames after taking damage (0.5s), dashing (0.3s), or reviving (2.0s) |
| **PatSys** | Perspective/pattern system for isometric-style tile rendering (Y-compression 0.6, skew -0.2 rad) |
| **Endless Mode** | Post-campaign infinite survival with escalating difficulty |

##### GDScript Patterns

| Pattern | Usage in MMC |
|---------|-------------|
| **Autoload Singleton** | 17 autoloads for global state (EventBus, RunManager, etc.) |
| **Signal Bus** | EventBus centralizes all cross-system communication |
| **State Machine** | Player and enemy AI use `StateMachine` + `State` nodes |
| **Resource-based Data** | Characters, enemies, weapons, status effects defined as `.tres` resources |
| **Component Pattern** | HealthComponent, Hitbox, Hurtbox attached as child nodes |

##### Internal Naming Conventions

| Convention | Example |
|-----------|---------|
| Enemy biome prefix | `sr_` (Server Room), `ft_` (FleshTek), `gy_` (Gym), `pl_` (Papierlosen), `ds_` (Datenstrom), `kt_` (Kantine), `ceo_` (CEO) |
| Boss suffix | `*_boss.gd` / `*_boss.tscn` |
| Resource suffix | `*_data.tres` |
| Weapon script suffix | `*_weapon.gd` |
| Status effect resource | `*_data.tres` or `*_status.tres` |

##### Corporate Satire Terminology

| In-Game Term | Real-World Parallel |
|-------------|-------------------|
| **Beamten-Mentalität** | Civil servant mentality — doing the minimum to survive |
| **Betriebsrat** | Workers' council — here fused into a grotesque boss |
| **Tagesordnung** | Agenda — the Betriebsrat boss's phase rotation |
| **Kündigung** | Termination (both employment and existence) |
| **Leistungspaket** | Benefits package — MeatCorp Plus subscriptions |
| **Überstunden-Pille** | Overtime pill — temporary damage boost |
| **Formular 27B/6** | Reference to Brazil (1985) — bureaucratic quest item |
| **Nachforderung** | Tax audit — Betriebsprüfer's scrap drain attack |

---

*MMC_Full_Overview.md written — approximately 12,000 words, 19 chapters, 148+ enemies documented, 10 characters, 27 weapons, 50+ upgrades, 8 biomes, 12 status effects.*

### MMC NotebookLM Briefing

<details><summary>Sources</summary>

- `meat-machine-cycle/MMC_NotebookLM_Briefing.md`

</details>

﻿# MMC NotebookLM Briefing

#### Purpose
This file is the compact companion to `MMC_Full_Overview.md`. It is optimized for fast ingestion, quick retrieval, and high-signal orientation inside NotebookLM. It does not replace the full overview. It acts as the short canonical briefing for the current state of the `meat-machine-cycle` project as it exists in the live worktree on 2026-03-31.

#### Project Identity
**Game title:** Meat-Machine-Cycle  
**Genre:** top-down Vampire Survivors-style roguelite  
**Engine / language:** Godot 4.x, GDScript  
**Main scene:** `scenes/ui/title_screen.tscn` from `project.godot:13-14`  
**Tagline:** "Upgrade. Die. Repeat. Mostly die." from `docs/MASTER_GDD.md:28-30`

MMC is a satirical cyberpunk action game about surviving the corporate machine by turning office objects, departments, and management rituals into combat systems. The tone is dystopian, absurd, neon-lit, and intentionally hostile to corporate normality. The game loop mixes bullet-heaven escalation, in-run build crafting, persistent meta-progression, and character-driven loadout identity.

#### Canon Design Pillars
The clearest design pillars currently visible across docs and code are:

- Corporate absurdity: every enemy, biome, weapon, and reward loop should feel like corrupted office logic.
- Meaningful choices: runs are shaped by upgrades, starter weapons, passives, unlocks, and biome routing.
- Tight combat feel: damage, dodging, aiming, screen effects, HUD feedback, and boss pacing matter.
- One-more-run compulsion: short runs, immediate rewards, unlocks, and escalating waves encourage repetition.
- Build diversity: `FLESH`, `CHROME`, `NERVE`, `VOLT`, and `GLITCH` create synergy language for upgrades.

These pillars are stated most directly in `docs/MASTER_GDD.md:46-53` and reinforced by the arena update in `docs/MMC GDD_v4.md:14-18`.

#### Current Project State
The source tree shows a real, playable game with substantial breadth:

- title screen, main menu, character select, biome select, HUD, pause, death, victory, options, unlock shop, credits
- 10 playable character resources
- 27 weapon resources
- 9 arena scene entries in `RunManager.ARENA_SEQUENCE`
- large enemy/resource surface, including multiple later-biome and boss concepts
- meta-progression, shop economy, settings persistence, Steam hooks, telemetry hooks, and debug overrides

The project is not content-complete or fully polished. The strongest signs of incompleteness are:

- multiple enemy resources with `scene = null`
- design drift between old campaign flow and newer arena flow
- audit-listed bugs and UX debt in `improvements_2026-03-30_1.md` and `improvements_2026-03-31_1.md`
- several production scripts still containing `print()`, `printerr()`, or `push_warning()` diagnostics

#### Architecture Snapshot
The project is organized around four layers:

1. Data layer  
`resources/characters/`, `resources/enemies/`, `resources/weapons/`, `resources/statuses/` define the tunable gameplay data.

2. Scene layer  
`scenes/characters/`, `scenes/enemies/`, `scenes/weapons/`, `scenes/arenas/`, `scenes/ui/` define reusable Godot scene compositions.

3. Runtime logic layer  
`scripts/core/`, `scripts/characters/`, `scripts/enemies/`, `scripts/weapons/`, `scripts/upgrades/`, `scripts/ui/`, `scripts/rooms/`, `scripts/components/` hold behavior.

4. Global systems layer  
Autoloads in `project.godot:18-36` provide the shared runtime spine.

#### Key Autoloads
The most important global systems are:

- `EventBus`: signal hub for gameplay/UI communication
- `RunManager`: current run state, arena sequencing, carry-over state, debug overrides
- `MetaProgression`: persistent unlocks, MeatCoins, records, long-term player stats
- `SettingsManager`: persistent config in `user://settings.cfg`
- `GameManager`: current mode selection such as campaign, arena, endless
- `MusicManager`, `SFX`, `SfxConnector`: audio control
- `OptionsMenu`: global settings overlay
- `Achievements`, `SteamManager`, `Telemetry`: platform and tracking layer
- `EnemyQueryCache`: enemy lookup helper for combat systems

#### Core Runtime Systems
##### RunManager
`scripts/core/run_manager.gd` is the session ledger. It tracks arena index, room index, kills, bosses killed, scrap, XP values, endless-wave count, player carry-over HP fraction, selected character, and selected biome scene. It also stores debug overrides and controls arena advancement.

The most important constant is `ARENA_SEQUENCE` in `scripts/core/run_manager.gd:8-18`, which currently lists:

- `scenes/arenas/main.tscn`
- `scenes/arenas/main_server_room.tscn`
- `scenes/arenas/main_ceo_arena.tscn`
- `scenes/arenas/main_kantine.tscn`
- `scenes/arenas/main_fleshtek.tscn`
- `scenes/arenas/main_recycling.tscn`
- `scenes/arenas/main_server_biome.tscn`
- `scenes/arenas/main_gym.tscn`
- `scenes/arenas/main_cloud.tscn`

##### CharacterData
`scripts/core/character_data.gd:7-42` defines the exported character schema:

- identity fields
- combat stats
- art paths
- unlock requirement
- passive ability ID
- starting weapon ID
- preferred upgrade tags
- passive tuning multipliers

This is the main reason the playable cast is data-driven rather than controller-specific.

##### UpgradeManager
`scripts/upgrades/upgrade_manager.gd` defines the in-run upgrade ecosystem in code. It manages:

- standard upgrade pool
- unique upgrade pool
- rarity weighting
- preferred-tag bias
- pity logic
- stacking
- tag counts
- synergy and dual-tag checks
- restoration after scene transitions

The upgrade system is one of the strongest and most mature systems in the project.

##### Combat Plumbing
The basic hit pipeline is:

`character_controller.gd` or enemy attack logic -> `WeaponBase` / projectile -> `Hurtbox` -> damage calculation -> `HealthComponent` -> death / reward / UI updates

Relevant files:

- `scripts/components/health_component.gd`
- `scripts/components/hurtbox.gd`
- `scripts/weapons/weapon_base.gd`
- `scripts/weapons/projectile.gd`
- `scripts/enemies/enemy_base.gd`
- `scripts/characters/character_controller.gd`

#### Flow Model
There are currently two overlapping gameplay flow models.

##### 1. Campaign / room-flow path
This path is driven by `scripts/main.gd` and `scripts/rooms/dungeon_generator.gd`. It uses room types such as:

- combat
- elite
- shop
- event
- rest
- boss
- secret

This path still exists in live code and matters for understanding architecture drift.

##### 2. Arena / wave-flow path
This path is driven by `scripts/rooms/wave_arena_main.gd` and `scripts/arena_main.gd`. It is closer to the updated design direction described in `docs/MMC GDD_v4.md`.

Arena flow means:

- timer-driven spawning
- timed upgrade offers
- boss thresholds
- arena completion or endless continuation
- more direct survival readability

#### Important Doc vs Code Truth
The single most important project-reading rule is this:

> The docs increasingly describe MMC as an arena-flow game, but the codebase still contains substantial campaign-style room-flow infrastructure.

That means:

- old docs are not entirely obsolete
- new docs are not fully exhaustive
- current truth is split between GDD intent and live scripts

If NotebookLM is asked how the game works "right now", code should outrank old planning docs whenever there is a direct conflict.

#### Playable Character Roster
The current character resources are:

- `klaus`
- `carmen`
- `roxy`
- `unit_404`
- `dr_fleisch`
- `ingrid`
- `kosta`
- `sabine`
- `jurgen`
- `null`

Two especially important examples:

- `Klaus`: starter/default baseline employee archetype, uses `toaster_arm`
- `Carmen`: high-crit covert archetype, uses `redacted_file`

The others are already represented in resources and UI, even if some unlock paths or polish layers still depend on meta-progression and later content completion.

#### Character System Pattern
All playable characters share the same broad runtime composition:

- `character_controller.gd`
- `weapon_manager.gd`
- `HealthComponent`
- `Hurtbox`
- state machine with `Idle`, `Run`, `Dash`, `Attack`, `Hurt`, `Dead`
- `player_sprite.gd` for directional animation mapping

That means character identity mainly comes from:

- resource stats
- passive IDs
- starter weapon
- art package
- unlock conditions

not from highly bespoke controller subclasses.

#### Biome Map
The currently visible biome/departments are:

- Office / Buerohoelle
- Server Room / Server-Katakomben
- CEO Arena / Penthouse-Chefetage
- Kantine
- FleshTek
- recycling
- Der Server
- Gym / Firmenfitnessstudio
- Cloud

These biomes represent different slices of the corporate dystopia:

- clerical labor
- infrastructure
- executive power
- workplace amenities
- biotech horror
- discarded bureaucracy
- system-core hostility
- wellness/productivity theater
- abstracted cloud infrastructure

#### Enemy Surface
The enemy set is broad and only partially normalized. Important patterns:

- office enemies often satirize clerical roles and workplace tools
- later biomes increasingly abstract the corporation into systems, biotech, or data constructs
- some enemies have fully wired scene+script combinations
- some enemies exist as resource definitions with no scene currently assigned

This means enemy completeness is not uniform. The live worktree contains both implemented enemies and design-facing resource inventory.

#### Weapon Surface
The current weapon resource list includes 27 entries. Major examples:

- `toaster_arm`
- `redacted_file`
- `biohazard_spitter`
- `meeting_protokoll`
- `spreadsheet`
- `ping`
- `mikrowelle`
- `buro_tacker`
- `kettensaegen_regenschirm`
- `aktenkoffer`
- `der_locher`
- `der_wischmopp`
- `powerpoint`
- `schluesselband_des_ruins`
- `compliance_megaphon`

Weapon identity is one of MMC's strongest thematic assets because ordinary office objects become readable combat fantasies.

#### UI Surface
The front-end and run UI are already broad and usable. The most important screens are:

- `title_screen`
- `main_menu`
- `character_select_new`
- `biome_select`
- `hud`
- `pause_menu`
- `upgrade_selection`
- `death_screen`
- `victory_screen`
- `unlock_shop`
- `credits_screen`
- global `OptionsMenu`

One important implementation detail: `hud_controller.gd` and `options_menu_controller.gd` build large parts of their UI in code rather than in large static scenes.

#### Debug Tooling
The most visible debug tool is the debug panel embedded in character select, enabled only for debug builds. It supports:

- character override
- biome override
- custom starting weapon slots
- debug powerup injection

This makes character select the main internal run bootstrap surface for testing.

#### Economy and Progression
MMC uses layered progression:

- in-run progression through level-ups and upgrades
- persistent progression through MeatCoins, unlocks, shop purchases, achievements, and records
- death-screen payout logic through NCPF-style rewards

This hybrid structure is central to the game's retention loop and one of the strongest through-lines between design docs and actual source.

#### Current High-Priority Risks
The March 30 and March 31 audits describe the live pain points most clearly. The highest-value NotebookLM takeaways are:

- some combat math is still under-documented or fragile
- some boss-flow bookkeeping is still risky
- move-speed and cone-targeting logic have open correctness concerns
- UI consistency, feedback, and maintainability are uneven
- the game still contains architecture drift between campaign and arena models

In short: the project is content-rich and structurally promising, but still in an active stabilization and polish phase.

#### Best Retrieval Anchors
If NotebookLM needs fast answers, these files should usually be prioritized first:

##### Project truth
- `MMC_Full_Overview.md`
- `project.godot`
- `docs/MASTER_GDD.md`
- `docs/MMC GDD_v4.md`
- `docs/IMPLEMENTATION_STATUS.md`

##### Core runtime
- `scripts/core/run_manager.gd`
- `scripts/core/character_data.gd`
- `scripts/core/settings_manager.gd`
- `scripts/upgrades/upgrade_manager.gd`
- `scripts/characters/character_controller.gd`
- `scripts/enemies/enemy_base.gd`
- `scripts/weapons/weapon_base.gd`
- `scripts/weapons/projectile.gd`

##### Flow
- `scripts/main.gd`
- `scripts/arena_main.gd`
- `scripts/rooms/wave_arena_main.gd`
- `scripts/rooms/dungeon_generator.gd`

##### UI
- `scripts/ui/main_menu_controller.gd`
- `scripts/ui/character_select_new_controller.gd`
- `scripts/ui/biome_select_controller.gd`
- `scripts/ui/hud_controller.gd`
- `scripts/ui/upgrade_selection_controller.gd`
- `scripts/ui/death_screen_controller.gd`
- `scripts/ui/victory_screen_controller.gd`
- `scripts/ui/options_menu_controller.gd`
- `scripts/ui/unlock_shop_controller.gd`

#### Recommended NotebookLM Use
Use this briefing for:

- fast orientation
- answering "what is MMC?"
- identifying the main systems
- resolving whether a question is about docs, code, or live runtime architecture
- prioritizing which files to inspect next

Use `MMC_Full_Overview.md` for:

- exhaustive character, enemy, weapon, and biome cataloging
- discrepancy tracking
- detailed file references
- entity-level lookup
- long-form narrative and design synthesis

#### Final Summary
Meat Machine Cycle is already a sizable, playable Godot roguelite with a strong satirical identity, a deep content surface, and a useful data-driven foundation. The most important mental model is that it is currently both:

- a character/weapon/upgrade-rich corporate bullet-heaven
- a codebase in transition between older campaign-room logic and newer arena-survival logic

That tension explains most of the project's current complexity, most of its current risks, and most of the questions a future reader will have.

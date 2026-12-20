# EventBus-Domänenkarte (GD-REV-2026-06-01, P4.3 / GD-006)

Der EventBus (`scripts/core/event_bus.gd`) ist ein zentraler Signal-Hub mit **47 Signalen**,
referenziert von ~100 Dateien. Diese Karte ordnet jedes Signal einer Domäne zu und bewertet die
Emissionsfrequenz. **Ziel: Beobachtbarkeit + fundierte Refactor-Kandidaten — KEIN Big-Bang-Split.**

> **Refactor-Regel (P4.3):** Kein Signal wird ohne Trace-/Profiling-Evidenz auf einen direkten
> Call umgestellt. Frequenz-Spalten unten sind Schätzungen; Belege liefert der EventTracer (P4.2)
> + Godot-Profiler während echter Runs (P5.1). Erst dann werden bestätigte Hotpaths einzeln
> umgestellt und mit Regressionstests abgesichert.

## Frequenz-Legende
- **HOT** — pro Frame / pro Treffer / pro Gegner; Kandidat für Hotpath-Prüfung.
- **MED** — mehrmals pro Raum (Levelup, Heal, Boss-HP).
- **LOW** — pro Raum/Run/Meta-Aktion; als Cross-Module-Event unkritisch → **KEEP**.

## Run / Room
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `run_started` | – | LOW | KEEP (cross-module: RunManager→Telemetry/Tracer/UI) |
| `run_ended` | stats | LOW | KEEP |
| `room_entered` | room_index, room_type | LOW | KEEP |
| `room_cleared` | – | LOW | KEEP |
| `arena_complete` | arena_index | LOW | KEEP |
| `event_room_complete` | – | LOW | KEEP |
| `run_map_node_selected` | node_id | LOW | KEEP (Agency-Telemetrie) |
| `advance_room_requested` | – | LOW | KEEP |
| `pause_toggled` | is_paused | LOW | KEEP |
| `secret_room_entered` | – | LOW | KEEP |

## Combat & Loot
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `weapon_fired` | weapon, direction | **HOT** | REVIEW-HOTPATH (Schuss-Frequenz; ggf. lokaler Call falls 1 Listener) |
| `damage_dealt` | amount, position, is_crit | **HOT** | REVIEW-HOTPATH |
| `enemy_damaged` | enemy, damage | **HOT** | REVIEW-HOTPATH |
| `player_enemy_damage_context` | enemy, context | **HOT** | REVIEW-HOTPATH (nur UpgradeManager-Effekte hören) |
| `enemy_killed` | enemy, position | **HOT** | REVIEW-HOTPATH (mehrere Listener: RunManager, Effekte, Tracer) |
| `enemy_spawned` | enemy | **HOT** | REVIEW-HOTPATH |
| `upgrade_collected` | upgrade_data | LOW | KEEP |
| `upgrade_choice_offered` | choices | LOW | KEEP |

## Player
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `player_damaged` | amount, source | MED | KEEP (mehrere Listener: ScreenShake, Effekte, RunManager) |
| `player_healed` | amount | MED | KEEP |
| `player_died` | – | LOW | KEEP |
| `player_killed_by` | killer | LOW | KEEP (killed_by-Attribution) |
| `player_stats_changed` | stats | MED | KEEP (HUD) |
| `player_dashed` | – | MED | KEEP |
| `stats_recalculated` | – | MED | KEEP (Race-Fix Bug #19 — bewusst Event) |

## XP / Pickups
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `xp_gem_collected` | value | **HOT** | REVIEW-HOTPATH (nur XPManager hört → direkter Call denkbar) |
| `xp_changed` | current, to_next, level | MED | KEEP (HUD) |
| `player_leveled_up` | new_level | MED | KEEP |
| `xp_multiplier_changed` | multiplier | LOW | KEEP |
| `magnet_radius_changed` | multiplier | LOW | KEEP |

## Economy / Meta
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `scrap_gained` | amount | MED | KEEP |
| `meat_coins_earned` | amount | LOW | KEEP |
| `meta_upgrade_purchased` | upgrade_id | LOW | KEEP |

## Boss
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `boss_spawned` | boss, max_hp, name | LOW | KEEP |
| `boss_hp_changed` | current, max_hp | MED | KEEP (Boss-HUD; nur während Boss aktiv) |
| `boss_died` | – | LOW | KEEP |

## Enemy
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `minion_died` | position, minion_id | MED | KEEP (Albune-Passive) |
| `ally_enemy_killed` | – | MED | KEEP |

## Weapon Choice
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `weapon_choice_offered` | weapons | LOW | KEEP |
| `weapon_chosen` | weapon_data | LOW | KEEP |
| `weapon_choice_recycled` | – | LOW | KEEP |
| `weapon_acquired` | weapon_data | LOW | KEEP |

## UI-Requests / NPC / Unlock / Achievements
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `npc_reroll_requested` | – | LOW | KEEP (Agency-Telemetrie) |
| `condition_met_for_unique` | upgrade_id | LOW | KEEP |
| `character_unlocked` | char_id | LOW | KEEP |
| `achievement_unlocked` | id, title | LOW | KEEP |
| `passive_bonus_gained` | bonus_text | LOW | KEEP |
| `passive_bonus_lost` | bonus_text | LOW | KEEP |
| `hud_toast_requested` | text, color, duration | LOW | KEEP (Quest/Combo/Synergie→HUD-Toast-Banner) |
| `overclock_updated` | remaining_s | MED | KEEP (Overclock-Buff-Badge im HUD; max 4 Hz) |

## Map Quests & Weapon Swap
| Signal | Args | Freq | Empfehlung |
|---|---|---|---|
| `quest_poi_spawned` | poi, type | LOW | KEEP (MapQuestSpawner→HUD/QuestIndicator/Minimap) |
| `quest_poi_progress` | poi, fraction | MED | KEEP (nur während aktivem Zone-Capture) |
| `quest_poi_completed` | poi, type | LOW | KEEP |
| `map_quest_progressed` | kind | LOW | KEEP (Lifetime-Unlock-Fortschritt) |
| `weapon_swap_offered` | weapon | LOW | KEEP (Quest-Truhen-Waffenangebot→WeaponSwapPanel) |
| `weapon_swap_chosen` | index | LOW | KEEP |

## Hotpath-Methodik (vor jeder Umstellung)
1. **Trace sammeln:** EventTracer (P4.2) in einem repräsentativen Run (früh → Endgame),
   `export_trace()`, Emissionen je Signal zählen.
2. **Profilen:** Godot-Profiler auf die Top-Emitter (Self-Time von `emit_signal` + Listener).
3. **Kriterien für lokalen Call:** Signal ist HOT **und** hat genau einen Listener im selben
   Modul/Subsystem **und** der Profiler zeigt messbaren Overhead. Sonst KEEP.
4. **Umstellung einzeln** + Regressionstest für den geänderten Pfad. Kein gleichzeitiger
   Mehrfach-Umbau.

## Status
Reine Beobachtungs-/Planungsstufe. **Noch keine Signale umgestellt** — REVIEW-HOTPATH-Kandidaten
(`weapon_fired`, `damage_dealt`, `enemy_damaged`, `player_enemy_damage_context`, `enemy_killed`,
`enemy_spawned`, `xp_gem_collected`) warten auf Trace-/Profiler-Evidenz aus P5.1.

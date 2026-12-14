# Telemetry-Schema v2 (GD-REV-2026-06-01, P4.1 / GD-005)

JSON-Lines unter `user://telemetry/session_<ts>.jsonl`. Eine Zeile = ein Event.
Jede Zeile enthält automatisch `event` (Typ) und `ts` (Unix-Zeit). Limit: 2 MB/Session
(danach werden weitere Zeilen verworfen — siehe Sampling unten).

Quelle: `scripts/core/telemetry.gd` (`SCHEMA_VERSION = 2`, `SCHEMA`, `validate_event()`).
Die `session_start`-Zeile trägt `telemetry_schema_version: 2`.

## Eventtypen & Pflichtfelder

| Event | Pflichtfelder (zusätzlich zu `event`,`ts`) | Quelle |
|---|---|---|
| `session_start` | `telemetry_schema_version`, `build_date` | Telemetry._ready |
| `session_end` | `total_runs` | Telemetry (Exit) |
| `run_start` | `run_id`, `character`, `difficulty`, `mode`, `arena_index`, `build`, `meta_bonuses` | EventBus.run_started |
| `run_end` | `run_id`, `is_victory`, `kills`, `bosses_killed`, `biomes_completed`, `time_seconds`, `total_damage`, `upgrades_collected`, `character` | EventBus.run_ended |
| `upgrade_offered` | `run_id`, `offered` (Array `{id, rarity}`) | UpgradeManager.generate_choices |
| `upgrade_collected` | `run_id`, `upgrade_id`, `rarity` | EventBus.upgrade_collected |
| `reroll` | `run_id` | EventBus.npc_reroll_requested |
| `map_node_selected` | `run_id`, `node_id` | EventBus.run_map_node_selected |
| `event_room_complete` | `run_id` | EventBus.event_room_complete |
| `shop_transaction` | `action` (`buy`/`refund`), `item_id`, `price`, `balance_before`, `balance_after` | MetaProgression.buy/refund_catalog_item |
| `reward_breakdown` | `run_id`, `outcome`, `final_ncpfs` (+ voller Breakdown aus RunRewardResolver) | MetaProgression.book_run_reward |
| `player_died` | `run_id`, `death_source` | EventBus.player_died |
| `boss_died` | `run_id` | EventBus.boss_died |
| `weapon_acquired` | `run_id`, `weapon` | EventBus.weapon_acquired |
| `room_entered` | `run_id`, `room_index`, `room_type` | EventBus.room_entered |
| `level_up` | `run_id`, `level` | EventBus.player_leveled_up |

`meta_bonuses` (run_start): `speed_pct`, `attack_speed_pct`, `luck_pct`, `aoe_pct`, `damage_pct`,
`xp_pct` + die vier `artefakt_*`-Flags.

## Validierung

`Telemetry.validate_event(event, data) -> Array` liefert fehlende Pflichtfelder (leer = ok) und
meldet unbekannte Eventtypen. In Debug-Builds prüft `_log()` jedes Event und gibt bei Verstößen
eine `push_warning` aus (Logging läuft trotzdem weiter). Test:
`tests/design_review/test_gd_rev_p41_telemetry.gd`.

## 2-MB-Limit, Sampling & Aggregation

Häufige Marker (z.B. `room_entered`, `level_up`, `upgrade_offered`) summieren sich. Das harte
2-MB-Limit bleibt; bei Bedarf gilt folgende Strategie (für künftige hochfrequente Events):

- **Pro-Frame-/Treffer-Events NICHT einzeln loggen.** Stattdessen pro Raum/Welle aggregieren
  (z.B. `kills`, `damage` als Summe im `room_entered`/`run_end`).
- **Sampling** für optionale Diagnose-Marker (jede N-te Emission) statt Vollprotokoll.
- Reward/Choice/Shop bleiben Einzel-Events (niederfrequent, hoher Analysewert).

## Auswertung

JSONL ist mit jedem Standard-Parser lesbar (`json.loads` pro Zeile). Filter über `event`;
Runs über `run_id` gruppieren. Dient als Datengrundlage für P5.3 (Playtest-Auswertung).

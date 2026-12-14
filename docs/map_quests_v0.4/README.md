# MMC2D v0.4 — Map-Quests (Adaption aus MMC)

Alle 9 Wrap-Around-Biome in **MMC2D v0.4** verfügen jetzt über das komplette Map-Quest-System aus MMC — nativ integriert in das 2D-Wrap-Around-System (`WrapMapData` + `WrapWorldController`), den MMC2D-v0.4-Neon-UI-Look und den Koop-Stack.

## Implementierte Komponenten

- **Core & Math:**
  - `meat-machine-cycle/scripts/core/quest_reward_math.gd` (`8–12×` Coins, `20×` XP, `2.5×` Elite-Bonus)
  - `meat-machine-cycle/scripts/core/zone_capture_math.gd` (`13.5 s` Fill, `0.5×` Decay)
  - `meat-machine-cycle/scripts/core/elite_scaling.gd` (`1.6×` Scale, `6.0×` HP, `2.0×` DMG)
  - `meat-machine-cycle/scripts/core/map_quest_spawner.gd` (1 aktive Quest pro Arena, sofortiger Nachfolger, Wrap-Map-Walkability-Sampling bevorzugt außerhalb des Viewports, 8 % Goldene Zone, Koop-RPCs)
- **3 POIs (`scenes/weapons/` & `scripts/weapons/`):**
  - `ZoneCapturePoi` (Cyan `#58dfeb` / Gold `#ffb84f`, `192 px`, Boden-Layer `z_index = -2`)
  - `ChestPoi` (Grün `#77df82`, `30 px`)
  - `EliteTriggerPoi` (Orange `#f2a544`, `32 px`)
- **UI (`scripts/ui/` & `scenes/ui/`):**
  - `QuestIndicator` (Randpfeil + `ZONE`/`TRUHE`/`ELITE`-Tag, Boss- & HUD-Ecken-Ausweichen, On-Screen-Pendelpfeil)
  - `WeaponSwapPanel` (Slot-0-Startwaffe geschützt, Slot-1-Tausch oder Ablehnen für Coins + XP, SP-Pause, yieldet an `UpgradeSelection`/`PauseMenu`)
- **Meta-Progression & Character-Unlocks:**
  - `Dr. Fleisch` → 50 Map-Quest-Elites, `Robert` → 50 Zonen-Map-Quests, `ALBUNE` → 100 Map-Quest-Truhen (`[x/50]` / `[x/100]` im Character-Select & Hinweise im Unlock-Shop)
  - Bestehendes Level-5-Waffenangebot bleibt parallel aktiv, solange `< 2` Waffen ausgerüstet sind.

## Verifikation

- `tests/map_quest/test_map_quests.tscn`: **154 passed / 0 failed** (0 Script-Fehler)
- `tests/wrap_map/test_wrap_maps.tscn`: **85 passed / 0 failed** (0 Regressionen)

## Live-Screenshots

| Zone Capture (62 %) | Truhe + On-Screen-Pfeil | Elite-Trigger + 1.6× Elite |
| :---: | :---: | :---: |
| ![Zone Capture](./screenshots/mq_01_zone_capture.png) | ![Chest](./screenshots/mq_02_chest_onscreen.png) | ![Elite](./screenshots/mq_03_elite_and_trigger.png) |

| WeaponSwapPanel (Slot 1) | Goldene Zone Off-Screen-Pfeil |
| :---: | :---: |
| ![WeaponSwapPanel](./screenshots/mq_04_weapon_swap.png) | ![Offscreen Pointer](./screenshots/mq_05_offscreen_edge_pointer.png) |

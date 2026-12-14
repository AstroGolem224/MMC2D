# Run-Map / "Einsatzplan" — archiviert 2026-06-08

Das verzweigte Run-Map-Overlay ("Einsatzplan", Node-Auswahl SHOP/EVENT/KAMPF/…)
war ein frühes MMC-Artefakt und wird nicht mehr genutzt. Entfernt auf Wunsch.

**Ersetzt durch:** die bereits vorhandene lineare Biom-Progression
(`DungeonGenerator.generate_biome()` → `_biome_rooms` → `main._start_room(index)`),
die jede Biom-Sequenz inkl. Boss als letztem Raum abbildet.

**Mitentfernt (siehe git-History für Details):**
- `RunManager.run_map` (Feld + Reset)
- `DungeonGenerator.generate_run_map()`
- `EventBus.run_map_node_selected` + Telemetry-Hook `_on_map_node_selected`
- `main.gd`: `_show_run_map()`, `_on_run_map_node_selected()`, `_start_room_type()`
  sowie alle `run_map`-Verzweigungen in `_on_room_cleared()` / `_advance_to_next_room()`

Diese beiden Dateien (`run_map_controller.gd`, `run_map_data.gd`) liegen hier nur
zur Referenz; `.gdignore` hält sie aus Godots Compile-Scan.
